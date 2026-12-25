"""The phone's own small shapes (24 Dec 2026, Arn: "no more jagged lines", "more cleaner look").

  python dev/phoneart.py      -> Media/Phone/*.tga

The game's round picture has black hidden in its soft edge (a dotted rim on a light page) and was squeezed far too much. These are
white all over, soft by their alpha alone, and come in sizes: the kit takes the one next above what it needs (never squeezed more
than two to one, so an edge stays smooth). New files = a full restart of the game.
"""
import math
import os
import sys

from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "Media", "Phone")
SS = 8


def white(alpha):
    im = Image.new("RGBA", alpha.size, (255, 255, 255, 0))
    im.putalpha(alpha)
    return im


def draw(w, h, fn):
    a = Image.new("L", (w * SS, h * SS), 0)
    fn(ImageDraw.Draw(a), lambda v: v * SS)
    return white(a.resize((w, h), Image.BOX))


def disc(size):
    return draw(size, size, lambda d, s: d.ellipse([0, 0, s(size) - 1, s(size) - 1], fill=255))


def wifi(lit):
    def go(d, s):
        cx, cy = 16, 26.5
        for k, r in enumerate((8.5, 15, 21.5)):
            d.arc([s(cx - r), s(cy - r), s(cx + r), s(cy + r)], 225, 315, fill=255 if k < lit else 80, width=int(s(3.6)))
        d.ellipse([s(cx - 2.6), s(cy - 3.6), s(cx + 2.6), s(cy + 1.6)], fill=255 if lit else 80)
    return draw(32, 32, go)


def bed(d, s):
    d.rounded_rectangle([s(1), s(6), s(4.4), s(27)], s(1.7), fill=255)          # headboard
    d.rounded_rectangle([s(1), s(17), s(31), s(23)], s(1.5), fill=255)          # mattress
    d.rounded_rectangle([s(6.4), s(11), s(14.4), s(15.4)], s(2), fill=255)      # pillow
    d.rounded_rectangle([s(27.6), s(17), s(31), s(27)], s(1.7), fill=255)       # foot


def link(d, s):
    """Two links of a chain, one through the other (the sign of a linked phone)."""
    a, b, r, w = (1.6, 5.6, 21, 19.6), (11, 12.4, 30.4, 26.4), 7, 3.4

    def one(q, grow=0.0, fill=255):
        d.rounded_rectangle([s(q[0] - grow), s(q[1] - grow), s(q[2] + grow), s(q[3] + grow)], s(r + grow), outline=fill, width=int(s(w + 2 * grow)))
    one(a)
    one(b, 1.5, 0)
    one(b)
    # the first one goes over at its right end
    im, box = Image.new("L", (s(32), s(32)), 0), [int(s(v)) for v in (16, 8, 24, 17.2)]
    p = ImageDraw.Draw(im)
    for grow, fill in ((1.5, 1), (0, 255)):
        p.rounded_rectangle([s(a[0] - grow), s(a[1] - grow), s(a[2] + grow), s(a[3] + grow)], s(r + grow), outline=fill, width=int(s(w + 2 * grow)))
    part = im.crop(box)
    d.bitmap(box[:2], part.point(lambda v: 255 if v else 0), fill=0)
    d.bitmap(box[:2], part.point(lambda v: 255 if v > 1 else 0), fill=255)


def battery(d, s):
    d.rounded_rectangle([0, s(1), s(57), s(31)], s(9), fill=255)
    d.pieslice([s(54.5), s(10.5), s(63.5), s(21.5)], 270, 90, fill=255)

# THE SIGNS of the apps in the bar at the foot (24 Dec 2026, Arn: "need these to look like tabs or something maybe something like this"): one hand, lines
# 2 thick with round ends on a square of 24, white; the kit gives them their ink. A new tool in Tools/Families.lua gets one here.
class Pen:
    def __init__(self, d, s):
        self.d, self.k = d, s(32) / 24.0

    def line(self, *pts, w=2.0, shut=False):
        p = [(x * self.k, y * self.k) for x, y in pts]
        if shut:
            p.append(p[0])
        self.d.line(p, fill=255, width=round(w * self.k))
        for x, y in p:
            r = w * self.k / 2
            self.d.ellipse([x - r, y - r, x + r, y + r], fill=255)

    def arc(self, cx, cy, rx, a=0, b=360, ry=None, w=2.0):
        n, ry = 40, ry or rx
        self.line(*[(cx + rx * math.cos(math.radians(a + (b - a) * i / n)), cy + ry * math.sin(math.radians(a + (b - a) * i / n))) for i in range(n + 1)], w=w)

    def dot(self, x, y, r=1.4):
        self.d.ellipse([(x - r) * self.k, (y - r) * self.k, (x + r) * self.k, (y + r) * self.k], fill=255)

    def solid(self, *pts):
        self.d.polygon([(x * self.k, y * self.k) for x, y in pts], fill=255)


