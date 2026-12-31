"""PixelifySans -> PixelifyOkunur: birbirine karışan harfler (B/G, S/5, E/e, Z/2...) yeniden çizilir.
Aksanlı harfler (ş, ğ, é...) bu gliflerden bileşik olduğu için kendiliğinden düzelir."""
import sys
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont
from fontTools.ttLib.tables.TupleVariation import TupleVariation

from build_oklar import outline

GLYPHS = {
    "B": "####. #...# #...# ####. #...# #...# ####.",
    "C": ".#### #.... #.... #.... #.... #.... .####",
    "D": "####. #...# #...# #...# #...# #...# ####.",
    "E": "##### #.... #.... ####. #.... #.... #####",
    "F": "##### #.... #.... ####. #.... #.... #....",
    "G": ".###. #...# #.... #.### #...# #...# .###.",
    "J": "..### ...#. ...#. ...#. ...#. #..#. .##..",
    "P": "####. #...# #...# ####. #.... #.... #....",
    "R": "####. #...# #...# ####. #.#.. #..#. #...#",
    "S": ".#### #.... #.... .###. ....# ....# ####.",
    "T": "##### ..#.. ..#.. ..#.. ..#.. ..#.. ..#..",
    "Z": "##### ....# ...#. ..#.. .#... #.... #####",
    "a": ".###. ....# .#### #...# .####",
    "c": ".#### #.... #.... #.... .####",
    "e": ".###. #...# ##### #.... .####",
    "f": "..## .#.. #### .#.. .#.. .#.. .#..",
    "j": "..# ... ..# ..# ..# ..# ..# #.# .#.",
    "r": "#.##. ##..# #.... #.... #....",
    "s": ".#### #.... .###. ....# ####.",
    "t": ".#.. .#.. #### .#.. .#.. .#.. ..##",
    "(": ".# #. #. #. #. #. .#",
    ")": "#. .# .# .# .# .# #.",
    "2": ".###. #...# ....# ..##. .#... #.... #####",
    "3": "####. ....# ....# .###. ....# ....# ####.",
    "5": "##### #.... ####. ....# ....# #...# .###.",
    "7": "##### ....# ...#. ...#. ..#.. ..#.. ..#..",
    "8": ".###. #...# #...# .###. #...# #...# .###.",
}
# Taban çizgisinin altına inenler (piksel)
BASE = {"j": -2}
# Özgün ızgara: (x başı, x adımı, y başı, y adımı, kenar payı x, kenar payı y)
REGULAR = (65, 91, -7, 90.5, 5, 5)
BOLD = (80.25, 88.5, 14.25, 85.5, 19.25, 25.25)
SIDE, STEP, BOLD_EXTRA = 131, 91, 17


def place(contour, m):
    """Izgara köşelerini birime çevirir; her köşe dışa doğru kenar payı kadar kayar."""
    x0, sx, y0, sy, ex, ey = m
    out = []
    n = len(contour)
    for i, (x, y) in enumerate(contour):
        dx = dy = 0
        for a, b in ((contour[i - 1], (x, y)), ((x, y), contour[(i + 1) % n])):
            if a[0] == b[0]:
                dx = -1 if b[1] > a[1] else 1
            else:
                dy = 1 if b[0] > a[0] else -1
        out.append((round(x0 + x * sx + dx * ex), round(y0 + y * sy + dy * ey)))
    return out


def main(src, dst):
    f = TTFont(src)
    cmap, glyf = f.getBestCmap(), f["glyf"]
    for ch, rows in GLYPHS.items():
        name = cmap[ord(ch)]
        contours, w = outline(rows.split(), BASE.get(ch, 0))
        pen = TTGlyphPen(None)
        deltas = []
        for c in contours:
            reg = place(c, REGULAR)
            pen.moveTo(reg[0])
            for p in reg[1:]:
                pen.lineTo(p)
            pen.closePath()
            deltas += [(b[0] - r[0], b[1] - r[1]) for r, b in zip(reg, place(c, BOLD))]
        g = pen.glyph()
        g.recalcBounds(glyf)
        glyf[name] = g
        f["hmtx"][name] = (SIDE + STEP * w, g.xMin)
        f["gvar"].variations[name] = [TupleVariation({"wght": (0, 1, 1)}, deltas + [(0, 0), (BOLD_EXTRA, 0), (0, 0), (0, 0)])]
    # hazır "fi"/"fl" birleşikleri eski harfi getirir ("fincan" -> "Ancan"): kapat
    for fr in f["GSUB"].table.FeatureList.FeatureRecord:
        if fr.FeatureTag == "liga":
            fr.Feature.LookupListIndex, fr.Feature.LookupCount = [], 0
    for rec in f["name"].names:
        if rec.nameID in (1, 3, 4, 6, 16):
            rec.string = rec.toUnicode().replace("Pixelify Sans", "Pixelify Okunur").replace("PixelifySans", "PixelifyOkunur")
        elif rec.nameID == 5:
            rec.string = rec.toUnicode() + "; modified from Pixelify Sans (%s)" % "".join(GLYPHS)
    f.save(dst)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
