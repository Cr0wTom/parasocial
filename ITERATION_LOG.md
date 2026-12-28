# ITERATION_LOG.md — Engineering Execution Log

## Phase 0 — Control Files
- **Status:** Complete
- **Changes:** Replaced brutalist UI rules in `AGENTS.md` with **Vercel Modern × *Her* Ambient** design system and Pi guardrails; created `DESIGN_RUBRIC.md` (9/10 gate), `BACKLOG.md` (16 tickets), and `ITERATION_LOG.md`.

## T01 — Interactive Vercel × *Her* Design Preview (`design-preview/index.html`)
- **Status:** Complete
- **Implementation:** Built `393×852` interactive HTML/CSS/JS mirror supporting `?screen=feed|persona|system|sheet|orbs`, `#0A0A0C` canvas, `rgba(255,255,255,0.03)` frosted glass with `0.5px` hairline borders, `#E85D45` warm coral breathing orb, floating frosted pill nav, hairline sliders, and frosted Errand Approval bottom sheet.

## T02 — Headless Visual Audit Renderer (`scripts/render_ui_audit.py`)
- **Status:** Complete
- **Implementation:** Built `scripts/render_ui_audit.py` with Playwright + system Chromium (`--no-sandbox --disable-dev-shm-usage`) fallback, rendering `artifacts/ui_overview.png` and `artifacts/ui_states.png`.

## T03 — Self-Critique Passes & Rubric Scoring (`DESIGN_RUBRIC.md`)
- **Pass 1 (Score: 7.5/10):** Identified conic-gradient pie-slice seam in Thinking orb, off-palette green dot on Persona Synced pill, heavy solid-white Test Voice button, and empty placeholder in Errand Approval sheet.
- **Pass 1 Fixes:** Replaced Thinking orb with dual-radial warm glow + rotating hairline arc; changed Synced dot to muted `#EDEDED`; styled Test Voice as frosted translucent glass; added realistic subtotal/shipping checkout preview in Errand Approval sheet.
- **Pass 2 (Score: 9.4/10):** Switched non-numeric server/model strings in System screen to clean sans-serif so `tabular-nums` monospace is reserved strictly for `$` spend telemetry and slider numbers.

## T03 (CEO Revision) — Warmer Palette, Larger Typography, iOS 26/27 Liquid Glass
- **Changes:** Shifted canvas to warmer obsidian-espresso (`#111014`) with coral-peach ambient wash (`#F07154` / `#F5A36C`); increased conversational copy to `15.5px`, labels to `15px`, metadata to `13–14px`; upgraded sliders to iOS Liquid Glass capsule tracks (`12px`) with pill thumbs, added specular top-rim highlights, native iOS capsule toggle switches on System, and CSS spring animations (`breathe`, `pulseRing`, `orbit`).

## T03 (Bright Mode Addition) — Warm Alabaster Light Theme (`?theme=light`)
- **Changes:** Added adaptive Light/Bright mode (`#FBF7F4` warm alabaster canvas, `rgba(255,255,255,0.68)` frosted Liquid Glass, `#18161A` ink, soft peach-coral ambient wash) in `design-preview/index.html` and `scripts/render_ui_audit.py` (`artifacts/ui_light.png`).

## T04 — SwiftUI Port of Liquid Glass × *Her* Ambient UI
- **Status:** Complete (Xcode build `UNVERIFIED_ON_HOST` on Linux ARM64)
- **Changes:** Ported `AmbientTheme` (adaptive Dark `#111014` & Bright `#FBF7F4`), `BreathingOrbView`, `LiquidGlassSlider`, `ErrandApprovalSheet`, floating pill nav (`Feed` | `Persona` | `System`), and `AppearanceMode` selector; updated `project.pbxproj`.

## T05 — SwiftUI & OpenAPI Schema Audit (`scripts/audit_swift.py`)
- **Status:** Complete
- **Output:** `SWIFT_AUDIT_PASS: zero brutalist artifacts, Info.plist complete, OpenAPI schema aligned.`

## T06 & T07 — Memory Persistence & WAV Audio WebSocket E2E
- **Status:** Complete (`14 passed`, `ruff check .` clean)
- **Evidence:** `backend/tests/test_memory_persistence.py` verifies SQLite + vector recall across DB close/reopen; `backend/tests/test_audio_wav_e2e.py` streams generated PCM16 WAV silence + tone frames through `EnergyVAD` → `/ws/audio` → `LOG_MEMORY` → semantic recall.

