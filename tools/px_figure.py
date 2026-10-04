"""Ayakta duran figür önizlemesi."""
import sys
from PIL import Image
sys.path.insert(0, "tools")
from px_preview import load, img, PAL

parts = load("assets/px/person.txt")


def put(base, name, at, pal, dark=False):
    p = parts[name]
    im = img(p, pal)
    if dark:
        px = im.load()
        for y in range(im.height):
            for x in range(im.width):
                r, g, b, a = px[x, y]
                px[x, y] = (int(r * .8), int(g * .8), int(b * .8), a)
    base.alpha_composite(im, (at[0] - p["pivot"][0], at[1] - p["pivot"][1]))


def figure(torso, pal, dx=0):
    b = Image.new("RGBA", (40, 64), (0, 0, 0, 0))
    o = (20 + dx, 33)
    O = lambda x, y: (o[0] + x, o[1] + y)
    put(b, "arm_up", O(-2, -10), pal, True); put(b, "arm_lo", O(-2, -3), pal, True)
    put(b, "leg_up", O(-2, 5), pal, True); put(b, "leg_lo", O(-2, 15), pal, True)
    put(b, "leg_up", O(1, 5), pal); put(b, "leg_lo", O(1, 15), pal)
    put(b, torso, O(0, 0), pal)
    put(b, "head_short", O(0, -21), pal); put(b, "eyes_open", O(0, -21), pal)
    put(b, "arm_up", O(2, -10), pal); put(b, "arm_lo", O(2, -3), pal)
    return b


if __name__ == "__main__":
    S = 8
    suit = dict(PAL, C=(44, 53, 80), c=(28, 34, 54), l=(70, 80, 110), P=(38, 46, 70), p=(26, 30, 48), q=(38, 46, 70), F=(26, 20, 28), f=(10, 8, 12))
    plain = dict(PAL, C=(240, 138, 60), c=(196, 100, 40), P=(52, 80, 122), p=(36, 56, 90), q=(52, 80, 122), F=(43, 34, 51), f=(20, 16, 24))
    out = Image.new("RGBA", (130, 66), (225, 215, 200, 255))
    for i, (t, pal) in enumerate([("torso_pj", PAL), ("torso_suit", suit), ("torso_plain", plain)]):
        out.alpha_composite(figure(t, pal), (i * 42, 1))
    out.resize((out.width * S, out.height * S), Image.NEAREST).save(sys.argv[1])
