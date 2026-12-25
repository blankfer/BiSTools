-- BiSTools / Tools / Processing.lua - BiS> PROCESSING (6 Nov 2026). The plan: dev/PROCESSING.md.
--
-- Arn: "a processing [mode] ... lists all our stuff for our profession ... clicking it disenchants". Its page is the phone's
-- Processing app (Tools/Apps/Processing.lua); this file is what it knows. The window it had (a cockpit page with a skill tape)
-- went on 25 Dec 2026 ("this is all legacy stuff").
--
-- ENCHANTING FIRST (Chainheal is the enchanter; mining waits for a miner to test on).
--
-- NEVER THE WRONG ITEM (Arn: "two items of the same name ... one of them can have an enchant ... it might accidentally
-- delete my gear"): a row is ONE item by its GUID (the item's own unique id). Its key is SECURE (Disenchant is
-- a spell cast on an item: a bag and a slot); the press asks what sits in that slot NOW and a different GUID casts nothing
-- (`act.ok` in the app). Soulbound = SHIFT-click. Alt-click is never used (Gargul rolls on it).
-- ONE warning per mixed name, none for ten identical crafts (Arn: "we don't want to keep saying it 10 times").
-- SKIP on a row = ignore that one item (by GUID).
--
-- A ROD (Arn: "higher levels requires a rod"): Forever's rule is not written down anywhere we could find, so the
-- game's own refusal teaches it - "Requires <rod>" after one of our clicks is said at the page's foot (P.said) and remembered
-- against that item level (db.blocked); a disenchant that goes through at that level forgets it.
--
-- LEAN: a bag change is one walk of the bags (the phone's
-- "anything ready?"), and only for a character that knows Disenchant. Nothing ticks.
local _, NS = ...
local R = NS.Registry
local P = {}
NS.Proc = P

P.SPELL, P.LINE = 13262, 333                    -- Disenchant; Enchanting's skill line
P.GLOW = 0.35                                   -- the hover wash, clearly seen
P.BAGS = 4
-- the skill an item level needs to disenchant: the classic table (uncommon), UNVERIFIED on Forever - the game's
-- refusal corrects it
P.GATES = { { 20, 1 }, { 25, 25 }, { 30, 50 }, { 35, 75 }, { 40, 100 }, { 45, 125 }, { 50, 150 }, { 55, 175 }, { 60, 200 },
            { 65, 225 } }

local function plain(v)
  if issecretvalue and issecretvalue(v) then return nil end
  return v
end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local r = { pcall(fn, ...) }
  if not r[1] then return nil end
  return unpack(r, 2, table.maxn(r))
end
local function now() return (GetTime and GetTime()) or 0 end
local function fighting() return InCombatLockdown and InCombatLockdown() and true or false end
local function K() return NS.Farm end
local function rgb(name) return NS.T.rgb(name) end

function P.Need(ilvl)
  if type(ilvl) ~= "number" then return nil end
  for _, g in ipairs(P.GATES) do if ilvl <= g[1] then return g[2] end end
  return 225 + math.ceil((ilvl - 65) / 5) * 25
end

function P.Knows()
  if IsPlayerSpell and ask(IsPlayerSpell, P.SPELL) then return true end
  return IsSpellKnown and ask(IsSpellKnown, P.SPELL) and true or false
end

--- My enchanting skill, or nil.
function P.Skill()
  if GetProfessions and GetProfessionInfo then
    for _, i in ipairs({ ask(GetProfessions) }) do
      if type(i) == "number" then
        local _, _, rank, _, _, _, line = ask(GetProfessionInfo, i)
        if plain(line) == P.LINE then return plain(rank) end
      end
    end
  end
  return nil                                           -- (GetSkillLineInfo is gone on Forever - the fence, 6 Nov)
end

function P.SpellName()
  local n = C_Spell and C_Spell.GetSpellName and plain(ask(C_Spell.GetSpellName, P.SPELL))
  return type(n) == "string" and n ~= "" and n or "Disenchant"
end

function P.GUID(bag, slot)
  if not (C_Item and C_Item.GetItemGUID and ItemLocation and ItemLocation.CreateFromBagAndSlot) then return nil end
  local loc = ask(ItemLocation.CreateFromBagAndSlot, ItemLocation, bag, slot)
  if not loc then return nil end
  if C_Item.DoesItemExist and not ask(C_Item.DoesItemExist, loc) then return nil end
  return plain(ask(C_Item.GetItemGUID, loc))