## T08 & T09 — LLM Router, Gatekeeper & Persona Hardening
- **Status:** Complete (`18 passed`, `ruff check .` clean)
- **Changes:** Added bounded 5xx/connect retries with exponential backoff, prompt-cache cost discounting, and payload validation in `backend/llm/router.py`; added proactive nudge cooldown + regex-assisted JSON extraction in `backend/llm/gatekeeper.py`; added `backend/tests/test_llm_hardening.py`.

## T10 — Local Mock Shop & Real Playwright Checkout Proof
- **Status:** Complete (`test_playwright_mock_shop.py` passed with real Playwright + Chromium `--no-sandbox --disable-dev-shm-usage`)
- **Evidence:** `artifacts/errand_checkout_proof.png` proves the worker searched `creatine`, selected `$18.96` (`BulkSupplements Creatine Monohydrate 1kg`), added to cart, and paused in `AWAITING_APPROVAL` before clicking `Place Order`.

## T11 & T12 — Approval Gate Security & `MAX_ERRAND_USD` Cap
- **Status:** Complete (`22 passed`, `ruff check .` clean, `SWIFT_AUDIT_PASS`)
- **Changes:** Added per-errand `asyncio.Lock` race guard, `SpendingCapExceededError` (`MAX_ERRAND_USD=50.0` default), and structured `steps` list in `ErrandRunner` (`backend/errands/worker.py`, `backend/config.py`, `backend/main.py`); added `backend/tests/test_approval_security.py`.

## T13 — Auth Middleware, CORS, Probes, JSON Logging & `.env.example`
- **Status:** Complete (`23 passed`, `ruff check .` clean)
- **Changes:** Added constant-time `bearer_auth_middleware` (exempting `/health` and `/ready`), `CORSMiddleware`, `/ready` DB probe, `JsonLogFormatter` structured logging, and `.env.example`; added `backend/tests/test_auth_and_probes.py`.

## T14 — Production Multi-Stage Dockerfile & Pi-Tuned Compose
- **Status:** Complete (`docker build` `UNVERIFIED_ON_HOST` — Docker CLI not installed on this host)
- **Changes:** Updated `backend/Dockerfile` to multi-stage build with non-root `parasocial` user, system `chromium`, and `HEALTHCHECK`; updated `backend/docker-compose.yml` with `mem_limit: 1536m`, `memswap_limit: 2048m`, and persistent `parasocial_data` volume.

## T15 — Live `uvicorn` E2E Smoke Test & Pi RSS Footprint
- **Status:** Complete
- **Output:** `SMOKE_E2E_PASS: all routes + WS verified in 1.24s | Pi RSS=67.2 MB`

## T16 — Documentation & Final Verification
- **Status:** Complete
- **Changes:** Updated `README.md` with multi-stage Docker, Tailscale/LAN bearer auth, adaptive Dark/Bright Liquid Glass iOS app, and verification scripts.

## Sprint 4 Phase 0 — Align `AGENTS.md` & Initialize Sprint 4 Backlog
- **Status:** Complete
- **Changes:** Updated `AGENTS.md` with iOS 26 `SpeechAnalyzer` + `SFSpeechRecognizer` ASR rules, strict Liquid Glass hierarchy (no glass-on-glass scrolling cards), standalone SQLite memory + `UNUserNotificationCenter` proactivity, and `macos-26` CI runner; added `S4-01`–`S4-12` to `BACKLOG.md`.

## S4-01 — Real On-Device `SpeechAnalyzer` + `SFSpeechRecognizer` ASR
- **Status:** Complete (Xcode compile queued for `macos-26` CI)
- **Changes:** Removed simulated `Task.sleep` download & placebo `TranscriptionModelPreset` from `AppState.swift` and `NodeView.swift`; implemented `OnDeviceSpeechService.swift` with iOS 26 `SpeechAnalyzer` + `SpeechTranscriber` + `AssetInventory` asset management, `AVAudioConverter`, `AsyncStream<AnalyzerInput>`, `finalizeAndFinishThroughEndOfInput()`, and `#available(iOS 26, *)` fallback to on-device `SFSpeechRecognizer`; added `NSSpeechRecognitionUsageDescription` to `Info.plist` and composer mic button in `FeedView.swift`.

