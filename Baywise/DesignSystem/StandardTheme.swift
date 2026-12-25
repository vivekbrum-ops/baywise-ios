import SwiftUI

// Edit this file to change the look of the app.
extension Theme {
    static let standard = Theme(
        colors: Colors(
            street: .init(
                permit: ColorToken(light: 0x7B3FB8, dark: 0xC08CF0),
                charging: ColorToken(light: 0x1565C0, dark: 0x64B5F6),
                noCharge: ColorToken(light: 0x00796B, dark: 0x4DB6AC),
                probablyFree: ColorToken(light: 0x3E7D32, dark: 0x9CCC65),
                privateRoad: ColorToken(light: 0x8D4A2F, dark: 0xD7967A),
                unknown: ColorToken(light: 0x6B6B70, dark: 0x9E9EA6)
            ),
            text: .init(
                primary: ColorToken(light: 0x111114, dark: 0xF5F5F7),
                secondary: ColorToken(light: 0x55555C, dark: 0xB4B4BC)
            ),
            surface: .init(background: ColorToken(light: 0xFFFFFF, dark: 0x000000)),
            action: .init(
                primary: ColorToken(light: 0x0B5CAD, dark: 0x7CC0FF),
                onPrimary: ColorToken(light: 0xFFFFFF, dark: 0x00213D)
            ),
            pin: .init(
                fill: ColorToken(light: 0x0B5CAD, dark: 0x7CC0FF),
                glyph: ColorToken(light: 0xFFFFFF, dark: 0x00213D)
            )
        ),
        typography: Typography(title: .title.bold(), headline: .headline, body: .body, caption: .caption),
        spacing: Spacing(small: 8, medium: 16, large: 24, target: 44),
        radius: Radius(control: 12, card: 20),
        icons: Icons(
            parking: "parkingsign", paid: "sterlingsign", free: "checkmark", unknownCost: "questionmark",
            unsure: "exclamationmark.triangle", locate: "location.fill", credits: "info.circle", close: "xmark",
            warning: "exclamationmark.circle"
        ),
        motion: Motion(standard: .smooth)
    )
}
