"""Bake a tileable, looping light mask for Western Isles turf (Pillow)."""
from math import cos, sin, tau
from pathlib import Path
from random import Random

from PIL import Image


SIZE = 256
COLS, ROWS = 8, 4
FRAMES = COLS * ROWS


def bake():
    rng = Random(389)
    sample = rng.uniform
    # Every dab keeps its place. A long gust catches a group of brush
    # tips, then a smaller eddy breaks up its tail. Integer frequencies
    # make the gusts meet across both tile seams and the last frame.
    strokes = []
    for _ in range(5200):
        x, y = sample(0, SIZE), sample(0, SIZE)
        u, v = x * tau / SIZE, y * tau / SIZE
        bend = sin(2 * v + u) + 0.47 * sin(5 * v - u) + 0.26 * cos(9 * v + 3 * u)
        phase = 4 * u + v + bend + sample(-0.32, 0.32)
        eddy = 7 * u - 3 * v + 1.7 * cos(3 * v + u)
        angle = 0.38 * cos(u - 2 * v) + sample(-0.39, 0.39)
        length, width = sample(3, 10), sample(0.9, 3.2)
        # A tapered, slightly curved stroke. Store its coverage once,
        # wrapping the footprint so that even cut-off tips meet exactly.
        marks = []
        for j in range(int(y) - 8, int(y) + 9):
            for i in range(int(x) - 11, int(x) + 12):
                dx, dy = i - x, j - y
                t = (dx * cos(angle) + dy * sin(angle)) / length
                if abs(t) >= 1:
                    continue
                h = (dy * cos(angle) - dx * sin(angle)) / width - 0.44 * t * t
                cover = 1 - t * t - h * h
                if cover > 0:
                    marks.append(((j % SIZE) * SIZE + i % SIZE, cover ** 0.65))
        strokes.append((phase, eddy, sample(0.6, 1.2), marks))

    sheet = Image.new("L", (SIZE * COLS, SIZE * ROWS))
    for frame in range(FRAMES):
        time = tau * frame / FRAMES
        field = [0.0] * (SIZE * SIZE)
        for phase, eddy, gain, marks in strokes:
            wave = 0.72 * cos(phase - time) + 0.45 * sin(eddy - 2 * time)
            value = gain * (wave + 0.5 * wave * wave - 0.18)
            for index, weight in marks:
                field[index] += weight * (value - field[index])
        pixels = bytes(max(0, min(255, round(128 + 107 * f))) for f in field)
        tile = Image.frombytes("L", (SIZE, SIZE), pixels)
        sheet.paste(tile, (frame % COLS * SIZE, frame // COLS * SIZE))
    return sheet


if __name__ == "__main__":
    bake().save(Path(__file__).resolve().parents[1] / "assets/textures/isles_breeze.png")
