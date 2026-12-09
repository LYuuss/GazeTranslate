# GazeTranslate — Agent-friendly roadmap

Status indicators: `[ ]` not done; `[x]` validated. **Nothing below is marked complete until code and validation evidence exist.**

## Milestone 0 — Runnable skeleton (first Codex task)

- [x] Inspect development environment and note macOS/Xcode availability.
- [x] Create minimal native iOS 18+ SwiftUI app and a test target; do not introduce third-party runtime dependencies.
- [x] Show Start/Stop controls, session status, a sample-frame/text preview area, and a placeholder result area (clearly identified as placeholder).
- [x] Define a minimal sample frame source contract (no actual camera integration yet), with a deterministic fixture input path for later testing.
- [x] Create the pure domain types necessary for future attention-gating (only those immediately exercised by tests).
- [x] Add basic tests for session state transitions and fixture source behavior.
- [x] Document exact local Xcode build/test commands discovered, relevant new files and prerequisites.
- [x] Verify the pure Swift core on Linux and report the macOS verification blocker.

**Done when:** app builds/launches on a supported iOS simulator in a verified Xcode environment; tests pass; no fictitious Meta-device or AI integration is claimed.

The iOS 18+ SwiftUI app and XCTest target are implemented. Start displays an in-memory synthetic sample. The screen labels the preview and translation placeholders. Stop and backgrounding cancel the session and clear the preview. The model skips opening the source if its task was cancelled before it ran, rejects events from earlier runs, and surfaces source errors in the session status.

All 14 Milestone 0 XCTest cases passed using Swift 6.0.3 on Linux. The maintainer subsequently confirmed a successful Xcode build and simulator validation of the app on macOS. [Development guide](../README.md#getting-started)

## Milestone 1 — AttentionGate without OCR or glasses

- [x] Add mock text rectangles with timestamps to sample fixtures.
- [x] Implement selection of a single central region, target association and 1,500 ms dwell.
- [x] Implement reset on instability and 10-second same-target cooldown.
- [x] Add deterministic unit tests for stable, moving, absent, switched and timestamp-disordered regions.
- [ ] Verify the implemented candidate and trigger overlay on an iOS simulator in Debug.

**Done when:** fixtures demonstrate reliably reproducible triggers and non-triggers with no real-time sleeps.

The deterministic fixture tests passed on Linux, including exact dwell and cooldown boundaries, cancellations, and replay triggers at 3,000 ms and 5,000 ms. All 26 XCTest cases passed. The Milestone 1 Xcode build, hosted tests, and visual overlay checks remain pending on macOS. [Development guide](../README.md#getting-started)

## Milestone 2 — Apple Vision detection/recognition

- [ ] Add Apple Vision adapter for text region detection using frame orientation/coordinates correctly.
- [ ] Throttle processing around 2 analyzed frames/s; bound queues and count drops.
- [ ] Perform full text recognition only after an attention trigger.
- [ ] Add sample video/image fixtures and integration tests; log timing metadata only.

**Done when:** a deterministic demo clip produces recognized text only after stable dwell.

## Milestone 3 — Translation + iPhone UX

- [ ] Integrate the Apple Translation framework behind a small adapter.
- [ ] Detect unsupported language pairs or unavailable language resources and show recovery guidance.
- [ ] Default to translating into French; provide target-language configuration if inexpensive.
- [ ] Display the translation and optional AVSpeechSynthesizer output; prevent repeated utterances.
- [ ] Measure stage latency on an actual iPhone.

**Done when:** sample clip → attention event → recognized text → translated text appears on iPhone, with no compulsory network requests.

## Milestone 4 — Meta SDK mock integration

- [ ] Verify current Meta SDK version and official CameraAccess sample before implementing APIs.
- [ ] Add Swift Package Manager dependency and required permissions/Info.plist configurations from the **matching SDK version**.
- [ ] Implement MockDeviceKit-backed FrameSource and test connect/start/stop/error states.
- [ ] Keep recorded fixtures as a fallback whenever hardware/mock integration is unavailable.
- [ ] Add manual setup and troubleshooting instructions.

**Done when:** end-to-end app can be exercised through the official mock flow where supported and sample mode remains usable.

## Milestone 5 — Physical Wayfarer integration

- [ ] Confirm real Wayfarer generation, firmware, Developer Mode and Meta AI pairing.
- [ ] Verify real-device permissions, capture session lifecycle, frame flow and error handling.
- [ ] Run a manual menu/sign translation demo with phone-visible result.
- [ ] Test TTS output on phone and independently check routing to the glasses; do not assume it works.
- [ ] Document capture/background restrictions and real battery, memory and latency observations.

**Done when:** user can manually run a repeatable physical-glasses demo and stop the session cleanly.

## Milestone 6 — Reliability and polish

- [ ] Tune region-tracking and dwell thresholds with representative samples.
- [ ] Reduce repeated/false triggers and battery cost; compare before/after metrics.
- [ ] Make error/permission messages actionable; add a privacy explanation.
- [ ] Record short demo and document known limitations.

**Done when:** tests pass; measured UX metrics and limitations are published transparently.

## Beyond v0.1 (not authorized automatically)

- Model comparisons (PaddleOCR, Core ML, M2M100, fastText) based on documented need.
- Display-capable device support using a separate presentation adapter.
- Android port; wider language coverage; accessible interaction alternatives.
- Potential publication/commercialization after SDK, privacy and market validation.
