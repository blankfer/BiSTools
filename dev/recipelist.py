#!/usr/bin/env python3
"""EVERY RECIPE THE GAME KNOWS -> Tools/PartsData.lua (26 Dec 2026; Arn: "itll know that im asking for mats for all items?").

Read off the client's own files on this PC, nothing is downloaded (BiSShell/dev/eyes: casc.py, db2.py):
  SkillLineAbility   which spell belongs to which profession
  SpellReagents      what the spell takes
  SpellEffect        what it makes and how many (effect 24 / 157; the spell itself stands in the section's relation table)
  ItemSparse, SpellName   the names (rows of their own length: read by their offset map)
  ItemEffect (trigger 6 = learns), ItemXItemEffect   which scroll teaches the spell (27 Dec 2026, Arn: "if I don't have it learned what to buy to get it")
An item with no name in the client (locked, not out yet) is left out, and so is a recipe with a part of that kind.

  python dev/recipelist.py [--eyes ../BiSShell/dev/eyes] [--cache C:/Users/arnol/BiS/BiSShell/dev/eyes/cache]
"""
import argparse, collections, os, re, struct, sys

PROF = {164: "Blacksmithing", 165: "Leatherworking", 171: "Alchemy", 185: "Cooking", 186: "Mining", 197: "Tailoring",
        202: "Engineering", 333: "Enchanting", 129: "First Aid", 40: "Poisons"}
CODE = {164: "B", 165: "L", 171: "A", 185: "C", 186: "M", 197: "T", 202: "E", 333: "N", 129: "F", 40: "P"}
BOND = 293
HEAD = 4 + 132                                             # WDC5's own words before the counts
JUNK = re.compile(r"\b(test|deprecated|unused|old|qa|ph|zzold|dnd|monster)\b|\[|\(old|\(test", re.I)
KEEP = {"Monster Omelet"}


def heads(b):
    h = struct.unpack_from("<9I2H7I", b, HEAD)
    q = HEAD + 40 + 28
    return h, [struct.unpack_from("<Q8I", b, q + 40 * k) for k in range(h[-1])]


