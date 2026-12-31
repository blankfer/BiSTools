# BiS>OS: plug your addon in

BiS>OS puts a phone in the game. Anything on it is open to other addons. This page is all of it, with an example for each door.
Two globals: `BiSToolsAPI` (the engine, messages, jobs, navigation) and `BiSDeckAPI` (your own app on the phone).

```lua
-- at PLAYER_LOGIN; list BiSTools under "## OptionalDeps:" in your .toc
local OS = BiSToolsAPI
if not (OS and OS.major == 1 and OS.version >= 11) then return end
```

`major` changes only when something is taken away. `version` goes up when something is added. Every call is safe at any time: it answers
`nil` and a reason ("not ready", "off", "fight", "taken" ...) when it can't.

## The rules

- **Nothing happens without the player's click.** You offer a button; your function runs when it is pressed. No door sends a message,
  invites, buys or trades by itself.
- **Never in a fight.** Cards and buttons stay away in combat, and whispers in a boss fight are hidden by the game.
- **The player decides.** A kind of job has its own switch, and your app is on nobody's phone until they add it.
- **Your error is yours.** Each function is called protected: a broken one is skipped and reported, the rest stands.
- Words only: no frames, colours or macros go through these doors. The phone draws everything in the look the player picked.

## The engine: words, things, buttons

Somebody whispers *"can you get me 20 candles?"* and the phone shows **20 Sacred Candle, Horthus, Orgrimmar, 340 yd [GO]** under it. Two
halves do that, and they don't know each other:

- a **Reader** finds a *thing* in words: `{ kind = "item", id = 17029, name = "Sacred Candle", n = 20 }`
- a **Doer** has a button for a *kind of thing*: "I can take you to who sells an item"

So your new Reader feeds every app that is there, and your new Doer gets every thing anybody finds.

| kind | fields | found in |
|---|---|---|
| `item` | `id`, `name`, `n` (how many, or nil) | item links, what raids ask for, item names |
| `enchant` | `spells` (a list of spell ids) | links and words, on an enchanter |
| `place` | `name`, `go` | "meet me in org" |
| `invite` | | "inv", "invite me" |

You may invent a kind: just use its name in a Reader and in a Doer.

```lua
-- a button for every item anybody asks for
OS.Doer({
  key = "mybank",                 -- one word, yours
  kinds = { "item" },             -- or "*" for everything
  does = function(thing, ctx)     -- ctx = { raw, low, name, class, from, asks }
    local n = MyBank:Count(thing.id)
    if n == 0 then return nil end -- nothing to offer
    return {
      text = thing.name, sub = n .. " in the guild bank",
      word = "BANK",              -- on the button, 6 letters at most
      card = "OPEN BANK",         -- the longer word, on the card that slides in
      tip = "Opens the guild bank tab",
      fn = function(again) MyBank:Open(thing.id) end,   -- again = pressed before
    }
  end,
})

-- a new thing to find
OS.Reader({
  key = "duel",
  read = function(ctx, add)
    if ctx.low:find("duel", 1, true) then add({ kind = "duel", name = "a duel" }) end
  end,
})

-- your own line of text: what can the player's apps do with it?
for _, o in ipairs(OS.Look("wtb 5 ankhs", "Totemguy Storm") or {}) do print(o.text, o.word) end
```

`read` and `does` run once for a line, so a table lookup is fine and a scan of the bank is not. `fn` missing = the row only tells something.

## Messages

```lua
OS.MessageTo("Totemguy Storm", "your enchant is ready")   -- opens the conversation, the words wait in the line; the player presses Enter
OS.MessageUnread()                                         -- how many wait
```

```lua
local how, where = OS.PersonStatus("Totemguy Storm")      -- "online" "fight" "away" "busy" "dead" "offline" or nil; the zone or nil
```

```lua
{ text = "Totemguy Storm", sub = "wants an enchant", pic = icon, face = OS.PersonFace("Totemguy Storm") }   -- a row of your page with their head
```

