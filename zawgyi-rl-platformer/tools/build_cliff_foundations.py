# Build seamless organic cliff foundations (offline, deterministic).
# Root cause of the visible horizontal seams (measured on the previous bake):
#   1. Hard band joins at baked rows 184/319/430 (mean |dLum| ~40 vs median
#      7.6): the old builder restarted each interior window at its bright
#      top row, so a dark window bottom met a bright window top.
#   2. Whole-motif repetition: each 270px source window was re-stacked, so
#      the same root/moss arrangement repeated every ~135 baked px.
#   3. np.roll() cut motifs mid-shape, leaving vertical seams (worst col
#      |d| ~19 vs median 7.4).
#   4. The old "brightness normalise" flattened each window to one target
#      luminance, producing visible oscillation bands.
# Fix: treat the source as one tall rock field. Per segment, sample a
# sequence of horizontal STRIPS at increasing source y. Consecutive strips
# overlap; the overlap is crossfaded after per-strip luminance matching to
# the PREVIOUS strip's tail (so brightness is continuous by construction).
# Horizontal offset advances every strip, so no motif ever repeats at the
# same x and no row is a hard restart. A gentle smooth depth gradient adds
# natural darkening. One continuous texture per segment; aspect preserved
# by uniform runtime scaling; originals untouched.
from PIL import Image
import numpy as np, os, random, math

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "godot-game/assets/terrain/cliffs/cliff-foundation.png")
OUT = os.path.join(ROOT, "godot-game/assets/terrain/cliffs/foundations")
os.makedirs(OUT, exist_ok=True)

SEGMENTS = [(0,280),(345,650),(715,1050),(1125,1550)]  # mirror Sim.GROUND (read-only ref)
FLOOR_Y = 420.0
SOIL_BOTTOM_SRC = 232.0      # (449-217) in surface-source px below FLOOR_Y
OVERLAP_PX = 16.0            # screen px foundation tucks behind soil
BOTTOM_PX = 580.0            # screen y foundation must reach (below 540 view)
SURFACE_SRC_W = 2063.0
SRC_W = 2172
# Bake at source scale (1 baked px = 1 source px). Runtime disp ~1.0, so
# NEAREST minification shimmer risk disappears and joins stay crisp.
BAKE_W = 2063
TOP_SRC_Y, TOP_H = 40, 135   # irregular root fringe + warm upper rock (once)
STRIP_H = 150                # source px per strip
STRIP_STEP = 110             # advance between strips (40px crossfade overlap)
X_STEP = 271                 # horizontal offset advance per strip (no motif repeat)
MAX_SRC_Y = 448              # keep strips out of the dark teal bottom band (>=448)
XF = STRIP_H - STRIP_STEP    # 40 rows of crossfade

src = Image.open(SRC).convert("RGBA")
SW, SH = src.size
src_f = np.array(src).astype(np.float32)
LUM_W = np.array([0.3, 0.59, 0.11], np.float32)

def row_lum(a):
    m = a[:, :, 3] > 20
    lum = (a[:, :, :3] * LUM_W).sum(axis=2)
    return np.array([lum[y][m[y]].mean() if m[y].any() else np.nan for y in range(a.shape[0])])

def fill_nan(v):
    ok = ~np.isnan(v)
    if ok.all(): return v
    if not ok.any(): return np.full_like(v, 80.0)
    return np.interp(np.arange(len(v)), np.where(ok)[0], v[ok])

def smooth(v, ker=25):
    n = ker // 2
    if len(v) <= ker: return v
    return np.convolve(np.pad(v, (n, n), mode='edge'), np.ones(ker)/ker, mode='valid')[:len(v)]

def strip_at(x, y, h, flip):
    """h rows of source rock at column x (wrapped), optionally mirrored."""
    xs = (x + np.arange(BAKE_W)) % SW
    band = src_f[y:y+h][:, xs]
    if flip: band = band[:, ::-1]
    return band.copy()

def match_to_tail(band, tail_lum, tail_h=14):
    """Scale band so its head rows' luminance equals the previous tail's."""
    lum = smooth(fill_nan(row_lum(band)))
    head = float(np.mean(lum[:tail_h]))
    if head <= 1 or tail_lum <= 1: return band
    scale = float(np.clip(tail_lum / head, 0.75, 1.30))
    # Ease the correction out over the strip (no flat normalised plateau).
    ramp = np.linspace(1.0, 0.55, band.shape[0])
    s = (1.0 + (scale - 1.0) * ramp)[:, None, None]
    band[:, :, :3] = np.clip(band[:, :, :3] * s, 0, 255)
    return band

