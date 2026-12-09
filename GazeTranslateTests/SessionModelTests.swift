import Foundation
import Observation
import XCTest
@testable import GazeTranslate

final class SessionModelTests: XCTestCase {
    private let sample = Frame(previewText: "Please wait here.")

    @MainActor
    func testStartStopAndRestartWithSampleSource() async {
        let model = SessionModel()
        defer { model.stop() }

        model.start()
        XCTAssertEqual(model.state.status, .starting)
        await waitForStatusChange(model)
        XCTAssertEqual(model.state.status, .running(sample))

        model.stop()
        XCTAssertEqual(model.state.status, .stopped)

        model.start()
        XCTAssertEqual(model.state.status, .starting)
        await waitForStatusChange(model)
        XCTAssertEqual(model.state.status, .running(sample))
    }

    @MainActor
    func testStopBeforeTaskRunsDoesNotOpenSource() async {
        let opened = expectation(description: "source opens after the session is stopped")
        opened.isInverted = true
        let model = SessionModel(source: TestFrameSource {
            opened.fulfill()
            return SampleFrameSource().frames()
        })

        model.start()
        model.stop()
        await fulfillment(of: [opened], timeout: 0.5)
        XCTAssertEqual(model.state.status, .stopped)
    }

    @MainActor
    func testStopCancelsActiveStreamAndClearsPreview() async {
        let (stream, continuation) = AsyncThrowingStream<Frame, Error>.makeStream()
        let cancelled = expectCancellation(of: continuation)
        let model = SessionModel(source: TestFrameSource { stream })
        defer { model.stop() }

        continuation.yield(sample)
        model.start()
        await waitForStatusChange(model)
        XCTAssertEqual(model.state.status, .running(sample))

        model.stop()
        XCTAssertEqual(model.state.status, .stopped)
        await fulfillment(of: [cancelled], timeout: 5)
    }

    @MainActor
    func testReleasingModelCancelsActiveStream() async throws {
        let (stream, continuation) = AsyncThrowingStream<Frame, Error>.makeStream()
        let cancelled = expectCancellation(of: continuation)
        var model: SessionModel? = SessionModel(source: TestFrameSource { stream })
        weak var releasedModel = model

        continuation.yield(sample)
        do {
            let activeModel = try XCTUnwrap(model)
            activeModel.start()
            await waitForStatusChange(activeModel)
            XCTAssertEqual(activeModel.state.status, .running(sample))
        }

        model = nil
        XCTAssertNil(releasedModel)
        await fulfillment(of: [cancelled], timeout: 5)
    }

    @MainActor
    func testSourceFailureClearsPreviewAndReportsMessage() async {
        let (stream, continuation) = AsyncThrowingStream<Frame, Error>.makeStream()
        let model = SessionModel(source: TestFrameSource { stream })
        defer { model.stop() }

        continuation.yield(sample)
        model.start()
        await waitForStatusChange(model)
        XCTAssertEqual(model.state.status, .running(sample))

        continuation.finish(throwing: TestSourceError())
        await waitForStatusChange(model)
        XCTAssertEqual(model.state.status, .failed("Fixture failed"))
        XCTAssertFalse(model.state.isActive)
    }

    @MainActor
    func testUnexpectedSourceEndReportsFailure() async {
        let model = SessionModel(source: TestFrameSource {
            AsyncThrowingStream { $0.finish() }
        })

        model.start()
        await waitForStatusChange(model)
        XCTAssertEqual(model.state.status, .failed("The input source ended."))
        XCTAssertFalse(model.state.isActive)
    }

    func testCancellingSampleConsumerEndsItsStream() async {
        let receivedFrame = expectation(description: "received the static sample")
        let endedStream = expectation(description: "sample stream closes after cancellation")
        let sample = self.sample
        let consumer = Task {
            defer { endedStream.fulfill() }
            do {
                var frames = SampleFrameSource().frames().makeAsyncIterator()
                let frame = try await frames.next()
                XCTAssertEqual(frame, sample)
                receivedFrame.fulfill()
                let nextFrame = try await frames.next()
                XCTAssertTrue(Task.isCancelled)
                XCTAssertNil(nextFrame)
            } catch {
                XCTFail("Unexpected stream error: \(error)")
            }
        }
        defer { consumer.cancel() }

        await fulfillment(of: [receivedFrame], timeout: 5)
        consumer.cancel()
        await fulfillment(of: [endedStream], timeout: 5)
    }

    @MainActor
    private func waitForStatusChange(_ model: SessionModel) async {
        let changed = expectation(description: "observable session status changes")
        withObservationTracking {
            _ = model.state.status
        } onChange: {
            changed.fulfill()
        }
        await fulfillment(of: [changed], timeout: 5)
    }

    private func expectCancellation(
        of continuation: AsyncThrowingStream<Frame, Error>.Continuation
    ) -> XCTestExpectation {
        let cancelled = expectation(description: "source receives cancellation")
        continuation.onTermination = { termination in
            if case .cancelled = termination {
                cancelled.fulfill()
            }
        }
        return cancelled
    }
}

private struct TestFrameSource: FrameSource {
    let open: @Sendable () -> AsyncThrowingStream<Frame, Error>

    func frames() -> AsyncThrowingStream<Frame, Error> {
        open()
    }
}

private struct TestSourceError: LocalizedError {
    var errorDescription: String? { "Fixture failed" }
}