A `face` is `{ key = who, unit = a unit in sight, display = a creature's display number }`: any row with a line under its name can have one, of anybody or anything. `pic` stands there until the head has drawn, and in a fight.

How they are comes from their phone when they have one, else from the game's friends and guild lists. Their zone is only there when they chose to share it.

What people write is not handed out: a Doer sees a line only while the player's phone shows it, and nothing is stored for you.

## Navigation

```lua
OS.NavTo("ankh")      -- opens Nav with these words typed
OS.NavTo("dreamfoil, golden sansam")      -- several things that lie on the ground: one trip through all their spots (a comma or "and"); "herbs" / "ore" = what the player can gather in this zone

-- version 18: finished quests, by who takes them, nearest first
for _, s in ipairs(OS.QuestsToHandIn() or {}) do print(s.name, s.map, s.x, s.y, s.yards, table.concat(s.quests, ", ")) end   -- (yards = nil: over the sea)
OS.HandIn()           -- Nav takes the player round all of them; nil, "none" = nothing to hand in
```

## A job that rings

The card with a countdown, like a delivery app. The player has one silence for all of them and a switch for yours.

```lua
OS.JobSource({ key = "myraid", name = "My raid tool", about = "a raid needs you", head = "RAID", title = function(job) return job.title end, accept = function(job) MyRaid:Join(job) return "On my way" end })
OS.Job("myraid", { who = "Totemguy Storm", title = "Molten Core" })   -- true, "waits", or nil and why
```

## The list under the black pill (version 13)

What waits for the player: they pull it down from the top of the phone, and a red light on the pill says how many.

```lua
OS.NoticeKind({ key = "myauctions", name = "My Auctions", about = "Something sold." })
OS.Notice("myauctions", { id = "sold", title = "Three things sold", line = "Pick the gold up", number = "42g", yes = { word = "SHOW", fn = function() MyAuctions:Open() end } })
OS.NoticeDone("myauctions", "sold")       -- it is not so any more: gone from the list
```

- `once = true`: your button is all there was to do. Pressed, the note is gone from the list by itself (your fn answers `false` = it did not work, it stays).
- `seen = true`: your button only shows it. Pressed, the note is put away until its title or line says something new.
- `Notice` answers `"list"` (it is in), `"asked"` (your first one: the player sees ALLOW / NO, your newest note waits for the answer) or `nil` and why
  (`"off"`: they said no, or switched you off in Settings > Notifications).
- The same `id` again = its new words. `ends` = a server time after which it steps down by itself.
- Another addon's note never makes a card, a sound or a ring. It is a list, not a shout.

## The town (version 14)

The player walks into a town: one card says what there is to do. Your addon can add a line to the Town page (never to the card).

```lua
OS.TownThing("myorders", { name = "My Orders", about = "Orders to pick up", look = function()
  return MyOrders.waiting > 0 and { title = "Pick up your orders", line = "waiting", number = MyOrders.waiting, words = "auction house" } or nil
end })
OS.TownList()       -- { { title = "Repair", line = "your worst piece", number = "42%" }, ... }, nil outside a town
```

A right-click puts your line away until the next town, like the phone's own lines.

