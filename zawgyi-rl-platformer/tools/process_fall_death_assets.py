"""Process the supplied Zawgyi falling-death sprite sheet
(raw_assets/zawgyi-fall-death-spritesheet.png) into a game-ready runtime
sheet with six equal frames.

The source is not a clean six-frame row: frame boundaries are uneven,
frames have slightly different sizes and the transparent padding carries
stray background RGB. The tool

- detects the six frames by alpha content,
- crops each frame to its content bounding box,
- removes stray background RGB where alpha is (near) zero,
- scales every frame uniformly so all frames share one height
  (TARGET_HEIGHT, matching the existing character animation frame
  height of the movement sheet), and
- writes six equal cells (one horizontal row) to
  godot-game/assets/characters/zawgyi/fall_death.png.

The original source is never modified.
"""
import os

import numpy as np
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "raw_assets", "zawgyi-fall-death-spritesheet.png")
OUT = os.path.join(ROOT, "godot-game", "assets", "characters", "zawgyi", "fall_death.png")

ALPHA_EPS = 8
FRAME_COUNT = 6
# Matches the existing character animation frame height in
# godot-game/assets/characters/zawgyi/spritesheet.png (443.5 px).
TARGET_HEIGHT = 444


def load_source(path: str) -> Image.Image:
    im = Image.open(path)
    if im.mode != "RGBA":
        im = im.convert("RGBA")
    return im


def frame_bands(alpha: np.ndarray, eps: int = ALPHA_EPS) -> list:
    """Return [start, end] column ranges that contain alpha content."""
    mask = alpha > eps
    bands = []
    start = None
    for x in range(mask.shape[1]):
        if mask[:, x].any():
            if start is None:
                start = x
        else:
            if start is not None:
                bands.append((start, x - 1))
                start = None
    if start is not None:
        bands.append((start, mask.shape[1] - 1))
    return bands


def clean_stray_rgb(arr: np.ndarray, eps: int = ALPHA_EPS) -> np.ndarray:
    """Zero the RGB of pixels whose alpha is (near) zero."""
    arr = arr.copy()
    low = arr[..., 3] < eps
    arr[low, 0] = 0
    arr[low, 1] = 0
    arr[low, 2] = 0
    return arr


def extract_frame_boxes(im: Image.Image) -> list:
    """Detect the frames and return content bounding boxes per frame."""
    arr = np.array(im)
    alpha = arr[..., 3]
    bands = frame_bands(alpha)
    if len(bands) != FRAME_COUNT:
        raise SystemExit("expected %d frames, found %d" % (FRAME_COUNT, len(bands)))
    boxes = []
    for x0, x1 in bands:
        sub = alpha[:, x0:x1 + 1]
        ys, xs = np.where(sub > ALPHA_EPS)
        if len(ys) == 0:
            raise SystemExit("frame band %d..%d has no content" % (x0, x1))
        y0, y1 = int(ys.min()), int(ys.max())
        bx0, bx1 = int(xs.min()) + x0, int(xs.max()) + x0
        boxes.append((bx0, y0, bx1 + 1, y1 + 1))
    return boxes


def build_runtime_sheet(im: Image.Image) -> Image.Image:
    arr = clean_stray_rgb(np.array(im))
    boxes = extract_frame_boxes(im)
    frames = []
    for i, box in enumerate(boxes):
        img = Image.fromarray(arr, "RGBA").crop(box)
        w, h = img.size
        if h <= 0 or w <= 0:
            raise SystemExit("frame %d is empty" % (i + 1))
        new_w = max(1, int(round(w * TARGET_HEIGHT / float(h))))
        new_h = TARGET_HEIGHT
        resample = getattr(Image, "Resampling", Image).LANCZOS
        frames.append(img.resize((new_w, new_h), resample))
    cell_w = max(f.size[0] for f in frames)
    sheet = Image.new("RGBA", (FRAME_COUNT * cell_w, TARGET_HEIGHT), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        x = i * cell_w + (cell_w - f.size[0]) // 2
        sheet.paste(f, (x, 0))
    return sheet


def report(source: Image.Image, sheet: Image.Image, boxes: list) -> None:
    src_arr = np.array(source)
    stray = int(((src_arr[..., 3] <= ALPHA_EPS) & np.any(src_arr[..., :3] != 0, axis=2)).sum())
    print("source: %dx%d mode=%s" % (source.size[0], source.size[1], source.mode))
    print("frames detected: %d (expected %d)" % (len(boxes), FRAME_COUNT))
    for i, box in enumerate(boxes):
        w = box[2] - box[0]
        h = box[3] - box[1]
        print("  frame %d: content bbox x[%d..%d] y[%d..%d] size %dx%d"
              % (i + 1, box[0], box[2] - 1, box[1], box[3] - 1, w, h))
    print("stray background pixels removed: %d" % stray)
    print("runtime sheet: %dx%d (6 equal cells of %dx%d)"
          % (sheet.size[0], sheet.size[1], cell_of(sheet), sheet.size[1]))


def cell_of(sheet: Image.Image) -> int:
    return sheet.size[0] // FRAME_COUNT


def main() -> None:
    im = load_source(SRC)
    sheet = build_runtime_sheet(im)
    boxes = extract_frame_boxes(im)
    report(im, sheet, boxes)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    sheet.save(OUT)
    print("saved %s" % OUT)


if __name__ == "__main__":
    main()
