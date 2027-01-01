--[[
  BiSTools / Tools / MatchCards.lua - THE CARDS AFTER A BATTLEGROUND (NS.MatchCards = MC, 30 Dec 2026).

  Arn: "after a battle ground top 3 each side and and then mvp a little bigger than the rest" - "our thing tghat maekes it different its gonna be
  like the slot machine" - "the way it rolls in but also fake emotes and fake votes" - "real votes if other people have the addon?". Sketch:
  https://claude.ai/artifact/9L2GGaBBnab8wUPDWgN67D; every pick on it is the default of a switch (MC.PICKS).
  THIS FILE KNOWS (the board, who, the votes), Tools/Apps/MatchCards.lua DRAWS (the phone's BG app, tab MATCH). One source: MC.last.

  THE NUMBERS: the game hides them while a match runs (C_PvP.GetScoreInfo: "SecretInActivePvPMatch") and opens them when it is over. So nothing
  is read before PVP_MATCH_COMPLETE; then the board is asked at MC.TRIES. Still hidden = the board's ORDER by a column (Battleground.lua's way),
  never with the scoreboard open in front of somebody. UNTESTED LIVE.
  THE CROWD IS NEVER A PERSON: no names, always grey, and it never decides anything. The MVP comes from the numbers (MC.Score). A REAL VOTE comes
  from somebody with the addon, over the group's own channel, one each, with their name. No stakes, and nothing is ever said or done in the game
  in anybody's name.
  LEAN: two events; nothing runs in a match. The last match only is kept (db.match), so a /reload keeps it.
]]
local _, NS = ...
local R, B = NS.Registry, NS.BG
local MC = {}
NS.MatchCards = MC

MC.TRIES = { 0.3, 1, 2, 4, 7 }                               -- s after the end: the board is asked again until its numbers are open
MC.OPEN = 180                                                -- s: votes count this long after the end
MC.WAIT = 60                                                 -- s: still in a fight at the end = opened when it is over, no later than this
MC.PILL = 90                                                 -- s in the phone's black pill
MC.MOD = "MVP"

-- What was picked on the sketch stands first; the others stay a choice.
MC.PICKS = {
  open = { { "yes", "By itself" }, { "pill", "I open it" }, { "no", "Never" } },
  spin = { { "long", "MVP last" }, { "all", "Together" }, { "none", "No spin" } },
  emote = { { "yes", "All six" }, { "mvp", "The MVP" }, { "no", "Nobody" } },
  vote = { { "mix", "Both" }, { "real", "Real ones" }, { "crowd", "The crowd" } },
  mvp = { { "one", "One" }, { "two", "One a side" } },
  how = { { "jobs", "A job each" }, { "score", "Best three" } },
}
function MC.DB() return R:DBFor(R:Get("bg")) end
function MC.Get(key)
  local v = MC.DB()["card" .. key]
  for _, o in ipairs(MC.PICKS[key]) do if o[1] == v then return v end end
  return MC.PICKS[key][1][1]
end
function MC.Set(key, v)
  MC.DB()["card" .. key] = v ~= MC.PICKS[key][1][1] and v or nil
  if MC.last and (key == "how" or key == "mvp") then MC.Deal(MC.last) end
end

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function G(n) return rawget(_G, n) end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a = pcall(fn, ...)
  if ok then return plain(a) end
end
local function field(t, k) local ok, v = pcall(function() return t[k] end) if ok then return plain(v) end end
local function num(v) return type(v) == "number" and v or nil end
local function now() return num(ask(G("GetTime"))) or 0 end
local function after(s, fn) if C_Timer and C_Timer.After then C_Timer.After(s, fn) end end
local function dirty() local D = G("BiSTheme") and BiSTheme.Deck if D and D.Dirty then D.Dirty() end end

-- THE BOARD ---------------------------------------------------------------------------------------------------------------------------------
local RACE = { Undead = "Scourge" }
--- "NightElf3" from the board's own words (the GUID knows it better, once it is open).
local function looks(info, guid)
  local l = guid and NS.Faces and NS.Faces.Look(guid)
  if l then return l end
  local race, sex = field(info, "raceName"), num(field(info, "gender"))
  if type(race) ~= "string" then return nil end
  race = RACE[race] or race:gsub("%s+", "")
  if sex and sex < 2 then sex = sex + 2 end
  if NS.Faces and NS.Faces.BODY[race] and (sex == 2 or sex == 3) then return race .. sex end
