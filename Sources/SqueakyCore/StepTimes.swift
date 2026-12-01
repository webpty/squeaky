import Foundation

/// Each step's share of a photo's time going up to the NAS: how much of the
/// bar it fills.
public struct StepWeights: Equatable, Sendable {
    public var looking: Double
    public var sending: Double
    public var checking: Double
    public var naming: Double

    public init(looking: Double, sending: Double, checking: Double, naming: Double) {
        self.looking = looking
        self.sending = sending
        self.checking = checking
        self.naming = naming
    }

    /// Until a link has photos timed.
    public static let guess = StepWeights(looking: 0.02, sending: 0.60, checking: 0.36, naming: 0.02)
    /// To the buffer server: going up is the whole of it, the fingerprint checked
    /// there (0.31.7, David: "62% is the maximum value I see").
    public static let buffer = StepWeights(looking: 0, sending: 1, checking: 0, naming: 0)
}

/// How fast whole photos went up to the NAS, kept for each address and
/// between launches, so the time left shows from the start and survives a
/// break (David, 5 November 2026: it "easily loses the estimation").
public struct SendSpeeds: Codable, Equatable, Sendable {
    /// Photos the time left goes by, per address: the latest, so a slow patch shows.
    public static let recent = 20
    /// Photos kept per address for slow, average and fast.
    public static let kept = 200
    /// Photos timed, all addresses together, before a speed is called slow or fast.
    public static let neededToRate = 10

    public struct Sample: Codable, Equatable, Sendable {
        public var bytes: Int64
        public var seconds: Double
        public var speed: Double { bytes > 0 && seconds > 0 ? Double(bytes) / seconds : 0 }
    }

    /// Per address, oldest first.
    public var byAddress: [String: [Sample]] = [:]

    public init() {}

    public mutating func add(bytes: Int64, seconds: Double, for address: String) {
        guard bytes > 0, seconds > 0 else { return }
        var list = byAddress[address] ?? []
        list.append(Sample(bytes: bytes, seconds: seconds))
        byAddress[address] = Array(list.suffix(Self.kept))
    }

    /// Bytes a second over the latest photos through this address; nil before the first.
    public func rate(for address: String) -> Double? {
        let list = (byAddress[address] ?? []).suffix(Self.recent)
        let bytes = list.reduce(0) { $0 + Double($1.bytes) }, seconds = list.reduce(0) { $0 + $1.seconds }
        guard bytes > 0, seconds > 0 else { return nil }
        return bytes / seconds
    }

    /// Seconds to send this many bytes through this address, at its recent pace.
    public func seconds(for bytes: Double, through address: String) -> TimeInterval? {
        rate(for: address).map { max(0, bytes) / $0 }
    }

    public enum Rating: String, Sendable {
        case verySlow = "Very slow", slow = "Slow", average = "Average", fast = "Fast"
    }

    /// Where this speed falls among every photo timed, home and away: the
    /// slowest tenth very slow, the rest of the slowest third slow, the fastest third fast.
    public func rating(of speed: Double) -> Rating? {
        let all = byAddress.values.flatMap { $0 }.map(\.speed).filter { $0 > 0 }
        guard all.count >= Self.neededToRate, speed > 0 else { return nil }
        let below = Double(all.filter { $0 < speed }.count) / Double(all.count)
        // The slowest tenth: very slow (0.29.41, David).
        if below < 0.1 { return .verySlow }
        if below < 1.0 / 3 { return .slow }
        if below >= 2.0 / 3 { return .fast }
        return .average
    }

    /// The latest photo's speed through this address.
    public func latest(for address: String) -> Double? {
        byAddress[address]?.last?.speed
    }
}