def silhouette_mask(w, h, rng, left_gap, right_gap):
    def profile(gap):
        if not gap: return np.zeros(h)
        pts = [(0, 6.0)]
        y = 0
        while y < h:
            y += rng.randint(38, 78)
            pts.append((min(y, h-1), rng.choice([0, 2, 6, 12, 20, 28, 36])))
        pts.append((h-1, rng.choice([10, 18, 26, 34])))
        xs = np.array([p[0] for p in pts], float); vs = np.array([p[1] for p in pts], float)
        out = np.interp(np.arange(h), xs, vs)
        for _ in range(2):
            out = np.convolve(np.pad(out, (1, 1), mode='edge'), [0.25, 0.5, 0.25], mode='valid')
        return out
    L = profile(left_gap); R = profile(right_gap)
    m = np.full((h, w), 255, np.uint8)
    left_in = np.clip(np.round(L), 0, w//3).astype(int)
    right_in = np.clip(np.round(R), 0, w//3).astype(int)
    for yy in range(h):
        m[yy, :left_in[yy]] = 0
        if right_in[yy]: m[yy, w-right_in[yy]:] = 0
    return m

for i, (x0, x1) in enumerate(SEGMENTS):
    rng = random.Random(0x7E11A1 + i*7919)  # presentation-only seed
    width = x1-x0; k = width/SURFACE_SRC_W
    disp = k * SURFACE_SRC_W / BAKE_W        # ~1.0: source-scale bake
    soil_bottom = FLOOR_Y + SOIL_BOTTOM_SRC*k
    start_y = soil_bottom - OVERLAP_PX
    H = int(math.ceil((BOTTOM_PX-start_y)/disp)) + 8
    flip = i in (1, 3)
    x_start = rng.randint(0, SW-1)
    top = strip_at(x_start, TOP_SRC_Y, TOP_H, flip)
    tall = np.zeros((H, BAKE_W, 4), np.float32)
    n = min(H, TOP_H)
    tall[:n] = top[:n]
    # Strips: increasing source y, advancing x, crossfaded overlaps matched
    # to the previous tail. Source y wraps into the mid-field if needed.
    xoff = x_start + X_STEP
    strip_idx = 0
    sy = TOP_SRC_Y + TOP_H - XF
    by = TOP_H - XF
    while by < H:
        band_src_y = sy % (MAX_SRC_Y - TOP_SRC_Y) + TOP_SRC_Y if sy > MAX_SRC_Y else sy
        band = strip_at(xoff, int(band_src_y), STRIP_H, flip)
        tail_lum = float(np.nanmean(fill_nan(row_lum(tall[max(0,by):by+XF]))[-10:]))
        band = match_to_tail(band, tail_lum)
        rows = min(STRIP_H, H-by)
        # crossfade the XF overlap rows, then copy the remainder
        wgt = np.linspace(0, 1, XF)[:, None, None].astype(np.float32)
        take = min(XF, rows)
        tall[by:by+take] = tall[by:by+take]*(1-wgt[:take]) + band[:take]*wgt[:take]
        if rows > XF:
            tall[by+take:by+rows] = band[take:rows]
        by += STRIP_STEP
        sy += STRIP_STEP
        xoff = (xoff + X_STEP) % SW
        strip_idx += 1
    # Fill RGB under transparent texels with nearest-row colour (anti-fringe).
    rgb = tall[:, :, :3]
    a = (tall[:, :, 3] > 20)
    for xx in range(BAKE_W):
        col = a[:, xx]
        if col.any() and not col.all():
            idx = np.where(col)[0]
            filled = np.interp(np.arange(H), idx, np.arange(H)[idx])
            rgb[:, xx] = rgb[np.round(filled).astype(int), xx]
    tall[:, :, :3] = rgb
    # Gentle continuous depth light only (no per-band steps): 1.00 -> 0.82.
    t = np.linspace(0, 1, H)[:, None].astype(np.float32)
    depth = (1.0 - 0.18*np.power(t, 1.3))[:, :, None]
    tall[:, :, :3] = np.clip(tall[:, :, :3] * depth, 0, 255)
    mask = silhouette_mask(BAKE_W, H, rng, x0 > 1, x1 < 1549)
    alpha2 = np.clip(tall[:, :, 3] * (mask/255.0), 0, 255)
    out = np.dstack([tall[:, :, :3], alpha2]).astype(np.uint8)
    im = Image.fromarray(out, "RGBA")
    p = os.path.join(OUT, f"foundation-{i}.png")
    im.save(p)
    print(p, im.size, "k=%.4f disp=%.3f start=%.1f strips=%d" % (k, disp, start_y, strip_idx))
print("done")
