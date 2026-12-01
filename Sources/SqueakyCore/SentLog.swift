import Foundation

/// One photo that reached the NAS and passed the check on arrival, kept for
/// good. Removing the Mac copy later goes by this alone: Squeaky never looks
/// at the NAS again, where photos may be sorted, renamed or deleted
/// (David, 5 November 2026).
public struct SentRecord: Codable, Equatable, Sendable {
    public var personId: UUID
    /// The copy on this Mac.
    public var localPath: String
    /// Its place under the person's NAS folder, as it landed: "2026.10.29/IMG_0001.jpg".
    public var nasPath: String
    public var sent: Date
    /// The Mac copy as it was sent: a copy changed since is not the one on the NAS.
    public var size: Int64
    public var modified: Date

    public init(personId: UUID, localPath: String, nasPath: String, sent: Date, size: Int64, modified: Date) {
        self.personId = personId
        self.localPath = localPath
        self.nasPath = nasPath
        self.sent = sent
        self.size = size
        self.modified = modified
    }

    /// The Mac copy's size and modification date now; nil when it is gone.
    public static func stamp(_ path: String) -> (size: Int64, modified: Date)? {
        guard let attributes = try? FileManager.default.attributesOfItem(atPath: path),
              let size = (attributes[.size] as? NSNumber)?.int64Value,
              let modified = attributes[.modificationDate] as? Date else { return nil }
        return (size, modified)
    }
}

public protocol SentLogPort: Sendable {
    func load() throws -> [SentRecord]
    func add(_ records: [SentRecord]) throws
    func save(_ records: [SentRecord]) throws
}

/// `sent.jsonl` in Squeaky's folder in Application Support: a line per photo,
/// added to as photos go, written whole only when copies are removed.
public struct SentLogFile: SentLogPort {
    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    public static func standard() -> SentLogFile {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return SentLogFile(url: support.appendingPathComponent("Squeaky/sent.jsonl"))
    }

    static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .secondsSince1970
        e.outputFormatting = [.sortedKeys]
        return e
    }()

    public func load() throws -> [SentRecord] {
        guard FileManager.default.fileExists(atPath: url.path) else { return [] }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        // A line cut short by a crash is passed over, the rest kept.
        return try Data(contentsOf: url).split(separator: UInt8(ascii: "\n")).compactMap {
            try? decoder.decode(SentRecord.self, from: Data($0))
        }
    }

    public func add(_ records: [SentRecord]) throws {
        guard !records.isEmpty else { return }
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        var data = Data()
        for record in records {
            data.append(try Self.encoder.encode(record))
            data.append(UInt8(ascii: "\n"))
        }
        if let handle = try? FileHandle(forWritingTo: url) {
            defer { try? handle.close() }
            try handle.seekToEnd()
            try handle.write(contentsOf: data)
        } else {
            try data.write(to: url, options: .atomic)
        }
    }

    public func save(_ records: [SentRecord]) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        var data = Data()
        for record in records {
            data.append(try Self.encoder.encode(record))
            data.append(UInt8(ascii: "\n"))
        }
        try data.write(to: url, options: .atomic)
    }
}

