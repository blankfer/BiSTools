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

--- This character's book: { [profession's line] = { name, at, list = { [recipe] = { item, how many, part, n, part, n ... } }, known = { [recipe] = true } } }.
--- known = every one of yours, an enchant too (it makes nothing you hold, so it has no line); a page read before 29 Dec 2026 has none.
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
  local at, list, known, have = 0, {}, {}, 0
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
        list[id], known[id] = IN.Line(id), true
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
      book[line] = { name = name, at = num(ask(G("GetServerTime"))) or 0, list = list, known = known }
      IN.goods = nil
    end
  end
  more()
  return true
end
--- YOUR PROFESSION AS A LINK anybody can click and read (27 Dec 2026, Arn: "link my enchanting so they can see all my enchants"): the client's own, there only while that window is open. Kept per character.
function IN.TakeLink()
  local line = IN.Mine()
  local link = line and ask(C_TradeSkillUI.GetTradeSkillListLink)
  if type(link) ~= "string" or tonumber(link:match("|Htrade:[^:|]+:%d+:(%d+)")) ~= line then return end      -- (straight from one window to the next it may still be the old one's)
  local db, me = NS.DB(), ask(G("UnitGUID"), "player")
  if not (db and type(me) == "string") then return end
  if type(db.tradelinks) ~= "table" then db.tradelinks = {} end
  if type(db.tradelinks[me]) ~= "table" then db.tradelinks[me] = {} end
  db.tradelinks[me][line] = link
end
--- A recipe learned while its window is shut: on its page at once (no page yet = the window was never open: that reads them all).
function IN.Learned(spell)
  spell = num(spell)
  local id = spell and IN.Makes(spell)
  local line = id and IN.LINE[IN.ProfOf(id)]
  local page = line and (IN.Book() or {})[line]
  if type(page) ~= "table" or type(page.list) ~= "table" then return false end
  if type(page.known) == "table" then page.known[spell] = true end
  page.list[spell] = page.list[spell] or C_TradeSkillUI and IN.Line(spell) or nil
  IN.goods = nil
  return true
end
function IN.OnEvent(_, ev, a1)
  if ev == "TRADE_SKILL_LIST_UPDATE" then IN.TakeLink() end
  if ev == "NEW_RECIPE_LEARNED" then IN.Learned(a1) end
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
--- EVERY RECIPE THE GAME KNOWS (Tools/PartsData.lua, off the client's own files; 26 Dec 2026, Arn: "itll know that im asking for mats for all items?"): two strings until
--- somebody asks, then { [item] = its line } and { [id] = name }. An enchant makes nothing you can hold: it goes by its spell, as a minus number.
function IN.All()
  local D = NS.PartsData
  if IN.made or type(D) ~= "table" then return IN.made or {}, IN.names or {} end
  IN.made, IN.names = {}, {}
  for id, line in D.recipes:gmatch("(%-?%d+) ([^\n]+)") do id = tonumber(id) IN.made[id] = IN.made[id] or line end
  for id, name in D.names:gmatch("(%-?%d+)=([^\n]+)") do IN.names[tonumber(id)] = name end
  return IN.made, IN.names
end
--- THE WORDS THINGS ARE CALLED BY ("war", "core", "belt": out of the names of everything that can be made; the little words in them are written small, so they are not in it), and what stands before the
--- colon of a scroll ("formula", "pattern"). An enchant's own words are no thing's. Two sets, made once.
function IN.Things()
  if IN.things then return IN.things, IN.scrolls end
  local things, scrolls, _, names = {}, {}, IN.All()
  for id, name in pairs(names) do
    local scroll = name:match("^(%a+): ")
    if scroll then scrolls[scroll:lower()] = true
    elseif id > 0 then for w in name:gmatch("%f[%w]%u%l+") do things[w:lower()] = true end end
  end
  for id, name in pairs(names) do
    local tail = id < 0 and name:match(" %- (.+)$") or not name:find(": ", 1, true) and name or ""
    for w in tail:gmatch(id < 0 and "%a+" or "%f[%w]%l+") do things[w:lower()] = nil end
  end
  IN.things, IN.scrolls = things, scrolls
  return things, scrolls
end
--- What it is called: the client's word (your language), else the list's.
--- WHAT THINGS ARE MADE OF, the other way round (30 Dec 2026, Arn: "how do you farm lich index finger"): { [id] = { id, name, into = { made item, ... } } }. The list's own names, the client is not
--- asked for five hundred things at once. Made once, when somebody asks.
function IN.Stuff()
  if IN.stuff then return IN.stuff end
  local made, names = IN.All()
  if not next(made) then return {} end
  local out = {}
  for id, line in pairs(made) do
    for x in (line:match("^%d+%a (.+)$") or ""):gmatch("(%d+)x%d+") do
      x = tonumber(x)
      if names[x] then
        out[x] = out[x] or { id = x, name = names[x], into = {} }
        local l = out[x].into
        if l[#l] ~= id then l[#l + 1] = id end
      end
    end
  end
  for _, x in pairs(out) do table.sort(x.into, function(a, b) return (names[a] or "") < (names[b] or "") end) end
  IN.stuff = out
  return out
end
function IN.Name(id)
  local n = id > 0 and ask(C_Item and C_Item.GetItemNameByID, id)
  if type(n) == "string" and n ~= "" then return n end
  local _, names = IN.All()
  local crate = NS.RecipesData and NS.RecipesData.CRATE_NAMES[id]
  return names[id] or crate and "Waylaid Crate: " .. crate or NS.Flipper.Name(id)
end
--- LEARNED BY WATCHING (same day, "i want it to learn that on its own"): what somebody takes for a thing - a quest's things, a vendor who wants things - is kept the moment you see it.
--- { [item] = { who, where, quest = true | nil, parts = { { id, n } } } }, one book for all your characters.
IN.SWAPS = 300
function IN.Swaps()
  local db = NS.DB()
  if not db then return {} end
  if type(db.swaps) ~= "table" then db.swaps = {} end
  return db.swaps
end
local function linked(link) return type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil end
function IN.Keep(item, parts, quest)
  local book, n = IN.Swaps(), 0
  if not item or #parts == 0 or NS.Flipper.TURNIN[item] then return false end
  if not book[item] then for _ in pairs(book) do n = n + 1 end if n >= IN.SWAPS then return false end end
  for _, p in ipairs(parts) do if p[1] == item then return false end end
  local who, where = ask(G("UnitName"), "npc"), ask(G("GetRealZoneText"))
  book[item] = { who = type(who) == "string" and who or nil, where = type(where) == "string" and where ~= "" and where or nil, quest = quest, parts = parts }
  IN.goods = nil
  return true
end
--- The quest window: first what it takes, then (all of it there) what it gives. Only a quest that gives ONE thing says what that thing costs.
function IN.QuestTakes()
  local quest, parts = num(ask(G("GetQuestID"))), {}
  IN.takes = nil
  for i = 1, num(ask(G("GetNumQuestItems"))) or 0 do
    local id = linked(ask(G("GetQuestItemLink"), "required", i))
    local _, _, n = ask(G("GetQuestItemInfo"), "required", i)
    if not id then return end
    parts[i] = { id, math.max(1, num(n) or 1) }
  end
  if quest and #parts > 0 then IN.takes = { quest = quest, parts = parts } end
end
function IN.QuestGives()
  local t = IN.takes
  if not t or t.quest ~= num(ask(G("GetQuestID"))) then return false end
  if (num(ask(G("GetNumQuestRewards"))) or 0) ~= 1 or (num(ask(G("GetNumQuestChoices"))) or 0) ~= 0 then return false end
  return IN.Keep(linked(ask(G("GetQuestItemLink"), "reward", 1)), t.parts, true)
end
function IN.VendorTakes()
  for i = 1, math.min(200, num(ask(G("GetMerchantNumItems"))) or 0) do
    local costs, parts = num(ask(G("GetMerchantItemCostInfo"), i)) or 0, {}
    for k = 1, costs do
      local _, n, link = ask(G("GetMerchantItemCostItem"), i, k)
      local id = linked(link)
      if id and num(n) then parts[#parts + 1] = { id, n } end
    end
    if costs > 0 and #parts == costs then IN.Keep(linked(ask(G("GetMerchantItemLink"), i)), parts) end
  end
end
IN.watch = CreateFrame("Frame")
IN.SEES = { QUEST_PROGRESS = "QuestTakes", QUEST_COMPLETE = "QuestGives", MERCHANT_SHOW = "VendorTakes" }
IN.watch:SetScript("OnEvent", function(_, ev) if NS.DB() then IN[IN.SEES[ev]]() end end)
for ev in pairs(IN.SEES) do pcall(IN.watch.RegisterEvent, IN.watch, ev) end

--- Does it bind when you pick it up? Then the maker brings it, never the customer (30 Dec 2026, Arn: "we dont ever use bind on pick up items i supply that like the blood of hero").
function IN.Bound(id)
  if not IN.binds then
    IN.binds = {}
    for i in ((NS.PartsData or {}).bound or ""):gmatch("%d+") do IN.binds[tonumber(i)] = true end
  end
  return IN.binds[id] or nil
end
--- WHAT GOES INTO ONE (26 Dec 2026, Arn asked the Shell "mats for rapidity" and it did not know): { item, name, why = "turned in" | "made" | "swapped", who, where, prof, makes, mine,
--- parts = { { id, name, n, have, bound (true: it binds on pickup, nobody can hand it to you), price (one, today), vendor (that price is a vendor's), pct (TSM: the cheapest one against its usual price, 100 = usual), paid (what yours cost), farm } }, cost, buy }. cost = one of it, buy = what is still to be bought
--- for it; nil = a part has no price. mine = one of your characters can make it, or it was seen by you. Yours first, then the game's own list.
function IN.Parts(item)
  local F, out, list = NS.Flipper, nil, nil
  if not F or type(item) ~= "number" then return nil end
  local t, m, s = F.TURNIN[item], F.MAKE[item], IN.Swaps()[item]
  if t then
    out, list = { why = "turned in", who = F.TURN_WHO, where = F.TURN_WHERE, mine = true }, t.parts
  else
    for _, r in ipairs(IN.Recipes()) do if r.item == item and #r.parts > 0 then out, list = { why = "made", prof = r.prof, makes = r.n, mine = true }, r.parts break end end
    if not out and m then out, list = { why = "made", prof = m.prof, makes = 1 }, m.parts end
    if not out and type(s) == "table" and type(s.parts) == "table" then out, list = { why = s.quest and "turned in" or "swapped", who = s.who, where = s.where, mine = true }, s.parts end
    if not out then
      local line = IN.All()[item]
      if line then
        local n, prof, rest = line:match("^(%d+)(%a) (.+)$")
        out, list = { why = "made", prof = NS.PartsData.prof[prof], makes = tonumber(n) }, {}
        for id, c in rest:gmatch("(%d+)x(%d+)") do list[#list + 1] = { tonumber(id), tonumber(c) } end
      end
    end
  end
  if not out then return nil end
  out.item, out.name, out.parts, out.cost, out.buy = item, IN.Name(item), {}, 0, 0
  for i, p in ipairs(list) do
    local id, n = p[1], p[2]
    local have, farm = F.Stock(id), t and t.farm == id or nil
    local price, paid, vendor = nil, nil, nil
    if not farm then
      price, paid = F.BuyPrice(id), have > 0 and F.Paid(id) or nil
      local shop = F.TSM("VendorBuy", id)                    -- (a vial comes from a vendor, not from the auction house)
      if shop and (not price or shop <= price) then price, vendor = shop, true end
      local get = math.max(0, n - have)
      local own = paid or price
      if get > 0 and not price then out.buy = nil end
      if get > 0 and not price or get < n and not own then out.cost = nil end
      if out.buy then out.buy = out.buy + get * (price or 0) end
      if out.cost then out.cost = out.cost + get * (price or 0) + (n - get) * (own or 0) end
    end
    out.parts[i] = { id = id, name = IN.Name(id), n = n, have = have, bound = IN.Bound(id), price = price, vendor = vendor, pct = not farm and not vendor and F.Percent(id) or nil, paid = paid, farm = farm }
  end
  return out
end
--- Everything it knows the parts of: { { id, name, mine } }, each once. The same table until something new is known: only read it.
function IN.Goods()
  if IN.goods then return IN.goods end
  local out, F, seen = {}, NS.Flipper, {}
  if not F then return out end
  local function put(id, mine) if type(id) == "number" and not seen[id] then seen[id] = true out[#out + 1] = { id = id, name = IN.Name(id), mine = mine } end end
  for id in pairs(F.TURNIN) do put(id, true) end
  for id in pairs(F.MAKE) do put(id, true) end
  for id in pairs(IN.Swaps()) do put(id, true) end
  for _, r in ipairs(IN.Recipes()) do if #r.parts > 0 then put(r.item, true) end end
  local made, names = IN.All()                                -- (the list's own names: asking the client for 2200 things at once would ask the server)
  for id in pairs(made) do if not seen[id] then out[#out + 1] = { id = id, name = names[id] } end end
  table.sort(out, function(a, b) return a.id < b.id end)
  IN.goods = out
  return out
end
--- EVERYTHING SOMEBODY CAN MAKE, to pick from (27 Dec 2026, Arn: "ask shell enchant and it'll start to auto fill the enchants" - "can do all professions too"): { { id, name, prof, asks (heard in
--- your chat), want }, ... }, what people ask for most first, then by name. The same table for a minute: only read it.
IN.CRAFTS = 60
function IN.Crafts()
  local t = num(ask(G("GetTime"))) or 0
  if IN.crafts and t - IN.craftsAt < IN.CRAFTS and t >= IN.craftsAt then return IN.crafts end
  local out, made, names = {}, IN.All()
  local Rc, D = NS.Recipes, NS.PartsData
  for id, line in pairs(made) do
    local want, asks = 0, 0
    if Rc then want, asks = Rc.Want(IN.Teaches(id) or 0) end
    out[#out + 1] = { id = id, name = names[id], prof = D.prof[line:match("^%d+(%a)")], want = want, asks = asks }
  end
  table.sort(out, function(a, b) if a.want ~= b.want then return a.want > b.want end if a.name ~= b.name then return a.name < b.name end return a.id < b.id end)
  IN.crafts, IN.craftsAt = out, t
  return out
end
local function lessons()
  if IN.learn then return end
  IN.learn, IN.madeBy = {}, {}
  for made, rest in ((NS.PartsData or {}).learn or ""):gmatch("(%-?%d+) ([^\n]+)") do
    made = tonumber(made)
    IN.learn[made], IN.madeBy[tonumber(rest:match("^%d+"))] = rest, made
  end
end
--- What a recipe makes: an item, an enchant as minus its spell; nil = not on the game's list.
function IN.Makes(spell) lessons() return IN.madeBy[spell] or IN.All()[-spell] and -spell or nil end
--- The profession that makes it, by name.
function IN.ProfOf(id) local l = IN.All()[id] return l and NS.PartsData.prof[l:match("^%d+(%a)")] or nil end
--- The spell that makes it, and the scrolls that teach that spell ({} = none does).
function IN.Teaches(id)
  lessons()
  local l = IN.learn[id]
  if not l then return nil, {} end
  local spell, scrolls = tonumber(l:match("^%d+")), {}
  for s in l:gmatch(" (%d+)") do scrolls[#scrolls + 1] = tonumber(s) end
  return spell, scrolls
end
--- The link anybody can click: the client's own for that recipe, else the enchant's, written as the client writes it.
function IN.CraftLink(id, spell, name)
  if id > 0 then
    local _, link = ask(C_Item and C_Item.GetItemInfo, id)
    if type(link) == "string" then return link end           -- (not read by the client yet: the recipe's own link, seen live for every profession 27 Dec)
  end
  local T, S = C_TradeSkillUI, C_Spell
  for _, l in ipairs({ ask(T and T.GetRecipeLink, spell) or false, ask(S and S.GetSpellTradeSkillLink, spell) or false }) do if type(l) == "string" and l:find("|Henchant:", 1, true) then return l end end
  return id < 0 and ("|cffffd000|Henchant:%d|h[%s]|h|r"):format(spell, name) or nil
end
--- Your professions as the client lists them: { [skill line] = your skill }.
IN.LINE = { Blacksmithing = 164, Leatherworking = 165, Alchemy = 171, Cooking = 185, Mining = 186, Tailoring = 197, Engineering = 202, Enchanting = 333, ["First Aid"] = 129 }
function IN.Skill(prof)
  for _, i in pairs({ ask(G("GetProfessions")) }) do
    local _, _, rank, _, _, _, line = ask(G("GetProfessionInfo"), i)
    if line and line == IN.LINE[prof] then return rank or 0 end
  end
end
--- YOUR SHOP (27 Dec 2026; every profession of yours since 29 Dec, Arn: "your two professions"): { prof, line, skill, link, read, made = { { id, spell, name, short, rank, want }, ... } }, what people ask
--- for most first. link = the client's own, read = when its window was read: both nil until it was open once. nil = not your profession.
function IN.Trade(prof)
  local Rc, S, line = NS.Recipes, NS.Shop, IN.LINE[prof]
  local skill = line and IN.Skill(prof)
  if not (Rc and S and skill) then return nil end
  local all = (NS.DB().tradelinks or {})[ask(G("UnitGUID"), "player") or ""]
  local page = (IN.Book() or {})[line]
  page = type(page) == "table" and type(page.list) == "table" and page or nil
  local whole = page and type(page.known) == "table"
  local out = { prof = prof, line = line, skill = skill, link = type(all) == "table" and all[line] or nil, read = whole and page.at or nil, made = {} }
  local seen, shout = {}, {}
  if prof == "Enchanting" then for i, spell in ipairs(S.SHOUT) do shout[spell] = i end end
  local function put(spell)
    local l = page and page.list[spell]
    local id = type(l) == "table" and l[1] or IN.Makes(spell)
    if not id or seen[id] then return end
    seen[id] = true
    local name = IN.Name(id)
    out.made[#out.made + 1] = { id = id, spell = spell, name = name, short = id < 0 and S.Short(spell) or name, rank = shout[spell] or 99, want = (Rc.Want(spell)) or 0 }
  end
  for spell in pairs(whole and page.known or Rc.P[line] and Rc.Me(line).known or {}) do put(spell) end      -- (its page is from before it kept enchants, or there is none: what the Recipes app read)
  for spell in pairs(page and page.list or {}) do put(spell) end
  table.sort(out.made, function(a, b) if a.rank ~= b.rank then return a.rank < b.rank end if a.want ~= b.want then return a.want > b.want end return a.id > b.id end)
  return out
end
--- Which professions you have, the two big ones first: { { prof, line, skill, main, link, read }, ... }.
function IN.Trades()
  local out, name = {}, {}
  for prof, line in pairs(IN.LINE) do name[line] = prof end
  local list = { ask(G("GetProfessions")) }
  local all = ((NS.DB() or {}).tradelinks or {})[ask(G("UnitGUID"), "player") or ""]
  for i = 1, 7 do
    if list[i] then
      local _, _, rank, _, _, _, line = ask(G("GetProfessionInfo"), list[i])
      local prof = line and name[line]
      if prof then
        local page = (IN.Book() or {})[line]
        out[#out + 1] = { prof = prof, line = line, skill = rank or 0, main = i <= 2 or nil, link = type(all) == "table" and all[line] or nil, read = type(page) == "table" and type(page.known) == "table" and page.at or nil }
      end
    end
  end
  return out
end
--- The towns a line names, as it wrote them: { { name, word }, ... }. The Jobs' own words. "if" and "darn" are English too: only in capitals, or behind "in", "at", "to", "from".
local ENGLISH = { ["if"] = true, darn = true }
function IN.Places(text)
  local V, out = NS.JobsWords, {}
  if not V or type(text) ~= "string" then return out end
  local t = text:gsub("%b[]", function(s) return (" "):rep(#s) end)                -- (the name of a thing is no place)
  local l = t:lower()
  for _, p in ipairs(V.places) do
    if p.kind == "zone" then
      local a, b
      for _, w in ipairs(p.words) do
        local at = 1
        while at do
          local i, j = l:find("%f[%w]" .. w:gsub("%p", "%%%0") .. "%f[%W]", at)
          if i and (not ENGLISH[w] or t:sub(i, j) == w:upper() or l:sub(1, i - 1):find("%f[%a]%a%a?%a?%a?%s+$") and ({ ["in"] = 1, at = 1, to = 1, from = 1 })[l:sub(1, i - 1):match("(%a+)%s+$")]) then
            if not a or j - i > b - a then a, b = i, j end
            break
          end
          at = j and j + 1
        end
      end
      if a then out[#out + 1] = { name = p.name, word = text:sub(a, b) } end
    end
  end
  return out
end
--- Which enchants a line of chat asks for: { { id, short, known, guess }, ... }; {} = none, or it sells. `toMe` = whispered to you. guess = its words point there, but it may name some other thing.
function IN.Asks(text, toMe)
  local Rc, S, out = NS.Recipes, NS.Shop, {}
  if not (Rc and S) or type(text) ~= "string" then return out end
  local function put(list, guess) for _, spell in ipairs(list) do out[#out + 1] = { id = -spell, short = S.Short(spell), gives = S.Gives(spell), known = Rc.Knows(spell) and true or false, guess = guess } end end
  local sure, maybe
  if toMe then sure, maybe = S.Order4Me(text) else sure, maybe = S.Reads(text, false) end
  put(sure) put(maybe or {}, true)
  return out
end
--- DO YOU REALLY KNOW IT (30 Dec 2026, Arn: "need for the box to turn green if it has verified that i have the recipe, this should be double checked"). Two answers that do not lean on each other:
--- { list = it stands on the page read out of your own window, game = what the client says this very moment (nil = it says nothing) }. Only both together are a yes.
function IN.Checked(spell)
  spell = num(spell)
  if not spell then return nil end
  local Rc, out, whole = NS.Recipes, { list = false }, {}
  for line, p in pairs(IN.Book() or {}) do
    if type(p) == "table" then
      whole[line] = type(p.known) == "table"
      local on = whole[line] and p.known or type(p.list) == "table" and p.list or {}
      if on[spell] then out.list = true end
    end
  end
  local line = Rc and Rc.ProfOf(spell)
  if line and not whole[line] and Rc.Me(line).known[spell] then out.list = true end      -- (its page is from before it kept enchants: what the Recipes app read)
  local T, a, b = C_TradeSkillUI, ask(G("IsPlayerSpell"), spell), nil
  if a ~= true and type(T) == "table" and not (ask(T.IsTradeSkillLinked) or ask(T.IsTradeSkillGuild) or ask(T.IsTradeSkillGuildMember)) then      -- (somebody else's window open: that would be THEIR recipe)
    local info = ask(T.GetRecipeInfo, spell)
    if type(info) == "table" then b = plain(info.learned) end
  end
  if a == true or b == true then out.game = true elseif a == false or b == false then out.game = false end
  return out
end
--- HOW TO GET IT (the same day: "if I don't have it learned what to buy to get it"): { id, name, prof, spell, link, skill (yours in that profession, nil = you have it not), known, other (true: one of your
--- other characters makes it), scrolls = { { id, name, price, bound } } (what teaches it; none and no `how` = no scroll does), how (favor, ah, rep, vendor, quest, drop, later, closed), where, asks, favor, have, need
--- (a standing), at (yours), rep (still to go), crate = { n, id, name, fill, fillName, each, favor, cost (all of them) } }.
function IN.Learn(id)
  local line = type(id) == "number" and IN.All()[id]
  local spell, scrolls = IN.Teaches(id)
  if not (line and spell) then return nil end
  local Rc, F = NS.Recipes, NS.Flipper
  local out = { id = id, name = IN.Name(id), prof = NS.PartsData.prof[line:match("^%d+(%a)")], spell = spell, scrolls = {} }
  out.link, out.skill = IN.CraftLink(id, spell, out.name), IN.Skill(out.prof)
  out.known = ask(G("IsPlayerSpell"), spell) == true or (Rc and Rc.ProfOf(spell) and Rc.Knows(spell)) or nil
  local me = IN.Book()
  for _, book in pairs(NS.DB().craftbook or {}) do
    for _, p in pairs(type(book) == "table" and book or {}) do
      if type(p) == "table" and type(p.list) == "table" and (p.list[spell] or type(p.known) == "table" and p.known[spell]) then if book == me then out.known = true else out.other = true end end
    end
  end
  local mine = ask(G("UnitGUID"), "player")             -- (a page from before it kept enchants: the Recipes app knows)
  for who, c in pairs(Rc and Rc.DB().chars or {}) do
    local p = type(c) == "table" and who ~= mine and (out.prof == "Enchanting" and c or type(c.more) == "table" and c.more[IN.LINE[out.prof]]) or nil
    if p and type(p.known) == "table" and p.known[spell] then out.other = true end
  end
  for i, s in ipairs(scrolls) do
    local bind = plain((select(15, pcall(C_Item and C_Item.GetItemInfo or error, s))))
    out.scrolls[i] = { id = s, name = IN.Name(s), price = bind ~= 1 and F and F.BuyPrice(s) or nil, bound = bind == 1 or nil }
  end
  local r = Rc and Rc.ByID()[spell]
  if not Rc then return out end
  local _, asks = Rc.Want(spell)
  out.asks = asks
  if not r then return out end
  out.how, out.where = r[3], r[7]
  local closed = Rc.Closed(r[8], Rc.Spec())
  if closed and out.how ~= "later" then out.how, out.where = "closed", closed end
  if out.how == "favor" then
    local at = Rc.Standing()
    out.favor, out.have, out.where = Rc.DB().cost[r[2]] or r[4], Rc.Favor() or 0, Rc.P[Rc.ProfOf(spell)].vendor
    out.rep = Rc.RepTo(r[5])
    if out.rep > 0 then out.need, out.at = Rc.StandName(r[5]), at and Rc.StandName(at) or nil end
    local short, c = out.favor - out.have, Rc.Crate()
    if short > 0 and c then
      local n = math.ceil(short / c.favor)
      out.crate = { n = n, id = c.id, name = IN.Name(c.id), fill = c.fill[1], fillName = IN.Name(c.fill[1]), each = c.fill[2], favor = c.favor, cost = c.cost * n }
    end
  end
  return out
end
--- Look things up at the auction house: { id, ... } (AHSearch.lua: TSM's window, the game's, or shut). Answers ok, how, how many were looked for. Buys nothing.
function IN.Seek(ids)
  local list = {}
  for _, id in ipairs(type(ids) == "table" and ids or { ids }) do if type(id) == "number" and id > 0 then list[#list + 1] = { id = id, words = IN.Name(id), exact = true } end end
  return NS.AH.Search(list)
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
  for bag = 0, 5 do                                       -- (5 = the reagent bag)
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
