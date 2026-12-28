# Contributing to Parasocial

Thanks for wanting to make Parasocial better.

## Local Build Setup

1. Open [Parasocial.xcodeproj](ios/Parasocial/Parasocial.xcodeproj) in Xcode (iOS 26+ SDK).
2. Copy [Config.example.xcconfig](ios/Parasocial/Config.example.xcconfig) to `ios/Parasocial/Config.local.xcconfig` (`Config.local.xcconfig` is gitignored).
3. Add your Apple `DEVELOPMENT_TEAM` and custom `PRODUCT_BUNDLE_IDENTIFIER` inside `Config.local.xcconfig`.
4. Before opening a PR:
   - Keep `ios/Parasocial/` **100% pure SwiftUI + Apple frameworks** (no CocoaPods, SPM third-party UI libraries, or external servers).
   - Follow the **iOS 26 Liquid Glass** hierarchy: `.glassEffect` / `GlassEffectContainer` strictly on floating navigation, composer, and action controls; flat `0.5pt` hairline surfaces on scrolling cards.
   - Guard iOS 26 APIs (`SpeechAnalyzer`, `FoundationModels`, `GlassEffectContainer`, `.glassEffect`, `.safeAreaBar`) behind `#available(iOS 26.0, *)`.
   - Verify your changes pass locally:
     ```bash
     python3 scripts/audit_swift.py
     ```

## Contributor License Agreement (CLA)

Parasocial's source code is licensed under [PolyForm Noncommercial 1.0.0](LICENSE), while official maintainer builds may also be distributed on the Apple App Store. By submitting a pull request, you agree that:

- Your contribution is your original work (or you have the legal right to submit it).
- You **retain full copyright** to your contribution.
- You grant the Parasocial maintainer a perpetual, worldwide, non-exclusive, royalty-free, irrevocable license to use, modify, reproduce, distribute, and relicense your contribution—including in official Parasocial builds and App Store releases—while your public contribution also remains available under this repository's license.

## Name & Artwork Exclusion

The **Parasocial** name and coral orb artwork (`docs/orb.png`, app icon assets, and visual identity) are **excluded** from the code license and may not be used to brand forks, redistributions, or derivative apps without written permission.
