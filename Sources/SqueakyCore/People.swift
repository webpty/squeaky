import Foundation
import ImageIO

public struct Person: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var name: String
    /// Where this person's photos are saved on this Mac.
    public var saveFolder: String?

    public init(id: UUID = UUID(), name: String, saveFolder: String? = nil) {
        self.id = id
        self.name = name
        self.saveFolder = saveFolder
    }
}

/// The time zone a camera's clock is set to.
public enum CameraZone: Equatable, Sendable {
    /// The camera writes its zone into each photo.
    case fromPhoto
    /// The camera writes none; its clock is set to this zone.
    case fixed(String)
    case notSet
}

public struct Camera: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var personId: UUID
    /// As the photos record it, which is how a photo finds its camera.
    public var model: String
    /// The body's serial number, when its photos carry one (1.0.7): the
    /// camera is then known by it, across cards, people and phones.
    public var serial: String?
    public var zone: CameraZone
    /// Seconds the camera's clock is ahead of the real time; negative when
    /// behind. Nil until set: its photos then go to the review list.
    public var offsetSeconds: Int?
    /// The newest software version its photos have shown, and when the photo
    /// that showed it was taken, by the camera's clock.
    public var firmware: String?
    public var firmwareSeen: Date?
    /// Every offset code photo, oldest first: the clock's drift is worked out
    /// from them, and photos are matched with it (David, 1 November 2026).
    public var readings: [ClockReading] = []
    /// When the offset was last set, here or on another device: the newest
    /// wins when devices share their offsets (0.29.1).
    public var offsetSet: Date?

    /// When the offset was set, as best known: before 0.29.1, the last reading.
    public var offsetDate: Date { offsetSet ?? readings.last?.at ?? .distantPast }

    public init(id: UUID = UUID(), personId: UUID, model: String, serial: String? = nil, zone: CameraZone, offsetSeconds: Int? = nil) {
        self.id = id
        self.personId = personId
        self.model = model
        self.serial = serial
        self.zone = zone
        self.offsetSeconds = offsetSeconds
    }

    /// The offset follows the readings, drift included, while it is the last
    /// reading's: an offset typed or slid by hand since takes over.
    public var followsReadings: Bool {
        guard let last = readings.last else { return false }
        return offsetSeconds == Int(last.offset.rounded())
    }

    /// A new offset code photo: kept with the others, and the offset set from it.
    public mutating func add(_ reading: ClockReading) {
        readings.removeAll { abs($0.at.timeIntervalSince(reading.at)) < 60 }
        readings.append(reading)
        readings.sort { $0.at < $1.at }
        offsetSeconds = Int((readings.last?.offset ?? reading.offset).rounded())
    }

    private enum CodingKeys: String, CodingKey { case id, personId, model, serial, zone, zoneId, offsetSeconds, firmware, firmwareSeen, readings, offsetSet }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        personId = try c.decode(UUID.self, forKey: .personId)
        model = try c.decode(String.self, forKey: .model)
        serial = try c.decodeIfPresent(String.self, forKey: .serial)
        offsetSeconds = try c.decodeIfPresent(Int.self, forKey: .offsetSeconds)
        firmware = try c.decodeIfPresent(String.self, forKey: .firmware)
        firmwareSeen = try c.decodeIfPresent(Date.self, forKey: .firmwareSeen)
        readings = try c.decodeIfPresent([ClockReading].self, forKey: .readings) ?? []
        offsetSet = try c.decodeIfPresent(Date.self, forKey: .offsetSet)
        switch try c.decode(String.self, forKey: .zone) {
        case "photo": zone = .fromPhoto
        case "fixed": zone = .fixed(try c.decode(String.self, forKey: .zoneId))
        default: zone = .notSet
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(personId, forKey: .personId)
        try c.encode(model, forKey: .model)
        try c.encodeIfPresent(serial, forKey: .serial)
        try c.encodeIfPresent(offsetSeconds, forKey: .offsetSeconds)
        try c.encodeIfPresent(firmware, forKey: .firmware)
        try c.encodeIfPresent(firmwareSeen, forKey: .firmwareSeen)
        if !readings.isEmpty { try c.encode(readings, forKey: .readings) }
        try c.encodeIfPresent(offsetSet, forKey: .offsetSet)
        switch zone {
        case .fromPhoto: try c.encode("photo", forKey: .zone)
        case .fixed(let id): try c.encode("fixed", forKey: .zone); try c.encode(id, forKey: .zoneId)
        case .notSet: try c.encode("unset", forKey: .zone)
        }
    }
}