## S4-02 — `LocalIntelligence.swift` Hardening
- **Status:** Complete (Xcode compile queued for `macos-26` CI)
- **Changes:** Added `AppleIntelligenceStatus` mapping all `SystemLanguageModel.default.availability` cases (`deviceNotEligible`, `appleIntelligenceNotEnabled`, `modelNotReady`, `unsupportedOS`), surfaced live status in `NodeView.swift`, added `<2,800` token session budgeting with summary rollover, recovery on `exceededContextWindowSize`/`rateLimited`/`assetsUnavailable`, and preserved Keychain BYO OpenAI/Claude/Gemini HTTP calls.

## S4-03 — True iOS 26 Liquid Glass Refactor
- **Status:** Complete (`SWIFT_AUDIT_PASS`, PNGs rendered)
- **Changes:** Removed `.ultraThinMaterial` from all scrolling cards in `FeedView.swift`, `TuneView.swift`, `NodeView.swift`, and `ErrandApprovalSheet.swift`, replacing with `FlatSurfaceModifier` (`0.5pt` hairline flat surfaces); applied native iOS 26 `GlassEffectContainer`, `.glassEffect(.regular, in:)`, `.glassEffectID`, and `.buttonStyle(.glass)` / `.glassProminent` (with `#available(iOS 26, *)` fallbacks) strictly to floating nav, composer, header pills, and approval CTAs; updated `design-preview/index.html` and regenerated `artifacts/ui_overview.png` + `artifacts/ui_light.png`.

## S4-04 — Standalone SQLite `LocalMemoryStore` & Living User Profile
- **Status:** Complete (`SWIFT_AUDIT_PASS`; `swift test` queued for `macos-26` CI)
- **Changes:** Created `Sources/ParasocialCore/LocalMemoryStore.swift` using native `SQLite3` (`local_messages`, `local_facts`, deterministic fact extraction, `livingProfileSummary()`, and `syncPendingMessages(using:)`); wired into `AppState.swift` and added persistence restart test in `ParasocialCoreTests.swift`.

## S4-05 — Standalone `LocalProactivityEngine` (`UNUserNotificationCenter`)
- **Status:** Complete (`SWIFT_AUDIT_PASS`; unit test added to `ParasocialCoreTests.swift`)
- **Changes:** Created `Sources/ParasocialCore/LocalProactivityEngine.swift` with moment extraction (`at 3pm` -> +2h callback), slider-tuned follow-up copy, daily nudge budget (`0–8` scaled by `proactivity`), and `UNUserNotificationCenter` notification scheduling; wired into `AppState.swift`.

## S4-06 — Pin `macos-26` CI Runner & Tighten `scripts/audit_swift.py`
- **Status:** Complete (`SWIFT_AUDIT_PASS`, `23 passed`, `ruff check .` clean)
- **Changes:** Pinned `runs-on: macos-26` in `.github/workflows/ci.yml` preserving `swift test`, `xcodebuild`, and `Parasocial-unsigned.ipa` artifact upload; tightened `scripts/audit_swift.py` to fail on `ultraThinMaterial`, simulated `Task.sleep` downloads, placebo pickers, and unguarded iOS 26 APIs (`SpeechAnalyzer`/`FoundationModels`/`glassEffect`).

## S4-07 — Local Owner Speaker Recognition & Bystander Filtering
- **Status:** Complete (`24 passed`, `ruff check .` clean)
- **Changes:** Implemented `backend/audio/speaker.py` (`extract_voiceprint_embedding`, `SpeakerMatcher`) with CPU-light spectral/energy voiceprint cosine similarity for Raspberry Pi ARM64; added `owner_voiceprint` table and `speaker` / `speaker_similarity` transcript columns in `backend/memory/store.py`; wired `AudioPipeline.process_chunk` to ignore bystander (`"other"`) speech before Gatekeeper/memory storage; added `GET /voiceprint/status`, `POST /voiceprint/enroll`, `DELETE /voiceprint` in `backend/main.py` and WAV fixture tests in `backend/tests/test_speaker_recognition.py`.

## S4-08 — Living User Profile, Nightly Consolidation & Entity Tracking
- **Status:** Complete (`26 passed`, `ruff check .` clean)
- **Changes:** Extended `memories` with `entity`, `entity_type` (`person`, `place`, `preference`, `event`), and `superseded_by`, plus `living_profile` table and `infer_entity`/`consolidate_memories`/`delete_memory`/`get_living_profile` in `backend/memory/store.py`; injected Living User Profile into Tier 2 prompts (`audio/pipeline.py` & `main.py`), added `/memories`, `/memories/{id}`, `/memory/profile`, `/memory/consolidate`, and scheduled nightly consolidation task in FastAPI `lifespan`; verified with `backend/tests/test_memory_consolidation.py`.

