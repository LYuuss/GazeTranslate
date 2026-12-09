import XCTest
@testable import GazeTranslate

final class SessionStateTests: XCTestCase {
    private let frame = Frame(previewText: "Sample text")

    func testStartAndReceiveFrame() throws {
        var session = SessionState()
        XCTAssertEqual(session.status, .idle)
        XCTAssertFalse(session.isActive)

        let run = try XCTUnwrap(session.start())
        XCTAssertEqual(session.status, .starting)
        XCTAssertTrue(session.isActive)

        session.receive(frame, for: run)
        XCTAssertEqual(session.status, .running(frame))
        XCTAssertTrue(session.isActive)
    }

    func testDuplicateStartPreservesCurrentRun() throws {
        var session = SessionState()
        let run = try XCTUnwrap(session.start())

        XCTAssertNil(session.start())
        session.receive(frame, for: run)
        XCTAssertNil(session.start())
        XCTAssertEqual(session.status, .running(frame))
    }

    func testStopDuringStartupIgnoresLateEvents() throws {
        var session = SessionState()
        let run = try XCTUnwrap(session.start())

        session.stop()
        session.receive(frame, for: run)
        session.fail("Late failure", for: run)

        XCTAssertEqual(session.status, .stopped)
        XCTAssertFalse(session.isActive)
    }

    func testStopClearsPreviewAndRepeatedStopIsSafe() throws {
        var session = SessionState()
        session.stop()
        XCTAssertEqual(session.status, .idle)

        let run = try XCTUnwrap(session.start())
        session.receive(frame, for: run)
        session.stop()
        session.stop()

        XCTAssertEqual(session.status, .stopped)
        XCTAssertFalse(session.isActive)
    }

    func testRestartRejectsEventsFromPreviousRun() throws {
        var session = SessionState()
        let first = try XCTUnwrap(session.start())
        session.receive(frame, for: first)
        session.stop()

        let second = try XCTUnwrap(session.start())
        XCTAssertNotEqual(first, second)
        session.receive(frame, for: first)
        session.fail("Old failure", for: first)
        XCTAssertEqual(session.status, .starting)

        let nextFrame = Frame(previewText: "Fresh sample")
        session.receive(nextFrame, for: second)
        XCTAssertEqual(session.status, .running(nextFrame))
    }

    func testFailureClearsPreviewAndStartAllowsRetry() throws {
        var session = SessionState()
        let first = try XCTUnwrap(session.start())
        session.receive(frame, for: first)
        session.fail("Sample unavailable", for: first)

        session.receive(frame, for: first)
        session.fail("Late failure", for: first)
        XCTAssertEqual(session.status, .failed("Sample unavailable"))
        XCTAssertFalse(session.isActive)

        let retry = try XCTUnwrap(session.start())
        XCTAssertNotEqual(first, retry)
        XCTAssertEqual(session.status, .starting)
        session.receive(frame, for: retry)
        XCTAssertEqual(session.status, .running(frame))
    }

    func testSampleSourceYieldsSameFrameForEachSession() async throws {
        let source = SampleFrameSource()
        var first = source.frames().makeAsyncIterator()
        var second = source.frames().makeAsyncIterator()

        let firstFrame = try await first.next()
        let secondFrame = try await second.next()

        XCTAssertEqual(firstFrame, Frame(previewText: "Please wait here."))
        XCTAssertEqual(firstFrame, secondFrame)
    }
}
