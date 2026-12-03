"""Atlas des blocs en haute définition (1.6) : tuiles 64×64 réalistes, façon « pack de textures » (la forme des
blocs ne change pas, seule la texture). Bruit fractal raccordable (tuiles sans couture), bois veiné, écorce,
cernes, planches, pierres, pavés (cellules de Voronoï), briques, ardoises, tuiles de toit, chaume, enduit,
colombages, dalles, parquet, tomettes…

Usage : python3 tools/style/atlas_hd.py   (écrit assets/textures/blocks_atlas.png et met à jour data/atlas.json)
"""

import json
from pathlib import Path

import numpy as np
from PIL import Image

T = 64
COLS = 8
ROOT = Path(__file__).resolve().parents[2]

# Tuiles existantes (même noms) puis nouvelles tuiles (1.6).
TILES = [
    "bedrock", "grass_top", "grass_side", "dirt", "fertile_soil", "sand", "clay", "stone",
    "iron_ore", "coal_ore", "snow", "snow_side", "water", "wood_top", "wood_side", "plank",
    "cobble", "cut_stone", "brick", "thatch_top", "thatch_side", "dirt_packed", "ice", "leaves",
    "gravel", "deep_stone", "beam", "road_stone", "field_wet", "gold_ore", "crenel", "rampart",
    "rampart_plain", "flue_top", "pillar", "straw", "glass", "stained",
    # 1.6 : nouveaux blocs de construction
    "plank_dark", "plank_light", "log_dark_side", "white_brick", "dark_brick", "stone_brick", "sandstone",
    "marble", "mossy_stone", "slate", "roof_tile", "shingle", "plaster", "half_timber", "half_timber_x",
    "wattle", "flagstone", "parquet", "terracotta", "stone_block_top",
]

rng = np.random.default_rng(16)


# --- bruit -----------------------------------------------------------------------------------------------
def value_noise(cells: int, seed: int) -> np.ndarray:
    """Bruit de valeur raccordable (la tuile se répète sans couture), interpolation douce."""
    g = np.random.default_rng(seed).random((cells, cells))
    x = np.linspace(0, cells, T, endpoint=False)
    i0 = np.floor(x).astype(int)
    f = x - i0
    f = f * f * (3 - 2 * f)
    i1 = (i0 + 1) % cells
    a = g[np.ix_(i0, i0)]
    b = g[np.ix_(i0, i1)]
    c = g[np.ix_(i1, i0)]
    d = g[np.ix_(i1, i1)]
    fy = f[:, None]
    fx = f[None, :]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def fbm(seed: int, octaves: int = 5, base: int = 4) -> np.ndarray:
    out = np.zeros((T, T))
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        cells = min(T, base * 2**o)
        out += amp * value_noise(cells, seed + o * 31)
        tot += amp
        amp *= 0.5
    return out / tot


def col(rgb, n, amp):
    """Couleur de base modulée par un bruit (0..1) : ± amp."""
    c = np.array(rgb, dtype=float)[None, None, :]
    return c * (1 + (n[..., None] - 0.5) * 2 * amp)


def mix(a, b, m):
    return a * (1 - m[..., None]) + b * m[..., None]


def bevel(mask_edges: np.ndarray, img: np.ndarray, light=1.18, dark=0.7) -> np.ndarray:
    """Relief : bord haut/gauche éclairé, bas/droite ombré (mask = id de pierre par pixel)."""
    up = np.roll(mask_edges, 1, 0) != mask_edges
    left = np.roll(mask_edges, 1, 1) != mask_edges
    down = np.roll(mask_edges, -1, 0) != mask_edges
    right = np.roll(mask_edges, -1, 1) != mask_edges
    img = img.copy()
    img[up | left] *= light
    img[down | right] *= dark
    return img


def voronoi(n: int, seed: int, jitter=1.0):
    """Cellules de Voronoï raccordables : (id de cellule, distance au bord approchée)."""
    g = np.random.default_rng(seed)
    pts = g.random((n, 2)) * T
    yy, xx = np.mgrid[0:T, 0:T]
    best = np.full((T, T), 1e9)
    second = np.full((T, T), 1e9)
    ids = np.zeros((T, T), dtype=int)
    for k, (px, py) in enumerate(pts):
        for ox in (-T, 0, T):
            for oy in (-T, 0, T):
                d = np.hypot(xx - px - ox, yy - py - oy)
                closer = d < best
                second = np.where(closer, best, np.minimum(second, d))
                ids = np.where(closer, k, ids)
                best = np.where(closer, d, best)
    return ids, second - best


