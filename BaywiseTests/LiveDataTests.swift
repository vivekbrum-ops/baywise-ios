import Foundation
import Testing
@testable import Baywise

/// Run by hand: TEST_RUNNER_BAYWISE_LIVE=1 xcodebuild test ...
@Suite(.enabled(if: ProcessInfo.processInfo.environment["BAYWISE_LIVE"] == "1"))
struct LiveDataTests {
    @Test func downloadsRealAreasThenReadsThemOffline() async throws {
        let configuration = try #require(AppConfiguration(bundle: .main))
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let testPoint = GeoPoint(latitude: 52.57, longitude: -0.24) // Peterborough, where we test
        let online = AreaRepository(baseURL: configuration.dataURL, client: URLSessionClient(),
                                    store: AreaStore(folder: folder))
        guard case .loaded(let first) = await online.areas(around: testPoint) else {
            Issue.record("nothing loaded")
            return
        }
        #expect(!first.places.isEmpty)
        #expect(first.missing.isEmpty)

        let offline = FakeServer()
        offline.goOffline()
        let later = Date.now.addingTimeInterval(48 * 3600)
        let again = AreaRepository(baseURL: configuration.dataURL, client: offline,
                                   store: AreaStore(folder: folder), now: { later })
        guard case .loaded(let second) = await again.areas(around: testPoint) else {
            Issue.record("nothing saved")
            return
        }
        #expect(second.places.count == first.places.count)
        #expect(second.isOutdated)
        print("LIVE places: \(first.places.count), saved files: \(AreaStore(folder: folder).savedNames)")
    }
}