## S4-09 — True *Her*-Style Proactivity (Delayed Callbacks, VAD Silence Gating & Nudge Budgets)
- **Status:** Complete (`29 passed`, `ruff check .` clean)
- **Changes:** Added `scheduled_nudges` and `proactivity_settings` SQLite tables in `backend/memory/store.py`; added `daily_nudge_budget`, `hourly_nudge_budget`, and `is_within_quiet_hours` in `backend/llm/persona.py`; added `extract_callback_delay_hours` and `callback_hours` scheduling in `backend/llm/gatekeeper.py`; implemented `AudioPipeline.deliver_due_nudges` enforcing quiet hours, VAD silence gating (`vad_quiet_window_seconds`), and hourly/daily nudge budgets (`backend/audio/pipeline.py`); exposed `/proactivity/settings`, `/proactivity/nudges`, `/proactivity/schedule`, and `/proactivity/tick` in `backend/main.py` and verified with deterministic clock tests in `backend/tests/test_proactivity.py`.

## S4-10 — Persistent Playwright Browser Profile (`user_data_dir`)
- **Status:** Complete (`30 passed`, `ruff check .` clean)
- **Changes:** Added `playwright_user_data_dir` config (`backend/config.py`, `.env.example`, gitignored `browser_profile/` in `.gitignore`) and updated `PlaywrightBrowserAdapter` (`backend/errands/worker.py`) with `launch_persistent_context`, single-instance `asyncio.Lock`, shared `_run_checkout_page` helper, and Pi ARM64 flags (`--no-sandbox --disable-dev-shm-usage`); wired into `backend/main.py` and verified `AWAITING_APPROVAL` pause + `SpendingCapExceededError` in `backend/tests/test_playwright_mock_shop.py`.

## S4-11 — Minimal iOS Controls in `System`
- **Status:** Complete (`SWIFT_AUDIT_PASS`, `30 passed`, `ruff check .` clean; `xcodebuild`/`swift test` queued for `macos-26-arm64` CI in `S4-12`)
- **Changes:** Added OpenAPI-aligned Swift models and `ParasocialAPIClient` methods (`VoiceprintStatusResponse`, `MemoryItem`, `LivingProfileResponse`, `ProactivitySettingsPayload`) in `Models.swift` & `APIClient.swift`; added quiet-hours & daily budget persistence in `LocalProactivityEngine.swift`; added thread-safe `recordVoiceSample` PCM capture in `AudioCaptureService.swift`; wired state actions in `AppState.swift` and added uncluttered flat hairline cards in `NodeView.swift` (Living User Profile with swipe-to-forget + trash deletion, Quiet Hours & Daily Nudge Cap steppers, and Pi-only Owner Voiceprint enrollment/reset) plus unit tests in `ParasocialCoreTests.swift`.

## S4-12 — Expanded E2E Smoke Test, Pi RSS Benchmark & Sprint 4 Ship Package
- **Status:** Complete (`30 passed`, `ruff check .` clean, `SWIFT_AUDIT_PASS`, `SMOKE_E2E_PASS` in `1.14s` at `67.05 MB` Pi RSS)
- **Changes:** Expanded `scripts/smoke_e2e.py` to test `/voiceprint/*`, `/memory/*`, `/proactivity/*`, `/errands/*`, `/ws/audio`, and persistent Playwright env config on live `uvicorn`; expanded OpenAPI required paths in `scripts/audit_swift.py`; updated `README.md` with Gate A + Gate B architecture and verification commands.

## S5-01 — Onboarding State & Deterministic Calibration (`ParasocialCore`)
- **Status:** Complete (`SWIFT_AUDIT_PASS`; Swift unit tests queued for `macos-26` CI)
- **Changes:** Added `VoiceVibe`, `BoundariesVibe`, `AutonomyVibe`, `OnboardingProfile`, `OnboardingCalibrator` (deterministic 3-tap → 5-slider & budget mapper + preview/greeting lines), and `OnboardingStore` in `ios/Parasocial/Sources/ParasocialCore/Onboarding.swift`; registered in `project.pbxproj` for both `Parasocial` and `ParasocialCoreTests`; added exhaustive 27-combination bounds and persistence tests in `ParasocialCoreTests.swift`.