# --- motifs ----------------------------------------------------------------------------------------------
def stone(rgb, seed, amp=0.22, cracks=True):
    n = fbm(seed, 6, 3)
    img = col(rgb, n, amp)
    if cracks:
        c = fbm(seed + 7, 4, 6)
        img[np.abs(c - 0.5) < 0.012] *= 0.65
    return img


def bricks(rgb, mortar, seed, bw=16, bh=8, var=0.16, offset=True):
    """Briques en appareil (rangées décalées), teinte par brique, joints, relief, salissures."""
    g = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:T, 0:T]
    row = yy // bh
    shift = np.where((row % 2 == 1) & offset, bw // 2, 0)
    colu = ((xx + shift) % T) // bw
    bid = row * 100 + colu
    tint = g.uniform(1 - var, 1 + var, size=(T // bh + 1, T // bw + 2, 1)) * g.uniform(0.97, 1.03, size=(T // bh + 1, T // bw + 2, 3))
    img = np.array(rgb, dtype=float)[None, None, :] * tint[row, colu]
    img *= 1 + (fbm(seed + 1, 5, 8)[..., None] - 0.5) * 0.35
    joint = ((yy % bh) == bh - 1) | (((xx + shift) % bw) == bw - 1)
    img = bevel(bid, img, 1.12, 0.78)
    m = col(mortar, fbm(seed + 3, 4, 8), 0.12)
    img[joint] = m[joint]
    return img


def planks(rgb, seed, n=4, vertical=False, var=0.12):
    """Planches : veinage ondulé, nœuds, teinte par planche, rainures sombres, clous."""
    g = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:T, 0:T].astype(float)
    a, b = (xx, yy) if vertical else (yy, xx)  # a : travers des planches, b : long
    w = T / n
    idx = (a // w).astype(int)
    warp = fbm(seed + 2, 4, 4) * 6
    grain = np.sin((a + warp + idx * 13) * 1.6 + np.sin(b / 9 + idx) * 1.2) * 0.5 + 0.5
    fine = fbm(seed + 5, 5, 16)
    tint = g.uniform(1 - var, 1 + var, size=(n + 1, 1)) * g.uniform(0.97, 1.03, size=(n + 1, 3))
    img = np.array(rgb, dtype=float)[None, None, :] * tint[idx]
    img *= (0.84 + grain[..., None] * 0.22) * (0.9 + fine[..., None] * 0.2)
    for _ in range(2):  # nœuds
        kx, ky = g.integers(0, T, 2)
        d = np.hypot(xx - kx, yy - ky)
        img[d < 2.6] *= 0.55
        img[(d >= 2.6) & (d < 4.5)] *= 0.8
    gap = (a % w) < 1.2
    img[gap] *= 0.45
    img[((a % w) > 1.2) & ((a % w) < 2.2)] *= 1.12
    for k in range(n):  # clous
        cx = int(k * w + w / 2)
        for cy in (6, T - 7):
            px, py = (cx, cy) if not vertical else (cy, cx)
            py, px = (cy, cx) if not vertical else (cx, cy)
            if vertical:
                img[cy - 1:cy + 1, cx - 1:cx + 1] = [70, 66, 64]
            else:
                img[cx - 1:cx + 1, cy - 1:cy + 1] = [70, 66, 64]
    return img


def bark(rgb, seed):
    yy, xx = np.mgrid[0:T, 0:T].astype(float)
    n = fbm(seed, 5, 4)
    furrow = np.abs(np.sin((xx + n * 14) * 0.55 + fbm(seed + 1, 3, 2) * 6))
    img = col(rgb, fbm(seed + 2, 6, 8), 0.25)
    img *= (0.62 + furrow[..., None] * 0.5)
    return img


def rings(rgb, core, seed):
    yy, xx = np.mgrid[0:T, 0:T].astype(float)
    d = np.hypot(xx - T / 2 + 0.5, yy - T / 2 + 0.5) + fbm(seed, 4, 4) * 4
    r = (np.sin(d * 1.3) * 0.5 + 0.5)
    img = col(core, fbm(seed + 3, 5, 8), 0.1) * (0.86 + r[..., None] * 0.18)
    bark_ring = d > T / 2 - 4
    img[bark_ring] = bark(rgb, seed + 4)[bark_ring]
    img[(d > T / 2 - 6) & ~bark_ring] *= 0.8
    return img


def cobble(rgb, mortar, seed, n=14):
    ids, edge = voronoi(n, seed)
    g = np.random.default_rng(seed)
    tint = g.uniform(0.8, 1.16, size=(n, 1)) * g.uniform(0.96, 1.04, size=(n, 3))
    img = np.array(rgb, dtype=float)[None, None, :] * tint[ids]
    img *= 0.85 + fbm(seed + 1, 5, 8)[..., None] * 0.3
    img *= np.clip(0.75 + edge[..., None] * 0.08, 0.75, 1.12)  # bombé
    m = col(mortar, fbm(seed + 2, 4, 8), 0.15)
    joint = edge < 1.6
    img[joint] = m[joint]
    return img


def ashlar(rgb, mortar, seed, rows=4, var=0.1):
    """Pierre taillée : grands blocs rectangulaires en appareil, ciselure, relief."""
    return bricks(rgb, mortar, seed, bw=32, bh=T // rows, var=var) * (0.92 + fbm(seed + 9, 5, 8)[..., None] * 0.16)


def roof_tiles(rgb, seed):
    """Tuiles canal : rangées d'arrondis qui se chevauchent, ombre sous chaque rangée."""
    yy, xx = np.mgrid[0:T, 0:T].astype(float)
    h = 11
    row = (yy // h).astype(int)
    shift = np.where(row % 2 == 1, 8, 0)
    u = ((xx + shift) % 16) / 16.0
    v = (yy % h) / h
    curve = np.sin(u * np.pi)
    g = np.random.default_rng(seed)
    tint = g.uniform(0.85, 1.12, size=(T // h + 2, 6, 1)) * g.uniform(0.97, 1.03, size=(T // h + 2, 6, 3))
    img = np.array(rgb, dtype=float)[None, None, :] * tint[row, (((xx + shift) % T) // 16).astype(int)]
    img *= (0.68 + curve[..., None] * 0.45) * (1.08 - v[..., None] * 0.32)
    img *= 0.9 + fbm(seed + 1, 5, 8)[..., None] * 0.2
    img[(yy % h) < 1.5] *= 0.55  # ombre de la rangée du dessus
    return img


def slate(rgb, seed):
    """Ardoises : rectangles fins décalés, bords taillés, reflets bleutés."""
    g = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:T, 0:T]
    h, w = 10, 13
    row = yy // h
    shift = np.where(row % 2 == 1, w // 2, 0)
    c = ((xx + shift) % T) // w
    tint = g.uniform(0.82, 1.15, size=(T // h + 2, T // w + 2, 1))
    img = np.array(rgb, dtype=float)[None, None, :] * tint[row, c]
    img *= 0.88 + fbm(seed + 1, 6, 16)[..., None] * 0.26
    img[(yy % h) < 2] *= 0.5
    img[((xx + shift) % w) == 0] *= 0.62
    img[(yy % h) == h - 1] *= 1.15
    return img


def shingle(rgb, seed):
    img = slate(rgb, seed) * 1.0
    yy, xx = np.mgrid[0:T, 0:T].astype(float)
    img *= 0.9 + (np.sin(xx * 1.7 + fbm(seed, 3, 4) * 5) * 0.5 + 0.5)[..., None] * 0.15
    return img


def straw(rgb, seed, vertical=True):
    """Chaume / paille : brins serrés et ombre entre les bottes."""
    g = np.random.default_rng(seed)
    img = np.zeros((T, T, 3)) + np.array(rgb, dtype=float)
    for _ in range(420):
        x, y = g.integers(0, T, 2)
        ln = g.integers(6, 16)
        c = np.array(rgb) * g.uniform(0.7, 1.25)
        for k in range(ln):
            if vertical:
                img[(y + k) % T, (x + (k // 5)) % T] = c
            else:
                img[(y + (k // 5)) % T, (x + k) % T] = c
    img *= 0.85 + fbm(seed + 1, 4, 4)[..., None] * 0.3
    if vertical:
        yy = np.arange(T)[:, None]
        img *= (0.75 + ((yy % 16) / 16.0) * 0.35)[..., None]
    return img


def plaster(rgb, seed):
    img = col(rgb, fbm(seed, 6, 4), 0.07)
    img *= 0.96 + fbm(seed + 2, 4, 16)[..., None] * 0.08
    s = fbm(seed + 4, 5, 6)
    img[s > 0.72] *= 0.9  # taches, usure
    return img


def timber_frame(seed, cross=False):
    """Colombages : enduit clair dans un cadre de poutres sombres (et croix de Saint-André)."""
    img = plaster((226, 216, 196), seed)
    wood = planks((92, 64, 42), seed + 3, n=2, vertical=True)
    yy, xx = np.mgrid[0:T, 0:T]
    frame = (xx < 7) | (xx > T - 8) | (yy < 7) | (yy > T - 8)
    if cross:
        frame |= (np.abs(xx - yy) < 4) | (np.abs(xx + yy - T) < 4)
    else:
        frame |= np.abs(yy - T // 2) < 4
    img[frame] = wood[frame]
    return img


def flagstone(rgb, mortar, seed):
    ids, edge = voronoi(6, seed)
    g = np.random.default_rng(seed)
    img = np.array(rgb, dtype=float)[None, None, :] * (g.uniform(0.86, 1.12, size=(6, 1)) * g.uniform(0.97, 1.03, size=(6, 3)))[ids]
    img *= 0.88 + fbm(seed + 1, 6, 8)[..., None] * 0.24
    m = col(mortar, fbm(seed + 2, 4, 8), 0.1)
    img[edge < 1.5] = m[edge < 1.5]
    return img


def parquet(rgb, seed):
    """Parquet à bâtons rompus : lames alternées horizontales et verticales."""
    a = planks(rgb, seed, n=4, vertical=False)
    b = planks(np.array(rgb) * 0.92, seed + 1, n=4, vertical=True)
    yy, xx = np.mgrid[0:T, 0:T]
    m = ((xx // 16) + (yy // 16)) % 2 == 0
    out = np.where(m[..., None], a, b)
    out[(xx % 16 == 0) | (yy % 16 == 0)] *= 0.55
    return out


def terracotta(rgb, seed):
    img = bricks(rgb, (120, 96, 80), seed, bw=16, bh=16, var=0.1, offset=False)
    return img


def ore(base_seed, specks, rgb_rock=(118, 116, 114)):
    img = stone(rgb_rock, base_seed)
    ids, edge = voronoi(34, base_seed + 1)
    g = np.random.default_rng(base_seed)
    pick = g.random(34) < 0.3
    m = pick[ids] & (edge > 2.5)
    s = col(specks, fbm(base_seed + 2, 4, 16), 0.25)
    img[m] = mix(img, s, np.full((T, T), 0.85))[m]
    return img


# --- tuiles ----------------------------------------------------------------------------------------------
def tile(name: str) -> np.ndarray:
    s = TILES.index(name) * 97 + 11
    if name == "bedrock":
        return stone((52, 50, 54), s, 0.35)
    if name == "grass_top":
        img = col((86, 132, 56), fbm(s, 6, 4), 0.22)
        blades = np.random.default_rng(s).random((T, T)) > 0.86
        img[blades] *= 1.22
        return img
    if name == "grass_side":
        img = tile("dirt")
        yy, xx = np.mgrid[0:T, 0:T]
        edge = 12 + (fbm(s, 3, 8)[0] * 10).astype(int)
        top = yy < edge[None, :]
        g = col((86, 132, 56), fbm(s + 1, 5, 8), 0.2)
        img[top] = g[top]
        img[(yy == edge[None, :])] *= 0.7
        return img
    if name == "dirt":
        img = col((116, 86, 60), fbm(s, 6, 4), 0.25)
        pebbles = np.random.default_rng(s).random((T, T)) > 0.97
        img[pebbles] = [140, 130, 120]
        return img
    if name == "dirt_packed":
        return col((104, 80, 58), fbm(s, 6, 6), 0.18) * (0.95 + fbm(s + 1, 3, 16)[..., None] * 0.1)
    if name == "fertile_soil":
        img = col((70, 52, 40), fbm(s, 6, 4), 0.25)
        yy = np.arange(T)[:, None]
        img *= (0.8 + (np.sin(yy * np.pi / 8) * 0.5 + 0.5) * 0.35)[..., None]
        return img
    if name == "field_wet":
        img = tile("fertile_soil") * 0.82
        return img
    if name == "sand":
        return col((210, 192, 148), fbm(s, 6, 8), 0.1) * (0.94 + np.random.default_rng(s).random((T, T, 1)) * 0.1)
    if name == "clay":
        img = col((160, 112, 92), fbm(s, 5, 4), 0.12)
        yy = np.arange(T)[:, None] + fbm(s + 1, 3, 4) * 6
        img *= (0.92 + (np.sin(yy * 0.6) * 0.5 + 0.5) * 0.1)[..., None]
        return img
    if name == "stone":
        return stone((128, 128, 126), s)
    if name == "deep_stone":
        return stone((84, 84, 90), s, 0.28)
    if name == "gravel":
        return cobble((128, 124, 120), (84, 80, 76), s, n=40)
    if name == "iron_ore":
        return ore(s, (196, 130, 96))
    if name == "coal_ore":
        return ore(s, (30, 30, 32))
    if name == "gold_ore":
        return ore(s, (236, 196, 72))
    if name in ("snow", "snow_side"):
        img = col((236, 240, 246), fbm(s, 5, 6), 0.05)
        if name == "snow_side":
            base = tile("dirt")
            yy, xx = np.mgrid[0:T, 0:T]
            edge = 14 + (fbm(s, 3, 8)[0] * 8).astype(int)
            low = yy >= edge[None, :]
            img[low] = base[low]
        return img
    if name == "water":
        img = col((54, 104, 136), fbm(s, 5, 4), 0.15)
        w = fbm(s + 1, 4, 8)
        img[np.abs(w - 0.55) < 0.02] *= 1.35
        return img
    if name == "ice":
        img = col((168, 204, 222), fbm(s, 5, 4), 0.08)
        c = fbm(s + 2, 4, 6)
        img[np.abs(c - 0.5) < 0.015] *= 1.25
        return img
    if name == "leaves":
        img = col((66, 108, 50), fbm(s, 6, 8), 0.3)
        holes = fbm(s + 3, 4, 16) > 0.68
        img[holes] *= 0.45
        return img
    if name == "wood_side":
        return bark((98, 72, 50), s)
    if name == "log_dark_side":
        return bark((66, 50, 40), s)
    if name == "wood_top":
        return rings((98, 72, 50), (190, 156, 112), s)
    if name == "plank":
        return planks((168, 126, 84), s)
    if name == "plank_dark":
        return planks((98, 68, 46), s)
    if name == "plank_light":
        return planks((214, 186, 140), s)
    if name == "beam":
        img = planks((112, 80, 52), s, n=2, vertical=True)
        return img
    if name == "cobble":
        return cobble((128, 126, 122), (92, 88, 82), s)
    if name == "road_stone":
        return cobble((138, 132, 124), (96, 90, 82), s, n=18) * 0.97
    if name in ("cut_stone", "stone_block_top"):
        return ashlar((176, 170, 160), (132, 126, 116), s)
    if name == "stone_brick":
        return bricks((150, 146, 140), (110, 104, 96), s, bw=16, bh=11, var=0.12)
    if name == "brick":
        return bricks((150, 78, 60), (196, 186, 170), s)
    if name == "white_brick":
        return bricks((226, 220, 206), (160, 154, 144), s, var=0.06)
    if name == "dark_brick":
        return bricks((88, 52, 46), (60, 56, 54), s)
    if name == "sandstone":
        img = ashlar((206, 180, 132), (176, 150, 108), s, rows=3, var=0.06)
        yy = np.arange(T)[:, None] + fbm(s + 3, 3, 4) * 3
        return img * (0.95 + (np.sin(yy * 0.9) * 0.5 + 0.5) * 0.08)[..., None]
    if name == "marble":
        img = col((232, 230, 226), fbm(s, 5, 4), 0.04)
        v = fbm(s + 1, 6, 3)
        img[np.abs(v - 0.5) < 0.02] = [150, 150, 158]
        img[np.abs(v - 0.62) < 0.01] = [176, 176, 184]
        return img
    if name == "mossy_stone":
        img = cobble((120, 120, 116), (84, 82, 76), s)
        moss = fbm(s + 5, 5, 4) > 0.55
        img[moss] = mix(img, col((78, 112, 52), fbm(s + 6, 4, 16), 0.25), np.full((T, T), 0.75))[moss]
        return img
    if name == "thatch_top":
        return straw((182, 156, 96), s, vertical=False)
    if name == "thatch_side":
        return straw((176, 150, 92), s, vertical=True)
    if name == "straw":
        return straw((206, 184, 118), s, vertical=False)
    if name == "slate":
        return slate((72, 78, 90), s)
    if name == "roof_tile":
        return roof_tiles((172, 84, 58), s)
    if name == "shingle":
        return shingle((126, 94, 66), s)
    if name == "plaster":
        return plaster((228, 220, 204), s)
    if name == "half_timber":
        return timber_frame(s)
    if name == "half_timber_x":
        return timber_frame(s, cross=True)
    if name == "wattle":
        img = plaster((176, 150, 116), s)
        yy, xx = np.mgrid[0:T, 0:T].astype(float)
        weave = np.sin(xx * 0.4) * np.sin(yy * 0.4 + (xx // 8) * np.pi)
        return img * (0.88 + (weave[..., None] * 0.5 + 0.5) * 0.18)
    if name == "flagstone":
        return flagstone((150, 146, 136), (100, 96, 88), s)
    if name == "parquet":
        return parquet((166, 116, 74), s)
    if name == "terracotta":
        return terracotta((178, 98, 66), s)
    if name == "crenel":
        img = ashlar((168, 164, 154), (126, 122, 114), s)
        img[: T // 2] *= 0.95
        return img
    if name == "rampart":
        img = ashlar((158, 152, 142), (118, 112, 104), s, rows=4)
        img[T // 2 - 2:T // 2 + 2, 26:38] = [40, 36, 34]  # meurtrière
        return img
    if name == "rampart_plain":
        return ashlar((158, 152, 142), (118, 112, 104), s, rows=4)
    if name == "pillar":
        img = ashlar((172, 166, 156), (130, 124, 116), s, rows=2)
        xx = np.arange(T)[None, :]
        return img * (0.8 + np.sin(xx / T * np.pi)[..., None] * 0.3)
    if name == "flue_top":
        img = bricks((140, 72, 56), (180, 170, 156), s)
        yy, xx = np.mgrid[0:T, 0:T]
        hole = (np.abs(xx - T / 2) < 14) & (np.abs(yy - T / 2) < 14)
        img[hole] = [24, 22, 22]
        return img
    if name == "glass":
        img = col((168, 206, 222), fbm(s, 3, 4), 0.06)
        yy, xx = np.mgrid[0:T, 0:T]
        img[np.abs(xx - yy - 10) < 3] *= 1.25
        img[(xx < 3) | (xx > T - 4) | (yy < 3) | (yy > T - 4)] = [70, 70, 74]
        img[(np.abs(xx - T // 2) < 1) | (np.abs(yy - T // 2) < 1)] = [60, 60, 64]
        return img
    if name == "stained":
        g = np.random.default_rng(s)
        ids, edge = voronoi(12, s)
        pal = np.array([[180, 40, 40], [40, 70, 170], [220, 180, 40], [40, 140, 70], [130, 50, 150]], dtype=float)
        img = pal[g.integers(0, 5, 12)][ids] * (0.9 + fbm(s + 1, 3, 8)[..., None] * 0.2)
        img[edge < 1.6] = [36, 34, 34]
        return img
    raise ValueError(name)


def main() -> None:
    rows = (len(TILES) + COLS - 1) // COLS
    atlas = np.zeros((rows * T, COLS * T, 3))
    layout = {}
    for i, name in enumerate(TILES):
        c, r = i % COLS, i // COLS
        atlas[r * T:(r + 1) * T, c * T:(c + 1) * T] = np.clip(tile(name), 0, 255)
        layout[name] = [c, r]
    Image.fromarray(atlas.astype(np.uint8)).save(ROOT / "assets/textures/blocks_atlas.png")
    p = ROOT / "data/atlas.json"
    d = json.loads(p.read_text())
    d["tile"] = T
    d["cols"] = COLS
    d["rows"] = rows
    d["tiles"] = layout
    d["_doc"] = (
        "Disposition de assets/textures/blocks_atlas.png (1.6 : généré par tools/style/atlas_hd.py, tuiles 64×64 "
        "réalistes ; ancien générateur pixel art 32×32 : tools/style/atlas.py)."
    )
    p.write_text(json.dumps(d, ensure_ascii=False, indent=2) + "\n")
    print("atlas", atlas.shape, len(TILES), "tuiles")


if __name__ == "__main__":
    main()
