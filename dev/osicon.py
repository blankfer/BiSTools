"""The icon of BiS>OS (25 Dec 2026, Arn: "do the whole rename of bis tools to bis os ... the icon, the mini map button").

  python dev/osicon.py <folder with the paintings> [out folder for the big ones]      -> Media/OS.tga (AddOns list, the store), Media/OSMini.tga (the minimap)

A phone with a painting on its screen and the prompt on it. Drawn, not painted: it has to read at 18 dots across. The paintings are not in the
repo (BiSShell/dev/art, as in wallart.py). New files = a full restart of the game.
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
S = 1024
PURPLE, DEEP, WHITE = (185, 128, 255), (32, 16, 62), (255, 255, 255)


def cover(im, w, h, fx=0.5, fy=0.5, zoom=1.0):
    k = max(w / im.width, h / im.height) * zoom
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    x, y = round((im.width - w) * fx), round((im.height - h) * fy)
    return im.crop((x, y, x + w, y + h))


def rounded(w, h, r):
    m = Image.new("L", (w, h), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, w - 1, h - 1], r, fill=255)
    return m


def fall(top, foot, w=S, h=S):
    im = Image.new("RGB", (1, h))
    for y in range(h):
        t = y / (h - 1)
        im.putpixel((0, y), tuple(round(a + (b - a) * t) for a, b in zip(top, foot)))
    return im.resize((w, h))


def chevron(im, cx, cy, high, thick, ink=WHITE, line=None, glow=0):
    """the > of BiS>, round ends; `line` = the _ that waits beside it"""
    half, deep = high / 2, high * 0.46
    pts = [(cx - deep / 2, cy - half), (cx + deep / 2, cy), (cx - deep / 2, cy + half)]
    top = Image.new("RGBA", im.size, ink + (0,))
    d = ImageDraw.Draw(top)

    def draw(d, extra=0):
        t = thick + extra
        d.line(pts, fill=ink + (255,), width=round(t), joint="curve")
        for x, y in pts:
            d.ellipse([x - t / 2, y - t / 2, x + t / 2, y + t / 2], fill=ink + (255,))
        if line:
            d.rounded_rectangle([cx + deep / 2 + thick * 0.5, cy + half - thick / 2, cx + deep / 2 + thick * 0.5 + line, cy + half + thick / 2], thick / 2, fill=ink + (255,))
    draw(d)
    if glow:
        dark = Image.new("RGBA", im.size, (10, 4, 26, 0))
        dark.putalpha(top.getchannel("A").filter(ImageFilter.GaussianBlur(glow)).point(lambda v: min(255, int(v * 1.5))))
        im.alpha_composite(dark)
    im.alpha_composite(top)


def phone(im, paint, w, h, cx=S / 2, cy=S / 2, edge=0.075, fx=0.5, fy=0.4, zoom=1.0, dim=0.25, pill=True):
    x, y, e = round(cx - w / 2), round(cy - h / 2), round(w * edge)
    r = round(w * 0.2)
    im.paste((8, 7, 12), (x, y), rounded(w, h, r))
    sw, sh = w - 2 * e, h - 2 * e
    scr = cover(paint, sw, sh, fx, fy, zoom)
    scr = Image.blend(scr, Image.new("RGB", scr.size, DEEP), dim)
    im.paste(scr, (x + e, y + e), rounded(sw, sh, r - e))
    if pill:
        pw, ph = round(w * 0.3), round(w * 0.085)
        im.paste((8, 7, 12), (round(cx - pw / 2), y + e + round(w * 0.05)), rounded(pw, ph, ph // 2))


def tile(ground):
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    im.paste(ground.convert("RGBA"), (0, 0), rounded(S, S, 224))
    return im


def options(src):
    """the four he was shown; a = the one that is built in"""
    p = lambda f: Image.open(os.path.join(src, f)).convert("RGB")
    out = {}
    # A: a phone on purple, the painting on its screen, the prompt
    im = tile(fall((205, 158, 255), (92, 44, 168)))
    phone(im, p("road.png"), 520, 860, fy=0.45, dim=0.3)
    chevron(im, S / 2, S / 2 + 30, 250, 84, glow=26)
    out["a"] = im
    # B: the painting fills the tile, only the prompt on it
    im = tile(Image.blend(cover(p("road.png"), S, S, 0.5, 0.35), Image.new("RGB", (S, S), DEEP), 0.3))
    chevron(im, S / 2 - 120, S / 2, 430, 128, line=250, glow=40)
    out["b"] = im
    # C: the phone fills it, night purple behind
    im = tile(fall((58, 34, 104), (18, 10, 36)))
    phone(im, p("fire.png"), 560, 900, fy=0.5, dim=0.12)
    chevron(im, S / 2, S / 2 + 30, 270, 92, ink=PURPLE, glow=30)
    out["c"] = im
    # D: no painting: the cleanest one
    im = tile(fall((198, 146, 255), (104, 54, 190)))
    phone(im, fall((46, 28, 84), (20, 12, 40)), 540, 880, dim=0)
    chevron(im, S / 2, S / 2 + 30, 270, 92)
    out["d"] = im
    return out


def tga(im, path):
    a = im.convert("RGBA")
    px = a.tobytes("raw", "BGRA")
    with open(path, "wb") as f:
        f.write(bytes([0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0]) + a.width.to_bytes(2, "little") + a.height.to_bytes(2, "little") + bytes([32, 0x28]) + px)


def clean(im, n):
    """small, and no dark in the soft edge: the see-through dots keep the colour of the tile"""
    a = im.resize((n, n), Image.LANCZOS)
    ground = fall((205, 158, 255), (92, 44, 168), n, n).convert("RGBA")
    ground.alpha_composite(im.resize((n, n), Image.LANCZOS))
    ground.putalpha(a.getchannel("A"))
    return ground


def mini(paint):
    """the minimap's: round, the phone bigger, fewer things on it"""
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    m = Image.new("L", (S, S), 0)
    ImageDraw.Draw(m).ellipse([0, 0, S - 1, S - 1], fill=255)
    im.paste(fall((205, 158, 255), (92, 44, 168)).convert("RGBA"), (0, 0), m)
    phone(im, paint, 520, 820, fy=0.45, dim=0.3, pill=False)
    chevron(im, S / 2 + 10, S / 2, 300, 112, glow=26)
    return im


