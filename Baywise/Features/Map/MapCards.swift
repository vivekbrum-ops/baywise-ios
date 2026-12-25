import SwiftUI

/// A solid card. Glass is only for the controls over the map.
struct Card<Content: View>: View {
    @Environment(\.theme) private var theme
    @ViewBuilder let content: Content

    var body: some View {
        content
            .multilineTextAlignment(.leading)
            .padding(theme.spacing.medium)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.colors.surface.background.color,
                        in: .rect(cornerRadius: theme.radius.card))
    }
}

struct StatusBanner: View {
    @Environment(\.theme) private var theme
    let status: MapStatus
    let retry: () -> Void

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: theme.spacing.small) {
                HStack(spacing: theme.spacing.small) {
                    if status == .loading {
                        ProgressView()
                    } else {
                        Image(systemName: theme.icons.warning).accessibilityHidden(true)
                    }
                    Text(message).font(theme.typography.body)
                }
                .accessibilityElement(children: .combine)
                if status.canRetry {
                    Button(action: retry) {
                        Text(.mapRetry)
                            .font(theme.typography.headline)
                            .frame(minHeight: theme.spacing.target)
                    }
                    .tint(theme.colors.action.primary.color)
                }
            }
            .foregroundStyle(theme.colors.text.primary.color)
        }
    }

    private var message: LocalizedStringResource {
        switch status {
        case .loading: .mapStatusLoading
        case .noLocation: .mapStatusNoLocation
        case .noneHere: .mapStatusNoneHere
        case .outdated: .mapStatusOutdated
        case .partlyMissing: .mapStatusPartlyMissing
        case .downloadFailed: .mapStatusDownloadFailed
        case .needsAppUpdate: .mapStatusNeedsAppUpdate
        }
    }
}

struct PlaceCard: View {
    @Environment(\.theme) private var theme
    let place: Place
    let close: () -> Void

    var body: some View {
        Card {
            HStack(alignment: .top, spacing: theme.spacing.medium) {
                VStack(alignment: .leading, spacing: theme.spacing.small) {
                    // The answer comes first.
                    Label {
                        Text(place.feeText)
                    } icon: {
                        Image(systemName: place.feeIcon(theme.icons))
                    }
                    .font(theme.typography.title)
                    .foregroundStyle(theme.colors.text.primary.color)
                    Text(place.title)
                        .font(theme.typography.headline)
                        .foregroundStyle(theme.colors.text.primary.color)
                    if !place.isSure {
                        Label {
                            Text(.placeUnsure)
                        } icon: {
                            Image(systemName: theme.icons.unsure)
                        }
                        .font(theme.typography.body)
                        .foregroundStyle(theme.colors.text.secondary.color)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)

                Button(action: close) {
                    Image(systemName: theme.icons.close)
                        .frame(width: theme.spacing.target, height: theme.spacing.target)
                        .contentShape(.rect)
                }
                .tint(theme.colors.text.secondary.color)
                .accessibilityLabel(Text(.placeClose))
            }
        }
    }
}

struct NoPermissionCard: View {
    @Environment(\.theme) private var theme
    @Environment(\.openURL) private var openURL

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: theme.spacing.small) {
                Text(.mapNoPermissionTitle)
                    .font(theme.typography.headline)
                    .foregroundStyle(theme.colors.text.primary.color)
                Text(.mapNoPermissionMessage)
                    .font(theme.typography.body)
                    .foregroundStyle(theme.colors.text.secondary.color)
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                } label: {
                    Text(.mapNoPermissionSettings)
                        .font(theme.typography.headline)
                        .frame(minHeight: theme.spacing.target)
                }
                .tint(theme.colors.action.primary.color)
            }
        }
    }
}
