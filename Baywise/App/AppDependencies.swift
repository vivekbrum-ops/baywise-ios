import Foundation

enum AppDependencies {
    @MainActor
    static func mapViewModel() -> MapViewModel {
        guard let configuration = AppConfiguration(bundle: .main) else {
            preconditionFailure("BaywiseDataURL is missing: see Config/Base.xcconfig")
        }
        let repository = AreaRepository(baseURL: configuration.dataURL,
                                        client: URLSessionClient(), store: .standard)
        return MapViewModel(areas: repository, location: DeviceLocation())
    }
}
