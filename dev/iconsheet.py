"""THE ICON SHEETS: the game's own icons painted classic WoW / Ghibli, SIXTEEN TO A PICTURE (Arn, 21 Dec 2026: "put all the
icons in a file and we tell it to paint a picture so the icons can all have that studio ghibli style"). One painted picture
= sixteen icons. Art untracked in dev/art/icons/.

  game   - each item's icon off Forever's files: Item.IconFileDataID (Forever's DB2, wago.tools, cached untracked in BiS
           Shell's dev/census - dev/bgloading.py's `table`), the BLP read by BiSShell/dev/eyes/casc.py: <item>-game.png
  sheet  - sixteen on one 1024 x 1024 sheet, 4 x 4, each centred in its 256 px cell with a dark gutter: sheet-<name>.png
  paint  - the sheet repainted ONCE (BiSShell/dev/imagegen.py --image). COSTS MONEY: says how many first.
  cut    - the painted sheet cut back: <item>.png (square, the cell's icon box)

  python dev/iconsheet.py game|sheet|paint|cut <name> --items 13510,13511,... [--quality medium]
"""
import argparse
import io
import os
import subprocess
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from bossbanners import SHELL_DEV, HERE  # noqa: E402  (finds BiS Shell's dev folder, puts it on the path)

ART = os.path.join(HERE, "art", "icons")
SIZE, GRID = 1024, 4
CELL = SIZE // GRID               # 256
ICON = 176                        # the icon's box inside its cell; the rest dark gutter (40 px each side)
DARK = (12, 10, 18)


def box(i):
    x0 = (i % GRID) * CELL + (CELL - ICON) // 2
    y0 = (i // GRID) * CELL + (CELL - ICON) // 2
    return (x0, y0, x0 + ICON, y0 + ICON)


def icons(items):
    from bgloading import table
    rows = {r["ID"]: r for r in table("Item")}
    return {i: int(rows[str(i)]["IconFileDataID"]) for i in items if str(i) in rows and rows[str(i)]["IconFileDataID"] not in ("", "0")}


def game(items, cache):
    import casc
    st = None
    os.makedirs(ART, exist_ok=True)
    ic = icons(items)
    for i in items:
        out = os.path.join(ART, "%d-game.png" % i)
        if os.path.exists(out):
            continue
        if i not in ic:
            print("  %d: not in Forever's Item table" % i)
            continue
        st = st or casc.Store(cache_dir=cache)
        Image.open(io.BytesIO(st.read_fid(ic[i]))).convert("RGB").save(out)
        print("  %d: icon file %d" % (i, ic[i]))


def sheet(name, items):
    have = [i for i in items if os.path.exists(os.path.join(ART, "%d-game.png" % i))][:GRID * GRID]
    im = Image.new("RGB", (SIZE, SIZE), DARK)
    for n, i in enumerate(have):
        ic = Image.open(os.path.join(ART, "%d-game.png" % i)).convert("RGB")
        w, h = ic.size
        ic = ic.crop((w * 5 // 64, h * 5 // 64, w - w * 5 // 64, h - h * 5 // 64))   # the game's own dark frame off
        im.paste(ic.resize((ICON, ICON), Image.LANCZOS), box(n)[:2])
    im.save(os.path.join(ART, "sheet-%s.png" % name))
    open(os.path.join(ART, "sheet-%s.txt" % name), "w").write(",".join(str(i) for i in have))
    print("  sheet-%s.png: %d icons" % (name, len(have)))


PROMPT = ("This sheet holds sixteen World of Warcraft item icons (potions, flasks, elixirs, food, oils and stones) in a 4 by 4 "
          "grid, each in its own square, separated by dark gutters. Repaint EACH icon in place as a small hand-painted icon: "
          "the same object, the same colours and shape, centred in its square, readable at a small size. Keep the grid "
          "exactly: every icon stays inside its own square, the gutters stay dark and straight, nothing crosses from one "
          "square into another. No text, no border, no interface")


def paint(name, quality):
    src = os.path.join(ART, "sheet-%s.png" % name)
    out = os.path.join(ART, "sheet-%s-painted.png" % name)
    if os.path.exists(out) or not os.path.exists(src):
        print("0 sheets to paint")
        return True
    print("1 sheet to paint (%s quality, one picture = 16 icons)" % quality)
    gen = "icons-" + name
    r = subprocess.run([sys.executable, os.path.join(SHELL_DEV, "imagegen.py"), gen, PROMPT, "--image", src,
                        "--size", "%dx%d" % (SIZE, SIZE), "--quality", quality], capture_output=True, text=True)
    made = os.path.join(SHELL_DEV, "art", "gen", gen + ".png")
    if r.returncode != 0 or not os.path.exists(made):
        print("FAILED", (r.stderr or r.stdout).strip()[-300:])
        return False
    Image.open(made).convert("RGB").save(out)
    print("ok")
    return True


def cut(name):
    src = os.path.join(ART, "sheet-%s-painted.png" % name)
    have = [int(x) for x in open(os.path.join(ART, "sheet-%s.txt" % name)).read().split(",") if x]
    im = Image.open(src).convert("RGB")
    if im.size != (SIZE, SIZE):
        im = im.resize((SIZE, SIZE), Image.LANCZOS)
    for n, i in enumerate(have):
        im.crop(box(n)).save(os.path.join(ART, "%d.png" % i))
    print("  cut %d icons" % len(have))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("step", choices=["game", "sheet", "paint", "cut"])
    ap.add_argument("name")
    ap.add_argument("--items", default="")
    ap.add_argument("--quality", default="medium")
    ap.add_argument("--cache", default=os.path.join(SHELL_DEV, "eyes", "cache"))
    a = ap.parse_args()
    items = [int(x) for x in a.items.split(",") if x]
    if a.step == "game":
        game(items, a.cache)
    elif a.step == "sheet":
        sheet(a.name, items)
    elif a.step == "paint":
        sys.exit(0 if paint(a.name, a.quality) else 1)
    else:
        cut(a.name)


if __name__ == "__main__":
    main()
