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


def stucco(name, base, w=32, h=32):
    """Sıvalı duvar dokusu: hafif pütürlü, sıcak ton."""
    im = Image.new("RGB", (w, h), base)
    px = im.load()
    r = random.Random(name)
    for y in range(h):
        for x in range(w):
            f = r.uniform(0.95, 1.05)
            if r.random() < 0.12:
                f = r.uniform(0.92, 1.08)
            px[x, y] = shade(base, f)
    im.convert("RGBA").save(OUT + "tex_%s.png" % name)


def wainscot_green(name, base, w=48, h=88):
    """Yeşil yağlı boya lambri: üstte ahşap çıta/küpeşte, altta süpürgelik, dikey paneller."""
    im = Image.new("RGB", (w, h), base)
    px = im.load()
    hi, lo, dk = shade(base, 1.15), shade(base, 0.84), shade(base, 0.68)
    wood = hexc("8a5a3b")
    # üst pervaz / ahşap küpeşte
    for x in range(w):
        px[x, 0] = shade(wood, 0.6)
        px[x, 1] = shade(wood, 1.2)
        px[x, 2] = shade(wood, 1.05)
        px[x, 3] = shade(wood, 0.75)
        px[x, 4] = dk
        px[x, 5] = hi
    # dikey lambri çıtaları
    for x in range(w):
        if x % 16 == 0:
            for y in range(6, h - 8):
                px[x, y] = dk
                px[(x + 1) % w, y] = hi
    # alt süpürgelik
    for x in range(w):
        px[x, h - 8] = dk
        px[x, h - 7] = shade(wood, 0.7)
        px[x, h - 6] = shade(wood, 1.15)
        px[x, h - 5] = wood
        px[x, h - 4] = wood
        px[x, h - 3] = shade(wood, 0.8)
        px[x, h - 2] = shade(wood, 0.65)
        px[x, h - 1] = shade(wood, 0.5)
    im.convert("RGBA").save(OUT + "tex_%s.png" % name)


def terrazzo(name, base, specks, w=48, h=48):
    """Apartman mozaik / terrazo zemin: taş parçacıklı."""
    im = Image.new("RGB", (w, h), base)
    px = im.load()
    r = random.Random(name)
    for y in range(h):
        for x in range(w):
            c = shade(base, r.uniform(0.96, 1.04))
            px[x, y] = c
    # mozaik parçacıkları
    for _ in range(60):
        x = r.randrange(w)
        y = r.randrange(h)
        col = specks[r.randrange(len(specks))]
        sz = r.choice((1, 2))
        for dy in range(sz):
            for dx in range(sz):
                px[(x + dx) % w, (y + dy) % h] = col
    im.convert("RGBA").save(OUT + "tex_%s.png" % name)


def grass(name, base, w=48, h=48):
    """Piksel park çimi: çim yaprakları, ince ton farkları."""
    im = Image.new("RGB", (w, h), base)
    px = im.load()
    r = random.Random(name)
    for y in range(h):
        for x in range(w):
            c = shade(base, r.uniform(0.93, 1.07))
            px[x, y] = c
    # küçük çim tutamları
    hi = shade(base, 1.25)
    dk = shade(base, 0.75)
    for _ in range(35):
        gx = r.randrange(w)
        gy = r.randrange(h)
        px[gx, gy] = dk
        if gy > 0:
            px[gx, (gy - 1) % h] = hi
            if r.random() < 0.5:
                px[(gx + 1) % w, (gy - 1) % h] = hi
    im.convert("RGBA").save(OUT + "tex_%s.png" % name)


def dirt_path(name, base, w=48, h=48):
    """Park toprak / çakıl yol dokusu."""
    im = Image.new("RGB", (w, h), base)
    px = im.load()
    r = random.Random(name)
    for y in range(h):
        for x in range(w):
            px[x, y] = shade(base, r.uniform(0.92, 1.08))
    # küçük çakıl taşları
    pebble_hi = shade(base, 1.3)
    pebble_dk = shade(base, 0.65)
    for _ in range(25):
        x = r.randrange(w)
        y = r.randrange(h)
        px[x, y] = pebble_hi
        px[(x + 1) % w, (y + 1) % h] = pebble_dk
    im.convert("RGBA").save(OUT + "tex_%s.png" % name)


