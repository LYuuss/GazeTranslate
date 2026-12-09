import XCTest
@testable import GazeTranslate

final class AttentionGateTests: XCTestCase {
    private let left = TextRegion(
        bounds: NormalizedRect(x: 0.30, y: 0.42, width: 0.24, height: 0.14), quality: 0.95
    )
    private let right = TextRegion(
        bounds: NormalizedRect(x: 0.53, y: 0.42, width: 0.24, height: 0.14), quality: 0.95
    )

    func testDwellTriggersAtExactly1500Milliseconds() {
        var gate = AttentionGate()

        XCTAssertTrue(play([0, 500, 1_000, 1_499], [left], into: &gate).isEmpty)
        XCTAssertEqual(gate.candidate, left)
        XCTAssertEqual(play([1_500, 2_000], [left], into: &gate), [
            AttentionTrigger(timestampMs: 1_500, region: left)
        ])
    }

    func testRejectsAbsentOffCenterLowQualityAndInvalidDetections() {
        var gate = AttentionGate()
        let offCenter = TextRegion(
            bounds: NormalizedRect(x: 0.74, y: 0.74, width: 0.2, height: 0.2), quality: 1
        )
        let lowQuality = TextRegion(bounds: left.bounds, quality: 0.69)
        let invalid = TextRegion(
            bounds: NormalizedRect(x: 0.4, y: 0.4, width: 0.7, height: 0.2), quality: 1
        )
        let notANumber = TextRegion(bounds: left.bounds, quality: .nan)

        XCTAssertTrue(play([0], [], into: &gate).isEmpty)
        XCTAssertTrue(
            play([500, 1_000, 1_500, 2_000, 2_500], [offCenter, lowQuality, invalid, notANumber], into: &gate)
                .isEmpty
        )
        XCTAssertNil(gate.candidate)
    }

    func testUsesConfiguredZoneAndQualityFloor() {
        var config = AttentionGate.Configuration()
        config.centralZone = NormalizedRect(x: 0.52, y: 0.4, width: 0.4, height: 0.2)
        config.minimumQuality = 0.8
        var gate = AttentionGate(configuration: config)
        let boundaryQuality = TextRegion(bounds: right.bounds, quality: 0.8)

        XCTAssertTrue(play([0], [TextRegion(bounds: right.bounds, quality: 0.79)], into: &gate).isEmpty)
        XCTAssertNil(gate.candidate)
        XCTAssertEqual(play([500, 1_000, 1_500, 2_000], [boundaryQuality], into: &gate).map(\.timestampMs), [
            2_000
        ])
    }

    func testPrefersClosestCandidateThenKeepsItThroughJitter() {
        var gate = AttentionGate()
        let jittered = movedLeft(by: -0.02)
        let centralDistractor = TextRegion(
            bounds: NormalizedRect(x: 0.45, y: 0.25, width: 0.1, height: 0.5), quality: 1
        )

        XCTAssertTrue(play([0], [right, left], into: &gate).isEmpty)
        XCTAssertEqual(gate.candidate, left)
        XCTAssertTrue(play([500, 1_000], [centralDistractor, jittered], into: &gate).isEmpty)
        XCTAssertEqual(gate.candidate, jittered)
        XCTAssertEqual(play([1_500], [centralDistractor, jittered], into: &gate).first?.region, jittered)
    }

    func testDisappearanceAndTargetSwitchEachRequireFreshDwell() {
        var gate = AttentionGate()

        XCTAssertTrue(play([0, 500, 1_000], [left], into: &gate).isEmpty)
        XCTAssertTrue(play([1_250], [], into: &gate).isEmpty)
        XCTAssertNil(gate.candidate)
        XCTAssertTrue(play([1_500, 2_000], [left], into: &gate).isEmpty)
        XCTAssertTrue(play([2_500, 3_000, 3_500], [right], into: &gate).isEmpty)
        XCTAssertEqual(play([4_000], [right], into: &gate).first?.region, right)
    }

    func testSlowDriftBeyondInitialToleranceRestartsDwell() {
        var gate = AttentionGate()

        XCTAssertTrue(play([0], [left], into: &gate).isEmpty)
        XCTAssertTrue(play([500], [movedLeft(by: 0.025)], into: &gate).isEmpty)
        XCTAssertTrue(play([1_000], [movedLeft(by: 0.05)], into: &gate).isEmpty)
        let shifted = movedLeft(by: 0.075)
        XCTAssertTrue(play([1_500, 2_000, 2_500, 2_999], [shifted], into: &gate).isEmpty)
        XCTAssertEqual(play([3_000], [shifted], into: &gate).map(\.timestampMs), [3_000])
    }

