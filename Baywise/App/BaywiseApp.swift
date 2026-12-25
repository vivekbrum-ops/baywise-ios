import SwiftUI

@main
struct BaywiseApp: App {
    @State private var map = AppDependencies.mapViewModel()

    var body: some Scene {
        WindowGroup {
            MapScreen(model: map)
        }
    }
}
