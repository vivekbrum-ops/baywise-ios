import SwiftUI

// Deliberately unlike the standard theme. Used by previews and tests to prove that swapping works.
extension Theme {
    static let test = Theme(
        colors: Colors(
            street: .init(
                permit: ColorToken(light: 0xAA0000, dark: 0xFF8888),
                charging: ColorToken(light: 0x885500, dark: 0xFFCC66),
                noCharge: ColorToken(light: 0x006600, dark: 0x88FF88),
                probablyFree: ColorToken(light: 0x006666, dark: 0x88FFFF),
                privateRoad: ColorToken(light: 0x660066, dark: 0xFF88FF),
                unknown: ColorToken(light: 0x444444, dark: 0xBBBBBB)
            ),
            text: .init(
                primary: ColorToken(light: 0x3B0A45, dark: 0xFFE9A8),
                secondary: ColorToken(light: 0x6A2C75, dark: 0xE0C070)
            ),
            surface: .init(background: ColorToken(light: 0xFFF4D6, dark: 0x2A0F33)),
            action: .init(
                primary: ColorToken(light: 0x8B1E5B, dark: 0xFFB3D9),
                onPrimary: ColorToken(light: 0xFFFFFF, dark: 0x3D0026)
            ),
            pin: .init(
                fill: ColorToken(light: 0x8B1E5B, dark: 0xFFB3D9),
                glyph: ColorToken(light: 0xFFFFFF, dark: 0x3D0026)
            )
        ),
        typography: Typography(
            title: .system(.title, design: .serif),
            headline: .system(.headline, design: .serif),
            body: .system(.body, design: .serif),
            caption: .system(.caption, design: .monospaced)
        ),
        spacing: Spacing(small: 4, medium: 28, large: 48, target: 56),
        radius: Radius(control: 0, card: 4),
        icons: Icons(
            parking: "car.fill", paid: "banknote", free: "gift", unknownCost: "eye.slash", unsure: "lock",
            locate: "scope", credits: "book", close: "arrow.down", warning: "bolt"
        ),
        motion: Motion(standard: .bouncy)
    )
}
