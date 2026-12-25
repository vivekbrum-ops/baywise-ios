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
        var pin: Pin

        struct Street: Equatable, Sendable {
            var permit, charging, noCharge, probablyFree, privateRoad, unknown: ColorToken
        }
        struct Text: Equatable, Sendable {
            var primary, secondary: ColorToken
        }
        struct Surface: Equatable, Sendable {
            var background: ColorToken
        }
        /// A car park that may not be public is drawn inverted, not just recoloured.
        struct Pin: Equatable, Sendable {
            var fill, glyph: ColorToken
        }
        struct Action: Equatable, Sendable {
            var primary, onPrimary: ColorToken
        }
    }

    /// Built on the system text styles, so Dynamic Type works.
    struct Typography: Equatable, Sendable {
        var title, headline, body, caption: Font
    }

    struct Spacing: Equatable, Sendable {
        var small, medium, large: CGFloat
        /// The smallest thing a finger can tap.
        var target: CGFloat
    }

    struct Radius: Equatable, Sendable {
        var control, card: CGFloat
    }

    /// SF Symbol names.
    struct Icons: Equatable, Sendable {
        var parking, paid, free, unknownCost, unsure, locate, credits, close, warning: String

        var all: [String] { [parking, paid, free, unknownCost, unsure, locate, credits, close, warning] }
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