end

local function ilvlOf(link)
  local n = C_Item and C_Item.GetDetailedItemLevelInfo and plain(ask(C_Item.GetDetailedItemLevelInfo, link))
  if type(n) == "number" then return n end
  local _, _, _, lv = ask((C_Item and C_Item.GetItemInfo) or GetItemInfo, link)
  return plain(lv)
end

function P.Enchanted(link)
  local e = type(link) == "string" and link:match("item:%-?%d+:(%-?%d*)")
  return e ~= nil and e ~= "" and e ~= "0"
end

--- The rod the game asked for at this item level, if any (the lowest blocked level at or under it).
function P.BlockedAt(db, ilvl)
  local best, msg
  for lv, m in pairs((db and db.blocked) or {}) do
    if type(ilvl) == "number" and ilvl >= lv and (not best or lv < best) then best, msg = lv, m end
  end
  return msg
end

--- Everything in the bags to disenchant: one entry per item, ready ones first, a mixed name warned once.
function P.Items(db)
  db = db or P.db or {}
  local out, ignored = {}, 0
  if not P.Knows() or not (NS.DE and NS.DE.Kind) then P.ignoredN = 0 return out, 0 end
  local C = C_Container
  local skill = P.Skill()
  for bag = 0, P.BAGS do
    for slot = 1, (plain(ask(C and C.GetContainerNumSlots, bag)) or 0) do
      local kind = NS.DE.Kind(bag, slot)
      if kind then
        local guid = P.GUID(bag, slot)
        local isIgnored = guid ~= nil and db.ignore and db.ignore[guid] ~= nil
        if isIgnored and not db.showIgnored then
          ignored = ignored + 1
        else
          local info = ask(C.GetContainerItemInfo, bag, slot) or {}
          local link = plain(info.hyperlink) or plain(ask(C.GetContainerItemLink, bag, slot))
          local lv = link and ilvlOf(link)
          local need = P.Need(lv)
          out[#out + 1] = {
            bag = bag, slot = slot, guid = guid, link = link, kind = kind, ilvl = lv, need = need,
            id = plain(info.itemID), icon = plain(info.iconFileID), quality = plain(info.quality),
            name = (link and link:match("%[(.-)%]")) or ("item " .. tostring(plain(info.itemID))),
            enchanted = P.Enchanted(link), ignored = isIgnored,
            above = type(skill) == "number" and type(need) == "number" and need > skill or false,
            blocked = P.BlockedAt(db, lv),
            sets = NS.DE.InSets and NS.DE.InSets(bag, slot) or nil,      -- in an equipment set: never by a plain click
          }
        end
      end
    end
  end
  table.sort(out, function(a, b)
    local ra, rb = not (a.above or a.blocked), not (b.above or b.blocked)
    if ra ~= rb then return ra end
    if a.name ~= b.name then return a.name < b.name end
    if a.enchanted ~= b.enchanted then return not a.enchanted end
    if a.bag ~= b.bag then return a.bag < b.bag end
    return a.slot < b.slot
  end)
  -- ONE warning per mixed name (an enchanted or soulbound one among plain ones), on the first of them
  local groups = {}
  for _, e in ipairs(out) do
    if not e.ignored then groups[e.name] = groups[e.name] or {} table.insert(groups[e.name], e) end
  end
  for _, g in pairs(groups) do
    local mixed = false
    for i = 2, #g do
      if g[i].enchanted ~= g[1].enchanted or g[i].kind ~= g[1].kind then mixed = true end
    end
    if mixed then g[1].warn = true end
  end
  P.ignoredN = ignored
  return out, ignored
end

--- How many are ready right now - counted on a bag change, never per paint.
function P.Recount()
  local n = 0
  if R:Enabled("processing") and P.Knows() then
    for _, e in ipairs(P.Items(P.db)) do if not (e.above or e.blocked or e.ignored or e.sets) then n = n + 1 end end
  end
  P.count = n
  return n
end
P.count = 0

--- What the page says at its foot: the game's own refusal, "shift-click", "the item moved".
function P.Say(text) P.said = text end

function P.Ignore(e)
  local db = P.db
  if not (db and e and e.guid) then return end
  db.ignore = db.ignore or {}
  if db.ignore[e.guid] then db.ignore[e.guid] = nil else db.ignore[e.guid] = e.name end
  P.Recount()
end

