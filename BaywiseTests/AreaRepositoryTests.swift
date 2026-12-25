import Foundation
import Testing
@testable import Baywise

struct AreaRepositoryTests {
    let server = FakeServer()
    let clock = TestClock()
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    let point = GeoPoint(latitude: 52.04, longitude: -0.77) // r15c27

    /// A new one each time stands for a fresh launch of the app.
    private func repository() -> AreaRepository {
        AreaRepository(baseURL: URL(string: "https://example.com")!, client: server,
                       store: AreaStore(folder: folder), now: { [clock] in clock.now })
    }

    private func load(_ repository: AreaRepository) async throws -> AreaLoad {
        guard case .loaded(let load) = await repository.areas(around: point) else {
            throw Unloaded()
        }
        return load
    }
    private struct Unloaded: Error {}

    private func ids(_ load: AreaLoad) -> [String] { load.places.map(\.id).sorted() }

    @Test func downloadsOnlyTheListedSquaresNearby() async throws {
        server.publish(["r15c27": "aaa", "r16c28": "bbb", "r1c1": "far"])
        let load = try await load(repository())
        #expect(ids(load) == ["aaa", "bbb"])
        #expect(load.missing.isEmpty)
        #expect(!load.isOutdated)
        #expect(server.requests.sorted() == ["areas/r15c27-aaa.json", "areas/r16c28-bbb.json", "index.json"])
    }

    @Test func usesSavedFilesWithoutAskingAgainForSixHours() async throws {
        server.publish(["r15c27": "aaa"])
        _ = try await load(repository())
        server.clearRequests()
        clock.advance(hours: 5)
        #expect(ids(try await load(repository())) == ["aaa"])
        #expect(server.requests.isEmpty)
    }

    @Test func downloadsOnlyWhatChanged() async throws {
        server.publish(["r15c27": "aaa", "r16c28": "bbb"])
        _ = try await load(repository())
        server.publish(["r15c27": "new", "r16c28": "bbb"])
        server.clearRequests()
        clock.advance(hours: 7)
        #expect(ids(try await load(repository())) == ["bbb", "new"])
        #expect(server.requests.sorted() == ["areas/r15c27-new.json", "index.json"])
        #expect(AreaStore(folder: folder).savedNames == ["r15c27-new.json", "r16c28-bbb.json"])
    }

    @Test func worksOfflineAndSaysItMayBeOutdated() async throws {
        server.publish(["r15c27": "aaa"])
        _ = try await load(repository())
        server.goOffline()
        clock.advance(hours: 48)
        let load = try await load(repository())
        #expect(ids(load) == ["aaa"])
        #expect(load.isOutdated)
    }

    @Test func offlineWithNothingSavedIsUnavailable() async {
        server.goOffline()
        #expect(await repository().areas(around: point) == .unavailable(.couldNotDownload))
    }

    @Test func noDataIsNotTheSameAsAFailedDownload() async throws {
        server.publish(["r15c27": "aaa"])
        server.set("areas/r15c27-aaa.json", nil)
        let failed = try await load(repository())
        #expect(failed.missing.map(\.id) == ["r15c27"])

        server.publish([:])
        clock.advance(hours: 7)
        let empty = try await load(repository())
        #expect(empty.missing.isEmpty)
        #expect(empty.places.isEmpty)
    }

    @Test func keepsTheOldFileWhenTheNewOneFails() async throws {
        server.publish(["r15c27": "aaa"])
        _ = try await load(repository())
        server.publish(["r15c27": "new"])
        server.set("areas/r15c27-new.json", "<html>broken")
        clock.advance(hours: 7)
        let load = try await load(repository())
        #expect(ids(load) == ["aaa"])
        #expect(load.isOutdated)
        #expect(AreaStore(folder: folder).savedNames == ["r15c27-aaa.json"])
    }

    @Test func fetchesTheIndexAgainWhenAListedFileHasGone() async throws {
        server.publish(["r15c27": "aaa"])
        _ = try await load(repository())
        // Redeployed: the saved index is still fresh but names a file that no longer exists.
        server.publish(["r15c27": "aaa", "r16c28": "old"])
        clock.advance(hours: 7)
        server.set("areas/r16c28-old.json", nil)
        _ = try await load(repository())
        server.publish(["r15c27": "aaa", "r16c28": "new"])
        server.clearRequests()
        #expect(ids(try await load(repository())) == ["aaa", "new"])
        #expect(server.requests == ["areas/r16c28-old.json", "index.json", "areas/r16c28-new.json"])
    }

    @Test func aNewerFormatKeepsTheSavedFiles() async throws {
        server.publish(["r15c27": "aaa"])
        _ = try await load(repository())
        server.publish(["r15c27": "new"], format: 2)
        clock.advance(hours: 7)
        let load = try await load(repository())
        #expect(ids(load) == ["aaa"])
        #expect(load.needsAppUpdate)
        #expect(load.isOutdated)
    }

    @Test func aNewerFormatWithNothingSavedAsksForAnUpdate() async {
        server.publish(["r15c27": "aaa"], format: 2)
        #expect(await repository().areas(around: point) == .unavailable(.needsAppUpdate))
    }

    @Test func aBrokenIndexNeverReplacesAGoodOne() async throws {
        server.publish(["r15c27": "aaa"])
        _ = try await load(repository())
        server.set("index.json", "<html>broken")
        clock.advance(hours: 7)
        #expect(ids(try await load(repository())) == ["aaa"])
        server.goOffline()
        #expect(ids(try await load(repository())) == ["aaa"])
    }

    @Test func downloadsADamagedSavedFileAgain() async throws {
        server.publish(["r15c27": "aaa"])
        _ = try await load(repository())
        try Data("junk".utf8).write(to: folder.appending(path: "areas/r15c27-aaa.json"))
        #expect(ids(try await load(repository())) == ["aaa"])
    }

    @Test func ignoresAHashThatWouldEscapeTheFolder() async throws {
        server.publish(["r15c27": "../../x"])
        let load = try await load(repository())
        #expect(load.places.isEmpty)
        #expect(server.requests == ["index.json"])
    }

    @Test func savedFilesAreLeftOutOfBackups() async throws {
        server.publish(["r15c27": "aaa"])
        _ = try await load(repository())
        let values = try folder.resourceValues(forKeys: [.isExcludedFromBackupKey])
        #expect(values.isExcludedFromBackup == true)
    }
}
