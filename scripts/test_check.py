"""Tests for check.py. Run: python3 -m unittest discover scripts"""
import unittest

from check import check_source

VIEW = "Baywise/Features/Map/MapView.swift"
THEME = "Baywise/DesignSystem/Theme.swift"


class CheckTests(unittest.TestCase):
    def assertRejected(self, line, path=VIEW):
        self.assertTrue(check_source(path, line), f"should be rejected: {line}")

    def assertAllowed(self, line, path=VIEW):
        self.assertEqual(check_source(path, line), [], f"should be allowed: {line}")

    def test_rejects_text_literals(self):
        for line in [
            'Text("Hello")',
            'Text(\n    "Hello"\n)',
            'Text(verbatim: "Hello")',
            'Button("Save") {}',
            'Label("Saved", systemImage: theme.icons.saved)',
            'TextField("Search", text: $query)',
            '.navigationTitle("Saved")',
            '.accessibilityLabel("Close")',
            'Text("""\nHello\n""")',
        ]:
            self.assertRejected(line)

    def test_allows_catalog_text(self):
        self.assertAllowed("Text(.rootTitle)")
        self.assertAllowed("Text(place.name)")

    def test_rejects_raw_colours(self):
        for line in [
            "Color(red: 1, green: 0, blue: 0)",
            "UIColor(white: 1, alpha: 1)",
            ".foregroundStyle(.blue)",
            ".background(Color.red)",
            'let c = "#FF8800"',
            "let c = 0xFF8800",
        ]:
            self.assertRejected(line)

    def test_rejects_raw_fonts_and_icons(self):
        self.assertRejected(".font(.system(size: 12))")
        self.assertRejected('Image(systemName: "car")')

    def test_rejects_bare_spacing_and_radius(self):
        for line in [
            ".padding(8)",
            ".padding(.horizontal, 12)",
            "VStack(spacing: 16) {}",
            "RoundedRectangle(cornerRadius: 10)",
            ".cornerRadius(4)",
        ]:
            self.assertRejected(line)

    def test_allows_tokens_and_zero(self):
        self.assertAllowed(".padding(theme.spacing.medium)")
        self.assertAllowed("VStack(spacing: 0) {}")
        self.assertAllowed(".foregroundStyle(theme.colors.text.primary.color)")

    def test_design_system_may_hold_styling_but_not_text(self):
        self.assertAllowed("Color(red: 1, green: 0, blue: 0)", THEME)
        self.assertAllowed("let medium: CGFloat = 16\n.padding(8)", THEME)
        self.assertRejected('Text("Hello")', THEME)

    def test_domain_stays_pure(self):
        path = "Baywise/Domain/Place.swift"
        for module in ["SwiftUI", "MapKit", "UIKit", "FirebaseAuth"]:
            self.assertRejected(f"import {module}", path)
        self.assertAllowed("import Foundation", path)

    def test_ignores_comments(self):
        self.assertAllowed('// Text("Hello") .blue')
        self.assertAllowed('/* Color(.red)\n Text("x") */')
        self.assertAllowed('let url = "https://example.com" // .padding(8)')

    def test_reports_the_line(self):
        found = check_source(VIEW, '// a\n/* b\n */\nText("Hello")')
        self.assertTrue(found[0].startswith(f"{VIEW}:4:"), found)


if __name__ == "__main__":
    unittest.main()
