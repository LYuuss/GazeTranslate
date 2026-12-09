/// A fixed recording of synthetic text detections, in source timestamp order.
struct AttentionFixtureSource: FrameSource {
    static let frames: [Frame] = {
        let left = TextRegion(
            bounds: NormalizedRect(x: 0.25, y: 0.35, width: 0.24, height: 0.12),
            quality: 0.95
        )
        let right = TextRegion(
            bounds: NormalizedRect(x: 0.52, y: 0.54, width: 0.24, height: 0.12),
            quality: 0.95
        )
        let recording: [(Int64, [TextRegion])] = [
            (0, [left]), (500, [left]), (1_000, []),
            (1_500, [left]), (2_000, [left]), (2_500, [left]), (3_000, [left]),
            (3_500, [right]), (4_000, [right]), (4_500, [right]), (5_000, [right])
        ]
        return recording.map { timestampMs, regions in
            Frame(
                previewText: "Please wait here.",
                attentionSample: AttentionSample(timestampMs: timestampMs, regions: regions)
            )
        }
    }()

    func frames() -> AsyncThrowingStream<Frame, Error> {
        AsyncThrowingStream(bufferingPolicy: .bufferingNewest(1)) { continuation in
            let playback = Task {
                var previousTimestampMs: Int64 = 0
                for frame in Self.frames {
                    guard let timestampMs = frame.attentionSample?.timestampMs else { continue }
                    do {
                        try await Task.sleep(for: .milliseconds(timestampMs - previousTimestampMs))
                    } catch {
                        return
                    }
                    guard !Task.isCancelled else { return }
                    if case .terminated = continuation.yield(frame) { return }
                    previousTimestampMs = timestampMs
                }
                // Keep the last preview visible until Stop cancels the stream.
            }
            continuation.onTermination = { _ in playback.cancel() }
        }
    }
}
