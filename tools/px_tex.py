"""Döşenebilir piksel dokular üretir (assets/px/tex_*.png). 1 piksel = 2 dünya birimi."""
import random
from PIL import Image

OUT = "assets/px/"


def hexc(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c)


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def wallpaper(name, base, stripe, motif, w=24, h=24):
    """Dikey çizgili duvar kağıdı, çizgi aralarında küçük motif."""
    im = Image.new("RGB", (w, h), base)
    px = im.load()
    r = random.Random(name)
    for y in range(h):
        for x in range(w):
            c = base
            if x in (0, 1):
                c = stripe
            elif x == 2:
                c = mix(base, stripe, 0.5)
            elif x == 12:
                c = mix(base, stripe, 0.35)
            if r.random() < 0.05:
                c = shade(c, 0.97)
            px[x, y] = c
    # küçük baklava motifi
    for dx, dy in ((7, 5), (6, 6), (8, 6), (7, 7), (17, 17), (16, 18), (18, 18), (17, 19)):
        px[dx, dy] = motif
    im.convert("RGBA").save(OUT + "tex_%s.png" % name)


def wainscot(name, base, w=56, h=89):
    """Lambri: çerçeveli paneller, üstte pervaz, altta süpürgelik."""
    im = Image.new("RGB", (w, h), base)
    px = im.load()
    hi, lo, dk = shade(base, 1.06), shade(base, 0.86), shade(base, 0.72)
    for x in range(w):
        # üst pervaz (sandalye bandı)
        px[x, 0] = dk
        px[x, 1] = hi
        px[x, 2] = hi
        px[x, 3] = base
        px[x, 4] = lo
        px[x, 5] = dk
    # panel çerçevesi
    x0, x1, y0, y1 = 6, w - 6, 12, h - 16
    for x in range(x0, x1):
        px[x, y0] = lo
        px[x, y0 + 1] = dk
        px[x, y1] = hi
        px[x, y1 - 1] = hi
    for y in range(y0, y1 + 1):
        px[x0, y] = lo
        px[x0 + 1, y] = dk
        px[x1 - 1, y] = hi
        px[x1 - 2, y] = hi
    for y in range(y0 + 2, y1 - 1):
        for x in range(x0 + 2, x1 - 2):
            px[x, y] = shade(base, 0.96)
    im.convert("RGBA").save(OUT + "tex_%s.png" % name)


def baseboard(name, wood, w=32, h=12):
    im = Image.new("RGB", (w, h), wood)
    px = im.load()
    for x in range(w):
        px[x, 0] = shade(wood, 0.6)
        px[x, 1] = shade(wood, 1.25)
        px[x, 2] = shade(wood, 1.12)
        px[x, h - 2] = shade(wood, 0.8)
        px[x, h - 1] = shade(wood, 0.55)
    im.convert("RGBA").save(OUT + "tex_%s.png" % name)


