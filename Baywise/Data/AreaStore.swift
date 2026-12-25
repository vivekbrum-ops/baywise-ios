import Foundation

/// The downloaded files on disk. They are kept until replaced, so the app works offline.
struct AreaStore: Sendable {
    let folder: URL

    /// Application Support, because iOS may empty the caches folder.
    static var standard: AreaStore {
        AreaStore(folder: URL.applicationSupportDirectory.appending(path: "AreaData"))
    }

    private var indexURL: URL { folder.appending(path: "index.json") }
    private var areas: URL { folder.appending(path: "areas") }

    /// The saved index and when it was downloaded.
    func index() -> (data: Data, date: Date)? {
        guard let data = try? Data(contentsOf: indexURL),
              let attributes = try? FileManager.default.attributesOfItem(atPath: indexURL.path(percentEncoded: false)),
              let date = attributes[.modificationDate] as? Date else { return nil }
        return (data, date)
    }

    func saveIndex(_ data: Data, date: Date) throws {
        try write(data, to: indexURL)
        try FileManager.default.setAttributes([.modificationDate: date], ofItemAtPath: indexURL.path(percentEncoded: false))
    }

    var savedNames: [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: areas.path(percentEncoded: false))) ?? []).sorted()
    }

    func area(named name: String) -> Data? {
        try? Data(contentsOf: areas.appending(path: name))
    }

    /// The names saved for a square, whatever their hash.
    func names(for square: GridSquare) -> [String] {
        savedNames.filter { $0.hasPrefix("\(square.id)-") }
    }

    /// Saves a square's file, then removes its older ones.
    func saveArea(_ data: Data, named name: String, for square: GridSquare) throws {
        try write(data, to: areas.appending(path: name))
        remove(names(for: square).filter { $0 != name })
    }

    func remove(_ names: [String]) {
        for name in names {
            try? FileManager.default.removeItem(at: areas.appending(path: name))
        }
    }

    private func write(_ data: Data, to url: URL) throws {
        try FileManager.default.createDirectory(at: areas, withIntermediateDirectories: true)
        var root = folder
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try root.setResourceValues(values)
        try data.write(to: url, options: .atomic)
    }
}
