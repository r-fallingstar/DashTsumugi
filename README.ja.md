<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/logo/dashtsumugi-logo-dark.svg">
    <img alt="DashTsumugi — Open Automotive Platform" src="assets/logo/dashtsumugi-logo-light.svg" width="560">
  </picture>
</h1>

<p align="center"><b>愛車はそのまま、ナビを新しく。</b><br>Keep your car. Upgrade your drive.</p>

純正マルチの交換が難しい車両でも、純正画面と機能を維持しながら、手頃な価格で現行車に近い快適なナビ・音楽・スマートフォン連携を目指す軽量・汎用Linuxプラットフォームです。

**Pre-alpha：現在は設計・机上検証段階です。Android Auto、CarPlay、実車連携は未実装・未検証です。実車に取り付けないでください。**

試作OSイメージは Raspberry Pi 3 Model B+ 実機での起動を確認済みです（[記録](docs/bench-results/2026-11-29-rpi3bplus.md)）。

初期開発機は Raspberry Pi 3 Model B+（1GB）、初期対象車種はトヨタ クラウン AWS210 後期ハイブリッドです。車種別アダプターで拡張する方針です。

目標：Android Auto、CarPlay、低遅延描画、車速パルス、GNSS・自律航法、純正画面・音声・操作との統合。スマートフォン側の測位への反映は要検証です。

[英語版](README.md) | [設計](docs/architecture.md) | [ロードマップ](docs/roadmap.md) | [安全](docs/safety.md)

スマートフォン連携を最優先とし、停車中の動画、燃費・ハイブリッド情報、カメラ・ADAS研究は独立した拡張として扱います。[プロジェクト理念](docs/vision.md)を参照してください。

ビルド手順は英語版READMEを参照してください。ライセンスはGPL-3.0です。

## OSイメージ開発

[試作OSの構築手順](docs/os-build.md)を参照してください。配布イメージはまだありません。