- `look` is asked only in a town: answer `nil` when there is nothing. Keep it quick.
- `words` = what the GO button asks Nav for ("bank", "mailbox", "repair", a person's name), or `item` = an item's number: the nearest one who sells it.
- The player can switch your line off on the page.

## The mailbox and the bank (version 15)

The phone goes to Mail when a mailbox opens and to Bank when the bank opens. A button of yours can stand on those pages while they are open:

```lua
OS.MailThing("herbs", { name = "My Addon", look = function()
  if #toSend == 0 then return nil end
  return { title = "Send the herbs", line = "to your alchemist", number = #toSend, word = "SEND", press = function() MyAddon.Send() end }
end })
OS.BankThing("mats", { name = "My Addon", look = function() return { title = "Put my mats away", press = MyAddon.Put } end })

local m = OS.MailWaiting()          -- { at, mails, gold, coming, items, auction } at this character's last look, nil = never seen
local n, at = OS.BankCount(14047)   -- how many of an item lie in this character's bank, and when that was seen; nil = never
```

- `press` runs in the player's own click. `look` is asked at every paint: keep it quick.
- Your line always says "from My Addon".
- Mail that asks for gold is never taken from the phone.

## Calls and linked phones (version 19)

```lua
local ok, why = OS.Call("Name Surname")                  -- from the player's click only: rings their phone; they talk in the game's party voice
local name, how = OS.OnThePhone()                        -- how = "ringing", "connecting", "talking"; nil = no call
for _, p in ipairs(OS.LinkedPhones()) do print(p.name, p.here) end      -- the player's other accounts
OS.LinkHear(function(name, words) end)                                    -- version 25: your addon over there wrote to you here
OS.LinkSend(name, "hello")                                                -- true, or nil and why; 220 letters
```

- `why`: "Phone is off", "You are on the phone", "Not in a boss fight", "Your group's leader has to invite", "That is you", "offline".
- Only friends, guild, group and linked phones ring. Why a phone stayed quiet is never told.

## What goes into a thing (version 26)

```lua
local p = OS.Parts(18329)          -- { name, why = "turned in" | "made", who, where, prof, makes, cost, buy, parts = { { id, name, n, have, price, paid, farm }, ... } }
-- p.parts[i].bound (33) = it binds on pickup: the maker brings it, never ask a customer for it
for _, g in ipairs(OS.Goods()) do print(g.id, g.name, g.mine) end    -- everything it knows the parts of: every recipe the game has, enchants as minus their spell (27)
for _, k in ipairs(OS.Killers()) do print(k.name, k.kills, k.mine) end                      -- who has killed you, and you them (35). Names of players: never send them anywhere
for id, x in pairs(OS.Stuff()) do print(id, x.name, #x.into) end           -- what things are made OF, and what takes each (34). One table, only read it
for _, c in ipairs(OS.Crafts()) do print(c.id, c.name, c.prof, c.asks) end    -- all anybody can make, what people ask for most first (28)
local t = OS.Trade("Enchanting")   -- your shop (29): { prof, link, made = { { id, name, short }, ... } }; link = the client's own, nil until that window was open once; nil = not yours
local t = OS.Trade("Leatherworking")   -- every profession of yours (31); also .line, .skill, .read = when its window was read (nil: open it once), and in made: .spell, .want
for _, p in ipairs(OS.Trades()) do print(p.prof, p.skill, p.main, p.link, p.read) end   -- which ones you have, the two big ones first (31)
local c = OS.Checked(20034)        -- do you really know that recipe (32): c.list = it is on the page read out of your own window, c.game = what the client says now (nil: nothing). Only c.list and c.game together are a sure yes
for _, a in ipairs(OS.Asks("WTB spellblasting", false)) do print(a.id, a.short, a.known, a.guess) end   -- which enchants a line of chat asks for (29); true = whispered to you. guess = it may name another thing ("WTB Fiery War Axe"): show it, never answer it unseen
for _, r in ipairs(OS.Consumes() or {}) do print(r.group, r.name, r.ids[1], r.have .. "/" .. r.need, r.on) end   -- the raid list of your class and spec, best first (30); .spec, .guess = the game does not tell it yet
local l = OS.Learn(-20034)         -- how to get that recipe (28), below
OS.Seek({ 14344, 18335 })          -- from a click: look them up in the open auction window. Buys nothing (27)
```

- Copper. `cost` = one of it, `buy` = what the player still has to buy for it. Either is nil when a part has no price: never a sum that lies.
- Turn-ins it knows itself; a profession's recipes once its window was opened.
- `Learn`: `known` (you), `other` (one of your characters), `skill` (yours in `prof`; nil = you do not have it), `link` (for chat), `scrolls = { { id, name, price, bound } }` = what teaches it. None = no scroll does:
  a trainer, most likely. Enchanting and leatherworking say more: `how` (favor, ah, rep, vendor, quest, drop, later, closed), `where`, and for favor `favor`, `have`, `need` + `rep` (a standing still to reach),
  `crate = { n, id, name, fill, fillName, each, favor, cost }` = the cheapest crates to the rest of it.

## A wallpaper for the phone

```lua
OS.Wallpaper("castle", {
  name = "My castle", from = "My Addon",
  c = { "1d1440", "50367a", "ffb25c" },                  -- deep, middle, bright: the phone's colours are worked out from them
  dir = "Interface\\AddOns\\MyAddon\\Art\\",
  layers = {                                             -- back to front; "clock" = the clock stands there
    { "castle-back", a = 0.667, d = 4 },                 -- a = its width / its height, d = how far it moves with the mouse
    "clock",
    { "castle-front", a = 0.667, d = 10, w = 1.1, x = 0.5, top = 0.3 },      -- cut out: widths of the screen, its middle, how far down
  },
  glass = "castle-soft",                                 -- the same picture soft and dark, behind home and the apps
  how = "Win a duel", got = function() return MyAddon.won end,               -- leave both out: everybody has it
  -- hint = "Someone has to lose",                                         -- a secret one: the list says only this, not its name
  -- has = function(i) return MyAddon.parts[i] end,                         -- a layer with part = i is a dark shape until this says true
})
OS.PhoneLocked()                                         -- the wallpaper is in front, no app is in sight
```

- `small = "castle-small"`: the whole picture at 128 x 256, for the list of all wallpapers on the locked phone (hold right-click). Without it the list shows your `glass`.
- `heap = function(fresh) return { pics = { icon, ... }, count = n, word = "1,073 in the heap", anim = 82 } end`: a heap of up to 90 round icons that grows, the player's whole self standing on it (`anim` = the game's animation number, `sink = true` = in it to the waist). When `count` went up since it was last seen, that many fall onto it (8 at most). `fresh` = the phone was locked just now. Asked at every paint of the locked phone: keep it cheap.
- `show = function(fresh) return { ... } end` (version 20): something live on your wallpaper. Asked once a second while the phone is locked and in sight: keep it cheap. Nothing, or an error = the painting alone. One of these:
  - `board = { { "Harbor", "240 yd", "dim", head = true }, { "Island", "1:12", "gold" } }`: a dark board at the foot, up to 7 lines. Words left, words right, the right ones' colour (`good`, `gold`, `dim`), `head` = a small heading.
  - `stand = { display = 11121 }`: a creature by its display number, whole, standing on the ground of your painting. Leave the front of the picture empty for it. No number = the painting alone.
  - `poster = { word = "WANTED", display = 51, icon = "...", name = "...", line = "...", stamp = "GOT THEM" }`: a paper with a head on it. `icon` stands there when there is no display number.
  - `name = "...", line = "..."`: two lines at the foot, with `stand` or alone.
