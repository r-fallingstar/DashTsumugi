// SPDX-License-Identifier: GPL-3.0-only
#include "splash.hpp"

#include <cerrno>
#include <cstring>
#include <vector>

#include "splash_data.hpp"

#ifdef __linux__
#include <fcntl.h>
#include <linux/fb.h>
#include <sys/ioctl.h>
#include <unistd.h>
#endif

namespace dashtsumugi {
namespace {

std::uint32_t scale(std::uint8_t value, int length) {
    if (length <= 0) return 0;
    if (length >= 8) return static_cast<std::uint32_t>(value) << (length - 8);
    return value >> (8 - length);
}

void store(std::uint8_t* dst, int bytes, std::uint32_t value) {
    for (int i = 0; i < bytes; ++i) dst[i] = static_cast<std::uint8_t>(value >> (8 * i));  // little endian
}

}  // namespace

std::uint32_t pack(const PixelFormat& f, Rgb c) {
    return scale(c.r, f.red_length) << f.red_offset | scale(c.g, f.green_length) << f.green_offset |
           scale(c.b, f.blue_length) << f.blue_offset;
}

bool draw_image(const Surface& s, const Image& image, int left, int top, Rgb background) {
    const int bytes = s.format.bits_per_pixel / 8;
    if ((bytes != 2 && bytes != 3 && bytes != 4) || s.format.bits_per_pixel % 8) return false;
    if (left < 0 || top < 0 || left + image.width > s.width || top + image.height > s.height) return false;
    if (s.line_length < static_cast<std::size_t>(s.width) * bytes) return false;
    if (s.pixels.size() < s.line_length * static_cast<std::size_t>(s.height)) return false;

    const std::uint32_t bg = pack(s.format, background);
    for (int y = 0; y < s.height; ++y) {
        std::uint8_t* row = s.pixels.data() + s.line_length * y;
        for (int x = 0; x < s.width; ++x) store(row + x * bytes, bytes, bg);
    }

    std::vector<std::uint32_t> colors(image.palette_size);
    for (std::size_t i = 0; i < image.palette_size; ++i) colors[i] = pack(s.format, image.palette[i]);

    int x = 0, y = 0;
    for (std::size_t r = 0; r < image.run_count; ++r) {
        const Run run = image.runs[r];
        if (run.index >= image.palette_size || x + run.length > image.width || y >= image.height) return false;
        std::uint8_t* dst = s.pixels.data() + s.line_length * (top + y) + (left + x) * bytes;
        for (int i = 0; i < run.length; ++i) store(dst + i * bytes, bytes, colors[run.index]);
        x += run.length;
        if (x == image.width) {
            x = 0;
            ++y;
        }
    }
    return y == image.height && x == 0;
}

const Image& logo_for_width(int screen_width) {
    // Keep the large logo to wide screens so it stays a header, not the whole screen.
    if (screen_width >= splash_data::logo_960.width * 5 / 4) return splash_data::logo_960;
    return splash_data::logo_480;
}

int console_rows_covering(int pixel_height, int screen_height, int console_rows) {
    if (pixel_height <= 0) return 0;
    const int font_height = console_rows > 0 && screen_height >= console_rows ? screen_height / console_rows : 16;
    return (pixel_height + font_height - 1) / font_height;
}

#ifdef __linux__
namespace {
// Print enough newlines on the console to place its cursor below the logo.
bool skip_console_rows(const char* tty, int pixel_height, int screen_height, std::string& error) {
    const int fd = ::open(tty, O_WRONLY | O_NOCTTY | O_CLOEXEC);
    if (fd < 0) {
        error = std::string(tty) + ": " + std::strerror(errno);
        return false;
    }
    winsize size{};
    const int rows = ::ioctl(fd, TIOCGWINSZ, &size) == 0 ? size.ws_row : 0;
    const std::string newlines(console_rows_covering(pixel_height, screen_height, rows), '\n');
    const bool ok = ::write(fd, newlines.data(), newlines.size()) == static_cast<ssize_t>(newlines.size());
    if (!ok) error = std::string(tty) + ": write failed";
    ::close(fd);
    return ok;
}
}  // namespace
#endif

bool show_on_framebuffer(const char* device, const char* tty, std::string& error) {
#ifdef __linux__
    const int fd = ::open(device, O_RDWR | O_CLOEXEC);
    if (fd < 0) {
        error = std::string(device) + ": " + std::strerror(errno);
        return false;
    }
    fb_var_screeninfo var{};
    fb_fix_screeninfo fix{};
    if (::ioctl(fd, FBIOGET_VSCREENINFO, &var) != 0 || ::ioctl(fd, FBIOGET_FSCREENINFO, &fix) != 0) {
        error = std::string("framebuffer info: ") + std::strerror(errno);
        ::close(fd);
        return false;
    }
    const Image& image = logo_for_width(static_cast<int>(var.xres));
    Surface surface{static_cast<int>(var.xres), static_cast<int>(var.yres), fix.line_length,
                    {static_cast<int>(var.bits_per_pixel), static_cast<int>(var.red.offset),
                     static_cast<int>(var.red.length), static_cast<int>(var.green.offset),
                     static_cast<int>(var.green.length), static_cast<int>(var.blue.offset),
                     static_cast<int>(var.blue.length)},
                    {}};
    std::vector<std::uint8_t> buffer(fix.line_length * static_cast<std::size_t>(var.yres));
    surface.pixels = buffer;
    if (fix.type != FB_TYPE_PACKED_PIXELS || fix.visual != FB_VISUAL_TRUECOLOR ||
        !draw_image(surface, image, kLogoMargin, kLogoMargin, Rgb{0, 0, 0})) {
        error = "unsupported framebuffer format (" + std::to_string(var.bits_per_pixel) + " bpp)";
        ::close(fd);
        return false;
    }
    // Write the visible page (accounts for panning) in one go.
    const off_t offset = static_cast<off_t>(var.yoffset) * fix.line_length;
    std::size_t done = 0;
    while (done < buffer.size()) {
        const ssize_t n = ::pwrite(fd, buffer.data() + done, buffer.size() - done, offset + static_cast<off_t>(done));
        if (n <= 0) {
            error = std::string("framebuffer write: ") + std::strerror(n < 0 ? errno : EIO);
            ::close(fd);
            return false;
        }
        done += static_cast<std::size_t>(n);
    }
    ::close(fd);
    return tty == nullptr || skip_console_rows(tty, kLogoMargin + image.height + kLogoMargin,
                                               static_cast<int>(var.yres), error);
#else
    (void)device;
    (void)tty;
    error = "framebuffer splash is only supported on Linux";
    return false;
#endif
}

}  // namespace dashtsumugi
