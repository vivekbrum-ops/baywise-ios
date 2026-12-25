import Foundation
import Testing
@testable import Baywise

@MainActor
struct MapViewModelTests {
    private let here = GeoPoint(latitude: 52.04, longitude: -0.77)

    nonisolated private static func place(_ id: String) -> Place {
        Place(id: id, latitude: 52, longitude: 0, isSure: true)
    }

    private func model(_ areas: FakeAreas, _ outcomes: [LocationOutcome]) -> MapViewModel {
        MapViewModel(areas: areas, location: FakeLocation(outcomes: outcomes))
    }

    @Test func movesToTheUserAndShowsCarParksThere() async {
        let areas = FakeAreas(result: .loaded(AreaLoad(places: [Self.place("a")])))
        let model = model(areas, [.found(here)])
        await model.locate()
        #expect(model.camera?.center == here)
        #expect(model.places.map(\.id) == ["a"])
        #expect(model.status == nil)
        #expect(await areas.points == [here])
    }

    @Test func showsSavedCarParksWhileTheDownloadRuns() async {
        let areas = FakeAreas(saved: AreaLoad(places: [Self.place("old")]),
                              result: .loaded(AreaLoad(places: [Self.place("new")])))
        let model = model(areas, [.found(here)])
        nonisolated(unsafe) var during: [String] = []
        nonisolated(unsafe) var statusDuring: MapStatus?
        await areas.whileDownloading {
            during = model.places.map(\.id)
            statusDuring = model.status
        }
        await model.locate()
        #expect(during == ["old"])
        #expect(statusDuring == .loading)
        #expect(model.places.map(\.id) == ["new"])
    }

    @Test func withoutPermissionNothingIsLoaded() async {
        let areas = FakeAreas(result: .loaded(AreaLoad()))
        let model = model(areas, [.denied])
        await model.locate()
        #expect(model.isLocationDenied)
        #expect(model.camera == nil)
        #expect(await areas.points.isEmpty)
    }

    @Test func keepsWaitingWhenThereIsNoFixYet() async {
        let areas = FakeAreas(result: .loaded(AreaLoad(places: [Self.place("a")])))
        let model = model(areas, [.unavailable, .found(here)])
        await model.locate()
        #expect(model.places.map(\.id) == ["a"])
        #expect(model.status == nil)
    }

    @Test func saysWhenThereIsNoFix() async {
        let model = model(FakeAreas(result: .loaded(AreaLoad())), [.unavailable])
        await model.locate()
        #expect(model.status == .noLocation)
    }

    @Test(arguments: [
        (AreaResult.loaded(AreaLoad()), MapStatus.noneHere),
        (.unavailable(.couldNotDownload), .downloadFailed),
        (.unavailable(.needsAppUpdate), .needsAppUpdate),
        (.loaded(AreaLoad(missing: [GridSquare(row: 1, column: 1)])), .downloadFailed),
        (.loaded(AreaLoad(places: [place("a")], missing: [GridSquare(row: 1, column: 1)])), .partlyMissing),
        (.loaded(AreaLoad(places: [place("a")], isOutdated: true)), .outdated),
        (.loaded(AreaLoad(places: [place("a")], isOutdated: true, needsAppUpdate: true)), .needsAppUpdate),
    ])
    func saysWhatHappened(result: AreaResult, status: MapStatus) async {
        let model = model(FakeAreas(result: result), [.found(here)])
        await model.locate()
        #expect(model.status == status)
    }

    @Test func tryingAgainLoadsTheSamePlace() async {
        let areas = FakeAreas(result: .unavailable(.couldNotDownload))
        let model = model(areas, [.found(here)])
        await model.locate()
        await model.retry()
        #expect(await areas.points == [here, here])
    }

    @Test func aSelectionThatIsNoLongerShownIsCleared() async {
        let areas = FakeAreas(result: .loaded(AreaLoad(places: [Self.place("a")])))
        let model = model(areas, [.found(here)])
        await model.locate()
        model.select("a")
        #expect(model.selected?.id == "a")
        await areas.setResult(.loaded(AreaLoad(places: [Self.place("b")])))
        await model.retry()
        #expect(model.selected == nil)
    }
}

private struct FakeLocation: LocationProviding {
    let outcomes: [LocationOutcome]

    func updates() -> AsyncStream<LocationOutcome> {
        AsyncStream { continuation in
            outcomes.forEach { continuation.yield($0) }
            continuation.finish()
        }
    }
}

private actor FakeAreas: AreaProviding {
    private(set) var points: [GeoPoint] = []
    private let saved: AreaLoad?
    private var result: AreaResult
    private var during: (@MainActor @Sendable () -> Void)?

    init(saved: AreaLoad? = nil, result: AreaResult) {
        self.saved = saved
        self.result = result
    }

    func setResult(_ new: AreaResult) { result = new }
    func whileDownloading(_ body: @escaping @MainActor @Sendable () -> Void) { during = body }

    func savedAreas(around point: GeoPoint) -> AreaLoad? { saved }

    func areas(around point: GeoPoint) async -> AreaResult {
        points.append(point)
        await during?()
        return result
    }

    func credits() -> DataCredits? { nil }
}
