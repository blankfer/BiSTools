"""The phone's wallpapers (23 Dec 2026): paintings -> Media/Walls/*.blp and Tools/WallData.lua.

  python dev/wallart.py <folder with the paintings>          (they are not in the repo: BiSShell/dev/art, made by imagegen.py)

Every layer is a BLP2: DXT1 for a whole picture, DXT5 for one that is cut out, 512 x 1024 with the painting stretched into it (its true shape is
in WallData.lua). `<key>-glass.tga` is the same scene out of focus and dark: the ground of home and of every app. The game cannot blur, so it is
done here, and here it is made sure that words can be read: no spot of it is brighter than TOP, and the brightest one is written down (`top`)
for the suite to measure the words on.
"""
import os
import struct
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image, ImageFilter

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(HERE, "Media", "Walls")
TOP = 0.085                      # the brightest a spot of the glass may be (relative luminance)
SHAPE = 260 / 462                # the phone's screen, w / h

# key -> name, colours (deep, mid, hot), layers back to front: file, depth, and where (w = widths of the screen, x = its middle, top = of the height)
WALLS = [
    ("explorer", "Explorer", "231a4d 5b3f86 ffb25c", [("exp-back", 4, {}), "clock", ("exp-front", 10, dict(w=1.143, x=0.51, top=0.125))]),
    ("road", "The long road", "2a1538 743262 ffb45e", [("road", 3, {}), "clock", ("balloon", 11, dict(w=0.22, x=0.72, top=0.36, drift=1))]),
    ("dragon", "The black dragon", "1d1440 50367a ffa07c", [("road", 3, dict(zoom=1.7, fx=0.4, fy=0)), "clock", ("dragon-front", 9, dict(w=1.16, x=0.51, top=0.25))]),
    ("fire", "Campfire", "07192c 1b4a73 ffb24d", [("fire", 4, {}), "clock"]),
    ("ship", "Darkspear dock", "35210e 7d5426 ffd27d", [("ship", 5, {}), "clock"]),
    ("orc", "Alterac Valley", "1a231f 4b5f48 e3c06a", [("orc", 6, {}), "clock"], "low"),
    # (a heap of what you took apart and you on it stand in this one: Tools/Processing.lua hands them to the kit; the room is Arcane dust's own)
    ("hoard", "Your hoard", "160a2c 522a82 eeb0ff", [("dust-back", 3, {}), "clock"]),
]
# THE ONES YOU EARN (24 Dec 2026, painted by imagegen.py: <key>-back, <key>-front with its empty rim cut off): name, colours, then where the front
# stands: its top and foot (of the height), its middle, the widest it may be (widths of the screen).
PAIRS = [
    ("shaman", "Darkreaver falls", "0b1a3a 24507e 8fe4ff"),
    ("paladin", "The charger", "2a1a08 80561e ffe08a"),
    ("warlock", "The red ring", "1a0610 6a1430 ff8a4c"),
    ("druid", "Moonglade", "0c1236 34408c b8d8ff"),
    ("mage", "The pig incident", "2a1a4a 82488a ffb07a"),
    ("priest", "The green dream", "06201a 2a5a3a d0f08a"),
    ("warrior", "The whirlwind", "1c2030 555a72 ffb868"),
    ("rogue", "The heist", "1c1234 50366e f4d07a"),
    ("hunter", "First friend", "38141c a04a2c ffc45c"),
    ("bigfish", "The big one", "04262c 0f6a70 ffd58a"),
    ("water", "Quiet water", "222a4c 6a6f9c ffd0b0"),
    ("lotus", "Black Lotus", "140f30 40347c dcb8ff"),
    ("herbs", "The herb garden", "12301c 3a7048 ffe27a"),
    ("mine", "Rich thorium", "06201f 1a5a58 8affd8"),
    ("feast", "The feast", "2a120a 843e1c ffc860"),
    ("craft", "Master's bench", "20140e 6a4428 ffca80"),
    ("dust", "Arcane dust", "160a2c 522a82 eeb0ff"),
    ("rez", "Get up!", "1c2434 5a6680 ffe0a0"),
    ("buff", "Good neighbour", "1c1a40 544a86 ffd070"),
    ("heal", "A million hearts", "04201c 14604a a8ffb8"),
    ("hug", "Brothers in arms", "3a1a2a 98485a ffd0a8"),
    ("camp", "Round the fire", "07152a 1f3f66 ffb45c"),
    ("fly", "Above the clouds", "2a2f5e 7a74ac ffd8a0"),
    ("ghost", "One hundred deaths", "14181e 4a565e d0e8f0"),
    ("hk", "A thousand names", "1c0e0a 5a2a1c ff7a4a"),
    ("kb", "The last hit", "0e1420 30425a c8dcec"),
    ("flag", "The flag runner", "1c1e0c 5e5a26 ffd060"),
    ("base", "Hold the mill", "1c0e08 6a2c14 ffa040"),
    ("tower", "Burn it down", "0e141c 3a4a5c ff8a3a"),
    ("snow", "Blood on the snow", "18202a 5c6e80 ff8a7a"),
    ("canoe", "War canoes", "06181c 1a4a50 ffb050"),
    ("noman", "No man's road", "08140c 1f3f22 e8e070"),
    ("duel", "Outside the gates", "24100a 8a3a1c ffc070"),
    ("dead", "They know your name", "14100e 443a34 d8c8b0"),
    ("spelunk", "Master Spelunker", "0a0e18 263850 ffb45a"),
    ("sixty", "Sixty", "1c1440 5a3a84 ffd878"),
    ("eye", "She knows you", "120a1a 3e2450 ffb040"),
    ("rag", "By fire be purged", "160806 6a1e0a ffa03a"),
    ("exalt", "Your city", "2c100a 8a3a1c ffcf80"),
    ("mount", "Your first mount", "16283c 4a6c84 ffd890"),
    ("flagone", "Out of the tunnel", "1a180e 545030 a8d0ff"),
    ("epic", "Your first epic", "0c0e28 34306e c8a0ff"),
    ("chain", "Chain Heal", "06142c 1c4460 c8ff90"),
]
CLOCK = 0.29                                                  # the brightest a sky may be behind the clock
# THE RULE (Arn, 24 Dec 2026: "the flowers are not herb that look like they are from the game", "too lovey dovey and faction difference", "goblins are not
# playable and the ore does not look like ingame ore", "use real game models for references"): a thing of the game is painted from the game's own model
# (BiSShell/dev/eyes/render.py, the pictures in BiSShell/dev/art/ref), only playable races, never Horde and Alliance together, only classes a race can be.
# YOUR SIDE'S OWN (Arn, 24 Dec 2026: "one for human and orc"): a front painted twice on canvases of one shape; the second is what these races see.
RACES = {"warrior-front": ("warrior-human", ("Human", "Dwarf", "NightElf", "Gnome"))}
STAND = dict(top=0.24, foot=1.02, x=0.5, wide=1.15)
STANDS = {"stances-berserker": dict(top=0.25, foot=0.8, wide=0.98), "eye": dict(top=0.62, foot=1.02, wide=0.6), "chain": dict(at=dict(w=1.15, x=0.506, top=0.352), d=5), "epic": dict(top=0.3)}                                                   # key -> what is different for it
# A PAINTING THAT GROWS: every part a cut-out of its own (part = its number in WallEarn.lua's E.PARTS), back to front.
GROWS = [
    ("totems", "The four totems", "101a30 34507a ffd890", [("earth", 1, 0.17), ("fire", 2, 0.39), ("water", 3, 0.61), ("air", 4, 0.83)], dict(top=0.36, foot=0.96, wide=0.44)),
    ("stances", "The three stances", "2a1014 7a3428 ffc070", [("berserker", 3, 0.5), ("battle", 1, 0.79), ("defensive", 2, 0.24)], dict(top=0.47, foot=1.03, wide=0.9)),
    # (a part's fourth = where it stands itself: a big one at the back, the small ones before it)
    # (one painting, taken apart: Arn, 24 Dec 2026: "make the picture flow better seems like the forms are just floating in the air". The same scene was painted
    # with and without the animals, each lifted out with its shadow on the ground; at = exactly where it lay, d = as deep as the ground there)
    ("forms", "One druid, four shapes", "0a1c30 1c5068 c8e8ff", [("bear", 1, 0, dict(at=dict(w=0.451, x=0.337, top=0.358), d=3)), ("travel", 4, 0, dict(at=dict(w=0.382, x=0.785, top=0.406), d=3)),
        ("cat", 3, 0, dict(at=dict(w=0.517, x=0.707, top=0.604), d=4)), ("seal", 2, 0, dict(at=dict(w=0.512, x=0.238, top=0.722), d=4))], {}),
    ("demons", "The family", "160a26 4a2468 d88aff", [("void", 2, 0.42, dict(top=0.34, foot=0.86, wide=0.86)), ("succ", 3, 0.78, dict(top=0.42, foot=0.94, wide=0.44)), ("imp", 1, 0.19, dict(top=0.6, foot=0.98, wide=0.42)), ("fel", 4, 0.52, dict(top=0.68, foot=0.99, wide=0.6))], {}),
    ("pherb", "Herbalism", "12301c 3a7048 ffe27a", [("4", 4, 0.68, dict(top=0.36, foot=0.82, wide=0.66)), ("3", 3, 0.24, dict(top=0.44, foot=0.86, wide=0.54)), ("2", 2, 0.72, dict(top=0.78, foot=0.97, wide=0.54)), ("1", 1, 0.26, dict(top=0.76, foot=1.0, wide=0.48))], {}),
    ("pmine", "Mining", "0c1420 2c4058 8affd8", [("4", 4, 0.58, dict(top=0.35, foot=0.83, wide=0.82)), ("3", 3, 0.17, dict(top=0.54, foot=0.9, wide=0.46)), ("2", 2, 0.78, dict(top=0.74, foot=0.98, wide=0.46)), ("1", 1, 0.36, dict(top=0.81, foot=1.01, wide=0.5))], {}),
    ("pleather", "Leatherworking", "20140c 6a4020 ffca80", [("2", 2, 0.25, dict(top=0.38, foot=0.78, wide=0.52)), ("4", 4, 0.7, dict(top=0.37, foot=0.87, wide=0.6)), ("3", 3, 0.7, dict(top=0.8, foot=0.99, wide=0.5)), ("1", 1, 0.25, dict(top=0.76, foot=0.97, wide=0.46))], {}),
    ("pench", "Enchanting", "120a30 402a82 d0b0ff", [("1", 1, 0.15, dict(top=0.5, foot=0.93, wide=0.3)), ("2", 2, 0.4, dict(top=0.45, foot=0.9, wide=0.3)), ("3", 3, 0.62, dict(top=0.4, foot=0.9, wide=0.3)), ("4", 4, 0.85, dict(top=0.35, foot=0.93, wide=0.3))], {}),
    ("psmith", "Blacksmithing", "1a0c08 5c2412 ffa040", [("1", 1, 0.12, dict(top=0.62, foot=0.94, wide=0.3)), ("2", 2, 0.33, dict(top=0.5, foot=0.94, wide=0.3)), ("3", 3, 0.55, dict(top=0.55, foot=0.95, wide=0.34)), ("4", 4, 0.82, dict(top=0.35, foot=0.96, wide=0.46))], {}),
    ("palch", "Alchemy", "0a1c1c 1f5048 d8ff70", [("3", 3, 0.3, dict(top=0.38, foot=0.8, wide=0.62)), ("4", 4, 0.68, dict(top=0.48, foot=0.92, wide=0.62)), ("2", 2, 0.12, dict(top=0.7, foot=0.97, wide=0.3)), ("1", 1, 0.37, dict(top=0.79, foot=0.99, wide=0.3))], {}),
    ("ptail", "Tailoring", "1c1230 5a3a74 ffc890", [("3", 3, 0.25, dict(top=0.4, foot=0.8, wide=0.52)), ("4", 4, 0.7, dict(top=0.35, foot=0.93, wide=0.6)), ("2", 2, 0.66, dict(top=0.84, foot=1.0, wide=0.48)), ("1", 1, 0.24, dict(top=0.79, foot=0.99, wide=0.46))], {}),
    ("peng", "Engineering", "14160e 4c5030 ffd050", [("3", 3, 0.2, dict(top=0.42, foot=0.74, wide=0.42)), ("4", 4, 0.62, dict(top=0.35, foot=0.84, wide=0.8)), ("2", 2, 0.74, dict(top=0.81, foot=1.0, wide=0.5)), ("1", 1, 0.25, dict(top=0.78, foot=1.0, wide=0.48))], {}),
    ("pcook", "Cooking", "141a3c 44407a ffb060", [("1", 1, 0.26, dict(top=0.4, foot=0.7, wide=0.52)), ("3", 3, 0.73, dict(top=0.38, foot=0.76, wide=0.54)), ("4", 4, 0.56, dict(top=0.66, foot=0.93, wide=0.84)), ("2", 2, 0.25, dict(top=0.89, foot=1.0, wide=0.48))], {}),
    ("pfish", "Fishing", "0c2436 2c6484 ffd8a0", [("2", 2, 0.36, dict(top=0.45, foot=0.8, wide=0.68)), ("4", 4, 0.76, dict(top=0.34, foot=0.92, wide=0.54)), ("1", 1, 0.12, dict(top=0.48, foot=0.97, wide=0.34)), ("3", 3, 0.46, dict(top=0.79, foot=1.0, wide=0.42))], {}),
]

