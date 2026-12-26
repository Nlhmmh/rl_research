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
OVERLAP_PX = 30.0            # screen px foundation tucks behind soil (was 16: more tuck, soil silhouette hides rock top)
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
# Original surface: per-column opaque bottom (region coords, 2063 cols == bake cols)
GRASS = np.array(Image.open(os.path.join(ROOT, "godot-game/assets/terrain/grass-platform.png")).convert("RGBA"))  [145:145+449, 54:54+2063]
def soil_profile():
    m = GRASS[:, :, 3] > 20
    bot = np.array([np.where(m[:, x])[0].max() if m[:, x].any() else 449 for x in range(2063)], float)
    # treat near-full-height columns (transparent edge columns) via neighbour fill
    edge = bot >= 445
    good = ~edge
    if good.any() and not good.all():
        bot = np.interp(np.arange(2063), np.where(good)[0], bot[good])
    # smooth (soil bottom is a gentle undulating line, not pixel noise)
    ker = 31; pad = ker//2
    bot = np.convolve(np.pad(bot, (pad, pad), mode='edge'), np.ones(ker)/ker, mode='valid')[:2063]
    return bot
SOIL_BOT = soil_profile()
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
    _soil_med = (float(np.median(SOIL_BOT)) - 449.0) / disp + OVERLAP_PX / disp
    _top_y = int(TOP_SRC_Y + max(0.0, _soil_med - 40.0))
    _top_y = min(_top_y, 210)
    top = strip_at(x_start, _top_y, TOP_H, flip)
    tall = np.zeros((H, BAKE_W, 4), np.float32)
    n = min(H, TOP_H)
    tall[:n] = top[:n]
    # Strips: increasing source y, advancing x, crossfaded overlaps matched
    # to the previous tail. Source y wraps into the mid-field if needed.
    xoff = x_start + X_STEP
    strip_idx = 0
    sy = _top_y + TOP_H - XF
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
    # --- Root / moss / soil-drip integration at the seam (baked in) ---
    # Roots are drawn from the cliff-foundation source's own root motifs
    # (warm brown root clusters in the source art): small patches are
    # lifted from the source, edge-darkened, and composited just below the
    # soil line at the soil artwork\'s root x-positions, so they align with
    # the roots painted in the soil. Soil drips use the soil band texture
    # sampled from the grass artwork itself. Everything is then clipped
    # by top_mask below, so nothing can poke above the soil silhouette.
    from PIL import ImageDraw as _ID
    tall[:, :, 3] = np.maximum(tall[:, :, 3], 255.0)
    _ov = Image.fromarray(tall.astype(np.uint8), "RGBA")
    _med = float(np.median(SOIL_BOT))
    _sy = int((_med - 449.0) / disp + OVERLAP_PX / disp)
    _soil_art = Image.fromarray(GRASS).convert("RGBA")
    _src_roots = []
    # locate root-like (warm brown, elongated) patches in source upper half
    _sarr = np.array(src)
    _warm = (_sarr[:, :, 0] > 110) & (_sarr[:, :, 1] > 60) & (_sarr[:, :, 1] < 130) & (_sarr[:, :, 2] < 70) & (_sarr[:, :, 3] > 200)
    _cand = []
    for _yy in range(60, 430, 22):
        for _xx in range(0, SW - 200, 55):
            _c = _warm[_yy:_yy + 150, _xx:_xx + 180].mean()
            if _c > 0.16:
                _cand.append((_c, _xx, _yy))
    _cand.sort(reverse=True)
    _seen = []
    for _c, _xx, _yy in _cand:
        if all(abs(_xx - a) > 180 or abs(_yy - b) > 160 for a, b in _seen):
            _seen.append((_xx, _yy))
            _patch = src.crop((_xx, _yy, _xx + 180, _yy + 150)).copy()
            _pa = np.array(_patch).astype(np.float32)
            _lum = (_pa[:, :, :3].mean(axis=2, keepdims=True)) / 255.0
            _pa[:, :, :3] = np.clip(_pa[:, :, :3] * (0.5 + 0.5 * _lum), 0, 255)
            _wm = ((_pa[:, :, 0] > 105) & (_pa[:, :, 1] > 55) & (_pa[:, :, 1] < 135) & (_pa[:, :, 2] < 80)).astype(np.float32)
            _wm = np.array(Image.fromarray((_wm * 255).astype(np.uint8)).filter(__import__("PIL.ImageFilter", fromlist=["GaussianBlur"]).GaussianBlur(2.5))).astype(np.float32) / 255.0
            _src_roots.append((_pa[:, :, :3].copy(), _wm))
        if len(_src_roots) >= 6:
            break
    def _root_src(cx, scale, flip):
        if not _src_roots:
            return
        _rgb, _wm = _src_roots[rng.randrange(len(_src_roots))]
        _img_r = Image.fromarray(_rgb.astype(np.uint8))
        _img_m = Image.fromarray((_wm * 255).astype(np.uint8))
        _w = int(_img_r.width * scale); _h = int(_img_r.height * scale)
        _img_r = _img_r.resize((_w, _h), Image.LANCZOS)
        _img_m = _img_m.resize((_w, _h), Image.LANCZOS)
        if flip:
            _img_r = _img_r.transpose(Image.FLIP_LEFT_RIGHT); _img_m = _img_m.transpose(Image.FLIP_LEFT_RIGHT)
        _ox = int(cx - _w / 2); _oy = int(_sy - _h * 0.10)
        _base = np.array(_ov).astype(np.float32)
        _ma = np.array(_img_m).astype(np.float32) / 255.0
        _ma = _ma * np.clip(np.linspace(1, 0, _h)[:, None] * 0.3 + 0.7, 0, 1)
        _y0, _x0 = max(0, _oy), max(0, _ox)
        _y1, _x1 = min(_base.shape[0], _oy + _h), min(_base.shape[1], _ox + _w)
        if _y1 <= _y0 or _x1 <= _x0:
            return
        _sub_m = _ma[_y0 - _oy:_y1 - _oy, _x0 - _ox:_x1 - _ox][:, :, None]
        _sub_r = np.array(_img_r).astype(np.float32)[_y0 - _oy:_y1 - _oy, _x0 - _ox:_x1 - _ox]
        _base[_y0:_y1, _x0:_x1, :3] = _base[_y0:_y1, _x0:_x1, :3] * (1 - _sub_m) + _sub_r * _sub_m
        _ov.paste(Image.fromarray(_base.astype(np.uint8), "RGBA"), (0, 0))
    _fr = [[0.14, 0.50, 0.79], [0.11, 0.45, 0.76], [0.16, 0.48, 0.81], [0.13, 0.44, 0.78]][i]
    for _f in _fr:
        _root_src(_f * BAKE_W, rng.uniform(1.9, 2.5), rng.random() < 0.5)
    # soil drips: tongues of the actual soil artwork below the line
    for _ in range(11):
        _cx = rng.randint(70, BAKE_W - 70)
        _wd = rng.randint(46, 110); _ln = rng.randint(90, 210)
        _sx = rng.randint(0, 2063 - _wd - 1); _sy0 = rng.randint(380, 405)
        _strip = _soil_art.crop((_sx, _sy0, _sx + _wd, _sy0 + 49)).resize((_wd, _ln), Image.LANCZOS)
        _mask = Image.new("L", (_wd, _ln), 0)
        _md = _ID.Draw(_mask)
        _md.polygon([(0, 0), (_wd, 0), (_wd * 0.72, _ln * 0.8), (_wd * 0.5, _ln), (_wd * 0.28, _ln * 0.8)], fill=255)
        _mask = _mask.filter(__import__("PIL.ImageFilter", fromlist=["GaussianBlur"]).GaussianBlur(6))
        _ov.paste(_strip, (int(_cx - _wd / 2), int(_sy)), _mask)
    _dr = _ID.Draw(_ov)
    # moss caps and hanging strands
    for _ in range(11):
        _cx = rng.randint(50, BAKE_W - 50); _cy = _sy + rng.randint(-2, 16); _wd = rng.randint(36, 86)
        _dr.ellipse([_cx - _wd, _cy - 6, _cx + _wd, _cy + rng.randint(10, 20)], fill=(92, 124, 32, 255))
        _dr.ellipse([_cx - _wd // 2, _cy - 9, _cx + _wd // 3, _cy + 7], fill=(124, 150, 42, 255))
        for _s in range(rng.randint(2, 5)):
            _sx2 = _cx + rng.randint(-_wd, _wd); _sl = rng.randint(22, 64)
            _dr.line([(_sx2, _cy + 8), (_sx2 + rng.randint(-5, 5), _cy + 8 + _sl)], fill=(100, 134, 38, 255), width=4)
    # small embedded rocks just below the line
    for _ in range(4):
        _cx = rng.randint(90, BAKE_W - 90); _cy = _sy + rng.randint(20, 60)
        _wd = rng.randint(22, 46); _ht = rng.randint(14, 26)
        _dr.ellipse([_cx - _wd, _cy - _ht, _cx + _wd, _cy + _ht], fill=(102, 96, 86, 255))
        _dr.ellipse([_cx - _wd + 5, _cy - _ht + 4, _cx + _wd // 2, _cy], fill=(136, 128, 114, 255))
    # soften the whole seam band so drawn motifs sit in the rock texture
    from PIL import ImageFilter as _IF
    _blur = _ov.filter(_IF.GaussianBlur(2.0))
    _ba = np.array(_ov).astype(np.float32); _bb = np.array(_blur).astype(np.float32)
    _band = np.clip(1.0 - np.arange(360)[:, None] / 360.0, 0, 1)[:, :, None].astype(np.float32)
    _ba[:360] = _ba[:360] * (1 - _band * 0.55) + _bb[:360] * (_band * 0.55)
    tall = _ba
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
    # --- Soil-to-rock integration pass (presentation only) ---
    # 1) Contact darkening/warmth in the top ~110 baked px so the tucked
    #    strip reads as shadowed rock under soil, not a fresh cut face.
    # 2) Top edge follows the soil bottom profile (sampled per column,
    #    offset up by the tuck) with +/- jitter: breaking the straight
    #    horizontal join. Above the line -> transparent.
    # 3) Rounded upper corners: inset ramps in over the top rows on both
    #    ends so no square rock corner can protrude past the soil ends.
    # 4) Slight inward narrowing just below the soil (recess), easing back
    #    to the normal silhouette -- avoids a perfectly vertical wall.
    yy = np.arange(H)[:, None].astype(np.float32)
    prof = SOIL_BOT[slice(0, BAKE_W)] if len(SOIL_BOT) >= BAKE_W else np.interp(np.linspace(0, len(SOIL_BOT)-1, BAKE_W), np.arange(len(SOIL_BOT)), SOIL_BOT)
    # Bake row 0 sits at screen (FLOOR+232k-OVERLAP); soil bottom for a
    # column is screen FLOOR+(prof-217)k. (prof-449) is negative (soil
    # bottom above the flat 449 line); in baked px divide by disp==k.
    soil_baked = (prof - 449.0) / disp + OVERLAP_PX / disp
    _wf = np.clip(1.0 - yy/210.0, 0, 1)
    _wf = _wf*_wf*(3-2*_wf)  # smoothstep
    _soil_col = np.array([138.0, 92.0, 52.0], np.float32)
    tall[:, :, :3] = tall[:, :, :3]*(1.0-_wf[:,:,None]*0.5) + _soil_col[None,None,:]*(_wf[:,:,None]*0.5)
    jitter = np.convolve(np.pad(np.array([rng.uniform(-24, 24) for _ in range(BAKE_W)]), (60,60), mode='edge'), np.ones(121)/121, mode='valid')[:BAKE_W].astype(np.float32)
    top_line = soil_baked + jitter  # baked row where soil silhouette ends
    top_mask = np.clip((yy - top_line[None, :]) / 14.0 + 0.5, 0, 1)  # 14px soft edge
    corner_r = 90.0
    ramp = np.clip(1.0 - yy/(corner_r*2.2), 0, 1)
    cx = np.arange(BAKE_W)[None, :].astype(np.float32)
    end_inset = np.clip(1.0 - np.minimum(cx, BAKE_W-1-cx)/corner_r, 0, 1) * ramp * 46.0
    corner_mask = np.clip((cx - end_inset)/6.0 + 0.5, 0, 1) * np.clip(((BAKE_W-1-cx) - end_inset)/6.0 + 0.5, 0, 1)
    neck = 1.0 / (1.0 + np.exp(-(yy - (soil_baked.mean()+55.0))/10.0))
    neck_inset = np.clip(neck, 0, 1) * 10.0 * (1.0 - np.clip((yy - (soil_baked.mean()+55.0))/130.0, 0, 1))
    neck_mask = np.clip((cx - neck_inset)/6.0 + 0.5, 0, 1) * np.clip(((BAKE_W-1-cx) - neck_inset)/6.0 + 0.5, 0, 1)
    mask = silhouette_mask(BAKE_W, H, rng, x0 > 1, x1 < 1549).astype(np.float32)
    integ = top_mask * corner_mask * neck_mask
    alpha2 = np.clip(tall[:, :, 3] * (mask/255.0) * integ, 0, 255)
    out = np.dstack([tall[:, :, :3], alpha2]).astype(np.uint8)
    im = Image.fromarray(out, "RGBA")
    p = os.path.join(OUT, f"foundation-{i}.png")
    im.save(p)
    print(p, im.size, "k=%.4f disp=%.3f start=%.1f strips=%d" % (k, disp, start_y, strip_idx))
print("done")
