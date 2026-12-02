import Foundation

/// One list of camera offsets for everyone with a key on the server (1.0.7,
/// David, 2 December 2026): each camera by its serial number, with its newest
/// offset and whose it is. An offset code photographed with Amanda's camera on
/// David's phone reaches Amanda's phone, and a card that is someone else's is
/// named after the owner of its cameras.
public enum SharedCameras {
    public struct Entry: Codable, Equatable, Sendable {
        /// The person's name on the server ("amanda"), set by the owner's own phones.
        public var owner: String?
        public var camera: Camera

        public init(owner: String?, camera: Camera) {
            self.owner = owner
            self.camera = camera
        }

        public var serial: String { camera.serial ?? "" }
    }

    public struct File: Codable, Sendable {
        public var cameras: [Entry]
        public var updatedAt: Date

        public init(cameras: [Entry], updatedAt: Date) {
            self.cameras = cameras
            self.updatedAt = updatedAt
        }
    }

    /// The two lists as one, by serial number: the offset set most recently
    /// wins; an owner named in `mine` wins, else the one already there.
    public static func merge(_ theirs: [Entry], _ mine: [Entry]) -> [Entry] {
        var by: [String: Entry] = [:]
        func take(_ entry: Entry, claiming: Bool) {
            guard let serial = entry.camera.serial, !serial.isEmpty else { return }
            guard var known = by[serial] else { by[serial] = entry; return }
            if claiming, let owner = entry.owner { known.owner = owner }
            if known.owner == nil { known.owner = entry.owner }
            if newer(entry.camera, than: known.camera) { known.camera = taking(entry.camera, into: known.camera) }
            by[serial] = known
        }
        for entry in theirs { take(entry, claiming: false) }
        for entry in mine { take(entry, claiming: true) }
        return by.values.sorted { $0.serial < $1.serial }
    }

    /// True when `camera` holds an offset set more recently than `than`'s.
    public static func newer(_ camera: Camera, than: Camera) -> Bool {
        camera.offsetSeconds != nil && (than.offsetSeconds == nil || camera.offsetDate > than.offsetDate)
    }

    /// `into` with `from`'s offset, readings and the date it was set; its zone too when `into` has none.
    public static func taking(_ from: Camera, into: Camera) -> Camera {
        var next = into
        next.offsetSeconds = from.offsetSeconds
        next.readings = from.readings
        next.offsetSet = from.offsetDate
        if next.zone == .notSet { next.zone = from.zone }
        return next
    }

    static let coder: (JSONEncoder, JSONDecoder) = {
        let e = JSONEncoder(), d = JSONDecoder()
        e.dateEncodingStrategy = .secondsSince1970
        d.dateDecodingStrategy = .secondsSince1970
        e.outputFormatting = [.sortedKeys]
        return (e, d)
    }()

    public static func encode(_ file: File) throws -> Data { try coder.0.encode(file) }
    public static func decode(_ data: Data) throws -> File { try coder.1.decode(File.self, from: data) }

    /// "Amanda" from "amanda": names on the server are kept as the NAS has them.
    public static func shown(_ name: String) -> String {
        name.prefix(1).uppercased() + name.dropFirst()
    }
}
