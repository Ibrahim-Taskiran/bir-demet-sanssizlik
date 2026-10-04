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


if __name__ == "__main__":
    window("y_pencere")
    bed("y_yatak")
