struct SessionState: Equatable {
    enum Status: Equatable {
        case idle
        case starting
        case running(Frame)
        case stopped
        case failed(String)
    }

    private(set) var status: Status = .idle
    private(set) var lastAttentionTrigger: AttentionTrigger?
    private var currentRun = 0
    private var attentionGate = AttentionGate()

    var attentionCandidate: TextRegion? { attentionGate.candidate }

    var isActive: Bool {
        switch status {
        case .starting, .running:
            true
        case .idle, .stopped, .failed:
            false
        }
    }

    mutating func start() -> Int? {
        guard !isActive else { return nil }
        currentRun += 1
        status = .starting
        return currentRun
    }

    mutating func receive(_ frame: Frame, for run: Int) {
        guard isActive, run == currentRun else { return }
        if let sample = frame.attentionSample, let trigger = attentionGate.process(sample) {
            lastAttentionTrigger = trigger
        }
        status = .running(frame)
    }

    mutating func fail(_ message: String, for run: Int) {
        guard isActive, run == currentRun else { return }
        resetAttention()
        status = .failed(message)
    }

    mutating func stop() {
        guard isActive else { return }
        resetAttention()
        status = .stopped
    }

    private mutating func resetAttention() {
        attentionGate.reset()
        lastAttentionTrigger = nil
    }
}
