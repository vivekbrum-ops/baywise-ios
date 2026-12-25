import Foundation

/// What is known about the car parks around a point.
struct AreaLoad: Equatable, Sendable {
    var places: [Place] = []
    /// Squares that have data we could not get. A square with no data is not listed.
    var missing: [GridSquare] = []
    /// Saved data is being shown because newer data could not be had.
    var isOutdated = false
    var needsAppUpdate = false
}

enum AreaResult: Equatable, Sendable {
    enum Reason: Sendable {
        case couldNotDownload, needsAppUpdate
    }

    case loaded(AreaLoad)
    /// Nothing is saved, so not even the list of squares is known.
    case unavailable(Reason)
}

protocol AreaProviding: Sendable {
    /// What is on the phone now, without using the network.
    func savedAreas(around point: GeoPoint) async -> AreaLoad?
    func areas(around point: GeoPoint) async -> AreaResult
    func credits() async -> DataCredits?
}

actor AreaRepository: AreaProviding {
    private let baseURL: URL
    private let client: any HTTPClient
    private let store: AreaStore
    private let now: @Sendable () -> Date
    private let maxIndexAge: TimeInterval = 6 * 3600

    init(baseURL: URL, client: any HTTPClient, store: AreaStore,
         now: @escaping @Sendable () -> Date = { .now }) {
        self.baseURL = baseURL
        self.client = client
        self.store = store
        self.now = now
    }

    func areas(around point: GeoPoint) async -> AreaResult {
        var index = await currentIndex(forceRefresh: false)
        guard var value = index.value else {
            return .unavailable(index.needsAppUpdate ? .needsAppUpdate : .couldNotDownload)
        }
        var squares = await load(value, around: point)

        // A listed file that is gone means the data was published again since we got the index.
        if squares.contains(where: \.wasNotFound) {
            index = await currentIndex(forceRefresh: true)
            if let newer = index.value, newer.areas != value.areas {
                value = newer
                squares = await load(value, around: point)
            }
        }

        return .loaded(AreaLoad(
            places: squares.flatMap(\.places),
            missing: squares.filter(\.isMissing).map(\.square),
            isOutdated: index.isOutdated || squares.contains(where: \.isOutdated),
            needsAppUpdate: index.needsAppUpdate || squares.contains(where: \.needsAppUpdate)))
    }

    func savedAreas(around point: GeoPoint) -> AreaLoad? {
        guard let index = savedIndex() else { return nil }
        let places = index.grid.squares(around: point).flatMap { square -> [Place] in
            guard let hash = index.areas[square.id] else { return [] }
            let current = "\(square.id)-\(hash).json"
            let names = [current] + store.names(for: square)
            return names.lazy.compactMap { self.savedPlaces(named: $0) }.first ?? []
        }
        return AreaLoad(places: places)
    }

    func credits() -> DataCredits? {
        guard let index = savedIndex() else { return nil }
        let sources = (index.sources ?? [:]).sorted { $0.key < $1.key }.compactMap(\.value.credit)
        return DataCredits(sources: sources, licence: index.licence)
    }

    private func savedIndex() -> DataIndex? {
        store.index().flatMap { decode(DataIndex.self, from: $0.data) }
    }

    // MARK: Index

    private struct IndexState {
        var value: DataIndex?
        var isOutdated = false
        var needsAppUpdate = false
    }

    private func currentIndex(forceRefresh: Bool) async -> IndexState {
        let saved = store.index()
        var state = IndexState(value: saved.flatMap { decode(DataIndex.self, from: $0.data) })
        if !forceRefresh, state.value != nil, let saved,
           now().timeIntervalSince(saved.date) < maxIndexAge {
            return state
        }

        guard let data = await download("index.json").data else {
            state.isOutdated = true
            return state
        }
        if isTooNew(data) {
            state.isOutdated = true
            state.needsAppUpdate = true
        } else if let fresh = decode(DataIndex.self, from: data) {
            try? store.saveIndex(data, date: now())
            state.value = fresh
        } else {
            state.isOutdated = true
        }
        return state
    }

    // MARK: Squares

    private struct SquareState: Sendable {
        let square: GridSquare
        var places: [Place] = []
        var isMissing = false
        var isOutdated = false
        var needsAppUpdate = false
        var wasNotFound = false
    }

    private func load(_ index: DataIndex, around point: GeoPoint) async -> [SquareState] {
        let squares = index.grid.squares(around: point)
        return await withTaskGroup(of: (Int, SquareState).self) { group in
            for (position, square) in squares.enumerated() {
                group.addTask { (position, await self.load(square, hash: index.areas[square.id])) }
            }
            var states: [(Int, SquareState)] = []
            for await state in group { states.append(state) }
            return states.sorted { $0.0 < $1.0 }.map(\.1)
        }
    }

    private func load(_ square: GridSquare, hash: String?) async -> SquareState {
        var state = SquareState(square: square)
        guard let hash else {
            store.remove(store.names(for: square))
            return state
        }
        // The hash becomes part of a file name, so accept nothing unusual.
        guard hash.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber) }) else {
            state.isMissing = true
            return state
        }

        let name = "\(square.id)-\(hash).json"
        if let places = savedPlaces(named: name) {
            state.places = places
            return state
        }

        let response = await download("areas/\(name)")
        if let data = response.data {
            if isTooNew(data) {
                state.needsAppUpdate = true
            } else if let file = decode(AreaFile.self, from: data) {
                // If saving fails, what was downloaded can still be shown.
                try? store.saveArea(data, named: name, for: square)
                state.places = file.places
                return state
            }
        }

        state.wasNotFound = response.status == 404
        if let old = store.names(for: square).lazy.compactMap({ self.savedPlaces(named: $0) }).first {
            state.places = old
            state.isOutdated = true
        } else {
            state.isMissing = true
        }
        return state
    }

    private func savedPlaces(named name: String) -> [Place]? {
        store.area(named: name).flatMap { decode(AreaFile.self, from: $0) }?.places
    }

    // MARK: Helpers

    /// `data` is set only for a successful download.
    private func download(_ path: String) async -> (status: Int?, data: Data?) {
        guard let response = try? await client.get(baseURL.appending(path: path)) else {
            return (nil, nil)
        }
        return (response.status, response.status == 200 ? response.data : nil)
    }

    private func isTooNew(_ data: Data) -> Bool {
        decode(FormatHeader.self, from: data).map { $0.format > supportedDataFormat } ?? false
    }

    private func decode<T: Decodable>(_ type: T.Type, from data: Data) -> T? {
        try? JSONDecoder().decode(type, from: data)
    }
}
