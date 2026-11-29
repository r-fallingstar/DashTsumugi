// SPDX-License-Identifier: GPL-3.0-only
#include <cstdio>
#include <cstdlib>
#include <vector>

#include "splash.hpp"

using namespace dashtsumugi;

namespace {
int failures = 0;
void check(bool ok, const char* what) {
    if (!ok) {
        std::fprintf(stderr, "FAIL: %s\n", what);
        ++failures;
    }
}

std::uint32_t read(const Surface& s, int x, int y) {
    const int bytes = s.format.bits_per_pixel / 8;
    const std::uint8_t* p = s.pixels.data() + s.line_length * y + x * bytes;
    std::uint32_t v = 0;
    for (int i = 0; i < bytes; ++i) v |= static_cast<std::uint32_t>(p[i]) << (8 * i);
    return v;
}

// 3x2 test image: row 0 = red, red, blue; row 1 = blue x3.
constexpr Rgb palette[] = {{255, 0, 0}, {0, 0, 255}};
constexpr Run runs[] = {{0, 2}, {1, 1}, {1, 3}};
constexpr Image tiny{3, 2, palette, 2, runs, 3};
}  // namespace

int main() {
    const PixelFormat rgb565{16, 11, 5, 5, 6, 0, 5};
    const PixelFormat xrgb8888{32, 16, 8, 8, 8, 0, 8};
    check(pack(rgb565, {255, 255, 255}) == 0xFFFF, "rgb565 white");
    check(pack(rgb565, {255, 0, 0}) == 0xF800, "rgb565 red");
    check(pack(xrgb8888, {0x12, 0x34, 0x56}) == 0x123456, "xrgb8888");

    for (const PixelFormat& f : {rgb565, xrgb8888}) {
        const int bytes = f.bits_per_pixel / 8;
        const std::size_t line = 7 * bytes + 4;  // padded rows
        std::vector<std::uint8_t> buf(line * 4, 0xAA);
        Surface s{7, 4, line, f, buf};
        check(draw_image(s, tiny, 2, 1, {0, 0, 0}), "draw");
        check(read(s, 0, 0) == pack(f, {0, 0, 0}), "background");
        check(read(s, 2, 1) == pack(f, {255, 0, 0}), "first pixel at offset");
        check(read(s, 4, 1) == pack(f, {0, 0, 255}), "run end");
        check(read(s, 2, 2) == pack(f, {0, 0, 255}), "second row");
        check(read(s, 5, 2) == pack(f, {0, 0, 0}), "right of image");
        check(draw_image(s, tiny, 4, 2, {0, 0, 0}), "draw flush with bottom-right corner");
        check(!draw_image(s, tiny, 5, 0, {0, 0, 0}), "overflow right rejected");
        check(!draw_image(s, tiny, 0, 3, {0, 0, 0}), "overflow bottom rejected");
        check(!draw_image(s, tiny, -1, 0, {0, 0, 0}), "negative offset rejected");
        check(buf[line - 1] == 0xAA, "row padding untouched");
    }

    std::vector<std::uint8_t> small(2 * 2 * 2);
    check(!draw_image(Surface{2, 2, 4, rgb565, small}, tiny, 0, 0, {0, 0, 0}), "image too large rejected");
    std::vector<std::uint8_t> odd(64);
    check(!draw_image(Surface{4, 4, 16, PixelFormat{12, 0, 4, 4, 4, 8, 4}, odd}, tiny, 0, 0, {0, 0, 0}),
          "12 bpp rejected");

    for (int w : {640, 1280, 1920}) {
        const Image& logo = logo_for_width(w);
        check(logo.width <= w, "logo fits screen width");
        std::size_t pixels = 0;
        for (std::size_t i = 0; i < logo.run_count; ++i) {
            pixels += logo.runs[i].length;
            check(logo.runs[i].index < logo.palette_size, "palette index in range");
        }
        check(pixels == static_cast<std::size_t>(logo.width) * logo.height, "runs cover logo");
    }
    // 1920x1080 with an 8x16 font: 67 rows; 302 px of logo plus margins -> 19 rows (304 px).
    check(console_rows_covering(302, 1080, 67) == 19, "rows for 1080p");
    check(console_rows_covering(167, 480, 30) == 11, "rows for 800x480");
    check(console_rows_covering(32, 1080, 0) == 2, "unknown rows assume 16 px font");
    check(console_rows_covering(0, 1080, 67) == 0, "no logo, no rows");
    if (failures == 0) std::puts("splash tests passed");
    return failures ? EXIT_FAILURE : EXIT_SUCCESS;
}