SIGNS = {
    "Nav": lambda p: p.line((3, 11), (21, 3), (13, 21), (11, 13), shut=True),
    "Rides": lambda p: (p.arc(12, 9, 9.5, ry=5), p.line((8.5, 14), (9.5, 19), (14.5, 19), (15.5, 14)), p.line((2.5, 9), (21.5, 9), w=1.4)),
    "Farm": lambda p: (p.arc(12, 12, 7), p.dot(12, 12, 1.8), *[p.line(a, b) for a, b in (((12, 2), (12, 5)), ((12, 19), (12, 22)), ((2, 12), (5, 12)), ((19, 12), (22, 12)))]),
    "Map": lambda p: (p.line((3, 6), (9, 3.5), (15, 6), (21, 3.5), (21, 18), (15, 20.5), (9, 18), (3, 20.5), shut=True), p.line((9, 3.5), (9, 18)), p.line((15, 6), (15, 20.5))),
    "Shop": lambda p: (p.line((4.5, 8), (19.5, 8), (20.5, 21), (3.5, 21), shut=True), p.arc(12, 8, 4, 180, 360, ry=5), p.line((8, 8), (8, 11)), p.line((16, 8), (16, 11))),
    "Recipes": lambda p: (p.line((12, 6), (8, 4), (2.5, 4), (2.5, 18), (8, 18), (12, 20.5), (16, 18), (21.5, 18), (21.5, 4), (16, 4), shut=True), p.line((12, 6), (12, 20))),
    "Flipper": lambda p: (p.line((4, 8), (20, 8), (16, 4)), p.line((20, 8), (16, 12), w=0.1), p.line((20, 16), (4, 16), (8, 12)), p.line((4, 16), (8, 20))),
    "Processing": lambda p: (p.line((10, 4), (12, 10), (18, 12), (12, 14), (10, 20), (8, 14), (2, 12), (8, 10), shut=True), p.line((19, 3), (19, 7)), p.line((17, 5), (21, 5)), p.dot(19.5, 19)),
    "Bosses": lambda p: (p.arc(12, 10.5, 8, 150, 390), p.line((5.1, 14.5), (8, 17), (8, 21), (16, 21), (16, 17), (18.9, 14.5)), p.dot(9, 11.5, 2), p.dot(15, 11.5, 2), p.line((12, 18), (12, 21), w=1.6)),
    "Run": lambda p: (p.arc(12, 13.5, 8), p.line((12, 9), (12, 13.5), (15, 15.5)), p.line((9.5, 2.5), (14.5, 2.5)), p.line((12, 2.5), (12, 5))),
    "Codex": lambda p: (p.line((5, 3), (19, 3), (19, 21), (5, 21), shut=True), p.line((9, 3), (9, 21), w=1.6), p.line((12.5, 8), (15.5, 8)), p.line((12.5, 12), (15.5, 12))),
    "Party": lambda p: (p.arc(9, 8, 3.6), p.arc(9, 21, 6.5, 180, 360, ry=6.5), p.arc(16.2, 8.2, 3, 250, 440), p.arc(16, 20.5, 5.5, 280, 360, ry=6.5)),
    "Summon": lambda p: (p.line((4, 21), (4, 11)), p.arc(12, 11, 8, 180, 360), p.line((20, 11), (20, 21)), p.line((2, 21), (22, 21)), p.line((12, 9), (12, 16.5)), p.line((8.8, 13.5), (12, 16.8), (15.2, 13.5))),
    "Social": lambda p: (p.arc(12, 12, 9), p.dot(8.8, 9.8, 1.5), p.dot(15.2, 9.8, 1.5), p.arc(12, 13, 4.4, 20, 160)),
    "Phone": lambda p: p.line((6.5, 3), (9.5, 7.5), (7.7, 10), (14, 16.3), (16.5, 14.5), (21, 17.5), (18.5, 21), (14, 20.5), (7.5, 16), (3.5, 9.5), (3, 5.5), shut=True),
    "Consumes": lambda p: (p.line((9, 3), (15, 3)), p.line((10, 3), (10, 9), (3.8, 20.5), (20.2, 20.5), (14, 9), (14, 3)), p.line((6.6, 15.5), (17.4, 15.5))),
    "XP": lambda p: p.line(*[(12 + (9.5 if i % 2 == 0 else 4.2) * math.sin(math.pi * i / 5), 12.6 - (9.5 if i % 2 == 0 else 4.2) * math.cos(math.pi * i / 5)) for i in range(10)], shut=True),
    "Recap": lambda p: (p.line((5, 21), (5, 10)), p.arc(12, 10, 7, 180, 360), p.line((19, 10), (19, 21)), p.line((2.5, 21), (21.5, 21)), p.line((12, 8), (12, 16)), p.line((9, 11), (15, 11))),
    "PvP": lambda p: (p.line((4, 3.5), (18, 17.5)), p.line((20, 3.5), (6, 17.5)), p.line((14.5, 20), (20.5, 14)), p.line((9.5, 20), (3.5, 14)), p.line((17.5, 17), (20.5, 20.5)), p.line((6.5, 17), (3.5, 20.5))),
    "BG": lambda p: (p.line((5, 2.5), (5, 21.5)), p.line((5, 4), (11, 4), (13, 6), (20, 6), (17.5, 10), (20, 14), (12, 14), (10, 12.5), (5, 12.5))),
    "Rivals": lambda p: (p.arc(12, 19, 12, 222, 318, ry=12.5), p.arc(12, 5, 12, 42, 138, ry=12.5), p.arc(12, 12, 3.2), p.dot(12, 12, 1.2)),
    "Totems": lambda p: (p.line((7, 2.5), (17, 2.5), (17, 21.5), (7, 21.5), shut=True), p.line((7, 12), (17, 12)), p.dot(10, 7), p.dot(14, 7), p.line((10, 16.8), (14, 16.8)), p.line((7, 7), (3, 4.5)), p.line((17, 7), (21, 4.5))),
    "Windfury": lambda p: (p.line((2.5, 9), (13, 9)), p.arc(13, 6, 3, 210, 450), p.line((2.5, 13), (18, 13)), p.arc(18, 10, 3, 210, 450), p.line((5, 17), (12, 17)), p.arc(12, 19.2, 2.2, 270, 480)),
    "Innervate": lambda p: p.line((13.5, 2.5), (4.5, 13.5), (11, 13.5), (10, 21.5), (19.5, 10), (12.5, 10), shut=True),
}


