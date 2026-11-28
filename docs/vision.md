# Product vision / プロジェクト理念

**Keep your car. Upgrade your drive. / 愛車はそのまま、ナビを新しく。**

DashTsumugi aims to make modern infotainment affordable for older vehicles, especially those with integrated factory navigation that cannot readily be replaced. Reuse OEM displays and preserve original functions. Aim for responsiveness and convenience comparable to modern vehicles, not feature parity with every vehicle or a safety certification claim.

## Core priorities

1. Wired Android Auto and Apple CarPlay feasibility, including touch, sound, microphone and reliable connection.
2. Low-latency rendering, fast startup, automatic reconnection, then wireless projection.
3. Affordable, reversible OEM integration with independent hardware fallback and vehicle-specific adapters. AWS210 is the initial target; generic HDMI is the bench baseline.
4. Buildroot-based flashable images, first-run setup, recovery and audited release artifacts.
5. Vehicle speed and GNSS/dead reckoning for navigation where phone-side support is demonstrated.

## Optional extensions (not core release blockers)

- Media: local music and supported audio sources; driver-visible video only when securely parked, with unknown or stale park status denying playback. Do not bypass projection or DRM restrictions.
- Vehicle Insights: hybrid energy flow, fuel/electric consumption and trip history.
- Navigation: independent native navigation and advanced positioning research.
- Camera and ADAS research: isolated, advisory-only perception and warnings, initially bench/offline. No steering, brake, or propulsion actuation. No reliance on experimental warnings for driving safety; separate validation and applicable legal review before deployment.

Extensions should be disabled by default unless selected, and must not degrade projection, OEM fallback or startup. Separate hardware can be used for expensive perception tasks. No mandatory cloud service, telemetry or subscription is planned for the core; third-party services and hardware may have costs.

## 日本語

純正マルチを交換しづらい車でも、手頃な費用で現行車に近い快適なナビ・音楽・通話環境を目指す。最優先はスマートフォン連携。燃費・ハイブリッド表示、停車中の動画、カメラ、ADASの研究は独立拡張とし、基本機能の性能や安全性を損なわない。ADASは当面警告・情報表示の研究に限定し、車両制御は対象外とする。すべて開発目標であり、実車対応は未検証。
