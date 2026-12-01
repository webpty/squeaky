import CryptoKit
import Foundation

// MARK: - Sending one photo

public enum NASError: Error, LocalizedError, Equatable {
    /// The NAS can't be reached, or the connection broke off: try again later.
    case offline(String)
    /// The NAS has no room left.
    case full
    /// This photo can't be sent, and why.
    case failed(String)

    public var errorDescription: String? {
        switch self {
        case .offline(let why), .failed(let why): return why
        case .full: return Words.t("NAS full")
        }
    }

    /// Errors that mean the connection went, not the file.
    static let broken: Set<Int32> = [ENOTCONN, ENETDOWN, ENETUNREACH, ENETRESET, EHOSTDOWN, EHOSTUNREACH, ETIMEDOUT,
                                     ECONNRESET, ECONNABORTED, ECONNREFUSED, EPIPE, ENXIO, EIO, ESTALE]

    /// What a file error means for the queue: the connection went, the NAS is
    /// full, or this one photo failed.
    static func from(_ error: Error, doing: String) -> NASError {
        if let known = error as? NASError { return known }
        let ns = error as NSError
        let posix: Int32? = ns.domain == NSPOSIXErrorDomain ? Int32(ns.code)
            : (ns.userInfo[NSUnderlyingErrorKey] as? NSError).flatMap { $0.domain == NSPOSIXErrorDomain ? Int32($0.code) : nil }
        if let posix {
            if posix == ENOSPC || posix == EDQUOT { return .full }
            if broken.contains(posix) { return .offline(Words.t("The connection to the NAS broke off.")) }
            if posix == EACCES || posix == EPERM || posix == EROFS { return .failed(Words.t("The NAS refused to write it.")) }
        }
        if ns.domain == NSCocoaErrorDomain {
            if ns.code == NSFileWriteOutOfSpaceError { return .full }
            if [NSFileWriteNoPermissionError, NSFileReadNoPermissionError, NSFileWriteVolumeReadOnlyError].contains(ns.code) {
                return .failed(Words.t("The NAS refused to write it."))
            }
        }
        return .failed("\(doing): \(error.localizedDescription)")
    }
}

/// Where someone's photos go on the NAS, as kept in People: "homes/david/Photos"
/// is the shared folder "homes" and the path "david/Photos" inside it.
public struct NASFolder: Equatable, Sendable {
    public var share: String
    public var path: String

    public init?(_ text: String?) {
        let parts = (text ?? "").split(separator: "/").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard let first = parts.first else { return nil }
        share = first
        path = parts.dropFirst().joined(separator: "/")
    }

    /// The folder itself, inside the shared folder open on this Mac.
    public func folder(in share: URL) -> URL {
        path.isEmpty ? share : share.appendingPathComponent(path, isDirectory: true)
    }
}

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

/// A shared folder of the NAS, open on this Mac.
public struct NASConnection: Equatable, Sendable {
    /// Where the shared folder is on this Mac.
    public var folder: URL
    /// The address that answered.
    public var address: String
    /// Opened by Squeaky, and closed again when nothing is waiting; a shared
    /// folder Finder opened is left alone.
    public var ours: Bool

    public init(folder: URL, address: String, ours: Bool) {
        self.folder = folder
        self.address = address
        self.ours = ours
    }
}

/// What the queue needs from the NAS.
public protocol NASPort: Sendable {
    /// The shared folder, open, from the first address that answers.
    func connect(share: String) async throws -> NASConnection
    func disconnect(_ connection: NASConnection) async
}

