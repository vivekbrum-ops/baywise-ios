import SwiftUI
import Testing
@testable import Baywise

struct ThemeTests {
    @Test func environmentStartsWithTheDefaultTheme() {
        #expect(EnvironmentValues().theme == .standard)
    }

    @Test func themeCanBeSwapped() {
        var environment = EnvironmentValues()
        environment.theme = .test
        #expect(environment.theme == .test)
    }

    @Test func testThemeChangesEveryGroup() {
        let a = Theme.standard, b = Theme.test
        #expect(a.colors != b.colors)
        #expect(a.typography != b.typography)
        #expect(a.spacing != b.spacing)
        #expect(a.radius != b.radius)
        #expect(a.icons != b.icons)
        #expect(a.motion != b.motion)
    }

    @Test(arguments: [false, true])
    func textHasEnoughContrast(dark: Bool) {
        let colors = Theme.standard.colors
        let pairs = [
            (colors.text.primary, colors.surface.background),
            (colors.text.secondary, colors.surface.background),
            (colors.action.onPrimary, colors.action.primary),
            (colors.pin.glyph, colors.pin.fill),
        ]
        for (text, background) in pairs {
            #expect(text.value(dark: dark).contrast(with: background.value(dark: dark)) >= 4.5)
        }
    }

    @Test(arguments: [false, true])
    func streetLinesStandOutFromTheBackground(dark: Bool) {
        let colors = Theme.standard.colors
        let street = colors.street
        for line in [street.permit, street.charging, street.noCharge,
                     street.probablyFree, street.privateRoad, street.unknown] {
            #expect(line.value(dark: dark).contrast(with: colors.surface.background.value(dark: dark)) >= 3)
        }
    }

    @Test(arguments: [Theme.standard, Theme.test])
    func iconsExist(theme: Theme) {
        for icon in theme.icons.all {
            #expect(UIImage(systemName: icon) != nil, "\(icon)")
        }
    }

    @Test func contrastOfBlackOnWhiteIs21() {
        let black = RGB(0x000000), white = RGB(0xFFFFFF)
        #expect(abs(black.contrast(with: white) - 21) < 0.01)
    }
}
