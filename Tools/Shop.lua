-- BiSTools / Tools / Shop.lua - the `shop` tool (NS.Shop, 22 Dec 2026): ONE BUTTON THROUGH A CUSTOMER.
--
-- Arn, 22 Dec: "I would send out the advertisement. It would read what they wanted me to craft. I would click a button. It would
-- target them, put a mark on them, invite them, open trade ... so all I had to do was just click buttons ... leave party, and then
-- thank them and move on to the next customer". His pick on https://claude.ai/artifact/N8RzgeHvjWDcXNNGBuDUbd: B AND C (the counter in
-- the phone, the ticket at the trade window), customers bring their mats. Research (tags, sources): research_notes\
-- professions-forever\shop-research.md.
--
-- NEVER A BOT: every press is one step for one customer, and nothing is sent, invited, traded or enchanted without one. While it is
-- the customer's turn the button is grey and says what it waits for.
--
-- THE STEPS (S.Step works them out from what is on the screen, never from a counter - so a step done by hand counts too):
--   invite (+ a whisper: the mats, where you are) > they join > mark (a secure macro: SetRaidTarget is forbidden to addons) > they
--   walk up > trade > their mats are in > THE GAME USES ONLY WHAT IS IN YOUR BAGS, so: mats you do not carry yourself are TAKEN
--   first (that trade closes, a second one opens), mats you do carry = all in one trade > their gear in "Will not be traded" >
--   enchant (> replace the old one?) > accept > they accept > thank, leave the party, next.
--   Accept is offered only while their mats are there (or were taken): mats pulled out at the last moment turn it grey again.
--
-- UNVERIFIED live (22 Dec): InitiateTrade, AcceptTrade, CraftRecipe + the click on their slot, LeaveParty from our button. So the
-- button is its own probe: a refusal (ADDON_ACTION_BLOCKED / _FORBIDDEN right after a press) is written down (db.refused) and that
-- step goes by a macro of the game's own commands from then on (S.Macro); an enchant that starts no cast opens the Enchanting window
-- at that recipe. `/bist shop log` says what each press did (no names in it).
--
-- WHO IS IN LINE: town chat and whispers (nothing is registered anywhere else). Names stay in memory, never saved.
local _, NS = ...
local R = NS.Registry
local S = {}
NS.Shop = S

S.LINE_MAX, S.STALE = 12, 900          -- people in line; how long a chat ask stays
S.JOIN = 30                            -- s until INVITE AGAIN
S.ASK = 12                             -- s a trade request is waited for
S.GRACE = 2                            -- s for a cast to begin, or for the enchant to show after it
S.BLAME = 1                            -- a refusal this soon after a press is that press's
S.SAID_FOR = 6
S.LOG_MAX = 60
S.TICK = 0.5
S.MARK = 8
S.ADVERT_NAMES = 4
-- named first in the advert, when you know them (what his town asked for most, 14-22 Dec)
S.SHOUT = { 13898, 20034, 1328948, 20025, 20032, 1219580, 20012, 23800, 20031, 1219587 }

local function plain(v)
  if v ~= nil and issecretvalue and issecretvalue(v) then return nil end
  return v
end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c, d = pcall(fn, ...)
  if not ok then return nil end
  return plain(a), plain(b), plain(c), plain(d)
end
local function G(name) return rawget(_G, name) end
local function now() return tonumber((ask(G("GetTime")))) or 0 end
--- a fight, from its first moment: PLAYER_REGEN_DISABLED comes before the lockdown (the card must stay down in between)
function S.Fighting() return S.fight or ask(G("InCombatLockdown")) and true or false end

function S.DB() return R:DBFor(R:Get("shop")) end
--- today's own tally: { d, served, tips }
function S.Day()
  local db, d = S.DB(), ask(G("date"), "%Y%m%d") or "?"
  if type(db.day) ~= "table" or db.day.d ~= d then db.day = { d = d, served = 0, tips = 0 } end
  return db.day
