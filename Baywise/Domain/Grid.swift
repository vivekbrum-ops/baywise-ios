import Foundation

struct GeoPoint: Hashable, Sendable {
    let latitude: Double
    let longitude: Double
}

struct GridSquare: Hashable, Sendable {
    let row: Int
    let column: Int

    var id: String { "r\(row)c\(column)" }
}

/// The squares the data is split into. The sizes come from `index.json`.
struct Grid: Hashable, Sendable, Decodable {
    let south: Double
    let west: Double
    let height: Double
    let width: Double

    func square(containing point: GeoPoint) -> GridSquare {
        GridSquare(row: Int(((point.latitude - south) / height).rounded(.down)),
                   column: Int(((point.longitude - west) / width).rounded(.down)))
    }

    /// The square holding the point, then the eight around it.
    func squares(around point: GeoPoint) -> [GridSquare] {
        let centre = square(containing: point)
        let neighbours = (-1...1).flatMap { row in
            (-1...1).map { GridSquare(row: centre.row + row, column: centre.column + $0) }
        }
        return [centre] + neighbours.filter { $0 != centre }
    }
}