# THE FOURTEEN RANKS OF EACH SIDE (Arn, 24 Dec 2026: "the same race getting more and more battle hardened with each rank"; his Pokemon cards: a small figure in a
# whole painted place, and the place changes with him). One person a side, painted at five ages first (BiSShell/dev/art/gen/line-*.png), then every rank with that
# sheet beside it, in the game's own rank armour; each scene with and without him, he is lifted out with his shadow. key = side-rank, name = the English title (the game's own words are put in by
# Walls.lua), colours, where he stands.
RANKS = [
    ("horde-1", "Scout", "2a140c 7a3c20 ffb45e", dict(w=1.061, x=0.449, top=0.323)),
    ("horde-2", "Grunt", "0e1426 3a3a3c ffb84a", dict(w=0.441, x=0.491, top=0.329)),
    ("horde-3", "Sergeant", "10161e 3a4c56 c8dcec", dict(w=0.508, x=0.496, top=0.368)),
    ("horde-4", "Senior Sergeant", "1c120e 5a3a28 ff9a4a", dict(w=0.710, x=0.359, top=0.223)),
    ("horde-5", "First Sergeant", "12181a 3e4c4e ff8a7a", dict(w=0.526, x=0.478, top=0.296)),
    ("horde-6", "Stone Guard", "16191c 4c5454 e8d8b0", dict(w=0.790, x=0.473, top=0.320)),
    ("horde-7", "Blood Guard", "240a08 7a2a16 ff8a4a", dict(w=0.503, x=0.546, top=0.305)),
    ("horde-8", "Legionnaire", "0c1220 34466a a8c8ff", dict(w=0.474, x=0.443, top=0.204)),
    ("horde-9", "Centurion", "22100a 7a3a18 ffa040", dict(w=0.759, x=0.525, top=0.304)),
    ("horde-10", "Champion", "101a2a 40587a ffc890", dict(w=0.912, x=0.482, top=0.261)),
    ("horde-11", "Lieutenant General", "1c0e0a 5c3418 ffb050", dict(w=0.642, x=0.504, top=0.320)),
    ("horde-12", "General", "0c1426 32486c ffc060", dict(w=0.889, x=0.506, top=0.214)),
    ("horde-13", "Warlord", "240e08 74301a ff9a40", dict(w=0.584, x=0.517, top=0.372)),
    ("horde-14", "High Warlord", "1c0a10 6a2430 ff9080", dict(w=0.615, x=0.535, top=0.236)),
    ("ally-1", "Private", "1c1c10 5c5a2c ffdc80", dict(w=1.163, x=0.500, top=0.356)),
    ("ally-2", "Corporal", "0c1628 34506a ffc860", dict(w=0.544, x=0.523, top=0.248)),
    ("ally-3", "Sergeant", "101a18 3c504a c0dcf0", dict(w=0.523, x=0.519, top=0.304)),
    ("ally-4", "Master Sergeant", "1c120e 5a3420 ff9a4a", dict(w=0.702, x=0.626, top=0.232)),
    ("ally-5", "Sergeant Major", "141618 444a4e d0c0e0", dict(w=0.626, x=0.460, top=0.259)),
    ("ally-6", "Knight", "16181a 4e524e f0dca8", dict(w=0.788, x=0.474, top=0.251)),
    ("ally-7", "Knight-Lieutenant", "0c1420 304458 ffc070", dict(w=0.491, x=0.491, top=0.322)),
    ("ally-8", "Knight-Captain", "1a1210 4e3a34 ffa860", dict(w=0.493, x=0.516, top=0.272)),
    ("ally-9", "Knight-Champion", "200e08 6e3416 ffa040", dict(w=0.514, x=0.489, top=0.299)),
    ("ally-10", "Lieutenant Commander", "101c2c 40607c ffd070", dict(w=1.054, x=0.555, top=0.317)),
    ("ally-11", "Commander", "16100a 503c20 ffc860", dict(w=0.689, x=0.504, top=0.329)),
    ("ally-12", "Marshal", "0a1430 2c4a80 ffd080", dict(w=0.724, x=0.444, top=0.211)),
    ("ally-13", "Field Marshal", "220e08 70301a ffd080", dict(w=0.704, x=0.461, top=0.352)),
    ("ally-14", "Grand Marshal", "14160e 4e5236 ffe48a", dict(w=0.578, x=0.489, top=0.329)),
]


