import Testing
@testable import Baywise

struct GridTests {
    let grid = Grid(south: 49, west: -9, height: 0.2, width: 0.3)

    // Expected values worked out with the same formula in Python, which builds the files.
    @Test(arguments: [
        (52.04, -0.77, "r15c27"),
        (52.2, -0.6, "r16c28"),
        (52.0, -0.9, "r15c27"),
        (49.0, -9.0, "r0c0"),
        (51.5, 0.0, "r12c30"),
    ])
    func findsTheSquare(latitude: Double, longitude: Double, id: String) {
        #expect(grid.square(containing: GeoPoint(latitude: latitude, longitude: longitude)).id == id)
    }

    @Test func surroundsAPointWithNineSquares() {
        let ids = grid.squares(around: GeoPoint(latitude: 52.04, longitude: -0.77)).map(\.id)
        #expect(Set(ids) == ["r14c26", "r14c27", "r14c28", "r15c26", "r15c27", "r15c28",
                             "r16c26", "r16c27", "r16c28"])
        #expect(ids.first == "r15c27", "the square holding the point comes first")
    }
}