    func testLargeShapeChangeResetsEvenWithSameCenter() {
        var gate = AttentionGate()
        let smaller = TextRegion(
            bounds: NormalizedRect(x: 0.38, y: 0.46, width: 0.08, height: 0.06), quality: 0.95
        )

        XCTAssertTrue(play([0, 500, 1_000], [left], into: &gate).isEmpty)
        XCTAssertTrue(play([1_500, 2_000, 2_500], [smaller], into: &gate).isEmpty)
        XCTAssertEqual(play([3_000], [smaller], into: &gate).first?.region, smaller)
    }

    func testGapBeyondToleranceRestartsDwellAndExactGapIsAccepted() {
        var gate = AttentionGate()

        XCTAssertTrue(play([0, 750], [left], into: &gate).isEmpty)
        XCTAssertTrue(play([1_501, 2_251, 3_000], [left], into: &gate).isEmpty)
        XCTAssertEqual(play([3_001], [left], into: &gate).map(\.timestampMs), [3_001])
    }

    func testNegativeDuplicateAndOutOfOrderTimestampsAreIgnored() {
        var gate = AttentionGate()

        XCTAssertTrue(play([-1], [right], into: &gate).isEmpty)
        XCTAssertNil(gate.candidate)
        XCTAssertTrue(play([0, 500, 1_000], [left], into: &gate).isEmpty)
        XCTAssertTrue(play([1_000, 900], [], into: &gate).isEmpty)
        XCTAssertEqual(gate.candidate, left)
        XCTAssertEqual(play([1_500], [left], into: &gate).map(\.timestampMs), [1_500])
    }

    func testCooldownIsPerRegionAndExpiresAtExactlyTenSeconds() {
        var gate = AttentionGate()

        XCTAssertEqual(play([0, 500, 1_000, 1_500], [left], into: &gate).map(\.timestampMs), [1_500])
        XCTAssertEqual(play([2_000, 2_500, 3_000, 3_500], [right], into: &gate).map(\.timestampMs), [3_500])
        let returned = movedLeft(by: 0.01)
        let duringCooldown = Array(stride(from: Int64(4_000), through: 11_000, by: 500)) + [11_499]
        XCTAssertTrue(play(duringCooldown, [returned], into: &gate).isEmpty)
        XCTAssertEqual(play([11_500, 12_000], [returned], into: &gate).map(\.timestampMs), [11_500])
    }

    func testRecordedFixtureProducesExpectedTriggers() throws {
        var gate = AttentionGate()
        let recording = try AttentionFixtureSource.frames.map { try XCTUnwrap($0.attentionSample) }

        let triggers = recording.compactMap { gate.process($0) }

        XCTAssertEqual(triggers.map(\.timestampMs), [3_000, 5_000])
        XCTAssertNotEqual(triggers.first?.region, triggers.last?.region)
    }

    func testStopAndFailureClearAttentionAndOldRunCannotTrigger() throws {
        var state = SessionState()
        let first = try XCTUnwrap(state.start())
        let frames = AttentionFixtureSource.frames
        for frame in frames.prefix(4) {
            state.receive(frame, for: first)
        }
        XCTAssertNotNil(state.attentionCandidate)
        state.stop()
        XCTAssertNil(state.attentionCandidate)

        let second = try XCTUnwrap(state.start())
        for frame in frames {
            state.receive(frame, for: first)
        }
        XCTAssertNil(state.attentionCandidate)
        XCTAssertNil(state.lastAttentionTrigger)
        XCTAssertEqual(state.status, .starting)

        for frame in frames {
            state.receive(frame, for: second)
        }
        XCTAssertEqual(state.lastAttentionTrigger?.timestampMs, 5_000)
        state.fail("Disconnected", for: second)
        XCTAssertNil(state.attentionCandidate)
        XCTAssertNil(state.lastAttentionTrigger)

        let third = try XCTUnwrap(state.start())
        for frame in frames {
            state.receive(frame, for: third)
        }
        XCTAssertEqual(state.lastAttentionTrigger?.timestampMs, 5_000)
    }

    private func movedLeft(by offset: Double) -> TextRegion {
        let bounds = left.bounds
        return TextRegion(
            bounds: NormalizedRect(x: bounds.x + offset, y: bounds.y, width: bounds.width, height: bounds.height),
            quality: left.quality
        )
    }

    private func play(
        _ timestamps: [Int64], _ regions: [TextRegion], into gate: inout AttentionGate
    ) -> [AttentionTrigger] {
        timestamps.compactMap { gate.process(AttentionSample(timestampMs: $0, regions: regions)) }
    }
}
