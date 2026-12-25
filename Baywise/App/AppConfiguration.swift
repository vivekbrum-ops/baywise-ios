import Foundation

/// Values set at build time, in `Config/Base.xcconfig`.
struct AppConfiguration: Sendable {
    let dataURL: URL

    init?(dataURLString: String?) {
        guard let dataURLString, let url = URL(string: dataURLString),
              url.scheme == "https", url.host() != nil else { return nil }
        dataURL = url
    }

    init?(bundle: Bundle) {
        self.init(dataURLString: bundle.object(forInfoDictionaryKey: "BaywiseDataURL") as? String)
    }
}