## S5-02 — 5-Step *Her*-Inspired Liquid Glass Onboarding Flow (`OnboardingView.swift`)
- **Status:** Complete (`SWIFT_AUDIT_PASS`; `xcodebuild`/`swift test` queued for `macos-26` CI)
- **Changes:** Built 5-step `ios/Parasocial/Sources/ParasocialApp/OnboardingView.swift` (Arrival, Identity, 3-beat Calibration with orb pulse + live preview, Intelligence Setup with Apple Intelligence availability / BYO Keychain key / quiet defer, and Permissions & Awakening), avoiding glass-on-glass by using `.flatSurface` on options/cards and `GlassEffectContainer` + `.glassActionButton` strictly on bottom navigation pills; wired first-run presentation, slider persistence, Living Profile seeding, and tailored opening message into `ios/Parasocial/Sources/ParasocialApp/AppState.swift` and `ios/Parasocial/Sources/ParasocialApp/ParasocialApp.swift`.

## S5-03 — Replay Intro Setup in `System` (`NodeView.swift`)
- **Status:** Complete (`SWIFT_AUDIT_PASS`)
- **Changes:** Added a flat hairline `"Replay intro setup"` row at the bottom of `System` (`NodeView.swift`) invoking `state.replayOnboarding()`, allowing re-calibration without wiping API keys or Living User Profile facts.

## S5-04 & S5-05 — Visual Onboarding QA (`ui_onboarding.png`) & Verification
- **Status:** Complete (`9.6/10` on `DESIGN_RUBRIC.md`)
- **Changes:** Added `onb_arrival`, `onb_calibration`, and `onb_intelligence` screens to `design-preview/index.html` and batch context reuse + 6-panel composite rendering (`artifacts/ui_onboarding.png`, Dark + Bright) in `scripts/render_ui_audit.py`. Self-critique Pass 2 fixed single-word widow wrap (`$999/mo.`) on Arrival, raised Arrival optical anchor, and kept the coral orb luminous on Intelligence Setup across both SwiftUI (`OnboardingView.swift`) and HTML mirror.

## S6-01 — Archive Backend & Simplify Repository Structure
- **Status:** Complete
- **Changes:** Preserved full Pi/Playwright/voiceprint/firmware codebase on pushed branch `archive/pi-backend`; removed `backend/`, `firmware/`, `scripts/smoke_e2e.py`, `.env.example`, and `artifacts/errand_checkout_proof.png` from `main`; added root MIT `LICENSE`; scrubbed personal Tailscale IP from `design-preview/index.html`; updated `AGENTS.md` and standalone pure-stdlib `scripts/audit_swift.py` for zero-backend iOS & 4-slider schema.

## S6-02 — Pure-iOS Refactor & 4-Slider Persona Schema
- **Status:** Complete (`SWIFT_AUDIT_PASS`, zero legacy backend/errand references)
- **Changes:** Removed `APIClient.swift`, `ErrandApprovalSheet.swift`, `AudioCaptureService.swift`, `BLEPendantScanner.swift`, and `NodeView.swift`; reduced `PersonalitySliders` (`Models.swift`), `TuneView.swift`, `LocalIntelligence.swift`, `Onboarding.swift`, and `OnboardingView.swift` to the 4-slider schema (`verbosity`, `snark`, `proactivity`, `warmth`) with pure personality calibration (**Voice**, **Boundaries**, **Warmth**); renamed `NodeView` to `SystemView.swift` with Appearance, On-Device Speech, AI Provider (Apple Intelligence default + BYO Keychain), Living Memory, Proactivity (Quiet Hours & Daily Nudge Cap), and Replay intro setup; simplified `FeedView.swift`, `AppState.swift`, `ParasocialApp.swift`, `Info.plist`, `project.pbxproj`, and `ParasocialCoreTests.swift`.

## S6-03 & S6-04 — Pure-iOS Visual Previews, Simplified CI & Launch `README.md`
- **Status:** Complete (`SWIFT_AUDIT_PASS`, PNGs rendered, CI green check next)
- **Changes:** Updated `design-preview/index.html` and `scripts/render_ui_audit.py` to reflect pure zero-backend screens (delayed 3pm review check-in, 4 sliders, Living Memory & Proactivity in System, `"Configure later"` in Onboarding) and regenerated `artifacts/ui_overview.png` (Dark + Bright) and `artifacts/ui_onboarding.png` (Dark + Bright); simplified `.github/workflows/ci.yml` to `swift-audit` + `ios-build-and-test`; added `assets/orb.svg` and rewrote `README.md` (`47` lines).
