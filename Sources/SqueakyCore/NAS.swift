import Foundation

// MARK: - Sending one photo

/// Where one photo's send has got, as the Queue page says it.
public enum SendStep: Equatable, Sendable {
    /// Seeing whether it is on the NAS already, and under which name it goes.
    case looking
    /// Its share that has reached the NAS.
    case sending(Double)
    /// Its share read back from the NAS and compared.
    case checking(Double)
    /// Its dates and final name.
    case naming

    public var text: String {
        switch self {
        case .looking: return Words.t("Looking")
        case .sending(let f): return Words.t("Sending {0}%", Int((f * 100).rounded(.down)))
        case .checking(let f): return Words.t("Checking {0}%", Int((f * 100).rounded(.down)))
        case .naming: return Words.t("Naming")
        }
    }

    /// The step alone, without its share.
    public var word: String {
        switch self {
        case .looking: return Words.t("Looking")
        case .sending: return Words.t("Sending")
        case .checking: return Words.t("Checking")
        case .naming: return Words.t("Naming")
        }
    }

    /// How far the whole photo has got, each step given its share of the
    /// time: Looking and Naming can't tell how far they are, so they show
    /// where they start.
    public func whole(_ w: StepWeights) -> Double {
        switch self {
        case .looking: return 0
        case .sending(let f): return w.looking + f * w.sending
        case .checking(let f): return w.looking + w.sending + f * w.checking
        case .naming: return w.looking + w.sending + w.checking
        }
    }

    /// Which step, for timing: 0 to 3.
    public var index: Int {
        switch self {
        case .looking: return 0
        case .sending: return 1
        case .checking: return 2
        case .naming: return 3
        }
    }
}

// MARK: - Reaching the NAS

