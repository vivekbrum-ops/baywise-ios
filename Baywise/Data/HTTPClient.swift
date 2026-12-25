import Foundation

struct HTTPResponse: Sendable {
    let status: Int
    let data: Data
}

protocol HTTPClient: Sendable {
    func get(_ url: URL) async throws -> HTTPResponse
}

struct URLSessionClient: HTTPClient {
    private let session: URLSession

    init() {
        // No URL cache: the hosting marks even "not found" as good for a year.
        // AreaStore keeps the files instead.
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.timeoutIntervalForRequest = 20
        session = URLSession(configuration: configuration)
    }

    func get(_ url: URL) async throws -> HTTPResponse {
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        return HTTPResponse(status: http.statusCode, data: data)
    }
}