- `sign = "Interface\\Icons\\..."` (version 20): its mark in the list of all wallpapers.
- A layer may carry `race = { Troll = "front-troll", OrcFemale = "front-orc-f" }`: the player's own race when there is one.
- The game cannot blur, so `glass` is a picture you make: keep it dark, words stand on it. Sides of 64, 128, 256, 512 or 1024.
- `badge = "Interface\\Icons\\..."`: a small sign at the foot of the locked phone, your wallpaper's name under it.
- `clock = "low"` or `"mid"` when the face of your picture is at the top. Six wallpapers an addon.

## Something that goes on: the black pill (version 17)

```lua
OS.Live("queue", {
  look = function()                                      -- asked a few times a second while it is in sight; nil = nothing now
    if not queued then return nil end
    return { word = "3:20", sub = "in the queue", short = "3:20" }       -- white, then grey; short = on the phone itself
  end,                                                   -- also: ink = "gold", pic = a file, arrow = a file + turn = fn -> radians
  open = function() MyAddon.Open() end,                  -- a click; right-click puts it away
  tip = function() return "Average wait 4 min" end,
  app = "MyAddon:main",                                  -- your page: while it is in front of the player the pill is plain
})
OS.LiveDone("queue", { word = "Ready", ink = "good" })   -- it is over; the last word stays a moment (leave it out: gone at once)
```

