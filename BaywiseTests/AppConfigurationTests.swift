import Foundation
import Testing
@testable import Baywise

struct AppConfigurationTests {
    @Test func readsTheDataAddressFromTheBuild() throws {
        let configuration = try #require(AppConfiguration(bundle: .main))
        #expect(configuration.dataURL.absoluteString == "https://baywise-a515f.web.app")
    }

    @Test(arguments: [nil, "", "not a url", "http://example.com"])
    func refusesAMissingOrInsecureAddress(value: String?) {
        #expect(AppConfiguration(dataURLString: value) == nil)
    }
}
