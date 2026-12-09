# AGENTS.md — GazeTranslate instructions for Codex

This file is an **operational contract** for any coding agent contributing to GazeTranslate. Read `README.md`, `docs/PRODUCT_SPEC.md`, and `docs/ROADMAP.md` before implementing features. Read `docs/ORIGINAL_SPEC_FR.md` for the original idea; the revised requirements take precedence where hardware facts or unverified technical assumptions differ.

## 0. Mission

Build a **small, reliable, testable Swift/iOS proof of concept** of attention-triggered camera text translation. The first target device is the maintainer's **Ray-Ban Meta Wayfarer (non-display glasses)** with an iPhone companion app. The user should be able to start a session, look toward one written text region, and receive a French translation on the iPhone, optionally with spoken feedback.

Do **not** turn the project into a general AR app, a complex server platform, or a demo that falsely claims eye tracking.

## 1. Non-negotiable facts and constraints

1. **Hardware:** regular Ray-Ban Meta Wayfarer has no in-lens display. Do not call Display APIs for this target. Design an output interface that could support Meta Ray-Ban Display separately in the future.
2. **Attention ≠ eye tracking:** no true eye-position signal is assumed. The MVP uses video-derived text-region stability and central position as a **head-dwell proxy**; IMU is optional only if the supported SDK offers it on the actual model. Never infer gaze coordinates from gyro data alone.
3. **Camera:** use the official Meta Device Access Toolkit for real-glasses capture. Prefer documented public APIs over guesses. Respect camera session lifecycle and permissions. Do not imply indefinite background camera processing is supported.
4. **SDK API:** confirm symbols and versions against the **official current Meta docs and samples**. As of the initial instructions (2026-12-09), the changelog lists iOS DAT **1.1.1 (2026-12-08)**, but check package availability before pinning. Refer to `https://github.com/meta/meta-wearables-dat-ios`, especially `samples/CameraAccess/`, and the SDK's own `AGENTS.md` or official Codex plugin guidance.
5. **Environment:** iOS 18+ is the proposed app minimum for Apple Translation. Check actual availability and language/model support. The official Meta sample's Xcode/Swift prerequisites must be respected; do not make up compilation results on a machine without Xcode.
6. **Offline-first:** prefer Apple Vision, Translation, and speech synthesis where supported. Do not add cloud APIs, trackers, private data collection, or heavy ML models by default.
7. **Privacy:** never persist camera frames, raw OCR text, or translation history without an explicit user-facing feature and maintainer approval. Never log personal text, images, or credentials.
8. **Control:** do not push, merge, publish a release, change app signing, add paid services, or make major architecture changes without explicit approval. Local commits on an authorized working branch are fine.

## 2. Source of truth (priority order)

1. The latest explicit maintainer request.
2. This `AGENTS.md` and `docs/PRODUCT_SPEC.md`.
3. `docs/ROADMAP.md` and milestone acceptance criteria.
4. Official SDK documentation, Apple framework references, and the project's compiled API surface.
5. `README.md` for general positioning.
6. `docs/ORIGINAL_SPEC_FR.md` as the **historical** specification.

When a source conflicts with confirmed device behavior or an official SDK API, **document the conflict**, prefer reality, and update the technical specification appropriately. Do not silently overwrite the original specification.

## 3. Engineering practices

- Use **Swift** and **SwiftUI** for the iOS app. Avoid speculative external dependencies.
- Favor small, comprehensible modules, protocols, dependency injection, and explicit error states; avoid unnecessary clean-architecture ceremony.
- Isolate external frameworks behind adapters. Keep domain logic (attention tracking, cooldown, selection) independent of UIKit, SwiftUI, Meta SDK, and the system clock.
- Define a `FrameSource` abstraction with a deterministic recorded-frame adapter, then MockDeviceKit, then the official physical glasses source.
- Isolate `TextDetector`, `TextRecognizer`, `TranslationService`, and `SpeechOutput` behind narrow contracts only where actual implementation needs them.
- Use Swift structured concurrency where appropriate; cancel tasks cleanly on stop, permission loss, or app lifecycle changes.
- Bound the frame queue (e.g., keep the latest frame; drop stale ones). Never accumulate camera frames indefinitely.
- Avoid overlapping heavy OCR/translation jobs; make long-running tasks cancellable.
- Treat frame and region coordinates explicitly (normalized vs pixels, aspect fit/fill, image orientation); test transforms.
- Track text regions over time. Do not claim stable target based on a single bounding box or a simplistic gaze vector.
- Use an injectable monotonic clock for the dwell timer; tests must not sleep in real time.
- Give UI states clear names: idle, requesting permission, connecting, streaming, candidate text, translating, displaying result, failed/stopped.
- Do not introduce analytics, backend services, databases, user accounts, or networking without a demonstrated requirement.

