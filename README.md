# GazeTranslate

> **Look at text. Understand it. Without asking.**

GazeTranslate is an experimental iOS companion app for Meta smart glasses. Its goal is **attention-triggered translation** for written text, without a spoken command or button press.

The central challenge is **when to translate**, not merely **how to translate**.

**Milestone 1** adds a head-dwell gate and a replay of timestamped synthetic text detections. In a Debug build, the preview highlights the current candidate and shows the latest trigger time. The translation result is a labeled placeholder. Performance, battery life, and hardware compatibility still need measurement.

## Problem

Conventional camera translators require an explicit action: open an app, select text, or say “translate this.” In everyday situations—menus, signs, labels, instructions—the intent to understand text may be conveyed by sustained attention.

GazeTranslate investigates whether an inexpensive, non-invasive **head-dwell heuristic** can make translation feel more natural, while avoiding distracting false triggers.

## Supported hardware and output

The owner's glasses are regular **Ray-Ban Meta Wayfarer** with no in-lens screen. Confirm the generation on-device before connecting them. The Meta Device Access Toolkit supports Ray-Ban Meta Gen 1 and Gen 2, subject to the model, firmware, app registration, and permissions. An in-lens overlay would need a separate adapter and compatible display hardware.

For the Wayfarer workflow, first show the input preview and translation text in the iPhone app. Then add optional spoken French translation, with audio through the glasses subject to iOS routing tests.

| Experience | Planned MVP |
| --- | --- |
| Camera input | Meta glasses through the official SDK, with simulated input during development |
| Translation text | iPhone screen |
| Spoken translation | Optional iPhone speech synthesis, with glasses audio routing subject to on-device testing |
| Attention signal | Head-dwell estimated from the stability and position of central text |
| Capture lifecycle | User-started foreground sessions |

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
2. Use sample input for the initial session shell, then use prerecorded fixtures to test the pipeline without connecting glasses.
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

## Development tools

| Tool or framework | Role in this project |
| --- | --- |
| **Xcode 16+ and the iOS SDK** | Open, build, and run the two project targets. The app deployment target is iOS 18. |
| **iOS Simulator** | Runs the app and its test host on a Mac. |
| **Swift** | Implements the session transitions. The Swift standard library provides `Task` for cancellable work and `AsyncThrowingStream` for passing frames or source errors to the app. |
| **SwiftUI** | Displays the app screen and observes session changes. It ships with the iOS SDK. |
| **Observation** | The SDK's `@Observable` macro lets SwiftUI update the screen when the session model changes. |
| **Foundation** | Supplies error descriptions for the session status. It ships with the iOS SDK. |
| **XCTest** | Runs the automated session tests. It ships with Xcode. |
| **xcodebuild** and **xcrun simctl** | Build and test at the command line and identify installed simulators. Both come with Xcode. |

The app and tests use Apple's bundled tools and frameworks. Future milestones can evaluate Meta's Device Access Toolkit (DAT) for camera integration, Vision for text detection and OCR, Translation for on-device French translation, and AVSpeechSynthesizer for optional speech. Check the current CameraAccess documentation for toolchain, SDK, and device requirements when adding DAT.

MockDeviceKit can simulate device state, permissions, and streaming in repeatable integration tests. Camera latency, battery use, audio routing, and head-dwell accuracy will still require testing with the glasses. Prerequisites for that phase include the Meta AI companion app with Developer Mode, paired glasses, and Apple signing for a physical iPhone.

The original proposal also explored PaddleOCR, M2M100, fastText, Core ML model conversions, and a Google Translate fallback. Each would require a measured need and explicit approval before adoption.

## Project layout

