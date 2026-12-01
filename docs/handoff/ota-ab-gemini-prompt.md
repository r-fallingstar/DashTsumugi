# 引き継ぎプロンプト：DashTsumugi OTA A/B 更新（ADR 0003 フェーズ1）

このファイルは、OTA の A/B 更新の実装を別の AI アシスタントに引き継ぐためのプロンプトです。以下をそのまま渡してください。

---

あなたは、オープンソースの車載インフォテインメント基盤「DashTsumugi」（GitHub: `r-fallingstar/DashTsumugi`、GPL-3.0-only）の開発を引き継ぎます。今回の作業は **OTA の A/B 更新と自動ロールバック** の実装です（`docs/adr/0003-ota-updates.md` のフェーズ1）。

## まず読むもの（コードを変える前に必ず）

- `README.md`、`docs/roadmap.md`、`docs/adr/0001-buildroot.md`、`docs/adr/0002-projection-first.md`、`docs/adr/0003-ota-updates.md`
- `docs/os-build.md`（ビルド手順、配布ゲート、legal-info）、`docs/dev-image.md`（開発版イメージ、SSH、deploy-dev）、`docs/bench-boot.md`
- `docs/performance.md`、`docs/bench-results/2026-12-01-rpi3b-baseline.md`、`docs/hardware.md`、`docs/safety.md`
- `scripts/build-image.sh`、`scripts/deploy-dev.sh`、`scripts/rootfs-sync-remote.sh`
- `os/buildroot/`（BR2_EXTERNAL ツリー）：`package/dashtsumugi/` の `Config.in`、`dashtsumugi.mk`、`S05dashtsumugi-cpufreq`、`S99dashtsumugi`、`dev/` 以下
- `.github/workflows/`：`ci.yml`（Host build and tests）、`build-os.yml`（configure）、`full-os-build.yml`（workflow_dispatch、`variant` 入力 `bench|dev`）

## 現状（2026-12-01 時点）

- **OS**：Buildroot 2025.02.20（`os/buildroot/version.txt`）。`raspberrypi3_64_defconfig` に `scripts/build-image.sh` の Python 部分で設定を上書きしています。init は BusyBox、libc は glibc、C++ アプリは `dashtsumugi` パッケージ（cmake、ソースは `git archive HEAD` でステージ）です。
- **イメージ variant**
  - `DASHTSUMUGI_VARIANT=bench`（既定）：ネットワークなし、ログイン不可。
  - `DASHTSUMUGI_VARIANT=dev`：有線と Wi-Fi、Dropbear（鍵のみ、`-s`）、`dashtsumugi-bench`、FFmpeg、stress-ng を含みます。設定はブートパーティションの `dashtsumugi-dev.txt` と `dashtsumugi-authorized_keys` から読みます。出力先は `out/rpi3-arm64-dev`。dev イメージは配布禁止です。
- **起動**：U-Boot はありません。Raspberry Pi ファームウェア（`config.txt` の `kernel=Image`、`dtoverlay=miniuart-bt`）がカーネルを直接起動します。`cmdline.txt` は `root=/dev/mmcblk0p2 rootwait console=tty1 console=ttyAMA0,115200` です。
- **パーティション**：Buildroot の `board/raspberrypi3-64/genimage.cfg.in` を使っています。p1 が vfat 32M（boot）、p2 が ext4 120M（rootfs、`BR2_TARGET_ROOTFS_EXT2_SIZE`）です。dev の rootfs の中身は約 58MB で、空きが少ないです。
- **OTA フェーズ0（実装済み、開発者向け）**：`scripts/deploy-dev.sh HOST` はアプリだけを入れ替えます。`--rootfs` は rootfs の差分ファイルを送って入れ替えます。どちらもロールバックはありません。
- **CI**：ビルド成果物（イメージ、バンドル）は**一切アップロードしない**方針です。`full-os-build.yml` はビルド、検証、legal-info の想定外の警告チェック（`unexpected-warnings.txt` が空であること）を行います。ccache と BR2_DL_DIR のキャッシュがあり、2回目以降の所要時間は約20分です。
- **実機**：Raspberry Pi 3 **Model B** Rev 1.2（B+ ではありません。Wi-Fi は BCM43430 で 2.4GHz のみ、有線 LAN は LAN9514/smsc95xx）。SD は 64GB、RTC はありません（時刻は 1970 から始まります）。電源 5V 3A、ヒートシンクなし。
- **実測値**：SD の書き込み 3 MB/s（fsync あり、少量での参考値）、読み込み 21 MB/s。カーネル開始から `/sbin/init` まで約 4.9 秒。4コア負荷で 83℃ 前後まで上がります。