- One thing at a time. The way, a death and a waiting ride come before yours; `order` 1 to 9 sorts the others.
- Answers nil and "not ready" (the phone is off) or "words" (no `look`).

## Your own app on the phone

```lua
if BiSDeckAPI and BiSDeckAPI.major == 1 then
  local app, why = BiSDeckAPI.Register("MyAddon", {        -- your addon's folder name
    key = "main", name = "My Addon", icon = "My", about = "What it does, in one line.",
    badge = function() return 3 end,
    page = {
      title = function() return "My Addon" end,
      boxes = function() return { { "TODAY", "12" } } end,
      rows = function(tab) return { { text = "A line", right = "5", act = { word = "GO", fn = function() end } } } end,
      big = function() return { word = "START", fn = function() end } end,
    },
    card = { when = "news", lines = function() return { "MY ADDON", "", "the words", "the value" } end },
  })
  if app then app:Dirty() end                              -- something changed: painted at the next beat
end
```

The player can take your app out of the phone as a second phone, as a window with just enough room, or as a bar of one line. You do nothing for the first two. The bar says your card's words, else the first line of your page. To choose them yourself, add to `page`:

```lua
bar = function() return { text = "To Undercity", right = "0:58", ink = "gold", button = { word = "STOP", fn = stop } } end,   -- no button: your page's big one
```

Since `BiSDeckAPI` version 4 a bar can also have:

- `turn = function() return radians end`: a small arrow at its left (more = to the left, nothing = faint, asked 20 times a second: keep it cheap). `arrow = "Interface\\AddOns\\..."` is your own picture for it.
- `frac = 0.5`: how far along, a thin line at the foot.
- `button = false`: no key at all.

`app:Beside(frame)` (version 4) puts your bar under a window, yours or the game's, while it is open: call it when the window opens, and `app:Beside()` when it shuts. If your app was not out, the bar goes back into the phone by itself. It does nothing in a fight, or before the player has your app. Closed or dragged by the player, it stays the way they put it.

Say the same things in the same order on the card, the page and the bar.

Add `within = "Maps"` (version 2) to stand in one of the phone's families instead of alone on its home page: Maps, Workshop, Dungeon, Contacts, Health or PvP.

It stands in the phone's STORE, in the same list as ours, always with "from MyAddon" on it. The player presses GET, and it is on the home page. Two apps an addon.

### How it shows in the store (version 3)

Add `store` to the table you hand in. Leave out what you don't know; a fact you don't give is not shown.

```lua
store = {
  wants = { "gold", "level" },                             -- who it is for: way, gold, raid, pvp, level, people
  level = 10, upto = 60,                                   -- for these levels
  needs = "Fishing",                                       -- 40 letters
  met = function() return true end,                        -- is that here? true, false, or nil when you can't tell
  how = function() MyAddon:ShowWhereToGetIt() end,          -- met is false but they can get it: the line has a HOW key, and your app is still offered to them
  tells = "Nothing",                                       -- what other players get to know through it, 60 letters
  news = "Counts the pools you fished.",                   -- what's new, 160 letters
  text = "Longer words about your app.",                   -- 400 letters
  isNew = true,
  roles = { "tank", "heal", "dps" },                       -- only if it is of no use to the others
  sample = function(tab) return { { text = "Oily Blackmouth", right = "31" } } end,      -- see below
},
```

Your page is shown in the store for real, small, before anybody presses GET. If it's empty until people use it, give `sample`: rows to show there instead of `page.rows`. Nothing on that picture can be pressed. If your page breaks there, the store shows your words without a picture, and it doesn't count against you.

