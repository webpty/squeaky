import Foundation

/// A place recorded by hand from the phone's location (1.0.6, David, 1 December
/// 2026): for photos taken where no track runs, at home or in a hotel. Shown
/// as Places on the Locations page, and given to photos with Add location.
public struct Spot: Codable, Identifiable, Equatable, Sendable {
    public var id: UUID
    public var lat: Double
    public var lon: Double
    public var alt: Double?
    /// When it was recorded.
    public var at: Date
    /// Where it is, once looked up.
    public var name: String?

    public init(id: UUID = UUID(), lat: Double, lon: Double, alt: Double?, at: Date, name: String? = nil) {
        self.id = id
        self.lat = lat
        self.lon = lon
        self.alt = alt
        self.at = at
        self.name = name
    }
}

/// The places, kept on the phone in one file beside the people list.
public struct SpotStoreFile: Sendable {
    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    public func load() -> [Spot] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? Data(contentsOf: url)).flatMap { try? decoder.decode([Spot].self, from: $0) } ?? []
    }

    public func save(_ spots: [Spot]) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try encoder.encode(spots).write(to: url, options: .atomic)
    }
}

public extension Placement {
    /// Where a photo goes when a place was given to it by hand: its own
    /// location first, then the place. The moment is the photo's real one
    /// when its camera's offset is known, else its clock read in `zone`.
    static func by(_ spot: Spot, photo: ScannedPhoto, camera: Camera?, zone: TimeZone) -> Placement {
        if photo.hasLocation { return .ownLocation }
        let moment: Date
        switch Moments.moment(photo, camera: camera) {
        case .success(let real):
            moment = real
        case .failure:
            let clock = Moments.clockReading(photo) ?? spot.at
            moment = clock.addingTimeInterval(-TimeInterval(zone.secondsFromGMT(for: clock)))
        }
        return .matched(Position(lat: spot.lat, lon: spot.lon, alt: spot.alt, moment: moment, fromPoint: 0))
    }
}