def body(src):
    """the phone on the options page, 1 : 2: the road at sunset, locked; the time is put on it by the game"""
    w, h, e = 1024, 2048, 40
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    im.paste((58, 54, 70, 255), (0, 0), rounded(w, h, 170))
    im.paste((6, 5, 9, 255), (6, 6), rounded(w - 12, h - 12, 165))
    sw, sh = w - 2 * e, h - 2 * e
    scr = cover(Image.open(os.path.join(src, "road.png")).convert("RGB"), sw, sh, 0.5, 0.5).convert("RGBA")
    bal = Image.open(os.path.join(src, "balloon.png")).convert("RGBA")
    bw = round(sw * 0.24)
    bal = bal.resize((bw, round(bal.height * bw / bal.width)), Image.LANCZOS)
    scr.alpha_composite(bal, (round(sw * 0.62), round(sh * 0.34)))
    im.paste(scr, (e, e), rounded(sw, sh, 134))
    d = ImageDraw.Draw(im)
    d.rounded_rectangle([w / 2 - 150, e + 36, w / 2 + 150, e + 118], 41, fill=(6, 5, 9, 255))
    d.rounded_rectangle([w / 2 - 170, h - e - 44, w / 2 + 170, h - e - 30], 7, fill=(255, 255, 255, 235))
    return im.resize((512, 1024), Image.LANCZOS)


if __name__ == "__main__":
    src = sys.argv[1]
    road = Image.open(os.path.join(src, "road.png")).convert("RGB")
    big = tile(fall((205, 158, 255), (92, 44, 168)))
    phone(big, road, 520, 860, fy=0.45, dim=0.3)
    chevron(big, S / 2, S / 2 + 30, 250, 84, glow=26)
    for name, im, n in (("OS", big, 64), ("OSBig", big, 128), ("OSMini", mini(road), 32)):
        tga(clean(im, n), os.path.join(HERE, "Media", name + ".tga"))
        print(name, n)
    sys.path.insert(0, os.path.join(HERE, "dev"))
    import wallart
    print("OSPhone", wallart.write(body(src), os.path.join(HERE, "Media", "OSPhone.blp")))
    if len(sys.argv) > 2:
        os.makedirs(sys.argv[2], exist_ok=True)
        big.save(os.path.join(sys.argv[2], "bis-os.png"))
        Image.alpha_composite(Image.new("RGBA", (S, S), (18, 10, 36, 255)), big).convert("RGB").resize((400, 400), Image.LANCZOS).save(os.path.join(sys.argv[2], "curseforge-400.png"))
        mini(road).save(os.path.join(sys.argv[2], "mini.png"))