end
--- What a match is won by, off its own columns (bases, flags, towers): how much, and the column worth saying.
local function goals(info)
  local list = field(info, "stats")
  if type(list) ~= "table" then return 0 end
  local all, best, word = 0, 0, nil
  for _, s in ipairs(list) do
    local v, name = num(field(s, "pvpStatValue")), field(s, "name")
    if v and v > 0 then
      local worth = v * (type(name) == "string" and name:lower():find("captur", 1, true) and 3 or 1)      -- (a flag brought home is more than one returned)
      all = all + worth
      if worth > best and type(name) == "string" then best, word = worth, { v, name } end
    end
  end
  return all, word
end
--- { row, ... }, and how many rows still hide their numbers.
function MC.Board()
  local ask1, n = C_PvP and C_PvP.GetScoreInfo, num(ask(G("GetNumBattlefieldScores"))) or 0
  local out, shut = {}, 0
  if not ask1 then return out, 0 end
  local side = ask(G("UnitFactionGroup"), "player")
  local mine = side == "Horde" and 0 or side == "Alliance" and 1 or nil
  for i = 1, n do
    local ok, info = pcall(ask1, i)
    if ok and type(info) == "table" then
      local name, team = field(info, "name"), num(field(info, "faction"))
      if type(name) == "string" and name ~= "" and team and mine then
        local kills, heal = num(field(info, "killingBlows")), num(field(info, "healingDone"))
        if not kills or not heal then shut = shut + 1 end
        local guid = field(info, "guid")
        guid = type(guid) == "string" and guid or nil
        local goal, word = goals(info)
        out[#out + 1] = { name = name:match("^([^%-]+)") or name, us = team == mine, class = field(info, "classToken"), guid = guid, look = looks(info, guid),
          kills = kills or 0, heal = heal or 0, dmg = num(field(info, "damageDone")) or 0, deaths = num(field(info, "deaths")) or 0, goal = goal, goalWord = word }
      end
    end
  end
  return out, shut
end
--- The numbers stay shut: the board sorted by a column tells who leads it, not by how much. Never under somebody's eyes.
function MC.ByOrder(rows)
  local sort = G("SortBattlefieldScoreData")
  if not sort or (B and B.Board and B.Board()) then return false end
  local by = {}
  for _, r in ipairs(rows) do by[r.name] = r end
  pcall(sort, "name")                                        -- (the same column twice would turn it round)
  for _, c in ipairs({ { "kills", "kills" }, { "healing", "heal" }, { "damage", "dmg" } }) do
    if pcall(sort, c[1]) then
      local n = num(ask(G("GetNumBattlefieldScores"))) or 0
      for i = 1, n do
        local ok, info = pcall(C_PvP.GetScoreInfo, i)
        local name = ok and type(info) == "table" and field(info, "name")
        local r = type(name) == "string" and by[name:match("^([^%-]+)") or name]
        if r and (c[2] ~= "heal" or B.HEAL_CLASSES[r.class or ""]) then r[c[2]] = n + 1 - i end
      end
    end
  end
  return true
end

-- WHO -----------------------------------------------------------------------------------------------------------------------------------------
local function short(n)
  if n >= 999500 then return ("%.1fm"):format(n / 1000000) end
  return n >= 10000 and math.floor(n / 1000 + 0.5) .. "k" or n >= 1000 and ("%.1fk"):format(n / 1000) or tostring(math.floor(n + 0.5))
end
local function some(n, word) return short(n) .. " " .. word .. (n == 1 and "" or "s") end
--- The board's own column ("Bases Assaulted") on a narrow card: its first word, one or many ("4 bases"). All of it is under the mouse.
local function goalSay(r, long)
  local w = r.goalWord
  if not w then return "at the goals" end
  local word = w[2]:lower()
  if long then return w[1] .. " " .. word end
  word = (word:match("^(%S+)") or word):gsub("s$", "")
  return some(w[1], word)
end
local SAY = {
  kills = function(r) return some(r.kills, "kill") end,
  heal = function(r) return short(r.heal) .. " healed" end,
  dmg = function(r) return short(r.dmg) .. " damage" end,
  goal = goalSay,
}
local BEST = { kills = "Best killer", heal = "Best healer", goal = "Did the most for the win", dmg = "Most damage" }
--- What somebody did, against the best of the whole match (1 = the best at it). Kills and damage go together: half each, so a killer is
--- not counted twice against a healer. Dying costs a little.
function MC.Score(r, top)
  local function part(k, w) return top[k] > 0 and r[k] / top[k] * w or 0 end
  return part("kills", 0.6) + part("heal", 1.2) + part("goal", 0.9) + part("dmg", 0.6) - r.deaths / math.max(1, top.deaths) * 0.25
