# First prompt to send to Codex

Copy the prompt below into Codex **after the new GitHub repository contains the project documentation**.

---

You are the lead iOS engineer on **GazeTranslate**, an early-stage personal project that might become a product. Work in this repository only. Start by reading the complete `README.md`, `AGENTS.md`, `docs/PRODUCT_SPEC.md`, and `docs/ROADMAP.md` (consult `docs/ORIGINAL_SPEC_FR.md` for the original idea).

**Hardware reality:** the owner has regular **Ray-Ban Meta Wayfarer** glasses, not Meta Ray-Ban Display. These glasses have no in-lens screen. The first output is iPhone text plus optional iOS TTS. The MVP uses **head-dwell / central text stability**, not actual eye tracking. No indefinite background capture is promised.

**Your mission is ONLY Milestone 0** from `docs/ROADMAP.md`. Do not implement later milestones or add heavyweight models.

1. Inspect the repository and development environment first: OS, Xcode/Swift availability, and existing files. Do not delete the original documentation.
2. Create the smallest maintainable iOS 18+ SwiftUI project (Xcode project, app target, and test target) with a usable Start/Stop interface, explicit status, a sample-input preview placeholder and translation-result placeholder. Clearly label anything that is not yet a real camera/OCR/translation feature.
3. Add a lightweight frame-source seam that can later support prerecorded fixtures, Meta MockDeviceKit and the real DAT SDK, but do **not** integrate the Meta SDK yet. Avoid unnecessary empty files, over-architecture, code generation, backend, and paid dependencies.
4. Implement a small deterministic domain-level session state machine with meaningful tests. Include controlled cancellation/reset behavior.
5. Keep UI state understandable, errors visible, and the code buildable; do not claim unimplemented functionality.
6. Use the actual installed toolchain for `xcodebuild`/tests when available; if no macOS/Xcode is available, don't fabricate success. Do what is verifiable and explicitly report remaining Mac-specific steps.
7. Update the README and roadmap based on actual progress; explain the purpose of **each added folder/file** and **each newly introduced tool or dependency** for a developer learning iOS.
8. Report: summary, file changes, build/test commands and real results, known issues, assumptions, and suggested next milestone. **Stop after Milestone 0**.

**Git boundaries:** do not push, merge, publish, or modify `main` without explicit permission. Do not silently add online APIs, tracking, camera recording, secrets, or claims of eye tracking. For the future DAT integration, consult `https://github.com/meta/meta-wearables-dat-ios` and its official `CameraAccess` sample instead of inventing SDK types.

---

## Suggested next Codex prompts

- **After Milestone 0 is verified:** “Implement Milestone 1 only: pure AttentionGate, deterministic fixtures, injectable clock, 1,500 ms dwell, 10 s cooldown, and tests. Stop after validation.”
- **After Milestone 1 is verified:** “Implement Milestone 2 only: Apple Vision text detection and triggered recognition on recorded samples, with frame throttling, bounded work, and measured diagnostics.”
- **Later:** authorize the next roadmap milestone explicitly, one at a time.