def sign(fn):
    return draw(32, 32, lambda d, s: fn(Pen(d, s)))


def main():
    os.makedirs(OUT, exist_ok=True)
    art = {"Disc%d" % n: disc(n) for n in (16, 32, 64, 128)}
    art.update({"Wifi%d" % n: wifi(n) for n in range(4)})
    art["Bed"], art["Battery"], art["Link"] = draw(32, 32, bed), draw(64, 32, battery), draw(32, 32, link)
    art.update({"Sign" + n: sign(fn) for n, fn in SIGNS.items()})
    for name, im in art.items():
        im.save(os.path.join(OUT, name + ".tga"))
    # REAL VECTORS (Arn: "there is no like vector image thing in wow"): the client has Texture:SetSVG since 2026, nobody says what it takes
    # from an addon. One small file to find out with; the phone moves over when it has been seen drawn.
    with open(os.path.join(OUT, "Test.svg"), "w", newline="\n") as f:
        f.write('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64"><circle cx="32" cy="32" r="30" fill="#ffffff"/>'
                '<path d="M18 33 L28 43 L46 22" fill="none" stroke="#000000" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/></svg>\n')
    if len(sys.argv) > 1:                                    # a look at them, as big as they stand on the screen, and blown up
        sheet = Image.new("RGB", (900, 260), (40, 44, 52))
        x = 10
        for name, im in art.items():
            half = im.resize((im.width // 2, im.height // 2), Image.BILINEAR)
            sheet.paste(half, (x, 10), half)
            big = half.resize((min(half.width * 6, 120), min(half.height * 6, 120)), 0)
            sheet.paste(big, (x, 100), big)
            x += max(big.width, 40) + 10
            if x > 780:
                break
        sheet.save(sys.argv[1])
    print(", ".join(sorted(art)))


if __name__ == "__main__":
    main()
