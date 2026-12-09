/// The placeholder information a frame exposes in Milestone 0.
struct Frame: Equatable, Sendable {
    let previewText: String
}

protocol FrameSource: Sendable {
    /// Each call opens a fresh stream. Producers should bound buffering and
    /// release any capture resources when the consumer ends the stream.
    func frames() -> AsyncThrowingStream<Frame, Error>
}

struct SampleFrameSource: FrameSource {
    func frames() -> AsyncThrowingStream<Frame, Error> {
        AsyncThrowingStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            continuation.yield(Frame(previewText: "Please wait here."))
            // The static sample remains available until the session is stopped.
        }
    }
}
