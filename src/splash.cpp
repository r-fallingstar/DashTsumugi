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

bool draw_centered(const Surface& s, const Image& image, Rgb background) {
    const int bytes = s.format.bits_per_pixel / 8;
    if ((bytes != 2 && bytes != 3 && bytes != 4) || s.format.bits_per_pixel % 8) return false;
    if (image.width > s.width || image.height > s.height) return false;
    if (s.line_length < static_cast<std::size_t>(s.width) * bytes) return false;
    if (s.pixels.size() < s.line_length * static_cast<std::size_t>(s.height)) return false;

    const std::uint32_t bg = pack(s.format, background);
    for (int y = 0; y < s.height; ++y) {
        std::uint8_t* row = s.pixels.data() + s.line_length * y;
        for (int x = 0; x < s.width; ++x) store(row + x * bytes, bytes, bg);
    }

    std::vector<std::uint32_t> colors(image.palette_size);
    for (std::size_t i = 0; i < image.palette_size; ++i) colors[i] = pack(s.format, image.palette[i]);

    const int left = (s.width - image.width) / 2;
    const int top = (s.height - image.height) / 2;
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
    // Keep a margin so the logo never touches the screen edges.
    if (screen_width >= splash_data::logo_960.width * 5 / 4) return splash_data::logo_960;
    return splash_data::logo_480;
}

bool show_on_framebuffer(const char* device, std::string& error) {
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
        !draw_centered(surface, image, Rgb{0, 0, 0})) {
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
    return true;
#else
    (void)device;
    error = "framebuffer splash is only supported on Linux";
    return false;
#endif
}

}  // namespace dashtsumugi