## 4. AttentionGate behavior (MVP contract)

Default parameters, adjustable after tests:

- Sampling target: about 2 **processed** frames/s; camera capture FPS depends on supported SDK configuration.
- Candidate region: a text detection that meets configurable minimum quality and overlaps a configurable central zone.
- Stability: same tracked region persists for **at least 1,500 ms** without an interruption. Use timestamps and a matching criterion (e.g. geometry overlap plus proximity); define and test disappearance/target-switch handling.
- Only one candidate can be active at a time in v0.1.
- OCR recognition/translation begins only when the gate fires.
- Do not re-trigger the same region/content within **10 seconds**; ensure new text can trigger.
- Clear or pause state on stream interruption, user stop, app state restrictions, or permission loss.

Do not treat 200 px² region area, 0.7 confidence, 640×480, 2fps, or 500ms latency as guaranteed sensor or model behavior; these are tunable hypotheses from the original idea.

## 5. Required tests

At minimum, test:

- No text, off-center text, unstable text, and text disappearing before 1,500ms => no trigger.
- Stable centered text for <1,500ms => no trigger; crossing threshold => exactly one trigger.
- Changing target resets/updates dwell tracking correctly.
- Same-target cooldown blocks a repeat for 10 seconds; a genuinely new region/text can trigger.
- Duplicate or out-of-order frame timestamps are handled safely.
- Stop/cancel/permission denial/unexpected disconnect prevents late results from leaking into the UI.
- Only one expensive recognition/translation operation runs at a time; frames are dropped when necessary.
- Unsupported language pair or missing downloaded translation resources presents an actionable state instead of failing silently.
- Sample-frame fixture reproduces the complete flow in deterministic integration tests.

Do not claim these tests pass unless you ran them and captured results. If the environment lacks macOS/Xcode, identify exactly what could and could not be verified and keep platform-specific integration honest.

## 6. Codex execution protocol

For each task:

1. **Inspect first:** identify the current repo state, relevant files, developer environment, and next uncompleted milestone. Read real APIs rather than inferring them from names.
2. **Describe briefly:** name the scoped task, planned files, and validation strategy. Only ask for a decision if blocked by a truly consequential missing input.
3. **Implement one vertical slice:** introduce the minimum useful functionality; keep it buildable. Do not scaffold every future feature.
4. **Test:** run available tests, formatting/lint commands if configured, and build when a compatible Xcode environment is present. If not, explain the limitation without fabricating success.
5. **Document:** update `README.md`, relevant spec/roadmap items, and any newly required setup steps. Explain the role of every newly introduced file/folder and any new tool or dependency.
6. **Report:** summarize changed files, behavior, tests actually run and outcomes, assumptions, remaining blockers, and the next recommended task.
7. **Stop:** do not automatically execute additional milestones, rewrite the repository, or merge to `main` without the maintainer's direction.

For each authorized milestone, create a dedicated feature branch from the current `origin/main`, add tests, and commit the implementation and documentation. Push the feature branch and open a pull request targeting `main` for maintainer review. Include validation results and pending checks. The maintainer controls merges to `main` and major architectural decisions.

Do not change unrelated files. Do not add a dependency merely to save a few lines of code. Never hide a failing test, delete a test to make the suite green, or use TODO stubs as if they were implemented features.

## 7. First task

Read `CODEX_START_HERE.md`. **Milestone 0** builds the minimal runnable iOS skeleton with a sample-frame source and a testable domain foundation; real glasses integration comes later.

## 8. Official references

- Meta DAT iOS: https://github.com/meta/meta-wearables-dat-ios
- Meta DAT sample camera app: https://github.com/meta/meta-wearables-dat-ios/tree/main/samples/CameraAccess
- Meta wearable developer docs: https://wearables.developer.meta.com/docs/develop/
- Apple Vision: https://developer.apple.com/documentation/vision
- Apple Translation: https://developer.apple.com/documentation/translation
- Apple AVSpeechSynthesizer: https://developer.apple.com/documentation/avfaudio/avspeechsynthesizer