/// Everyone, their cameras and the lenses their photos name, as kept on this Mac.
public struct PeopleBook: Codable, Equatable, Sendable {
    public var people: [Person]
    public var cameras: [Camera]
    public var lenses: [Lens]

    public init(people: [Person] = [], cameras: [Camera] = [], lenses: [Lens] = []) {
        self.people = people
        self.cameras = cameras
        self.lenses = lenses
    }

    private enum CodingKeys: String, CodingKey { case people, cameras, lenses }

    /// A book from before 0.14.1 has no lenses.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        people = try c.decode([Person].self, forKey: .people)
        cameras = try c.decode([Camera].self, forKey: .cameras)
        lenses = try c.decodeIfPresent([Lens].self, forKey: .lenses) ?? []
    }

    public func person(_ id: UUID) -> Person? {
        people.first { $0.id == id }
    }

    public func cameras(of personId: UUID) -> [Camera] {
        cameras.filter { $0.personId == personId }
    }

    /// The camera a photo came from: its owner's camera with that model.
    /// With a serial number, the camera with that number, else one of that
    /// model not yet known by a number (1.0.7); without, the first of that model.
    public func camera(personId: UUID, model: String, serial: String? = nil) -> Camera? {
        let wanted = model.trimmingCharacters(in: .whitespaces).lowercased()
        let mine = cameras.filter { $0.personId == personId && $0.model.trimmingCharacters(in: .whitespaces).lowercased() == wanted }
        guard let serial else { return mine.first }
        return mine.first { $0.serial == serial } ?? mine.first { $0.serial == nil }
    }

    /// The camera a photo came from.
    public func camera(personId: UUID, of photo: ScannedPhoto) -> Camera? {
        photo.model.flatMap { camera(personId: personId, model: $0, serial: photo.serial) }
    }

    public mutating func save(_ person: Person) {
        if let i = people.firstIndex(where: { $0.id == person.id }) { people[i] = person } else { people.append(person) }
    }

    /// Takes the person and their cameras off the list. Photos are never touched.
    public mutating func remove(person id: UUID) {
        people.removeAll { $0.id == id }
        cameras.removeAll { $0.personId == id }
    }

    public mutating func save(_ camera: Camera) {
        if let i = cameras.firstIndex(where: { $0.id == camera.id }) { cameras[i] = camera } else { cameras.append(camera) }
    }

    public mutating func remove(camera id: UUID) {
        cameras.removeAll { $0.id == id }
    }
}

public protocol PeopleStorePort: Sendable {
    func load() throws -> PeopleBook?
    func save(_ book: PeopleBook) throws
}

/// `people.json` in Squeaky's folder in Application Support, written whole.
public struct PeopleStoreFile: PeopleStorePort {
    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    public static func standard() -> PeopleStoreFile {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return PeopleStoreFile(url: support.appendingPathComponent("Squeaky/people.json"))
    }

    public func load() throws -> PeopleBook? {
        guard FileManager.default.fileExists(atPath: url.path) else { return nil }
        return try JSONDecoder().decode(PeopleBook.self, from: Data(contentsOf: url))
    }

    public func save(_ book: PeopleBook) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try encoder.encode(book).write(to: url, options: .atomic)
    }
}