def subway_tiles(name, base, w=32, h=32):
    """Metro beyaz fayans duvarı: pahlı kenarlar, derz çizgileri."""
    im = Image.new("RGB", (w, h), base)
    px = im.load()
    r = random.Random(name)
    grout = shade(base, 0.78)
    hi = shade(base, 1.14)
    lo = shade(base, 0.9)
    tile_w, tile_h = 16, 8
    for y in range(h):
        for x in range(w):
            row = y // tile_h
            off = (row % 2) * (tile_w // 2)
            tx = (x + off) % tile_w
            ty = y % tile_h
            if tx == 0 or ty == 0:
                c = grout
            elif tx == 1 or ty == 1:
                c = hi
            elif tx == tile_w - 1 or ty == tile_h - 1:
                c = lo
            else:
                c = shade(base, r.uniform(0.98, 1.02))
            px[x, y] = c
    im.convert("RGBA").save(OUT + "tex_%s.png" % name)


def concrete(name, base, w=64, h=64):
    """Kirli brüt beton: ince pütür, döküm kalıbı ekleri, aşağı akan pas/su lekeleri."""
    im = Image.new("RGB", (w, h), base)
    px = im.load()
    r = random.Random(name)
    for y in range(h):
        for x in range(w):
            f = r.uniform(0.96, 1.04)
            if r.random() < 0.08:
                f = r.uniform(0.88, 0.94)
            px[x, y] = shade(base, f)
    # kalıp ekleri (yatay ve dikey ince çizgi)
    for x in range(w):
        px[x, h // 2] = shade(px[x, h // 2], 0.88)
    for y in range(h):
        px[w // 2, y] = shade(px[w // 2, y], 0.9)
    # yukarıdan aşağı akan lekeler (döşenince üstten alta devam etsin diye sarmalı)
    for _ in range(5):
        sx = r.randrange(w)
        sy = r.randrange(h)
        ln = r.randrange(10, 30)
        k = r.uniform(0.78, 0.88)
        for i in range(ln):
            yy = (sy + i) % h
            for dx in (0, 1) if r.random() < 0.6 else (0,):
                xx = (sx + dx) % w
                px[xx, yy] = shade(px[xx, yy], k + i * 0.004)
    # küçük çatlak/delik noktaları
    for _ in range(14):
        x, y = r.randrange(w), r.randrange(h)
        px[x, y] = shade(base, 0.7)
    im.convert("RGBA").save(OUT + "tex_%s.png" % name)


def subway_platform(name, base, w=48, h=48):
    """Metro peron beton zemin."""
    im = Image.new("RGB", (w, h), base)
    px = im.load()
    r = random.Random(name)
    for y in range(h):
        for x in range(w):
            px[x, y] = shade(base, r.uniform(0.95, 1.05))
            if y == 0:
                px[x, y] = shade(base, 0.8)
            elif y == 1:
                px[x, y] = shade(base, 1.1)
    im.convert("RGBA").save(OUT + "tex_%s.png" % name)


def tactile_paving(name, yellow, w=24, h=16):
    """Sarı hissedilebilir kabartmalı peron emniyet şeridi."""
    im = Image.new("RGB", (w, h), yellow)
    px = im.load()
    hi = shade(yellow, 1.25)
    dk = shade(yellow, 0.7)
    # kenar derzleri
    for x in range(w):
        px[x, 0] = dk
        px[x, h - 1] = dk
    for y in range(h):
        px[0, y] = dk
        px[w - 1, y] = dk
    # kabartma noktaları
    for cx in (6, 12, 18):
        for cy in (4, 8, 12):
            px[cx, cy] = hi
            px[cx + 1, cy] = hi
            px[cx, cy + 1] = dk
            px[cx + 1, cy + 1] = dk
    im.convert("RGBA").save(OUT + "tex_%s.png" % name)


def asphalt(name, base, w=48, h=48):
    """Köprü asfaltı: agrega benekleri ve derz."""
    im = Image.new("RGB", (w, h), base)
    px = im.load()
    r = random.Random(name)
    for y in range(h):
        for x in range(w):
            f = r.uniform(0.92, 1.08)
            px[x, y] = shade(base, f)
    # küçük beyaz/gri agrega
    for _ in range(30):
        px[r.randrange(w), r.randrange(h)] = hexc("a8acb8")
    im.convert("RGBA").save(OUT + "tex_%s.png" % name)


def terrace_tiles(name, terracotta, w=32, h=32):
    """Teras kare pişmiş toprak karo zemin: derzli."""
    im = Image.new("RGB", (w, h), terracotta)
    px = im.load()
    r = random.Random(name)
    grout = shade(terracotta, 0.65)
    hi = shade(terracotta, 1.15)
    lo = shade(terracotta, 0.85)
    for y in range(h):
        for x in range(w):
            tx, ty = x % 16, y % 16
            if tx == 0 or ty == 0:
                c = grout
            elif tx == 1 or ty == 1:
                c = hi
            elif tx == 15 or ty == 15:
                c = lo
            else:
                c = shade(terracotta, r.uniform(0.95, 1.05))
            px[x, y] = c
    im.convert("RGBA").save(OUT + "tex_%s.png" % name)


def nine_stone_balustrade(name, stone, w=24, h=24):
    """Teras taş korkuluk / küpeşte 9-slice."""
    im = Image.new("RGBA", (w, h), stone + (255,))
    px = im.load()
    for y in range(h):
        for x in range(w):
            c = stone
            if y in (1, 2):
                c = shade(stone, 1.2)
            elif y in (h - 2, h - 3):
                c = shade(stone, 0.8)
            elif y >= 4 and y <= h - 5 and (x % 6 in (0, 1)):
                c = shade(stone, 0.85)
            if x == 0 or y == 0 or x == w - 1 or y == h - 1:
                c = INK
            px[x, y] = c + (255,)
    im.save(OUT + "nine_%s.png" % name)


def nine_bridge_railing(name, iron, w=24, h=24):
    """Köprü ferforje korkuluk 9-slice."""
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = im.load()
    for y in range(h):
        for x in range(w):
            # üst küpeşte
            if y < 4:
                c = shade(iron, 1.2) if y == 1 else iron
                if y == 0 or y == 3 or x == 0 or x == w - 1:
                    c = INK
                px[x, y] = c + (255,)
            # alt kayıt
            elif y >= h - 4:
                c = shade(iron, 0.85)
                if y == h - 1 or x == 0 or x == w - 1:
                    c = INK
                px[x, y] = c + (255,)
            # dikey demir parmaklıklar
            elif x % 8 in (2, 3):
                c = shade(iron, 1.1) if x % 8 == 2 else shade(iron, 0.9)
                px[x, y] = c + (255,)
            # orta yatay ince demir
            elif y == h // 2:
                px[x, y] = iron + (255,)
    im.save(OUT + "nine_%s.png" % name)


if __name__ == "__main__":
    # Yatak odası
    wallpaper("duvar_yatak", hexc("c3cadb"), hexc("aab3c9"), hexc("b4bdd1"))
    wainscot("lambri_yatak", hexc("e4d9c6"))
    baseboard("supurge_yatak", hexc("8a5a3b"))
    planks("parke", hexc("b07a52"))
    nine_wood("wood", hexc("a0694a"))
    nine_shelf("shelf", hexc("9b6b43"))
    nine_mattress("bed", hexc("e8e0f0"))
    nine_shelf("pillow", hexc("ffffff"), 12, 7)

    # 1. Apartman
    stucco("duvar_apartman", hexc("eedec8"))
    wainscot_green("lambri_apartman", hexc("4f7a58"))
    terrazzo("mozaik", hexc("dcd3c2"), [hexc("4a3c30"), hexc("8f7f6d"), hexc("b85c4a"), hexc("efede6")])
    nine_wood("apt_step", hexc("a56e48"), 24, 16)

    # 2. Park
    grass("cim", hexc("64b852"))
    dirt_path("toprak_yol", hexc("d9c18f"))
    nine_wood("pier", hexc("8f643f"), 24, 16)

    # 3. Metro
    subway_tiles("metro_fayans", hexc("f0ece1"))
    concrete("beton", hexc("aba38c"))
    subway_platform("peron", hexc("8c94a0"))
    tactile_paving("hissedilir_serit", hexc("f0c030"))

    # 4. Köprü
    asphalt("asfalt", hexc("4b4f59"))
    nine_bridge_railing("kopru_korkuluk", hexc("3c4652"))

    # 5. Final
    terrace_tiles("teras_karo", hexc("c46a48"))
    nine_stone_balustrade("teras_korkuluk", hexc("d4ccc0"))
    print("Dokular başarıyla üretildi!")

