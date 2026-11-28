# DashTsumugi

世代を超えて、クルマをつなぐ。

既存車両の純正機能を尊重しながら、スマートフォン連携を追加する軽量・汎用Linuxプラットフォームです。

**Pre-alpha：現在は設計・机上検証段階です。Android Auto、CarPlay、実車連携は未実装・未検証です。実車に取り付けないでください。**

初期開発機は Raspberry Pi 3 Model B+（1GB）、初期対象車種はトヨタ クラウン AWS210 後期ハイブリッドです。車種別アダプターで拡張する方針です。

目標：Android Auto、CarPlay、低遅延描画、車速パルス、GNSS・自律航法、純正画面・音声・操作との統合。スマートフォン側の測位への反映は要検証です。

[英語版](README.md) | [設計](docs/architecture.md) | [ロードマップ](docs/roadmap.md) | [安全](docs/safety.md)

ビルド手順は英語版READMEを参照してください。ライセンスはGPL-3.0です。

## OSイメージ開発

[試作OSの構築手順](docs/os-build.md)を参照してください。配布イメージはまだありません。
