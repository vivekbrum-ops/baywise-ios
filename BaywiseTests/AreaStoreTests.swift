import Foundation
import Testing
@testable import Baywise

struct AreaStoreTests {
    /// The real folder is inside "Application Support", which has a space.
    let store = AreaStore(folder: FileManager.default.temporaryDirectory
        .appending(path: UUID().uuidString).appending(path: "Folder With Spaces"))

    @Test func readsBackTheIndex() throws {
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        try store.saveIndex(Data("x".utf8), date: date)
        #expect(store.index()?.data == Data("x".utf8))
        #expect(store.index()?.date == date)
    }

    @Test func listsSavedFilesAndReplacesOldOnes() throws {
        let square = GridSquare(row: 1, column: 2)
        try store.saveArea(Data(), named: "r1c2-old.json", for: square)
        try store.saveArea(Data(), named: "r1c2-new.json", for: square)
        #expect(store.savedNames == ["r1c2-new.json"])
    }
}
