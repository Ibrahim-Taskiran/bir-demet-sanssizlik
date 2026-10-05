"""
Hedef konsept görsellerindeki ("once_sonra_kopru.png" ve "once_sonra_final.png")
birebir piksel sanat sahnelerini ve eşyalarını en yüksek detay seviyesinde üretir.
"""
import random
import math
from PIL import Image

OUT_AI = "assets/ai/"
OUT_PX = "assets/px/"

def hexc(h, a=255):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (a,)

def sh(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c[:3]) + (c[3],)

def mix(a, b, t):
    t = max(0.0, min(1.0, t))
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3)) + (255,)

# -------------------------------------------------------------------------
# 1. KÖPRÜ TARİHİ YARIMADA PANORAMASI (once_sonra_kopru.png HEDEF BİREBİR)
# -------------------------------------------------------------------------
def generate_bridge_panorama():
    W, H = 640, 180
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    r = random.Random(77)

    # 1. Gökyüzü: Gün batımı sıcak altın-şeftali degrade
    sky_top = hexc("9c7860")
    sky_mid = hexc("c89f78")
    sky_bot = hexc("e5c39c")
    for y in range(H):
        t = y / float(H)
        if t < 0.55:
            c = mix(sky_top, sky_mid, t / 0.55)
        else:
            c = mix(sky_mid, sky_bot, (t - 0.55) / 0.45)
        for x in range(W):
            bayer = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]][y % 4][x % 4] / 32.0 - 0.25
            col = tuple(max(0, min(255, int(v + bayer * 10))) for v in c[:3]) + (255,)
            px[x, y] = col

    # 2. Gökyüzünde süzülen martı sürüleri (V formasyonları)
    flocks = [
        (60, 22), (72, 18), (85, 24), (98, 20), (110, 25),
        (230, 16), (245, 12), (258, 17), (272, 14),
        (480, 18), (496, 14), (510, 20)
    ]
    for gx, gy in flocks:
        px[gx - 3, gy] = hexc("8c858e")
        px[gx - 2, gy - 1] = hexc("ffffff")
        px[gx - 1, gy - 2] = hexc("ffffff")
        px[gx, gy - 1] = hexc("2b262d")
        px[gx + 1, gy - 2] = hexc("ffffff")
        px[gx + 2, gy - 1] = hexc("ffffff")
        px[gx + 3, gy - 1] = hexc("8c858e")
        px[gx, gy] = hexc("e0a534") # gaga

    # 3. Sol taraftaki uzak kıyı silüeti (Haliç / Sarayburnu karşı kıyı)
    shore_col = hexc("7a6f7c")
    shore_dark = hexc("5c5360")
    for x in range(0, 220):
        t = x / 220.0
        base_y = int(122 - 14 * (1.0 - t ** 1.6) + math.sin(x * 0.08) * 1.5)
        for y in range(base_y, 140):
            px[x, y] = shore_col
        if x in (40, 80, 130, 170):
            for my in range(base_y - 28, base_y):
                px[x, my] = shore_dark
            px[x - 1, base_y - 14] = shore_dark
            px[x + 1, base_y - 14] = shore_dark
            px[x, base_y - 30] = hexc("ffd166")
        if x in (60, 150):
            for kx in range(x - 6, x + 7):
                for ky in range(base_y - 10, base_y):
                    if ((kx - x) / 6.0) ** 2 + ((ky - base_y) / 10.0) ** 2 <= 1.0:
                        px[kx, ky] = shore_dark

    # 4. Tarihi Yarımada Yamaç Şehri (Organik üst üste binen konaklar, kiremit çatılar)
    wall_pal = [hexc("cfbaa0"), hexc("baaa92"), hexc("ded5c5"), hexc("a89680"), hexc("c4b29c")]
    roof_pal = [hexc("8a392e"), hexc("9e4438"), hexc("752c22"), hexc("aa4c3e")]
    dark_win = hexc("241f22")

    def get_hill_top(hx):
        if hx < 200:
            return 140
        elif hx < 420:
            return int(140 - (hx - 200) * 0.32)
        else:
            return int(70 - (hx - 420) * 0.08)

    for layer in range(6):
        cur_y = 66 + layer * 14
        hx = 205 + (layer % 2) * 10
        while hx < W:
            bw = r.randint(16, 28)
            bh = r.randint(18, 28)
            by = min(140, cur_y + r.randint(-2, 3))
            if by > get_hill_top(hx) - 6:
                wc = wall_pal[(hx // 17 + layer) % len(wall_pal)]
                rc = roof_pal[(hx // 19 + layer) % len(roof_pal)]

                for yy in range(by - bh, by):
                    for xx in range(hx, min(W, hx + bw)):
                        px[xx, yy] = wc
                        if xx == hx + bw - 1:
                            px[xx, yy] = sh(wc, 0.8)

                rh = r.randint(5, 8)
                for ry in range(rh):
                    indent = int((rh - ry) * 0.7)
                    y_pos = by - bh - rh + ry
                    if 0 <= y_pos < H:
                        for xx in range(hx + indent, min(W, hx + bw - indent)):
                            px[xx, y_pos] = rc if ry % 2 == 0 else sh(rc, 0.88)
                if 0 <= by - bh < H:
                    for xx in range(hx, min(W, hx + bw)):
                        px[xx, by - bh] = sh(wc, 0.75)

                for wy in range(by - bh + 4, by - 4, 6):
                    for wx in range(hx + 3, hx + bw - 4, 5):
                        if wx + 2 < W and wy + 3 < H:
                            px[wx, wy] = dark_win
                            px[wx + 1, wy] = dark_win
                            px[wx, wy + 1] = dark_win
                            px[wx + 1, wy + 1] = dark_win
                            if wx + 2 < W:
                                px[wx + 2, wy] = sh(wc, 1.15)
            hx += bw + r.randint(0, 3)

    # 5. Büyük Tarihi Cami (Süleymaniye / Sultanahmet)
    mx_center = 525
    m_base = 88
    c_lead = hexc("5c6972")
    c_lead_lit = hexc("75848e")
    c_lead_shad = hexc("424d55")
    c_stone = hexc("918274")
    c_stone_shad = hexc("6c5f54")

    for yy in range(m_base - 26, m_base):
        for xx in range(mx_center - 48, mx_center + 48):
            px[xx, yy] = c_stone if xx < mx_center else c_stone_shad
            if (xx - mx_center) % 8 in (0, 1) and yy > m_base - 18:
                px[xx, yy] = dark_win
            if abs(xx - mx_center) in (18, 34, 46):
                px[xx, yy] = sh(c_stone, 1.12 if xx < mx_center else 0.85)

    half_domes = [(-28, 20, 15), (28, 20, 15), (0, 34, 22)]
    for hdx, hdw, hdh in half_domes:
        cx = mx_center + hdx
        cy = m_base - 26
        for yy in range(cy - hdh, cy):
            for xx in range(cx - hdw, cx + hdw + 1):
                if ((xx - cx) / float(hdw)) ** 2 + ((yy - cy) / float(hdh)) ** 2 <= 1.0:
                    px[xx, yy] = c_lead_lit if xx < cx - 4 else (c_lead if xx <= cx + 4 else c_lead_shad)

    dome_r = 30
    dome_center_y = m_base - 36
    for yy in range(dome_center_y - dome_r, dome_center_y):
        for xx in range(mx_center - dome_r, mx_center + dome_r + 1):
            if ((xx - mx_center) / float(dome_r)) ** 2 + ((yy - dome_center_y) / float(dome_r * 0.82)) ** 2 <= 1.0:
                col = c_lead
                if xx < mx_center - 8:
                    col = c_lead_lit
                elif xx > mx_center + 8:
                    col = c_lead_shad
                px[xx, yy] = col
    for xx in range(mx_center - 24, mx_center + 25, 4):
        px[xx, dome_center_y - 2] = dark_win

    for ay in range(dome_center_y - dome_r - 7, dome_center_y - dome_r):
        px[mx_center, ay] = hexc("e5b448")
    px[mx_center - 1, dome_center_y - dome_r - 6] = hexc("e5b448")
    px[mx_center + 1, dome_center_y - dome_r - 6] = hexc("e5b448")

    minaret_xs = [mx_center - 54, mx_center - 38, mx_center + 38, mx_center + 54]
    for mi, mx in enumerate(minaret_xs):
        top_y = 18 if mi in (1, 2) else 26
        for my in range(top_y, m_base + 8):
            px[mx - 1, my] = c_lead
            px[mx, my] = c_lead_lit if mi < 2 else c_lead
            px[mx + 1, my] = c_lead_shad
        for sy in (top_y + 16, top_y + 36):
            for sx in range(mx - 3, mx + 4):
                px[sx, sy] = c_lead_shad
                px[sx, sy - 1] = c_lead_lit
        for ky in range(top_y - 12, top_y):
            kw = int((ky - (top_y - 12)) * 0.25)
            for kx in range(mx - kw, mx + kw + 1):
                px[kx, ky] = c_lead_shad
        px[mx, top_y - 14] = hexc("e5b448")

    # 6. Kıyı Rıhtımı Duvarı
    for x in range(160, W):
        for y in range(138, 144):
            px[x, y] = hexc("484043") if y == 138 else hexc("332d30")

    # 7. Boğaz / Haliç Denizi
    water_top = hexc("4e747a")
    water_bot = hexc("36545a")
    for y in range(144, H):
        t = (y - 144) / float(H - 144)
        c = mix(water_top, water_bot, t)
        for x in range(W):
            px[x, y] = c

    ripple_c = hexc("669298")
    gold_c = hexc("fed494")
    for ry in range(145, H, 3):
        rx = (ry * 23) % 36
        while rx < W:
            rw = r.randint(14, 38)
            for xx in range(rx, min(W, rx + rw)):
                px[xx, ry] = ripple_c
                if 280 < xx < 580 and r.random() < 0.4:
                    px[xx, ry] = gold_c
            rx += rw + r.randint(16, 44)

    # 8. Şehir Hatları Vapuru
    vx, vy = 280, 143
    for yy in range(vy - 3, vy + 4):
        for xx in range(vx - 26, vx + 26):
            px[xx, yy] = hexc("e03838") if yy == vy + 3 else hexc("252225")
    for yy in range(vy - 10, vy - 3):
        for xx in range(vx - 22, vx + 22):
            px[xx, yy] = hexc("ede9e1")
            if (xx - vx) % 5 in (0, 1) and yy in (vy - 7, vy - 6):
                px[xx, yy] = dark_win
    for yy in range(vy - 18, vy - 10):
        for xx in range(vx - 3, vx + 3):
            px[xx, yy] = hexc("e29b32") if yy > vy - 14 else hexc("252225")
    for di, (dx, dy) in enumerate([(4, -20), (11, -22), (20, -24), (30, -25)]):
        for dxx in range(dx - di - 1, dx + di + 2):
            for dyy in range(dy - di, dy + di + 1):
                if 0 <= vx + dxx < W and 0 <= vy + dyy < H:
                    px[vx + dxx, vy + dyy] = (245, 240, 240, 220 - di * 45)
    for by in range(vy - 14, vy - 11):
        px[vx + 21, by] = hexc("3a353c")
        px[vx + 22, by] = hexc("e03838")
        px[vx + 23, by] = hexc("e03838")

    # 9. Küçük balıkçı sandalı
    sx, sy = 80, 153
    for xx in range(sx - 9, sx + 9):
        px[xx, sy] = hexc("6c3a25")
        px[xx, sy + 1] = hexc("422214")
    px[sx, sy - 3] = hexc("241f22")
    px[sx, sy - 2] = hexc("d9ba9c")
    px[sx, sy - 1] = hexc("3f4d62")

    im.save(OUT_AI + "kopru_panorama.png")
    print("kopru_panorama.png güncellendi!")


# -------------------------------------------------------------------------
# 2. FINAL TERAS PANORAMASI (once_sonra_final.png HEDEF BİREBİR)
# -------------------------------------------------------------------------
def generate_final_terrace_panorama():
    """
    once_sonra_final.png hedefindeki gün batımı gökyüzü,
    uzak Boğaz suları ve tarihi İstanbul silüeti.
    W: 640, H: 280 (Godot'ta GROUND = 560'a tam oturur, 1280x560)
    """
    W, H = 640, 280
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    r = random.Random(101)

    # 1. Gökyüzü: Gün batımı yumuşak pastel degrade (once_sonra_final.png birebir)
    c_sky_top = hexc("7c4652") # tozlu leylak-mor
    c_sky_mid1 = hexc("b85c54") # terracotta-gül
    c_sky_mid2 = hexc("dc7c5a") # sıcak amber-kayısı
    c_sky_bot = hexc("f5b482") # altın şeftali ufuk ışığı

    for y in range(H):
        t = y / float(H)
        if t < 0.32:
            c = mix(c_sky_top, c_sky_mid1, t / 0.32)
        elif t < 0.62:
            c = mix(c_sky_mid1, c_sky_mid2, (t - 0.32) / 0.30)
        else:
            c = mix(c_sky_mid2, c_sky_bot, (t - 0.62) / 0.38)
        for x in range(W):
            bayer = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]][y % 4][x % 4] / 32.0 - 0.25
            col = tuple(max(0, min(255, int(v + bayer * 7))) for v in c[:3]) + (255,)
            px[x, y] = col

    # 2. Tabakalı Yatay Gün Batımı Bulutları (once_sonra_final.png birebir zarif bulut şeritleri)
    cloud_dark = hexc("6e3e4a")
    cloud_mid = hexc("9c5660")
    cloud_light = hexc("bd6e74")
    cloud_rim = hexc("f7a992") # alt kenara vuran batım ışığı

    # Uzun, yumuşak uçlu yatay bulut tabakaları
    strata = [
        # (cx, cy, hw, hh)
        (120, 24, 90, 7), (320, 18, 140, 8), (530, 26, 100, 7),
        (50, 44, 80, 8), (220, 48, 130, 9), (420, 42, 160, 10), (590, 50, 80, 8),
        (100, 72, 120, 8), (290, 76, 170, 9), (490, 70, 140, 9),
        (160, 104, 110, 7), (360, 108, 150, 8), (560, 102, 90, 7),
        (80, 132, 90, 6), (280, 136, 130, 7), (470, 130, 120, 6),
        # Küçük tül bulutçular
        (180, 32, 35, 4), (390, 28, 45, 4), (70, 92, 40, 4), (430, 90, 50, 5)
    ]
    for cx, cy, hw, hh in strata:
        for x in range(cx - hw, cx + hw + 1):
            if 0 <= x < W:
                nx = (x - cx) / float(hw)
                # Yumuşak eliptik profil + hafif kenar gürültüsü
                if abs(nx) <= 1.0:
                    span = math.sqrt(1.0 - nx * nx) * hh
                    span += math.sin(x * 0.18 + cy) * 1.2
                    top_y = int(cy - span * 0.75)
                    bot_y = int(cy + span * 0.85)
                    for y in range(top_y, bot_y + 1):
                        if 0 <= y < H:
                            ny = (y - cy) / max(1.0, span)
                            if ny < -0.3:
                                col = cloud_dark
                            elif ny < 0.35:
                                col = cloud_mid
                            elif ny < 0.7:
                                col = cloud_light
                            else:
                                col = cloud_rim # güneşin alttan aydınlattığı kenar
                            px[x, y] = col

    # 3. Uzaktaki Boğaz Suları (y: 176..H)
    water_dark = hexc("86444e")
    water_mid = hexc("9e525c")
    water_lit = hexc("ba6470")
    water_gold = hexc("f6af8a")
    sun_spec = hexc("fed8a2")

    for y in range(176, H):
        t = (y - 176) / float(H - 176)
        base_w = mix(water_dark, water_mid, t)
        for x in range(W):
            # Yatay dalga dokusu
            c = base_w if (x + y * 2) % 4 < 2 else water_lit
            # Gün batımı altın yansıma şeridi (x: 80..260 aralığı, cami ve batan güneşin altı)
            if 80 < x < 260 and y % 2 == 0:
                dist_sun = abs(x - 160) / 100.0
                if r.random() > dist_sun * 0.7:
                    c = sun_spec if r.random() < 0.4 else water_gold
            elif y % 3 == 0 and (x * 7 + y) % 18 < 6:
                c = water_gold
            px[x, y] = c

    # 4. Uzaktaki Tarihi Yarımada Silüeti (once_sonra_final.png birebir)
    sil_dark = hexc("3d2c3e")
    sil_mid = hexc("523c54")
    sil_lit = hexc("6c526e")

    # Karşı kıyı tepesi
    for x in range(0, W):
        hill_y = int(166 - 10 * math.cos(x * 0.008) + math.sin(x * 0.035) * 2.5)
        for y in range(hill_y, 180):
            px[x, y] = sil_mid

    # Karşı kıyıdaki tarihi yapılar
    for bx in range(24, W - 30, 16):
        bh = (bx * 7) % 12 + 6
        by = int(166 - 10 * math.cos(bx * 0.008) + math.sin(bx * 0.035) * 2.5)
        for yy in range(by - bh, by):
            for xx in range(bx, bx + 11):
                if xx < W:
                    px[xx, yy] = sil_dark if xx % 2 == 0 else sil_mid
        for xx in range(bx - 1, min(W, bx + 12)):
            if by - bh - 1 >= 0:
                px[xx, by - bh - 1] = hexc("68323c")

    # Büyük Cami (Ayasofya / Süleymaniye silüeti, x: 80..160)
    cx = 120
    dome_y = 152
    for yy in range(dome_y, 176):
        for xx in range(cx - 25, cx + 26):
            px[xx, yy] = sil_dark

    # Ana kubbe
    for yy in range(dome_y - 25, dome_y):
        for xx in range(cx - 25, cx + 26):
            if ((xx - cx) / 25.0) ** 2 + ((yy - dome_y) / 23.0) ** 2 <= 1.0:
                px[xx, yy] = sil_dark if xx > cx - 2 else sil_mid

    # Yan kaskad kubbeler
    for kx in (-17, 17):
        for yy in range(dome_y - 15, dome_y):
            for xx in range(cx + kx - 15, cx + kx + 16):
                if ((xx - (cx + kx)) / 15.0) ** 2 + ((yy - dome_y) / 13.0) ** 2 <= 1.0:
                    px[xx, yy] = sil_dark if xx > cx + kx else sil_mid

    # Kubbe alemi
    px[cx, dome_y - 27] = hexc("ffd166")
    px[cx, dome_y - 26] = hexc("ffd166")

    # 4 Minare
    for mx in (88, 104, 136, 152):
        m_top = 92 if mx in (104, 136) else 102
        for my in range(m_top, 176):
            px[mx, my] = sil_dark
            px[mx - 1, my] = sil_dark
        px[mx - 2, m_top + 16] = sil_lit; px[mx + 1, m_top + 16] = sil_lit
        px[mx - 2, m_top + 34] = sil_lit; px[mx + 1, m_top + 34] = sil_lit
        px[mx, m_top - 2] = hexc("ffd166")

    # Galata Kulesi silüeti (x: 520)
    gx = 520
    for gy in range(126, 176):
        for xx in range(gx - 5, gx + 6):
            px[xx, gy] = sil_dark
    for ky in range(112, 126):
        kw = int((ky - 112) * 0.42)
        for xx in range(gx - kw, gx + kw + 1):
            px[xx, ky] = sil_dark

    # Gökyüzünde süzülen martılar
    for mx, my in [(190, 78), (205, 74), (220, 80), (380, 88), (398, 84), (440, 96)]:
        px[mx - 2, my] = sil_dark
        px[mx - 1, my - 1] = sil_dark
        px[mx, my] = sil_dark
        px[mx + 1, my - 1] = sil_dark
        px[mx + 2, my] = sil_dark

    im.save(OUT_AI + "teras_panorama.png")
    print("teras_panorama.png güncellendi!")


# -------------------------------------------------------------------------
# 3. KÖPRÜ SAHNESİ NESNELERİ (Balıkçı ve Çiçekler)
# -------------------------------------------------------------------------
def generate_bridge_props():
    # 1. Galata Balıkçısı (kopru_balikci_adam.png: 36x48)
    W, H = 36, 48
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()

    c_cap = hexc("3d3635")
    c_face = hexc("d9a07b")
    c_beard = hexc("cfc6bf")
    c_coat = hexc("4a5c52")
    c_coat_shad = hexc("323f38")
    c_pants = hexc("2e3440")
    c_boots = hexc("1e1e24")
    c_rod = hexc("c89f66")
    c_stool = hexc("754c30")
    c_bucket = hexc("7a848c")

    # Tabure
    for yy in range(32, 44):
        px[14, yy] = c_stool
        px[22, yy] = c_stool
    for xx in range(12, 25):
        px[xx, 32] = sh(c_stool, 1.2)

    # Oturan balıkçı gövdesi
    for yy in range(16, 32):
        for xx in range(13, 25):
            px[xx, yy] = c_coat if xx < 19 else c_coat_shad
    # Pantolon ve bacaklar
    for yy in range(32, 44):
        for xx in range(17, 24):
            px[xx, yy] = c_pants
    for xx in range(18, 25):
        px[xx, 44] = c_boots
        px[xx, 45] = c_boots

    # Kafa, kasket ve sakal
    for yy in range(7, 16):
        for xx in range(15, 23):
            px[xx, yy] = c_face
    for xx in range(14, 24):
        px[xx, 6] = c_cap
        px[xx, 7] = c_cap
    for xx in range(12, 19):
        px[xx, 8] = c_cap
    for xx in range(14, 19):
        px[xx, 14] = c_beard
        px[xx, 15] = c_beard

    # Olta kamışı
    for i in range(24):
        rx = 18 - int(i * 0.7)
        ry = 22 - int(i * 0.9)
        if 0 <= rx < W and 0 <= ry < H:
            px[rx, ry] = c_rod
    for my in range(2, 38):
        px[2, my] = (255, 255, 255, 160)

    # Balık kovası
    for yy in range(36, 46):
        for xx in range(27, 34):
            px[xx, yy] = c_bucket if xx < 31 else sh(c_bucket, 0.8)
    for xx in range(28, 33):
        px[xx, 35] = hexc("60809c")

    im.save(OUT_AI + "kopru_balikci_adam.png")
    print("kopru_balikci_adam.png güncellendi!")

    # 2. Köprü Korkuluk Çiçekleri (kopru_cicek.png: 28x22)
    W, H = 28, 22
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()
    c_box = hexc("8c5238")
    c_box_lit = hexc("a8684a")
    c_leaf1 = hexc("2e6b3c")
    c_leaf2 = hexc("429452")
    c_rose1 = hexc("e63946")
    c_rose2 = hexc("ff6b7a")
    c_rose3 = hexc("ffd166")

    for yy in range(13, 21):
        for xx in range(3, 25):
            px[xx, yy] = c_box if yy > 14 else c_box_lit
    for xx in range(2, 26):
        px[xx, 13] = sh(c_box_lit, 1.1)

    r2 = random.Random(42)
    for yy in range(4, 14):
        for xx in range(2, 26):
            if r2.random() < 0.65:
                px[xx, yy] = c_leaf1 if r2.random() < 0.5 else c_leaf2

    roses = [(6, 7), (11, 5), (16, 8), (21, 6), (9, 10), (18, 11), (14, 6)]
    for rx, ry in roses:
        px[rx, ry] = c_rose1
        px[rx - 1, ry] = c_rose1
        px[rx + 1, ry] = c_rose1
        px[rx, ry - 1] = c_rose2
        px[rx, ry + 1] = c_rose1
        px[rx, ry] = c_rose3

    im.save(OUT_AI + "kopru_cicek.png")
    print("kopru_cicek.png güncellendi!")


# -------------------------------------------------------------------------
# 4. FINAL TERAS NESNELERİ (Viktoryen Lamba ve Güllü Zengin Saksı)
# -------------------------------------------------------------------------
def generate_terrace_props():
    # 1. Viktoryen Döküm Teras Lambası (teras_lamba_victorian.png: 28x130)
    W, H = 28, 130
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()

    iron = hexc("242228")
    iron_lit = hexc("423e4a")
    iron_hi = hexc("666070")
    glass_glow = hexc("ffea88")
    glass_core = hexc("fffbe0")
    brass = hexc("d4a040")

    # Kaide basamakları
    for yy in range(118, 128):
        kw = int((yy - 118) * 0.9) + 4
        for xx in range(14 - kw, 14 + kw + 1):
            px[xx, yy] = iron if xx > 14 else iron_lit
    for xx in range(5, 23):
        px[xx, 128] = iron; px[xx, 129] = iron

    # Sütun gövdesi
    for yy in range(38, 118):
        for xx in range(12, 16):
            col = iron_lit if xx == 12 else (iron_hi if xx == 13 else iron)
            px[xx, yy] = col
    for by in (44, 78, 114):
        for xx in range(11, 17):
            px[xx, by] = brass

    # Dekoratif kıvrımlar
    for yy in range(32, 40):
        for xx in range(8, 20):
            if abs(xx - 14) > 2:
                px[xx, yy] = iron

    # Fener tabanı
    for xx in range(7, 21):
        px[xx, 31] = iron
        px[xx, 30] = iron_lit

    # Altıgen cam fener ve parlayan sıcak kor
    for yy in range(12, 30):
        t = (yy - 12) / 18.0
        hw = int(4 + t * 4)
        for xx in range(14 - hw, 14 + hw + 1):
            if xx in (14 - hw, 14 + hw, 14):
                px[xx, yy] = iron
            else:
                dist = abs(xx - 14) + abs(yy - 20)
                px[xx, yy] = glass_core if dist <= 3 else glass_glow

    # Fener külahı
    for yy in range(4, 12):
        hw = int((12 - yy) * 0.9) + 2
        for xx in range(14 - hw, 14 + hw + 1):
            px[xx, yy] = iron_lit if xx <= 14 else iron
    px[14, 1] = brass; px[14, 2] = brass; px[14, 3] = brass

    im.save(OUT_AI + "teras_lamba_victorian.png")
    print("teras_lamba_victorian.png güncellendi!")

    # 2. Zengin Güllü Teras Saksısı (teras_saksi_lush.png: 48x54)
    W, H = 48, 54
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = im.load()

    pot_base = hexc("8a4a32")
    pot_lit = hexc("b86646")
    pot_shad = hexc("643422")
    pot_rim = hexc("ca7452")

    for yy in range(28, 50):
        t = (yy - 28) / 22.0
        pw = int(12 + math.sin(t * 3.14) * 6)
        for xx in range(24 - pw, 24 + pw + 1):
            col = pot_lit if xx < 22 else (pot_base if xx < 28 else pot_shad)
            px[xx, yy] = col
    for xx in range(16, 33):
        px[xx, 50] = pot_shad; px[xx, 51] = pot_shad
    for xx in range(9, 39):
        px[xx, 26] = pot_rim; px[xx, 27] = pot_rim

    c_leaf_dark = hexc("23522f")
    c_leaf_mid = hexc("337a44")
    c_leaf_lit = hexc("4fa864")
    r3 = random.Random(88)

    for yy in range(6, 32):
        for xx in range(4, 44):
            dist = ((xx - 24) / 18.0) ** 2 + ((yy - 19) / 12.0) ** 2
            if dist <= 1.0 and r3.random() < 0.85:
                col = c_leaf_lit if yy < 15 and xx < 24 else (c_leaf_mid if r3.random() < 0.6 else c_leaf_dark)
                px[xx, yy] = col

    for xx, yy in [(10, 31), (11, 32), (11, 33), (37, 30), (38, 31), (38, 32)]:
        px[xx, yy] = c_leaf_mid

    rose_clusters = [
        (16, 12, "red"), (24, 10, "pink"), (32, 13, "red"),
        (12, 18, "pink"), (20, 16, "red"), (28, 18, "pink"), (36, 19, "red"),
        (18, 23, "red"), (26, 22, "red"), (31, 24, "pink")
    ]
    for rx, ry, rtype in rose_clusters:
        c_r1 = hexc("e62a3e") if rtype == "red" else hexc("f77298")
        c_r2 = hexc("b81427") if rtype == "red" else hexc("d94a72")
        c_r3 = hexc("ff8597") if rtype == "red" else hexc("ffb3c6")
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                px[rx + dx, ry + dy] = c_r1
        px[rx - 2, ry] = c_r2; px[rx + 2, ry] = c_r2
        px[rx, ry - 2] = c_r3; px[rx, ry + 2] = c_r2
        px[rx, ry] = hexc("ffd166")

    im.save(OUT_AI + "teras_saksi_lush.png")
    print("teras_saksi_lush.png güncellendi!")


if __name__ == "__main__":
    generate_bridge_panorama()
    generate_final_terrace_panorama()
    generate_bridge_props()
    generate_terrace_props()
