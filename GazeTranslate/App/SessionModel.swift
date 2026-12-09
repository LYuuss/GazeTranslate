import Foundation
import Observation

@MainActor
@Observable
final class SessionModel {
    private(set) var state = SessionState()
    private let source: any FrameSource
    @ObservationIgnored private var frameTask: Task<Void, Never>?

    init(source: any FrameSource = SampleFrameSource()) {
        self.source = source
    }

    deinit {
        frameTask?.cancel()
    }

    func start() {
        guard let run = state.start() else { return }

        frameTask = Task { [weak self, source] in
            guard !Task.isCancelled else { return }

            let failure: String
            do {
                for try await frame in source.frames() {
                    guard !Task.isCancelled, let self else { return }
                    self.state.receive(frame, for: run)
                }
                failure = "The input source ended."
            } catch {
                failure = error.localizedDescription
            }

            guard !Task.isCancelled, let self else { return }
            self.state.fail(failure, for: run)
            self.frameTask = nil
        }
    }

    func stop() {
        state.stop()
        frameTask?.cancel()
        frameTask = nil
    }
}
