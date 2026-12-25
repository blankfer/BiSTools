"""The phone's own small shapes (24 Dec 2026, Arn: "no more jagged lines", "more cleaner look").

  python dev/phoneart.py      -> Media/Phone/*.tga

The game's round picture has black hidden in its soft edge (a dotted rim on a light page) and was squeezed far too much. These are
white all over, soft by their alpha alone, and come in sizes: the kit takes the one next above what it needs (never squeezed more
than two to one, so an edge stays smooth). New files = a full restart of the game.
"""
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


def battery(d, s):
    d.rounded_rectangle([0, s(1), s(57), s(31)], s(9), fill=255)
    d.pieslice([s(54.5), s(10.5), s(63.5), s(21.5)], 270, 90, fill=255)


def main():
    os.makedirs(OUT, exist_ok=True)
    art = {"Disc%d" % n: disc(n) for n in (16, 32, 64, 128)}
    art.update({"Wifi%d" % n: wifi(n) for n in range(4)})
    art["Bed"], art["Battery"] = draw(32, 32, bed), draw(64, 32, battery)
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
