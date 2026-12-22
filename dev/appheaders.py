"""The apps' PAINTED HEADERS (the BiS Tools redo, step 2 look A: "a painted picture across its top third"), FOUR TO A SHEET,
the way dev/bossbanners.py made the boss banners. Arn, 21 Dec 2026: "yes paint the pictures" (6 sheets = 6 pictures, asked
first). Classic WoW, Ghibli style (imagegen.py adds the style). No words, no faction marks, no real players.

Steps, each skipping what is already made (art untracked in dev/art/headers/):
  sheet  - a blank 1536 x 1024 grid: four calm cells on a dark ground with wide gutters (sheet-<n>.png)
  paint  - each sheet painted ONCE by BiSShell/dev/imagegen.py --image (the grid holds the four apart). COSTS MONEY: says how
           many first; one sheet at a time, a refusal stops the rest: sheet-<n>-painted.png
  cut    - each painted sheet cut back to its four cells: <app>.png (720 x 420 less a soft edge, ~1.7:1 = the phone's top)

  python dev/appheaders.py sheet|paint|cut [--only 1,2] [--quality medium]
"""
import argparse
import os
import subprocess
import sys

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
ART = os.path.join(HERE, "art", "headers")


def _shell_dev():
    for d in (os.environ.get("BIS_SHELL_DEV"), os.path.join(ROOT, "..", "BiSShell", "dev"),
              os.path.join(ROOT, "..", "..", "BiSShell", "dev")):
        if d and os.path.isdir(d):
            return os.path.normpath(d)
    sys.exit("BiS Shell's dev folder not found (set BIS_SHELL_DEV)")


SHELL_DEV = _shell_dev()
SHEET_W, SHEET_H = 1536, 1024
GUTTER = 24
CELL_W, CELL_H = SHEET_W // 2, SHEET_H // 2
PIC_W, PIC_H = CELL_W - 2 * GUTTER, 420           # 720 x 420 = 1.71:1, the phone's top third
DARK = (12, 10, 18)
CALM = (58, 54, 66)

# (app key, the scene). Every scene: no words, no letters, no faction banners or crests, no real people.
SCENES = [
    [("consumes", "a cosy alchemist's bench at a camp: glowing flasks and elixirs, a stew pot over a small fire, "
                  "bread and fish on a cloth, a sharpening stone and a bottle of weapon oil"),
     ("farm", "a hunter's camp at the edge of a wild meadow, a bow leaning on a stump, wolves and boars grazing "
              "in the distance under a red skull-shaped cloud"),
     ("recap", "a fallen adventurer's sword and shield by a mossy grave at dusk, a gentle ghostly spirit healer "
               "glowing beside a stone angel in a graveyard"),
     ("rivals", "two hooded adventurers facing each other across a windswept hill at sunset, crossed swords "
                "planted in the grass between them")],
    [("rides", "a goblin zeppelin moored at a tall wooden tower dock at golden hour, a sailing ship in the bay below"),
     ("run", "a party of five adventurers with torches walking into a great carved stone dungeon gate at night"),
     ("xp", "a cosy campsite at twilight: a canvas tent, a sleeping bag by a crackling campfire, food roasting, "
            "fireflies over a meadow"),
     ("codex", "an old illustrated bestiary book lying open on a wooden desk by candlelight, painted creatures "
               "on its pages, inkwell and quill")],
    [("summon", "a glowing violet summoning circle on the ground beside an old carved meeting stone, "
                "a swirling portal and two robed figures channelling"),
     ("party", "five adventurers of different classes resting together around a campfire in a forest clearing"),
     ("bg", "a grassy battlefield valley between two wooden forts, a flag carrier running across a bridge, "
            "small figures fighting in the distance"),
     ("map", "a hand-drawn parchment world map spread on a table with a compass, pins and a lantern")],
    [("disenchant", "an enchanter's table glowing with purple magic: a sword dissolving into shimmering arcane "
                    "dust and crystal shards"),
     ("processing", "a treasure vault heaped with glittering enchanting dust, essences and glowing shards, "
                    "a small adventurer standing on top of the heap"),
     ("social", "a friendly town square with adventurers waving, bowing and cheering to each other, warm "
                "sunlight and bunting"),
     ("sounds", "a bard's cosy music room: a lute, drums, a horn and hanging bells, notes drifting in the light")],
    [("windfury", "a tall carved totem on a hilltop with a swirling white whirlwind around it, a warrior's "
                  "axe glowing with wind"),
     ("combo", "several shamanic totems standing in a circle in a grassy clearing, each glowing a different "
               "element - fire, earth, water, air - and a weapon glowing with lightning"),
     ("innervate", "a druid under a full moon in a quiet glade, a ribbon of blue mana flowing from the druid "
                   "to a healer"),
     ("alts", "an inn's upstairs hallway with several open doors, each room holding a different adventurer's "
              "armour and gear on a stand")],
    [("questmob", "a wooden quest board in a village, a scroll pinned to it, a strange creature lurking at the "
                  "edge of the woods beyond"),
     ("home", "a wide view over the lands of Azeroth at golden hour: rolling hills, a winding road, a distant "
              "town, mountains and the sea"),
     ("quiet", "a lone adventurer napping under a big tree on a sunny hill, a peaceful afternoon, clouds drifting"),
     ("fallback", "a quiet forest road with a wooden signpost, soft light through the trees, a distant tower")],
]


