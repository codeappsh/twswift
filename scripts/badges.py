#!/usr/bin/env python3
"""Draws the badges at the top of the README, for light and dark mode, into docs/badges.

usage: scripts/badges.py <version on npm>

Run it for each release, as the version is part of the picture. The colors are those of Code's theme.
"""
import re, sys
from pathlib import Path

folder = Path(__file__).resolve().parent.parent / "docs/badges"
height, padding = 22, 8
# The label's background and text, then the text on the colored side.
modes = {"light": ("#EEEEEE", "#322529", "#FFFFFF"), "dark": ("#272727", "#F9F1F3", "#272727")}
# How wide the letters are in 11 px Verdana. The text is stretched to this where another font is used.
widths = {" ": 3.9, "+": 9, ".": 4, "2": 7, "I": 4.6, "M": 9.3, "O": 8.7, "S": 7.5, "T": 6.8, "a": 6.6, "c": 5.7, "e": 6.6, "h": 7, "i": 3, "l": 3,
          "m": 10.7, "n": 7, "p": 6.9, "s": 5.7, "v": 6.5} | {digit: 7 for digit in "0123456789"}


def badge(label, value, color, mode):
    background, ink, value_ink = modes[mode]
    parts, x = [], 0
    for text, fill, text_fill in (label, background, ink), (value, color, value_ink):
        length = round(sum(widths[letter] for letter in text))
        width = length + 2 * padding
        parts.append(f'<rect x="{x}" width="{width}" height="{height}" fill="{fill}"/>'
                     f'<text x="{x + padding}" y="{height / 2 + 4:g}" fill="{text_fill}" textLength="{length}">{text}</text>')
        x += width
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{x}" height="{height}" role="img" aria-label="{label}: {value}" '
            f'font-family="Verdana,Geneva,DejaVu Sans,sans-serif" font-size="11">{"".join(parts)}</svg>\n')


if len(sys.argv) != 2 or not re.fullmatch(r"\d+\.\d+\.\d+", sys.argv[1]):
    sys.exit(__doc__)
folder.mkdir(parents=True, exist_ok=True)
for name, label, value, light, dark in (
    ("npm", "npm", f"v{sys.argv[1]}", "#C4246E", "#FF82B3"),
    ("macos", "macOS", "13+", "#9D31CF", "#D896FE"),
    ("license", "license", "MIT", "#006BE2", "#87BAFE"),
):
    (folder / f"{name}-light.svg").write_text(badge(label, value, light, "light"))
    (folder / f"{name}-dark.svg").write_text(badge(label, value, dark, "dark"))
