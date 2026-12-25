import Foundation
import Testing
@testable import Baywise

struct SavedAreasTests {
    let server = FakeServer()
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    let point = GeoPoint(latitude: 52.04, longitude: -0.77) // r15c27

    private func repository() -> AreaRepository {
        AreaRepository(baseURL: URL(string: "https://example.com")!, client: server,
                       store: AreaStore(folder: folder))
    }

    @Test func givesSavedPlacesWithoutUsingTheNetwork() async {
        server.publish(["r15c27": "aaa"])
        _ = await repository().areas(around: point)
        server.clearRequests()
        let saved = await repository().savedAreas(around: point)
        #expect(saved?.places.map(\.id) == ["aaa"])
        #expect(server.requests.isEmpty)
    }

    @Test func hasNothingBeforeTheFirstDownload() async {
        #expect(await repository().savedAreas(around: point) == nil)
    }

    @Test func givesTheCreditsFromTheIndex() async {
        server.set("index.json", #"""
        {"format":1,"grid":{"south":49,"west":-9,"height":0.2,"width":0.3},"areas":{},
         "licence":"ODbL 1.0","sources":{"b":{"credit":"Second"},"a":{"credit":"First"},"c":{}}}
        """#)
        let repository = repository()
        _ = await repository.areas(around: point)
        #expect(await repository.credits() == DataCredits(sources: ["First", "Second"], licence: "ODbL 1.0"))
    }
}
