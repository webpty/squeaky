import CoreLocation
import MapKit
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

    private func record() async {
        finding = true
        problem = nil
        defer { finding = false }
        do {
            let here = try await finder.current()
            await model.addSpot(lat: here.coordinate.latitude, lon: here.coordinate.longitude,
                                alt: here.verticalAccuracy >= 0 ? here.altitude : nil, at: here.timestamp)
        } catch SpotFinder.Failure.refused {
            refused = true
        } catch {
            problem = Words.t("The phone could not tell where it is: {0}", error.localizedDescription)
        }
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
