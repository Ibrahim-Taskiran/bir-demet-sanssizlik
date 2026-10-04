"""assets/px/person.txt parçalarını büyütülmüş önizleme olarak çizer."""
import sys
from PIL import Image

PAL = {"o": (36, 26, 34), "H": (110, 66, 38), "h": (150, 98, 58), "d": (70, 40, 26),
       "S": (242, 194, 155), "s": (214, 158, 122), "k": (232, 140, 120),
       "C": (143, 184, 232), "c": (104, 140, 196), "l": (214, 232, 250),
       "P": (143, 184, 232), "p": (104, 140, 196), "q": (214, 232, 250),
       "F": (160, 105, 74), "f": (110, 68, 48), "e": (36, 26, 34), "w": (255, 255, 255),
       "m": (160, 72, 72), "W": (245, 245, 240), "R": (214, 51, 74), "r": (150, 30, 50), "Y": (224, 180, 74)}


def load(path):
    parts, cur = {}, None
    for line in open(path, encoding="utf-8"):
        line = line.rstrip("\n")
        if line.startswith("#") or not line.strip():
            continue
        if line.startswith("="):
            n, px, py = line[1:].split()
            cur = parts[n] = {"pivot": (int(px), int(py)), "rows": []}
        else:
            cur["rows"].append(line)
    return parts


def img(part, pal=PAL):
    rows = part["rows"]
    w = max(len(r) for r in rows)
    im = Image.new("RGBA", (w, len(rows)), (0, 0, 0, 0))
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch in pal:
                im.putpixel((x, y), pal[ch] + (255,))
    return im


if __name__ == "__main__":
    parts = load("assets/px/person.txt")
    layers = sys.argv[1].split("+")
    S = 14
    base = Image.new("RGBA", (24, 24), (225, 215, 200, 255))
    for l in layers:
        p = parts[l]
        im = img(p)
        base.alpha_composite(im, (12 - p["pivot"][0], 12 - p["pivot"][1]))
    base.resize((24 * S, 24 * S), Image.NEAREST).save(sys.argv[2])