```text
GazeTranslate/
├── README.md                       # Project overview and development guide
├── AGENTS.md                       # Project instructions for Codex
├── CODEX_START_HERE.md             # Original Milestone 0 brief
├── docs/                           # Project planning
│   ├── ORIGINAL_SPEC_FR.md          # Historical French specification
│   ├── PRODUCT_SPEC.md              # MVP product and technical requirements
│   └── ROADMAP.md                   # Milestone scope and acceptance checks
├── GazeTranslate/                  # Files compiled into the iPhone app
│   ├── App/                        # App entry point, screen, and session wiring
│   │   ├── GazeTranslateApp.swift  # Opens the SwiftUI window with the session screen
│   │   ├── SessionView.swift       # Shows status and placeholders, handles controls and backgrounding
│   │   └── SessionModel.swift      # Runs and cancels the frame task, updates session state
│   ├── Camera/                     # Input adapters
│   │   ├── FrameSource.swift       # Input protocol, preview frame, and static sample source
│   │   └── AttentionFixtureSource.swift # Recorded rectangles and cancellable playback
│   └── Domain/                     # Session rules independent of the UI
│       ├── AttentionGate.swift     # Candidate selection, dwell timing, and cooldown
│       └── SessionState.swift      # State transitions, attention reset, and stale-event rejection
├── GazeTranslateTests/             # Files compiled into the XCTest target
│   ├── AttentionGateTests.swift    # Deterministic gate and fixture replay tests
│   ├── SessionStateTests.swift     # Tests session transitions and the deterministic sample
│   └── SessionModelTests.swift     # Tests start/stop, stream cancellation, and source errors
└── GazeTranslate.xcodeproj/        # Open this bundle in Xcode
    ├── project.pbxproj             # Declares targets, source files, and build settings
    └── xcshareddata/               # Project settings shared across checkouts
        └── xcschemes/              # Shared workflows for build, run, and test
            └── GazeTranslate.xcscheme
```

The shared `GazeTranslate.xcscheme` tells Xcode which app to run and which test target to execute.

If Stop cancels a queued session task before it runs, the task skips opening the source. When adding a live source, give each session a fresh, bounded stream and use its termination callback to stop the underlying producer and release capture resources.

## Getting started

Use a Mac with Xcode 16 or newer and an installed iOS 18 or newer simulator runtime. The sample session runs entirely in the simulator.

1. Open `GazeTranslate.xcodeproj`, select the **GazeTranslate** scheme and an iPhone simulator, then choose **Product → Run**.
2. Verify that the idle screen shows **Ready to start**. Tap **Start** and check for **Sample session active**, the synthetic input, and the labeled translation placeholder. In Debug, the first candidate disappears before it triggers. The overlay then highlights two candidates in sequence and reports trigger timestamps of **3,000 ms** and **5,000 ms**.
3. Tap **Stop** and verify that the status changes to **Session stopped** and the sample and overlay clear. Tap **Start** to replay from the beginning.
4. While the sample is active, choose **Device → Home** in Simulator. Reopen GazeTranslate and verify that the session is stopped and the sample has cleared.
5. In Xcode, choose **Product → Test** to run the session tests.

From the repository root, list available devices and copy the UUID for a compatible iPhone simulator.

```sh
xcrun simctl list devices available
```

Replace `PASTE-SIMULATOR-UUID` with that UUID, then build and test.

```sh
SIMULATOR_ID='PASTE-SIMULATOR-UUID'
xcodebuild -project GazeTranslate.xcodeproj -scheme GazeTranslate \
  -destination "platform=iOS Simulator,id=$SIMULATOR_ID" build
xcodebuild -project GazeTranslate.xcodeproj -scheme GazeTranslate \
  -destination "platform=iOS Simulator,id=$SIMULATOR_ID" test
```

### Validation status

The maintainer validated Milestone 0 in Xcode and the iOS Simulator. For Milestone 1, all 26 XCTest cases passed using Swift 6.0.3 in Swift 5 mode on Linux in a temporary Swift package. Debug and release SwiftUI source syntax, Swift 6 type-checking of the non-UI code, and static Xcode project and scheme checks also passed. The Milestone 1 app build, hosted XCTest suite, and simulator overlay walkthrough still need macOS and Xcode.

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

This is initially a personal project. Follow `AGENTS.md` and work on one milestone at a time from the [roadmap](docs/ROADMAP.md). Verify device capabilities in official documentation and on the hardware.

## References

- [Official Meta iOS Device Access Toolkit repository](https://github.com/meta/meta-wearables-dat-ios)
- [Official Meta CameraAccess sample](https://github.com/meta/meta-wearables-dat-ios/tree/main/samples/CameraAccess)
- [Meta wearables FAQ and supported devices](https://developers.meta.com/wearables/faq/)
- [Apple Vision documentation](https://developer.apple.com/documentation/vision)
- [Apple Translation framework](https://developer.apple.com/documentation/translation)
- [Apple speech synthesis](https://developer.apple.com/documentation/avfaudio/avspeechsynthesizer)

## License

Not selected yet. Do not add a license without the maintainer's explicit choice.
