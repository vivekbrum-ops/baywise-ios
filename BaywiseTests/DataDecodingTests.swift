import Foundation
import Testing
@testable import Baywise

struct DataDecodingTests {
    private func places(_ json: String) throws -> [Place] {
        try JSONDecoder().decode(AreaFile.self, from: Data(#"{"format":1,"places":[\#(json)]}"#.utf8)).places
    }

    @Test func readsEveryField() throws {
        let place = try #require(try places(#"""
        {"id":"a","lat":52.1,"lng":-0.5,"sure":true,"fee":"paid","name":"N","operator":"O",
         "spaces":40,"maxStay":120,"height":2.1,"hours":"Mo-Sa 08:00-18:00"}
        """#).first)
        #expect(place == Place(id: "a", latitude: 52.1, longitude: -0.5, isSure: true, fee: .paid,
                               name: "N", operatorName: "O", spaces: 40, maxStayMinutes: 120,
                               heightMetres: 2.1, openingHours: "Mo-Sa 08:00-18:00"))
    }

    @Test func missingValuesAreNotKnown() throws {
        let place = try #require(try places(#"{"id":"a","lat":52,"lng":0,"sure":false}"#).first)
        #expect(place.fee == nil)
        #expect(place.spaces == nil)
        #expect(place.name == nil)
        #expect(!place.isSure)
    }

    @Test func unrecognisedValuesAreNotKnown() throws {
        let place = try #require(try places(
            #"{"id":"a","lat":52,"lng":0,"sure":true,"fee":"donation","spaces":"lots","new":1}"#).first)
        #expect(place.fee == nil)
        #expect(place.spaces == nil)
    }

    @Test func oneBadPlaceDoesNotLoseTheFile() throws {
        let found = try places(#"{"id":"bad"},7,{"id":"a","lat":52,"lng":0,"sure":true}"#)
        #expect(found.map(\.id) == ["a"])
    }

    @Test func aFileWithoutPlacesIsBroken() {
        #expect(throws: (any Error).self) {
            try JSONDecoder().decode(AreaFile.self, from: Data(#"{"format":1}"#.utf8))
        }
    }
}