def cell_box(i):
    x0, y0 = (i % 2) * CELL_W + GUTTER, (i // 2) * CELL_H + (CELL_H - PIC_H) // 2
    return (x0, y0, x0 + PIC_W, y0 + PIC_H)


def picked(only):
    return [(n, g) for n, g in enumerate(SCENES, 1) if not only or n in only]


def sheet_path(n, suffix=""):
    return os.path.join(ART, "sheet-%d%s.png" % (n, suffix))


def sheet(only):
    os.makedirs(ART, exist_ok=True)
    for n, g in picked(only):
        if os.path.exists(sheet_path(n)):
            continue
        im = Image.new("RGB", (SHEET_W, SHEET_H), DARK)
        d = ImageDraw.Draw(im)
        for i in range(len(g)):
            d.rectangle(cell_box(i), fill=CALM)
        im.save(sheet_path(n))
        print("  sheet-%d" % n, ", ".join(k for k, _ in g))


def prompt(g):
    where = ["Top left", "Top right", "Bottom left", "Bottom right"]
    parts = ["%s: %s." % (where[i], s) for i, (_, s) in enumerate(g)]
    return ("This sheet is a 2 by 2 grid of four empty grey squares on a dark ground. Paint a DIFFERENT wide scene inside "
            "each square, filling it edge to edge. " + " ".join(parts) + " Keep the grid exactly: every painting stays "
            "inside its own square, the dark gutters stay dark, empty and straight, nothing crosses from one square into "
            "another. No text, no letters, no logos, no banners with symbols, no border, no interface.")


def paint(only, quality):
    todo = [(n, g) for n, g in picked(only) if os.path.exists(sheet_path(n)) and not os.path.exists(sheet_path(n, "-painted"))]
    print("%d sheet(s) to paint (%s quality, one picture each = %d headers)" % (len(todo), quality, 4 * len(todo)))
    for n, g in todo:       # one at a time: a refusal (the spend limit) stops the rest
        name = "headers-sheet-%d" % n
        r = subprocess.run([sys.executable, os.path.join(SHELL_DEV, "imagegen.py"), name, prompt(g),
                            "--image", sheet_path(n), "--size", "%dx%d" % (SHEET_W, SHEET_H), "--quality", quality],
                           capture_output=True, text=True)
        made = os.path.join(SHELL_DEV, "art", "gen", name + ".png")
        if r.returncode != 0 or not os.path.exists(made):
            print("sheet-%d FAILED" % n, (r.stderr or r.stdout).strip()[-300:])
            return False
        Image.open(made).convert("RGB").save(sheet_path(n, "-painted"))
        print("sheet-%d ok" % n, flush=True)
    return True


def cutback(only):
    for n, g in picked(only):
        src = sheet_path(n, "-painted")
        if not os.path.exists(src):
            continue
        im = Image.open(src).convert("RGB")
        if im.size != (SHEET_W, SHEET_H):
            im = im.resize((SHEET_W, SHEET_H), Image.LANCZOS)
        for i, (key, _) in enumerate(g):
            x0, y0, x1, y1 = cell_box(i)
            im.crop((x0 + 6, y0 + 6, x1 - 6, y1 - 6)).save(os.path.join(ART, key + ".png"))
        print("  cut sheet-%d" % n)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("step", choices=["sheet", "paint", "cut"])
    ap.add_argument("--only", default="")
    ap.add_argument("--quality", default="medium")
    a = ap.parse_args()
    only = [int(x) for x in a.only.split(",") if x.strip()]
    if a.step == "sheet":
        sheet(only)
    elif a.step == "paint":
        sys.exit(0 if paint(only, a.quality) else 1)
    else:
        cutback(only)


if __name__ == "__main__":
    main()
