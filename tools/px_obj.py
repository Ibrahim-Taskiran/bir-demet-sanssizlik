"""Büyük sahne nesnelerini piksel sanat olarak üretir (assets/ai/<ad>.png, 1 piksel = 2 dünya birimi).
Işık sol üstten gelir: açık kenar üst/sol, koyu kenar alt/sağ, koyu kontur."""
import random
from PIL import Image

OUT = "assets/ai/"
INK = (36, 26, 34, 255)


def hexc(h, a=255):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4)) + (a,)


def sh(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c[:3]) + (c[3],)


def mix(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3)) + (255,)


class Canvas:
    def __init__(self, w, h):
        self.im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.px = self.im.load()
        self.w, self.h = w, h

    def set(self, x, y, c):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[x, y] = c

    def rect(self, x, y, w, h, c):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.set(xx, yy, c)

    def box(self, x, y, w, h, c, outline=True, bevel=True):
        """Konturlu, eğimli kutu."""
        if outline:
            self.rect(x, y, w, h, INK)
            x, y, w, h = x + 1, y + 1, w - 2, h - 2
        self.rect(x, y, w, h, c)
        if bevel and w > 2 and h > 2:
            self.rect(x, y, w, 1, sh(c, 1.18))
            self.rect(x, y, 1, h, sh(c, 1.1))
            self.rect(x, y + h - 1, w, 1, sh(c, 0.78))
            self.rect(x + w - 1, y, 1, h, sh(c, 0.85))

    def outline(self):
        """Saydam olmayan alanın dışına 1 piksel kontur."""
        src = self.im.copy().load()
        for y in range(self.h):
            for x in range(self.w):
                if src[x, y][3] == 0:
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        xx, yy = x + dx, y + dy
                        if 0 <= xx < self.w and 0 <= yy < self.h and src[xx, yy][3] > 0 and src[xx, yy] != INK:
                            self.px[x, y] = INK
                            break

    def save(self, name):
        self.im.save(OUT + name + ".png")


