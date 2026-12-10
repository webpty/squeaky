import CoreLocation
import MapKit
import Photos
import PhotosUI
import SqueakyCore
import SqueakyUI
import SwiftUI
import UIKit

/// Locations (1.0.6, David, 1 December 2026): the tracks from devices, and
/// places recorded by hand. Without Geotrac's tracks, the places alone.
struct LocationsTab: View {
    @ObservedObject var model: AppModel
    @State private var part = Part.tracks
    @State private var path: [String] = []

    enum Part: Hashable { case tracks, places }

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if model.useGeotracTracks, part == .tracks {
                    TracksList(model: model, path: $path)
                } else {
                    PlacesList(model: model)
                }
            }
            .safeAreaInset(edge: .top, spacing: 0) {
                if model.useGeotracTracks {
                    PartSwitch(part: $part)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 6)
                }
            }
            .navigationDestination(for: String.self) { id in
                if let track = model.tracks.first(where: { $0.id == id }) { TrackMapPage(model: model, track: track) }
            }
            // The last card's photo behind every tab, veiled (0.29.5, David, 16 November 2026).
            .background(Backdrop(image: model.sidebarImage))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { PageTitle(title: Words.t("Locations")) }
        }
    }
}

/// Tracks or Places, on a flat background: no glass (David, 30 November 2026).
private struct PartSwitch: View {
    @Binding var part: LocationsTab.Part

    var body: some View {
        HStack(spacing: 4) {
            choice(Words.t("Tracks"), .tracks)
            choice(Words.t("Places"), .places)
        }
        .padding(3)
        .background(Palette.panel, in: Capsule())
    }

    private func choice(_ title: String, _ value: LocationsTab.Part) -> some View {
        Button { part = value } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 7)
                .foregroundStyle(part == value ? Color.primary : Color.secondary)
                .background(part == value ? Palette.card : Color.clear, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(part == value ? .isSelected : [])
    }
}

/// The places recorded by hand, newest first, and the button that records one.
struct PlacesList: View {
    @ObservedObject var model: AppModel
    @StateObject private var finder = SpotFinder()
    @State private var finding = false
    @State private var problem: String?
    @State private var refused = false
    @State private var removing: Spot?
    // A place given to photos already in Photos (1.0.8, David).
    @State private var picking = false
    @State private var picked: [PhotosPickerItem] = []
    @State private var pickedIds: [String] = []
    @State private var choosing = false
    @State private var photosRefused = false
    @State private var adding: (Int, Int)?
    @State private var photosLine: String?

