"""The gems on Nav's hidden reels -> Media/Reels/<name>.blp (24 Dec 2026; Arn: "make a painted grapics and use the gems").

One painting of six, three across and two down, painted from the game's own icons (BiSShell/dev/imagegen.py; the painting is not in the repo):
  python dev/reelart.py <painting.png> <folder of BiSShell's dev, for blp.py>
Each gem is found by its own light, cut out square with the same air round it, so all six look one size.
"""
import os
import sys

from PIL import Image

NAMES = ("crystal", "sapphire", "diamond", "emerald", "ruby", "opal")
SIZE, AIR, LIT = 128, 1.12, 90                   # dots a side; room round a gem; how bright a dot of the gem itself is


def main():
    sys.path.insert(0, sys.argv[2])
    import blp
    sheet = Image.open(sys.argv[1]).convert("RGB")
    cw, ch = sheet.width // 3, sheet.height // 2
    out = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "Media", "Reels")
    os.makedirs(out, exist_ok=True)
    for i, name in enumerate(NAMES):
        x, y = (i % 3) * cw, (i // 3) * ch
        cell = sheet.crop((x, y, x + cw, y + ch))
        box = cell.convert("L").point(lambda v: 255 if v > LIT else 0).getbbox()
        half = max(box[2] - box[0], box[3] - box[1]) * AIR / 2
        cx, cy = x + (box[0] + box[2]) / 2, y + (box[1] + box[3]) / 2
        pic = sheet.crop((round(cx - half), round(cy - half), round(cx + half), round(cy + half))).resize((SIZE, SIZE), Image.LANCZOS)
        path = os.path.join(out, name + ".blp")
        blp.write(pic, path)
        print(name, os.path.getsize(path))


if __name__ == "__main__":
    main()
