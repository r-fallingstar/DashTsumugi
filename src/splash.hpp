// SPDX-License-Identifier: GPL-3.0-only
#pragma once
#include <cstddef>
#include <cstdint>
#include <span>
#include <string>

namespace dashtsumugi {

struct Rgb {
    std::uint8_t r, g, b;
};

// One run of identical palette entries; runs never cross a row boundary.
struct Run {
    std::uint8_t index;
    std::uint16_t length;
};

struct Image {
    int width, height;
    const Rgb* palette;
    std::size_t palette_size;
    const Run* runs;
    std::size_t run_count;
};

// Pixel layout of a framebuffer, as reported by the fbdev variable/fixed screen info.
struct PixelFormat {
    int bits_per_pixel;
    int red_offset, red_length;
    int green_offset, green_length;
    int blue_offset, blue_length;
};

struct Surface {
    int width, height;
    std::size_t line_length;  // bytes per row
    PixelFormat format;
    std::span<std::uint8_t> pixels;
};

std::uint32_t pack(const PixelFormat& format, Rgb color);

// Gap around the boot logo, in pixels.
inline constexpr int kLogoMargin = 16;

// Fill the surface with the background and draw the image with its top-left corner
// at (left, top). Returns false if the format is unsupported or the image does not fit.
bool draw_image(const Surface& surface, const Image& image, int left, int top, Rgb background);

// Pick the largest built-in logo that fits in the given screen width.
const Image& logo_for_width(int screen_width);

// Text console rows covering the top `pixel_height` pixels of a screen that is
// `screen_height` pixels and `console_rows` text rows high (fbcon font height is
// screen_height / console_rows, rounded down).
int console_rows_covering(int pixel_height, int screen_height, int console_rows);

// Draw the logo at the top-left of a Linux framebuffer, like the kernel boot logo.
// If tty is not null, move that console's cursor below the logo so text that
// follows does not overwrite it. On failure, returns false and sets error.
bool show_on_framebuffer(const char* device, const char* tty, std::string& error);

}  // namespace dashtsumugi
