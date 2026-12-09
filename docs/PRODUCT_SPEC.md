# GazeTranslate — MVP Product & Technical Specification

**Revision:** 0.1 (2026-12-09)  
**Status:** proposed requirements, not implemented  
**Historical source:** [`ORIGINAL_SPEC_FR.md`](ORIGINAL_SPEC_FR.md)

## 1. Product statement

GazeTranslate is an iPhone companion app for compatible Meta glasses that translates visible **written** text after a probable intentional pause of attention, without a dedicated translation command.

The first version uses **Ray-Ban Meta Wayfarer (non-display glasses)**. It shows text on the phone and can speak it using iOS TTS. Compatibility with a glasses speaker route must be verified, not assumed.

### What we are validating

- **UX hypothesis:** center-of-view text stability is a useful trigger proxy and is not excessively noisy.
- **Engineering hypothesis:** a selective text detection → gate → recognition → translation pipeline can meet practical delay and energy budgets.
- **Hardware hypothesis:** camera sessions and optional sound output provide a useful experience within the actual DAT SDK and iOS lifecycle constraints.

## 2. User journey

1. Open app, choose target language (French initially), and press Start.
2. The app requests any necessary permissions and displays a visible capturing state.
3. The app receives frames from a recording/mock source or from connected glasses.
4. At a controlled processing rate, it finds candidate text regions and tracks one central region.
5. If that region stays sufficiently stable and centered for **1.5 seconds**, recognition and translation are scheduled.
6. A translation appears on the phone; optional TTS reads it once if audio is enabled.
7. The translated region is suppressed for a **10-second** cooldown to prevent repeated speech.
8. Pressing Stop ends processing, clears volatile input state, and cancels outstanding tasks.

## 3. Functional requirements

| ID | Requirement | Acceptance evidence |
| --- | --- | --- |
| F01 | Explicit Start/Stop session and visible camera state | UI test/manual walkthrough |
| F02 | FrameSource supports deterministic prerecorded fixtures | Automated fixture integration test |
| F03 | Text detection returns normalized regions | Tests for coordinate/orientation conversions |
| F04 | Track one central candidate through frames | Stable-vs-jittering fixtures |
| F05 | AttentionGate triggers after 1,500 ms continuous eligible dwell | Virtual-clock unit tests |
| F06 | Same candidate stays suppressed 10 s after translation | Cooldown unit tests |
| F07 | Recognize text only on trigger, not for each frame | Spy/fake recognizer test |
| F08 | Translate to French when supported and available | Adapter tests + on-device verification |
| F09 | Show detected/translated text and status on iPhone | Demo recording |
| F10 | Optional TTS, with no overlapping repeated utterances | Mock speech tests + hardware check |
| F11 | Disconnect, pause, failure, and denial do not leave processing active | State machine tests |
| F12 | Meta MockDeviceKit and real camera integrations conform to FrameSource | Smoke tests, recorded test results |

## 4. Proposed domain model

- `Frame`: image payload handle, monotonic timestamp, orientation, dimensions, and source metadata.
- `TextRegion`: normalized bounding rectangle, optional quality score, stable tracking ID.
- `AttentionGate`: pure state transitions from candidate detections plus timestamp to an optional trigger event.
- `TranslationRequest`: recognized text, source language if known, target language.
- `TranslationResult`: translation, source language if known, target language, timing metadata.
- `SessionState`: explicit finite states for permissions, connection, capture, processing, errors, and stop.

Names are suggestions, not instructions to generate empty classes; refine contracts during implementation.

## 5. Dwell behavior

- Sampling objective: process ~2 frames per second **independently** of camera stream FPS.
- Candidate selection: one text region intersecting a central region-of-interest, with filter thresholds measurable/configurable.
- Same-target association: define region matching using a combination of IoU/centroid distance and temporal continuity; do not assume camera motion = direct eye movement.
- Dwell threshold: at least **1,500 ms** from the first valid match of the same stable candidate.
- Reset: target loss, target switch, significant movement, or a session interruption resets or suspends dwell safely.
- Trigger: fire once, recognize and translate; cooldown of **10 s** for the same target/content.
- A different eligible region can be processed after the current operation finishes.
- Require deterministic tests with injected timestamps; no sleep-based timing tests.

### Milestone 1 fixture rules

