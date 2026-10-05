"""Tiny5 -> Tiny5Oklar: ok glifleri (U+2190-2193) daha okunur piksel oklarla değiştirilir."""
import sys
from fontTools.ttLib import TTFont
from fontTools.pens.ttGlyphPen import TTGlyphPen

PX = 128
# satırlar yukarıdan aşağı; son satırın tabanı = base_row (piksel cinsinden y)
ARROWS = {
    0x2190: (["..#....",
              ".##....",
              "#######",
              ".##....",
              "..#...."], 0),
    0x2192: (["....#..",
              "....##.",
              "#######",
              "....##.",
              "....#.."], 0),
    0x2191: (["..#..",
              ".###.",
              "#####",
              "..#..",
              "..#..",
              "..#..",
              "..#.."], -1),
    0x2193: (["..#..",
              "..#..",
              "..#..",
              "..#..",
              "#####",
              ".###.",
              "..#.."], -1),
}


def outline(rows, base):
    h = len(rows)
    cells = set()
    for r, line in enumerate(rows):
        for c, ch in enumerate(line):
            if ch == "#":
                cells.add((c, base + (h - 1 - r)))
    edges = {}
    for (x, y) in cells:
        # saat yönü (y yukarı): sol kenar yukarı, üst sağa, sağ aşağı, alt sola
        for a, b in [((x, y), (x, y + 1)), ((x, y + 1), (x + 1, y + 1)),
                     ((x + 1, y + 1), (x + 1, y)), ((x + 1, y), (x, y))]:
            if (b, a) in edges:
                del edges[(b, a)]
            else:
                edges[(a, b)] = True
    nxt = {}
    for a, b in edges:
        nxt.setdefault(a, []).append(b)
    contours = []
    while nxt:
        start = next(iter(nxt))
        pts = [start]
        cur = start
        while True:
            b = nxt[cur].pop()
            if not nxt[cur]:
                del nxt[cur]
            if b == start:
                break
            pts.append(b)
            cur = b
        # eşdoğrusal noktaları at
        clean = []
        n = len(pts)
        for i in range(n):
            p0, p1, p2 = pts[i - 1], pts[i], pts[(i + 1) % n]
            if (p1[0] - p0[0]) * (p2[1] - p1[1]) - (p1[1] - p0[1]) * (p2[0] - p1[0]) != 0:
                clean.append(p1)
        contours.append(clean)
    return contours, max(len(l) for l in rows)


def main(src, dst):
    f = TTFont(src)
    cmap = f.getBestCmap()
    glyf = f["glyf"]
    for cp, (rows, base) in ARROWS.items():
        name = cmap[cp]
        contours, w = outline(rows, base)
        pen = TTGlyphPen(None)
        for c in contours:
            pen.moveTo((c[0][0] * PX, c[0][1] * PX))
            for p in c[1:]:
                pen.lineTo((p[0] * PX, p[1] * PX))
            pen.closePath()
        g = pen.glyph()
        g.recalcBounds(glyf)
        glyf[name] = g
        f["hmtx"][name] = ((w + 1) * PX, g.xMin)
    names = {1: "Tiny5 Oklar", 3: "Tiny5Oklar-Regular;modified", 4: "Tiny5 Oklar Regular", 6: "Tiny5Oklar-Regular", 16: "Tiny5 Oklar"}
    for rec in f["name"].names:
        if rec.nameID in names:
            rec.string = names[rec.nameID]
        elif rec.nameID == 5:
            rec.string = rec.toUnicode() + "; modified from Tiny5 (arrow glyphs U+2190-2193)"
    f.save(dst)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
