import SwiftUI
import UIKit

/// An sRGB colour as plain numbers, so contrast can be tested.
struct RGB: Hashable, Sendable {
    let red: Double
    let green: Double
    let blue: Double

    init(_ hex: UInt32) {
        red = Double((hex >> 16) & 0xFF) / 255
        green = Double((hex >> 8) & 0xFF) / 255
        blue = Double(hex & 0xFF) / 255
    }

    /// WCAG contrast ratio, from 1 to 21.
    func contrast(with other: RGB) -> Double {
        let (a, b) = (luminance, other.luminance)
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    private var luminance: Double {
        func linear(_ c: Double) -> Double {
            c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    var uiColor: UIColor { UIColor(red: red, green: green, blue: blue, alpha: 1) }
}

/// A colour with its light and dark values.
struct ColorToken: Hashable, Sendable {
    let light: RGB
    let dark: RGB

    init(light: UInt32, dark: UInt32) {
        self.light = RGB(light)
        self.dark = RGB(dark)
    }

    func value(dark isDark: Bool) -> RGB { isDark ? dark : light }

    var color: Color { Color(uiColor: uiColor) }

    /// For UIKit views, such as map pins.
    var uiColor: UIColor {
        UIColor { traits in value(dark: traits.userInterfaceStyle == .dark).uiColor }
    }
}