`tells` is the line people read before they press the button. If your addon sends anything to other players, say it there.

Your switches can stand in the phone too. They show once the player has your app, behind SETTINGS at the foot of its page:

```lua
settings = function() return {
  { text = "Card while you fish", sub = "In the pill", on = function() return db.card end, set = function(v) db.card = v end },
} end,
```

They go in the table you hand in, beside `store`, not inside it. Switches only, 20 at most, 40 letters each and 60 for the line under it.

## What something is worth

```lua
local w = BiSToolsAPI.Worth(18329)       -- an item's number, or its link (version 21)
-- { cost = 300000, why = "turned in", market = 412300, low = 389900, got = 350000, sold = 1.2, last = 340000 }, in copper
```

Only what somebody knows is in it (TSM, Auctionator, Journalator, the player's own word); `nil` = nobody does. `cost` is what one costs to buy, make or turn in for, and `why` says which. If the player sold one by hand, tell the phone with `BiSToolsAPI.SoldFor(18329, 350000)`: it answers `true` when it counts things like that.

## What the phone took in

BiS>OS only collects. If your addon wants to think about it, ask (version 22). Everything is a copy.

```lua
local list, read = BiSToolsAPI.Recipes()  -- { { spell = 17553, item = 13444, n = 1, prof = "Alchemy", parts = { { 13463, 3 }, ... } } }, { Alchemy = 1798270000 }
local runs = BiSToolsAPI.Runs()           -- { { at = 1798270000, name = "Maraudon", secs = 1500, cycle = 1800, gold = 312000, n = 1 } }
local farms = BiSToolsAPI.Farms()         -- { { name = "Maraudon", perHour = 620000, perRun = 310000, secs = 1800, runs = 7 } }, best first; guess = true when it isn't from their own runs
local have, bankAt = BiSToolsAPI.Holding()  -- { [13463] = { 12, 40 } }: in the bags, in the bank
```

A profession is read the first time the player opens its window, so `Recipes()` can be short on a new character: `read` says which ones it knows. Bound things aren't in `Holding()`'s bag count.

### Herbs and veins: what grew where (version 23)

```lua
local seen = 0                             -- keep this one with your own data
if BiSToolsAPI.NodeSpotsChanged() ~= seen then
  local rows, now = BiSToolsAPI.NodeSpots()       -- all; NodeSpots(1452) = one map; NodeSpots(nil, 176584) = one plant
  seen = now
  -- { { map = 1452, x = 0.5312, y = 0.4127, node = 176584, name = "Dreamfoil", picked = 4, seen = 1, empty = 5, first = 1798270000, last = 1798290000,
  --     there = 1798280000, looks = 9, chance = 0.45, gap = 5400 }, ... }
end
```

One flat row for each spot and object. Whatever isn't known is `nil`.

| Field | What it is |
|---|---|
| `map`, `x`, `y` | the map's id, and the place on it from 0 to 1 |
| `node`, `name` | the object's number; its name only when the player has Questie's data |
| `picked`, `seen` | times harvested; times seen there and not harvested |
| `empty` | visits when nothing stood there. It counts for the spot, so two objects of one spot say the same number |
| `first`, `last`, `there` | server time: first written down, last visit that said something, last time something stood there |
| `looks`, `chance` | how many visits count, and the share of them when it was there (0 to 1, the old ones weigh less, two pretend visits keep it off 0 and 1). `nil` with fewer than three |
| `gap` | the shortest time in seconds from a harvest to the next time one was seen there. Not a respawn time: that can only be shorter than this |

`picked + seen` can be more than `looks - empty`: a harvest off a Nav trip makes a spot known, but counts as no look, because passing the same spot empty wouldn't have been noticed. `NodeSpotsChanged()` changes with every write; `chance` also fades a little by itself, without a change.

## Everything else

`API.lua` has the older doors with a comment each: rides (zeppelin and boat clocks), the Codex, bosses, invites, rivals, battleground marks.
