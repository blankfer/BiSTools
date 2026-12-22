# BiS Tools: the redo (plan, 21 Dec 2026)

Arn, 21 Dec 2026, after Power Word: Shell 2.0.0: "everything we learned about the shell addon we are going to redo the
ui for bis tools, bring it up to date make a plan, we are updating the whole thing and use painted pictures where
needed" - "we want to make them feel like apps, 3d models where appropriate". His first example, the Consumes tab: "when
i click a consumer i should see the gcd before i can click the next one, a cast bar as i'm applying the oil, and another
indicator that i'm eating food and the 10 seconds i need to wait for the buff to apply".

Sketch page (three looks, pick one): https://claude.ai/artifact/FetkZ8BaY2UxyUn64Thu7s

## Where BiS Tools is today (survey of origin/main v1.10.0 + feat/consumes-app, 21 Dec)

- About **30 surfaces**. The deck (BiSTheme's 9:16 phone) holds 17 apps + Consumes (PR #128) - but it is **OFF by
  default** (`/bist on deck`). **15 own windows** live outside the kit: the old boss phone, Recap, Codex + After Dark,
  Processing + Hoard, Combo, Alts, Sounds, Party, Farm, Innervate, Windfury, Totem card, Rides, Overlay map, the box.
- **No Motion**: the embed has no `Libs/BiSTheme/Motion.lua`; nothing rolls, stacks or pulses.
- **Almost no art**: `Media/` = two masks. Everything else is Blizzard icons and flat colour.
- **3D = one PlayerModel per surface**, no guard. THE STUCK BOSS (Arn's dungeon shots, 21 Dec): the deck's Bosses page
  shows the next boss as its hero model (`Tools/DeckPages.lua:381`, `Libs/BiSTheme/Deck.lua:1252`); a pulled-out window
  stands at CENTER -260,+40 (`DeckWindows.lua:53`). A model ignores its frame's alpha, so in a fight (`D.Fight` fades to
  0.12) and in BiS Memories' clean shots (`UIParent:SetAlpha(0)`) the boss stays bright on screen. The old boss phone has
  the guard (`BF.ModelAway`, Bosses.lua ~941); the kit never got it.
- The CLAUDE.md is behind: Combo, Party, Overlay, TotemCard, QuestMob, Alts, Innervate, DeckPages, Apps/ barely described.

## What "up to date" means: what Power Word: Shell taught us

1. **One home: the deck.** Every tool is an app; drag it out = its own window (the kit does this already). Own windows
   retire one by one, each when its app is done. The Hub goes; the options page stays the kit's dashboard.
2. **The deck look everywhere**: black plate (`CP.COL.deep`), BiSTheme accent edges, NUMBER BOXES that roll, WORD
   buttons (Arn on CHILL LOFI, 21 Dec: "i dont even know what the other button is" - words, not mystery icons), rows glow
   on hover, keys 1-2-3 + the gamepad, the faint code line (clock, place, last event + its time).
3. **Motion** (`Libs/BiSTheme/Motion.lua`, embedded): `Mo.Roller` numbers, `Mo.Stack` messages, `Mo.Pulse` on what just
   happened, `Mo.Out` drop-ins, a skeleton while a model loads, hold-to-confirm for what can't be undone.
4. **3D in ONE scene per screen** (Shell's `G.Scene3D.K` kit, moved into BiSTheme so every addon has it): actors pooled
   and PARKED at alpha 0 (never Hide/re-dress), fitted to their box once (`W.Fit` way), asked again until drawn, and
   **hidden whenever the UI is faded** (a fight, a clean screenshot, UIParent alpha < 0.5).
5. **Painted pictures**: classic WoW, Ghibli style, through `BiSShell/dev/imagegen.py` (Arn's key, his env var), cut to
   BLP DXT1 by `dev/blp.py` (BiSShell), drawn COVER (cut to the frame's shape, never stretched, the way `PT.Cut` does).
6. **An app answers every press** (Arn's Consumes notes) - one kit piece, `Act`, for every app that casts or uses:
   - the **GCD sweep** on every use button the moment one is pressed (the client's own cooldown);
   - a **cast bar** across the button you pressed while it casts (oils, stones, bandages, a hearthstone);
   - a **channel / wait** countdown: EATING / DRINKING with the seconds left until Well Fed lands (food needs ~10 s
     eaten); a flask's or elixir's buff watched for;
   - the button **pulses** when the buff lands, and turns into the buff's time left.
7. **Studio shots**: every app hands `StudioShots()` (Tools already has `Core/Studio.lua`); SHOOT CHANGED before every
   release, Claude checks each picture, the CF gallery comes from them.
8. **Tests the Shell way**: BiS Tools' suite moved onto `H.section` so `fasttest.py` and `mutate.py` work; every new
   test mutation-checked; the gate on aigen.
9. **Lean**: no ticker when nothing shows; a `Cost.Count` budget per app; numbers written only on change.

## The steps

**0. The stuck boss (bug, first, small).** In BiSTheme's canon `Deck.lua` / `DeckWindows.lua`: the hero model hides
while the surface is faded (fight) or UIParent's alpha is under 0.5, and comes back after; a test that fades the deck and
sets UIParent alpha 0. New BiSTheme minor, synced to every embedder (sync.ps1). Blast radius: every addon that embeds the
deck kit.
DONE 21 Dec: Deck MINOR 6 (`D.ModelAway`, a post-hook on UIParent:SetAlpha), BiSTheme #21 + BiS Tools #130 merged,
deployed on feat/consumes-app@0048726. PINNED - untested live (Arn back in a dungeon later): the model gone in a fight
and from a `/bism now` picture.

**1. The kit (BiSTheme, new minor).**
- Embed `Motion.lua` in BiS Tools (it is canon already).
- `Scene` - Shell's 3D kit (`K.Lens`, `K.Aim`, `K.Project`, `K.Unproject`, actor pool, fit, park) moved out of
  `BiSShell/Games/Survivor3D.lua` into BiSTheme; BiS Shell keeps working through the shared copy.
- `Act` - the GCD sweep / cast bar / channel countdown / buff-wait / pulse, given a button and a spell or item.
- A painted slot on a deck page (`art = "paint"`, a picture + its cut), number boxes and word keys on every page.

**2. THE LOOK - PICKED (Arn, 21 Dec: "A default B landscape C the cards that we can pullout").** All three, one app
each, three shapes - the kit has two of them already (`/bist deck wide|tall`, DeckPins):
- **A = the default**: the 9:16 phone, a painted picture across its top third, number boxes, the list.
- ~~**B = landscape**~~ DROPPED 21 Dec (Arn, after the header: "i dont like the wide view i think we can just remove it,
  we can rezise the other tall view"): the wide phone is REMOVED (BiSTheme #24) - the phone is always tall, resized by its
  corner up to a square. Never re-offer a landscape phone.
- **C = the cards you pull out**: an app dragged off the phone is a slim painted strip on the screen (a slice of the
  picture + one row of its buttons, like BiS Shell's call strip) - DeckPins' live card redone; a click on its picture
  opens the full app.
Every app is built once and lays itself out in all three (one set of parts, three layouts - BiSShell's CallCards
`BC.SHAPES` way).

**THE HEADER - a new install's deck (Arn, 21 Dec: "Start in a minimized view of just the header").** The deck is ON for
a new install (it is the addon's face now; today `deck` is `defaultOff` and needs `/bist on deck`), but it comes up
MINIMIZED: only its header bar - BiS Shell's SURVIVOR / MADNESS header look (`SurvivorHeader.lua`): black plate, accent
edge, BiS TOOLS + the app that wants you (the deck's top live card), the place, two or three number boxes of that card,
OPEN + a close, the faint code line; dragged, its own saved spot; drops in with `Mo.Out`. OPEN (or the key binding /
the minimap) = the phone (A); the phone's own minimize = back to the header. Kept per character: minimized or open,
whichever you left it. A fight: the header stays (it is small), the open phone goes faint as today. New in BiSTheme's
deck kit (it has no minimized state yet: tall / wide only). An existing save keeps its deck switch as it is (the
Forever 1.0 freeze rule) - only a NEW install starts with the header.

**3. The apps, in this order** (most used and Arn's notes first):
1. **Consumes** (#128) - `Act` on every chip; a painted header (a camp kitchen / alchemy bench).
2. **Bosses** - the next boss in a 3D scene (idle; its death animation when downed, then the next one walks in), a
   painted card per dungeon and raid, the step deck kept (prequest -> quests -> bosses). The old boss phone retires.
3. **Recap** - the three killers in one scene, a painted backdrop of where you died.
4. **Codex** (+ After Dark) - its figures in one scene.
5. **Processing + Hoard** - into an app; the hoard in 3D.
6. **The fight surfaces** - Combo, Totems / Totem card, Windfury lamp, Innervate faces: read in a fight, so they stay on
   screen; the deck look, faces in one scene, and the model guard.
7. **The rest** - Party, Alts, Sounds, Rides, Farm (+ arrow, pins), Map / Overlay, BG, XP, Rivals.

**4. Painted pictures** (counted and costed before each batch, Arn says yes): one header per app (~20), one card per
dungeon and raid on Forever (~30), a few empty states. About 55 in all.
- **THE ICON SHEETS** (Arn, 21 Dec: "put all the icons in a file and we tell it to paint a picture so the icons can all
  have that studio ghibli style"): not one picture per icon. The game's own icons are read off Forever's files
  (`BiSShell/dev/eyes/casc.py`), laid in a grid on one sheet with wide flat gutters, the sheet painted ONCE
  (`imagegen.py --image`), then cut back square by square into `Media/Icons/<id>.blp`. 16 icons a sheet (256 px each on
  1024) keeps them sharp; about 150 fixed icons = about 10 pictures. A painted square that drifted out of its cell is
  caught by the cutter (each cell checked against the original's shape) and that sheet painted again. Only FIXED icons:
  the app icons, the Consumes list, the word buttons' marks; an item that can be anything (your bags, loot) keeps the
  game's own icon. TEST (21 Dec, Arn's yes): 16 consumables, one picture, `dev/iconsheet.py` - THE GRID HELD, every icon
  came back in its square, the same object, painted; at 36 px they read like the game's, softer.
- **THE BOSS APP'S BANNERS** (Arn, 21 Dec: "Put like 4 dungeon loading screen pictures in the sheet and studio ghibli
  wow style them, they don't have to be perfect they will be used as banners in the boss app"): `dev/bossbanners.py`.
  Every place in BossData.lua (43; Naxxramas twice = 42 pictures) has a loading screen in Forever's DB2. The classic
  512 x 512 screens: the picture is rows 90-410, the WoW logo hangs into its top middle - cut under it (row 116) to the
  parchment (408), ~1.73:1, a banner's shape. Four to a 1536 x 1024 sheet. TEST (21 Dec): Scholomance, Stratholme,
  Blackrock Depths, Blackrock Spire - one picture, the grid held, the logo gone. THE REST (21 Dec, Arn: "Yes they look
  good"): 26 more in 7 sheets. NO PICTURE for 12: seven whose file is not in Forever's files at all (Demon Fall Canyon, The
  Tainted Scar, Storm Cliffs, The Crystal Vale, Nightmare Grove, Scarlet Enclave, Karazhan Crypts - in the DB2, not on the
  client) and five ENCRYPTED in the client = not out yet (The Drowned City, Blackmaw Hold, Alcaz Prison, The Shaper's
  Terrace, Krol'dok Stronghold) - left alone, never worked around; once a patch unlocks them, `game` picks them up. A place
  with no banner shows a plain painted fallback (to make: one picture). Naxxramas the dungeon (2921) = the raid's (533).

**5. Release**: one bundle - BiS Tools 2.0.0, studio pictures checked, the CF page + gallery.

## For Arn (only what needs his eyes)

1. ~~The look~~ - picked: A default, B landscape, C pull-out cards. (A painted casing for the phone - wood,
   moonstone, journal - was sketched 21 Dec; Arn: no, the phone stays as it is.)
2. ~~A new install~~ - picked: deck ON, minimized to its header.
3. Pictures: one per dungeon from the start, or app headers first?
