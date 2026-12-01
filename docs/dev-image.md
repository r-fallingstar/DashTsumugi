# Development image / 開発用イメージ（キーボード不要）

The `dev` variant of the bench image is for headless development: no keyboard or serial cable needed. It adds:

- DHCP on Ethernet, and WPA2 Wi-Fi configured from a text file on the SD card's boot drive
- a Dropbear SSH server for `root`, **public-key login only**; password logins are disabled and root has no password
- the board's SSH address shown on the HDMI screen once it has one
- `scripts/deploy-dev.sh` to replace the app over SSH without re-flashing ([ADR 0003](adr/0003-ota-updates.md), phase 0)

- `dashtsumugi-bench`, which measures CPU, memory, thermal behaviour, SD card throughput and hardware H.264 decoding ([performance baseline](performance.md))

It also contains the proprietary Broadcom/Cypress Wi-Fi firmware. **Never publish or share a dev image.** The Wi-Fi password is stored in plain text on the SD card: use a test or guest network, and keep the board on a network you trust.

## 1. Create an SSH key (WSL Ubuntu, once)

```sh
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519
cp ~/.ssh/id_ed25519.pub /mnt/c/Users/Public/DashTsumugi/dashtsumugi-authorized_keys
```

Press Enter at the passphrase prompt for no passphrase, or set one. The `.pub` file is the public half and is safe to copy; never copy `id_ed25519` itself.

## 2. Build the dev image

```sh
cd ~/DashTsumugi && git pull
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin BR2_DL_DIR=$HOME/.buildroot-dl BR2_CCACHE_DIR=$HOME/.buildroot-ccache
DASHTSUMUGI_VARIANT=dev DASHTSUMUGI_CCACHE=1 bash scripts/build-image.sh ~/buildroot build
cp out/rpi3-arm64-dev/dist/* /mnt/c/Users/Public/DashTsumugi/
```

The output is `out/rpi3-arm64-dev/dist/DashTsumugi-rpi3-arm64-dev.img.xz`. The bench image in `out/rpi3-arm64` is unchanged.

## 3. Flash and add settings to the boot drive

1. Write the `.img.xz` with Raspberry Pi Imager as for the bench image (*Use custom*, no OS customisation).
2. Remove and re-insert the SD card. Windows shows a small drive containing `config.txt`, the boot drive. Do not format the other partition when Windows asks.
3. On the boot drive:
   - Copy `dashtsumugi-dev.txt.example` to `dashtsumugi-dev.txt` and edit it, for example in Notepad:
     ```text
     WIFI_SSID=YourNetworkName
     WIFI_PSK=YourWiFiPassword
     WIFI_COUNTRY=JP
     ```
     Use a WPA2-Personal network. The Pi 3 **B** has **2.4 GHz only**; the 3 B+ also has 5 GHz. WPA3-only and enterprise networks are not supported. Omit the file to use Ethernet only.
   - Copy `dashtsumugi-authorized_keys` (your public key from step 1) to the boot drive.
4. Eject the drive safely.

Windows line endings and a UTF-8 byte order mark are handled. The file is read as `KEY=VALUE` lines and is never executed. Spaces around `=` and at the start of the value are ignored.

## 4. Boot and connect

Power on with HDMI connected. After the logo and the smoke check, the screen shows a line such as:

```text
Dev access: ssh root@192.168.1.23  (wlan0)
```

Then, from WSL Ubuntu on a PC on the same network:

```sh
ssh root@192.168.1.23
```

The first connection asks you to confirm the host key; answer `yes`. The host key is kept on the data partition, so A/B updates keep it, but re-flashing the SD card creates a new one and SSH will then warn that the host key changed. In that case, remove the old entry:

```sh
ssh-keygen -R 192.168.1.23
```

Lines starting with `Dev:` below the logo report what was read from the boot drive and the Wi-Fi result, for example `SSH keys: 1 loaded`, `Wi-Fi connected`, or `Wi-Fi not connected after 30 s`. The image disables the Wi-Fi chip's in-firmware WPA handshake (`/etc/modprobe.d/brcmfmac.conf`); on a Pi 3 B it otherwise associated and then timed out during authentication. If the screen shows `no network address after 90 s`, it also prints the Wi-Fi state and any driver errors. Check the SSID and password and that the network allows WPA2, or try Ethernet. Network setup runs in the background and does not delay boot.

### If WSL cannot reach the board

`ssh` from WSL can fail with `No route to host` or `Destination Host Unreachable` even though Windows reaches the board, for example alongside a VPN client. Check from PowerShell with `Test-NetConnection <board-ip> -Port 22`. If that succeeds, use Windows OpenSSH from WSL; its traffic goes through Windows. Copy the key to Windows once:

```sh
win_ssh="/mnt/c/Users/$(cmd.exe /c 'echo %USERNAME%' 2>/dev/null | tr -d '\r')/.ssh"
mkdir -p "$win_ssh" && cp ~/.ssh/id_ed25519 "$win_ssh/"
/mnt/c/Windows/System32/OpenSSH/ssh.exe root@<board-ip>
```

`deploy-dev.sh` cannot show a passphrase prompt through Windows OpenSSH. If your key has a passphrase, load it into the Windows ssh-agent once. First, in an administrator PowerShell:

```powershell
Set-Service ssh-agent -StartupType Automatic; Start-Service ssh-agent
```

Then, in a normal PowerShell:

```powershell
C:\Windows\System32\OpenSSH\ssh-add.exe
```

Setting `networkingMode=mirrored` under `[wsl2]` in `%USERPROFILE%\.wslconfig` (Windows 11) lets WSL join the LAN directly in many setups.

## 5. Update the app without re-flashing

For full system updates with rollback, use the signed A/B bundles described in [A/B updates](ota.md). The commands below change the running slot in place.

Requires CMake on the build PC (`sudo apt-get install -y cmake`).

After changing code under `src/`:

```sh
bash scripts/deploy-dev.sh 192.168.1.23
```

From WSL with Windows OpenSSH (see above):

```sh
DASHTSUMUGI_SSH=/mnt/c/Windows/System32/OpenSSH/ssh.exe bash scripts/deploy-dev.sh 192.168.1.23
```

After a dev image rebuild that adds packages or changes init scripts, but not the kernel or boot files, copy the whole root file system instead of re-flashing, then reboot:

```sh
DASHTSUMUGI_SSH=/mnt/c/Windows/System32/OpenSSH/ssh.exe bash scripts/deploy-dev.sh --rootfs 192.168.1.23
ssh root@192.168.1.23 reboot
```

`--rootfs` compares SHA-256 hashes of the build's files with the board's and sends only the files that differ, plus symbolic links. The root partition has no room for a second full copy. The files are unpacked into a staging directory on the board, then renamed into place, so running programs are not disturbed. It keeps the board's SSH host keys, `/root` and runtime directories. It refuses to run if the kernel, device trees or firmware configuration differ from the board's boot partition, or if there is not enough free space; re-flash in those cases. Files removed from the build are not deleted on the board. There is no rollback.

The app-only form above cross-compiles with the dev image's toolchain, replaces `/usr/bin/dashtsumugi`, runs the smoke check and redraws the logo. Kernel or boot-file changes still need a re-flash until A/B updates exist.