-- ------------------------------------------------------------------ the haul
-- Arn, 6 Nov: "a pop up or a ticker of all the stuff we got in this session of disenchanting resets when we open
-- window again maybe we keep track". This session = since you logged in (P.haul); all time = db.totals. Only
-- loot within P.LOOT_WINDOW seconds of OUR disenchant counts - a mob's drop or the mail never does.
P.LOOT_WINDOW = 6
P.haul, P.haulName = {}, {}

function P.Loot(msg)
  if type(msg) ~= "string" or not P.deAt or now() - P.deAt > P.LOOT_WINDOW then return false end
  if not msg:find("^You ") then return false end           -- mine, not a groupmate's ("You receive loot: ...")
  local id = tonumber(msg:match("|Hitem:(%d+)"))
  if not id then return false end
  local n = tonumber(msg:match("|r%s*x(%d+)")) or 1
  P.haul[id] = (P.haul[id] or 0) + n
  P.haulName[id] = msg:match("|h%[(.-)%]|h") or P.haulName[id]
  if P.db then
    P.db.totals = P.db.totals or {}
    P.db.totals[id] = (P.db.totals[id] or 0) + n
  end
  local D = BiSTheme and BiSTheme.Deck                         -- (the locked phone: it falls onto the heap as you watch)
  if D and D.Locked and D.Locked() then D.Dirty(true) end
  return true
end