end
local function lead(list, key, had)
  local best
  for _, r in ipairs(list) do if not had[r.name] and r[key] > 0 and (not best or r[key] > best[key] or r[key] == best[key] and r.score > best.score) then best = r end end
  return best
end
--- m.cards = up to three of yours, then up to three of theirs; the MVP(s) wear `best`, with a plain `why`.
function MC.Deal(m)
  local top = { kills = 0, heal = 0, goal = 0, dmg = 0, deaths = 0 }
  for _, r in ipairs(m.rows) do for k, v in pairs(top) do if r[k] > v then top[k] = r[k] end end end
  for _, r in ipairs(m.rows) do r.score = MC.Score(r, top) end
  local cards = {}
  for _, us in ipairs({ true, false }) do
    local list, had, mine = {}, {}, {}
    for _, r in ipairs(m.rows) do if r.us == us then list[#list + 1] = r end end
    local function take(r, job) if r and #mine < 3 then had[r.name] = true mine[#mine + 1] = { name = r.name, class = r.class, guid = r.guid, look = r.look, us = us, job = job, score = r.score, row = r } end end
    if MC.Get("how") == "score" then
      table.sort(list, function(a, b) if a.score ~= b.score then return a.score > b.score end return a.name < b.name end)
      for i = 1, math.min(3, #list) do
        local r, job, most = list[i], "kills", -1
        for _, k in ipairs({ "kills", "heal", "goal", "dmg" }) do local v = top[k] > 0 and r[k] / top[k] or 0 if v > most then job, most = k, v end end
        take(r, job)
      end
    else                                                     -- (a job each, nobody twice; no goals in this match = the most damage)
      for _, k in ipairs({ "heal", "goal", "kills", "dmg", "heal" }) do take(lead(list, k, had), k) end
      local at = { kills = 1, goal = 2, dmg = 2, heal = 3 }
      table.sort(mine, function(a, b) if at[a.job] ~= at[b.job] then return at[a.job] < at[b.job] end return a.score > b.score end)
    end
    for _, c in ipairs(mine) do cards[#cards + 1] = c end
  end
  local function crown(from)
    local best
    for _, c in ipairs(cards) do
      local worth = c.score + ((m.won == c.us) and 0.0001 or 0)      -- (dead even = the side that won)
      if (from == nil or c.us == from) and (not best or worth > best.worth) then best, c.worth = c, worth end
    end
    if best then best.best = true end
  end
  for _, c in ipairs(cards) do
    c.said = m.order and BEST[c.job] or SAY[c.job](c.row)
    local r, k = c.row, c.job
    c.why = r[k] >= top[k] and ((k == "heal" and "Most healing" or k == "goal" and "Did the most for the win" or BEST[k]) .. " of all " .. #m.rows) or BEST[k] .. (c.us and " on your side" or " on their side")
    if k == "goal" and r.goalWord and not m.order then c.full = goalSay(r, true) end
    c.row = nil
  end
  if MC.Get("mvp") == "two" then crown(true) crown(false) else crown(nil) end
  for _, c in ipairs(cards) do c.worth = nil end
  m.cards = cards
  return cards
end
function MC.Card(name) for _, c in ipairs(MC.last and MC.last.cards or {}) do if c.name == name then return c end end end

-- A BODY FOR SOMEBODY WHO IS NOT IN SIGHT: a class's own trainers (so a mage wears a robe), by race and sex; else the race's plain body, else nil
-- (the class's sign). Read off Forever's creatures.
MC.BODY = {
  DRUID = { Tauren2 = 2106, Tauren3 = 2115 },
  HUNTER = { Orc2 = 4372, Tauren2 = 2087, Troll3 = 1882 },
  MAGE = { Scourge2 = 1600, Scourge3 = 1592, Troll2 = 6060, Troll3 = 4522 },
  PALADIN = { Scourge2 = 129405, Scourge3 = 129943 },
  PRIEST = { Scourge2 = 1579, Troll2 = 4711, Troll3 = 1897 },
  ROGUE = { Human2 = 5146, Orc2 = 1327, Scourge2 = 1580, Scourge3 = 1603, Troll2 = 4360 },
  SHAMAN = { Orc2 = 3746, Orc3 = 1360, Tauren2 = 3816, Tauren3 = 10180, Troll3 = 4231 },
  WARLOCK = { Orc2 = 3745, Orc3 = 1325, Scourge2 = 1581 },
  WARRIOR = { Orc2 = 1374, Scourge2 = 1578, Scourge3 = 2658, Tauren2 = 2096, Troll2 = 4242 },
}
function MC.Display(c)
  local by = MC.BODY[c.class or ""]
  return by and by[c.look or ""] or NS.Faces and NS.Faces.Display(c.look) or nil
end

-- THE END OF A MATCH -------------------------------------------------------------------------------------------------------------------------
--- PVP_MATCH_COMPLETE(winner, seconds).
function MC.Complete(winner, secs)
  if not R:Enabled("bg") or MC.Get("open") == "no" then return false end
  if B and B.InBG and not B.InBG() then return false end      -- (an arena has no three a side)
  winner = num(plain(winner)) or num(ask(C_PvP and C_PvP.GetActiveMatchWinner))
  local team = num(ask(G("GetBattlefieldArenaFaction")))
  local won
  if winner and team and winner <= 1 then won = winner == team end
  local m = { at = now(), secs = num(plain(secs)), won = won, map = ask(G("GetRealZoneText")) or ask(G("GetZoneText")), rows = {}, real = {}, day = time and time() or nil }
  MC.reading, MC.early = m, {}
  for i, s in ipairs(MC.TRIES) do after(s, function() MC.Try(m, i == #MC.TRIES) end) end
  return true
end
function MC.Try(m, lastTry)
  if MC.reading ~= m then return false end                   -- (read already, or another match)
  local rows, shut = MC.Board()
  if #rows == 0 then if lastTry then MC.reading = nil else B.Ask() end return false end
  if shut > 0 then
    if not lastTry then B.Ask() return false end
    if not MC.ByOrder(rows) then MC.reading = nil return false end
    m.order = true
  end
  MC.reading, m.rows = nil, rows
  if #MC.Deal(m) < 2 then return false end
  MC.last, MC.mine, MC.DB().match = m, nil, m
  for who, name in pairs(MC.early or {}) do MC.OnVote(who, name) end
  MC.early = nil
  MC.Ready()
  return true
end
local function fighting() local D = BiSTheme and BiSTheme.Deck return D and D.fight or ask(G("InCombatLockdown")) and true or false end
--- They are dealt: the phone opens on them (never in a fight: then when it is over), or they wait in the black pill.
function MC.Ready()
  local m = MC.last
  MC.Pill()
  dirty()
  if MC.Get("open") ~= "yes" then return false end
  if fighting() then MC.want = m return false end
  return MC.Show()
end
function MC.Calm()
  local m = MC.want
  MC.want = nil
  if m and m == MC.last and now() - m.at <= MC.WAIT then return MC.Show() end
  return false
end
--- The app, on its MATCH tab.
function MC.Show() return NS.DeckPages and NS.DeckPages.OpenMatch and NS.DeckPages.OpenMatch() or false end
function MC.Pill()
  local LV, D, m = NS.Live, BiSTheme and BiSTheme.Deck, MC.last
  if not (D and D.Live and NS.DeckPages and NS.DeckPages.IsOn and NS.DeckPages.IsOn()) or LV == nil then return false end
  D.LiveDone("match")
  after(MC.PILL, function() if MC.last == m then D.LiveDone("match") end end)
  return D.Live{ id = "match", order = 28, app = "BiSTools:tool-bg", look = function()
    local c = MC.Best()
    return c and { word = MC.Short(c.name), sub = "MVP", short = "MVP", ink = "gold" } or nil
  end, open = MC.Show, tip = function() return "Click: the match cards" end }
end
function MC.Best() for _, c in ipairs(MC.last and MC.last.cards or {}) do if c.best then return c end end end
function MC.Short(name) return tostring(name):match("^(%S+)") or tostring(name) end

-- VOTES ---------------------------------------------------------------------------------------------------------------------------------------
function MC.Lib()
  local l = NS.Comm and NS.Comm.Lib and NS.Comm.Lib()
  if l and l.Enabled and l:Enabled() then return l end
end
function MC.VotesOpen() local m = MC.last return m and m.at and MC.Get("vote") ~= "crowd" and now() - m.at >= 0 and now() - m.at < MC.OPEN or false end
--- Your one vote (pressing another card moves it).
function MC.Vote(name)
  if not (MC.VotesOpen() and MC.Card(name)) or MC.mine == name then return false end
  MC.mine = name
  local l = MC.Lib()
  if l and not (MC.last.pretend) then l:Send(MC.MOD, "VOTE", name) end
  dirty()
  return true
end
--- Somebody else's. One each: a second one moves it. A name that is on no card counts for nobody.
function MC.OnVote(who, name)
  who, name = plain(who), plain(name)
  if type(who) ~= "string" or type(name) ~= "string" or not R:Enabled("bg") then return false end
  if MC.reading then MC.early = MC.early or {} MC.early[who] = name return false end      -- (their board opened before yours)
  if not MC.VotesOpen() or MC.last.pretend or not MC.Card(name) then return false end
  local me = ask(G("UnitName"), "player")
  if me and MC.Short(who):gsub("%-.*$", "") == MC.Short(me) then return false end      -- (your own, come back)
  if MC.last.real[who] == name then return false end
  MC.last.real[who] = name
  MC.news = { who = who, name = name, at = now() }
  if MC.OnNews then MC.OnNews() end
  dirty()
  return true
end
--- How many real votes a card has (yours too), and whose.
function MC.Votes(name)
  local who = {}
  for w, n in pairs(MC.last and MC.last.real or {}) do if n == name then who[#who + 1] = MC.Short(w) end end
  table.sort(who)
  if MC.mine == name then table.insert(who, 1, "You") end
  return #who, who
end
function MC.Hook()
  local l = NS.Comm and NS.Comm.Lib and NS.Comm.Lib()
  if MC.hooked or not (l and l.RegisterHandler) then return false end
  l:RegisterHandler(MC.MOD, "VOTE", function(sender, name) MC.OnVote(sender, name) end)
  MC.hooked = true
  return true
end

-- A PRETEND MATCH ("Show me", the studio): made-up people, no vote leaves the computer -----------------------------------------------------------
function MC.Pretend()
  local horde = ask(G("UnitFactionGroup"), "player") == "Horde"
  local function p(name, class, look, us, kills, heal, dmg, deaths, bases, word)
    return { name = name, class = class, look = look, us = us, kills = kills, heal = heal, dmg = dmg, deaths = deaths, goal = bases, goalWord = bases > 0 and { bases, word } or nil }
  end
  local TOOK, HELD = "Bases Assaulted", "Bases Defended"
  local rows = {
    p("Thalgrim", "WARRIOR", "Dwarf2", not horde, 31, 0, 188000, 4, 1, HELD), p("Kestra", "DRUID", "NightElf3", not horde, 2, 3000, 90000, 5, 4, TOOK),
    p("Oswin", "PALADIN", "Human2", not horde, 1, 212000, 21000, 1, 0), p("Osric", "WARRIOR", "Scourge2", horde, 27, 0, 171000, 6, 1, HELD),
    p("Wilma", "MAGE", "Troll3", horde, 9, 0, 120000, 7, 3, TOOK), p("Dorrin", "SHAMAN", "Orc2", horde, 0, 188000, 30000, 3, 0),
  }
  return { at = now(), secs = 1080, won = true, map = "Arathi Basin", rows = rows, real = {}, pretend = true }
end
--- on = the pretend one stands in front of the real one; off = the real one is back.
function MC.ShowMe(on)
  if on then
    if not (MC.last and MC.last.pretend) then MC.kept, MC.keptMine = MC.last, MC.mine end
    MC.last, MC.mine = MC.Pretend(), nil
    MC.Deal(MC.last)
  elseif MC.last and MC.last.pretend then MC.last, MC.mine, MC.kept, MC.keptMine = MC.kept, MC.keptMine, nil, nil end
  dirty()
  return MC.last
end

-- LISTENING -----------------------------------------------------------------------------------------------------------------------------------
MC.ev = CreateFrame("Frame")
MC.ev:SetScript("OnEvent", function(_, e, a, b)
  if e == "PVP_MATCH_COMPLETE" then MC.Complete(a, b)
  elseif e == "PLAYER_REGEN_ENABLED" then MC.Calm()
  elseif e == "PLAYER_LOGIN" then
    MC.Hook()
    local m = MC.DB().match                                  -- (the last one, over a /reload: its votes are closed, the game's clock is another)
    if type(m) == "table" and type(m.cards) == "table" and not MC.last then m.at = nil m.real = type(m.real) == "table" and m.real or {} m.rows = type(m.rows) == "table" and m.rows or {} MC.last = m end
  end
end)
-- (the fight's end too, from the start: the cards come out of a timer, and a sign-up from there is "blocked" with the gamepad's screen on)
for _, e in ipairs({ "PLAYER_LOGIN", "PVP_MATCH_COMPLETE", "PLAYER_REGEN_ENABLED" }) do pcall(MC.ev.RegisterEvent, MC.ev, e) end
