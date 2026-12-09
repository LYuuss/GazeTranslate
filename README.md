# GazeTranslate

> **Look at text. Understand it. Without asking.**

GazeTranslate is an experimental iOS companion app for Meta smart glasses. It explores **attention-triggered translation**: when a wearer appears to dwell on written text, the app recognizes and translates it without requiring a spoken translation command or a button press.

The central challenge is **when to translate**, not merely **how to translate**.

**Status:** early-stage personal project / proof of concept. Not a released product. No performance, battery-life, background-operation, or hardware compatibility claims have been validated by this repository yet.

## Problem

Conventional camera translators require an explicit action: open an app, select text, or say “translate this.” In everyday situations—menus, signs, labels, instructions—the intent to understand text may be conveyed by sustained attention.

GazeTranslate investigates whether an inexpensive, non-invasive **head-dwell heuristic** can make translation feel more natural, while avoiding distracting false triggers.

## Supported hardware and output

**Primary test hardware:** Ray-Ban Meta **Wayfarer (non-display model)**, generation to be confirmed on-device. Meta's Device Access Toolkit supports Ray-Ban Meta Gen 1 and Gen 2, subject to the actual model, firmware, app registration, permissions, and SDK capabilities.

**Important distinction:** regular Ray-Ban Meta Wayfarer glasses **do not contain an in-lens display**. They are **not** Meta Ray-Ban Display.

| Experience | Initial project target |
| --- | --- |
| Camera input | Meta glasses through the official SDK; simulated/video input during development |
| Translation text | iPhone screen |
| Spoken translation | iPhone speech synthesis; optional output through glasses if iOS audio routing supports it in testing |
| In-lens overlay | **Not supported on current Wayfarer hardware**; possible future device-specific adapter |
| Direct eye tracking | **Not available as an established input**; never claim it works |
| Autonomous always-on background processing | **Not assumed**; investigate and document actual iOS/SDK lifecycle restrictions |

## Core idea

```text
Wearable camera / recorded video / mock source
                    |
          Frame acquisition
                    |
        Throttled text detection
                    |
     Text-region tracking across frames
                    |
     AttentionGate (head-dwell proxy)
            1.5 s stable region
                    |
       Text recognition (OCR)
                    |
        On-device translation
                    |
        iPhone visual result
           + optional TTS
```

The attention gate is deliberately named **head-dwell**, not “gaze tracking.” A stationary or centered text region is only a proxy for attention; head orientation and eye direction are not equivalent.

## MVP scope

1. Build an iOS app with a clear Start/Stop translation session control.
2. Support a **recorded-video/sample-frame source** from day one, so the core pipeline can be tested without connecting glasses.
3. Integrate Meta's **MockDeviceKit**, then the real Wayfarer camera, through interchangeable sources.
4. Identify and track a single candidate text region near the center of the image.
5. Trigger OCR only after approximately **1,500 ms** of continuous stability.
6. Translate into French (configurable target language later); show the translation on the phone and optionally read it aloud.
7. Apply a **10-second cooldown** to the same tracked region/content; reset appropriately if the target changes.
8. Instrument latency and false triggers; provide deterministic unit tests and a reproducible demo.

### Explicitly out of scope for v0.1

- True eye tracking or precision gaze inference from the IMU.
- An AR overlay on standard Ray-Ban Meta Wayfarer.
- A background service that silently captures the camera indefinitely.
- Automatic cloud image upload, permanent video storage, or mandatory accounts.
- Speech-to-speech conversation translation, multiple simultaneous regions, or a complex backend.
- Heavy OCR/NMT models until simpler native solutions are measured and found insufficient.

## Technology choices (initial)

| Technology | Why it is used |
| --- | --- |
| **Swift** | Primary programming language for the iOS app and testable domain logic. |
| **SwiftUI** | Declarative iPhone UI for preview, session status, results, and settings. |
| **Meta Wearables Device Access Toolkit (DAT)** | Official device integration, camera sessions, permissions, and mock device support. |
| **Apple Vision** | Detect text regions and recognize printed text from frames. |
| **Apple Translation** | Preferred on-device translation where language-pair/device support and model availability allow it. |
| **AVSpeechSynthesizer** | Local text-to-speech, with audio routing verified on the actual iPhone/glasses. |
| **XCTest / Swift Testing** | Automated logic tests; use the most appropriate test framework supported by the project. |

The initial iOS deployment target is **iOS 18+** to use Apple's Translation framework. Check the installed Xcode, Swift toolchain, SDK release, and actual test iPhone before locking versions. The official CameraAccess sample currently documents Xcode 26.4+, Swift 6.3+, and iOS 17.2+ for the Meta SDK; this project may require a newer iOS version than the sample because of Translation.

**Not default dependencies:** PaddleOCR, M2M100, fastText, Core ML model conversions, or a Google Translate cloud fallback. These are exploratory options from the original proposal, not MVP requirements. Add them only after a measured, documented need and explicit approval.

## Proposed project layout

