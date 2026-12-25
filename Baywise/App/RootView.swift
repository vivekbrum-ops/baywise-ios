import SwiftUI

/// Placeholder until the map arrives in step 3.
struct RootView: View {
    @Environment(\.theme) private var theme

    var body: some View {
        ScrollView {
            VStack(spacing: theme.spacing.medium) {
                Image(systemName: theme.icons.parking)
                    .font(theme.typography.title)
                    .foregroundStyle(theme.colors.action.primary.color)
                    .accessibilityHidden(true)
                Text(.rootTitle)
                    .font(theme.typography.title)
                    .foregroundStyle(theme.colors.text.primary.color)
                Text(.rootSubtitle)
                    .font(theme.typography.body)
                    .foregroundStyle(theme.colors.text.secondary.color)
            }
            .multilineTextAlignment(.center)
            .padding(theme.spacing.large)
            .frame(maxWidth: .infinity)
        }
        .defaultScrollAnchor(.center)
        .background(theme.colors.surface.background.color)
    }
}

#Preview("Standard") {
    RootView()
}

#Preview("Test theme") {
    RootView()
        .environment(\.theme, .test)
}
