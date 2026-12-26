"""Procedural tileable textures for Onslaught models.

Every material returns a tileable RGB tile (size x size, uint8).
Tiles are packed into one atlas per model (see build_assets.py).
"""
import zlib
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter


# ---------------------------------------------------------------- noise utils
def _fade(t):
    return t * t * (3.0 - 2.0 * t)


def vnoise(rng, size, cells):
    """Periodic (tileable) value noise in [0, 1]."""
    g = rng.random((cells, cells))
    t = np.arange(size) * cells / size
    i0 = np.floor(t).astype(int) % cells
    i1 = (i0 + 1) % cells
    f = _fade(t - np.floor(t))
    fy = f[:, None]
    fx = f[None, :]
    g00 = g[np.ix_(i0, i0)]
    g01 = g[np.ix_(i0, i1)]
    g10 = g[np.ix_(i1, i0)]
    g11 = g[np.ix_(i1, i1)]
    top = g00 * (1 - fx) + g01 * fx
    bot = g10 * (1 - fx) + g11 * fx
    return top * (1 - fy) + bot * fy


def fbm(rng, size, cells=4, octaves=4, gain=0.5):
    out = np.zeros((size, size), dtype=np.float32)
    amp = 1.0
    tot = 0.0
    c = cells
    for _ in range(octaves):
        out += amp * vnoise(rng, size, c)
        tot += amp
        amp *= gain
        c *= 2
    return out / tot


def base(size, c):
    return np.full((size, size, 3), c, dtype=np.float32)


def mul_tex(img, t, strength=1.0, center=1.0):
    """Multiply image by noise texture t (0..1) around center."""
    f = center + (t - 0.5) * 2.0 * strength
    return img * f[..., None]


# ------------------------------------------------------------------ materials
# name -> (base color, generator kind, params)
# Generators are implemented in make_tile below.

def painted_metal(rng, size, col, wear=0.22, chips=0.0, streak=0.0):
    img = base(size, col)
    n = fbm(rng, size, 4, 4)
    img = mul_tex(img, n, 0.22)
    fine = fbm(rng, size, 16, 3)
    img = mul_tex(img, fine, 0.14)
    # worn bright edges / scratches
    scr = fbm(rng, size, 8, 3)
    if wear > 0:
        mask = scr > (1.0 - wear)
        img[mask] = img[mask] * 0.45 + np.array([150, 150, 152], dtype=np.float32) * 0.55
    if streak > 0:
        # horizontal brushed streaks
        s = fbm(rng, size, 32, 2)
        s = (s + np.roll(s, 1, axis=1) + np.roll(s, 2, axis=1)) / 3.0
        rows = np.repeat(s[:1, :], size, axis=0)
        rows = np.repeat(rows[0:1, :], size, axis=0) if rows.shape[0] == 1 else rows
        img = img * (1.0 + (rows - 0.5) * streak)[..., None]
    if chips > 0:
        cn = fbm(rng, size, 12, 3)
        m = cn > (1.0 - chips)
        img[m] = np.array([52, 46, 40], dtype=np.float32)
    return img


def steel(rng, size, col, bright, streak=0.5, scratch=0.02):
    img = base(size, col)
    n = fbm(rng, size, 4, 3)
    img = mul_tex(img, n, 0.18)
    # brushed: noise stretched horizontally
    s = fbm(rng, size, 24, 2)
    s = (s + np.roll(s, 1, axis=0) + np.roll(s, 2, axis=0)) / 3.0
    img = img * (1.0 + (s - 0.5) * streak)[..., None]
    # scratches
    ns = rng.random((size, size))
    scr = (ns > (1.0 - scratch)).astype(np.float32)
    scr = scr * ((fbm(rng, size, 6, 2) > 0.45).astype(np.float32))
    img = img * (1 - 0.35 * scr[..., None]) + np.array(bright, dtype=np.float32) * 0.35 * scr[..., None]
    return img


def wood(rng, size, c_dark, c_mid, c_light, along_x=True):
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    warp = (fbm(rng, size, 3, 3) - 0.5) * size * 0.55
    coord = yy if along_x else xx
    rings = np.sin((coord + warp) * (2 * np.pi * 6 / size))
    rings = rings * 0.5 + 0.5
    detail = fbm(rng, size, 16, 3)
    t = np.clip(rings * 0.65 + detail * 0.35, 0, 1)
    cd, cm, cl = (np.array(c, dtype=np.float32) for c in (c_dark, c_mid, c_light))
    img = np.where((t < 0.5)[..., None], cd + (cm - cd) * (t * 2)[..., None],
                   cm + (cl - cm) * ((t - 0.5) * 2)[..., None])
    pores = (fbm(rng, size, 40, 2) > 0.72).astype(np.float32)
    img = img * (1 - 0.18 * pores[..., None])
    return img


