# Build seamless organic cliff foundations (offline, deterministic).
# Root cause of old seams: terrain_segment stacked the 598px source with a
# per-row darken (1-0.06*row), random src_y crops and a -6px overlap, so the
# dark bottom of one crop met the bright top of the next -> horizontal bands.
# Fix: bake ONE tall texture per segment. Top transition band used once,
# then a mid-brightness interior band mirrored vertically (C0 continuous,
# same brightness at every join), then a continuous baked vertical light
# gradient (warm top -> darker teal depth). No runtime stacking/tint steps.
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
BAKE_W = 1032                # baked px for 2063 source px (0.5x)
TOP_SRC_Y, TOP_H = 40, 135   # irregular root fringe + warm upper rock (once)
INT_SRC_Y, INT_H = 165, 270   # window A
INT2_SRC_Y, INT2_H = 288, 270 # window B
INT3_SRC_Y, INT3_H = 40, 270  # window C (upper band reused lower, offset)

src = Image.open(SRC).convert("RGBA")
SW, SH = src.size

def silhouette_mask(w, h, rng, left_gap, right_gap):
    # Inset (baked px) per row per side: 0 at top, organic contour below.
    def profile(gap):
        if not gap: return np.zeros(h)
        pts = [(0, 6.0)]
        y = 0
        while y < h:
            y += rng.randint(38, 78)
            pts.append((min(y,h-1), rng.choice([0,2,6,12,20,28,36])))
        pts.append((h-1, rng.choice([10,18,26,34])))
        xs = np.array([p[0] for p in pts], float); vs = np.array([p[1] for p in pts], float)
        # smoothstep interpolation between contour points (no sawtooth)
        out = np.interp(np.arange(h), xs, vs)
        # light smoothing (3-tap, twice)
        for _ in range(2):
            out = np.convolve(np.pad(out,(1,1),mode='edge'), [0.25,0.5,0.25], mode='valid')
        return out
    L = profile(left_gap); R = profile(right_gap)
    m = np.full((h,w), 255, np.uint8)
    xs = np.arange(w)
    left_in = np.clip(np.round(L),0,w//3).astype(int)
    right_in = np.clip(np.round(R),0,w//3).astype(int)
    for yy in range(h):
        m[yy, :left_in[yy]] = 0
        if right_in[yy]: m[yy, w-right_in[yy]:] = 0
    return m

for i,(x0,x1) in enumerate(SEGMENTS):
    rng = random.Random(0x7E11A1 + i*7919)  # presentation-only seed
    width = x1-x0; k = width/SURFACE_SRC_W
    disp = k * SURFACE_SRC_W / BAKE_W        # screen px per baked px
    soil_bottom = FLOOR_Y + SOIL_BOTTOM_SRC*k
    start_y = soil_bottom - OVERLAP_PX
    H = int(math.ceil((BOTTOM_PX-start_y)/disp)) + 8
    crop_x = rng.randint(0, SW-2063)
    flip = i in (1,3)
    def crop_baked(sy, sh):
        band = src.crop((crop_x, sy, crop_x+2063, sy+sh))
        if flip: band = band.transpose(Image.FLIP_LEFT_RIGHT)
        band = band.resize((BAKE_W, max(1,round(sh*BAKE_W/2063))), Image.LANCZOS)
        return np.array(band).astype(np.float32)
    top = crop_baked(TOP_SRC_Y, TOP_H)
    interior = crop_baked(INT_SRC_Y, INT_H)
    interior2 = crop_baked(INT2_SRC_Y, INT2_H)
    interior3 = crop_baked(INT3_SRC_Y, INT3_H)
    interior3 = np.roll(interior3, 260, axis=1)
    interior = np.roll(interior, i*173, axis=1)
    interior2 = np.roll(interior2, i*173+97, axis=1)  # horizontal offset breaks motif repeat
    ih = interior.shape[0]
    tall = np.zeros((H, BAKE_W, 4), np.float32)
    tall[:top.shape[0]] = top[:min(H,top.shape[0])]
    # Normalise interior row brightness (source darkens downwards): scale
    # each row toward the top band's bottom luminance, smoothed. This makes
    # mirrored joins equal-brightness and removes banding oscillation; the
    # continuous depth gradient below re-adds natural darkening.
    def row_lum(a):
        m = a[:,:,3] > 20
        lum = (a[:,:,:3]*np.array([0.3,0.59,0.11],np.float32)).sum(axis=2)
        return np.array([lum[yy][m[yy]].mean() if m[yy].any() else np.nan for yy in range(a.shape[0])])
    target = float(np.nanmean(row_lum(top)[-12:]))
    lum = row_lum(interior)
    ok = ~np.isnan(lum)
    lum = np.interp(np.arange(ih), np.where(ok)[0], lum[ok])
    scale = target/np.maximum(lum,1.0)
    ker = np.ones(25)/25.0
    scale = np.convolve(np.pad(scale,12,mode='edge'), ker, mode='valid')
    interior[:,:,:3] = np.clip(interior[:,:,:3]*scale[:,None,None],0,255)
    lum2 = row_lum(interior2); ok2 = ~np.isnan(lum2)
    lum2 = np.interp(np.arange(interior2.shape[0]), np.where(ok2)[0], lum2[ok2])
    sc2 = np.convolve(np.pad(target/np.maximum(lum2,1.0),12,mode='edge'), ker, mode='valid')[:interior2.shape[0]]
    interior2[:,:,:3] = np.clip(interior2[:,:,:3]*sc2[:,None,None],0,255)
    lum3 = row_lum(interior3); ok3 = ~np.isnan(lum3)
    lum3 = np.interp(np.arange(interior3.shape[0]), np.where(ok3)[0], lum3[ok3])
    sc3 = np.convolve(np.pad(target/np.maximum(lum3,1.0),12,mode='edge'), ker, mode='valid')[:interior3.shape[0]]
    interior3[:,:,:3] = np.clip(interior3[:,:,:3]*sc3[:,None,None],0,255)
    # Crossfade top band into window A, then continue alternating A/B
    # windows with short crossfaded joins (no stacked-tile brightness step,
    # no obvious mirror symmetry).
    blend_n = 18; xf = 24
    y = top.shape[0]
    if H > y:
        wgt = np.linspace(0,1,blend_n)[:,None,None]
        tall[y-blend_n:y] = top[y-blend_n:y]*(1-wgt) + interior[:blend_n]*wgt
    bands = [interior, interior3, interior2]
    bi = 0; skip = blend_n
    while y < H:
        seg = bands[bi % 2][skip:]
        n = min(seg.shape[0], H-y)
        if skip == 0 and y + n < H and xf < n:
            # reserve crossfade rows at the tail
            main_n = n - xf
            tall[y:y+main_n] = seg[:main_n]
            nxt = bands[(bi+1) % len(bands)]
            wgt = np.linspace(0,1,xf)[:,None,None]
            tall[y+main_n:y+n] = seg[main_n:main_n+xf]*(1-wgt) + nxt[:xf]*wgt
            y += n; bi += 1; skip = xf
        else:
            tall[y:y+n] = seg[:n]; y += n; bi += 1; skip = 0
    alpha = tall[:,:,3:4]/255.0
    rgb = tall[:,:,:3]
    # Fill RGB under transparent texels with nearest-row colour to avoid
    # dark/bright fringe through mipmaps at the silhouette edge.
    a = (tall[:,:,3] > 20)
    for xx in range(BAKE_W):
        col = a[:,xx]
        if col.any() and not col.all():
            idx = np.where(col)[0];
            filled = np.interp(np.arange(H), idx, np.arange(H)[idx])
            rgb[:,xx] = rgb[np.round(filled).astype(int), xx]
    # Continuous vertical depth light: warm top -> darker teal bottom.
    t = np.linspace(0,1,H)[:,None]
    depth = 1.0 - 0.42*np.power(t,1.35)          # 1.00 -> 0.58, smooth
    teal = np.array([0.86,0.97,1.02], np.float32)
    tint = (depth[:,:,None] * (1-(t[:,:,None]*0.55)) + (depth*teal*t*0.55)[:,:,None] if False else depth[:,:,None])
    warm = np.array([1.0,0.99,0.96], np.float32)
    blend = tint * (warm*(1-t[:,:,None]*0.6) + teal*(t[:,:,None]*0.6))
    rgb = np.clip(rgb*blend, 0, 255)
    # Apply silhouette mask.
    mask = silhouette_mask(BAKE_W, H, rng, x0>1, x1<1549)
    alpha2 = np.clip(tall[:,:,3]* (mask/255.0), 0, 255)
    out = np.dstack([rgb, alpha2]).astype(np.uint8)
    mask_im = Image.fromarray(out, "RGBA")
    p = os.path.join(OUT, f"foundation-{i}.png")
    mask_im.save(p)
    print(p, mask_im.size, "k=%.4f disp=%.3f start=%.1f crop_x=%d flip=%s" % (k,disp,start_y,crop_x,flip))
print("done")
