import SwiftUI

struct MapScreen: View {
    @Environment(\.theme) private var theme
    @Environment(\.scenePhase) private var scenePhase
    let model: MapViewModel
    @State private var showsCredits = false
    @State private var cardHeight: CGFloat = 0

    var body: some View {
        ParkingMap(places: model.places, camera: model.camera, selectedID: model.selected?.id,
                   showsUser: !model.isLocationDenied, bottomInset: coveredHeight,
                   onSelect: model.select)
            .ignoresSafeArea()
            .overlay(alignment: .top) {
                if let status = model.status {
                    StatusBanner(status: status) { Task { await model.retry() } }
                        .padding(theme.spacing.medium)
                }
            }
            .overlay(alignment: .bottom) {
                VStack(alignment: .trailing, spacing: theme.spacing.medium) {
                    controls
                    bottomCard
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { cardHeight = $0 }
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(theme.spacing.medium)
            }
            .task { await model.locate() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { Task { await model.becameActive() } }
            }
            .sheet(isPresented: $showsCredits) {
                CreditsSheet(model: model)
                    .presentationDetents([.medium, .large])
            }
    }

    /// How far up the map the bottom card reaches.
    private var coveredHeight: CGFloat {
        let hasCard = model.selected != nil || model.isLocationDenied
        return hasCard ? cardHeight + theme.spacing.medium * 2 : 0
    }

    private var controls: some View {
        GlassEffectContainer(spacing: theme.spacing.small) {
            VStack(spacing: theme.spacing.small) {
                control(theme.icons.credits, label: .mapCredits) { showsCredits = true }
                control(theme.icons.locate, label: .mapLocate) {
                    Task { await model.locate() }
                }
            }
        }
    }

    private func control(_ icon: String, label: LocalizedStringResource,
                         action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .frame(width: theme.spacing.target, height: theme.spacing.target)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .accessibilityLabel(Text(label))
    }

    /// Scrolls when large text would push it off the screen.
    @ViewBuilder private var bottomCard: some View {
        if let place = model.selected {
            fitted { PlaceCard(place: place) { model.select(nil) } }
        } else if model.isLocationDenied {
            fitted { NoPermissionCard() }
        }
    }

    private func fitted(@ViewBuilder _ card: () -> some View) -> some View {
        let content = card()
        return ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
        }
    }
}

#if DEBUG
private struct PreviewAreas: AreaProviding {
    func savedAreas(around point: GeoPoint) -> AreaLoad? { nil }
    func areas(around point: GeoPoint) -> AreaResult { .unavailable(.couldNotDownload) }
    func credits() -> DataCredits? { nil }
}

private struct PreviewLocation: LocationProviding {
    func updates() -> AsyncStream<LocationOutcome> {
        AsyncStream { $0.yield(.denied); $0.finish() }
    }
}

#Preview("Standard") {
    MapScreen(model: MapViewModel(areas: PreviewAreas(), location: PreviewLocation()))
}

#Preview("Test theme") {
    MapScreen(model: MapViewModel(areas: PreviewAreas(), location: PreviewLocation()))
        .environment(\.theme, .test)
}
#endif
