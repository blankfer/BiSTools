"""The boss app's BANNERS: every dungeon's and raid's loading screen, painted classic WoW / Ghibli, FOUR TO A SHEET
(Arn, 21 Dec 2026: "Put like 4 dungeon loading screen pictures in the sheet and studio ghibli wow style them, they don't
have to be perfect they will be used as banners in the boss app"). One painted picture = four banners.

Steps, each skipping what is already made (art untracked in dev/art/banners/):
  list   - the places (Tools/BossData.lua's map ids) and each one's loading screen off Forever's DB2 (Map.LoadingScreenID ->
           LoadingScreens; wago.tools tables cached untracked in BiSShell's dev/census - the same cache dev/bgloading.py uses)
  game   - each loading screen off Forever's files (BiSShell/dev/eyes/casc.py), the picture alone cut to 3:2:
           <map>-in.png (the classic 512 x 512 screens lose their stone bars and logo; a new wide screen its flat band)
  sheet  - four of them on one 1536 x 1024 sheet, 2 x 2, each in its own cell with a dark gutter: sheet-<n>.png
  paint  - each sheet repainted ONCE by BiSShell/dev/imagegen.py --image (classic WoW, Ghibli style). COSTS MONEY: says
           how many first; one sheet at a time, a refusal stops the rest: sheet-<n>-painted.png
  cut    - each painted sheet cut back to its four cells: <map>.png (the banner)

  python dev/bossbanners.py list|game|sheet|paint|cut [--only 289,329,230,229] [--quality medium]
"""
import argparse
import io
import os
import re
import subprocess
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
ART = os.path.join(HERE, "art", "banners")
def _shell_dev():
    """BiS Shell's dev folder (imagegen.py, eyes/casc.py, the DB2 cache): beside this checkout, or two up from a worktree."""
    for d in (os.environ.get("BIS_SHELL_DEV"), os.path.join(ROOT, "..", "BiSShell", "dev"),
              os.path.join(ROOT, "..", "..", "BiSShell", "dev")):
        if d and os.path.isdir(d):
            return os.path.normpath(d)
    sys.exit("BiS Shell's dev folder not found (set BIS_SHELL_DEV)")


SHELL_DEV = _shell_dev()
sys.path.insert(0, SHELL_DEV)
sys.path.insert(0, os.path.join(SHELL_DEV, "eyes"))

SHEET_W, SHEET_H = 1536, 1024
GUTTER = 24                       # dark between the four cells: the painter keeps each picture in its own square
CELL_W, CELL_H = SHEET_W // 2, SHEET_H // 2
PIC_W = CELL_W - 2 * GUTTER       # 720 wide; the height keeps the banner's shape (set after BOX)
DARK = (12, 10, 18)


def places():
    """map id -> (name, kind), in BossData.lua's order."""
    src = open(os.path.join(ROOT, "Tools", "BossData.lua"), encoding="utf-8").read()
    out = {}
    for m in re.finditer(r'\[(\d+)\] = \{ name = "([^"]+)", kind = "([a-z]+)"', src):
        out[int(m.group(1))] = (m.group(2), m.group(3))
    return out


def screens():
    """map id -> (LoadingScreenID, file data id) off Forever's own tables."""
    from bgloading import table
    maps = {r["ID"]: r for r in table("Map")}
    scr = {r["ID"]: r for r in table("LoadingScreens")}
    out = {}
    for mid in places():
        m = maps.get(str(mid))
        s = m and scr.get(m["LoadingScreenID"])
        if not s:
            continue
        fid = int(s["NarrowScreenFileDataID"]) or int(s["WideScreenFileDataID"]) or int(s["MainImageFileDataID"])
        if fid:
            out[mid] = (int(m["LoadingScreenID"]), fid)
    return out


BOX = (4, 116, 508, 408)          # a classic 512 x 512 dungeon screen: under the logo's tip, above the parchment band
ASPECT = (BOX[2] - BOX[0]) / (BOX[3] - BOX[1])   # ~1.73: a banner is wide
PIC_H = int(round(PIC_W / ASPECT))   # 416: centred in its cell, the rest dark gutter


