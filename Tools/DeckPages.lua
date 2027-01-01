-- BiSTools / Tools / DeckPages.lua - what BiS Tools hands to the one BiS deck (21 Nov 2026, dev/DECK.md). v0.
--
-- Arn, 21 Nov: "our next big project is making bis tools a deck, this time we are going 9:16"; "unifed ui". The deck itself is
-- BiSTheme's (Libs\BiSKit\Deck.lua): this file makes no frame and picks no colour - it answers questions about what the
-- tools already know. It is the addon's face: the minimap button, `/bist` and a key open it.
--
-- v0: the bosses and quest rows are read off the boss finder; their buttons target by a macro, so they wait for the deck's
-- secure overlay (bisdev plans/deckkit.lua) - the boss phone still does the targeting.
local _, NS = ...
local R = NS.Registry
local T = BiSTheme
local D = T and T.Deck
local DP = {}
NS.DeckPages = DP

local function on(tool) return R:Enabled(tool) and true or false end
local function clock(s) s = math.max(0, math.floor(s or 0)) return ("%d:%02d"):format(math.floor(s / 60), s % 60) end

-- the bosses and the quests of where you stand ---------------------------------------------------------------------------

function DP.Place()
  local BF = NS.Bosses
  if not (BF and on("bosses") and BF.key) then return nil end
  return BF
