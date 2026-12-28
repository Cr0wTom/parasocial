<div align="center">
  <img src="docs/orb.png" width="88" alt="Parasocial orb" />
  <h1>Parasocial</h1>
  <p><strong>Always listening. $0/mo. Like real friends do.</strong></p>
  <p>
    iOS 26+ &middot; Pure SwiftUI &middot; On-Device &middot;
    <a href="LICENSE">PolyForm Noncommercial 1.0.0</a>
  </p>
</div>

<br />

<table>
  <tr>
    <td align="center"><img src="docs/screen-arrival.png" width="220" alt="Arrival" /><br /><sub>Just open it</sub></td>
    <td align="center"><img src="docs/screen-sliders.png" width="220" alt="Personality" /><br /><sub>Tune the vibe</sub></td>
    <td align="center"><img src="docs/screen-intelligence.png" width="220" alt="Intelligence" /><br /><sub>$0 local or BYO key</sub></td>
  </tr>
</table>

## What's inside

* **On-device by default:** iOS 26 `SpeechAnalyzer` + `FoundationModels`. Add your own API key only if you want heavier cloud models.
* **Private memory:** Local SQLite store. No accounts, no backend, no telemetry.
* **Four sliders:** `Verbosity`, `Snark`, `Proactivity`, and `Warmth`.
* **Quiet check-ins:** Local notifications (`UNUserNotificationCenter`) with Quiet Hours and a daily cap.

## Build it yourself

1. Open `Parasocial.xcodeproj` in Xcode (iOS 26+ SDK).
2. Copy `Config.example.xcconfig` to `Config.local.xcconfig` and add your signing team and bundle ID.
3. Run on an Apple Intelligence-capable iPhone (or plug in a BYO API key).

*(Unsigned `.ipa` builds are published on the **Releases** page and via GitHub Actions for sideloading.)*

> This project is vibecoded. The full code is right here to read—if you aren't comfortable with that, don't use it.

## License

**Source-available, not MIT.**

Parasocial's code is licensed under [PolyForm Noncommercial 1.0.0](LICENSE)—free to read, build, modify, fork, and use for personal, educational, or nonprofit purposes. Commercial use, resale, or hosted clones aren't allowed without written permission.

The **Parasocial** name and coral orb artwork are excluded from the code license.

If you open a PR, read `CONTRIBUTING.md` first (lightweight CLA so community fixes can ship in official App Store builds).
