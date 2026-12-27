-- BiSTools / Tools / Intake.lua - WHAT THE PHONE HANDS TO WHOEVER THINKS WITH IT (NS.Intake, 26 Dec 2026).
--
-- Arn, 26 Dec: "bis os is like the intake a little bit of brains but shell will be the learner". So nothing here decides anything: it takes in what the game
-- and the player's addons say, and gives it out in one plain shape (BiSToolsAPI version 22; words and examples in API.md):
--   Recipes()   every recipe of yours: what it takes, what it makes. READ out of your own open profession window, any profession, and kept (names are the client's)
--   Runs()      your dungeon runs, from Gold's book
--   Farms()     every dungeon by gold an hour, yours or the journal's guess
--   Holding()   what you carry and what lies in your bank
-- LEAN: one event (the profession window's list); its recipes are read IN.EACH a time, so a book of 200 never stands in one frame.
local _, NS = ...
local IN = { EACH = 15, GAP = 0.05, WAIT = 0.8 }
NS.Intake = IN

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function G(n) return rawget(_G, n) end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c, d, e, f, g = pcall(fn, ...)
  if ok then return plain(a), plain(b), plain(c), plain(d), plain(e), plain(f), plain(g) end
end
local function num(v) v = plain(v) return type(v) == "number" and v or nil end

--- This character's book: { [profession's line] = { name, at, list = { [recipe] = { item, how many, part, n, part, n ... } } } }.
function IN.Book()
  local db = NS.DB()
  if not db then return nil end
  if type(db.craftbook) ~= "table" then db.craftbook = {} end
  local me = ask(G("UnitGUID"), "player")
  if type(me) ~= "string" then return nil end
  if type(db.craftbook[me]) ~= "table" then db.craftbook[me] = {} end
  return db.craftbook[me]