def cut(im):
    """The picture alone, banner-wide. The classic screens (512 x 512): rows 90-410 are the picture, the WoW logo hangs
    into its top middle (cut under its tip, row 116), parchment from row 410. The new kind (Forever's own places) is a
    wide picture on a flat band: its rows that are not flat, the middle ASPECT of them."""
    import numpy as np
    w, h = im.size
    if (w, h) == (512, 512):
        box = BOX
    else:
        a = np.asarray(im).astype(int)
        rows = np.where(a.std(axis=(1, 2)) > 8)[0]   # 8: Ruins of Lordaeron's grey band is faintly textured
        top, bot = int(rows.min()), int(rows.max()) + 1
        cw = min(w, int(round((bot - top) * ASPECT)))
        ch = int(round(cw / ASPECT))
        left, top = max(0, (w - cw) // 2), top + max(0, (bot - top - ch) // 2)
        box = (left, top, left + cw, top + ch)
    return im.crop(box)


def game(ids, cache):
    import casc
    st = None
    sc = screens()
    os.makedirs(ART, exist_ok=True)
    for mid in ids:
        out = os.path.join(ART, "%d-in.png" % mid)
        if os.path.exists(out):
            continue
        if mid not in sc:
            print("  %d %s: no loading screen" % (mid, places()[mid][0]))
            continue
        st = st or casc.Store(cache_dir=cache)
        try:
            im = Image.open(io.BytesIO(st.read_fid(sc[mid][1]))).convert("RGB")
        except KeyError:      # in the DB2 but not in this client's files (wago's build is newer than the copy on disk?)
            print("  %d %s: file %d NOT in the client's files" % (mid, places()[mid][0], sc[mid][1]))
            continue
        except PermissionError:   # shipped ENCRYPTED (content not out yet): left alone, never worked around
            print("  %d %s: file %d is encrypted in the client (not out yet) - skipped" % (mid, places()[mid][0], sc[mid][1]))
            continue
        im.save(os.path.join(ART, "%d-game.png" % mid))
        cut(im).save(out)   # kept to look at; the sheet cuts from the game picture again
        print("  %d %s: file %d, %dx%d" % (mid, places()[mid][0], sc[mid][1], im.size[0], im.size[1]))


def cell_box(i):
    """The picture's box inside cell i (0 top left, 1 top right, 2 bottom left, 3 bottom right)."""
    x0, y0 = (i % 2) * CELL_W + GUTTER, (i // 2) * CELL_H + (CELL_H - PIC_H) // 2
    return (x0, y0, x0 + PIC_W, y0 + PIC_H)


def sheets(ids):
    """The places with a picture, four to a sheet, in the order given."""
    have = [m for m in ids if os.path.exists(os.path.join(ART, "%d-in.png" % m))]
    return [have[i:i + 4] for i in range(0, len(have), 4)]


def sheet_name(group):
    return "sheet-" + "-".join(str(m) for m in group)


def sheet(ids):
    for group in sheets(ids):
        out = os.path.join(ART, sheet_name(group) + ".png")
        if os.path.exists(out):
            continue
        im = Image.new("RGB", (SHEET_W, SHEET_H), DARK)
        for i, mid in enumerate(group):
            pic = cut(Image.open(os.path.join(ART, "%d-game.png" % mid)).convert("RGB")).resize((PIC_W, PIC_H), Image.LANCZOS)
            im.paste(pic, cell_box(i)[:2])
        im.save(out)
        print("  " + os.path.basename(out), ", ".join(places()[m][0] for m in group))


def prompt(group):
    names = [places()[m][0] for m in group]
    return ("This sheet holds %d World of Warcraft dungeon loading screens in a 2 by 2 grid, each in its own square, "
            "separated by thin dark gutters: %s. Repaint EACH picture in place as its own beautiful painted scene: keep its "
            "composition - the same places, buildings, creatures, landscape and light, each where it is. Keep the grid "
            "exactly: every picture stays inside its own square, the dark gutters stay dark and straight, nothing crosses "
            "from one square into another. Leave out every logo, word and title. No text, no border, no interface"
            % (len(group), "; ".join(names)))


def paint(ids, quality):
    todo = [g for g in sheets(ids) if os.path.exists(os.path.join(ART, sheet_name(g) + ".png"))
            and not os.path.exists(os.path.join(ART, sheet_name(g) + "-painted.png"))]
    print("%d sheet(s) to paint (%s quality, one picture each = %d banners)" % (len(todo), quality, 4 * len(todo)))
    for g in todo:      # one at a time: a refusal (the spend limit) stops the rest
        name = "banners-" + sheet_name(g)
        r = subprocess.run([sys.executable, os.path.join(SHELL_DEV, "imagegen.py"), name, prompt(g),
                            "--image", os.path.join(ART, sheet_name(g) + ".png"),
                            "--size", "%dx%d" % (SHEET_W, SHEET_H), "--quality", quality],
                           capture_output=True, text=True)
        made = os.path.join(SHELL_DEV, "art", "gen", name + ".png")
        if r.returncode != 0 or not os.path.exists(made):
            print(sheet_name(g), "FAILED", (r.stderr or r.stdout).strip()[-300:])
            return False
        Image.open(made).convert("RGB").save(os.path.join(ART, sheet_name(g) + "-painted.png"))
        print(sheet_name(g), "ok")
    return True


def cutback(ids):
    for g in sheets(ids):
        src = os.path.join(ART, sheet_name(g) + "-painted.png")
        if not os.path.exists(src):
            continue
        im = Image.open(src).convert("RGB")
        if im.size != (SHEET_W, SHEET_H):
            im = im.resize((SHEET_W, SHEET_H), Image.LANCZOS)
        for i, mid in enumerate(g):
            # a few px in from the cell's edge: a painter's soft edge into the gutter is left behind
            x0, y0, x1, y1 = cell_box(i)
            im.crop((x0 + 6, y0 + 6, x1 - 6, y1 - 6)).save(os.path.join(ART, "%d.png" % mid))
        print("  cut", sheet_name(g))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("step", choices=["list", "game", "sheet", "paint", "cut"])
    ap.add_argument("--only", help="map ids, comma separated, in sheet order")
    ap.add_argument("--quality", default="medium")
    ap.add_argument("--cache", default=os.path.join(SHELL_DEV, "eyes", "cache"))
    a = ap.parse_args()
    ids = [int(x) for x in a.only.split(",")] if a.only else list(places())
    if a.step == "list":
        sc = screens()
        for mid, (name, kind) in places().items():
            print("%5d %-28s %-8s %s" % (mid, name, kind, ("screen %d file %d" % sc[mid]) if mid in sc else "NO SCREEN"))
        print("%d places, %d with a loading screen" % (len(places()), len(sc)))
    elif a.step == "game":
        game(ids, a.cache)
    elif a.step == "sheet":
        sheet(ids)
    elif a.step == "paint":
        sys.exit(0 if paint(ids, a.quality) else 1)
    else:
        cutback(ids)


if __name__ == "__main__":
    main()
