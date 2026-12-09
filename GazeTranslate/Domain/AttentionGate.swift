/// Coordinates are relative to the upright frame, with the origin at the top left.
struct NormalizedRect: Equatable, Sendable {
    let x: Double
    let y: Double
    let width: Double
    let height: Double

    var isValid: Bool {
        x >= 0 && y >= 0 && width > 0 && height > 0 && x + width <= 1 && y + height <= 1
    }

    private var area: Double { width * height }

    func intersectionArea(with other: Self) -> Double {
        let overlapWidth = max(0, min(x + width, other.x + other.width) - max(x, other.x))
        let overlapHeight = max(0, min(y + height, other.y + other.height) - max(y, other.y))
        return overlapWidth * overlapHeight
    }

    func intersectionOverUnion(with other: Self) -> Double {
        let intersection = intersectionArea(with: other)
        return intersection / (area + other.area - intersection)
    }

    func squaredCenterDistance(to other: Self) -> Double {
        let dx = (x + width / 2) - (other.x + other.width / 2)
        let dy = (y + height / 2) - (other.y + other.height / 2)
        return dx * dx + dy * dy
    }
}

struct TextRegion: Equatable, Sendable {
    let bounds: NormalizedRect
    let quality: Double
}

struct AttentionSample: Equatable, Sendable {
    /// Monotonic milliseconds relative to the start of the source recording.
    let timestampMs: Int64
    let regions: [TextRegion]
}

struct AttentionTrigger: Equatable, Sendable {
    let timestampMs: Int64
    let region: TextRegion
}

struct AttentionGate: Equatable {
    struct Configuration: Equatable {
        var centralZone = NormalizedRect(x: 0.3, y: 0.3, width: 0.4, height: 0.4)
        var minimumQuality = 0.7
        var minimumOverlap = 0.35
        var maximumCenterDistance = 0.06
        var maximumSampleGapMs: Int64 = 750
    }

    private struct Dwell: Equatable {
        var anchor: NormalizedRect
        var region: TextRegion
        let startedAtMs: Int64
    }

    private static let dwellMs: Int64 = 1_500
    private static let cooldownMs: Int64 = 10_000

    private let configuration: Configuration
    private var lastTimestampMs: Int64?
    private var dwell: Dwell?
    private var recentTriggers: [AttentionTrigger] = []

    init(configuration: Configuration = .init()) {
        self.configuration = configuration
    }

    var candidate: TextRegion? { dwell?.region }

    mutating func process(_ sample: AttentionSample) -> AttentionTrigger? {
        let now = sample.timestampMs
        guard now >= 0 else { return nil }
        if let last = lastTimestampMs {
            guard now > last else { return nil }
            if now - last > configuration.maximumSampleGapMs {
                dwell = nil
            }
        }
        lastTimestampMs = now
        recentTriggers.removeAll { now - $0.timestampMs >= Self.cooldownMs }

        let eligible = sample.regions.filter {
            $0.bounds.isValid && $0.quality >= configuration.minimumQuality && $0.quality <= 1
                && $0.bounds.intersectionArea(with: configuration.centralZone) > 0
        }

        if let current = dwell, let match = preferred(in: eligible.filter({
            matches($0.bounds, current.region.bounds) && matches($0.bounds, current.anchor)
        })) {
            dwell?.region = match
        } else {
            dwell = preferred(in: eligible).map {
                Dwell(anchor: $0.bounds, region: $0, startedAtMs: now)
            }
        }

        guard let current = dwell, now - current.startedAtMs >= Self.dwellMs,
              !recentTriggers.contains(where: { matches($0.region.bounds, current.region.bounds) })
        else { return nil }

        let trigger = AttentionTrigger(timestampMs: now, region: current.region)
        recentTriggers.append(trigger)
        // Keep subsequent samples within tolerance of the exact region that fired.
        dwell?.anchor = current.region.bounds
        return trigger
    }

    mutating func reset() {
        self = Self(configuration: configuration)
    }

    private func matches(_ first: NormalizedRect, _ second: NormalizedRect) -> Bool {
        let distance = configuration.maximumCenterDistance
        return first.squaredCenterDistance(to: second) <= distance * distance
            && first.intersectionOverUnion(with: second) >= configuration.minimumOverlap
    }

    private func preferred(in regions: [TextRegion]) -> TextRegion? {
        regions.min { first, second in
            let a = first.bounds
            let b = second.bounds
            return (a.squaredCenterDistance(to: configuration.centralZone), -first.quality,
                    a.x, a.y, a.width, a.height)
                < (b.squaredCenterDistance(to: configuration.centralZone), -second.quality,
                   b.x, b.y, b.width, b.height)
        }
    }
}
