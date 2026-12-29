"""The game's icon: the round, toothed mouth of the cult's god, bolted into colony steel.
Written to resources/icon.png and resources/icon.ico. Not in Blender: python3 art/icon.py,
with numpy and Pillow. Drawn on 32 by 32 pixels and never smoothed, like the interface."""
from pathlib import Path

import numpy as np
from PIL import Image

SIZE = 32
OUT = Path(__file__).resolve().parent.parent / "resources"

y, x = np.mgrid[0:SIZE, 0:SIZE] + 0.5
x, y = x - SIZE / 2, y - SIZE / 2
far, turn = np.hypot(x, y), np.arctan2(y, x)
light = np.clip(0.5 - (x + y) / 34, 0, 1)   # from the top left
picture = np.zeros((SIZE, SIZE, 4))


def paint(where, color, lit=0.45):
    """Three hard steps of light, as the game draws its models."""
    step = np.round(light * 2) / 2 * 2 - 1
    for i in range(3):
        picture[..., i][where] = np.clip(color[i] * (1 + lit * step[where]), 0, 1)
    picture[..., 3][where] = 1


corner = np.abs(x) + np.abs(y) < 25           # a plate with its corners cut off
paint(corner, (0.05, 0.04, 0.07), 0)
paint(corner & (np.maximum(abs(x), abs(y)) < 15) & (abs(x) + abs(y) < 23.5), (0.46, 0.49, 0.58))
for sx in (-1, 1):
    for sy in (-1, 1):
        paint((abs(x - sx * 10.5) < 1.1) & (abs(y - sy * 10.5) < 1.1), (0.96, 0.77, 0.30))
paint(far < 13, (0.05, 0.04, 0.07), 0)
paint(far < 12, (0.62, 0.22, 0.42))           # lips
paint(far < 9.6, (0.36, 0.08, 0.22), 0.2)
paint(far < 8.6, (0.07, 0.02, 0.06), 0)       # throat
paint(far < 2.6, (1.0, 0.52, 0.12), 0)        # something glows down there
paint(far < 1.4, (1.0, 0.88, 0.40), 0)
teeth = 8
at = np.abs(((turn / (2 * np.pi) * teeth) % 1) - 0.5) * 2   # 0 in the middle of a tooth
paint((far < 10) & (far > 4.4) & (at * 0.95 < (far - 4.4) / 5.2), (0.90, 0.84, 0.66), 0.15)

small = Image.fromarray((picture * 255).round().astype("uint8"), "RGBA")
small.resize((256, 256), Image.NEAREST).save(OUT / "icon.png", optimize=True)
sizes = [16, 32, 48, 64, 128, 256]
pictures = [small.resize((s, s), Image.NEAREST if s % 32 == 0 else Image.LANCZOS) for s in sizes]
pictures[-1].save(OUT / "icon.ico", sizes=[(s, s) for s in sizes], append_images=pictures[:-1])