The gate takes upright, top-left normalized rectangles, quality scores, and source-relative monotonic milliseconds. It has no clock, SDK, OCR, or UI dependency. The fixture source paces playback for the app. Tests can pass the same recorded samples directly to the gate.

- A region qualifies with positive overlap with the central 40% of each frame axis and a quality score of at least 0.7. Selection favors an eligible match to the active candidate. When a new candidate is needed, distance to the center of the configured zone ranks first, followed by quality and rectangle geometry.
- A stable match needs intersection over union of at least 0.35 and center distance of at most 0.06 normalized units against both the previous box and the dwell anchor. The anchor prevents slow drift from counting as continuous stability. Empty detections clear the candidate, gaps over 750 ms break continuity, and invalid, duplicate, or out-of-order timestamps are ignored.
- The 10-second cooldown starts at the fixture trigger and uses recent triggered rectangles as geometric identities. A distinct region can qualify during that window. Once the cooldown expires, a region with sufficient current dwell can trigger. A future recognition stage can distinguish different text at the same location.
- Stop, backgrounding, and source failure reset the session's candidate, trigger history, and timestamps. The existing session run identifier rejects delayed frames after restart.

These are tunable fixture defaults. Hardware data will inform calibration. Milestone 1 adds no dependencies.

## 6. MVP architecture

```text
               UI / session controller (SwiftUI)
                            |
     +----------------------v----------------------+
     |             Session coordinator             |
     +----------------------|----------------------+
                            |
                   FrameSource protocol
                  /          |          \
            prerecorded    Mock DAT    Meta DAT
                            |
                  frame sampling/backpressure
                            |
             TextDetector (Apple Vision)
                            |
              RegionTracker / AttentionGate
                            |
            TextRecognizer (Apple Vision)
                            |
          TranslationService (Apple Translation)
                            |
               output event + diagnostics
                         /      \
                  iPhone UI    SpeechOutput
                               (iOS TTS)
```

The domain logic must be testable with no SDK, camera, or network.

## 7. Translation policy

- Prefer Apple's on-device Translation framework on supported iOS versions and language pairs.
- Check target/source pair availability and whether language resources are installed; provide clear user messaging when missing.
- Do not promise full offline coverage or a specific translation latency before device tests.
- Do not add Google Translate or other cloud fallback without explicit privacy/consent design and maintainer approval.
- Avoid caching recognized personal text persistently. Any ephemeral cooldown identity may use a bounded in-memory key.

## 8. Performance and diagnostic policy

Instrument, without logging image pixels or OCR contents:

- timestamps at acquisition, analysis start/end, dwell trigger, recognition, translation, and display;
- processed-frame rate and dropped-frame count;
- trigger count, false-trigger observations (manual annotation for demo), and errors;
- session lifecycle transitions;
- p50/p95 duration for trigger-to-result on actual devices.

Original aspirational numbers: **<500 ms** trigger→result, **<300 MB** RAM, **<5%/h** idle and **<15%/h** active battery drain. These are **unverified objectives**, not release blockers until a reproducible measurement protocol is established. M2M100 <50 ms on a specific iPhone is an unverified claim and is not an accepted baseline.

## 9. Lifecycle, privacy, and safety

- Start capture only after an affirmative user action and platform permission checks.
- Stop capture when user chooses Stop; handle app backgrounding, device disconnection and permission loss per real iOS/SDK behavior.
- Do not bypass privacy indicators or record people surreptitiously.
- Frames and translations are transient and discarded by default; do not upload them.
- Avoid verbose sensitive logging; maintain a safe diagnostic mode.
- TTS must be user-controllable, interruptible, and should not produce repeated speech for identical text.

## 10. Not planned for v0.1

- Non-consensual background surveillance or a persistent always-on daemon.
- True eye tracking, cloud inference, complex ML inference runtime, custom low-level hardware workarounds.
- Glasses-specific AR positioning on non-display Wayfarer.
- Android companion app, accounts, payments, translations of conversations, or multi-region concurrency.

## 11. Open questions to test rather than guess

- Exact Wayfarer generation and firmware; iPhone/iOS and Xcode environment.
- Native DAT camera settings, throughput, permission behavior and background limitations.
- Whether built-in iPhone TTS routes reliably to paired glasses under the chosen audio session.
- OCR text quality with motion, low lighting and curved/angled signs.
- Translation availability for the first target language pairs.
- UX tradeoff between 1.5-second dwell and false-trigger frequency.