end
--- Which profession of YOURS is open: its line, its name (nil = none, or somebody else's link).
function IN.Mine()
  local T = C_TradeSkillUI
  if type(T) ~= "table" or ask(T.IsTradeSkillLinked) or ask(T.IsTradeSkillGuild) or ask(T.IsTradeSkillGuildMember) then return nil end
  local info = ask(T.GetBaseProfessionInfo)
  if type(info) ~= "table" then return nil end
  local id, name = num(info.professionID), plain(info.professionName)
  return id and id > 0 and id or nil, type(name) == "string" and name or nil
end
--- One recipe's line, or nil when it makes nothing you can hold (an enchant goes on a sleeve).
function IN.Line(spell)
  local s = ask(C_TradeSkillUI.GetRecipeSchematic, spell, false)
  if type(s) ~= "table" then return nil end
  local item = num(s.outputItemID)
  if not item or item <= 0 then return nil end
  local lo, hi = num(s.quantityMin) or 1, num(s.quantityMax) or 1
  local out = { item, math.max(1, (lo + hi) / 2) }
  for _, slot in ipairs(type(s.reagentSlotSchematics) == "table" and s.reagentSlotSchematics or {}) do
    local r = type(slot.reagents) == "table" and slot.reagents[1]
    local id = r and num(r.itemID) or nil
    local n = num(slot.quantityRequired)
    if id and n and n > 0 and plain(slot.required) ~= false then out[#out + 1], out[#out + 2] = id, n end
  end
  return #out > 2 and out or nil
end
--- The open window, once it has settled (straight from one window to the next the game names the old profession and hands over the new one's list for a
--- moment: seen live 22 Dec, Tools/Recipes.lua), read a handful at a time. Kept only when it was read to its end with the same window open.
function IN.Soon()
  if IN.soon or IN.busy or not IN.Mine() or IN.done == IN.Mine() then return end
  IN.soon = true
  C_Timer.After(IN.WAIT, function() IN.soon = nil IN.Read() end)
end
function IN.Read()
  local line, name = IN.Mine()
  local ids = line and ask(C_TradeSkillUI.GetAllRecipeIDs)
  if type(ids) ~= "table" or #ids == 0 or IN.busy == line or IN.done == line then return false end
  IN.busy = line
  local at, list, have = 0, {}, 0
  local function more()
    if IN.busy ~= line then return end
    if IN.Mine() ~= line then IN.busy = nil return end
    for _ = 1, IN.EACH do
      at = at + 1
      local id = ids[at]
      if not id then break end
      local info = ask(C_TradeSkillUI.GetRecipeInfo, id)
      if type(info) == "table" and plain(info.learned) == true then
        have = have + 1
        list[id] = IN.Line(id)
      end
    end
    if at < #ids and at % (IN.EACH * 4) == 0 then
      local again = ask(C_TradeSkillUI.GetAllRecipeIDs)      -- (the list under the name changed: not this one's)
      if type(again) ~= "table" or again[1] ~= ids[1] or #again ~= #ids then IN.busy = nil return end
    end
    if at < #ids then return C_Timer.After(IN.GAP, more) end
    IN.busy = nil
    local book = IN.Book()
    if have > 0 and book then
      IN.done = line
      book[line] = { name = name, at = num(ask(G("GetServerTime"))) or 0, list = list }
    end
  end
  more()
  return true
end
function IN.OnEvent(_, ev)
  if ev == "NEW_RECIPE_LEARNED" or ev == "TRADE_SKILL_CLOSE" then IN.busy, IN.done = nil, nil return end
  IN.Soon()
end
IN.ev = CreateFrame("Frame")
IN.ev:SetScript("OnEvent", IN.OnEvent)
for _, e in ipairs({ "TRADE_SKILL_LIST_UPDATE", "TRADE_SKILL_CLOSE", "NEW_RECIPE_LEARNED" }) do pcall(IN.ev.RegisterEvent, IN.ev, e) end

--------------------------------------------------------------------------------------------------------------- what is handed out --
--- { { spell, item, n, prof, parts = { { id, n } } } }, and the professions read: { name = when }.
function IN.Recipes()
  local out, read = {}, {}
  for _, p in pairs(IN.Book() or {}) do
    if type(p) == "table" and type(p.list) == "table" then
      read[p.name or "?"] = p.at
      for spell, l in pairs(p.list) do
        local parts = {}
        for i = 3, #l, 2 do parts[#parts + 1] = { l[i], l[i + 1] } end
        out[#out + 1] = { spell = spell, item = l[1], n = l[2], prof = p.name, parts = parts }
      end
    end
  end
  table.sort(out, function(a, b) return a.spell < b.spell end)
  return out, read
end
--- WHAT GOES INTO ONE (26 Dec 2026, Arn asked the Shell "mats for rapidity" and it did not know): { item, name, why = "turned in" | "made", who, where, prof, makes,
--- parts = { { id, name, n, have, price (one, today) , paid (what yours cost), farm } }, cost, buy }. cost = one of it, buy = what is still to be bought for it; nil = a part has no price.
function IN.Parts(item)
  local F, out, list = NS.Flipper, nil, nil
  if not F or type(item) ~= "number" then return nil end
  local t, m = F.TURNIN[item], F.MAKE[item]
  if t then
    out, list = { why = "turned in", who = F.TURN_WHO, where = F.TURN_WHERE }, t.parts
  else
    for _, r in ipairs(IN.Recipes()) do if r.item == item and #r.parts > 0 then out, list = { why = "made", prof = r.prof, makes = r.n }, r.parts break end end
    if not out and m then out, list = { why = "made", prof = m.prof, makes = 1 }, m.parts end
  end
  if not out then return nil end
  out.item, out.name, out.parts, out.cost, out.buy = item, F.Name(item), {}, 0, 0
  for i, p in ipairs(list) do
    local id, n = p[1], p[2]
    local have, farm = F.Stock(id), t and t.farm == id or nil
    local price, paid = nil, nil
    if not farm then
      price, paid = F.BuyPrice(id), have > 0 and F.Paid(id) or nil
      local get = math.max(0, n - have)
      local own = paid or price
      if get > 0 and not price then out.buy = nil end
      if get > 0 and not price or get < n and not own then out.cost = nil end
      if out.buy then out.buy = out.buy + get * (price or 0) end
      if out.cost then out.cost = out.cost + get * (price or 0) + (n - get) * (own or 0) end
    end
    out.parts[i] = { id = id, name = F.Name(id), n = n, have = have, price = price, paid = paid, farm = farm }
  end
  return out
end
--- Everything it knows the parts of: { { id, name } }, each once.
function IN.Goods()
  local out, F, seen = {}, NS.Flipper, {}
  local function put(id) if type(id) == "number" and not seen[id] then seen[id] = true out[#out + 1] = { id = id, name = F.Name(id) } end end
  if not F then return out end
  for id in pairs(F.TURNIN) do put(id) end
  for id in pairs(F.MAKE) do put(id) end
  for _, r in ipairs(IN.Recipes()) do if #r.parts > 0 then put(r.item) end end
  table.sort(out, function(a, b) return a.id < b.id end)
  return out
end
--- Gold's runs, oldest first: { at, name, secs (inside), cycle (to the next one), gold (what was kept, in copper), n (how many it stands for) }.
function IN.Runs()
  local out, g = {}, NS.Gold
  for _, r in ipairs(g and g.DB().runs or {}) do
    if type(r) == "table" and r.v == g.V and type(r.kept) == "number" then
      out[#out + 1] = { at = r.at, name = r.name, secs = r.secs, cycle = r.cycle, gold = r.kept, n = r.n or 1 }
    end
  end
  return out
end
--- { name, perHour, perRun, secs, runs (yours) | guess = true (the WHOLE run's loot, not one player's), skip, size (players), top (its highest level), raid }: Gold's board. It works out a few dungeons a look: asked again it knows more.
function IN.Farms()
  local out = {}
  for i, f in ipairs(NS.Gold and NS.Gold.Farms() or {}) do
    local p = NS.Gold.Place(f.key) or {}
    out[i] = { size = p.size, top = p.max, raid = p.kind == "raid" or nil, name = f.name, perHour = f.perHour, perRun = f.perRun, secs = f.secs, runs = f.runs, guess = f.guess, skip = f.skip }
  end
  return out
end
--- { [item] = { bags, bank } }, and when the bank was looked at (nil = never).
function IN.Holding()
  local out, K, at = {}, G("C_Container") or {}, nil
  for bag = 0, 4 do
    for slot = 1, num(ask(K.GetContainerNumSlots, bag)) or 0 do
      local i = ask(K.GetContainerItemInfo, bag, slot)
      local id = type(i) == "table" and num(i.itemID)
      if id and not plain(i.isBound) then out[id] = out[id] or { 0, 0 } out[id][1] = out[id][1] + (num(i.stackCount) or 1) end
    end
  end
  local k = NS.Bank and NS.Bank.Kept()
  if k then
    at = k.at
    for id, x in pairs(k.items) do out[id] = out[id] or { 0, 0 } out[id][2] = x[1] or 0 end
  end
  return out, at
end
