#!/usr/bin/env python3
"""Writes an Undertone recipe for a DMG background from one accent color.

    palette.py 7C5CFF > recipe.undertone

Every color keeps the accent's hue. Lightness is set in OKLab. Finder draws icon labels in
black on a background picture in both light and dark mode, so the label bands sit near
relative luminance 0.25 (black text about 6:1); the middle, under the white "Drag to
Applications" label, sits near 0.13 (white text about 5.5:1).
"""
import json, math, sys

def srgb_to_lin(c): return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
def lin_to_srgb(c):
    c = min(max(c, 0.0), 1.0)
    return 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055

def to_oklch(hex_):
    r, g, b = (srgb_to_lin(int(hex_[i:i + 2], 16) / 255) for i in (0, 2, 4))
    l = (0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b) ** (1 / 3)
    m = (0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b) ** (1 / 3)
    s = (0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b) ** (1 / 3)
    L = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s
    a = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s
    bb = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s
    return L, math.hypot(a, bb), math.atan2(bb, a)

def from_oklch(L, C, h):
    a, b = C * math.cos(h), C * math.sin(h)
    l = (L + 0.3963377774 * a + 0.2158037573 * b) ** 3
    m = (L - 0.1055613458 * a - 0.0638541728 * b) ** 3
    s = (L - 0.0894841775 * a - 1.2914855480 * b) ** 3
    r = 4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s
    g = -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s
    bl = -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s
    return "".join(f"{round(lin_to_srgb(v) * 255):02X}" for v in (r, g, bl))

def tone(L, C, h, chroma_scale):
    # Reduce chroma until the color fits in sRGB.
    c = C * chroma_scale
    for _ in range(40):
        hex_ = from_oklch(L, c, h)
        back = to_oklch(hex_)
        if abs(back[0] - L) < 0.01: return hex_
        c *= 0.9
    return from_oklch(L, 0, h)

accent = sys.argv[1].lstrip("#").upper()
_, C, h = to_oklch(accent)
recipe = {
    "stops": [
        {"hex": tone(0.36, C, h, 0.70), "x": 0.08, "y": 0.10, "weight": 1.1},   # deep corner
        {"hex": tone(0.74, C, h, 0.55), "x": 0.88, "y": 0.08, "weight": 0.9},   # light corner
        {"hex": tone(0.49, C, h, 0.95), "x": 0.50, "y": 0.52, "weight": 1.3},   # arrow + label
        {"hex": tone(0.63, C, h, 0.80), "x": 0.25, "y": 0.68, "weight": 1.2},   # app label band
        {"hex": tone(0.63, C, h, 0.80), "x": 0.75, "y": 0.68, "weight": 1.2},   # Applications label band
    ],
    "organicFlow": "pull", "flow": 0.45, "softness": 0.7, "swirl": 0.12,
    "grain": 0.22, "grainSize": 1, "seed": int(accent, 16) % 100000,
    "width": 1280, "height": 800,
}
json.dump(recipe, sys.stdout, indent=1)
