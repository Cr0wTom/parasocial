# AGENTS.md — Parasocial Project Rules

## Mission
**Parasocial** is a source-available (PolyForm Noncommercial 1.0.0), privacy-first, **100% zero-backend** ambient AI companion for iOS. It runs directly on iPhone using Apple Intelligence (`FoundationModels`) by default or BYO API keys (OpenAI, Claude, Gemini) stored in iOS Keychain, native on-device speech recognition (`SpeechAnalyzer` + `SFSpeechRecognizer` fallback + Hex keyboard compatibility), local SQLite memory (`LocalMemoryStore`), and local scheduled proactivity (`UNUserNotificationCenter`). *(The legacy Raspberry Pi / Playwright backend is archived on `archive/pi-backend`.)*

## Repository Layout
- `ios/Parasocial/` — Native SwiftUI iOS app (pure SwiftUI + Foundation + Security Keychain + AVFoundation + Speech + UserNotifications + SQLite3 + FoundationModels; zero third-party UI frameworks).
- `design-preview/` — Internal `393×852` HTML/CSS/JS visual QA mirror for headless rendering.
- `scripts/` — Visual rendering (`render_ui_audit.py`) and Swift/UI auditing (`audit_swift.py`).
- `artifacts/` — Rendered UI audit PNGs (`ui_overview.png`, `ui_onboarding.png`, etc.).

## Core Architecture Rules
1. **Pure-iOS Zero-Backend Execution:**
   - All intelligence runs directly on device via `LocalIntelligence.swift` (`FoundationModels` with full `SystemLanguageModel.default.availability` gating, token budgeting, and context rollover) or direct HTTPS calls to **OpenAI**, **Claude**, or **Gemini** using Keychain-stored API keys.
   - **On-Device ASR:** Native iOS 26 `SpeechAnalyzer` + `SpeechTranscriber` (`AssetInventory` managed downloads, zero third-party SDKs, 100% offline, no 1-minute cap) with `#available(iOS 26, *)` fallback to on-device `SFSpeechRecognizer`, plus full Hex keyboard compatibility. Zero simulated `Task.sleep` downloads or dead pickers.
   - **Standalone Memory & Proactivity:** Conversation history, extracted Living User Profile facts (with swipe-to-forget transparency), and local proactive callbacks (`UNUserNotificationCenter` via `LocalProactivityEngine.swift`) persist locally in SQLite / UserDefaults with quiet hours and daily nudge budgets.
2. **4-Slider Personality Schema:** Stored locally as:
   ```json
   {"verbosity": 25, "snark": 70, "proactivity": 40, "warmth": 30}
   ```
   - `verbosity` (0–100): Terse 1-line SMS ↔ detailed paragraphs.
   - `snark` (0–100): Deadpan earnest ↔ dry, sharp sarcasm.
   - `proactivity` (0–100): Silent unless addressed ↔ attentive unsolicited check-ins (scales daily nudge budget `0–8`).
   - `warmth` (0–100): Cold terminal utility ↔ supportive companion.

## iOS Design System — iOS 26 Liquid Glass × *Her* Ambient (Strict)
- **Adaptive Modes (Dark & Bright):**
  - **Dark Canvas:** Warm espresso-obsidian (`#111014`) with soft coral-peach radial ambient glow (`#F07154` / `#F5A36C`). Ink: `#F5F2F0` primary, `#A6A2AA` muted.
  - **Bright Canvas:** Warm sunlit alabaster (`#FBF7F4`) with soft peach-coral ambient wash. Ink: `#18161A` primary, `#6E6A73` muted.
- **Liquid Glass Discipline (No Glass-on-Glass):**
  - Native iOS 26 `GlassEffectContainer`, `.glassEffect(.regular, in:)`, `.glassEffectID`, and `.buttonStyle(.glass)` / `.glassProminent` strictly on **floating navigation, composer, and action controls** (with `#available(iOS 26, *)` fallbacks).
  - Scrolling Feed messages, onboarding options, and System rows sit on **clean, flat, hairline-bordered surfaces** (`0.5pt` border, zero `.ultraThinMaterial` blur on scrolling content cards) for crisp contrast and legibility.
- **Single Living Accent:** Warm coral-to-amber (`#F07154` → `#E85D45` / `#F5A36C`) for the breathing ambient orb (`Idle` / `Listening` / `Thinking`), active mic/toggles, slider fill, and `.glassProminent` primary CTAs.
- **Geometry & Controls:** `18pt–28pt` continuous rounded corners, generous whitespace, zero drop shadows, zero `[ BRACKETED ]` uppercase terminal labels, zero `//` developer prefixes. Dynamic Liquid Glass capsule sliders with 5-point haptics and floating Liquid Glass pill navigation (`Feed` | `Persona` | `System`).
- **Typography:** Clean sans-serif (`SF Pro Display`) in regular/medium/semibold weights (`15–24pt`); `tabular-nums` monospace ONLY for slider numeric readouts and quiet-hour / budget counters.

## Negative Constraints
- NEVER require a backend server, Pi node, or hardcoded API keys.
- NEVER ship simulated `Task.sleep` downloads, placebo pickers, or server/errand UI leftovers.
- NEVER add CocoaPods or third-party SwiftUI UI libraries; keep `ios/Parasocial/` pure SwiftUI + Apple frameworks.
- **Headless Chromium Safety:** When running Chromium headless on ARM64 Linux (`scripts/render_ui_audit.py`), always pass `--no-sandbox --disable-dev-shm-usage`.

## Verification Commands
- Swift/UI audit: `python3 scripts/audit_swift.py`
- Visual UI renders: `python3 scripts/render_ui_audit.py`
- iOS CI (`macos-latest` → `macos-26-arm64`): `.github/workflows/ci.yml` (`swift test` + `xcodebuild` Simulator + `Parasocial-unsigned.ipa`)