def camo(rng, size, c_base, c_dark, c_light, c_mid, scale=2):
    img = base(size, c_base)
    n1 = fbm(rng, size, scale, 4)
    n2 = fbm(rng, size, scale * 2, 3)
    n3 = fbm(rng, size, 3, 3)
    img[n1 < 0.44] = c_dark
    img[(n2 > 0.55) & (n1 >= 0.40)] = c_mid
    img[(n3 > 0.62) & (n1 > 0.48)] = c_light
    img = mul_tex(img, fbm(rng, size, 16, 3), 0.12)
    return img


def weave(rng, size, col, period=8, strength=0.22):
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    w = 0.5 + 0.5 * np.sin(2 * np.pi * xx / period) * np.sin(2 * np.pi * yy / period)
    img = base(size, col)
    img = mul_tex(img, w, strength)
    img = mul_tex(img, fbm(rng, size, 8, 3), 0.16)
    return img


def stipple(rng, size, col, strength=0.16, cells=32):
    img = base(size, col)
    img = mul_tex(img, fbm(rng, size, cells, 2), strength)
    img = mul_tex(img, fbm(rng, size, 4, 3), 0.12)
    return img


def leather(rng, size, col, scuff=None):
    img = base(size, col)
    img = mul_tex(img, fbm(rng, size, 20, 3), 0.24)
    img = mul_tex(img, fbm(rng, size, 5, 3), 0.2)
    if scuff is not None:
        m = fbm(rng, size, 8, 3) > 0.72
        img[m] = img[m] * 0.55 + np.array(scuff, dtype=np.float32) * 0.45
    return img


def canvas(rng, size, col, period=6, strength=0.28):
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    w = 0.5 + 0.5 * np.sin(2 * np.pi * xx / period) * np.sin(2 * np.pi * yy / period)
    img = base(size, col)
    img = mul_tex(img, w, strength)
    img = mul_tex(img, fbm(rng, size, 8, 3), 0.22)
    img = mul_tex(img, fbm(rng, size, 32, 2), 0.10)
    return img