    var body: some View {
        List {
            Section {
                Button { Task { await record() } } label: {
                    Text(Words.t("Record this place")).lineLimit(1).frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(.heroBlue)
                .disabled(finding)
                .buttonRow()
                if finding { StatusRow(text: Words.t("Finding where you are"), busy: true) }
                if let problem { StatusRow(text: problem, busy: false) }
                Button(Words.t("Add location to photos")) { Task { await pick() } }
                    .buttonStyle(WideButton(.grey))
                    .disabled(finding || adding != nil)
                    .buttonRow()
                if let adding {
                    StatusRow(text: Words.t("Adding locations in Photos: {0} of {1}", adding.0.formatted(), adding.1.formatted()), busy: true)
                } else if let photosLine {
                    StatusRow(text: photosLine, busy: false)
                }
            }.cardRows()
            if !model.spots.isEmpty {
                Section {
                    ForEach(model.spots) { spot in
                        HStack(alignment: .top, spacing: 12) {
                            SpotMap(spot: spot)
                                .frame(width: MapThumbnails.size.width, height: MapThumbnails.size.height)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            VStack(alignment: .leading, spacing: 4) {
                                Text(Self.title(spot))
                                Text(When.current.dayAndTime(spot.at)).font(.caption).foregroundStyle(.secondary)
                            }
                            .lineLimit(1)
                        }
                        .swipeActions {
                            Button(Words.t("Remove"), role: .destructive) { removing = spot }
                        }
                        .contextMenu {
                            Button(Words.t("Remove"), systemImage: "trash", role: .destructive) { removing = spot }
                        }
                    }
                }.cardRows()
            }
        }
        .listSectionSpacing(.compact)
        .contentMargins(.top, 4, for: .scrollContent)
        .scrollContentBackground(.hidden)
        // Asked first, as every remove (1.0.2, David: "confirm everywhere").
        .alert(Words.t("Remove {0}?", removing.map(Self.title) ?? ""),
               isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } })) {
            Button(Words.t("Cancel"), role: .cancel) {}
            Button(Words.t("Remove"), role: .destructive) {
                if let spot = removing { model.removeSpot(spot.id) }
            }
        }
        .photosPicker(isPresented: $picking, selection: $picked, maxSelectionCount: 0,
                      matching: .any(of: [.images, .videos]), photoLibrary: .shared())
        .onChange(of: picked) { _, items in
            guard !items.isEmpty else { return }
            pickedIds = items.compactMap(\.itemIdentifier)
            picked = []
            if !pickedIds.isEmpty { choosing = true }
        }
        // A centred choice, never an arrow popup (David, 30 November 2026).
        .alert(Words.t("Add location"), isPresented: $choosing) {
            Button(Words.t("Here, now")) {
                Task { if let spot = await record() { await give(spot) } }
            }
            ForEach(model.spots.prefix(8)) { spot in
                Button(Self.title(spot)) { Task { await give(spot) } }
            }
            Button(Words.t("Cancel"), role: .cancel) {}
        }
        .alert(Words.t("Squeaky has no full access to Photos, so it can't add locations there."), isPresented: $photosRefused) {
            Button(Words.t("Cancel"), role: .cancel) {}
            Button(Words.t("Open Settings")) {
                if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
            }
        }
        // Access refused: the system keeps that setting, so the way there (David, 17 November 2026).
        .alert(Words.t("Location access is off for Squeaky."), isPresented: $refused) {
            Button(Words.t("Cancel"), role: .cancel) {}
            Button(Words.t("Open Settings")) {
                if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
            }
        }
    }

    /// Its name once looked up, else where it is in degrees.
    static func title(_ spot: Spot) -> String {
        spot.name ?? String(format: "%.5f, %.5f", spot.lat, spot.lon)
    }

    @discardableResult
    private func record() async -> Spot? {
        finding = true
        problem = nil
        defer { finding = false }
        do {
            let here = try await finder.current()
            await model.addSpot(lat: here.coordinate.latitude, lon: here.coordinate.longitude,
                                alt: here.verticalAccuracy >= 0 ? here.altitude : nil, at: here.timestamp)
            return model.spots.first
        } catch SpotFinder.Failure.refused {
            refused = true
        } catch {
            problem = Words.t("The phone could not tell where it is: {0}", error.localizedDescription)
        }
        return nil
    }

    /// Apple's own picker on the Photos library, once full access is given.
    private func pick() async {
        photosLine = nil
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        guard status == .authorized || status == .limited else {
            photosRefused = true
            return
        }
        picking = true
    }

    /// The place set on the chosen photos in Photos, each at its own time; a
    /// photo with a location already keeps it. The iPhone asks to allow it.
    private func give(_ spot: Spot) async {
        let ids = pickedIds
        pickedIds = []
        var assets: [PHAsset] = []
        PHAsset.fetchAssets(withLocalIdentifiers: ids, options: nil).enumerateObjects { asset, _, _ in assets.append(asset) }
        let bare = assets.filter { $0.location == nil }
        let kept = assets.count - bare.count
        var done = 0
        var stopped: String?
        adding = (0, bare.count)
        for start in stride(from: 0, to: bare.count, by: 100) {
            let batch = Array(bare[start..<min(start + 100, bare.count)])
            do {
                try await PHPhotoLibrary.shared().performChanges {
                    for asset in batch {
                        PHAssetChangeRequest(for: asset).location = CLLocation(
                            coordinate: CLLocationCoordinate2D(latitude: spot.lat, longitude: spot.lon),
                            altitude: spot.alt ?? 0, horizontalAccuracy: 10, verticalAccuracy: spot.alt == nil ? -1 : 10,
                            timestamp: asset.creationDate ?? spot.at)
                    }
                }
                done += batch.count
                adding = (done, bare.count)
            } catch {
                stopped = error.localizedDescription
                break
            }
        }
        adding = nil
        var line = stopped.map { Words.t("Locations added to {0} photos in Photos, then stopped: {1}", done.formatted(), $0) }
            ?? Words.t("Locations added to {0} photos in Photos", done.formatted())
        if kept > 0 { line += ". " + Words.t("{0} already had a location and kept it.", kept.formatted()) }
        photosLine = line
    }
}

/// The phone's location, once, asking for access the first time (Apple's
/// way: when it is needed, while Squeaky is open).
@MainActor
final class SpotFinder: NSObject, ObservableObject, CLLocationManagerDelegate {
    enum Failure: Error { case refused }

    private let manager = CLLocationManager()
    private var asking: CheckedContinuation<Void, Never>?
    private var locating: CheckedContinuation<CLLocation, Error>?

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    func current() async throws -> CLLocation {
        if manager.authorizationStatus == .notDetermined {
            await withCheckedContinuation { done in
                asking = done
                manager.requestWhenInUseAuthorization()
            }
        }
        switch manager.authorizationStatus {
        case .denied, .restricted: throw Failure.refused
        default: break
        }
        return try await withCheckedThrowingContinuation { done in
            locating?.resume(throwing: CancellationError())
            locating = done
            manager.requestLocation()
        }
    }

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            guard status != .notDetermined else { return }
            asking?.resume()
            asking = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let last = locations.last else { return }
        Task { @MainActor in
            locating?.resume(returning: last)
            locating = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            locating?.resume(throwing: error)
            locating = nil
        }
    }
}

/// A small Apple map around a place, with its dot in the middle.
struct SpotMap: View {
    let spot: Spot
    @Environment(\.colorScheme) private var scheme
    @State private var map: UIImage?

    var body: some View {
        ZStack {
            Color(.secondarySystemBackground)
            if let map { Image(uiImage: map).resizable().scaledToFill() }
            Circle().fill(Color.heroBlue).frame(width: 12, height: 12)
                .overlay(Circle().stroke(.white, lineWidth: 2))
        }
        .task(id: "\(spot.id)-\(scheme == .dark)") {
            let options = MKMapSnapshotter.Options()
            options.region = MKCoordinateRegion(center: CLLocationCoordinate2D(latitude: spot.lat, longitude: spot.lon),
                                                latitudinalMeters: 800, longitudinalMeters: 800)
            options.size = MapThumbnails.size
            options.traitCollection = UITraitCollection(userInterfaceStyle: scheme == .dark ? .dark : .light)
            map = try? await MKMapSnapshotter(options: options).start().image
        }
    }
}