-- ------------------------------------------------------------------ the hoard
-- Arn, 6 Nov, with a picture of a dragon on its gold: "a small flavor of all time button and it stacks these things we
-- disenchant but as the items not the icons ... first few times sitting in an empty window the more we get the more
-- our character gets happy finally at the end we flex on top of our mountain". Everything ever processed (db.totals -
-- our own disenchants only, never the mail or a trade). Since 25 Dec 2026 it has no window: it is a WALLPAPER of the phone (Arn: "C. That's a
-- nice polish"): the kit builds the heap and stands you on it (BiSTheme's DeckWall.lua, `heap`), here is what lies in it and how you feel.
P.TOKEN_MAX = 90
P.HOARD_AT = 100                                 -- things in it before it is yours as a wallpaper
-- the client's animation ids: stand 0, wave 67, cheer 68 are live in BiS Shell; flex 82 and fall 40 (arms flailing) are UNVERIFIED
P.ANIM = { stand = 0, wave = 67, cheer = 68, flex = 82, fall = 40 }
P.FALL_ODDS = 5                                  -- the joke: 1 look in 5 on a full mountain, you are in it to the waist
P.MOODS = { { 1000, "flex" }, { 250, "cheer" }, { 100, "wave" }, { 0, "stand" } }

function P.Mood(total)
  for _, m in ipairs(P.MOODS) do if (total or 0) >= m[1] then return m[2] end end
  return "stand"
end

--- How many pieces the pile shows for this total: grows like a pile does (the root), capped.
function P.Tokens(total)
  if not total or total <= 0 then return 0 end
  return math.min(P.TOKEN_MAX, math.ceil(3 * math.sqrt(total)))
end

function P.Total()
  local n = 0
  for _, c in pairs((P.db and P.db.totals) or {}) do n = n + c end
  return n
end

local function commas(n)
  local s = tostring(math.floor(n))
  local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
  return (out:gsub("^,", ""))
end

--- The icons of the heap from the floor up, shared out by how much of each you have (each thing you ever got shows at least once while there is
--- room), mixed the same way every time.
function P.HeapPics(n)
  local totals, total, ids, left = (P.db and P.db.totals) or {}, P.Total(), {}, {}
  for id, c in pairs(totals) do if c > 0 then ids[#ids + 1] = id left[id] = math.max(1, math.floor(n * c / math.max(1, total) + 0.5)) end end
  table.sort(ids, function(a, b) if totals[a] ~= totals[b] then return totals[a] > totals[b] end return a < b end)
  local out = {}
  while #out < n and #ids > 0 do
    local any = false
    for _, id in ipairs(ids) do
      if left[id] > 0 and #out < n then
        left[id], any = left[id] - 1, true
        out[#out + 1] = C_Item and C_Item.GetItemIconByID and plain(ask(C_Item.GetItemIconByID, id)) or 134400
      end
    end
    if not any then left[ids[1]] = n end                     -- (rounded down: the rest is what you have most of)
  end
  local r = 7
  for i = #out, 2, -1 do r = (r * 75 + 74) % 65537 local j = r % i + 1 out[i], out[j] = out[j], out[i] end
  return out
end

function P.FallRoll() return math.random() end
--- What the kit asks for the wallpaper. `fresh` = the phone was locked just now: the joke is thrown once a look.
function P.Heap(fresh)
  local total = P.Total()
  local mood = P.Mood(total)
  if fresh then P.sunk = P.FallRoll() < 1 / P.FALL_ODDS end
  local sink = mood == "flex" and P.sunk or nil
  local n = P.Tokens(total)
  if P.heapFor ~= total then P.heapFor, P.heapPics = total, P.HeapPics(n) end      -- (asked at every paint of the locked phone)
  return { pics = P.heapPics, count = total, word = commas(total) .. " in the heap", anim = P.ANIM[sink and "fall" or mood], sink = sink }
end
function P.HeapGot()
  local n = P.Total()
  if n >= P.HOARD_AT then return true end
  return false, n .. " of " .. P.HOARD_AT
end
--- HAUL's HOARD: the wallpaper on, the phone locked. false = not yours yet, or a fight.
function P.ShowHoard()
  local D = BiSTheme and BiSTheme.Deck
  return D and D.SetWall and D.SetWall("hoard") and D.Lock() or false
end

-- ------------------------------------------------------------------ the doors

--- Worth saying now (its card in the phone)?
function P.Now()
  -- in town only (Arn, 6 Nov: "so people arent questing with the button nagging them"): an inn or a city
  local town = IsResting and IsResting() and true or false
  return R:Enabled("processing") and town and not fighting() and (P.count or 0) > 0 and P.Knows() or false
end

--- THE SPOT ON THE PROFESSION WINDOW: top right, in the row TradeSkillMaster leaves free. TSM's own "TSM" switch sits at
--- TOPRIGHT -50, -4, 60 wide (its CraftingUI, the Forever branch), and is built AFTER the window opens, with its text
--- on an inner font string - so looking for it failed live (Arn, 9 Nov, second screenshot: ours still behind it). Ours
--- takes the spot just left of that lane, whether TSM is installed or not.
P.TS_X, P.TS_Y, P.TS_W = -116, -4, 96

--- My enchanting's name, in the client's language (GetProfessionInfo, skill line 333), or nil.
function P.EnchantName()
  if not (GetProfessions and GetProfessionInfo) then return nil end
  for _, i in ipairs({ ask(GetProfessions) }) do
    if type(i) == "number" then
      local name, _, _, _, _, _, line = ask(GetProfessionInfo, i)
      if plain(line) == P.LINE then
        name = plain(name)
        return type(name) == "string" and name ~= "" and name or nil
      end
    end
  end
  return nil
end

--- Is the profession window showing ENCHANTING? (Arn, 9 Nov: "only show it on enchanting, we figure out what we can
--- process on the other things later" - the button sat on First Aid too.) The window's own answer -
--- C_TradeSkillUI.GetBaseProfessionInfo's names, what TSM reads on Forever (the old GetTradeSkillLine is MISSING on
--- 1.60.1: the census, and the fence went red on it) - against YOUR enchanting's name, so no English word is needed. Anything unknown = no: a missing button is a smaller wrong than
--- one on every profession.
function P.EnchantingOpen()
  local mine = P.EnchantName()
  if not mine then return false end
  local T = C_TradeSkillUI
  if T and T.GetBaseProfessionInfo then
    local info = ask(T.GetBaseProfessionInfo)
    if type(info) == "table" then
      for _, k in ipairs({ "parentProfessionName", "professionName" }) do
        if plain(info[k]) == mine then return true end
      end
    end
  end
  return false
end

local function textButton(parent, label, w, onclick)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w, 14)
  K().tex(b, "BACKGROUND", "field", 0.9)
  b.edge = K().border(b, "edge", 1)
  b.label = K().fs(b, label, 9, "ink2")
  b.label:SetPoint("CENTER")
  b.wash = K().tex(b, "BORDER", "accent", 0)
  b:SetScript("OnClick", onclick)
  local function lit(on)                                  -- (it pops under the mouse, as every clickable thing)
    b.wash:SetAlpha(on and P.GLOW or 0)
    if b.edge and b.edge.set then b.edge:set(on and "accent" or "edge", 1) end
    b.label:SetTextColor(rgb(on and "ink" or "ink2"))
  end
  b:SetScript("OnEnter", function() lit(true) end)
  b:SetScript("OnLeave", function() lit(false) end)
  return b
end

--- The app in the phone; the phone switched off = it says how to switch it on.
function P.Open()
  local DP = NS.DeckPages
  if DP and DP.IsOn() then return DP.OpenApp("processing") end
  return NS.NeedPhone("processing")
end

--- The profession window's button: made once, shown only on Enchanting's page - never on the profession BOOK page
--- (ProfessionsFrame.BookPage, the list of your professions, where it showed in Arn's first screenshot). Looked at
--- again when the window shows, when its book page comes or goes (TSM hooks the same two), and at TRADE_SKILL_SHOW.
function P.TradeSkillButton()
  local host = _G.ProfessionsFrame or _G.TradeSkillFrame
  if not host then return P.tsButton end
  local b = P.tsButton
  if not b then
    b = textButton(host, "BiS> processing", P.TS_W, P.Open)
    b:SetPoint("TOPRIGHT", host, "TOPRIGHT", P.TS_X, P.TS_Y)
    P.tsButton = b
    local function look() P.TradeSkillButton() end
    if host.HookScript then pcall(host.HookScript, host, "OnShow", look) end
    local book = host.BookPage
    if book and book.HookScript then
      pcall(book.HookScript, book, "OnShow", look)
      pcall(book.HookScript, book, "OnHide", look)
    end
  end
  local book = host.BookPage
  local onBook = book and book.IsShown and book:IsShown() and true or false
  if not onBook and P.EnchantingOpen() then b:Show() else b:Hide() end
  return b
end

-- ------------------------------------------------------------------ events

local ev = CreateFrame("Frame")
for _, e in ipairs({ "BAG_UPDATE_DELAYED", "UNIT_SPELLCAST_SUCCEEDED", "UI_ERROR_MESSAGE",
                     "PLAYER_REGEN_ENABLED", "TRADE_SKILL_SHOW", "CHAT_MSG_LOOT" }) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", function(_, event, a1, a2, a3)
  if not R:Enabled("processing") then return end
  if event == "PLAYER_REGEN_ENABLED" then
    if P.dirty then P.dirty = nil P.Recount() end
    return
  elseif event == "TRADE_SKILL_SHOW" then
    P.TradeSkillButton()
    return
  elseif event == "UI_ERROR_MESSAGE" then
    -- a refusal just after one of our clicks: the game's words at the page's foot; a rod, remembered
    local msg = type(a2) == "string" and a2 or (type(a1) == "string" and a1) or nil
    local c = P.clicked
    if not (msg and c and now() - c.at < 3) then return end
    P.Say(msg:upper())
    if msg:lower():find("rod", 1, true) and type(c.e.ilvl) == "number" and P.db then
      P.db.blocked = P.db.blocked or {}
      P.db.blocked[c.e.ilvl] = msg
    end
    P.clicked = nil
    P.Recount()
    return
  elseif event == "CHAT_MSG_LOOT" then
    P.Loot(plain(a1))
    return
  elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
    if a1 ~= "player" then return end
    if plain(a3) == P.SPELL then
      P.deAt = now()                                         -- its loot, arriving next, is the haul's
      -- it went through: any rod block at or under this item's level is answered
      local c = P.clicked
      if c and type(c.e.ilvl) == "number" and P.db and P.db.blocked then
        for lv in pairs(P.db.blocked) do if lv <= c.e.ilvl then P.db.blocked[lv] = nil end end
      end
      P.clicked = nil
    end
  end
  -- BAG_UPDATE_DELAYED, or a cast finished
  if fighting() then P.dirty = true return end
  P.Recount()
end)
P.events = ev

R:Register({
  name = "processing",
  desc = "your professions' work on one page: disenchant (enchanting first)",
  usage = "/bist processing [ignored clear | rods clear]",
  defaults = { ignore = {}, blocked = {}, totals = {} },
  OnInit = function(_, db) P.db = db end,
  OnLogin = function(_, db) P.db = db P.Recount() end,
  OnEnable = function(_, db) P.db = db if fighting() then P.dirty = true else P.Recount() end end,
  OnDisable = function() P.count = 0 end,
  OnSlash = function(_, db, args)
    P.db = db
    args = tostring(args or "")
    if args == "ignored clear" then db.ignore = {} P.Recount() return NS.Print("processing: nothing ignored now") end
    if args == "smelt" and NS.Smelt then return NS.Smelt.Why() end
    if args == "rods clear" then db.blocked = {} P.Recount() return NS.Print("processing: the rod notes are forgotten") end
    P.Open()
  end,
})
