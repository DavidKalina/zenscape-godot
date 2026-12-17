"""Bake the Western Isles cliff strokes. Run with Python and Pillow."""
from math import cos, sin, tau
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw


def bake():
    # RG encode tilt across and up the face. B is value, A is lichen.
    size = 768
    tile = Image.new("RGBA", (size, size), (128, 128, 100, 0))
    draw = ImageDraw.Draw(tile)
    rng = Random(1423)
    pick = rng.uniform

    def stroke(x, y, width, height, lean, tilt, lift, value, moss):
        # A loaded edge and a split, dry end. Work in y-up texture space.
        colour = tuple(max(0, min(255, int(c))) for c in
                       (128 + 126 * tilt, 128 + 126 * lift, value, moss))
        points = []
        for u, v in [(-0.50, -0.24), (-0.41, 0.35), (-0.27, 0.5),
                     (0.24, 0.48), (0.5, 0.29), (0.39, -0.38),
                     (0.26, -0.27), (0.08, -0.51), (-0.09, -0.36),
                     (-0.38, -0.5)]:
            dy = height * (v + pick(-0.075, 0.075))
            points.append((x + width * u + lean * dy, y + dy))
        for dx in (-size, 0, size):
            for dy in (-size, 0, size):
                draw.polygon([(a + dx, b + dy) for a, b in points], fill=colour)

    # Neighbouring strokes follow the same bedding. Split each slab into a
    # long face, a darker side, short dragged strokes and a chipped upper lip.
    for count, scale in [(310, 1.0), (375, 0.47)]:
        for _ in range(count):
            x, y = pick(0, size), pick(0, size)
            u, v = x * tau / size, y * tau / size
            lean = 0.22 * sin(u + v) + 0.17 * cos(2 * u - v) + pick(-0.09, 0.09)
            h, w = scale * pick(62, 191), scale * pick(25, 87)
            side = rng.choice([-1, 1])
            value = pick(83, 163) + 14 * cos(u + v * 2)
            slope, up = side * pick(0.05, 0.68), pick(-0.24, 0.22)
            stroke(x, y, w, h, lean, slope, up, value, 0)
            stroke(x - side * w * 0.37, y, w * 0.29, h * 0.91, lean,
                   -side * 0.7, up - 0.1, value * 0.64, 0)
            for _ in range(6):
                oy = pick(-0.34, 0.4) * h
                stroke(x + oy * lean + w * pick(-0.48, 0.44), y + oy,
                       w * pick(0.02, 0.21), h * pick(0.13, 0.64), lean,
                       slope, up, value + pick(-32, 32), 0)
            if rng.random() < 0.76:
                moss = 255 if cos(u * 3 + v) + sin(3 * v) + pick(-1, 1) > 0.94 else 0
                x += lean * h * 0.41
                y += h * 0.41
                for _ in range(3):
                    stroke(x + pick(-0.4, 0.4) * w, y + pick(-0.08, 0.08) * h,
                           w * pick(0.29, 0.87), h * pick(0.032, 0.14), lean,
                           slope, pick(0.52, 0.97), value + pick(29, 76), moss)
    return tile


if __name__ == "__main__":
    bake().save(Path(__file__).resolve().parents[1] / "assets/textures/isles_cliffs.png")
