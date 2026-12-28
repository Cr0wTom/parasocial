# BACKLOG.md — Parasocial Roadmap

Legend: `[ ]` Todo · `[~]` In Progress · `[x]` Done · `[!]` Blocked (Circuit Breaker)

## Phase 0 — Control Files
- [x] `P0` — Establish `AGENTS.md`, `DESIGN_RUBRIC.md`, `BACKLOG.md`, `ITERATION_LOG.md`

## Gate 1 — Visual Design Sprint (`T01–T03`)
- [x] `T01` — Build pixel-accurate `393×852` interactive HTML/CSS/JS mirror (`design-preview/`) of the 3 redesigned iOS screens (`Feed`, `Persona`, `System`) + interactive orb & frosted Errand Approval Sheet states
- [x] `T02` — Build `scripts/render_ui_audit.py` to render `artifacts/ui_overview.png` and `artifacts/ui_states.png` via headless Chromium/Playwright
- [x] `T03` — Run ≥ 2 self-critique passes against `DESIGN_RUBRIC.md` until score ≥ 9/10

## Gate 2 — SwiftUI Port & Real Engine Hardening (`T04–T12`)
- [x] `T04` — Port approved `design-preview/` tokens, breathing orb, floating pill nav, frosted errand sheet, and hairline sliders 1:1 into `ios/Parasocial/Sources/ParasocialApp/`
- [x] `T05` — Build `scripts/audit_swift.py` to verify zero brutalist artifacts remain, Swift models match FastAPI OpenAPI schema, and `Info.plist` permissions are complete
- [x] `T06` — Real SQLite + vector memory persistence & semantic recall integration tests (surviving restarts, top-K retrieval)
- [x] `T07` — Real end-to-end audio WebSocket test using generated WAV fixtures (speech + silence) through VAD → chunking → transcription → memory
- [x] `T08` — Tiered LLM router hardening: retries/backoff, timeouts, OpenAI-compat validation, accurate token/USD spend logging, prompt caching support
- [x] `T09` — Gatekeeper & Persona hardening: edge-value slider compilation (0/50/100), proactive nudge cooldown/rate-limiting, resilient JSON parsing
- [x] `T10` — Local mock e-commerce test site (`tests/fixtures/mock_shop/`) + real Playwright E2E checkout pause screenshot (`artifacts/errand_checkout_proof.png`)
- [x] `T11` — Adversarial security tests on approval gate (race conditions, duplicate approvals, tampered payloads, restart recovery)
- [x] `T12` — Enforce hard `MAX_ERRAND_USD` spending cap in backend config and stream structured errand step logs to the UI

## Gate 3 — Security, Pi Performance & Ship Package (`T13–T16`)
- [x] `T13` — Bearer-token auth middleware (LAN/Tailscale safe), CORS config, `/health` + `/ready` probes, structured JSON logging, `.env.example`
- [x] `T14` — Productionize `Dockerfile` (multi-stage, non-root) and `docker-compose.yml` (persistent SQLite volume, Pi-tuned memory limits)
- [x] `T15` — Build and run `scripts/smoke_e2e.py` booting live `uvicorn`, testing every route/WS/errand flow, and measuring Pi RSS memory
- [x] `T16` — Update `README.md` and present final CEO Ship Brief

## Sprint 4 — Native iOS 26 Hardening, Standalone Parity & True Ambient Proactivity

### Gate A — Close Audit FAIL/PARTIAL Items (`S4-01`–`S4-06`)
- [x] `S4-01` — Replace simulated `Task.sleep` download with real iOS 26 `SpeechAnalyzer` + `SpeechTranscriber` (`OnDeviceSpeechService.swift`) + `SFSpeechRecognizer` fallback
- [x] `S4-02` — Harden `LocalIntelligence.swift` (`availability` gating, `<3,000` token budget, session rollover/recovery on `exceededContextWindowSize`/`rateLimited`/`assetsUnavailable`, Keychain BYO fallback)
- [x] `S4-03` — True iOS 26 Liquid Glass refactor (`GlassEffectContainer`, `.glassEffect`, `.buttonStyle(.glass)` / `.glassProminent` strictly on floating nav/composer/CTAs; flat hairline surfaces on scrolling cards; update `design-preview/` + `artifacts/ui_overview.png`)
- [x] `S4-04` — Standalone on-device memory & Living User Profile (`LocalMemoryStore.swift` SQLite persistence across launches + sync hooks)
- [x] `S4-05` — Standalone on-device proactivity (`LocalProactivityEngine.swift` with `UNUserNotificationCenter`, scheduled callbacks, and daily nudge budget)
- [x] `S4-06` — Pin `runs-on: macos-26` in `.github/workflows/ci.yml` & tighten `scripts/audit_swift.py`

### Gate B — Backend & Friend Parity (`S4-07`–`S4-12`)
- [x] `S4-07` — Local owner speaker recognition (`backend/audio/speaker.py`, `POST /voiceprint/enroll`, `GET /voiceprint/status`, WAV tests)
- [x] `S4-08` — Living User Profile, nightly consolidation & entity tracking (`POST /memory/consolidate`, `superseded_by` contradiction tests)
- [x] `S4-09` — True *Her*-style proactivity (delayed callbacks `scheduled_nudges`, VAD silence gating, hourly/daily nudge budgets)
- [x] `S4-10` — Persistent Playwright browser profile (`user_data_dir`) for real-world errands with `AWAITING_APPROVAL` & `MAX_ERRAND_USD` invariants
- [x] `S4-11` — Minimal iOS controls in `System` for voiceprint enrollment, Living User Profile viewer + swipe-to-forget, and quiet hours / nudge budget
- [x] `S4-12` — Expand `scripts/smoke_e2e.py`, benchmark Pi RSS, update `README.md`, and deliver Sprint 4 CEO Ship Brief

## Sprint 5 — *Her*-Inspired First-Run Onboarding Flow
- [x] `S5-01` — Onboarding state & deterministic calibration (`OnboardingProfile`, `OnboardingCalibrator`, `OnboardingStore` + `ParasocialCoreTests`)
- [x] `S5-02` — 5-step Liquid Glass onboarding flow (`OnboardingView.swift` + `AppState` + `ParasocialApp`)
- [x] `S5-03` — Replay onboarding entry point in `System` (`NodeView.swift`)
- [x] `S5-04` — Visual QA mirror & `artifacts/ui_onboarding.png` render + self-critique (`design-preview/` + `scripts/render_ui_audit.py`)
- [x] `S5-05` — Full verification (`pytest`, `ruff`, `audit_swift.py`) & green `macos-26` CI push

## Sprint 6 — Pure-iOS Zero-Backend Pivot & Public Launch Prep
- [x] `S6-01` — Archive `backend/` & `firmware/` to `archive/pi-backend`, add MIT `LICENSE`, scrub Tailscale IPs, update `AGENTS.md` & standalone `scripts/audit_swift.py`
- [x] `S6-02` — Strip backend/errand code & update to 4-slider schema across `ParasocialCore` & `ParasocialApp`
- [x] `S6-03` — Refresh `design-preview/` pure-iOS screens, regenerate `ui_overview.png` + `ui_onboarding.png`, simplify `.github/workflows/ci.yml`
- [x] `S6-04` — Write launch-grade `README.md`, run `audit_swift.py`, push `main`, verify green `macos-26` CI & `.ipa`