def cordura_molle(rng, size, col):
    """Dark cordura with horizontal MOLLE webbing rows."""
    img = weave(rng, size, col, period=4, strength=0.18)
    yy, xx = np.mgrid[0:size, 0:size]
    row = (yy // 16) % 2
    strap = (yy % 16) < 3
    img = img * np.where(strap, 0.72, 1.0)[..., None]
    stitch = ((xx % 16) == 0) & (yy % 16 < 9)
    img = np.where(((row == 1) & stitch)[..., None], img * 0.8, img)
    img = mul_tex(img, fbm(rng, size, 5, 3), 0.15)
    return img


def brass(rng, size):
    col = (184, 146, 76)
    img = base(size, col)
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    sheen = 0.5 + 0.5 * np.sin((xx + yy * 0.3) * (2 * np.pi * 2 / size))
    img = mul_tex(img, sheen, 0.35)
    img = mul_tex(img, fbm(rng, size, 20, 2), 0.16)
    img = mul_tex(img, fbm(rng, size, 4, 2), 0.14)
    return img


def glass(rng, size):
    img = base(size, (26, 54, 56))
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    # diagonal reflections
    band = np.sin((xx + yy) * (2 * np.pi * 2 / size) + 0.6)
    band2 = np.sin((xx - yy * 0.5) * (2 * np.pi * 3 / size))
    refl = np.clip(band * 0.5 + band2 * 0.3, 0, 1)
    img = img + np.array([90, 160, 170], dtype=np.float32) * (refl ** 3)[..., None] * 0.8
    img = img + np.array([200, 235, 235], dtype=np.float32) * (np.clip(refl - 0.85, 0, 1) * 4)[..., None]
    img = mul_tex(img, fbm(rng, size, 4, 2), 0.1)
    return img


def ribbed_metal(rng, size, col):
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    bands = 0.5 + 0.5 * np.sin(yy * (2 * np.pi * 8 / size))
    img = base(size, col)
    img = mul_tex(img, bands, 0.3)
    img = mul_tex(img, fbm(rng, size, 5, 3), 0.16)
    img = mul_tex(img, fbm(rng, size, 20, 2), 0.1)
    return img


def brick_pattern(rng, size, bw=32, bh=16):
    c_brick = np.array([146, 76, 56], dtype=np.float32)
    c_mortar = np.array([172, 164, 150], dtype=np.float32)
    yy, xx = np.mgrid[0:size, 0:size]
    rows = size // bh
    row = yy // bh
    off = (row % 2) * (bw // 2)
    xs = (xx + off) % size
    col_i = xs // bw
    mortar = ((yy % bh) < 2) | ((xs % bw) < 2)
    # per brick variation
    bid = (row % rows) * (size // bw) + (col_i % (size // bw))
    jit = rng.random((size // bh) * (size // bw))
    shade = 0.82 + 0.36 * jit[bid % len(jit)]
    img = np.zeros((size, size, 3), dtype=np.float32)
    img[...] = c_brick * shade[..., None]
    img[mortar] = c_mortar
    img = mul_tex(img, fbm(rng, size, 6, 4), 0.24)
    img = mul_tex(img, fbm(rng, size, 24, 2), 0.12)
    return img


def planks(rng, size, col, plank_h=21):
    img = base(size, col)
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    grain = fbm(rng, size, 28, 2)
    grain = (grain + np.roll(grain, 1, axis=1) + np.roll(grain, 2, axis=1)) / 3.0
    img = mul_tex(img, grain, 0.3)
    img = mul_tex(img, fbm(rng, size, 4, 3), 0.26)
    gap = (yy % plank_h) < 2
    img[gap] = img[gap] * 0.32
    edge = ((yy % plank_h) == 2) | ((yy % plank_h) == plank_h - 1)
    img[edge] = img[edge] * 1.18
    # plank offset seams
    per_row = size // (plank_h)
    offs = rng.integers(0, size, per_row)
    row = (yy // plank_h).astype(int) % per_row
    seam = ((xx - offs[row]) % size) < 2
    img[seam & ~gap] = img[seam & ~gap] * 0.4
    return img


def rust_metal(rng, size, col=(128, 76, 46)):
    img = base(size, col)
    n = fbm(rng, size, 3, 4)
    n2 = fbm(rng, size, 8, 3)
    dark = np.array([74, 44, 30], dtype=np.float32)
    orange = np.array([168, 96, 44], dtype=np.float32)
    blue = np.array([86, 88, 90], dtype=np.float32)
    img = np.where((n < 0.42)[..., None], img * 0.5 + dark * 0.5, img)
    img = np.where(((n2 > 0.62) & (n >= 0.42))[..., None], img * 0.4 + orange * 0.6, img)
    img = np.where((n > 0.72)[..., None], img * 0.6 + blue * 0.4, img)
    img = mul_tex(img, fbm(rng, size, 24, 2), 0.18)
    return img


def sand_tex(rng, size):
    img = base(size, (176, 156, 120))
    img = mul_tex(img, fbm(rng, size, 3, 4), 0.22)
    img = mul_tex(img, fbm(rng, size, 12, 3), 0.16)
    img = mul_tex(img, fbm(rng, size, 40, 2), 0.14)
    # pebbles
    peb = rng.random((size, size)) > 0.985
    img[peb] = img[peb] * 0.55 + np.array([120, 106, 84], dtype=np.float32) * 0.45
    return img


def plaster_tex(rng, size):
    img = base(size, (198, 174, 134))
    n = fbm(rng, size, 3, 4)
    img = mul_tex(img, n, 0.2)
    # peeled patches showing brick / darker plaster
    patch = fbm(rng, size, 4, 3) > 0.66
    dark = np.array([156, 124, 92], dtype=np.float32)
    img = np.where(patch[..., None], img * 0.55 + dark * 0.45, img)
    img = mul_tex(img, fbm(rng, size, 32, 2), 0.12)
    return img


def concrete_tex(rng, size, col=(152, 148, 138)):
    img = base(size, col)
    img = mul_tex(img, fbm(rng, size, 3, 4), 0.2)
    img = mul_tex(img, fbm(rng, size, 28, 2), 0.14)
    # stains
    st = fbm(rng, size, 5, 3) > 0.68
    img[st] = img[st] * 0.82
    # pores
    pores = rng.random((size, size)) > 0.99
    img[pores] = img[pores] * 0.7
    return img


def asphalt_tex(rng, size):
    img = base(size, (66, 66, 68))
    img = mul_tex(img, fbm(rng, size, 4, 4), 0.28)
    agg = rng.random((size, size))
    img = img + (agg > 0.94)[..., None] * 26.0
    img = mul_tex(img, fbm(rng, size, 32, 2), 0.26)
    return img


def painted_ground(rng, size, col):
    img = base(size, col)
    img = mul_tex(img, fbm(rng, size, 6, 3), 0.18)
    # worn paint: sand/concrete showing through
    wear = fbm(rng, size, 5, 3) > 0.62
    img = np.where(wear[..., None], img * 0.35 + np.array([150, 144, 130], dtype=np.float32) * 0.65, img)
    img = mul_tex(img, fbm(rng, size, 24, 2), 0.14)
    return img


def sandbag_tex(rng, size):
    img = canvas(rng, size, (152, 136, 100), period=5, strength=0.3)
    return img


def bundle_straps(rng, size):
    img = weave(rng, size, (150, 128, 94), period=6, strength=0.25)
    yy, xx = np.mgrid[0:size, 0:size]
    strap = ((xx // 32) % 2 == 0) & ((xx % 32) < 10)
    img = np.where(strap[..., None], img * 0.62 + np.array([72, 66, 48], dtype=np.float32) * 0.38, img)
    stitch = ((yy % 6) < 2) & ((xx % 32) >= 10) & ((xx % 32) < 12)
    img = np.where(stitch[..., None], img * 0.72, img)
    return img


def make_tile(name, size=128):
    rng = np.random.default_rng(zlib.crc32(name.encode("utf-8")))
    if name == "steel_dark":
        img = steel(rng, size, (56, 60, 66), (150, 154, 160), streak=0.45, scratch=0.02)
    elif name == "steel_parkerized":
        img = painted_metal(rng, size, (78, 76, 68), wear=0.16, streak=0.2)
    elif name == "steel_light":
        img = steel(rng, size, (156, 158, 162), (220, 222, 226), streak=0.35, scratch=0.03)
    elif name == "polymer_black":
        img = stipple(rng, size, (30, 31, 33), strength=0.22, cells=36)
    elif name == "polymer_od":
        img = stipple(rng, size, (78, 84, 56), strength=0.22, cells=32)
    elif name == "wood_walnut":
        img = wood(rng, size, (74, 44, 24), (116, 72, 40), (148, 100, 58))
    elif name == "wood_crate":
        img = planks(rng, size, (140, 106, 64), plank_h=21)
    elif name == "rubber_black":
        img = stipple(rng, size, (26, 26, 27), strength=0.2, cells=40)
    elif name == "leather_brown":
        img = leather(rng, size, (92, 58, 34), scuff=(140, 100, 62))
    elif name == "glass_lens":
        img = glass(rng, size)
    elif name == "brass":
        img = brass(rng, size)
    elif name == "grenade_olive":
        img = painted_metal(rng, size, (84, 92, 58), wear=0.2, chips=0.03)
    elif name == "filter_metal":
        img = ribbed_metal(rng, size, (96, 98, 84))
    elif name == "medkit_tan":
        img = bundle_straps(rng, size)
    elif name == "medkit_red":
        img = weave(rng, size, (178, 38, 36), period=5, strength=0.2)
    elif name == "gear_dark":
        img = weave(rng, size, (42, 43, 38), period=5, strength=0.26)
    elif name == "pouch_tan":
        img = canvas(rng, size, (130, 114, 84))
    elif name == "vest_dark":
        img = cordura_molle(rng, size, (50, 52, 44))
    elif name == "vest_olive":
        img = cordura_molle(rng, size, (90, 94, 66))
    elif name == "glove_black":
        img = stipple(rng, size, (38, 38, 40), strength=0.2, cells=24)
    elif name == "boot_black":
        img = leather(rng, size, (32, 30, 28), scuff=(88, 80, 72))
    elif name == "mask_rubber":
        img = stipple(rng, size, (56, 60, 52), strength=0.26, cells=14)
    elif name == "cloth_red":
        img = camo(rng, size, (124, 48, 38), (82, 30, 26), (156, 70, 48), (100, 64, 42))
    elif name == "cloth_blue":
        img = camo(rng, size, (46, 66, 116), (28, 40, 82), (78, 100, 150), (62, 74, 92))
    elif name == "helmet_red":
        img = camo(rng, size, (130, 44, 36), (88, 30, 26), (158, 74, 52), (104, 62, 42), scale=3)
    elif name == "helmet_blue":
        img = camo(rng, size, (44, 62, 118), (28, 40, 82), (74, 96, 148), (60, 72, 92), scale=3)
    elif name == "ammo_olive":
        img = painted_metal(rng, size, (80, 88, 56), wear=0.22, chips=0.02)
    elif name == "ammo_yellow":
        img = painted_metal(rng, size, (204, 168, 44), wear=0.18)
        draw = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8))
        d = ImageDraw.Draw(draw)
        try:
            font = ImageFont.load_default(size=int(size * 0.42))
        except Exception:
            font = ImageFont.load_default()
        d.text((size * 0.08, size * 0.22), "5.56", fill=(34, 34, 28), font=font)
        img = np.array(draw, dtype=np.float32)
    elif name == "sand":
        img = sand_tex(rng, size)
    elif name == "sandbag":
        img = sandbag_tex(rng, size)
    elif name == "asphalt":
        img = asphalt_tex(rng, size)
    elif name == "concrete":
        img = concrete_tex(rng, size, (152, 148, 138))
    elif name == "concrete_dark":
        img = concrete_tex(rng, size, (104, 102, 96))
    elif name == "plaster_sand":
        img = plaster_tex(rng, size)
    elif name == "brick":
        img = brick_pattern(rng, size)
    elif name == "metal_rust":
        img = rust_metal(rng, size)
    elif name == "metal_olive":
        img = painted_metal(rng, size, (90, 98, 64), wear=0.2, chips=0.05, streak=0.3)
    elif name == "paint_red":
        img = painted_ground(rng, size, (172, 50, 42))
    elif name == "paint_blue":
        img = painted_ground(rng, size, (50, 86, 162))
    else:
        raise KeyError("Unknown material: " + name)
    return np.clip(img, 0, 255).astype(np.uint8)


# World size (meters) of one texture tile for each material (UV scale).
TILE_M = {
    "steel_dark": 0.22, "steel_parkerized": 0.22, "steel_light": 0.2,
    "polymer_black": 0.18, "polymer_od": 0.18, "wood_walnut": 0.25,
    "wood_crate": 1.0, "rubber_black": 0.15, "leather_brown": 0.15,
    "glass_lens": 0.12, "brass": 0.12, "grenade_olive": 0.18,
    "filter_metal": 0.18, "medkit_tan": 0.3, "medkit_red": 0.2,
    "gear_dark": 0.15, "pouch_tan": 0.25, "vest_dark": 0.3,
    "vest_olive": 0.3, "glove_black": 0.15, "boot_black": 0.2,
    "mask_rubber": 0.2, "cloth_red": 0.6, "cloth_blue": 0.6,
    "helmet_red": 0.4, "helmet_blue": 0.4, "ammo_olive": 0.25,
    "ammo_yellow": 0.2, "sand": 4.0, "sandbag": 0.8, "asphalt": 5.0,
    "concrete": 3.0, "concrete_dark": 3.0, "plaster_sand": 3.0, "brick": 2.0,
    "metal_rust": 2.0, "metal_olive": 2.0, "paint_red": 1.5, "paint_blue": 1.5,
}

_TILE_CACHE = {}


def TILE_M_RESOLVED(name):
    return TILE_M.get(name, 0.3)


def get_tile(name, size=128):
    key = (name, size)
    if key not in _TILE_CACHE:
        _TILE_CACHE[key] = make_tile(name, size)
    return _TILE_CACHE[key]


def build_atlas(names, tile=128, cols=4):
    """Pack material tiles into an RGBA-free RGB atlas. Returns (PIL image, rows)."""
    rows = max(1, (len(names) + cols - 1) // cols)
    atlas = np.zeros((rows * tile, cols * tile, 3), dtype=np.uint8)
    for i, name in enumerate(names):
        col, row = i % cols, i // cols
        atlas[row * tile:(row + 1) * tile, col * tile:(col + 1) * tile] = get_tile(name, tile)
    return Image.fromarray(atlas, "RGB"), rows


if __name__ == "__main__":
    import sys
    names = sys.argv[1:] or sorted(TILE_M.keys())
    for n in names:
        t = get_tile(n)
        Image.fromarray(t).resize((256, 256), Image.NEAREST).save(f"tile_{n}.png")
    print("ok", len(names))
