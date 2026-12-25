import Foundation
import Observation

enum MapStatus: Equatable, Sendable {
    case loading, noLocation, noneHere, outdated, partlyMissing, downloadFailed, needsAppUpdate

    var canRetry: Bool {
        switch self {
        case .noLocation, .outdated, .partlyMissing, .downloadFailed: true
        case .loading, .noneHere, .needsAppUpdate: false
        }
    }
}

/// Where the map should move to. Each request is new, even for the same place.
struct CameraRequest: Equatable {
    let id = UUID()
    let center: GeoPoint
}

@Observable @MainActor
final class MapViewModel {
    private(set) var places: [Place] = []
    private(set) var status: MapStatus?
    private(set) var camera: CameraRequest?
    private(set) var isLocationDenied = false
    private(set) var selected: Place?
    private(set) var credits: DataCredits?

    private let areas: any AreaProviding
    private let location: any LocationProviding
    private var point: GeoPoint?
    private var loadNumber = 0

    init(areas: any AreaProviding, location: any LocationProviding) {
        self.areas = areas
        self.location = location
    }

    /// Moves to the user and loads the car parks there.
    func locate() async {
        for await outcome in location.updates() {
            switch outcome {
            case .found(let found):
                isLocationDenied = false
                camera = CameraRequest(center: found)
                await load(found)
                return
            case .denied:
                isLocationDenied = true
                if status == .noLocation { status = nil }
                return
            case .unavailable:
                if point == nil { status = .noLocation }
            }
        }
    }

    /// Permission may have been given in Settings while the app was away.
    func becameActive() async {
        if isLocationDenied { await locate() }
    }

    func retry() async {
        if let point {
            await load(point)
        } else {
            await locate()
        }
    }

    func select(_ id: Place.ID?) {
        selected = places.first { $0.id == id }
    }

    func loadCredits() async {
        credits = await areas.credits()
    }

    private func load(_ point: GeoPoint) async {
        self.point = point
        loadNumber += 1
        let number = loadNumber
        status = .loading

        if let saved = await areas.savedAreas(around: point), number == loadNumber {
            show(saved.places)
        }
        let result = await areas.areas(around: point)
        // A newer load has started, so this answer is for somewhere else.
        guard number == loadNumber else { return }

        switch result {
        case .unavailable(.couldNotDownload):
            status = .downloadFailed
        case .unavailable(.needsAppUpdate):
            status = .needsAppUpdate
        case .loaded(let load):
            show(load.places)
            status = Self.status(for: load)
        }
    }

    private func show(_ new: [Place]) {
        places = new
        select(selected?.id)
    }

    private static func status(for load: AreaLoad) -> MapStatus? {
        if load.needsAppUpdate { return .needsAppUpdate }
        if !load.missing.isEmpty { return load.places.isEmpty ? .downloadFailed : .partlyMissing }
        if load.isOutdated { return .outdated }
        return load.places.isEmpty ? .noneHere : nil
    }
}
