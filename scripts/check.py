#!/usr/bin/env python3
"""Fails on hardcoded text or styling, and on UI imports in Domain.

It matches text patterns, so unusual code can slip past it.
"""
import pathlib
import re
import sys

# Matched in order, so that comment markers inside strings are left alone.
TOKEN = re.compile(r'("""[\s\S]*?"""|"(?:\\.|[^"\\\n])*")|(//[^\n]*|/\*[\s\S]*?\*/)')

COLOURS = ("red|orange|yellow|green|mint|teal|cyan|blue|indigo|purple|pink|brown|"
           "white|black|gray|grey|primary|secondary|accentColor")
NUMBER = r"(?!0(?![\d.]))\d"  # any number except a plain 0

TEXT_RULES = [
    (r"\b(?:Text|Button|Label|TextField|SecureField|Toggle|Picker|Section|Link|Menu)"
     r'\(\s*(?:verbatim:\s*)?"', "text literal"),
    (r"\.(?:navigationTitle|accessibilityLabel|accessibilityHint|accessibilityValue|alert|"
     r'confirmationDialog|help)\(\s*"', "text literal"),
]
STYLE_RULES = [
    (r"\b(?:UI|CG)?Color\s*\(", "raw colour"),
    (rf"(?:\bColor|(?<![\w)\]]))\.(?:{COLOURS})\b", "raw colour"),
    (r'"#(?:[0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})"|\b0x(?:[0-9A-Fa-f]{6}|[0-9A-Fa-f]{8})\b',
     "raw colour"),
    (r"\.system\(\s*size:", "raw font size"),
    (r'\b(?:systemName|systemImage):\s*"', "icon name"),
    (rf"\.padding\(\s*(?:[^()\n]*,\s*)?{NUMBER}", "bare spacing"),
    (rf"\bspacing:\s*{NUMBER}", "bare spacing"),
    (rf"\bcornerRadius(?::|\()\s*{NUMBER}", "bare radius"),
]
DOMAIN_RULES = [(r"\bimport\s+(?:SwiftUI|UIKit|MapKit|Firebase\w*)\b", "UI import in Domain")]


def without_comments(source):
    def blank(match):
        return match.group(1) or re.sub(r"[^\n]", " ", match.group(2))
    return TOKEN.sub(blank, source)


def check_source(path, source):
    parts = pathlib.PurePosixPath(path).parts
    rules = list(TEXT_RULES)
    if "DesignSystem" not in parts:
        rules += STYLE_RULES
    if "Domain" in parts:
        rules += DOMAIN_RULES
    code = without_comments(source)
    found = []
    for pattern, problem in rules:
        for match in re.finditer(pattern, code):
            line = code.count("\n", 0, match.start()) + 1
            found.append((line, f"{path}:{line}: {problem}: {match.group().strip()}"))
    return [message for _, message in sorted(found)]


def main():
    root = pathlib.Path(__file__).resolve().parent.parent
    files = sorted((root / "Baywise").rglob("*.swift"))
    if not files:
        sys.exit("check.py: no Swift files found in Baywise/")
    found = []
    for file in files:
        found += check_source(file.relative_to(root).as_posix(), file.read_text("utf-8"))
    print("\n".join(found) if found else f"check.py: {len(files)} files OK")
    sys.exit(1 if found else 0)


if __name__ == "__main__":
    main()
