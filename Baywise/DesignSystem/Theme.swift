import SwiftUI

/// Every style decision in the app. Tokens are named by meaning, not look.
struct Theme: Equatable, Sendable {
    var colors: Colors
    var typography: Typography
    var spacing: Spacing
    var radius: Radius
    var icons: Icons
    var motion: Motion

    struct Colors: Equatable, Sendable {
        var street: Street
        var text: Text
        var surface: Surface
        var action: Action

        struct Street: Equatable, Sendable {
            var permit, charging, noCharge, probablyFree, privateRoad, unknown: ColorToken
        }
        struct Text: Equatable, Sendable {
            var primary, secondary: ColorToken
        }
        struct Surface: Equatable, Sendable {
            var background: ColorToken
        }
        struct Action: Equatable, Sendable {
            var primary, onPrimary: ColorToken
        }
    }

    /// Built on the system text styles, so Dynamic Type works.
    struct Typography: Equatable, Sendable {
        var title, body, caption: Font
    }

    struct Spacing: Equatable, Sendable {
        var small, medium, large: CGFloat
    }

    struct Radius: Equatable, Sendable {
        var control, card: CGFloat
    }

    /// SF Symbol names.
    struct Icons: Equatable, Sendable {
        var parking: String
    }

    /// Use `animation(reduceMotion:)`, never an animation directly.
    struct Motion: Equatable, Sendable {
        var standard: Animation

        func animation(reduceMotion: Bool) -> Animation? {
            reduceMotion ? nil : standard
        }
    }
}

extension EnvironmentValues {
    @Entry var theme: Theme = .standard
}