def stand(src, f, o):
    if "at" in o:
        return dict(o["at"])
    a = (lambda im: im.width / im.height)(load(src, f))
    w = min((o["foot"] - o["top"]) / SHAPE * a, o["wide"])
    return dict(w=round(w, 3), x=o["x"], top=round(o["foot"] - w / a * SHAPE, 3))


def calm(im):
    """A pale sky behind white numbers: darker there (white on it 3 to 1 at least), its own light again further down."""
    a = np.asarray(im, float)
    h, w = a.shape[:2]
    L = np.percentile(lum(a[int(h * 0.12):int(h * 0.32), int(w * 0.1):int(w * 0.9)]), 85)
    if L <= CLOCK:
        return im
    y = np.arange(h) / h
    t = np.clip((y - 0.32) / 0.36, 0, 1)
    k = (CLOCK / L) ** (1 / 2.2)
    return Image.fromarray(np.uint8(np.rint(a * (k + (1 - k) * t * t * (3 - 2 * t))[:, None, None])), "RGB")


def earned(src):
    for key, name, cols, at in RANKS:
        yield key, name, cols, [(key + "-back", 3, {}), "clock", (key + "-front", 5, at)]
    for key, name, cols in PAIRS:
        yield key, name, cols, [(key + "-back", 3, {}), "clock", (key + "-front", STANDS.get(key, {}).get("d", 9), stand(src, key + "-front", {**STAND, **STANDS.get(key, {})}))]
    for key, name, cols, parts, at in GROWS:
        yield key, name, cols, [(key + "-back", 3, {}), "clock"] + [
            (key + "-" + f, own[0].get("d", 7 + i) if own else 7 + i, dict(stand(src, key + "-" + f, {**at, "x": x, **(own[0] if own else {}), **STANDS.get(key + "-" + f, {})}), part=n)) for i, (f, n, x, *own) in enumerate(parts)]