def sky(cv, x, y, w, h, top, bottom, seed):
    r = random.Random(seed)
    for yy in range(h):
        t = yy / max(1, h - 1)
        for xx in range(w):
            # 4x4 Bayer titreşimi: degrade bantları piksel sanat gibi kırılır
            bay = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]][yy % 4][xx % 4] / 16.0
            k = min(1.0, t * 4 % 1.0 + 0.0)
            band = int(t * 4)
            tt = (band + (1 if (t * 4 % 1.0) > bay else 0)) / 4.0
            cv.set(x + xx, y + yy, mix(top, bottom, min(1.0, tt)))
    # bulutlar
    for cx, cy, cw in ((x + w // 4, y + h // 4, 12), (x + w * 3 // 4, y + h // 2, 9)):
        for i in range(cw):
            hh = int(3 + 2.5 * (1 - abs(i - cw / 2) / (cw / 2)) + r.random())
            for j in range(hh):
                cv.set(cx - cw // 2 + i, cy - j, (255, 255, 255, 255) if j > 0 else hexc("dfeefa"))
            cv.set(cx - cw // 2 + i, cy + 1, hexc("cfe0f2"))


def window(name, frame="f4f0e8", curtain="f2ece0", sky_top="7fb4e8", sky_bot="d6ecfb", seed=1):
    W, H = 104, 116
    cv = Canvas(W, H)
    fx, fy, fw, fh = 18, 8, 68, 92
    fc = hexc(frame)
    cv.box(fx, fy, fw, fh, fc)
    gx, gy, gw, gh = fx + 5, fy + 5, fw - 10, fh - 10
    cv.rect(gx - 1, gy - 1, gw + 2, gh + 2, sh(fc, 0.7))
    sky(cv, gx, gy, gw, gh, hexc(sky_top), hexc(sky_bot), seed)
    # cam parıltısı
    for i in range(10):
        cv.set(gx + 4 + i, gy + 14 - i, (255, 255, 255, 160))
        cv.set(gx + 5 + i, gy + 14 - i, (255, 255, 255, 110))
    # kayıtlar
    cv.box(gx + gw // 2 - 2, gy - 1, 4, gh + 2, fc, outline=False)
    cv.box(gx - 1, gy + gh * 45 // 100, gw + 2, 4, fc, outline=False)
    # denizlik
    cv.box(fx - 6, fy + fh - 2, fw + 12, 6, sh(fc, 0.97))
    cv.rect(fx - 5, fy + fh + 4, fw + 10, 1, (0, 0, 0, 40))
    # perde çubuğu
    rod = hexc("8a5a3b")
    cv.box(4, 2, W - 8, 4, rod)
    cv.box(1, 1, 5, 6, hexc("c9a24a"))
    cv.box(W - 6, 1, 5, 6, hexc("c9a24a"))
    # perdeler: dikey kıvrımlar, ortada bağ
    cc = hexc(curtain)
    for side in (0, 1):
        for yy in range(6, H - 2):
            t = (yy - 6) / (H - 8)
            tie = 0.55
            # bağın üstünde geniş, bağda dar, altta yine açılır
            if t < tie:
                wdt = int(22 - 12 * (t / tie) ** 1.3)
            else:
                wdt = int(10 + 9 * ((t - tie) / (1 - tie)) ** 0.8)
            for i in range(wdt):
                x = 6 + i if side == 0 else W - 7 - i
                fold = (i + (yy // 9 if t > tie else 0)) % 6
                c = cc if fold < 3 else sh(cc, 0.88)
                if fold == 5:
                    c = sh(cc, 0.8)
                if i == wdt - 1:
                    c = sh(cc, 0.72)
                cv.set(x, yy, c)
        ty = 6 + int((H - 8) * 0.55)
        tx = 10 if side == 0 else W - 22
        cv.box(tx, ty - 2, 12, 5, hexc("c8566e"))
    cv.outline()
    cv.save(name)


def bed(name, wood="9b6b43", blanket="5f86c8", sheet="f4f0e8", seed=2):
    """Yandan yatak: solda yüksek başlık, sağda alçak ayak tahtası. Şilte üstü y=31 (yerden 43 px)."""
    W, H = 150, 74
    cv = Canvas(W, H)
    wd = hexc(wood)
    # başlık
    cv.box(4, 6, 12, 68, wd)
    cv.box(2, 2, 16, 7, sh(wd, 1.08))
    for yy in range(16, 50, 8):
        cv.rect(7, yy, 6, 1, sh(wd, 0.8))
    # ayak tahtası
    cv.box(W - 14, 24, 10, 50, wd)
    cv.box(W - 16, 21, 14, 6, sh(wd, 1.08))
    # kasa
    cv.box(14, 48, W - 28, 12, sh(wd, 0.92))
    cv.box(18, 60, 6, 14, sh(wd, 0.8))
    cv.box(W - 26, 60, 6, 14, sh(wd, 0.8))
    # şilte
    cv.box(15, 34, W - 30, 15, hexc(sheet))
    # yastık
    pc = hexc("ffffff")
    cv.box(18, 26, 30, 11, pc)
    cv.rect(21, 28, 24, 2, sh(pc, 0.92))
    # yorgan: sağa doğru, kenarı sarkar
    bc = hexc(blanket)
    cv.box(44, 29, W - 58, 14, bc)
    cv.box(W - 22, 30, 9, 24, sh(bc, 0.9))
    cv.rect(46, 31, W - 64, 1, sh(bc, 1.2))
    r = random.Random(seed)
    for x in range(52, W - 24, 10):
        cv.rect(x, 33, 1, 9, sh(bc, 0.85))
        cv.set(x + 5, 36, sh(bc, 1.15))
    cv.rect(44, 41, W - 58, 1, sh(bc, 0.75))
    cv.outline()
    cv.save(name)


# ---------------------------------------------------------------- 1. Apartman Eşyaları

def apt_door(name="apt_kapi", wood="7a4a2c", brass="e5b44a"):
    """Apartman kapısı: ahşap pervaz, paneller, pirinç numara plakası, dürbün, tokmak ve kol."""
    W, H = 54, 102
    cv = Canvas(W, H)
    wd = hexc(wood)
    br = hexc(brass)
    # dış pervaz / kasa
    cv.box(0, 0, W, H, sh(wd, 0.75))
    cv.box(3, 3, W - 6, H - 3, wd)
    # üst ve alt paneller
    pw, ph = W - 14, 38
    for py in (8, 52):
        cv.box(7, py, pw, ph, sh(wd, 0.9))
        cv.rect(9, py + 2, pw - 4, ph - 4, sh(wd, 1.05))
        cv.rect(10, py + 3, pw - 6, ph - 6, wd)
    # pirinç kapı numarası levhası
    cv.box(W // 2 - 8, 14, 16, 10, br)
    cv.rect(W // 2 - 6, 16, 12, 6, sh(br, 1.2))
    # dürbün
    cv.box(W // 2 - 2, 28, 5, 5, br)
    cv.set(W // 2, 30, (20, 20, 30, 255))
    # pirinç kapı kolu ve kilit
    cv.box(W - 12, 54, 6, 12, br)
    cv.rect(W - 14, 58, 4, 3, sh(br, 1.25))
    # paspas (altta)
    cv.outline()
    cv.save(name)


def apt_mailboxes(name="apt_posta"):
    """Duvarda ahşap/metal posta kutuları: kilitler, isimlikler, mektup yarıkları."""
    W, H = 48, 52
    cv = Canvas(W, H)
    wd = hexc("8a5e3b")
    br = hexc("e0b44a")
    cv.box(0, 0, W, H, wd)
    # 2x3 kutular
    for row in range(3):
        for col in range(2):
            bx = 3 + col * 22
            by = 3 + row * 16
            cv.box(bx, by, 20, 14, sh(wd, 0.85))
            # mektup yarığı
            cv.rect(bx + 3, by + 3, 14, 2, INK)
            # isimlik penceresi
            cv.rect(bx + 4, by + 7, 8, 4, (240, 238, 230, 255))
            # pirinç kilit
            cv.set(bx + 15, by + 8, br)
            cv.set(bx + 15, by + 9, INK)
    cv.outline()
    cv.save(name)


def apt_notice_board(name="apt_pano"):
    """Apartman duyuru panosu: ahşap çerçeve, mantar zemin, ilanlar."""
    W, H = 56, 42
    cv = Canvas(W, H)
    frame = hexc("7a4a2c")
    cork = hexc("c89862")
    cv.box(0, 0, W, H, frame)
    cv.box(3, 3, W - 6, H - 6, cork)
    # YÖNETİM başlığı kağıdı
    cv.box(6, 6, 20, 14, (255, 255, 255, 255))
    cv.rect(8, 8, 16, 2, (190, 40, 40, 255))  # kırmızı başlık
    cv.rect(8, 12, 12, 1, (60, 60, 60, 255))
    cv.rect(8, 14, 14, 1, (60, 60, 60, 255))
    # sarı fatura/aidat kağıdı
    cv.box(30, 8, 18, 16, (255, 240, 140, 255))
    cv.rect(32, 11, 14, 2, (30, 30, 30, 255))
    cv.rect(32, 15, 12, 1, (100, 100, 100, 255))
    cv.rect(32, 18, 8, 2, (200, 50, 40, 255))
    # asansör arızalı kağıdı
    cv.box(10, 22, 22, 14, (255, 255, 255, 255))
    cv.rect(12, 24, 18, 2, (200, 30, 30, 255))
    cv.rect(12, 28, 16, 1, (50, 50, 50, 255))
    cv.rect(12, 31, 14, 1, (50, 50, 50, 255))
    # raptiyeler
    cv.set(7, 7, (220, 40, 40, 255))
    cv.set(31, 9, (40, 120, 220, 255))
    cv.set(11, 23, (240, 180, 20, 255))
    cv.outline()
    cv.save(name)


def apt_intercom(name="apt_zil"):
    """Zil / diyafon paneli."""
    W, H = 16, 32
    cv = Canvas(W, H)
    metal = hexc("9ea4ae")
    cv.box(0, 0, W, H, metal)
    # hoparlör ızgarası
    for y in range(4, 10, 2):
        cv.rect(3, y, 10, 1, INK)
    # butonlar ve isimlikler
    for i in range(4):
        by = 13 + i * 4
        cv.rect(3, by, 7, 2, (245, 245, 240, 255))
        cv.set(12, by, (220, 180, 50, 255))
    cv.outline()
    cv.save(name)


def apt_lamp(name="apt_lamba"):
    """Apartman merdiven/hol apliği: pirinç ayak, opal küre lamba ve sıcak ışık."""
    W, H = 24, 26
    cv = Canvas(W, H)
    br = hexc("c99b42")
    cv.box(W // 2 - 2, 0, 4, 8, br)
    # opal cam küre
    cv.box(W // 2 - 8, 8, 16, 16, (255, 252, 230, 255))
    cv.rect(W // 2 - 6, 10, 12, 12, (255, 255, 245, 255))
    cv.rect(W // 2 - 4, 11, 4, 4, (255, 255, 255, 255))
    cv.outline()
    cv.save(name)


# ---------------------------------------------------------------- 2. Park Eşyaları

def park_bush(name="park_cali", seed=3):
    """Zengin yapraklı park çalısı: koyu kontur, ışık kademeleri, minik çiçekler."""
    W, H = 64, 42
    cv = Canvas(W, H)
    r = random.Random(seed)
    green_dk = hexc("2f5a2b")
    green_mid = hexc("4f9a3e")
    green_hi = hexc("7bc45a")
    flower_col = (255, 210, 225, 255)
    # yuvarlak gölgeli kümeler
    clusters = [(20, 26, 16), (42, 24, 18), (31, 16, 17), (12, 30, 11), (52, 30, 11)]
    for cx, cy, rad in clusters:
        for yy in range(cy - rad, cy + rad + 1):
            for xx in range(cx - rad, cx + rad + 1):
                d = ((xx - cx) ** 2 + (yy - cy) ** 2) ** 0.5
                if d <= rad:
                    # ışık yukarıdan gelir
                    c = green_dk
                    if d <= rad - 2:
                        c = green_mid if (yy - cy) > -rad * 0.3 else green_hi
                    if r.random() < 0.1:
                        c = sh(c, 0.9)
                    cv.set(xx, yy, c)
    # minik çiçekler
    for _ in range(12):
        fx = r.randint(8, W - 9)
        fy = r.randint(8, H - 8)
        if cv.px[fx, fy][3] > 0:
            cv.set(fx, fy, flower_col)
            cv.set(fx + 1, fy, (255, 170, 190, 255))
    cv.outline()
    cv.save(name)


def park_lilies(name="park_nilufer", seed=4):
    """Gölet nilüferleri: yüzen yapraklar ve pembe nilüfer çiçeği."""
    W, H = 48, 18
    cv = Canvas(W, H)
    leaf = hexc("3f8c46")
    leaf_hi = hexc("5fb862")
    # yaprak 1
    for xx in range(6, 26):
        for yy in range(4, 15):
            if ((xx - 16) / 9) ** 2 + ((yy - 9) / 5) ** 2 <= 1.0:
                cv.set(xx, yy, leaf_hi if yy < 8 else leaf)
    # yaprak 2
    for xx in range(24, 44):
        for yy in range(6, 17):
            if ((xx - 34) / 9) ** 2 + ((yy - 11) / 5) ** 2 <= 1.0:
                cv.set(xx, yy, leaf_hi if yy < 10 else leaf)
    # nilüfer çiçeği
    cx, cy = 20, 6
    cv.box(cx - 3, cy - 4, 7, 7, (255, 180, 210, 255))
    cv.rect(cx - 1, cy - 2, 3, 3, (255, 230, 100, 255))
    cv.outline()
    cv.save(name)


def park_fence(name="park_cit"):
    """Düşük ahşap park çiti / korkuluğu."""
    W, H = 48, 26
    cv = Canvas(W, H)
    wd = hexc("8a5e3b")
    # yatay iki kiriş
    cv.box(0, 7, W, 4, wd)
    cv.box(0, 17, W, 4, wd)
    # dikey parmaklıklar (sivri uçlu)
    for x in (6, 18, 30, 42):
        cv.box(x - 2, 3, 5, 23, sh(wd, 1.1))
        cv.set(x, 1, sh(wd, 1.25))  # sivri uç
        cv.set(x - 1, 2, sh(wd, 1.15))
        cv.set(x + 1, 2, sh(wd, 0.95))
    cv.outline()
    cv.save(name)


def park_lamp(name="park_lamba"):
    """Döküm demir nostaljik park lambaderi."""
    W, H = 22, 90
    cv = Canvas(W, H)
    iron = hexc("2b3438")
    # taban kaidesi
    cv.box(4, 78, 14, 12, iron)
    cv.box(6, 72, 10, 6, sh(iron, 1.15))
    # direk gövdesi
    cv.box(9, 26, 4, 46, iron)
    cv.rect(9, 26, 1, 46, sh(iron, 1.35))
    # fener başlığı
    cv.box(3, 10, 16, 16, iron)
    # cam ve ışık
    cv.rect(5, 12, 12, 11, (255, 240, 170, 255))
    cv.rect(8, 14, 6, 7, (255, 255, 220, 255))
    # fener şapkası
    cv.box(1, 6, 20, 4, iron)
    cv.box(8, 2, 6, 4, iron)
    cv.set(10, 0, sh(iron, 1.4))
    cv.outline()
    cv.save(name)


# ---------------------------------------------------------------- 3. Metro Eşyaları

def metro_train(name="metro_vagon"):
    """Arka planda bekleyen modern metro vagonu: metal gövde, kırmızı şerit, aydınlık pencereler, kapılar."""
    W, H = 160, 72
    cv = Canvas(W, H)
    metal = hexc("b8bfc8")
    accent = hexc("d93b30")  # İstanbul M9 kırmızı şerit
    dark_gray = hexc("424852")
    cv.box(0, 0, W, H, metal)
    # tavan olukları ve klima ünitesi
    cv.box(10, 2, 40, 5, dark_gray)
    cv.box(100, 2, 40, 5, dark_gray)
    for x in range(W):
        if x % 10 == 0:
            cv.set(x, 1, sh(metal, 0.75))
    # kırmızı metro kuşak şeridi
    cv.rect(0, 12, W, 8, accent)
    cv.rect(0, 13, W, 2, sh(accent, 1.25))
    # sürgülü peron kapıları (sol ve sağ)
    for door_x in (18, 98):
        cv.box(door_x, 18, 36, H - 20, dark_gray)
        # iki kanatlı kapı camları
        for wnd_x in (door_x + 3, door_x + 19):
            cv.box(wnd_x, 24, 14, 26, (255, 248, 200, 255))
            # yolcu silueti
            cv.box(wnd_x + 4, 34, 6, 8, (60, 50, 70, 255))
            cv.circle_head = lambda: None
            cv.rect(wnd_x + 5, 30, 4, 4, (60, 50, 70, 255))
        # kapı açılma çizgisi
        cv.rect(door_x + 17, 18, 2, H - 20, INK)
    # yolcu pencereleri (ortada)
    cv.box(58, 22, 34, 28, (255, 245, 190, 255))
    cv.rect(60, 24, 30, 24, (255, 250, 215, 255))
    # penceredeki oturan yolcu siluetleri
    for px in (64, 78):
        cv.rect(px, 34, 6, 8, (50, 60, 75, 255))
        cv.rect(px + 1, 30, 4, 4, (50, 60, 75, 255))
    # alt şasi ve sarı uyarı çizgisi
    cv.rect(0, H - 10, W, 3, hexc("f0c030"))
    cv.rect(0, H - 7, W, 7, dark_gray)
    cv.outline()
    cv.save(name)


def metro_turnstile(name="metro_turnike"):
    """Paslanmaz çelik metro turnikesi: kart okuyucu, yeşil ok ekranı, döner kollar."""
    W, H = 34, 48
    cv = Canvas(W, H)
    steel = hexc("b0b8c2")
    cv.box(6, 12, 22, 36, steel)
    cv.rect(8, 14, 18, 32, sh(steel, 1.1))
    # kart okuyucu alanı
    cv.box(10, 8, 14, 6, hexc("2b2233"))
    cv.rect(12, 9, 10, 4, (40, 160, 240, 255))  # mavi ekran
    # yeşil geçiş oku
    cv.box(14, 20, 6, 6, (30, 30, 30, 255))
    cv.set(16, 21, (50, 240, 80, 255))
    cv.set(15, 22, (50, 240, 80, 255))
    cv.set(17, 22, (50, 240, 80, 255))
    cv.set(16, 23, (50, 240, 80, 255))
    cv.set(16, 24, (50, 240, 80, 255))
    # döner kollar (tripod)
    for i in range(12):
        cv.set(6 - i // 2, 24 - i // 2, sh(steel, 1.3))
        cv.set(28 + i // 2, 24 + i // 2, sh(steel, 0.8))
    cv.outline()
    cv.save(name)


def metro_column(name="metro_kolon"):
    """Endüstriyel peron çelik sütunu: perçinler, altta sarı-siyah uyarı şeritleri."""
    W, H = 24, 110
    cv = Canvas(W, H)
    steel = hexc("68707c")
    cv.box(0, 0, W, H, steel)
    cv.rect(2, 0, 4, H, sh(steel, 1.25))
    cv.rect(W - 6, 0, 4, H, sh(steel, 0.75))
    # perçinler
    for y in range(8, H - 28, 16):
        cv.set(4, y, sh(steel, 1.4))
        cv.set(W - 5, y, sh(steel, 1.4))
    # alt güvenlik şeridi (sarı/siyah diyagonal)
    for y in range(H - 24, H):
        for x in range(W):
            if (x + y) % 10 < 5:
                cv.set(x, y, hexc("f0c030"))
            else:
                cv.set(x, y, (30, 30, 30, 255))
    cv.outline()
    cv.save(name)


# ---------------------------------------------------------------- 4. Köprü Eşyaları

def bridge_mosque(name="kopru_cami"):
    """Tarihi yarımada Süleymaniye / Sultanahmet cami silüeti: ana kubbe, yarım kubbeler, minareler ve şerefeler."""
    W, H = 140, 96
    cv = Canvas(W, H)
    col = hexc("7d7088")  # akşama doğru puslu morumsu siluet
    hi = sh(col, 1.25)
    dk = sh(col, 0.8)
    # ana gövde
    cv.box(36, 48, 68, 48, col)
    # ana kubbe
    cx, cy, r_dome = 70, 48, 24
    for yy in range(cy - r_dome, cy):
        for xx in range(cx - r_dome, cx + r_dome + 1):
            if ((xx - cx) / r_dome) ** 2 + ((yy - cy) / r_dome) ** 2 <= 1.0:
                cv.set(xx, yy, hi if xx < cx else dk)
    # kubbe alemi
    cv.rect(69, 20, 3, 5, hi)
    cv.set(70, 18, hi)
    # yarım kubbeler (sol ve sağ)
    for side, scx in ((-1, 46), (1, 94)):
        for yy in range(40, 56):
            for xx in range(scx - 14, scx + 15):
                if ((xx - scx) / 14) ** 2 + ((yy - 56) / 16) ** 2 <= 1.0:
                    cv.set(xx, yy, hi if side == -1 else dk)
    # minareler (4 adet: 2 iç, 2 dış)
    for mx, top_y, num_sherefe in ((18, 8, 3), (32, 16, 2), (108, 16, 2), (122, 8, 3)):
        # gövde
        cv.box(mx - 2, top_y + 8, 5, 88 - top_y, col)
        cv.rect(mx - 2, top_y + 8, 1, 88 - top_y, hi)
        # külah (sivri tepe)
        for i in range(8):
            w = max(1, i // 2)
            cv.rect(mx - w, top_y + i, w * 2 + 1, 1, dk)
        # şerefeler (balkonlar)
        for s in range(num_sherefe):
            sy = top_y + 16 + s * 18
            cv.box(mx - 4, sy, 9, 4, hi)
    # kemerli pencereler
    for py in (58, 74):
        for px in range(44, 96, 12):
            cv.rect(px, py, 6, 8, dk)
            cv.set(px + 2, py - 1, dk)
            cv.set(px + 3, py - 1, dk)
    cv.outline()
    cv.save(name)


def bridge_steamboat(name="kopru_vapur"):
    """Geleneksel Şehir Hatları vapuru: beyaz gövde, sarı kamaralar, siyah baca ve Türk bayrağı."""
    W, H = 84, 44
    cv = Canvas(W, H)
    white = hexc("f0ece4")
    yellow = hexc("e8b838")
    hull = hexc("3a4048")
    red = hexc("d43838")
    # alt gövde (tekne)
    for x in range(W):
        if x < 12:
            h = int(10 * (x / 12))
        elif x > W - 14:
            h = int(10 * ((W - x) / 14))
        else:
            h = 10
        cv.rect(x, H - h, 1, h, hull)
    cv.rect(6, H - 3, W - 12, 2, red)  # kırmızı su hattı
    # beyaz ana güverte
    cv.box(10, H - 20, W - 20, 10, white)
    # sarı üst salon / köprüüstü
    cv.box(20, H - 30, 46, 10, yellow)
    # pencereler
    for wx in range(24, 62, 8):
        cv.rect(wx, H - 28, 5, 5, (40, 50, 70, 255))
    # baca
    cv.box(42, 6, 8, 16, (40, 40, 44, 255))
    cv.rect(42, 6, 8, 3, (255, 255, 255, 255))  # beyaz şerit
    # baca dumanı
    for i, (dx, dy) in enumerate(((52, 4), (58, 2), (66, 0))):
        cv.box(dx, dy, 4 + i * 2, 4 + i * 2, (220, 220, 225, 200 - i * 40))
    # direk ve Türk bayrağı
    cv.rect(W - 16, H - 36, 1, 20, (60, 60, 60, 255))
    cv.box(W - 24, H - 35, 8, 5, red)
    cv.set(W - 21, H - 33, (255, 255, 255, 255))  # ay-yıldız beyaz nokta
    cv.outline()
    cv.save(name)


def bridge_fisher_gear(name="kopru_balikci"):
    """Balıkçı kovası, oltalar ve tabure."""
    W, H = 34, 38
    cv = Canvas(W, H)
    bucket = hexc("d94036")
    # kova
    cv.box(4, 20, 14, 18, bucket)
    cv.rect(6, 22, 10, 14, sh(bucket, 1.15))
    # kovadaki balık kuyruğu
    cv.set(9, 18, (180, 200, 220, 255))
    cv.set(8, 17, (180, 200, 220, 255))
    cv.set(10, 17, (180, 200, 220, 255))
    # korkuluğa dayalı oltalar
    for i in range(28):
        cv.set(16 + i // 2, 34 - i, (180, 185, 195, 255))
        cv.set(20 + i // 2, 34 - i, (210, 190, 120, 255))
    # küçük balıkçı taburesi
    cv.box(22, 26, 10, 4, hexc("8a5a38"))
    cv.rect(23, 30, 2, 8, INK)
    cv.rect(29, 30, 2, 8, INK)
    cv.outline()
    cv.save(name)


def bridge_seagull(name="kopru_marti"):
    """Uçan martı: beyaz kanatlar, gri uçlar, sarı gaga."""
    W, H = 20, 14
    cv = Canvas(W, H)
    white = (255, 255, 255, 255)
    gray = (160, 165, 175, 255)
    # sol kanat
    cv.rect(1, 4, 3, 2, gray)
    cv.rect(4, 3, 4, 3, white)
    # gövde
    cv.box(8, 5, 6, 4, white)
    # sağ kanat
    cv.rect(14, 3, 4, 3, white)
    cv.rect(17, 4, 3, 2, gray)
    # sarı gaga
    cv.set(11, 9, (240, 180, 40, 255))
    cv.outline()
    cv.save(name)


# ---------------------------------------------------------------- 5. Final / Teras Eşyaları

def terrace_door(name="teras_kapi"):
    """Teras camlı çatı katı kapısı: sıcak oda ışığı, tül perde, kemerli üst cam."""
    W, H = 64, 96
    cv = Canvas(W, H)
    wood = hexc("7a4a2c")
    glass_lit = (255, 240, 190, 255)
    cv.box(0, 0, W, H, wood)
    # iki kanatlı cam kapı
    for side, dx in ((0, 4), (1, W // 2 + 1)):
        dw = W // 2 - 5
        cv.box(dx, 4, dw, H - 6, sh(wood, 0.85))
        # üst cam alanı
        cv.box(dx + 3, 7, dw - 6, 52, glass_lit)
        # tül perde dalgaları
        for yy in range(9, 57):
            for xx in range(dx + 5, dx + dw - 7):
                if (xx + yy // 4) % 6 < 3:
                    cv.set(xx, yy, (255, 255, 245, 255))
        # cam kayıtları (çıta)
        cv.rect(dx + dw // 2 - 1, 7, 2, 52, wood)
        cv.rect(dx + 3, 24, dw - 6, 2, wood)
        cv.rect(dx + 3, 41, dw - 6, 2, wood)
        # alt ahşap panel
        cv.box(dx + 3, 62, dw - 6, H - 70, sh(wood, 1.1))
        cv.rect(dx + 5, 64, dw - 10, H - 74, wood)
        # pirinç kapı kolları (ortada buluşur)
        handle_x = dx + dw - 4 if side == 0 else dx + 2
        cv.box(handle_x, 56, 3, 8, hexc("e5b44a"))
    cv.outline()
    cv.save(name)


def terrace_planter(name="teras_saksi", seed=5):
    """Büyük pişmiş toprak saksı: rengarenk açmış sardunyalar ve güller."""
    W, H = 40, 46
    cv = Canvas(W, H)
    r = random.Random(seed)
    pot = hexc("c4643c")
    # saksı üst bileziği
    cv.box(4, 18, 32, 6, sh(pot, 1.15))
    # saksı gövdesi (aşağı daralır)
    for y in range(24, H):
        t = (y - 24) / (H - 24)
        w = int(28 - 10 * t)
        x = (W - w) // 2
        cv.rect(x, y, w, 1, pot)
        cv.set(x, y, sh(pot, 1.2))
        cv.set(x + w - 1, y, sh(pot, 0.75))
    # yeşil yapraklar kümesi
    for cx, cy in ((14, 12), (26, 12), (20, 6)):
        for yy in range(cy - 6, cy + 7):
            for xx in range(cx - 7, cx + 8):
                if ((xx - cx) / 7) ** 2 + ((yy - cy) / 6) ** 2 <= 1.0:
                    cv.set(xx, yy, hexc("4f9a3e") if yy > cy else hexc("6fc452"))
    # açmış çiçekler (kırmızı, pembe, beyaz)
    flowers = [(10, 8, "e83848"), (18, 4, "f55c88"), (28, 7, "e83848"),
               (14, 14, "ff8ea8"), (24, 13, "ffffff"), (32, 12, "f55c88")]
    for fx, fy, col_hex in flowers:
        c = hexc(col_hex)
        cv.box(fx - 2, fy - 2, 5, 5, c)
        cv.set(fx, fy, (255, 230, 100, 255))  # orta sarı tohum
    cv.outline()
    cv.save(name)


def terrace_lantern(name="teras_lamba"):
    """Teras feneri / aplik: sıcak amber ışık saçar."""
    W, H = 22, 78
    cv = Canvas(W, H)
    iron = hexc("2b2830")
    cv.box(4, 70, 14, 8, iron)
    cv.box(9, 24, 4, 46, iron)
    cv.rect(9, 24, 1, 46, sh(iron, 1.3))
    # fener gövdesi
    cv.box(3, 8, 16, 16, iron)
    cv.rect(5, 10, 12, 12, (255, 200, 90, 255))
    cv.rect(7, 12, 8, 8, (255, 240, 180, 255))
    cv.box(1, 4, 20, 4, iron)
    cv.set(10, 1, sh(iron, 1.4))
    cv.outline()
    cv.save(name)


def terrace_skyline(name="teras_istanbul"):
    """Uzakta gün batımında İstanbul tarihi yarımada silüeti (Haliç / Boğaz üzerinden)."""
    W, H = 220, 80
    cv = Canvas(W, H)
    col = hexc("5a4266")  # gün batımı mora çalan siluet
    hi = hexc("8a668e")
    water = hexc("945a6c")
    # cami kubbeleri ve minareler
    # Cami 1 (Süleymaniye tarzı, solda)
    for yy in range(24, 52):
        for xx in range(40, 80):
            if ((xx - 60) / 20) ** 2 + ((yy - 52) / 24) ** 2 <= 1.0:
                cv.set(xx, yy, col)
    cv.rect(59, 18, 3, 6, col)
    # minareler
    for mx in (34, 44, 76, 86):
        cv.box(mx - 1, 6, 3, 56, col)
        cv.box(mx - 2, 18, 5, 2, hi)
        cv.box(mx - 2, 30, 5, 2, hi)
        cv.set(mx, 4, col)
    # Galata kulesi (sağda)
    gx = 160
    cv.box(gx - 8, 22, 16, 44, col)
    cv.box(gx - 10, 20, 20, 4, hi)
    # konik külah
    for i in range(12):
        w = max(1, 8 - i * 8 // 12)
        cv.rect(gx - w, 8 + i, w * 2 + 1, 1, col)
    cv.set(gx, 6, col)
    # binalar / tepeler silüeti
    r = random.Random(7)
    for x in range(W):
        h = int(24 + 10 * r.random() + 6 * ((x - 110) / 110) ** 2)
        for y in range(H - 14 - h, H - 14):
            cv.set(x, y, col)
            # pencerelerde yanan sarı ışıklar
            if y > H - 32 and r.random() < 0.04:
                cv.set(x, y, (255, 220, 120, 255))
    # Boğaz suyu yansıması
    for y in range(H - 14, H):
        for x in range(W):
            c = water
            if (x + y * 3) % 8 < 3:
                c = sh(water, 1.15)
            cv.set(x, y, c)
    cv.outline()
    cv.save(name)


if __name__ == "__main__":
    window("y_pencere")
    bed("y_yatak")

    # 1. Apartman
    apt_door("apt_kapi")
    apt_mailboxes("apt_posta")
    apt_notice_board("apt_pano")
    apt_intercom("apt_zil")
    apt_lamp("apt_lamba")

    # 2. Park
    park_bush("park_cali")
    park_lilies("park_nilufer")
    park_fence("park_cit")
    park_lamp("park_lamba")

    # 3. Metro
    metro_train("metro_vagon")
    metro_turnstile("metro_turnike")
    metro_column("metro_kolon")

    # 4. Köprü
    bridge_mosque("kopru_cami")
    bridge_steamboat("kopru_vapur")
    bridge_fisher_gear("kopru_balikci")
    bridge_seagull("kopru_marti")

    # 5. Final
    terrace_door("teras_kapi")
    terrace_planter("teras_saksi")
    terrace_lantern("teras_lamba")
    terrace_skyline("teras_istanbul")

    print("Sahne eşyaları başarıyla üretildi!")

