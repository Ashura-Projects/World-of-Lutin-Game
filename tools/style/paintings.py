"""Tableaux des décorations murales (1.6) : petites toiles peintes 96×72 (paysage, portrait de lutin, navire,
château, nature morte), style peinture à l'huile simplifiée. Usage : python3 tools/style/paintings.py
"""

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H = 96, 72
OUT = Path(__file__).resolve().parents[2] / "assets/textures/paintings"
rng = np.random.default_rng(6)


def sky(d, top, bottom, h):
    for y in range(h):
        t = y / max(1, h - 1)
        c = tuple(int(top[i] * (1 - t) + bottom[i] * t) for i in range(3))
        d.line([(0, y), (W, y)], fill=c)


def brush(img):
    """Grain de peinture : bruit léger et flou doux."""
    a = np.asarray(img).astype(float)
    a *= 1 + (rng.random(a.shape[:2])[..., None] - 0.5) * 0.12
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).filter(ImageFilter.SMOOTH)


def landscape():
    img = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(img)
    sky(d, (120, 170, 220), (236, 214, 170), 40)
    d.ellipse([66, 10, 80, 24], fill=(250, 230, 150))
    d.polygon([(0, 44), (20, 26), (42, 40), (64, 22), (96, 42), (96, 72), (0, 72)], fill=(96, 120, 150))
    d.polygon([(0, 52), (30, 40), (60, 50), (96, 44), (96, 72), (0, 72)], fill=(90, 140, 70))
    d.rectangle([0, 60, W, H], fill=(70, 116, 56))
    for x in (12, 20, 74, 84):
        d.rectangle([x, 46, x + 2, 56], fill=(70, 50, 34))
        d.polygon([(x - 6, 50), (x + 1, 30), (x + 8, 50)], fill=(40, 90, 50))
    d.line([(40, 72), (50, 54), (58, 50)], fill=(180, 160, 120), width=4)
    return brush(img)


def portrait():
    img = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(img)
    sky(d, (70, 50, 40), (40, 30, 26), H)
    d.ellipse([28, 52, 68, 96], fill=(70, 90, 60))  # tunique
    d.ellipse([34, 22, 62, 52], fill=(80, 120, 176))  # visage bleu
    d.polygon([(30, 34), (20, 30), (32, 40)], fill=(80, 120, 176))  # oreilles
    d.polygon([(66, 34), (76, 30), (64, 40)], fill=(80, 120, 176))
    d.ellipse([40, 32, 46, 40], fill=(24, 22, 34))
    d.ellipse([51, 32, 57, 40], fill=(24, 22, 34))
    d.arc([42, 40, 54, 48], 20, 160, fill=(30, 26, 40), width=2)
    d.polygon([(32, 26), (64, 26), (52, 2), (46, 0)], fill=(140, 60, 46))  # chapeau pointu
    d.rectangle([30, 24, 66, 28], fill=(110, 46, 36))
    return brush(img)


def ship():
    img = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(img)
    sky(d, (150, 180, 210), (220, 210, 190), 44)
    d.rectangle([0, 44, W, H], fill=(50, 90, 120))
    for y in range(48, H, 5):
        d.arc([rng.integers(0, 80), y, rng.integers(10, 96) + 10, y + 4], 180, 360, fill=(200, 220, 230))
    d.polygon([(26, 46), (72, 46), (64, 56), (32, 56)], fill=(90, 60, 40))  # coque
    d.line([(48, 46), (48, 12)], fill=(70, 50, 34), width=2)
    d.polygon([(36, 16), (60, 16), (58, 40), (38, 40)], fill=(236, 228, 210))  # voile
    d.polygon([(48, 10), (56, 13), (48, 16)], fill=(180, 40, 40))  # fanion
    return brush(img)


def castle():
    img = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(img)
    sky(d, (230, 150, 110), (120, 90, 140), 50)
    d.polygon([(0, 58), (96, 50), (96, 72), (0, 72)], fill=(60, 80, 50))
    d.rectangle([28, 30, 68, 56], fill=(150, 146, 140))
    for x in (22, 64):
        d.rectangle([x, 18, x + 10, 56], fill=(140, 136, 130))
        d.polygon([(x - 2, 18), (x + 5, 6), (x + 12, 18)], fill=(80, 60, 90))
    for x in range(28, 68, 6):
        d.rectangle([x, 26, x + 3, 30], fill=(150, 146, 140))
    d.rectangle([44, 44, 52, 56], fill=(50, 40, 34))
    d.rectangle([46, 34, 49, 38], fill=(250, 210, 120))
    return brush(img)


def still_life():
    img = Image.new("RGB", (W, H))
    d = ImageDraw.Draw(img)
    sky(d, (60, 46, 36), (30, 24, 20), H)
    d.rectangle([0, 50, W, H], fill=(110, 70, 44))
    d.ellipse([20, 34, 44, 56], fill=(170, 40, 40))  # pomme
    d.ellipse([40, 38, 58, 54], fill=(220, 180, 60))  # poire
    d.polygon([(62, 54), (66, 20), (74, 20), (78, 54)], fill=(60, 100, 90))  # bouteille
    d.ellipse([10, 46, 90, 58], outline=(200, 190, 170), width=2)
    for i in range(6):
        d.ellipse([28 + i * 4, 28 - (i % 2) * 3, 34 + i * 4, 34 - (i % 2) * 3], fill=(90, 40, 110))  # raisin
    return brush(img)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, f in [("landscape", landscape), ("portrait", portrait), ("ship", ship), ("castle", castle),
                    ("still_life", still_life)]:
        f().save(OUT / f"{name}.png")
    print("tableaux écrits dans", OUT)


if __name__ == "__main__":
    main()
