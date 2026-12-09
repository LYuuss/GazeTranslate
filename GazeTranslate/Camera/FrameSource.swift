/// A sample preview and, when available, the fixture's recorded detections.
struct Frame: Equatable, Sendable {
    let previewText: String
    let attentionSample: AttentionSample?

    init(previewText: String, attentionSample: AttentionSample? = nil) {
        self.previewText = previewText
        self.attentionSample = attentionSample
    }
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
