import Foundation
import Synchronization
@testable import Baywise

/// Stands in for the hosting: serves what a test puts in it and records the requests.
final class FakeServer: HTTPClient {
    private struct State {
        var files: [String: Data] = [:]
        var isOffline = false
        var requests: [String] = []
    }
    private let state = Mutex(State())

    var requests: [String] { state.withLock { $0.requests } }
    func clearRequests() { state.withLock { $0.requests = [] } }
    func goOffline() { state.withLock { $0.isOffline = true } }
    func set(_ path: String, _ body: String?) {
        state.withLock { $0.files[path] = body.map { Data($0.utf8) } }
    }

    func get(_ url: URL) async throws -> HTTPResponse {
        let path = String(url.path().drop { $0 == "/" })
        return try state.withLock { state in
            state.requests.append(path)
            if state.isOffline { throw URLError(.notConnectedToInternet) }
            guard let data = state.files[path] else { return HTTPResponse(status: 404, data: Data()) }
            return HTTPResponse(status: 200, data: data)
        }
    }

    /// An index listing these squares, plus a file for each with one place named after its hash.
    func publish(_ areas: [String: String], format: Int = 1) {
        let list = areas.map { #""\#($0.key)":"\#($0.value)""# }.joined(separator: ",")
        set("index.json", #"""
        {"format":\#(format),"made":"2026-12-25","grid":{"south":49,"west":-9,"height":0.2,"width":0.3},
         "areas":{\#(list)},"streets":{},"sources":{}}
        """#)
        for (id, hash) in areas {
            set("areas/\(id)-\(hash).json",
                #"{"format":1,"places":[{"id":"\#(hash)","lat":52,"lng":0,"sure":true}]}"#)
        }
    }
}

final class TestClock: Sendable {
    private let date = Mutex(Date(timeIntervalSince1970: 1_800_000_000))
    var now: Date { date.withLock { $0 } }
    func advance(hours: Double) { date.withLock { $0 += hours * 3600 } }
}
