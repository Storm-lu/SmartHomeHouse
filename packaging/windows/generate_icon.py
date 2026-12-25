#!/usr/bin/env python3
"""Generate the SmartHomeHouse application icon.

The artwork is drawn procedurally with Pillow so the source stays small and
the icon can be regenerated for future releases:

    python packaging/windows/generate_icon.py

Outputs (under resources/icons/):
    app.ico  - multi-resolution Windows icon (16..256 px)
    app.png  - 512 px preview used in the README and release notes
"""

from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter


ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = ROOT / "resources" / "icons"

# Draw in logical 1024 px coordinates on a 2x canvas, then downsample.  The
# extra resolution keeps the rounded house strokes and the amber glow smooth.
LOGICAL = 1024
SCALE = 2
S = LOGICAL * SCALE
ICO_SIZES = [(16, 16), (20, 20), (24, 24), (32, 32), (40, 40), (48, 48), (64, 64), (128, 128), (256, 256)]


def px(value: float) -> int:
    return int(round(value * SCALE))


def box(x0: float, y0: float, x1: float, y1: float) -> tuple[int, int, int, int]:
    return px(x0), px(y0), px(x1), px(y1)


def points(coords: list[tuple[float, float]]) -> list[tuple[int, int]]:
    return [(px(x), px(y)) for x, y in coords]


def vertical_gradient(top: tuple[int, int, int], bottom: tuple[int, int, int]) -> Image.Image:
    strip = Image.new("RGB", (1, S))
    data = []
    for y in range(S):
        t = y / (S - 1)
        data.append(tuple(int(round(a + (b - a) * t)) for a, b in zip(top, bottom)))
    strip.putdata(data)
    return strip.resize((S, S), Image.Resampling.BICUBIC).convert("RGBA")


def radial_alpha(size: int, strength: float, falloff: float = 1.7) -> Image.Image:
    """Return a circular alpha mask that fades smoothly to zero at its edge."""
    # Pillow's radial gradient stores distance from the centre as a 0..255
    # value reaching the corners.  Map it through a radial falloff so the
    # mask reaches zero at the inscribed circle instead of forming a square.
    gradient = Image.radial_gradient("L").resize((size, size), Image.Resampling.LANCZOS)
    radius = size * 0.5
    corner_radius = size * math.sqrt(0.5)
    lut = []
    for value in range(256):
        distance = value / 255.0 * corner_radius
        t = max(0.0, 1.0 - distance / radius)
        lut.append(int(round((t ** falloff) * strength)))
    return gradient.point(lut)