def _565(c):
    c = np.clip(np.rint(c), 0, 255).astype(np.uint32)
    return ((c[..., 0] >> 3) << 11) | ((c[..., 1] >> 2) << 5) | (c[..., 2] >> 3)


def _rgb(v):
    return np.stack([((v >> 11) & 31) * 255 / 31, ((v >> 5) & 63) * 255 / 63, (v & 31) * 255 / 31], axis=-1).astype(np.float64)


def _blocks(a):
    h, w, n = a.shape
    return a.reshape(h // 4, 4, w // 4, 4, n).transpose(0, 2, 1, 3, 4).reshape(-1, 16, n)


def colour(bl, seen=None):
    """4 x 4 blocks of rgb -> 8 bytes each. `seen` = which pixels show (a see-through one has no say in the block's ends)."""
    lum = bl @ np.array([0.299, 0.587, 0.114])
    n = np.arange(len(bl))
    lo = np.where(seen, lum, 1e9).argmin(1) if seen is not None else lum.argmin(1)
    hi = np.where(seen, lum, -1e9).argmax(1) if seen is not None else lum.argmax(1)
    c0, c1 = _565(bl[n, hi]), _565(bl[n, lo])
    c0, c1 = np.maximum(c0, c1), np.minimum(c0, c1)
    same = c0 == c1
    c0 = np.where(same & (c0 < 0xFFFF), c0 + 1, c0)
    c1 = np.where(same & (c1 == 0xFFFF), c1 - 1, c1)
    p0, p1 = _rgb(c0), _rgb(c1)
    pal = np.stack([p0, p1, (2 * p0 + p1) / 3, (p0 + 2 * p1) / 3], axis=1)
    idx = ((bl[:, :, None, :] - pal[:, None, :, :]) ** 2).sum(-1).argmin(-1).astype(np.uint32)
    out = np.zeros(len(bl), dtype=[("c0", "<u2"), ("c1", "<u2"), ("bits", "<u4")])
    out["c0"], out["c1"] = c0, c1
    for i in range(16):
        out["bits"] |= idx[:, i] << (2 * i)
    return out


def alpha(al):
    """16 alphas a block -> DXT5's 8 bytes: its two ends and six steps between."""
    a0, a1 = al.max(1).astype(np.int64), al.min(1).astype(np.int64)
    flat = a0 == a1
    a0f, a1f = np.where(flat & (a0 < 255), a0 + 1, a0), np.where(flat & (a0 == 255), a1 - 1, a1)
    pal = np.stack([a0f, a1f] + [((7 - k) * a0f + k * a1f) // 7 for k in range(1, 7)], axis=1)
    idx = np.abs(al[:, :, None].astype(np.int64) - pal[:, None, :]).argmin(-1).astype(np.uint64)
    bits = np.zeros(len(al), dtype=np.uint64)
    for i in range(16):
        bits |= idx[:, i] << np.uint64(3 * i)
    v = a0f.astype(np.uint64) | (a1f.astype(np.uint64) << np.uint64(8)) | (bits << np.uint64(16))
    return v.astype("<u8")


def write(im, path):
    w, h = im.size
    if im.mode == "RGBA":
        bl = _blocks(np.asarray(im, dtype=np.float64))
        c = colour(bl[:, :, :3], bl[:, :, 3] > 8)
        both = np.zeros(len(bl), dtype=[("a", "<u8"), ("c", c.dtype)])
        both["a"], both["c"] = alpha(np.rint(bl[:, :, 3])), c
        data, depth, kind = both.tobytes(), 8, 7
    else:
        data, depth, kind = colour(_blocks(np.asarray(im.convert("RGB"), dtype=np.float64))).tobytes(), 0, 0
    head = b"BLP2" + struct.pack("<I", 1) + struct.pack("<BBBB", 2, depth, kind, 0) + struct.pack("<II", w, h)
    at = len(head) + 128 + 1024
    head += struct.pack("<16I", at, *([0] * 15)) + struct.pack("<16I", len(data), *([0] * 15)) + b"\0" * 1024
    with open(path, "wb") as f:
        f.write(head + data)
    back = Image.open(path)                                   # an independent reader: does it say what went in?
    a, b = np.asarray(back.convert("RGBA"), float), np.asarray(im.convert("RGBA"), float)
    k = b[..., 3:] / 255
    off = float((np.abs(a[..., :3] - b[..., :3]) * k).sum() / (k.sum() * 3 + 1)), float(np.abs(a[..., 3] - b[..., 3]).mean())
    assert off[0] < 10 and off[1] < 2, (path, off)            # (9 = the herb garden: a bunch of small flowers, two colours a block; looked at, 24 Dec 2026)
    return os.path.getsize(path)


def lum(a):
    c = a / 255
    c = np.where(c <= 0.03928, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    return c @ np.array([0.2126, 0.7152, 0.0722])


def load(src, name):
    for ext in (".webp", ".png"):
        p = os.path.join(src, name + ext)
        if os.path.exists(p):
            return Image.open(p)
    raise SystemExit("no " + name)


# A light that goes up and out of its painting ended in a straight cut (seen live, 24 Dec 2026): it fades out over this much of its height.
FADE = {"sixty-front": 0.16}


def source(src, name):
    im = load(src, name)
    if name in FADE:
        a = np.asarray(im.convert("RGBA"), float)
        t = np.clip(np.arange(a.shape[0]) / (a.shape[0] * FADE[name]), 0, 1)
        a[..., 3] *= (t * t * (3 - 2 * t))[:, None]
        im = Image.fromarray(np.uint8(np.rint(a)), "RGBA")
    return calm(im.convert("RGB")) if name.endswith("-back") and name != "exp-back" else im


def scene(src, layers, W=390):
    H = round(W / SHAPE)
    o = Image.new("RGB", (W, H))
    for l in layers:
        if l == "clock":
            continue
        im, at = source(src, l[0]), l[2]
        a = im.width / im.height
        if "w" in at:
            w = round(at["w"] * W)
            im = im.convert("RGBA").resize((w, round(w / a)), Image.LANCZOS)
            o.paste(im, (round(at["x"] * W - w / 2), round(at["top"] * H)), im)
        else:
            k = max(W, H * a) * at.get("zoom", 1) * 1.08
            im = im.convert("RGB").resize((round(k), round(k / a)), Image.LANCZOS)
            o.paste(im, (round((W - im.width) * at.get("fx", 0.5)), round((H - im.height) * at.get("fy", 0.5))))
    return o


def tga(im, path):
    """32 bits, top row first: no blocks, no stripes in a soft picture (the banners' way would show both)."""
    w, h = im.size
    a = np.asarray(im.convert("RGBA"))[:, :, [2, 1, 0, 3]]
    with open(path, "wb") as f:
        f.write(struct.pack("<BBBHHBHHHHBB", 0, 0, 2, 0, 0, 0, 0, 0, w, h, 32, 0x28) + a.tobytes())
    assert (np.asarray(Image.open(path).convert("RGB")) == np.asarray(im.convert("RGB"))).all(), path
    return os.path.getsize(path)


def glass(im, cols):
    a = np.asarray(im.resize((195, 347), Image.LANCZOS).filter(ImageFilter.GaussianBlur(17)).resize((128, 256), Image.BICUBIC), dtype=np.float64)
    deep, mid, hot = [np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)], float) for c in cols]
    # its light and shade in the wallpaper's own three colours (a dark orange is olive, a dark yellow is mud), a third of its real ones on top
    L = np.sqrt(lum(a))
    t = ((L - L.min()) / (L.max() - L.min()))[..., None]
    own = np.where(t < 0.55, deep + (mid - deep) * t / 0.55, mid + (hot * [0.62, 0.5, 0.42] + mid * 0.38 - mid) * (t - 0.55) / 0.45)
    grey = a.mean(-1, keepdims=True)
    a = own * 0.68 + np.clip(grey + (a - grey) * 1.25, 0, 255) * 0.32
    L = lum(a)
    want = TOP * (1 - np.exp(-L / TOP * 0.8))
    for _ in range(24):                                       # darker, the same colour, until it is as dark as it should be
        a *= np.clip(want / np.maximum(lum(a), 1e-6), 0.3, 1)[..., None] ** 0.42
    # no bands: the smallest noise, the same every time
    a = np.clip(a + np.random.default_rng(7).uniform(-1.2, 1.2, a.shape[:2])[..., None], 0, 255)
    return Image.fromarray(np.rint(a).astype(np.uint8), "RGB")


def picture(job):
    """one layer -> its .blp: (file, w / h, bytes)"""
    src, f, at, rank = job
    im = source(src, f)
    size = (128, 256) if f == "balloon" else (256, 1024) if im.mode == "RGBA" and im.width / im.height < 0.45 else (512, 1024)
    cut = im.mode == "RGBA"
    if rank and cut:
        size = (512 if at["w"] > 0.5 else 256, 512)
    elif cut and im.width > im.height:
        size = (512, 512)
    elif "part" in at and at["w"] * im.height / im.width * SHAPE <= 0.6:      # (a small part of a painting: half as many pixels, still more than the phone shows)
        size = (128 if im.width / im.height < 0.25 else 256, 512)
    if cut:                                                   # (the colour under a see-through pixel: its neighbours', or a grey rim shows)
        pre = np.asarray(im, float)
        k = pre[..., 3:] / 255
        soft = np.asarray(Image.fromarray(np.uint8(np.rint(np.dstack([pre[..., :3] * k, pre[..., 3]]))), "RGBA").filter(ImageFilter.GaussianBlur(6)), float)
        fill = soft[..., :3] / np.maximum(soft[..., 3:] / 255, 1e-3)
        im = Image.fromarray(np.uint8(np.clip(np.dstack([np.where(k > 0.5, pre[..., :3], np.where(soft[..., 3:] > 2, fill, 0)), pre[..., 3]]), 0, 255)), "RGBA")
    return f, im.width / im.height, write((im if cut else im.convert("RGB")).resize(size, Image.LANCZOS), os.path.join(OUT, f + ".blp"))


def soft(job):
    """one wallpaper's glass -> (key, its brightest spot, bytes)"""
    src, key, cols, layers = job
    whole = scene(src, layers)
    g = glass(whole, cols.split())
    n = tga(g, os.path.join(OUT, key + "-glass.tga"))
    n += write(whole.resize((128, 256), Image.LANCZOS), os.path.join(OUT, key + "-small.blp"))      # (all of it, small: the list on the locked phone)
    back = np.asarray(g, float)
    return key, [int(v) for v in back.reshape(-1, 3)[lum(back).argmax()]], n


def main(src):
    os.makedirs(OUT, exist_ok=True)
    walls = [(key, name, cols, layers, clock) for key, name, cols, layers, *clock in WALLS + list(earned(src))]
    ranks = {r[0] for r in RANKS}
    jobs = {}
    for key, _, _, layers, _ in walls:
        for l in layers:
            if l != "clock":
                for f in (l[0],) + RACES.get(l[0], ())[:1]:
                    jobs.setdefault(f, (src, f, l[2], key in ranks))
    done, top, total, lua = {}, {}, 0, []
    with ProcessPoolExecutor(6) as ex:
        glasses = ex.map(soft, [(src, key, cols, layers) for key, _, cols, layers, _ in walls])
        for f, a, n in ex.map(picture, jobs.values()):
            done[f], total = a, total + n
        for key, t, n in glasses:
            top[key], total = t, total + n
    for key, name, cols, layers, clock in walls:
        rows = []
        for l in layers:
            if l == "clock":
                rows.append('"clock"')
                continue
            f, depth, at = l
            other = RACES.get(f)
            assert not other or abs(done[f] - done[other[0]]) < 0.002, other
            race = ", race = { %s }" % ", ".join('%s = "%s"' % (r, other[0]) for r in other[1]) if other else ""
            rows.append('{ "%s", a = %.4f, d = %d%s%s }' % (f, done[f], depth, "".join(", %s = %s" % (k, ("%g" % v)) for k, v in at.items()), race))
        side, _, n = key.partition("-")
        rank = 'side = "%s", rank = %s, ' % ({"horde": "Horde", "ally": "Alliance"}[side], n) if key in ranks else ""
        lua.append('  { key = "%s", name = "%s", c = { "%s" }, glass = "%s-glass", small = "%s-small", top = "%02x%02x%02x",\n    %slayers = { %s }%s },' % (key, name, '", "'.join(cols.split()), key, key, *top[key], rank, ", ".join(rows), ', clock = "%s"' % clock[0] if clock else ""))
    # the corner: black between the screen's round corner (30) and the phone's own (38), nothing inside or outside of the two
    n = 64
    y, x = np.mgrid[0:n, 0:n] + 0.5
    r = np.hypot(n - x, n - y)
    al = np.clip(r - n + 0.5, 0, 1) * np.clip(n * 37 / 30 - r + 0.5, 0, 1) * 255
    total += write(Image.fromarray(np.dstack([np.full((n, n, 3), 255.0), al]).astype(np.uint8), "RGBA"), os.path.join(OUT, "corner.blp"))
    # the screen's shape: its corner a little less round than that ring's middle, so the ring's two edges are what is seen
    W, H, R = 256, 512, 20
    y, x = np.mgrid[0:H, 0:W] + 0.5
    x, y = x * 260 / W, y * 462 / H
    dx, dy = np.maximum(np.maximum(R - x, x - (260 - R)), 0), np.maximum(np.maximum(R - y, y - (462 - R)), 0)
    total += write(Image.fromarray(np.dstack([np.full((H, W, 3), 255.0), np.clip(R - np.hypot(dx, dy) + 0.5, 0, 1) * 255]).astype(np.uint8), "RGBA"), os.path.join(OUT, "mask.blp"))
    with open(os.path.join(HERE, "Tools", "WallData.lua"), "w", encoding="utf-8", newline="\n") as f:
        f.write("-- GENERATED by dev/wallart.py - the wallpapers' layers, colours and shapes. Change them there.\n"
                "-- a = w / h of the painting, d = how much it moves, w / x / top = where a cut-out stands (widths of the screen; its middle; of the height),\n"
                "-- top = the brightest spot of its glass: the suite measures the words on it.\n"
                "local _, NS = ...\nNS.WallData = {\n" + "\n".join(lua) + "\n}\n")
    print("%.1f MB" % (total / 1e6))


if __name__ == "__main__":
    main(sys.argv[1])