The directories below are the **target structure**, not a claim that implementation already exists:

```text
GazeTranslate/
├── README.md                      # Public overview and setup guidance
├── AGENTS.md                      # Project instructions for Codex
├── CODEX_START_HERE.md            # Copy/paste first task for Codex
├── docs/
│   ├── ORIGINAL_SPEC_FR.md        # Unmodified original product idea
│   ├── PRODUCT_SPEC.md            # Hardware-aware, testable MVP requirements
│   └── ROADMAP.md                 # Ordered work and acceptance checks
├── GazeTranslate/                 # iOS application target (created in milestone 0)
│   ├── App/                       # Entry point, dependency composition
│   ├── Features/                  # Screens and user interactions
│   ├── Domain/                    # AttentionGate, models, state transitions
│   ├── Camera/                    # FrameSource adapters: samples, mock, real SDK
│   ├── Vision/                    # Text detection and OCR adapters
│   ├── Translation/               # Translation abstraction and implementation
│   ├── Speech/                    # TTS and audio-session behavior
│   └── Support/                   # Configuration, errors, diagnostics
├── GazeTranslateTests/            # Automated unit/integration tests
└── GazeTranslate.xcodeproj/       # Xcode project; created by Codex on macOS
```

Keep the structure proportionate to the codebase. Do **not** create empty classes or folders solely to mirror this diagram.

## Getting started

### Requirements

- A Mac with a compatible installation of **Xcode** (Apple's iOS IDE and build tools).
- An **iPhone running iOS 18+** for device testing.
- The **Meta AI** companion app, paired Ray-Ban Meta glasses, and Developer Mode enabled in the companion app for on-device SDK testing.
- Apple signing/development-team configuration for installation on a real iPhone.
- **Swift Package Manager (SPM)**, Xcode's built-in Swift dependency manager; no third-party package manager is required for the initial build.

### When the application skeleton exists

1. Open `GazeTranslate.xcodeproj` in Xcode.
2. Resolve packages; the Meta SDK package URL is `https://github.com/meta/meta-wearables-dat-ios`.
3. Select an iPhone simulator for sample-video and pure software tests.
4. Select a physical iPhone, set a personal bundle identifier and signing team, then follow Meta's official registration and permissions flow for the glasses.
5. Run the tests and select either the sample source or a connected device source.

**At the moment, this repository contains project documentation only.** Follow `CODEX_START_HERE.md` for the first implementation task rather than expecting an app to build immediately.

### Why MockDeviceKit?

Meta's mock toolkit simulates wearable-device states, permissions and streaming behavior. It makes integration tests reproducible and is **not** a substitute for measuring real-world camera delay, battery drain, audio routing, or attention-gate quality on glasses.

## Measurement goals (hypotheses, not promises)

| Metric | Proposed initial objective | How we will verify |
| --- | --- | --- |
| Head-dwell trigger | 1,500 ms continuous stable target | Deterministic, clock-controlled tests |
| Same-target cooldown | 10 seconds | Unit tests |
| Text detection sampling | Target ~2 processed frames/s | Instrument processed-frame timestamps |
| Trigger → visible result | Aspire to <500 ms | On-device p50/p95 timing; report actual results |
| Memory | Original aspirational budget <300 MB | Instruments profiling; includes translation assets |
| Battery | Original targets <5%/h idle, <15%/h active | Real-device battery test; not yet validated |

**Important:** throttling analysis to 2 frames/s does not necessarily mean the glasses' **camera stream** runs at 2 fps, nor that streaming is cheap. SDK-supported stream configurations and real device measurements govern implementation.

## Security, privacy, and consent

- Camera use is explicit: the user starts and stops each translation session.
- Prefer on-device processing; no network translation unless it is introduced as a documented, opt-in feature.
- Do not persist camera frames, OCR text, or translations by default.
- Do not print image contents, recognized text, or personally sensitive data in logs.
- Respect glasses capture indicators, platform permissions, privacy expectations, and Meta SDK terms.
- Deactivate the pipeline when the capture session ends or permissions are revoked.

## Contribution / agent workflow

This is initially a personal project. Development agents should read **`AGENTS.md`** and implement **one milestone at a time** from `docs/ROADMAP.md`, with tests and a concise change report. Never assume a feature is supported by a device without checking official documentation and the real hardware.

## References

- [Official Meta iOS Device Access Toolkit repository](https://github.com/meta/meta-wearables-dat-ios)
- [Meta SDK getting started and sample applications](https://github.com/meta/meta-wearables-dat-ios/tree/main/samples)
- [Meta wearables FAQ and supported devices](https://developers.meta.com/wearables/faq/)
- [Apple Vision documentation](https://developer.apple.com/documentation/vision)
- [Apple Translation framework](https://developer.apple.com/documentation/translation)
- [Apple speech synthesis](https://developer.apple.com/documentation/avfaudio/avspeechsynthesizer)

## License

Not selected yet. Do not add a license without the maintainer's explicit choice.