def relations(b):
    """{ row id: what it belongs to } off the foot of every section that is not locked."""
    h, secs = heads(b)
    out = {}
    for key, off, n, strings, _, ids, rel, spans, copies in secs:
        if not rel:
            continue
        end = off + n * h[2] + strings
        rid = struct.unpack_from("<%dI" % (ids // 4), b, end)
        at = end + ids + copies * 8
        count = struct.unpack_from("<I", b, at)[0]
        if count == 0 or count > n:
            continue
        for k in range(count):
            whose, row = struct.unpack_from("<2I", b, at + 12 + 8 * k)
            if row < len(rid):
                out[rid[row]] = whose
    return out


def sparse(b, which):
    """{ id: the which-th string } of a table whose rows have their own length (the open section only)."""
    h, secs = heads(b)
    _, off, n, strings, end, ids, rel, spans, copies = secs[0]
    idl = struct.unpack_from("<%dI" % (ids // 4), b, end)
    at, out = end + ids + copies * 8, {}
    for k in range(spans):
        o, z = struct.unpack_from("<IH", b, at + 6 * k)
        if z:
            parts = b[o:o + z].split(b"\0")
            out[idl[k]] = parts[which].decode("utf-8", "replace") if len(parts) > which else ""
    for k in range(copies):
        new, old = struct.unpack_from("<2I", b, end + ids + 8 * k)
        out[new] = out.get(old, "")
    return out


def bonding(b):
    """{ item: 0 no | 1 on pickup | 2 on equip }: the byte 293 after the item's name (30 Dec 2026; proven on Blood of Heroes, Thunderfury = 1, Large Brilliant Shard = 0, Lionheart Helm = 2; main() asks again)."""
    h, secs = heads(b)
    _, off, n, strings, end, ids, rel, spans, copies = secs[0]
    idl = struct.unpack_from("<%dI" % (ids // 4), b, end)
    at, out = end + ids + copies * 8, {}
    for k in range(spans):
        o, z = struct.unpack_from("<IH", b, at + 6 * k)
        if z:
            p = o
            for _ in range(5):
                p = b.index(b"\0", p) + 1
            if p + BOND < o + z:
                out[idl[k]] = b[p + BOND]
    for k in range(copies):
        new, old = struct.unpack_from("<2I", b, end + ids + 8 * k)
        if old in out:
            out[new] = out[old]
    return out


def spellnames(b):
    """SpellName: one string a row, the field = how far on from itself it stands."""
    h, secs = heads(b)
    size, total, out = h[2], h[0], {}
    before = 0
    for key, off, n, strings, _, ids, rel, spans, copies in secs:
        end = off + n * size + strings
        if key == 0:
            idl = struct.unpack_from("<%dI" % (ids // 4), b, end) if ids else ()
            for r in range(n):
                at = off + r * size
                # counted from the field as if every section's rows stood before every section's strings
                s = at + struct.unpack_from("<I", b, at)[0] - (total - before - n) * size - before * size
                stop = b.find(b"\0", s)
                out[idl[r]] = b[s:stop].decode("utf-8", "replace")
            for k in range(copies):
                new, old = struct.unpack_from("<2I", b, end + ids + 8 * k)
                out[new] = out.get(old, "")
        before += n
    return out


def gives(b, points, spells):
    """{ enchant spell: the one number it gives }, out of its own words (Spell: "to give +7 Stamina"; $M1 = its own first effect, $7419s1 = another spell's).
    What works by chance or by the hundred has no number anybody asks for."""
    text, out = sparse(b, 1), {}
    for s in spells:
        def put(m):
            v = points.get(int(m.group(1) or s), {}).get(int(m.group(2)) - 1)
            return str(round(v)) if v else "?"
        t = re.sub(r"\$(\d*)[sSmM](\d)", put, text.get(s, ""))
        m = re.search(r"(?<![\w$?])\d+(?![\w%])", t)
        if m and not re.search(r"chance|often|sometimes|\blevel\b", t):
            out[s] = int(m.group())
    return out


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    ap = argparse.ArgumentParser()
    ap.add_argument("--eyes", default=os.path.join(here, "..", "..", "BiSShell", "dev", "eyes"))
    ap.add_argument("--cache", default="C:/Users/arnol/BiS/BiSShell/dev/eyes/cache")
    a = ap.parse_args()
    sys.path.insert(0, a.eyes)
    import casc, db2
    st = casc.Store(cache_dir=a.cache)
    sheet = st.read_fid(1572924)
    items, spells = sparse(sheet, 4), spellnames(st.read_fid(1990283))
    assert items[25] == "Worn Shortsword" and spells[17180] == "Enchanted Thorium", (items[25], spells.get(17180))
    raw = st.read_fid(1140088)
    owner, makes, points = relations(raw), {}, collections.defaultdict(dict)
    for i, v in db2.rows(raw).items():
        if i in owner:
            points[owner[i]].setdefault(v[2], db2.f32(v[22]))
        if v[3] in (24, 157) and v[10] and i in owner:
            makes.setdefault(owner[i], (v[10], max(1, round(db2.f32(v[22])))))
    takes = {v[0]: [(i, n) for i, n in zip(v[1], v[2]) if i and n] for v in db2.rows(st.read_fid(841946)).values()}
    whose = relations(st.read_fid(3177687))                 # (a row of ItemXItemEffect: its item, and the effect it has)
    of = {v[0]: whose[k] for k, v in db2.rows(st.read_fid(3177687)).items() if k in whose}
    teach = {}
    for k, v in db2.rows(st.read_fid(969941)).items():
        item = of.get(k)
        if v[1] == 6 and v[6] and items.get(item) and not JUNK.search(items[item]):
            teach.setdefault(v[6], set()).add(item)
    learn = {}
    lines, used, why, seen = [], set(), collections.Counter(), set()
    for v in sorted(db2.rows(st.read_fid(1266278)).values(), key=lambda v: v[4]):
        prof, spell = v[3], v[4]
        if prof not in PROF or spell in seen or not takes.get(spell):
            continue
        made, n = makes.get(spell, (None, 1))
        if made is None:
            if prof != 333:                                # (an enchant goes on a sleeve: known by its spell, as a minus number)
                why["makes nothing"] += 1
                continue
            made, name = -spell, spells.get(spell, "")
        else:
            name = items.get(made, "")
        if not name or JUNK.search(name) and name not in KEEP:
            why["no name" if not name else "junk: " + name] += 1
            continue
        if any(not items.get(i) for i, _ in takes[spell]):
            why["a part with no name"] += 1
            continue
        seen.add(spell)
        lines.append((made, n, CODE[prof], takes[spell]))
        used.update(i for i, _ in takes[spell])
        used.update(teach.get(spell, ()))
        learn.setdefault(made, []).append((spell, sorted(teach.get(spell, ()))))
        if made > 0:
            used.add(made)
    lines.sort(key=lambda l: (l[0], -len(l[3])))
    ench = {-l[0]: spells[-l[0]] for l in lines if l[0] < 0}
    recipes = "\n".join("%d %d%s %s" % (m, n, c, " ".join("%dx%d" % p for p in ps)) for m, n, c, ps in lines)
    names = "\n".join(["%d=%s" % (i, items[i]) for i in sorted(used)] + ["-%d=%s" % (s, ench[s]) for s in sorted(ench)])
    # (a thing with two recipes: the one whose parts are told, as in `lines`, is the first)
    first = {}
    for m, n, c, ps in lines:
        first.setdefault(m, ps)
    teaches = "\n".join("%d %s" % (m, " ".join(map(str, [s] + its))) for m in sorted(learn) for s, its in learn[m] if takes[s] == first[m])
    gift = gives(st.read_fid(1140089), points, sorted(ench))
    assert gift[13945] == 7 and gift[20011] == 9 and gift[1219580] == 65, gift
    gift = " ".join("%d=%d" % (s, gift[s]) for s in sorted(gift))
    bond, want = bonding(sheet), {12938: 1, 18563: 1, 19019: 1, 17182: 1, 14344: 0, 12811: 0, 14047: 0, 25: 0, 12640: 2}
    assert all(bond.get(i) == w for i, w in want.items()), {i: bond.get(i) for i in want}
    bound = " ".join(str(i) for i in sorted({i for l in lines for i, _ in l[3]}) if bond.get(i) == 1)
    assert "]=]" not in recipes + names
    with open(os.path.join(here, "..", "Tools", "PartsData.lua"), "w", newline="\n", encoding="utf-8") as f:
        f.write("-- GENERATED by dev/recipelist.py off the game's own files: every recipe with a name, %d of them. Do not edit.\n"
                "-- recipes: what is made (a minus number = an enchant, by its spell), how many + the profession's letter, its parts as item x count. names: id=name.\n"
                "-- learn: what is made, the spell that makes it, the scrolls that teach that spell (none = no scroll does: a trainer, or you are born with it).\n"
                "-- gives: an enchant's spell = the number in its own words (+7 Stamina): what people ask by.\n"
                "-- bound: parts that bind when you pick them up: nobody can bring you one.\n"
                "-- Long strings and nothing else until somebody asks (Tools/Intake.lua reads them).\n"
                "local _, NS = ...\n"
                "NS.PartsData = {\n  prof = { %s },\n  recipes = [=[\n%s\n]=],\n  names = [=[\n%s\n]=],\n  learn = [=[\n%s\n]=],\n  gives = \"%s\",\n  bound = \"%s\",\n}\n"
                % (len(lines), ", ".join('%s = "%s"' % (CODE[k], PROF[k]) for k in sorted(PROF)), recipes, names, teaches, gift, bound))
    print(len(lines), "recipes,", len(used) + len(ench), "names,", len(recipes) + len(names) + len(teaches), "bytes,", sum(1 for l in learn.values() for _, i in l if i), "with a scroll")
    for k, n in why.most_common(60):
        print("  left out:", k, n)


if __name__ == "__main__":
    main()