end
function S.Log(what, how)
  local db = S.DB()
  db.log = db.log or {}
  db.log[#db.log + 1] = ("%s %s: %s"):format(ask(G("date"), "%H:%M:%S") or "", what, tostring(how))
  while #db.log > S.LOG_MAX do table.remove(db.log, 1) end
end
function S.Say(text) S.said, S.saidAt = text, now() end
function S.Said() return S.said and now() - (S.saidAt or 0) < S.SAID_FOR and S.said or nil end

---------------------------------------------------------------------------------------------------------------------------------
-- WHICH ENCHANT DO THEY MEAN: the line's words against the names of every enchant you know (or miss)
---------------------------------------------------------------------------------------------------------------------------------
local TIER = { minor = 1, lesser = 2, advanced = 4, greater = 4, superior = 5, major = 6 }
-- a word of the enchant's name -> how people type it ("x." = that whole word only)
local TYPED = { agility = "agi", strength = "str.|strength", stamina = "stam|sta.", intellect = "int.|intel", spirit = "spirit|spi.", stats = "stats.|all stats",
  health = "health.|hp.", mana = "mana.|mp.", defense = "def.|defense|defence|armor|armour", healing = "heal.|healing", spellpower = "spell power|spellpower|sp.|spell dmg|spell damage|spelldmg",
  resistance = "resist|res.", lifestealing = "lifesteal|life steal", striking = "striking", speed = "speed.", crusader = "crusader|crusad.", slaying = "slay", spellblasting = "spellblast|spell blast", fiery = "fiery|firey|fierey|firy" }
-- said in chat for other reasons too: these need the slot beside them
local COMMON = { agility = 1, strength = 1, stamina = 1, intellect = 1, spirit = 1, stats = 1, health = 1, mana = 1, defense = 1, healing = 1, spellpower = 1, speed = 1,
  striking = 1, impact = 1, mining = 1, herbalism = 1, fishing = 1, skinning = 1, riding = 1, haste = 1, fire = 1, frost = 1, shadow = 1, nature = 1, arcane = 1,
  resistance = 1, protection = 1, absorption = 1, deflection = 1, block = 1, stealth = 1, threat = 1, damage = 1, wisdom = 1, recovery = 1, revelation = 1, insight = 1, vitality = 1 }
local SLOT = { weapon = "weapon|wep.|sword|dagger|mace|axe|staff|2h|1h|2 hand|two hand|fist", bracer = "bracer|wrist", cloak = "cloak|cape|back.", chest = "chest|robe", boots = "boot|feet.",
  gloves = "glove|hands.", shield = "shield", offhand = "off hand|offhand|oh.", neck = "neck" }
local TWO = "2h|2 hand|two hand|staff"

local function hit(text, words)
  for w in words:gmatch("[^|]+") do
    local whole = w:sub(-1) == "."
    if whole then w = w:sub(1, -2) end
    if text:find("%f[%w]" .. w .. (whole and "%f[%W]" or "")) then return true end
  end
  return false
end
--- every enchant on gear: { { spell, slot, two, tier, words, key, alone } }; alone = its words name one slot only and nothing common
function S.Index()
  local Rc = NS.Recipes
  local have = Rc.Me().have or 0
  if S.index and S.indexHave == have and (S.index.whole or now() - S.indexAt < 60) then return S.index end
  local out, seen, slots = { whole = true }, {}, {}
  local function add(spell)
    if seen[spell] then return end
    seen[spell] = true
    local name = Rc.Name(spell)
    if name:find("^recipe %d") then out.whole = false return end
    local on, tail = name:match("^(.-) %- (.+)$")
    local slot = Rc.SlotOf("Enchant " .. name)
    if not tail or slot == "other" then return end
    local r = { spell = spell, slot = slot, two = on:find("2H", 1, true) and true or false, tier = 3, words = {}, full = name:lower() }
    tail = tail:lower():gsub("spell power", "spellpower"):gsub("healing power", "healing")
    for w in tail:gmatch("%a+") do
      if TIER[w] then r.tier = TIER[w] r.named = w
      elseif w ~= "weapon" then r.words[#r.words + 1] = w end
    end
    if #r.words == 0 then return end
    r.key = table.concat(r.words, " ")
    slots[r.key] = slots[r.key] or {}
    slots[r.key][slot] = true
    out[#out + 1] = r
  end
  for spell in pairs(Rc.Me().known) do add(spell) end
  for _, r in ipairs(NS.RecipesData.ENCHANTING) do add(r[1]) end
  for _, r in ipairs(NS.RecipesData.TRAINER[Rc.SKILL] or {}) do add(r[1]) end      -- (what a trainer teaches is asked for as well)
  for _, r in ipairs(out) do
    local n, common = 0, false
    for _ in pairs(slots[r.key]) do n = n + 1 end
    for _, w in ipairs(r.words) do if COMMON[w] then common = true end end
    r.alone, r.one = n == 1 and not common, n == 1           -- (one = it goes on one thing only, whatever its words mean elsewhere: "LF fishing enchant" can only be gloves)
  end
  table.sort(out, function(a, b) return a.spell < b.spell end)
  S.index, S.indexHave, S.indexAt = out, have, now()
  return out
end
--- the number an enchant gives, by its own words in the client (+7 Stamina); nil = none anybody asks by
function S.Gives(spell)
  if not S.gives then
    S.gives = {}
    for id, n in (NS.PartsData.gives or ""):gmatch("(%d+)=(%d+)") do S.gives[tonumber(id)] = tonumber(n) end
  end
  return S.gives[spell]
end
-- the number that stands beside one of its words: "+7 stam", "stam +7", "7 to stam" ("5g", "2h", "level 60 ... agi" are none)
local function number(low, r)
  for _, w in ipairs(r.words) do
    for alt in (TYPED[w] or w):gmatch("[^|]+") do
      local a = alt:gsub("%.$", "")
      local n = low:match("%f[%w](%d+)%s+" .. a) or low:match("%f[%w](%d+)%s+to%s+" .. a) or low:match("%f[%w](%d+)%s+all%s+" .. a) or low:match("%f[%w]" .. a .. "%a*%s*%+?%s*(%d+)%f[^%w]")
      if n and tonumber(n) > 1 then return tonumber(n) end
    end
  end
end
local function enchants(part) for w in part:gmatch("%f[%w]e?n?chant%a*") do if w:sub(-2) ~= "ed" then return true end end return part:find("%f[%w]ench%f[%W]") ~= nil end
--- the enchant one piece of a line means (nil = none). loose = said to you: the slot may be left out.
function S.Match(low, loose)
  local Rc = NS.Recipes
  low = low:gsub("(%d)(%a%a%a)", "%1 %2")                      -- ("9stam")
  local named, any = {}, false
  for slot, words in pairs(SLOT) do if hit(low, words) then named[slot], any = true, true end end
  -- ("off hand" says hand, "glove" too: the off hand alone is meant)
  if named.offhand then named.gloves = nil end
  local two, best, top, far = hit(low, TWO), nil, nil, nil
  local dashed = " " .. low:gsub("%s*%-%s*", " - "):gsub("[^%w%-]+", " ") .. " "
  local ench = not any and enchants(low)                     -- (they say enchant, and name no place for it)
  for _, r in ipairs(S.Index()) do
    if named[r.slot] or r.alone or ench and r.one or (loose and not any) then
      local all = true
      for _, w in ipairs(r.words) do if not hit(low, TYPED[w] or w) then all = false break end end
      -- (THE NUMBER THEY SAY IS THE ONE THEY MEAN: "+7 stam bracers" is Greater Stamina, never the +9 you know as well. 27 Dec, Arn's first customer.)
      local gives = S.Gives(r.spell)
      local said = all and number(low, r) or nil
      if all and not (said and gives and said ~= gives) then
        -- the longest name that fits, then the strength they said, then one you know, then two hands or one, then the best one
        -- (ITS WHOLE NAME AS THE GAME WRITES IT, "Enchant Gloves - Strength", is that one: a customer who wrote it was read as Superior Strength, 210g of mats. 28 Dec 2026)
        local score = #r.words * 1000 + (dashed:find(" " .. r.full .. " ", 1, true) and 600 or 0) + (said and gives and 700 or 0) + (r.named and low:find(r.named, 1, true) and 500 or 0) + (Rc.Knows(r.spell) and 200 or 0) + (r.two == two and 50 or 0) + r.tier
        if not top or score > top then best, top, far = r.spell, score, not (named[r.slot] or r.alone or loose) end
      end
    end
  end
  return best, far                                           -- (far = only the word "enchant" says it is one)
end
-- IS IT SURE (27 Dec 2026: "WTB Fiery War Axe" shares one word with Fiery Weapon, and an answer goes out in your name). Weighed by what stands beside the enchant's words, never by a list of things:
--   somebody says enchant beside it = sure; a scroll is named ("formula") = not; a word things are called by is glued to it ("fiery WAR axe"), or it is what a thing has ("gloves OF agility", "a staff WITH
--   spell power") = they want that thing;
--   a linked thing comes first ("LF [axe] with fiery") = the thing is what they want.
local function says(w, words)
  for piece in words:gmatch("[^|]+") do
    local whole = piece:sub(-1) == "."
    for p in piece:gmatch("%w+") do if w == p or not whole and w:sub(1, #p) == p then return true end end
  end
  return false
end
-- WHERE THE WORD STANDS (2 Jan 2027: "LF skinning knife enchant" and "LF enchanter to DE fishing loot" stood in line as customers). One rule for what is said without its slot: the enchant's words in one
-- breath (a strength or a number belongs to them), nothing behind them that they could be the name of, and the word enchant right beside them or an enchanter who is asked for it.
-- What may stand behind them without being named by them: little words, a number or a price, a place, the slot. Anything else = it may be a thing nobody here has heard of.
local function set(words) local t = {} for w in words:gmatch("%S+") do t[w] = true end return t end
local LITTLE = set("pst pls plz please ty thx thanks asap now today tonight to for on in at and or with w if when while i im i'm my me u you your who will would can could do have has got is are the a tip tips tipping mats need wanted wtb lf how much price cost costs")
local ARTICLE = set("a an the any some my good")
local ASKS = set("lf wtb need want iso")
local LEADS = set("for with of to on that who can could do does has have knows know the a")
local HAS = set("have has had got get gives am as with")
local function toks(part)
  local out = {}
  for at, w, to in part:gmatch("()(%w[%w']*)()") do out[#out + 1] = { w = w, at = at, to = to } end
  return out
end
--- b stands right behind a: no comma, no link, no question mark between them
local function beside(part, a, b) return a ~= nil and b ~= nil and not part:sub(a.to, b.at - 1):find("[^%s%-%+]") end
local function an(w) return w == "ench" or w:find("^e?n?chants?$") ~= nil end            -- ("enchanting" is a trade, "enchanted" a thing)
local function enchanter(w) return w:find("^e?n?chanters?$") ~= nil end
--- its words in one breath: the first and the last place, over and over
local function runs(part, tok, r)
  local i = 0
  return function()
    while i < #tok do
      i = i + 1
      local j, left = i, {}
      local function own(w) local mine = false for _, x in ipairs(r.words) do if says(w, TYPED[x] or x) then left[x] = true mine = true end end return mine or TIER[w] ~= nil or w:find("^%d+$") ~= nil end
      if own(tok[i].w) then
        while beside(part, tok[j], tok[j + 1]) and own(tok[j + 1].w) do j = j + 1 end
        local from, all = i, true
        i = j
        for _, x in ipairs(r.words) do all = all and left[x] end
        if all then return from, j end
      end
    end
  end
end
--- nothing behind it that it could be the name of
local function ends(part, tok, j, r)
  local b = tok[j + 1]
  if not beside(part, tok[j], b) then return true end
  return LITTLE[b.w] or an(b.w) or enchanter(b.w) or b.w:find("^%d") ~= nil or SLOT[r.slot] ~= nil and says(b.w, SLOT[r.slot]) or #NS.Intake.Places(b.w) > 0
end
--- the word before it, over "a", "the", "my"
local function before(part, tok, i)
  while beside(part, tok[i - 1], tok[i]) and ARTICLE[tok[i - 1].w] do i = i - 1 end
  return beside(part, tok[i - 1], tok[i]) and i - 1 or nil
end
--- They say enchant and name no place for it: is it this one they want?
local function told(part, r)
  local things = NS.Intake.Things()
  local tok = toks(part)
  for i, j in runs(part, tok, r) do
    local b = beside(part, tok[j], tok[j + 1]) and tok[j + 1] or nil
    if b and an(b.w) then                                     -- "fishing enchant": not its mats, not something for it ("boxes for fishing enchant leveling")
      local x = beside(part, b, tok[j + 2]) and tok[j + 2].w or nil
      local p = before(part, tok, i)
      local q = p and tok[p].w == "for" and before(part, tok, p)
      if not (x and (things[x] or x == "mats")) and not (q and not (tok[q].w == "looking" or an(tok[q].w) or enchanter(tok[q].w))) then return true end
    elseif ends(part, tok, j, r) then                         -- "enchanter with fishing", "enchant fishing"
      local p = i - 1
      while beside(part, tok[p], tok[p + 1]) and LEADS[tok[p].w] do p = p - 1 end
      if beside(part, tok[p], tok[p + 1]) then
        if an(tok[p].w) then return true end
        local q = enchanter(tok[p].w) and before(part, tok, p)
        if q == nil or q and not HAS[tok[q].w] then return true end      -- ("have enchanter": they have one)
      end
    end
  end
  return false
end
--- "WTB advanced skinning": its strength and its word, right behind the asking, of one that goes on one thing only
local function straight(part, r)
  if not r.one or not r.named or not part:find(r.named, 1, true) then return false end
  local tok = toks(part)
  for i, j in runs(part, tok, r) do
    local p = before(part, tok, i)
    local whole = false
    for x = i, j do whole = whole or tok[x].w == r.named end
    if whole and p and ASKS[tok[p].w] and ends(part, tok, j, r) then return true end
  end
  return false
end
--- They talk of what they wear ("i have 15 agi on my gloves already", "my gloves already have 15 agi"), and ask nobody for anything: its words right behind "I have", "I get", "I'm".
local HAVE = set("have has had got get gives give im i'm am is")
local OVER = set("a an the about like only already just around now")
local OWNER = set("i im i'm we my it they")
local ASKED = set("you u can could may how do does anyone need want wtb lf")
local function theirs(part, r)
  local tok = toks(part)
  for i in runs(part, tok, r) do
    local p = i - 1
    while beside(part, tok[p], tok[p + 1]) and OVER[tok[p].w] do p = p - 1 end
    if beside(part, tok[p], tok[p + 1]) and HAVE[tok[p].w] then
      local mine, asks = OWNER[tok[p].w] or false, false
      for x = p - 1, 1, -1 do
        if not beside(part, tok[x], tok[x + 1]) then break end
        mine, asks = mine or OWNER[tok[x].w] or false, asks or ASKED[tok[x].w] or false
      end
      if mine and not asks then return true end
    end
  end
  return false
end
--- it names a piece of gear, an enchant or mats
local function pieced(low)
  if hit(low, "ench|mats.") or low:find("|henchant:", 1, true) then return true end
  for _, words in pairs(SLOT) do if hit(low, words) then return true end end
  return false
end
--- part = the piece the enchant was found in, line = all of what they ask (nil = said to you), far = it is one only because they say enchant somewhere
function S.Sure(part, spell, line, far)
  local r
  for _, x in ipairs(S.Index()) do if x.spell == spell then r = x break end end
  if not r then return true end
  local things, scrolls = NS.Intake.Things()
  local tok = {}
  for at, w, to in part:gmatch("()(%w[%w']*)()") do
    if scrolls[w] then return false end
    tok[#tok + 1] = { w = w, at = at, to = to }
  end
  if far then return told(part, r) end
  if enchants(part) then return true end
  local function named(w) for _, x in ipairs(r.words) do if says(w, TYPED[x] or x) then return true end end return false end
  local function own(w) return named(w) or TIER[w] ~= nil or SLOT[r.slot] ~= nil and says(w, SLOT[r.slot]) end
  local function glued(i, step)                                -- (over its own words to the next one; a comma, a link or a small word ends it)
    while true do
      local a, b = tok[i], tok[i + step]
      if not b or part:sub(math.min(a.to, b.to), math.max(a.at, b.at) - 1):find("[^%s%-]") then return false end
      local the = step < 0 and b.w == "the"
      if step < 0 and (b.w == "of" or b.w == "with") then return true end
      if not own(b.w) and not the then return things[b.w] or false end
      i = i + step
    end
  end
  for i, t in ipairs(tok) do if named(t.w) and (glued(i, 1) or glued(i, -1)) then return false end end
  local link = line and not enchants(line) and line:find("\1", 1, true)
  if link then for at, w in line:gmatch("()(%w[%w']*)") do if named(w) then return at < link end end end
  return true
end
-- "WTS this, WTB that" in one line: a piece begins with its own word for it
local TRADE = { wtb = "buy", lf = "buy", wts = "sell", selling = "sell" }
--- The pieces of a line in which they buy; nil = nobody buys here. Who SELLS an enchant buys none. The second = they say WTB, and "your mats" like one who works: not sure.
function S.Bought(low)
  local Rc, cuts, how = NS.Recipes, { 1 }, { false }
  for at, w in low:gmatch("()(%w+)") do if TRADE[w] then cuts[#cuts + 1] = at how[#cuts] = TRADE[w] end end
  local out = {}
  for i, at in ipairs(cuts) do
    local piece = low:sub(at, (cuts[i + 1] or 0) - 1)
    if how[i] ~= "sell" then
      out[#out + 1] = piece
      if i == 1 and #cuts > 1 and not Rc.Buys(piece) then out.before = piece end      -- ("crusader, fiery enchants, LF tips": what stands before the asking is not asked for)
    elseif enchants(piece) or piece:find("|henchant:", 1, true) or S.Match(piece, false) then return nil end
  end
  local all = table.concat(out, " ")
  if not Rc.Buys(all) then return nil end
  if not Rc.Offers(all) then return out end
  local less = all:gsub("%f[%w]you?r mats", " "):gsub("%f[%w]ur mats", " ")
  if low:find("%f[%w]wtb%f[%W]") and not Rc.Offers(less) then return out, true end
  return nil
end
-- SEVERAL IN ONE BREATH (28 Dec 2026, Arn's customer wanted three): "chest greater stats bracer greater agi neck agi" has no comma. Cut at the slots, before each or after each: only the way in which every
-- piece is an enchant counts, else the piece stays whole (nil).
function S.Split(part, loose)
  part = part:gsub("off hand", "offhand"):gsub("2 hand", "2h"):gsub("two hand", "2h")
  local at, last = {}, nil
  for from, w, to in part:gmatch("()(%w+)()") do
    local slot
    for name, words in pairs(SLOT) do if hit(w, words) then slot = name end end
    if slot and slot == last then at[#at].to = to                      -- ("2h weapon": one slot)
    elseif slot then at[#at + 1] = { from = from, to = to } last = slot end
  end
  if #at < 2 then return nil end
  for _, before in ipairs({ true, false }) do
    local out, all, from = {}, true, 1
    for i = 1, #at do
      local to = i == #at and #part or before and at[i + 1].from - 1 or not before and at[i].to - 1
      out[i] = part:sub(from, to)
      from, all = to + 1, all and S.Match(out[i], loose) ~= nil
    end
    if all then return out end
  end
end
--- every enchant a line asks for, in its order; {} = it asks for none (or it sells). The second list = those it is not sure of: never answer one unseen.
function S.Reads(text, toMe)
  local Rc = NS.Recipes
  local low, out, maybe, seen = Rc.Bare(text), {}, {}, {}
  local lines, doubt = { low }, nil
  if not toMe then lines, doubt = S.Bought(low) if not lines then return out, maybe end end      -- (to you: "can you do it with your mats?" buys)
  -- (a leather pattern is linked the same way: not for this counter)
  local function put(spell, sure)
    if not spell or seen[spell] or (Rc.ProfOf(spell) or Rc.SKILL) ~= Rc.SKILL then return end
    seen[spell] = true
    local list = sure and not doubt and out or maybe
    list[#list + 1] = spell
  end
  for _, line in ipairs(lines) do for id in line:gmatch("|henchant:(%d+)") do put(tonumber(id), line ~= lines.before) end end
  if next(seen) then return out, maybe end
  for _, line in ipairs(lines) do
    local n, whole = #out + #maybe, not toMe and line or nil
    local function try(part, all)                                -- (all = the whole line at once: "LF enchanter and a fishing buddy" says both words and may mean neither)
      local spell, far = S.Match(part, toMe)
      if spell then put(spell, line ~= lines.before and not (all and far) and S.Sure(part, spell, whole, far)) end
      if not spell and not toMe and line ~= lines.before then for _, r in ipairs(S.Index()) do if straight(part, r) then put(r.spell, S.Sure(part, r.spell, whole)) end end end
    end
    for part in (line:gsub("%f[%w]and%f[%W]", ","):gsub("%f[%w]%d%)", ","):gsub("[&+;/]", ",") .. ","):gmatch("(.-),") do      -- ("1) crusader 2) fiery" is a list too)
      for _, one in ipairs(S.Split(part, toMe) or { part }) do try(one) end
    end
    if #out + #maybe == n then try(line, true) end                          -- ("agi, cloak": only the whole line says it)
  end
  if not next(seen) then
    local all = table.concat(lines, " ")
    local spell = Rc.Reads(all, toMe, Rc.SKILL)
    for _, r in ipairs(spell and S.Index() or {}) do
      local n = r.spell == spell and number(all, r)
      if n and S.Gives(spell) and n ~= S.Gives(spell) then spell = nil break end
    end
    if spell then put(spell, S.Sure(all, spell, not toMe and all or nil)) end
  end
  return out, maybe
end
--- its name on a button: "Fiery Weapon", "Cloak Agility"
function S.Short(spell)
  local name = NS.Recipes.Name(spell)
  local on, tail = name:match("^(.-) %- (.+)$")
  if not tail then return name end
  if tail:find("Weapon", 1, true) then return tail end
  for _, r in ipairs(S.Index()) do if r.spell == spell and r.alone and r.slot == "weapon" then return tail end end      -- ("Shield Critical Strike": without its slot an ad reads like a weapon's. Arn, 28 Dec 2026)
  return on .. " " .. tail
end

---------------------------------------------------------------------------------------------------------------------------------
-- THE LINE
---------------------------------------------------------------------------------------------------------------------------------
S.line = {}                            -- { name, orders = { { spell, done } }, at, whisper }
local function bare(n) return type(n) == "string" and (n:lower():gsub("%-.*$", "")) or nil end
function S.Same(a, b) a, b = bare(a), bare(b) return a ~= nil and a == b end
function S.First(e) return (tostring(e.name):match("^%S+")) end
function S.InLine(name)
  for i, e in ipairs(S.line) do if S.Same(e.name, name) then return e, i end end
end
--- the order being worked on (nil = none left, or nobody has said yet)
function S.Order(e) for _, o in ipairs(e.orders) do if not o.done then return o end end end
--- can you do anything of what they ask? (nobody has said what yet: yes)
function S.Can(e)
  if #e.orders == 0 then return true end
  for _, o in ipairs(e.orders) do if not o.done and NS.Recipes.Knows(o.spell) then return true end end
  return false
end
function S.Wants(e, spell)
  for _, o in ipairs(e.orders) do if o.spell == spell and not o.done then return false end end
  e.orders[#e.orders + 1] = { spell = spell }
  return true
end
function S.Add(name, spells, whisper)
  local e = S.cur and S.Same(S.cur.name, name) and S.cur or S.InLine(name)
  if not e then
    e = { name = name, orders = {} }
    if #S.line >= S.LINE_MAX then
      -- full: a whisper takes the place of the oldest one from chat; a chat ask waits for room
      local out
      if whisper then for i, x in ipairs(S.line) do if not x.whisper then out = i break end end end
      if not out then return nil end
      table.remove(S.line, out)
    end
    S.line[#S.line + 1] = e
  end
  e.at, e.whisper = now(), e.whisper or whisper or nil
  for _, s in ipairs(spells) do S.Wants(e, s) end
  S.Changed()
  return e
end
--- They wrote to you and you opened the shop for it: their order is in, and they are the next one.
function S.From(name, spells)
  local e = S.Add(name, spells, true)
  local _, i = S.InLine(name)
  if i and i > 1 then table.insert(S.line, 1, table.remove(S.line, i)) S.Changed() end
  return e
end
--- Said so exactly that it can only be the enchant (1 Jan 2027: "+10 skinning", whispered by somebody who found Arn in a list on the web, was read as nothing): the number it gives beside its word, its
--- strength and its word ("advanced skinning"), or what it costs, of one whose name means nothing else ("how much for spellblasting"). spell = only that one.
function S.Exact(low, spell)
  low = low:gsub("(%d)(%a%a%a)", "%1 %2")
  local price = hit(low, "how much|price|cost.|costs.")
  for _, r in ipairs(S.Index()) do
    local all = not spell or r.spell == spell
    for _, w in ipairs(all and r.words or {}) do if not hit(low, TYPED[w] or w) then all = false break end end
    if all then
      local gives = S.Gives(r.spell)
      if gives and number(low, r) == gives or r.named and low:find("%f[%w]" .. r.named .. "%s+" .. r.key .. "%f[%W]") or price and r.alone then return true end
    end
  end
  return false
end
--- Whispered, but it may be no order (2 Jan 2027): they talk of what they wear, or something stands behind it that it could be the name of ("greater agility elixirs", "10 skinning left", "crusader strike").
function S.Doubt(low, spell)
  low = low:gsub("(%d)(%a%a%a)", "%1 %2")
  local r
  for _, x in ipairs(S.Index()) do if x.spell == spell then r = x break end end
  if not r then return false end
  if theirs(low, r) then return true end
  if pieced(low) or not S.Exact(low, spell) then return false end
  local tok = toks(low)
  for _, j in runs(low, tok, r) do if ends(low, tok, j, r) then return false end end
  return true
end
--- What a whisper to you asks for, and only that: chatting about healing is no order (it buys, or names the piece, an enchant, mats, or the very enchant). In doubt = a guess.
function S.Order4Me(text)
  local got, maybe = S.Reads(text, false)
  if #got > 0 then return got, maybe end
  local low = NS.Recipes.Bare(text)
  if NS.Recipes.Sells(low) or not pieced(low) and not S.Exact(low) then return got, maybe end
  got, maybe = S.Reads(text, true)
  return S.Weigh(low, got, maybe)
end
--- those that are no order move over to the guesses
function S.Weigh(low, got, maybe)
  local sure, out = {}, {}
  for i, spell in ipairs(maybe or {}) do out[i] = spell end
  for _, spell in ipairs(got) do local to = S.Doubt(low, spell) and out or sure to[#to + 1] = spell end
  return sure, out
end
--- who is served in what order: those you can do first, whispers before chat, then who asked first
function S.Sorted()
  local t = now()
  for i = #S.line, 1, -1 do if t - S.line[i].at > S.STALE then table.remove(S.line, i) end end
  local out = {}
  for i, e in ipairs(S.line) do out[i] = { e = e, i = i, can = S.Can(e) } end
  table.sort(out, function(a, b)
    if a.can ~= b.can then return a.can end
    if (a.e.whisper or false) ~= (b.e.whisper or false) then return a.e.whisper or false end
    return a.i < b.i
  end)
  for i, x in ipairs(out) do out[i] = x.e end
  return out
end
function S.Top() local e = S.Sorted()[1] return e and S.Can(e) and e or nil end
function S.Drop(e)
  local _, i = S.InLine(e.name)
  if i then table.remove(S.line, i) end
end
function S.Hear(text, who, how)
  text, who = plain(text), plain(who)
  if type(text) ~= "string" or type(who) ~= "string" then return end
  local me = ask(G("GetUnitName"), "player", true) or ask(G("UnitName"), "player")
  if S.Same(who, me) then
    if how == "channel" and S.advert and text:find(S.advert, 1, true) then S.adAt = now() S.Changed() end      -- (your own advert went out)
    return
  end
  local mine = S.cur and S.Same(S.cur.name, who)
  if how == "party" and not mine then return end
  local toMe = how == "whisper" or how == "party" or (mine and how == "say") or false
  if not toMe then NS.Recipes.Hear(text, who) elseif how == "whisper" then NS.Recipes.Hear(text, who, true) end
  local spells = S.Reads(text, toMe)
  if how == "whisper" then spells = S.Weigh(NS.Recipes.Bare(text), spells) end      -- ("greater agility elixirs, 2g each?" is no order)
  if #spells > 0 then return S.Add(who, spells, how == "whisper") end
  local l = NS.Recipes.Bare(text)
  if how == "whisper" and not NS.Recipes.Sells(l) and hit(l, "inv.|invite|ench") then return S.Add(who, {}, true) end   -- (they saw your advert: what they want comes later)
end

---------------------------------------------------------------------------------------------------------------------------------
-- WHAT IS IN THE TRADE WINDOW
---------------------------------------------------------------------------------------------------------------------------------
--- { { id, n } } = what one cast takes; nil = the client did not say
function S.Mats(spell)
  S.mats = S.mats or {}
  if S.mats[spell] then return S.mats[spell] end
  local s = ask(C_TradeSkillUI and C_TradeSkillUI.GetRecipeSchematic, spell, false)
  local list = type(s) == "table" and s.reagentSlotSchematics
  if type(list) ~= "table" then return nil end
  local out = {}
  for _, slot in ipairs(list) do
    local r = type(slot.reagents) == "table" and slot.reagents[1]
    local id = r and tonumber(plain(r.itemID)) or nil
    local n = tonumber(plain(slot.quantityRequired))
    if id and n and n > 0 and plain(slot.required) ~= false then out[#out + 1] = { id, n } end
  end
  if #out == 0 then return nil end
  S.mats[spell] = out
  return out
end
function S.ItemName(id) local n = ask(C_Item and C_Item.GetItemNameByID, id) return type(n) == "string" and n ~= "" and n or nil end
--- their side now: { items = { [id] = count }, any, gear, pending, money }
function S.Read()
  local out, info = { items = {}, any = false, money = 0 }, G("GetTradeTargetItemInfo")
  if type(info) ~= "function" then return out end
  for i = 1, 6 do
    local ok, name, _, n, _, _, _, id = pcall(info, i)
    if ok then name = plain(name) else name = nil end
    n = plain(n)
    id = plain(id)
    if name then
      out.any = true
      if not tonumber(id) or tonumber(id) == 0 then
        local link = ask(G("GetTradeTargetItemLink"), i)
        id = type(link) == "string" and link:match("item:(%d+)")
      end
      id = tonumber(id)
      if id then out.items[id] = (out.items[id] or 0) + (tonumber(n) or 1) end
    end
  end
  local ok, name, _, _, _, _, ench = pcall(info, 7)
  if ok then
    out.gear = plain(name)
    ench = plain(ench)
    out.pending = out.gear and type(ench) == "string" and ench ~= "" and ench or nil
  end
  out.money = tonumber((ask(G("GetTargetTradeMoney")))) or 0
  return out
end
--- are the mats of this order there: covered (theirs, in the window or taken before), carried (your bags hold them all), what is missing
function S.Covered(e, o, side)
  local mats, covered, carried, short = S.Mats(o.spell), true, true, {}
  local got = e.got or {}
  if not mats then                                                     -- (unknown: anything they put in counts, your own craftable count says the rest)
    local n = tonumber((ask(C_TradeSkillUI and C_TradeSkillUI.GetCraftableCount, o.spell))) or 0
    return side.any or e.gave or false, n > 0, short
  end
  local bag = C_Item and C_Item.GetItemCount or G("GetItemCount")
  for _, m in ipairs(mats) do
    local left = m[2] - (got[m[1]] or 0) - (side.items[m[1]] or 0)
    if left > 0 then covered = false short[#short + 1] = left .. " " .. (S.ItemName(m[1]) or "of item " .. m[1]) end
    if (tonumber((ask(bag, m[1]))) or 0) < m[2] then carried = false end
  end
  return covered, carried, short
end

---------------------------------------------------------------------------------------------------------------------------------
-- THE STEP: what the button does now. { key, word, hint, wait = true (their turn), macro }
---------------------------------------------------------------------------------------------------------------------------------
S.PATH = { "invite", "mark", "trade", "take", "enchant", "accept", "thank" }          -- (how far along: the page's row and the bar)
S.NEW_FACE = 0.4
S.WORD = { invite = "INVITE", mark = "MARK", trade = "TRADE", take = "TAKE", enchant = "ENCHANT", window = "OPEN", replace = "REPLACE", accept = "ACCEPT", thank = "THANK" }      -- (on the bar)
--- which of them a step is
function S.Along(s)
  if s.key == "window" or s.key == "replace" then return 5 end
  for i, k in ipairs(S.PATH) do if k == s.at then return i end end
  return 0
end
function S.Unit(e)
  local count = tonumber((ask(G("GetNumSubgroupMembers")))) or 4
  for i = 1, math.min(4, count) do
    local u = "party" .. i
    if ask(G("UnitExists"), u) and S.Same(ask(G("GetUnitName"), u, true), e.name) then return u end
  end
end
local function wait(word, hint, at) return { key = "wait", wait = true, word = word, hint = hint, at = at } end
--- a step the game refused from our code goes by a macro of its own commands
function S.Macro(key, e, unit)
  if not S.DB().refused or not S.DB().refused[key] then return nil end
  if key == "invite" then return "/invite " .. e.name end
  if key == "trade" then return "/target " .. unit .. "\n/trade" end
  if key == "take" or key == "accept" then return "/click TradeFrameTradeButton" end
  if key == "thank" then return nil end
end
local function step(key, word, hint, e, unit) return { key = key, word = word, hint = hint, at = key, macro = S.Macro(key, e, unit) } end

function S.TradeStep(e)
  local who = S.First(e):upper()
  if S.partner and not S.Same(S.partner, e.name) then return wait("SOMEBODY ELSE'S TRADE", "This window is not " .. S.First(e) .. "'s. Finish or close it yourself.", "trade") end
  if S.mine then return wait(who .. " HAS TO ACCEPT", "They press Trade too. Gear that will bind asks them first.", "accept") end
  if S.replace and ask(G("StaticPopup_Visible"), "TRADE_REPLACE_ENCHANT") then return step("replace", "REPLACE THE OLD ONE", "It has " .. S.replace .. " now.", e) end
  local side, o = S.Read(), S.Order(e)
  if not o then return wait("WHAT DO THEY WANT?", "Pick it in the Shop app, or let them say it in party chat.", "trade") end
  if not NS.Recipes.Knows(o.spell) then return wait("NOT ONE YOU KNOW", S.Short(o.spell) .. ": pick another in the Shop app.", "trade") end
  local covered, carried, short = S.Covered(e, o, side)
  if not covered then
    return wait(side.pending and "THEIR MATS ARE GONE" or "WAITING FOR THE MATS", #short > 0 and "Still " .. table.concat(short, ", ") or "Nothing in the window yet.", "take")
  end
  if side.pending then return step("accept", "ACCEPT", side.pending .. " is on it, the mats are there.", e) end
  if not carried then
    if not side.any then return wait("NOT IN YOUR BAGS YET", "You were given these mats. Are they in the bank?", "take") end
    return step("take", "TAKE THE MATS", "All there" .. (side.money > 0 and ", with a tip" or "") .. ". The enchant is the next trade.", e)
  end
  if not side.gear then return wait("WAITING FOR THEIR ITEM", "It goes in the bottom slot: Will not be traded.", "enchant") end
  if S.casting or now() - (S.tryAt or -99) < S.GRACE then return wait("ENCHANTING", "Stand still.", "enchant") end
  if o.tried and not o.opened then return step("window", "OPEN ENCHANTING", "No cast began. The window may have to be open first.", e) end
  return step("enchant", "ENCHANT: " .. S.Short(o.spell):upper(), o.opened and "Nothing happens? Press Create in your window, then click their item." or "On " .. side.gear .. ".", e)
end
function S.Step()
  if S.Fighting() then return wait("YOU ARE IN A FIGHT", "The shop opens again after it.") end
  local e = S.cur
  if not e then
    e = S.Top()
    if not e then return wait("NOBODY IN LINE", "Advertise, or wait: who asks in chat or whispers you lines up here.") end
    local unit, o = S.Unit(e), S.Order(e)
    return step("invite", (unit and "START WITH " or "INVITE ") .. S.First(e):upper(), o and S.Short(o.spell) or "They have not said what they want.", e, unit)
  end
  local who = S.First(e):upper()
  if S.open then return S.TradeStep(e) end
  if #e.orders > 0 and not S.Order(e) then return step("thank", "THANK AND NEXT", e.invited and "Says thanks and leaves the party." or "Says thanks.", e) end
  local unit = S.Unit(e)
  if not unit then
    if e.asked and now() - e.asked < S.JOIN then return wait("WAITING FOR " .. who .. " TO JOIN", "The invite is on their screen.", "invite") end
    return step("invite", "INVITE " .. who .. " AGAIN", "Not in your party.", e)
  end
  if ask(G("UnitIsVisible"), unit) == false then return wait(who .. " IS ON THE WAY", "Not in sight yet.", "mark") end
  if not e.marked then
    return { key = "mark", at = "mark", word = "TARGET AND MARK", hint = "A skull on " .. S.First(e) .. ", so you both see it.", macro = "/target " .. unit .. "\n/tm !" .. S.MARK }
  end
  if ask(G("CheckInteractDistance"), unit, 2) == false then return wait(who .. " IS WALKING UP", "Not close enough to trade.", "trade") end
  if S.askedAt and now() - S.askedAt < S.ASK then return wait("ASKED " .. who .. " TO TRADE", "The question is on their screen.", "trade") end
  return step("trade", e.gave and "OPEN TRADE AGAIN" or "OPEN TRADE", e.gave and "You hold their mats now." or "They are close enough.", e, unit)
end

---------------------------------------------------------------------------------------------------------------------------------
-- THE PRESS (a hardware click: the phone's big button or the bar's)
---------------------------------------------------------------------------------------------------------------------------------
local function send(text, kind, to)
  local fn = C_ChatInfo and C_ChatInfo.SendChatMessage or G("SendChatMessage")
  if type(fn) == "function" then return pcall(fn, text:sub(1, 255), kind, nil, to) end
end
-- HOW IT TALKS in your name (27 Dec 2026, Arn: "just for me not default for everyone"): plain, or as BiS Shell is told to ("my voice" said to it).
S.VOICES = {
  plain = { hi = "Hi! Inviting you", which = ". Which enchant do you need?", mats = " Mats: ", at = " I'm in %s.", done = "All done, enjoy it! Thank you.", lfw = "LFW Enchanting", ad = ". Your mats, tips welcome. Whisper me what you need!" },
  boss = { hi = "i got you boss, inv coming", which = ". what enchant you need?", mats = " mats: ", at = " im in %s", done = "all done, ty gl big pumper", lfw = "lfw Enchanting", ad = ". your mats, tips ok, i got you boss, whisper me what you need" },
}
function S.Voice()
  local api = G("BiSShellAPI")
  local v = type(api) == "table" and ask(api.Voice)
  return S.VOICES[v or "plain"] or S.VOICES.plain
end
--- "Hi! Inviting you for Fiery Weapon. Mats: 4 Small Radiant Shard, 1 Essence of Fire. I'm in Orgrimmar, Valley of Strength."
function S.Hello(e)
  local o, v = S.Order(e), S.Voice()
  local out = v.hi
  if o then
    out = out .. " for " .. S.Short(o.spell) .. "."
    local list, all = {}, S.Mats(o.spell)
    for _, m in ipairs(all or {}) do
      local n = S.ItemName(m[1])
      if not n then all = nil break end
      list[#list + 1] = m[2] .. " " .. n
    end
    if all then out = out .. v.mats .. table.concat(list, ", ") .. "." end
  else out = out .. v.which end
  local zone, sub = ask(G("GetRealZoneText")), ask(G("GetSubZoneText"))
  if type(zone) == "string" and zone ~= "" then out = out .. v.at:format(zone .. (type(sub) == "string" and sub ~= "" and sub ~= zone and (", " .. sub) or "")) end
  return out
end
S.DO = {
  invite = function(e, s)
    S.cur = e
    S.Drop(e)
    e.got = e.got or {}
    if S.Unit(e) then return "already with you" end                   -- (a friend in your party: nobody is invited, and nobody leaves at the end)
    if S.DB().hello ~= false and not e.greeted then send(S.Hello(e), "WHISPER", e.name) end
    e.greeted = true
    e.asked, e.invited = now(), true
    if s.macro then return "by macro" end
    local fn = C_PartyInfo and C_PartyInfo.InviteUnit or G("InviteUnit")
    return pcall(fn, e.name)
  end,
  mark = function(e) e.marked = true return "by macro" end,
  trade = function(e, s)
    S.askedAt = now()
    if s.macro then return "by macro" end
    local fn = G("InitiateTrade")
    return pcall(fn, S.Unit(e))
  end,
  take = function(_, s) if s.macro then return "by macro" end return pcall(G("AcceptTrade")) end,
  enchant = function(e)
    local o = S.Order(e)
    o.tried, S.tryAt = true, now()
    local ok, err = pcall(C_TradeSkillUI and C_TradeSkillUI.CraftRecipe, o.spell, 1, {})      -- (never CraftEnchant: that one wants the item with it and does nothing without)
    local slot = G("TradeRecipientItem7ItemButton")
    if ok and slot then ok, err = pcall(slot.Click, slot) end
    return ok, err
  end,
  window = function(e)
    local o = S.Order(e)
    o.opened, o.tried = true, nil
    local ok, err = pcall(C_TradeSkillUI and C_TradeSkillUI.OpenTradeSkill, NS.Recipes.SKILL)
    pcall(C_TradeSkillUI and C_TradeSkillUI.OpenRecipe, o.spell)
    return ok, err
  end,
  replace = function()
    S.replace, S.tryAt = nil, now()
    local ok, err = pcall(C_Item and C_Item.ReplaceTradeEnchant)
    if ok then ask(G("StaticPopup_Hide"), "TRADE_REPLACE_ENCHANT") end
    return ok, err
  end,
  thank = function(e)
    local unit = S.Unit(e)
    if unit then
      if S.DB().thanks ~= false then send(S.Voice().done, "PARTY") end
      ask(G("DoEmote"), "THANK", unit)
    end
    local alone = (tonumber((ask(G("GetNumGroupMembers")))) or 0) <= 2
    local day, db = S.Day(), S.DB()
    day.served, db.served = day.served + 1, (db.served or 0) + 1
    S.cur, S.askedAt = nil, nil
    S.Town(ask(G("IsResting")))
    -- (only the party this shop made, and only the two of you; a moment later, so the thanks lands first)
    if unit and e.invited and alone then
      local leave = C_PartyInfo and C_PartyInfo.LeaveParty or G("LeaveParty")
      if type(leave) == "function" then C_Timer.After(0.6, function() pcall(leave) end) end
    end
    return true
  end,
}
S.DO.accept = S.DO.take
function S.ID(s) return s.key .. ":" .. s.word end
--- `want` = S.ID of the step the button was showing: if the world moved on since it was drawn (their mats came out, somebody else is
--- first in line), the press does nothing but draw it again.
function S.Press(want)
  local s = S.Step()
  if s.wait or (want and want ~= S.ID(s)) then S.Changed() return false end
  S.pressAt, S.pressKey, S.err = now(), s.key, nil
  local ok, err = S.DO[s.key](S.cur or S.Top(), s)
  S.Log(s.key, ok == false and ("error " .. tostring(err)) or ok == true and "ok" or ok)
  S.Changed()
  return true
end
--- Not this one: out of the line; a party made for them is left.
function S.Skip(e)
  if e == S.cur then
    local unit = S.Unit(e)
    if unit and e.invited and not S.open and (tonumber((ask(G("GetNumGroupMembers")))) or 0) <= 2 then
      ask(C_PartyInfo and C_PartyInfo.LeaveParty or G("LeaveParty"))
    end
    S.cur, S.askedAt, S.replace = nil, nil, nil
    S.Town(ask(G("IsResting")))
  else S.Drop(e) end
  S.Changed()
end
--- You say what they want (the words were read wrong, or they said it out loud).
function S.Pick(e, spell, more)
  local o = not more and S.Order(e)
  if o then
    e.orders[S.At(e, o)] = { spell = spell }
  else S.Wants(e, spell) end
  S.Changed()
end
function S.At(e, o) for i, x in ipairs(e.orders) do if x == o then return i end end end

---------------------------------------------------------------------------------------------------------------------------------
-- THE ADVERT: your words in the chat box, your own Enter
---------------------------------------------------------------------------------------------------------------------------------
function S.Ad()
  local own = S.DB().ad
  if type(own) == "string" and own ~= "" then return own end
  local Rc, names = NS.Recipes, {}
  for _, s in ipairs(S.SHOUT) do if #names < S.ADVERT_NAMES and Rc.Knows(s) then names[#names + 1] = S.Short(s) end end
  local more = (Rc.Me().have or 0) - #names
  return S.Voice().lfw .. (#names > 0 and (": " .. table.concat(names, ", ")) or "") .. (more > 0 and (" and " .. more .. " more") or "")
    .. S.Voice().ad
end
--- the number of the trade channel here ("Trade - City", never "Trade (Services)" or "(Local)")
function S.Channel()
  if type(G("GetChannelList")) ~= "function" then return nil end
  local list = { pcall(G("GetChannelList")) }
  for i = 2, #list - 1 do
    local id, name = plain(list[i]), plain(list[i + 1])
    if type(id) == "number" and type(name) == "string" and name:find("^Trade") and not name:find("(", 1, true) then return id end
  end
end
function S.Advertise()
  local id = S.Channel()
  if not id then S.Say("NO TRADE CHANNEL HERE") S.Changed() return false end
  S.advert = S.Ad():sub(1, 245)
  local util = G("ChatFrameUtil")
  local open = type(util) == "table" and util.OpenChat or G("ChatFrame_OpenChat")
  local ok = type(open) == "function" and pcall(open, "/" .. id .. " " .. S.advert)
  S.Say(ok and "IT IS IN YOUR CHAT BOX: PRESS ENTER" or "COULD NOT OPEN THE CHAT BOX")
  S.Changed()
  return ok and true or false
end

---------------------------------------------------------------------------------------------------------------------------------
-- EVENTS
---------------------------------------------------------------------------------------------------------------------------------
--- A trade went through: what they gave is yours, an enchant that was on it is done.
function S.Complete()
  local e, side = S.cur, S.side
  S.side = nil
  if not (e and side) then return end
  e.got = e.got or {}
  for id, n in pairs(side.items) do e.got[id] = (e.got[id] or 0) + n end
  if side.any then e.gave = true end
  if side.money > 0 then
    local day, db = S.Day(), S.DB()
    day.tips, db.tips = day.tips + side.money, (db.tips or 0) + side.money
  end
  local o = S.Order(e)
  if o and side.pending then
    o.done, e.gave = true, nil
    for _, m in ipairs(S.Mats(o.spell) or {}) do e.got[m[1]] = math.max(0, (e.got[m[1]] or 0) - m[2]) end
  end
  S.Log("trade", o and o.done and "done, enchanted" or "done, mats taken")
end
--- the last look before it closes (money reads 0 after), and only at your customer's window
function S.Look() if S.open and S.cur and (not S.partner or S.Same(S.partner, S.cur.name)) then S.side = S.Read() end end
function S.Shut() S.open, S.mine, S.replace, S.askedAt, S.partner, S.casting, S.tryAt = nil, nil, nil, nil, nil, nil, nil end
--- the trade window opened: whose is it? Somebody in line who opened it themselves is served now.
function S.Opened()
  S.open, S.partner, S.mine, S.side = true, ask(G("GetUnitName"), "NPC", true), nil, nil
  if S.partner and not S.cur then
    local e = S.InLine(S.partner)
    if e then
      S.cur, e.marked, e.got = e, true, e.got or {}
      S.Drop(e)
    end
  end
end
S.CALL = { invite = "InviteUnit", trade = "InitiateTrade", take = "AcceptTrade", accept = "AcceptTrade" }
function S.Refused(addon, func)
  if addon ~= "BiSTools" or not S.pressAt or now() - S.pressAt > S.BLAME then return end
  local db, key = S.DB(), S.pressKey
  func = tostring(plain(func))
  S.Log(key, "REFUSED " .. func)
  if not (S.CALL[key] and func:find(S.CALL[key], 1, true)) then return end       -- (the whisper or the emote: the step itself went)
  db.refused = db.refused or {}
  db.refused[key] = func
  if key == "invite" and S.cur then S.cur.asked = nil end
  S.askedAt = nil
  S.Say("THE GAME REFUSED THAT: PRESS AGAIN")
end
S.EVENTS = { "PLAYER_UPDATE_RESTING", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_CLOSE" }
S.TOWN = { "CHAT_MSG_CHANNEL", "CHAT_MSG_WHISPER", "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "GROUP_ROSTER_UPDATE",
  "TRADE_SHOW", "TRADE_CLOSED", "TRADE_UPDATE", "TRADE_ACCEPT_UPDATE", "TRADE_TARGET_ITEM_CHANGED", "TRADE_MONEY_CHANGED", "TRADE_REQUEST_CANCEL", "TRADE_REPLACE_ENCHANT",
  "UI_INFO_MESSAGE", "UI_ERROR_MESSAGE", "ADDON_ACTION_BLOCKED", "ADDON_ACTION_FORBIDDEN" }
S.CASTS = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP" }
local HOW = { CHAT_MSG_CHANNEL = "channel", CHAT_MSG_YELL = "channel", CHAT_MSG_SAY = "say", CHAT_MSG_WHISPER = "whisper", CHAT_MSG_PARTY = "party", CHAT_MSG_PARTY_LEADER = "party" }
local ON = {
  PLAYER_UPDATE_RESTING = function() S.Town(ask(G("IsResting"))) end,
  PLAYER_REGEN_DISABLED = function() S.fight = true end,
  PLAYER_REGEN_ENABLED = function() S.fight = nil end,
  TRADE_SKILL_LIST_UPDATE = function() NS.Recipes.Learn() end,
  TRADE_SKILL_CLOSE = function() NS.Recipes.read = nil end,
  TRADE_SHOW = function() S.Opened() S.Look() end,
  TRADE_UPDATE = function() S.Look() end,
  TRADE_ACCEPT_UPDATE = function(me) S.mine = tonumber(plain(me)) == 1 or nil S.Look() end,
  TRADE_CLOSED = function() S.Shut() end,
  TRADE_REQUEST_CANCEL = function() S.askedAt = nil end,
  TRADE_REPLACE_ENCHANT = function(_, old) old = plain(old) if not old then old = "another enchant" end S.replace = tostring(old) end,
  UI_INFO_MESSAGE = function(_, text) local done = G("ERR_TRADE_COMPLETE") if done and plain(text) == done then S.Complete() end end,
  UI_ERROR_MESSAGE = function(_, text)
    text = plain(text)
    if type(text) == "string" and S.cur and S.pressAt and now() - S.pressAt < S.GRACE then
      S.Say(text)
      S.Log(S.pressKey, "the game said: " .. text)
      if not S.open then S.askedAt = nil end                           -- (too far away, busy: ask again when you like)
    end
  end,
  UNIT_SPELLCAST_START = function()
    local o = S.open and S.cur and S.Order(S.cur)
    if o then S.casting, S.replace, o.tried, o.opened = true, nil, nil, nil end
  end,
  UNIT_SPELLCAST_STOP = function() if S.casting then S.casting, S.tryAt = nil, now() end end,
  ADDON_ACTION_BLOCKED = function(a, f) S.Refused(a, f) end,
}
ON.PLAYER_ENTERING_WORLD, ON.ADDON_ACTION_FORBIDDEN = ON.PLAYER_UPDATE_RESTING, ON.ADDON_ACTION_BLOCKED
ON.TRADE_TARGET_ITEM_CHANGED, ON.TRADE_MONEY_CHANGED = ON.TRADE_UPDATE, ON.TRADE_UPDATE
function S.OnEvent(_, ev, a1, a2)
  if HOW[ev] then S.Hear(a1, a2, HOW[ev]) return end                   -- (a chat line paints nothing unless it added somebody)
  local fn = ON[ev]
  if fn then fn(a1, a2) end
  if (ev == "UI_INFO_MESSAGE" or ev == "UI_ERROR_MESSAGE" or ev:find("^UNIT_")) and not S.cur then return end
  S.Changed()
end
local function hear(list, on) for _, e in ipairs(list) do pcall(on and S.ev.RegisterEvent or S.ev.UnregisterEvent, S.ev, e) end end
--- in a town or an inn (or with a customer): listen; anywhere else these are not even registered
function S.Town(on)
  on = (on or S.cur) and true or false
  if on == (S.town or false) or not S.ev then return end
  S.town = on
  hear(S.TOWN, on)
  for _, e in ipairs(S.CASTS) do
    if not on then pcall(S.ev.UnregisterEvent, S.ev, e)
    elseif S.ev.RegisterUnitEvent then pcall(S.ev.RegisterUnitEvent, S.ev, e, "player") end
  end
end
--- THE BAR AT THE TRADE WINDOW (22 Dec 2026, Arn's pick "B and C": a ticket beside it; since 25 Dec the phone's own bar): your eyes stay
--- where the items are. Only for a customer you began with; the kit puts it there and takes it home (BiSTheme's DeckWindows.lua, D.Beside).
S.APP = "BiSTools:tool-shop"
function S.Beside()
  local D = BiSTheme and BiSTheme.Deck
  if not (D and D.Beside) then return false end
  local T = G("TradeFrame")
  if S.open and S.running and S.cur and T and S.DB().ticket ~= false then return D.Beside(S.APP, T) end
  return D.Beside(S.APP)
end
--- something moved: the phone draws it (at its own pace)
function S.Changed()
  S.Beside()
  local D = BiSTheme and BiSTheme.Deck
  if D and D.Dirty then D.Dirty() end
end
function S.Listen(on)
  if not S.ev then
    S.ev = CreateFrame("Frame")
    S.ev:SetScript("OnEvent", S.OnEvent)
  end
  hear(S.EVENTS, on)
  if not on then
    S.cur, S.line, S.fight = nil, {}, nil
    S.Shut()
  end
  S.Town(on and ask(G("IsResting")))
end

function S.Slash(args)
  local word, rest = tostring(args or ""):match("^%s*(%S*)%s*(.-)%s*$")
  local db = S.DB()
  if word == "ad" then
    db.ad = rest ~= "" and rest ~= "auto" and rest or nil
    NS.Print("shop advert: %s", S.Ad())
  elseif word == "log" then
    local log = db.log or {}
    NS.Print("shop: the last %d of %d steps", math.min(20, #log), #log)
    for i = math.max(1, #log - 19), #log do NS.Print("%s", log[i]) end
    for k, f in pairs(db.refused or {}) do NS.Print("refused by the game: %s (%s), now by macro", k, f) end
  elseif word == "reset" then
    db.refused, db.log = nil, nil
    NS.Print("shop: the refusals and the log are cleared")
  else
    local day = S.Day()
    NS.Print("shop: %d served today, %d in line. /bist shop ad <your words>, log, reset", day.served, #S.line)
  end
end

local function toggle(label, key, help)
  return { kind = "toggle", label = label, help = help, get = function(db) return db[key] ~= false end,
    set = function(db, v) if v then db[key] = nil else db[key] = false end S.Changed() end }
end
R:Register({
  name = "shop",
  desc = "your enchanting shop: who asked for what, and one button that takes you through each customer",
  usage = "/bist shop ad <words> | log | reset",
  defaults = {},
  defaultOff = true,
  options = { toggle("bar at the trade window", "ticket", "The shop as a bar with its one button, under the trade window while one is open."),
    toggle("whisper the mats and your spot", "hello", "Your INVITE press also whispers what the enchant takes and where you stand."),
    toggle("say thanks at the end", "thanks", "The last press also says thank you in party chat.") },
  OnLogin = function() S.Listen(true) end,
  OnEnable = function() S.Listen(true) end,
  OnDisable = function() S.Listen(false) end,
  OnSlash = function(_, _, args) S.Slash(args) end,
})