## 開発者（ユーザー）の環境と進め方

- ユーザーは日本語話者です。説明、手順、報告はすべて**日本語**で書き、専門用語には簡単な補足を付けてください。
- 環境：Windows 11 と WSL2 の Ubuntu 24.04（ビルド用 PC）。SD カードは**別の PC** で Raspberry Pi Imager を使って書き込みます。ファイルは `C:\Users\Public\DashTsumugi` 経由で受け渡しています。
- **WSL から LAN 上の Pi には直接届きません**（ミラーモードでも届きません。VPN 併用の影響と見られます）。SSH は Windows の OpenSSH（`/mnt/c/Windows/System32/OpenSSH/ssh.exe`、または PowerShell の `C:\Windows\System32\OpenSSH\ssh.exe`）を使い、鍵は Windows の ssh-agent に登録済みです。`deploy-dev.sh` は `DASHTSUMUGI_SSH=...ssh.exe` で動きます。
- Pi の IP は、有線 `192.168.1.180`、Wi-Fi `192.168.1.178` です（DHCP なので変わる可能性があります）。
- 手順を案内するとき：
  - コマンドは1つずつ、別々のコードブロックで示してください。
  - WSL 用と PowerShell 用は必ず区別してください。
  - ビルドコマンドの前に、毎回次の環境変数を設定するよう案内してください：`export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin BR2_DL_DIR=$HOME/.buildroot-dl BR2_CCACHE_DIR=$HOME/.buildroot-ccache`（WSL は PATH に空白入りの Windows パスを足し、Buildroot はそれを拒否するため）。
  - 書き込みのたびに、ブートドライブへ設定ファイル2つを置き直す必要があることも伝えてください。

## これまでにハマった点（同じ失敗をしないこと）

- Buildroot は**設定が変わっても、ビルド済みのパッケージを作り直しません**。`build-image.sh` は `.config` の差分を検知して `make clean` します。新しい Kconfig 依存を足したら、必ず CI と実機で確認してください。
- 実機の BusyBox には、次のアプレットや機能がありません：`timeout`、`tar -z`（gzip 連携なし）、`ntpd`、`dd` の転送レート表示。使えるもの：`base64`、`sha256sum -c`、`awk`、`ip`、`udhcpc`、`date -s @EPOCH`。新しいシェルスクリプトは、BusyBox の設定（Buildroot の `package/busybox/busybox.config`）で使えるか確かめてから書いてください。
- Windows の ssh.exe を経由すると、リモートコマンドのクォートが壊れます。複雑なリモートスクリプトは base64 で送ってください（`deploy-dev.sh` が実例です）。
- `/etc/modprobe.d` はもともとありません。Wi-Fi は `brcmfmac feature_disable=0x82000` がないと鍵交換がタイムアウトします（dev イメージに同梱済み）。wpa_supplicant は `CTRL_IFACE`（`wpa_cli`）が必要です。
- Pi のカーネルは既定で `powersave` ガバナーなので、`S05dashtsumugi-cpufreq` で `schedutil` にしています。
- `/dev/console` は最後の `console=`（シリアル）です。HDMI に出すには `/dev/tty1` にも書いてください。
- SD を書き直すと Dropbear のホスト鍵が変わり、SSH で警告が出ます。データパーティションに鍵を置けば解決します（今回のタスクに含めてください）。

## 今回のゴール（ADR 0003 フェーズ1）

1. **ブートローダーと A/B スロット**
   - 第一候補は RAUC と U-Boot（ブートカウント付き）です。Pi 3 では U-Boot をファームウェアから起動します（`config.txt` の `kernel=u-boot.bin`）。
   - U-Boot はファームウェアが渡すデバイスツリー（`$fdt_addr`、オーバーレイ適用済み）を使い、スロットごとの rootfs の中に置いたカーネル（`/boot/Image`）を読み込みます。
   - `boot.scr` に A/B の選択（`BOOT_ORDER` と `BOOT_A_LEFT`/`BOOT_B_LEFT`、RAUC の U-Boot 連携の慣例）と、`uboot.env`（vfat 上）を実装してください。
   - SWUpdate を選ぶ場合は、理由を ADR に書いてください。
