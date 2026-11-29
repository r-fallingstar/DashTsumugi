// SPDX-License-Identifier: GPL-3.0-only
#include <iostream>
#include <string>
#include <string_view>

#include "splash.hpp"

int main(int argc, char** argv) {
    if (argc >= 2 && std::string_view(argv[1]) == "--splash") {
        const char* device = argc >= 3 ? argv[2] : "/dev/fb0";
        const char* tty = argc >= 4 ? argv[3] : nullptr;
        std::string error;
        if (!dashtsumugi::show_on_framebuffer(device, tty, error)) {
            std::cerr << "DashTsumugi splash: " << error << '\n';
            return 1;
        }
        return 0;
    }
    if (argc >= 2) {
        std::cerr << "Usage: dashtsumugi [--splash [FRAMEBUFFER [CONSOLE_TTY]]]\n";
        return 2;
    }
    std::cout << "DashTsumugi pre-alpha: bench scaffold only\n";
    return 0;
}
