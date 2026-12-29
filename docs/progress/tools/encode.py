"""encode.py MOVIE FROM TO OUT: the frames in between as a small moving picture that GitHub plays."""
import os
import sys

import av
from PIL import Image

SIZE = (640, 360)
EVERY = 3            # of 30 frames a second
QUALITY = 38

movie, first, last, out = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), sys.argv[4]
frames = [
    frame.to_image().resize(SIZE, Image.LANCZOS)
    for i, frame in enumerate(av.open(movie).decode(video=0))
    if first < i < last and (i - first) % EVERY == 0
]
frames[0].save(out, save_all=True, append_images=frames[1:], duration=EVERY * 1000 // 30,
               loop=0, quality=QUALITY, method=4)
print(f"{os.path.getsize(out) / 1e6:.2f} MB, {len(frames)} frames")
