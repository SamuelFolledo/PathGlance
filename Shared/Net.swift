import Foundation

/// How the app and the widgets reach PATH's website. Everything goes through `fetch`, so
/// a test can stand in for the network and no test ever makes a real request.
enum Net {
    typealias Fetch = (URLRequest) async throws -> (Data, URLResponse)

    static let live: Fetch = { try await URLSession.shared.data(for: $0) }

    /// The one way out. Tests replace it and put `live` back.
    static var fetch: Fetch = live

    /// A read-only request that never uses a cached answer.
    static func request(_ url: URL, timeout: TimeInterval? = nil) -> URLRequest {
        var request = URLRequest(url: url)
        if let timeout { request.timeoutInterval = timeout }
        request.cachePolicy = .reloadIgnoringLocalCacheData
        return request
    }
}