end
--- { down, left, found, next } of the bosses here, or nil.
function DP.Boss()
  local BF = DP.Place()
  if not BF or not BF.bosses or not BF.map then return nil end
  local c = { down = 0, all = #BF.bosses, found = 0 }
  for _, e in ipairs(BF.bosses) do
    local st = BF.State(e)
    if st == "down" then c.down = c.down + 1
    else
      if not c.next and not e.group then c.next = e c.nextState = st end
      if st == "marked" or st == "near" then c.found = c.found + 1 end
    end
  end
  return c
end
--- A secure button that looks for a boss (or a quest's mob): the boss phone's own macro, and what the phone does after it.
function DP.Seek(e, word, macro, after)
  local BF = NS.Bosses
  if not macro or macro == "" then return nil end
  return { word = word, macro = macro, peek = true, tip = "Target it and mark it. Hold shift: ping it too.", ok = function() BF.heard = nil BF.Hit() return true end,
    after = after or function() BF.Took(e) end }
end
--- Which list the finder walks (the boss phone's own tab follows the app's).
function DP.SyncTab(tab)
  local BF = DP.Place()
  if not BF then return nil end
  local want = tab == 2 and "quest" or "boss"
  if BF.tab ~= want and BF.SetTab then BF.SetTab(want) end
  return BF
end
--- The one on the app's picture: the one you clicked to look at, else the next to find.
function DP.Focus(BF)
  local e = BF.FindNext() or (BF.list and BF.list[1])
  return e
end
-- IN COLOUR (Arn, 22 Nov, the Disenchant page beside this one: "this type of color is how bosses and the other apps should follow where
-- appropriate"): each boss wears the raid mark MARK ALL would give it (the old phone's icons), the next one's name in gold, one in sight
-- in the accent, a quest mob has its quest under its name; a done one shows the game's tick.
DP.TICK = "Interface\\RaidFrame\\ReadyCheck-Ready"
DP.QUEST = "Interface\\GossipFrame\\AvailableQuestIcon"
function DP.Rows(tab)
  local BF = DP.SyncTab(tab)
  local out = {}
  local marks = BF and tab ~= 2 and BF.Assign and BF.Assign() or {}
  local nextOne
  for i, e in ipairs(BF and (tab == 2 and BF.quests or BF.bosses) or {}) do
    local st = BF.State(e)
    local word, ink = BF.Word(e, st)
    local pic = st == "down" and DP.TICK or (tab == 2 and DP.QUEST) or (marks[e.id] and BF.MARK_ICON .. marks[e.id]) or nil
    local tint = st == "down" and "good" or st == "near" and "accent" or nil
    if not tint and st ~= "down" and not e.group and not nextOne then nextOne, tint = e, "gold" end
    out[i] = { mark = not pic and (st == "down" and "v" or tostring(i)) or nil, pic = pic, text = e.name, tint = tint, sub = tab == 2 and e.title or nil,
      right = word, ink = ink, done = st == "down", tip = e.title,
      act = st ~= "down" and not e.group and DP.Seek(e, "MARK", BF.RowMacro(e)) or nil }
  end
  return out
end
--- The numbers on top, also outside the entrance (the old phone's three, and the quests).
function DP.BossBoxes()
  local BF = DP.Place()
  if not (BF and BF.bosses) then return {} end
  local down, found = 0, 0
  for _, e in ipairs(BF.bosses) do
    local st = BF.State(e)
    if st == "down" then down = down + 1 elseif st == "marked" or st == "near" then found = found + 1 end
  end
  local q = BF.quests and #BF.quests or 0
  return { { "DOWN", down .. " / " .. #BF.bosses, down > 0 and "good" or "ink2" }, { "LEFT", #BF.bosses - down, "gold" }, { "FOUND", found, found > 0 and "accent" or "dim" },
    { "QUESTS", q, q > 0 and "gold" or "dim" } }
end
--- A dungeon run as steps: the quests outside and in, then the bosses.
function DP.Steps()
  local BF = DP.Place()
  local out = {}
  for _, e in ipairs(BF and BF.quests or {}) do
    out[#out + 1] = { phase = e.out and "OUTSIDE" or "INSIDE", text = (e.note and (e.note:sub(1, 1) .. e.note:sub(2):lower() .. ", then ") or "") .. e.name, note = e.title,
      done = function() return e.done end, button = DP.Seek(e, "FIND", BF.One(e, "always")) }
  end
  for _, e in ipairs(BF and BF.map and BF.bosses or {}) do
    out[#out + 1] = { phase = "BOSS", text = e.name, done = function() return BF.State(e) == "down" end,
      button = not e.group and DP.Seek(e, "FIND", BF.One(e, "always")) or nil }
  end
  return out
end

-- the rides ---------------------------------------------------------------------------------------------------------------

function DP.Rides()
  local API = _G.BiSToolsAPI
  if not (API and API.Rides and on("rides")) then return {} end
  local ok, list = pcall(API.Rides)
  if not ok or type(list) ~= "table" then return {} end
  -- the same order everywhere (Arn, 24 Dec, the card beside its window: "look at the information being diffenent in these two pop
  -- outs"): the one at the dock, then the soonest, then those nobody timed
  local out = {}
  for i, r in ipairs(list) do out[i] = { r = r, i = i, at = r.docked and -1 or r.timed and type(r.left) == "number" and r.left or math.huge } end
  table.sort(out, function(a, b) if a.at ~= b.at then return a.at < b.at end return a.i < b.i end)
  for i, x in ipairs(out) do out[i] = x.r end
  return out
end
--- The ride worth a card: one at the dock, else the next timed one within two minutes.
--- The other timed rides from here, soonest first (a large card's lines).
function DP.OtherRides(mine)
  local out = {}
  for _, r in ipairs(DP.Rides()) do if r ~= mine and r.timed and type(r.left) == "number" and not (mine and r.to == mine.to and r.left == mine.left) then out[#out + 1] = r end end
  table.sort(out, function(a, b) return a.left < b.left end)
  local lines = {}
  for i = 1, math.min(2, #out) do lines[i] = { tostring(out[i].to or out[i].name), clock(out[i].left) } end
  if mine and mine.by then lines[#lines + 1] = { "timed by " .. tostring(mine.by), type(mine.sure) == "number" and mine.sure .. "% sure" or nil } end
  return lines
end
function DP.Ride(any)
  local best
  for _, r in ipairs(DP.Rides()) do
    if r.timed and type(r.left) == "number" and (any or r.docked or r.left <= 120) and (not best or (r.docked and not best.docked) or (r.docked == best.docked and r.left < best.left)) then best = r end
  end
  return best
end

-- what it hands in ---------------------------------------------------------------------------------------------------------

--- A tool's own switch as the deck asks it: off = its icon is gray and its page has one button, TURN ON.
local function gate(tool)
  return function() return on(tool) and "on" or "off" end,
    { word = "TURN ON", fn = function() R:SetEnabled(tool, true) end }
end

-- FARM (Arn, 22 Nov: "they open farm app they click around in it it'll show up as a live card if it makes sense if they just looks
-- at it and exit they just took a peek"): its card comes after you picked a mob here, and goes when you stop farming.
function DP.FarmDB() local tool = R:Get("farm") return tool and R:DBFor(tool) end
--- The key that targets a fresh copy (on the card and on the bar).
function DP.FarmTarget()
  if NS.Farm.TargetButton then NS.Farm.TargetButton() end
  return { word = "TARGET", macro = "/click BiSToolsFarmTargetTap", tip = "A fresh copy of " .. tostring(DP.FarmDB().active) .. ", marked" }
end
--- { mob, up, next (seconds), spots } of what is farmed now, or nil.
function DP.Farm()
  local F, db = NS.Farm, DP.FarmDB()
  if not (F and db and on("farm") and db.active) then return nil end
  local c = { mob = db.active, up = 0, spots = {} }
  local S = F.Spots
  local now = time()
  for _, z in ipairs(S and S.List(db, db.active) or {}) do
    local words, ink, key = S.ZoneTimer(z, now)
    if words == "up" then c.up = c.up + 1
    elseif type(key) == "number" and key > 0 and key < 1e5 and (not c.next or key < c.next) then c.next = key end
    c.spots[#c.spots + 1] = { z = z, words = words, ink = ink, key = key }
  end
  table.sort(c.spots, function(a, b) return (a.key or 0) < (b.key or 0) end)
  return c
end
function DP.SpotLines(c)
  local out = {}
  for i = 1, math.min(3, #c.spots) do out[i] = { "Spot " .. tostring(c.spots[i].z.mark or i), c.spots[i].words } end
  return out
end
--- THE QUESTS TAB (Arn, 23 Nov, sketch A of https://claude.ai/artifact/8LEySToLRTS5WE7LLFjoQ6 - "A build it"): what the next-target
--- key goes for out in the world, in its order. The ones that fit in one press are lit, the first in gold; NEAR = its nameplate
--- seen in the last minute; a click puts one first (QuestMob.lua's QM.Pin), again lets it go.
function DP.QuestRows()
  local QM, out = NS.QuestMob, {}
  if not QM then return out end
  if not on("questmob") then
    out[1] = { text = "Next quest mob is off", sub = "one key: the nearest creature your quests need, skulled", right = "TURN ON", ink = "accent",
      act = { word = "turn on", fn = function() R:SetEnabled("questmob", true) end } }
    return out
  end
  local fit, seen = 0, {}
  for _, e in ipairs(QM.rows or {}) do                   -- (which names the press holds: the same walk as QM.Macro)
    for _, n in ipairs(e.names) do if (QM.macro or ""):find("[noexists] " .. n .. "\n", 1, true) then seen[e] = true end end
  end
  for i, e in ipairs(QM.rows or {}) do
    local lit = seen[e] and true or false
    if lit then fit = fit + 1 end
    out[i] = { mark = tostring(i), text = e.name, sub = e.title, right = (e.seen and "NEAR " or "") .. e.have .. "/" .. e.need,
      ink = e.seen and "gold" or "ink2", tint = (lit and fit == 1) and "gold" or lit and "accent" or "ink2",
      tip = (e.name == QM.pin and "First in line. Click: let it go" or "Click: put it first in line") .. (lit and "" or " (it waits: the press fits only so many names)"),
      act = { word = "first", fn = function() QM.Pin(e.name) end } }
  end
  return out
end

function DP.FarmRows(tab)
  local F, db = NS.Farm, DP.FarmDB()
  local out = {}
  if tab == 3 then return DP.QuestRows() end
  if not (F and db) then return out end
  if tab == 2 then
    local c, S = DP.Farm(), F.Spots
    local map, px, py
    if c and #c.spots > 0 then map, px, py = S.Here() end
    for i, s in ipairs(c and c.spots or {}) do
      -- (how far, and every place in it under the mouse: what the old timer window had, 25 Dec 2026)
      local far = map and s.z.map == map and S.Yards(map, px, py, s.z.x, s.z.y) or nil
      local tip = {}
      for n, sb in ipairs(#s.z.subs > 1 and s.z.subs or {}) do tip[n] = "Place " .. n .. ": " .. S.Describe(sb, time()) end
      local m = tonumber(s.z.mark)
      local pic = m and m >= 1 and m <= 8 and NS.Bosses and NS.Bosses.MARK_ICON and (NS.Bosses.MARK_ICON .. m) or nil
      out[i] = { mark = not pic and tostring(s.z.mark or i) or nil, pic = pic, text = (pic and "" or "Spot " .. i .. ", ") .. (far and (far <= S.Radius(db) and "you are here" or math.floor(far + 0.5) .. " yd away") or "not on this map"), right = s.words,
        tip = tip[1] and table.concat(tip, "\n") or nil,
        ink = s.ink == "good" and "good" or s.ink == "gold" and "gold" or "ink2", tint = s.words == "up" and "good" or nil }
    end
    return out
  end
  for i, e in ipairs(F.Entries(db)) do
    local isOn = e.name == db.active
    -- (the colour pass, 22 Nov: the one you farm in green, why it is on the list under its name)
    local subw = e.guide and "your guide's target" or (e.count or 0) > 0 and (e.count .. " killed in a row") or nil
    out[i] = { mark = isOn and "v" or tostring(i), text = e.name, right = isOn and "FARMING" or (e.guide and "RXP" or (e.count or 0) > 1 and ("x" .. e.count) or ""), ink = isOn and "good" or e.guide and "accent" or "ink2",
      tint = isOn and "good" or nil, sub = subw,
      tip = isOn and "Click: stop farming it" or "Click: farm it", act = { word = "farm", fn = function() F.SetActive(db, e.name) end } }
  end
  return out
end

-- A PAGE FOR EVERY TOOL (Arn, 22 Nov: "we need to make all the tools into apps"): a tool without a page of its own gets one made of
-- what it already told the options window - its switch, its options, its window. Off, it is in the store with GET.
DP.OWN = { bosses = true, rides = true, farm = true, deck = true,
  questmob = true }     -- (Arn, 23 Nov: "this tool should go in farm" - the quest mob lives on the Farm page's QUESTS tab, no app of its own)
--- One option as a row. `tool` = whose settings. (22 Dec 2026, the settings page: its words from Tools/PhoneSettings.lua, a switch as
--- a pill, a choice with every choice in sight; `right` and `act` still say it for a page with no room for those.)
function DP.OptionRow(tool, opt)
  local db = tool.name ~= DP.GENERAL and R:DBFor(tool) or nil
  local row = { tip = opt.help, flush = true }
  row.text, row.sub = opt.label, nil
  if DP.OptionWords then row.text, row.sub = DP.OptionWords(tool.name, opt) end
  row.ask = opt.ask                                         -- (false = the search line only opens its page)
  row.over = (opt.markPreview or opt.rivalPreview) and NS.BG and NS.BG.PhonePreview
    and function(on) NS.BG.PhonePreview(on and (opt.markPreview and "bg" or "rivals") or nil, D and D.frame) end or nil
  local v
  if opt.get then v = opt.get(db) end
  if opt.kind == "toggle" then
    row.right, row.ink = v and "ON" or "OFF", v and "good" or "dim"
    row.sw = v and true or false
    row.act = { word = "switch", chip = true, fn = function() opt.set(db, not opt.get(db)) end }
  elseif opt.kind == "seg" then
    row.right = tostring(v)
    row.seg = { values = opt.values, pick = function(i) opt.set(db, opt.values[i]) end }
    for i, x in ipairs(opt.values) do if x == v then row.seg.at = i end end
    row.act = { word = "next", chip = true, fn = function()
      local at = 0
      for i, x in ipairs(opt.values) do if x == opt.get(db) then at = i end end
      opt.set(db, opt.values[at % #opt.values + 1])
    end }
  elseif opt.kind == "step" then
    row.right = tostring(opt.show and opt.show(db) or v)
    local function by(sign)
      local n = (tonumber(opt.get(db)) or 0) + sign * (opt.step or 1)
      opt.set(db, math.max(opt.min or n, math.min(opt.max or n, n)))
    end
    row.less = { word = "-", fn = function() by(-1) end }
    row.more = { word = "+", fn = function() by(1) end }
  elseif opt.kind == "button" then
    row.right, row.ink = tostring(opt.button or "press"):upper(), "accent"
    row.act = { word = "press", chip = true, fn = function() opt.action(db) end }
  end
  return row
end
function DP.ToolRows(tool)
  local out = {}
  -- (`when`: one that means nothing until another is on - the word to whisper)
  local db = tool.name ~= DP.GENERAL and R:DBFor(tool) or nil
  -- (`group`: those that belong together, under a heading of their own - Nav's reticle)
  local group
  for _, opt in ipairs(tool.options or {}) do
    if not opt.when or opt.when(db) then
      if opt.group and opt.group ~= group then out[#out + 1] = { head = true, text = opt.group, card = opt.group } end
      group = opt.group
      local row = DP.OptionRow(tool, opt)
      row.card = group
      out[#out + 1] = row
    end
  end
  return out
end
-- THE TOOL ITSELF, IN THE PHONE (Arn, 22 Nov: "these apps i want them to open in the phone like apps, right now the apps are just
-- options"): Tools/Apps/<Name>.lua hands DP.App[key] = function(tool, db) -> { page, card, badge, art } (dev/APPS.md). Its options
-- are the last tab, SETTINGS. A tool without one shows its options alone.
DP.App = DP.App or {}
DP.SET = "SETTINGS"
function DP.Page(key, tool, name, app)
  local about = (tool.desc:sub(1, 1):upper() .. tool.desc:sub(2)) .. "."
  if app and not app.page then app = nil end                -- (a tool whose page is another app's: its options, not an empty page first)
  local p = app and app.page or {}
  local function own(tab) return app and (tab or 1) <= DP.OwnTabs(p) end
  local function part(k) return p[k] and function(tab) if own(tab) then return p[k](tab) end end or nil end
  local out = {}
  for k, v in pairs(p) do out[k] = v end                     -- (tour, tick, steps as they are)
  out.title = p.title or function() return name end
  out.kicker = p.kicker or function() return "" end
  for _, k in ipairs({ "boxes", "hero", "icons", "say", "find", "big" }) do out[k] = part(k) end
  out.hero = DP.HeaderHero(key, app and app.name or name, out.hero, function() return on(key) end)
  out.tabs = app and function()
    local t = {}
    for i, x in ipairs(p.tabs and p.tabs() or { name:upper() }) do t[i] = x end
    t[#t + 1] = DP.SET
    return t
  end or nil
  out.settings, out.setTab = app and "BiSTools:" .. key or nil, app and true or nil      -- (on the phone SETTINGS stands once, at the foot: 24 Dec)
  out.rows = function(tab)
    if own(tab) then return p.rows and p.rows(tab) or {} end
    local rows = DP.ToolRows(tool)
    -- a tool folded into this app (22 Nov: Disenchant into Processing): its switch and its options under its own heading
    for _, k in ipairs(app and app.alsoTools or {}) do
      local t = R:Get(k)
      if t then
        local tn = t.title or t.name
        rows[#rows + 1] = { head = true, text = tn:upper(), right = "" }
        local is = on(k)
        rows[#rows + 1] = { text = (t.desc:sub(1, 1):upper() .. t.desc:sub(2)), right = is and "ON" or "OFF", ink = is and "good" or "dim",
          act = { word = "switch", chip = true, fn = function() R:SetEnabled(k, not on(k)) end } }
        for _, r in ipairs(DP.ToolRows(t)) do rows[#rows + 1] = r end
      end
    end
    return rows
  end
  out.text = function(tab) if own(tab) then return p.text and p.text(tab) or nil end return about end
  out.keys = function(tab)
    if own(tab) then return p.keys and p.keys(tab) or {} end
    return { { word = "TURN OFF", peek = true, fn = function() R:SetEnabled(key, false) D.page = "home" end } }
  end
  return out
end
--- THE PLACE'S PAINTED BANNER (21 Dec 2026, the redo: the loading screen, painted - Tools/BossBanners.lua, generated): the
--- file, where the picture sits in it, its shape; nil for a place with none (the boss alone, as before).
DP.BANNERS = "Interface\\AddOns\\BiSTools\\Media\\Banners\\"
function DP.Banner(map)
  local B = NS.BossBanners
  if not (B and map) then return nil end
  map = B.SAME[map] or map
  local w = B[map]
  if type(w) ~= "number" then return nil end
  return DP.BANNERS .. map, { 0, w / B.W, 0, 1 }, w / B.H
end
--- THE APP'S PAINTED HEADER (21 Dec 2026, the redo's look A: "a painted picture across its top third"; Arn: "yes paint the
--- pictures" - plan/ui-redo dev/appheaders.py, six painted sheets): Media/Headers/<key>.blp, Tools/AppHeaders.lua (GENERATED).
--- An app with none = the painted forest road (`fallback`); nil only when the file list is missing.
DP.HEADERS = "Interface\\AddOns\\BiSTools\\Media\\Headers\\"
function DP.Header(key)
  local H = NS.AppHeaders
  if not H then return nil end
  if type(H[key]) ~= "number" then key = "fallback" end
  local w = H[key]
  if type(w) ~= "number" then return nil end
  return DP.HEADERS .. key, { 0, w / H.W, 0, 1 }, w / H.H
end
--- An app page's top: its own hero as it is when that is a number or a painting of its own; a creature (a model) stands on
--- the app's painting; none = the painting with the app's name and ON / OFF on its band.
function DP.HeaderHero(key, name, own, isOn)
  return function(tab)
    local h = own and own(tab)
    if h and h.art ~= "model" then return h end
    local file, cut, aspect = DP.Header(key)
    if not file then return h end
    if h then h.art, h.file, h.cut, h.aspect = "paint", file, cut, aspect return h end
    if D and D.trying then return { art = "paint", file = file, cut = cut, aspect = aspect, big = "" } end      -- (the store's look into it: its name stands over it, GET under it)
    local state = isOn and isOn()
    return { art = "paint", file = file, cut = cut, aspect = aspect, big = name, gone = state ~= false,      -- (on: it only says the title again)
      small = state == true and "ON" or state == false and "OFF - TURN ON below" or nil }
  end
end
function DP.OwnTabs(p) return p.tabs and #p.tabs() or 1 end
function DP.Tools()
  if not (D and D.Register) or DP.toolsIn then return false end
  DP.toolsIn = true
  if DP.InnervateHello then DP.InnervateHello() end        -- (the first day's card for who gives or asks)
  local n = 0
  for key, tool in R:Each() do
    n = n + 1
    if not DP.OWN[key] then
      local name = tool.title or tool.name
      name = ({ bg = "BG", xp = "XP", ["rivals & pals"] = "Rivals" })[name] or (name:sub(1, 1):upper() .. name:sub(2))
      local app = DP.App[key]
      if app then
        local fine, a = pcall(app, tool, function() return R:DBFor(tool) end)
        if not fine and geterrorhandler then geterrorhandler()(a) end
        app = fine and type(a) == "table" and a or nil
      end
      D.Register{
        owner = "BiSTools", key = "tool-" .. key, name = app and app.name or name, icon = name:sub(1, 2), art = app and app.art, order = 40 + n / 100, quietOff = true,
        hidden = app and app.hidden or nil,                    -- (folded into another app: no icon of its own)
        about = (tool.desc:sub(1, 1):upper() .. tool.desc:sub(2)) .. ".",
        state = function() return on(key) and "on" or "off" end,
        turnOn = { word = "TURN ON", fn = function() R:SetEnabled(key, true) end },
        badge = app and app.badge, card = app and app.card,
        page = DP.Page(key, tool, name, app),
      }
    end
  end
  if NS.Families then NS.Families.Hand() end                 -- (31 tools, 15 words on home: Families.lua)
  return true
end

function DP.Register()
  if not (D and D.Register) or DP.done then return false end
  DP.done = true
  local store = function() local d = NS.DB() d.deckStore = type(d.deckStore) == "table" and d.deckStore or {} return d.deckStore end
  local state, turnOn = gate("bosses")
  DP.bosses = D.Register{
    owner = "BiSTools", key = "bosses", name = "Bosses", icon = "Bo", order = 10, store = store,
    state = state, turnOn = turnOn, about = "The bosses of the dungeon you are in, and your quests for it: who is down, who is found, one button to mark them.",
    badge = function() local c = DP.Boss() return c and (c.all - c.down) or nil end,
    card = {
      prio = function() local c = DP.Boss() return c and c.down < c.all and 8 or nil end,
      lines = function()
        local c = DP.Boss()
        -- (a large card: who comes after)
        local list, BF = {}, DP.Place()
        for _, e in ipairs(BF and BF.bosses or {}) do if e ~= c.next and BF.State(e) ~= "down" and #list < 3 then list[#list + 1] = { e.name, BF.State(e) == "marked" and "MARKED" or nil } end end
        return { "BOSSES", c.down .. " of " .. c.all .. " down", "Next: " .. (c.next and c.next.name or "-"), c.down .. " / " .. c.all, "ink2", hot = c.found > 0, list = list }
      end,
      buttons = function()
        local BF, out = DP.Place(), {}
        if BF and BF.tab ~= "quest" then
          local m, e = BF.FindMacro()
          if e then out[1] = DP.Seek(e, "FIND", m, function() BF.findFor = e BF.AfterFind() end) end
        end
        out[#out + 1] = { word = "OPEN", peek = true, fn = function() D.Open("BiSTools:bosses") end }
        return out
      end,
    },
    page = {
      settings = "BiSTools:bosses",
      tour = { { text = "The bosses of where you stand, in order. MARK targets and marks one; FIND looks for the next.", note = "QUESTS has what your log wants here." },
        { text = "In a fight the buttons go away: the old boss phone stays for that." } },
      title = function() local BF = DP.Place() return BF and (BF.data and BF.data.name or BF.outName) or "Bosses" end,
      kicker = function() return "bosses" end,
      boxes = function() return DP.BossBoxes() end,
      tabs = function() local BF = DP.Place() return { "BOSSES", "QUESTS " .. (BF and BF.quests and #BF.quests or 0) } end,
      rows = DP.Rows,
      tick = true,
      hero = function(tab)
        local BF = DP.SyncTab(tab)
        local e = BF and DP.Focus(BF)
        if not e then return nil end
        local npc, display
        if not e.group then npc, display = BF.NpcOf(e) end
        local word = BF.Word(e, BF.State(e))
        local file, cut, aspect = DP.Banner(BF.map)
        return { art = file and "paint" or "model", file = file, cut = cut, aspect = aspect,
          creature = npc, display = display, big = e.name, small = e.note or (word ~= "" and word) or "next to find" }
      end,
      say = function() local BF = DP.Place() return BF and BF.said ~= "" and BF.said or nil end,
      text = function(tab)
        local BF = DP.Place()
        if not BF then return "Walk into a dungeon, or the zone of one's entrance." end
        return tab == 2 and #(BF.quests or {}) == 0 and "No quest in your log for this place." or nil
      end,
      big = function(tab)
        local BF = DP.SyncTab(tab)
        if not BF then return nil end
        local m, e = BF.FindMacro()
        return e and DP.Seek(e, "FIND: " .. e.name, m, function() BF.findFor = e BF.AfterFind() end) or nil
      end,
      keys = function(tab)
        local BF, out = DP.SyncTab(tab), {}
        if not BF then return out end
        local m, n = BF.AllMacro()
        if n > 0 then out[1] = DP.Seek(nil, "MARK ALL " .. n, m, function() BF.AfterAll({ count = n }) end) end
        if tab ~= 2 then
          local sure = DP.resetAt and GetTime() - DP.resetAt <= 5
          out[#out + 1] = { word = sure and "SURE?" or "RESET", peek = true, tip = "A new run: every boss stands again", fn = function()
            if sure then DP.resetAt = nil BF.Reset() else DP.resetAt = GetTime() end
          end }
        end
        out[#out + 1] = DP.PopOut(function() BF.Toggle(true) end, "The boss phone on your screen, beside the deck: its buttons stay in a fight")
        return out
      end,
    },
  }
  D.Register{
    owner = "BiSTools", key = "run", name = "Run", icon = "Rn", order = 11,
    state = state, turnOn = turnOn, about = "A dungeon as steps, in order.",
    shop = { wants = { "raid", "level" }, tells = "Your group sees the marks you set", text = "The quests outside, the quests inside, then the bosses. It goes on by itself as you do them. It comes with Bosses." },
    badge = function() local n = 0 for _, s in ipairs(DP.Steps()) do if not s.done() then n = n + 1 end end return n > 0 and n or nil end,
    page = { tour = { { text = "A dungeon as steps. It goes on by itself when the game says a step is done.", note = "Back, skip and next are yours." } },
      title = function() local BF = DP.Place() return BF and ((BF.data and BF.data.name or BF.outName or "") .. " run") or "Run" end, steps = DP.Steps,
      text = function() return "Walk into a dungeon: its quests and bosses come up as steps." end },
  }
  --- KILLED SIX IN A ROW (Arn, 22 Nov: "maybe like if it notices we killed 6 of the same mob itll suggest adding it to the farm
  --- target"): the name, the count - while nothing is farmed, the kills fresh, and not one you said no to.
  DP.FARM_SUGGEST, DP.FARM_FRESH = 6, 10 * 60
  function DP.FarmSuggest()
    local db = DP.FarmDB()
    local l = db and db.last
    if not (on("farm") and l and not db.active and type(l.name) == "string" and (l.count or 0) >= DP.FARM_SUGGEST) then return nil end
    if not (type(l.at) == "number" and time() - l.at <= DP.FARM_FRESH) then return nil end
    if type(db.noSuggest) == "table" and db.noSuggest[l.name] then return nil end
    return l.name, l.count
  end
  local fState, fTurnOn = gate("farm")
  D.Register{
    owner = "BiSTools", key = "farm", name = "Farm", icon = "Fa", order = 20,
    state = fState, turnOn = fTurnOn, quietOff = true, about = "Pick a mob you kill: fresh copies are found and marked, its spots are timed.",
    badge = function() local c = DP.Farm() return c and c.up or nil end,
    card = {
      -- (22 Nov: it comes by itself - while you farm, and to suggest a mob you keep killing; it was the old box's button)
      tick = true,
      alive = function() return DP.Farm() ~= nil or DP.FarmSuggest() ~= nil end,
      prio = function()
        local c = DP.Farm()
        if c then return c.up > 0 and 6 or 3 end
        return DP.FarmSuggest() and 5 or nil
      end,
      lines = function()
        local c = DP.Farm()
        if not c then
          local name, n = DP.FarmSuggest()
          return { "FARM", "", "Farm " .. tostring(name) .. "?", n .. " kills", "gold", list = { { "Fresh copies found and marked for you" } } }
        end
        return { "FARM", "", c.mob, c.up > 0 and (c.up .. " up") or c.next and clock(c.next) or "", c.up > 0 and "good" or "ink2", list = DP.SpotLines(c) }
      end,
      buttons = function()
        if not DP.Farm() then
          local name = DP.FarmSuggest()
          if not name then return {} end
          return { { word = "FARM IT", tip = "Farm " .. name .. ": a fresh copy is found and marked", fn = function() NS.Farm.SetActive(DP.FarmDB(), name) end },
            { word = "NOT THIS", tip = "Never suggest " .. name .. " again", fn = function()
              local db = DP.FarmDB()
              db.noSuggest = type(db.noSuggest) == "table" and db.noSuggest or {}
              db.noSuggest[name] = true
            end } }
        end
        return { DP.FarmTarget(),
          { word = "STOP", fn = function() NS.Farm.SetActive(DP.FarmDB(), nil) end },
          { word = "SPOTS", peek = true, fn = function() D.defs["BiSTools:farm"].tab = 2 D.Open("BiSTools:farm") end } }
      end,
    },
    page = {
      settings = "BiSTools:farm",
      -- (as a bar: the arrow to the next spawn, FarmArrow.lua; you fight all the while, so the bar stays and the page steps back)
      bar = function() return NS.Farm.Arrow.Bar() end,
      fight = function(kind) return kind == "bar" and DP.Farm() ~= nil end,
      tour = { { text = "Pick a mob: it becomes a live card on home.", note = "Just looking changes nothing." }, { text = "Drag that card onto your screen if you want it there. Its x puts it back." } },
      title = function() return "Farm" end,
      kicker = function() local c = DP.Farm() return c and "farming" or "pick a mob" end,
      boxes = function(tab)
        local c, db = DP.Farm(), DP.FarmDB()
        local QM = NS.QuestMob
        local quests = tab == 3 and { "QUESTS", QM and QM.rows and #QM.rows or 0, "gold" } or nil   -- (sketch A: the third box)
        if not c then
          local n = NS.Farm and db and #NS.Farm.Entries(db) or 0
          if n == 0 then return quests and { quests } or {} end
          return { { "MOBS", n, "accent" }, { "IN A ROW", db.last and db.last.count or 0, "gold" }, quests or { "TO SUGGEST", DP.FARM_SUGGEST, "ink2" } }
        end
        return { { "KILLS", db.last and db.last.name == c.mob and db.last.count or "-", "ink" }, { "UP NOW", c.up, "good" }, quests or { "NEXT", c.next and clock(c.next) or "-", "gold" } }
      end,
      tabs = function()
        local c, QM = DP.Farm(), NS.QuestMob
        return { "MOBS", "SPOTS " .. (c and #c.spots or 0), "QUESTS " .. (QM and on("questmob") and QM.rows and #QM.rows or 0) }
      end,
      rows = DP.FarmRows,
      find = function(tab)                                        -- (typed: farm it; the old window's line)
        if (tab or 1) ~= 1 then return nil end
        return { hint = "a mob's name", get = function() return DP.farmFind or "" end, set = function(v) DP.farmFind = v ~= "" and v or nil end,
          enter = function(v)
            v = tostring(v or ""):match("^%s*(.-)%s*$")
            DP.farmFind = nil
            if v ~= "" then NS.Farm.Search(DP.FarmDB(), v) end
          end }
      end,
      -- the QUESTS tab's big key: what your key does, clickable here too (a secure press; the deck's buttons go away in a fight)
      big = function(tab)
        local QM = NS.QuestMob
        if tab ~= 3 or not (QM and on("questmob")) then return nil end
        if QM.mode ~= "quest" or not QM.rows or not QM.rows[1] or (QM.macro or "") == "" then return nil end
        local key = QM.KeyName()
        return { word = (key and (key .. ": ") or "TARGET: ") .. QM.rows[1].name, macro = QM.macro, peek = true,
          tip = "The nearest of these, targeted, skulled and pinged" .. (QM.Tag() == "off" and ". No tag." or (", tagged: " .. QM.TagWord():lower() .. ".")) }
      end,
      text = function(tab)
        local QM = NS.QuestMob
        if tab == 3 then
          if not (QM and on("questmob")) then return nil end
          if QM.mode == "boss" then return "In a dungeon: your key finds the bosses here (Bosses' FIND)." end
          if QM.mode == "rival" then return "In a battleground: your key targets your rivals." end
          if QM.mode == "none" then return "Here your key has nothing to do." end
          return (#(QM.rows or {}) == 0) and "No kills left in your quest log." or nil
        end
        if tab == 2 and #DP.FarmRows(1) > 0 then
          return #DP.FarmRows(2) == 0 and (DP.Farm() and "No spot yet: each place it dies is kept here, with its clock." or "Pick a mob under MOBS: where it comes back is kept here.") or nil
        end
        return #DP.FarmRows(1) == 0 and "Kill something: it shows up here. Your guide's targets do too." or nil
      end,
      keys = function(tab)
        local QM = NS.QuestMob
        if tab == 3 and QM and on("questmob") then                -- (the QUESTS tab: the TAG - Arn: "a tag sub tool in the farm")
          local t, spell = QM.Tag(), QM.TagSpell()
          return { { word = "TAG: " .. QM.TagWord(), peek = true, ink = t == "off" and "dim" or "good",
            tip = "How a press tags it so it is yours: OFF / ATTACK (start your attack)" .. (spell and (" / " .. spell) or "") .. ". Click: the next",
            fn = function() QM.NextTag() end },
            spell and { word = "SPELL", peek = true, tip = "Which instant tags it: a menu of the ones you know", fn = function() QM.SpellMenu() end }
              or { word = "OFF", peek = true, tip = "Turn the quest mob key off", fn = function() R:SetEnabled("questmob", false) end },
            spell and { word = "OFF", peek = true, tip = "Turn the quest mob key off", fn = function() R:SetEnabled("questmob", false) end } or nil }
        end
        if tab == 2 then
          local c = DP.Farm()
          return c and #c.spots > 0 and { { word = "FORGET", peek = true, tip = "Forget where " .. c.mob .. " comes back, and when", fn = function() NS.Farm.Spots.ClearMob(DP.FarmDB()) end } } or {}
        end
        return #DP.FarmRows(1) > 0 and { { word = "FORGET", peek = true, tip = "Forget the last kill and the typed name, and stop farming", fn = function() NS.Farm.Clear(DP.FarmDB()) end } } or {}
      end,
    },
  }
  local rState, rTurnOn = gate("rides")
  D.Register{
    owner = "BiSTools", key = "rides", name = "Rides", icon = "Ri", order = 30,
    state = rState, turnOn = rTurnOn, about = "When the next zeppelin or boat leaves, timed by your guild.",
    card = {
      tick = true,
      -- pulled out, it always shows the next ride (you put it there on purpose); in the deck only one that is close
      prio = function(out) local r = DP.Ride(out) return r and (r.docked and 9 or 5) or nil end,
      lines = function(out) local r = DP.Ride(out) return { r.docked and "LEAVES IN" or r.kind == "boat" and "BOAT IN" or "ZEPPELIN IN", "", "To " .. tostring(r.to or r.name), clock(r.left), "gold", hot = r.docked, list = DP.OtherRides(r) } end,
    },
    page = {
      settings = "BiSTools:rides",
      title = function() return "Rides" end, kicker = function() return "timed by your guild" end,
      rows = function()
        local out = {}
        for i, r in ipairs(DP.Rides()) do
          -- (the colour pass, 22 Nov: one at the dock in gold; what it is and who timed it under the name)
          local bits = { r.kind == "boat" and "boat" or "zeppelin" }
          if r.docked then bits[#bits + 1] = "at the dock" end
          if type(r.sure) == "number" then bits[#bits + 1] = r.sure .. "% sure" end      -- (who timed it: under the mouse, the line has no room for both)
          out[i] = { mark = tostring(i), text = "To " .. tostring(r.to or r.name), right = r.timed and clock(r.left) or "?", ink = r.docked and "gold" or r.timed and "accent" or "dim",
            tint = r.docked and "gold" or nil, sub = table.concat(bits, ", "), tip = (r.line or "") .. (r.by and ((r.line and "\n" or "") .. "Timed by " .. tostring(r.by)) or "") }
        end
        return out
      end,
      boxes = function()
        local list = DP.Rides()
        if #list == 0 then return {} end
        local timed, docked = 0, 0
        for _, r in ipairs(list) do if r.timed then timed = timed + 1 end if r.docked then docked = docked + 1 end end
        local nxt = DP.Ride(true)
        return { { "NEXT", nxt and clock(nxt.left) or "-", "gold" }, { "AT THE DOCK", docked, docked > 0 and "good" or "dim" }, { "TIMED", timed .. " / " .. #list, "accent" } }
      end,
      text = function() return #DP.Rides() == 0 and "No zeppelin or boat from here." or nil end,
    },
  }
  -- the painted headers on the deck's own pages too (the boss app's banner wins where a place has one)
  for _, k in ipairs({ "bosses", "run", "farm", "rides" }) do
    local d = D.defs["BiSTools:" .. k]
    if d and type(d.page) == "table" then
      d.page.hero = DP.HeaderHero(k, d.name, d.page.hero, k ~= "run" and function() return on(k) end or nil)
    end
  end
  return true
end
DP.Register()

R:Register({
  name = "deck",
  desc = "the phone: every tool as an app, live cards, every setting; folds to its header",
  usage = "/bist deck  |  /bist deck pad|theme <name>|pin <profile>|unpin",
  defaultOff = true,
  -- A NEW INSTALL (Arn, 21 Dec 2026: "Start in a minimized view of just the header"): the deck is the addon's face now - on,
  -- folded to its header. An existing save keeps its switch as it is (the 1.0 freeze).
  newOn = true,
  OnNew = function(sv) sv.deckStore = { deck = { folded = true, theme = "glass" } } end,      -- (Glass: the look on the store's pictures; the first step asks)
  defaults = {},
  OnLogin = function() DP.Tools() end,
  OnEnable = function() if D then D.visit = nil DP.Tools() if D.Off then D.Off(false) end D.Show() if NS.Live then NS.Live.Farm() end end end,
  OnDisable = function() if D then D.Hide() if D.Off then D.Off(true) end end end,
  OnSlash = function(_, _, args)
    if not D then return NS.Print("deck: the kit did not load") end
    local cmd, rest = (args or ""):match("^(%S*)%s*(.-)$")
    cmd = (cmd or ""):lower()
    if cmd == "wide" or cmd == "tall" then             -- (21 Dec: the wide phone is gone - Arn: "we can resize the other tall view")
      D.Show() D.Flip()
      if cmd == "wide" then NS.Print("deck: the wide view is gone - drag the phone's corner to resize it") end
    elseif cmd == "pin" then
      for _, p in ipairs(D.PROFILES) do if p:lower() == rest:lower() then D.Pin(p) return NS.Print("deck: pinned to %s", p) end end
      NS.Print("deck: profiles are %s", table.concat(D.PROFILES, ", "))
    elseif cmd == "pad" then
      -- the pad holds the deck only while asked to (B gives it back): it stands open all evening
      if not D.Focus(not D.focused) then NS.Print("deck: no gamepad kit, or a fight") end
    elseif cmd == "theme" then
      local names = {}
      for _, t in ipairs(D.THEMES) do
        if rest ~= "" and (t.key == rest:lower() or t.name:lower() == rest:lower()) then D.Show() D.SetTheme(t.key) return NS.Print("deck: theme %s", t.name) end
        names[#names + 1] = t.name
      end
      NS.Print("deck: themes are %s (now %s)", table.concat(names, ", "), D.Theme().name)
    elseif cmd == "lock" then if not D.Lock() then NS.Print("deck: not in a fight") end
    elseif cmd == "wall" then NS.Walls.Slash(rest)
    elseif cmd == "unpin" then D.Pin(nil) NS.Print("deck: it follows you again")
    else D.Toggle() end
  end,
})

--- A tool's app on the phone, when the deck is on. Answers whether it opened.
function DP.OpenApp(key)
  local id = DP.AppId(key)
  return id and D.Open(id) and true or false
end
--- A tool's page on the phone (rides, farm and bosses have one of the deck's own), when the phone is on.
function DP.AppId(key)
  if not DP.IsOn() then return nil end
  return D.defs["BiSTools:" .. key] and "BiSTools:" .. key or D.defs["BiSTools:tool-" .. key] and "BiSTools:tool-" .. key or nil
end
--- A window of the game opens (mailbox, bank): the phone goes to its app; the window shuts: the phone is again what it was - unless you went elsewhere on it.
DP.visits = {}
function DP.Visit(key)
  local id = "BiSTools:tool-" .. key
  if not DP.IsOn() or D.fight or (InCombatLockdown and InCombatLockdown()) then return false end
  local st, trail = D.Store(), {}
  if D.Showing(id) then                                    -- (on it already: when the box shuts, the app before it - Arn, 23 Dec: "i think we go back to home screen or previous app")
    if D.page ~= id or DP.visits[key] then return false end
    for i, t in ipairs(D.trail or {}) do trail[i] = t end
    local before = table.remove(trail)
    DP.visits[key] = { open = true, page = before and D.defs[before.id] and before.id ~= id and before.id or "home", trail = trail }
    return true
  end
  for i, t in ipairs(D.trail or {}) do trail[i] = t end
  local was = { open = D.frame and D.frame:IsShown() and true or false, folded = st.folded, page = D.page, trail = trail, locked = D.locked }
  if not DP.OpenApp(key) then return false end
  DP.visits[key] = was
  return true
end
function DP.VisitEnd(key)
  local was = DP.visits[key]
  DP.visits[key] = nil
  if not was or D.page ~= "BiSTools:tool-" .. key or not (D.frame and D.frame:IsShown()) then return false end
  D.page, D.trail = was.page or "home", was.trail
  if was.locked and D.Lock then                             -- (it was locked: it is again)
    if was.open then return D.Lock(D.page) end
    D.locked, D.Mine().locked = true, true
  end
  if was.open then D.Dirty(true) elseif was.folded then D.Fold() else D.Close() end
  return true
end
--- A BOX YOU STAND AT (mailbox, bank): `shut` runs once when the game says it closed OR when you are DP.FAR yards from where it opened (Arn,
--- 23 Dec: "after i walk away from the mail box this stayed open"). `kind` = the game's name for it (Enum.PlayerInteractionType). One look a
--- second, only while it is open; DP.Left(key) = it is known to be shut.
DP.FAR, DP.OFF, DP.stands = 12, 5, {}
local function where()
  if type(UnitPosition) ~= "function" then return nil end
  local ok, n, w = pcall(UnitPosition, "player")
  if ok and not (issecretvalue and (issecretvalue(n) or issecretvalue(w))) and type(n) == "number" and type(w) == "number" then return n, w end
end
local function gone(s, yd)
  local a, b = where()
  return s.n and a and (a - s.n) ^ 2 + (b - s.w) ^ 2 > yd ^ 2
end
--- (Walked off, DP.OFF yards or more, with its page in front of you: the pill says so - Arn: "we can say like bluetooth connection lost". Shut by hand = not a word.)
function DP.Left(key)
  local s = DP.stands[key]
  DP.stands[key] = nil
  if s and gone(s, DP.OFF) and D and D.Ring and D.frame and D.frame:IsShown() and D.page == "BiSTools:tool-" .. key and C_Timer and C_Timer.After then
    C_Timer.After(0.1, function() D.Ring{ id = "link:" .. key, kind = "link", small = true, title = s.name, need = "Connection lost", pic = s.pic, secs = 5 } end)
  end
end
function DP.Stand(key, kind, shut, name, pic)
  local n, w = where()
  local s = { n = n, w = w, kind = kind, shut = shut, name = name, pic = pic }
  DP.stands[key] = s
  local function look()
    if DP.stands[key] ~= s then return end
    if gone(s, DP.FAR) then DP.Left(key) shut() return end
    C_Timer.After(1, look)
  end
  if n and C_Timer and C_Timer.After then C_Timer.After(1, look) end
end
DP.standEv = CreateFrame("Frame")
pcall(DP.standEv.RegisterEvent, DP.standEv, "PLAYER_INTERACTION_MANAGER_FRAME_HIDE")
DP.standEv:SetScript("OnEvent", function(_, _, kind)
  if issecretvalue and issecretvalue(kind) then return end
  local E = type(Enum) == "table" and Enum.PlayerInteractionType
  if type(E) ~= "table" or kind == nil then return end
  for key, s in pairs(DP.stands) do if E[s.kind] == kind then DP.Left(key) s.shut() return end end
end)
function DP.IsOn() return (D and R:Enabled("deck")) and true or false end
--- The minimap button, /bist and the key: is the phone switched on? Then open / close it. Answers true when it did.
function DP.Toggle()
  if not DP.IsOn() then return false end
  D.Toggle()
  return true
end
function BiSTools_ToggleDeck() if not DP.Toggle() and D then R:SetEnabled("deck", true) end end    -- the key (Key Bindings > BiS Tools)
_G.BINDING_NAME_BISTOOLS_DECK = "The phone"

--- Into a dungeon with the deck on: its Bosses app instead of the old boss phone (Arn, 22 Nov: "move the boss phone into the Bosses app").
--- POP OUT (22 Nov 2026, Arn: "my go to is click old phone so i can use another tool. new people might now know old phone"): the tool's
--- own window on the screen, and the phone steps back to where you came from, free for another app. One word for every app.
DP.POP = "POP OUT"
function DP.PopOut(open, tip)
  return { word = DP.POP, old = true, peek = true, tip = tip, fn = function()
    open()
    if not D then return end
    local t = D.trail and D.trail[#D.trail]
    if t and D.defs[t.id] and t.id ~= D.page then table.remove(D.trail) D.page = t.id else D.page = "home" end
    D.Dirty(true)
  end }
end
--- Is the phone on (the kit loaded and the deck tool switched on)?
function DP.DeckOn() return (D and D.Open and R:Enabled("deck")) and true or false end
function DP.BossesHere()
  if not (D and D.Open and R:Enabled("deck")) then return false end
  D.defs["BiSTools:bosses"].tab = 1
  return D.Open("BiSTools:bosses") and true or false
end
--- Does the phone show this app's live card now (home open, or the card or its app out on the screen)? Then the old card stays away.
function DP.CardSeen(id)
  if not (D and D.IsPinned and R:Enabled("deck")) then return false end
  if D.IsPinned(id) or (D.IsOut and D.IsOut(id)) then return true end
  local f = D.mainSurf and D.surf ~= D.mainSurf and D.mainSurf.frame or D.frame
  return f and f:IsShown() and (D.page or "home") == "home" or false
end
--- Is the Rides card out on the screen? Then the old rides card stays away: one or the other (Tools/Rides.lua asks).
-- (... or on the open phone: Arn, 22 Nov, both of them side by side)
function DP.RidePinned()
  if not (D and D.IsPinned and R:Enabled("deck")) then return false end
  if D.IsPinned("BiSTools:rides") or (D.IsOut and D.IsOut("BiSTools:rides")) then return true end
  local f = D.mainSurf and D.surf ~= D.mainSurf and D.mainSurf.frame or D.frame
  if not (f and f:IsShown()) or D.Locked and D.Locked() then return false end
  return D.page == "BiSTools:rides" or ((D.page or "home") == "home" and DP.Ride() ~= nil)
end

-- what moves a card (D.Dirty is a flag: whatever is on the screen - the phone, an app or a card out of it - paints once a second at most)
if NS.Bosses then
  local paint = NS.Bosses.Paint
  NS.Bosses.Paint = function(...)
    if D then D.Dirty() end
    return paint(...)
  end
end