def radial_light(color: tuple[int, int, int], diameter: float, strength: float,
                 falloff: float, center: tuple[float, float]) -> Image.Image:
    """Paint a soft circular light on a transparent full-size layer."""
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    size = px(diameter)
    mask = radial_alpha(size, strength, falloff)
    left = px(center[0]) - size // 2
    top = px(center[1]) - size // 2
    layer.paste((*color, 255), (left, top, left + size, top + size), mask)
    return layer


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)

    # --- Rounded dark-navy tile with a soft blue top light -------------------
    canvas = vertical_gradient((25, 48, 86), (6, 15, 31))

    canvas = Image.alpha_composite(canvas, radial_light((67, 172, 255), 1120, 105, 1.4, (512, 40)))

    tile_mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(tile_mask).rounded_rectangle(box(32, 32, 992, 992), radius=px(214), fill=255)

    # --- Faint blueprint grid and radar rings --------------------------------
    grid = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    grid_draw = ImageDraw.Draw(grid)
    for step in range(128, 1024, 128):
        grid_draw.line([px(step), px(32), px(step), px(992)], fill=(111, 210, 255, 22), width=px(2))
        grid_draw.line([px(32), px(step), px(992), px(step)], fill=(111, 210, 255, 22), width=px(2))
    grid_draw.line([px(512), px(32), px(512), px(992)], fill=(111, 210, 255, 30), width=px(2))
    grid_draw.line([px(32), px(512), px(992), px(512)], fill=(111, 210, 255, 30), width=px(2))
    canvas = Image.alpha_composite(canvas, grid)

    rings = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ring_draw = ImageDraw.Draw(rings)
    for radius, alpha in ((432, 24), (356, 30)):
        ring_draw.ellipse(box(512 - radius, 560 - radius, 512 + radius, 560 + radius),
                          outline=(86, 205, 255, alpha), width=px(4))
    canvas = Image.alpha_composite(canvas, rings)

    # --- Warm light behind the doorway and cool light behind the house --------
    canvas = Image.alpha_composite(canvas, radial_light((255, 161, 43), 520, 108, 1.6, (512, 665)))

    # --- House: translucent fill + soft cyan glow behind the outline ----------
    house = [
        (512, 238),
        (184, 486),
        (184, 800),
        (840, 800),
        (840, 486),
        (512, 238),
    ]
    house_points = points(house)
    fill_layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(fill_layer).polygon(house_points, fill=(85, 196, 255, 27))
    canvas = Image.alpha_composite(canvas, fill_layer)

    stroke_width = px(55)
    glow_layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    glow_draw = ImageDraw.Draw(glow_layer)
    glow_draw.line(house_points, fill=(39, 187, 255, 190), width=stroke_width, joint="curve")
    apex_radius = stroke_width // 2
    glow_draw.ellipse([house_points[0][0] - apex_radius, house_points[0][1] - apex_radius,
                       house_points[0][0] + apex_radius, house_points[0][1] + apex_radius],
                      fill=(39, 187, 255, 190))
    wide_glow = glow_layer.filter(ImageFilter.GaussianBlur(px(28)))
    wide_glow.putalpha(wide_glow.getchannel("A").point(lambda value: int(value * 0.62)))
    canvas = Image.alpha_composite(canvas, wide_glow)
    tight_glow = glow_layer.filter(ImageFilter.GaussianBlur(px(10)))
    tight_glow.putalpha(tight_glow.getchannel("A").point(lambda value: int(value * 0.55)))
    canvas = Image.alpha_composite(canvas, tight_glow)

    stroke_mask = Image.new("L", (S, S), 0)
    stroke_draw = ImageDraw.Draw(stroke_mask)
    stroke_draw.line(house_points, fill=255, width=stroke_width, joint="curve")
    stroke_draw.ellipse([house_points[0][0] - apex_radius, house_points[0][1] - apex_radius,
                         house_points[0][0] + apex_radius, house_points[0][1] + apex_radius], fill=255)
    stroke_color = vertical_gradient((177, 247, 255), (43, 194, 238))
    stroke_color.putalpha(stroke_mask)
    canvas = Image.alpha_composite(canvas, stroke_color)

    # --- Amber arched doorway: the warm, human centre of the smart home ------
    door_left, door_right, door_top, door_bottom = 444, 580, 566, 800
    door_radius = (door_right - door_left) // 2
    door_mask = Image.new("L", (S, S), 0)
    door_draw = ImageDraw.Draw(door_mask)
    door_draw.ellipse(box(door_left, door_top, door_right, door_top + 2 * door_radius), fill=255)
    door_draw.rectangle(box(door_left, door_top + door_radius, door_right, door_bottom), fill=255)

    door_glow = Image.new("RGBA", (S, S), (255, 160, 51, 255))
    door_glow.putalpha(door_mask.point(lambda value: int(value * 0.82)))
    door_glow = door_glow.filter(ImageFilter.GaussianBlur(px(24)))
    canvas = Image.alpha_composite(canvas, door_glow)

    door_color = vertical_gradient((255, 228, 162), (255, 161, 47))
    door_color.putalpha(door_mask)
    canvas = Image.alpha_composite(canvas, door_color)

    # A slim cyan core down the doorway gives the fill depth without adding
    # details that would turn to noise at 16 px.
    core_mask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(core_mask).rounded_rectangle(box(478, 652, 546, 786), radius=px(20), fill=255)
    core = Image.new("RGBA", (S, S), (255, 255, 255, 0))
    core.putalpha(core_mask.point(lambda value: int(value * 0.16)))
    canvas = Image.alpha_composite(canvas, core)

    # --- Inner rim and tile clipping -----------------------------------------
    rim = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    ImageDraw.Draw(rim).rounded_rectangle(box(48, 48, 976, 976), radius=px(200),
                                          outline=(159, 235, 255, 74), width=px(6))
    canvas = Image.alpha_composite(canvas, rim)

    alpha = ImageChops.multiply(canvas.getchannel("A"), tile_mask)
    canvas.putalpha(alpha)

    master = canvas.resize((LOGICAL, LOGICAL), Image.Resampling.LANCZOS)

    # --- Save outputs ---------------------------------------------------------
    ico_path = OUT_DIR / "app.ico"
    png_path = OUT_DIR / "app.png"
    master.save(ico_path, format="ICO", sizes=ICO_SIZES)
    master.resize((512, 512), Image.Resampling.LANCZOS).save(png_path, format="PNG", optimize=True)
    print(f"Wrote {ico_path}")
    print(f"Wrote {png_path}")


if __name__ == "__main__":
    main()