2. **パーティション構成**（独自の `genimage.cfg` を BR2_EXTERNAL に置きます）
   - p1：boot（vfat。ファームウェア、U-Boot、boot.scr、uboot.env、設定ファイル）
   - p2：rootfs A
   - p3：rootfs B
   - p4：data（ext4）
   - rootfs の容量は、今の 120M から増やしてください（目安は 256M。FFmpeg などを含めた余裕と、SD の書き込み速度 3 MB/s での更新時間を考えて決めること）。
   - 初回イメージは、B スロットを空にするか A と同じ内容にしてください。
3. **RAUC**
   - 対象：`BR2_PACKAGE_RAUC`、`system.conf`（compatible の例：`dashtsumugi-rpi3`）、ホスト側の `host-rauc` によるバンドル作成。
   - 署名：開発用の鍵は**リポジトリにコミットしない**こと。ローカルで生成する手順と、置き場所（例：`~/.dashtsumugi/keys`、`.gitignore` 済みの場所）を用意してください。CI では使い捨ての鍵で生成テストだけを行い、バンドルはアップロードしません。
   - 公開鍵（keyring）だけをイメージに入れてください。
4. **ヘルスチェックとロールバック**
   - 起動後、`S99dashtsumugi` のスモークチェックが PASS したら `rauc status mark-good` を実行してください。失敗したり起動しなかったりした場合は、ブートカウントが尽きたときに前のスロットへ戻ります。
   - わざと壊したバンドル（スモークチェックが FAIL する、またはカーネルパニックする）で、ロールバックを実機で確認する手順も用意してください。
5. **データパーティション**
   - `/data` をマウントし、次を永続化してください：Dropbear のホスト鍵（SD を書き直していない限り、スロットを切り替えてもホスト鍵が変わらない）、`/root/.ssh`、ベンチのレポート。
   - 将来の設定データの置き場所も決めてください。
   - rootfs を読み取り専用にするのが理想ですが、規模が大きければ別 PR に分けてください。
6. **配信（開発用）**
   - `scripts/ota-push.sh HOST BUNDLE`（仮称）で、Windows ssh.exe 経由でもバンドルを転送して `rauc install` できるようにしてください。base64 とチェックサム照合の流儀は `deploy-dev.sh` に合わせてください。
   - 再起動はユーザーが明示したときだけ行ってください。
   - 「駐車中のみ」「イグニッションで再起動」は将来 ESP32 で実装するので、今は設計メモに留めてください（`docs/hardware.md`）。
7. **CI とドキュメント**
   - `full-os-build.yml` に、次の検証を追加してください：U-Boot と boot.scr、パーティション数、RAUC と system.conf、バンドルを作れること（使い捨て鍵）。
   - legal-info の想定外の警告がゼロのままであることを確認してください。U-Boot と RAUC のライセンスも legal-info に含まれます。
   - `THIRD_PARTY_NOTICES.md` の部品一覧を更新し、ADR 0003 のフェーズ1の状態を更新してください。
   - ユーザー向けの手順書 `docs/ota.md` を新しく作ってください（初回の書き込み、バンドル作成、送信、ロールバック確認、トラブル対応。日本語の見出しと英語本文の併記が既存の書き方です）。

## 進め方のルール

- `main` に直接 push しないこと（ブランチ保護あり）。作業ブランチから PR を作ってください。**小さな PR に分けて**ください。例：1) U-Boot 経由で1スロットのまま起動する、2) A/B と RAUC、3) ヘルスチェックとロールバック、4) data パーティション、5) 配信スクリプトと手順書。
- 各 PR では、`full-os-build.yml` を `dev` と `bench` の両方で走らせて通してから、ユーザーに実機確認を頼んでください。
- パーティション構成が変わるので、**既存の SD は一度書き直しが必要**だとユーザーに明示してください。
- PR の説明には、変更点、テスト計画（済み・未済のチェックボックス）、実機で確かめる手順を書いてください。
- イメージ、バンドル、ファームウェアを**どこにも公開しない**こと（配布ゲートは未通過）。秘密鍵、Wi-Fi のパスワード、SSH の秘密鍵をコミットしないこと。
- 車両への接続やバスへの送信はしないこと（`docs/safety.md`）。
- 分からないこと（例：Pi 3 での U-Boot の defconfig 名、RAUC の U-Boot 連携の変数名）は推測で断定せず、Buildroot 2025.02.20 のソース（`board/`、`package/rauc`、`boot/uboot`）や公式ドキュメントで確かめてから実装してください。確かめられなかった点は、PR とユーザーへの報告に明記してください。
- 実機の結果（起動時間、更新にかかった時間、ロールバックの挙動）は、`docs/bench-results/` に記録してください。