def planks(name, wood, w=240, rows=(6, 7, 8, 9, 10, 12, 13, 15)):
    """Perspektifli parke: uzak sıralar ince, yakınlar kalın; derzler kaydırmalı."""
    h = sum(rows)
    im = Image.new("RGB", (w, h), wood)
    px = im.load()
    r = random.Random(name)
    y = 0
    for i, rh in enumerate(rows):
        bw = (40, 48, 60, 80)[min(3, i // 2)]
        off = r.randrange(bw)
        x = off
        while x < w + off:
            k = r.uniform(0.88, 1.1)
            col = shade(wood, k * (0.9 + 0.1 * i / len(rows)))
            for yy in range(y, y + rh):
                for xx in range(x, x + bw):
                    c = col
                    if yy == y:
                        c = shade(col, 0.68)
                    elif yy == y + 1:
                        c = shade(col, 1.08)
                    elif r.random() < 0.06:
                        c = shade(col, 0.94)
                    px[xx % w, yy] = c
            # damar çizgisi
            gy = y + 2 + r.randrange(max(1, rh - 3))
            for xx in range(x + 3, x + bw - 4):
                if r.random() < 0.7:
                    px[xx % w, gy] = shade(px[xx % w, gy], 0.93)
            for yy in range(y + 1, y + rh):
                px[x % w, yy] = shade(col, 0.6)
            x += bw
        y += rh
    im.convert("RGBA").save(OUT + "tex_%s.png" % name)


if __name__ == "__main__":
    wallpaper("duvar_yatak", hexc("c3cadb"), hexc("aab3c9"), hexc("b4bdd1"))
    wainscot("lambri_yatak", hexc("e4d9c6"))
    baseboard("supurge_yatak", hexc("8a5a3b"))
    planks("parke", hexc("b07a52"))


# ---------------------------------------------------------------- 9 dilim (blok/platform) dokuları
# Kenarlar 4 piksel; orta kısım döşenir. Godot tarafı: geo.gd _nine().

INK = (36, 26, 34)


def nine_wood(name, wood, w=24, h=24):
    """Ahşap dolap/kasa: koyu kontur, eğimli çerçeve, içte yatay tahtalar."""
    im = Image.new("RGBA", (w, h), wood + (255,))
    px = im.load()
    r = random.Random(name)
    for y in range(h):
        for x in range(w):
            c = wood
            if 4 <= x < w - 4 and 4 <= y < h - 4:
                row = (y - 4) % 8
                c = shade(wood, 0.9 if row == 0 else (1.04 if row == 1 else 0.97))
                if r.random() < 0.08:
                    c = shade(c, 0.95)
            else:
                c = wood
                if y in (1, 2) or x in (1, 2):
                    c = shade(wood, 1.15)
                if y in (h - 2, h - 3) or x in (w - 2, w - 3):
                    c = shade(wood, 0.78)
                if (x == 3 or y == 3) and 3 <= x < w - 3 and 3 <= y < h - 3:
                    c = shade(wood, 0.7)
                if (x == w - 4 or y == h - 4) and 3 <= x < w - 3 and 3 <= y < h - 3:
                    c = shade(wood, 1.1)
            if x == 0 or y == 0 or x == w - 1 or y == h - 1:
                c = INK
            px[x, y] = c + (255,)
    im.save(OUT + "nine_%s.png" % name)


def nine_shelf(name, wood, w=24, h=7):
    """Duvar rafı: üstte açık kenar, altta gölge."""
    im = Image.new("RGBA", (w, h), wood + (255,))
    px = im.load()
    for y in range(h):
        for x in range(w):
            c = wood
            if y == 1:
                c = shade(wood, 1.25)
            elif y == 2:
                c = shade(wood, 1.1)
            elif y == h - 2:
                c = shade(wood, 0.75)
            if x == 0 or y == 0 or x == w - 1 or y == h - 1:
                c = INK
            elif x == 1:
                c = shade(c, 1.1)
            elif x == w - 2:
                c = shade(c, 0.8)
            px[x, y] = c + (255,)
    im.save(OUT + "nine_%s.png" % name)


def nine_mattress(name, cloth, w=24, h=16):
    """Zıplatan şilte: dikişli, yumuşak kenar, altta ahşap kasa."""
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = im.load()
    wood = (138, 90, 59)
    for y in range(h):
        for x in range(w):
            if y < 9:
                c = cloth
                if y == 1:
                    c = shade(cloth, 1.08)
                if y == 7:
                    c = shade(cloth, 0.82)
                if y == 4 and x % 4 == 2:
                    c = shade(cloth, 0.86)
                if y in (0, 8) or x in (0, w - 1):
                    c = INK
                if (x, y) in ((0, 0), (w - 1, 0), (0, 8), (w - 1, 8)):
                    continue
            else:
                c = shade(wood, 1.12) if y == 9 else (shade(wood, 0.75) if y == h - 2 else wood)
                if y == h - 1 or x in (0, w - 1):
                    c = INK
            px[x, y] = c + (255,)
    im.save(OUT + "nine_%s.png" % name)


if __name__ == "__main__":
    nine_wood("wood", hexc("a0694a"))
    nine_shelf("shelf", hexc("9b6b43"))
    nine_mattress("bed", hexc("e8e0f0"))
    nine_shelf("pillow", hexc("ffffff"), 12, 7)
