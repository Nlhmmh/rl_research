"""Process supplied terrain artwork in raw_assets/terrain/ into game-ready
transparent PNGs under godot-game/assets/terrain/. Originals untouched.
Black-background images keyed by luminance ramp; sheet uses its alpha."""
from PIL import Image
import numpy as np, os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "raw_assets/terrain")
OUT = os.path.join(ROOT, "godot-game/assets/terrain")

def key_black(im, lo=14, hi=48):
    a = np.array(im.convert("RGB")).astype(np.float32)
    lum = a.max(axis=2)
    alpha = np.clip((lum - lo) / (hi - lo), 0, 1) * 255
    # un-darken semi edge pixels slightly toward lit colour
    out = np.dstack([a, alpha]).astype(np.uint8)
    return Image.fromarray(out, "RGBA")

def trim(im, thresh=10, pad=2):
    a = np.array(im)[:,:,3]
    ys, xs = np.where(a > thresh)
    if len(ys)==0: return im
    y0,y1,x0,x1 = max(0,ys.min()-pad), min(a.shape[0],ys.max()+1+pad), max(0,xs.min()-pad), min(a.shape[1],xs.max()+1+pad)
    return im.crop((x0,y0,x1,y1))

def save(im, sub, name):
    d = os.path.join(OUT, sub); os.makedirs(d, exist_ok=True)
    im.save(os.path.join(d, name)); print(sub+"/"+name, im.size)

meadow = Image.open(os.path.join(SRC,"Seamless Pixel-Art Meadow Terrain Strip-2.png"))
rock = Image.open(os.path.join(SRC,"Pixel-Art Mossy Rocky Cliff Tile-3.png"))
ledge = Image.open(os.path.join(SRC,"Lush Pixel-Art Cliffside Ledge-4.png"))
sheet = Image.open(os.path.join(SRC,"Himavanta Forest Asset Sheet-1.png")).convert("RGBA")

# Meadow surface: grass blades + soil rows (walk line at source ~y245)
m = key_black(meadow).crop((0,168,2172,440))
save(trim(m,8), "surfaces", "grass-surface.png")
# Rocky foundation body: full-width rock, top irregular grass bits trimmed by crop
r = key_black(rock).crop((0,96,2172,694))
save(r, "cliffs", "cliff-foundation.png")
# Tall ledge edge cap, tight-cropped silhouette
save(trim(key_black(ledge),14), "cliffs", "cliff-edge-tall.png")

def sheet_crop(name, box, sub):
    save(trim(sheet.crop(box), 40), sub, name)

# (x,y,w,h) from alpha components of the sheet
sheet_crop("cliff-body-01.png", (178,150,178+389,150+238), "cliffs")
sheet_crop("cliff-body-02.png", (581,149,581+366,149+235), "cliffs")
sheet_crop("cliff-body-03.png", (960,140,960+391,140+248), "cliffs")
sheet_crop("cliff-edge-left.png", (7,149,7+165,149+401), "cliffs")
sheet_crop("cliff-edge-right.png", (1358,149,1358+176,149+408), "cliffs")
sheet_crop("ancient-roots-01.png", (184,388,184+350,388+172), "roots")
sheet_crop("hanging-vines-01.png", (531,392,531+314,392+185), "vegetation")
sheet_crop("fern-01.png", (856,397,856+292,397+179), "vegetation")
sheet_crop("fern-02.png", (9,565,9+179,565+109), "vegetation")
sheet_crop("flowers-01.png", (204,563,204+194,563+102), "vegetation")
sheet_crop("flowers-02.png", (407,580,407+154,580+81), "vegetation")
sheet_crop("moss-rocks.png", (572,572,572+137,572+91), "vegetation")
sheet_crop("mushrooms.png", (721,568,721+214,568+96), "vegetation")
sheet_crop("tropical-plants.png", (954,563,954+251,563+92), "vegetation")
sheet_crop("fallen-log.png", (15,673,15+740,673+216), "structures")
sheet_crop("ancient-ruins.png", (766,658,766+767,658+222), "structures")
sheet_crop("ravine-mist.png", (8,886,8+1523,886+127), "atmosphere")
print("done")
