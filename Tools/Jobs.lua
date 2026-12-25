-- BiSTools / Tools / Jobs.lua - the `jobs` tool (NS.Jobs, 23 Dec 2026): GUILD CHAT RINGS YOUR PHONE.
--
-- Arn, 23 Dec: "can someone say lfm scholo need heals and dps, can the tool read the guild chat see that we are a healer and get like a
-- real phone notification like someone getting a doordash pick up idk or an uber ride" - "yes build it, guild chat only" - "eventually we
-- do it for the enchant shop and the letherwork shop so even if we dont have the shop open itll still notify us with the ability to
-- silence for 5 min 1 hr till we turn on etc" - "so we can api the notifications to anyhting that we fit into".
--
--   a guild line -> J.Read (what is asked: JobsWords.lua's words) -> its source's fit (do I fit?) -> the card (BiSTheme DeckRing.lua)
--   ACCEPT = your own click, and only that whispers. IGNORE, or nobody touches it: the asker hears nothing.
--
-- SOURCES (J.Source, also BiSToolsAPI.JobSource): one per kind of job, each with its switch in the app. Built in: group, bg, craft,
--   service, help. A new one brings key, name, about, fit(job), title / need / say(job), and - if its lines are not J.Read's - its own
--   read(low, raw, who). J.Offer(key, job) rings one that was heard elsewhere (a shop hearing /2 with its window shut).
-- WHEN IN DOUBT, QUIET. Never: your own lines, sellers and offers, loot talk, a line relayed from Discord (its words are hidden from
--   addons), inside a dungeon or a battleground, in a fight (the card itself refuses), a group ask while you are in a group.
-- Every ask it understood is kept with the reason it stayed quiet ("needs TANK"), 30 of them, and 40 lines that opened like an ask and
--   were not understood (words only, no name) - for tuning the words. On this PC, never sent.
-- LEAN: one event, CHAT_MSG_GUILD, only while the tool is on. No ticker.
local _, NS = ...
local R, V = NS.Registry, NS.JobsWords
local J = { sources = {}, order = {}, open = {} }
NS.Jobs = J

J.KIND = "jobs"              -- what one silence covers
J.SECS = 20
J.SAME = 600                 -- s: the same ask by the same player rings once
J.YES = 120                  -- s: a bare "sure" by somebody else takes a one man job
J.KEEP, J.LINES = 30, 40
J.LOW, J.HIGH = 2, 3         -- levels under and over a dungeon's own that still make sense

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function G(n) return rawget(_G, n) end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c, d = pcall(fn, ...)
  if ok then return plain(a), plain(b), plain(c), plain(d) end
end
local function now() return ask(G("GetTime")) or 0 end
local function wall() return tonumber((ask(G("GetServerTime")))) or 0 end
local function deck() local T = G("BiSTheme") return T and T.Deck end
local function dirty() local D = deck() if D and D.Dirty then D.Dirty() end end

function J.DB()
  local tool = R:Get("jobs")
  local db = tool and R:DBFor(tool) or {}
  for _, k in ipairs({ "off", "log", "lines", "role" }) do if type(db[k]) ~= "table" then db[k] = {} end end
  return db
end

---------------------------------------------------------------------------------------------------------------------------------
-- READING A LINE
---------------------------------------------------------------------------------------------------------------------------------
local function has(t, w) return t:find(" " .. w .. " ", 1, true) end
local function anyOf(t, list) for _, w in ipairs(list) do if has(t, w) then return w end end end
--- The line without its colours, its links as their names: raw (lower case) and padded (words with one space between).
local function bare(s) return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn.-:", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", "")) end
local function clean(s)
  local raw = bare(s):gsub("^%s*<.->%s*", ""):lower()        -- (a guild's name in front, in public chat)
  return raw, " " .. raw:gsub("[^%w+']+", " ") .. " "
end
J.Clean = clean

local places, roleWords                                     -- longest word first
local function longest(a, b) if #a.w ~= #b.w then return #a.w > #b.w end return a.w .. a.k < b.w .. b.k end
local function index()
  if places then return end
  places, roleWords = {}, {}
  for _, p in ipairs(V.places) do for _, w in ipairs(p.words) do places[#places + 1] = { w = w, k = p.name, p = p } end end
  for w, r in pairs(V.roles) do roleWords[#roleWords + 1] = { w = w, k = r } end
  table.sort(places, longest) table.sort(roleWords, longest)
end
function J.Place(name) for _, p in ipairs(V.places) do if p.name == name then return p end end end

local function allowed(t, e, at, sure)
  local g = V.guard[e.w]
  if not g then return true end
  if g.rule == "never" then return false end
  if e.p.kind == "zone" and g.rule ~= "beside" then return true end
  local before, after = t:sub(1, at):match("(%S+) $") or "", t:sub(at + #e.w + 1):match("^ (%S+)") or ""
  for _, x in ipairs(g.notBefore or {}) do if after == x then return false end end
  for _, x in ipairs(g.notAfter or {}) do if before == x then return false end end
  if g.rule == "beside" then return anyOf(t, g.beside) ~= nil end
  return sure
end
--- The places of these kinds named in the line, in the order they stand.
local function findPlaces(t, sure, want, level)
  index()
  local out, used = {}, t
  for _, e in ipairs(places) do
    if want[e.p.kind] then
      local at = used:find(" " .. e.w .. " ", 1, true)
      if at and allowed(t, e, at, sure) then
        local p, g = e.p, V.guard[e.w]
        if g and g.split then p = J.Place((level or 60) < g.split and g.low or g.high) or p end      -- (dm: Deadmines or Dire Maul)
        out[#out + 1] = { p = p, at = at, w = e.w }
        used = used:sub(1, at) .. ("#"):rep(#e.w) .. used:sub(at + #e.w + 1)
      end
    end
  end
  table.sort(out, function(a, b) return a.at < b.at end)
  return out
end
--- Which roles it wants, how many of them, and the line without those words ("resto sham" names no shaman by itself).
local function findRoles(t)
  index()
  local r, n = {}, 0
  t = t:gsub(" have .*$", " "):gsub(" got .*$", " ")         -- (what stands behind these is in the group already)
  for _, e in ipairs(roleWords) do
    local at = t:find(" " .. e.w .. " ", 1, true)
    if at then
      if e.k ~= "ANY" and not r[e.k] then r[e.k], n = true, n + 1 end
      t = t:sub(1, at) .. ("#"):rep(#e.w) .. t:sub(at + #e.w + 1)
    end
  end
  return r, n, t
end
local ROLES = { "TANK", "HEALER", "DAMAGER" }

--- A service or craft word that is an ask here (everyday words want more beside them).
local function findService(t)
  local best, word, where
  for w, s in pairs(V.services) do
    local at = t:find(" " .. w .. " ", 1, true)
    if at then
      local ok = true
      if s.need then
        ok = has(t, "lf " .. w) or has(t, "any " .. w) or has(t, "wtb " .. w) or has(t, "need " .. w) or t:find(" lf .* " .. w .. " ") or t:find(" wtb .* " .. w .. " ")
          or ((w == "port" or w == "summon") and (has(t, w .. " to") or has(t, "mage")))
          or ((w == "bag" or w == "bags" or w == "scope") and (has(t, "make") or has(t, "making") or has(t, "craft")))
      elseif s.item then ok = has(t, "lf") or has(t, "craft") or has(t, "make") or has(t, "my mats") end
      if ok and (not where or at < where or (at == where and #w > #word)) then best, word, where = s, w, at end
    end
  end
  return best
end

--- What a line asks for: { kind, place, roles, count, class / prof, level, quest, strong } - or nil, and { roles, count } when it asks
--- without saying where ("need 2 dps for uhhhh"). `level` = the speaker's (dm is two dungeons).
function J.Read(text, level)
  if type(text) ~= "string" or text == "" then return nil end
  local raw, t = clean(text)
  local quest, qlevel = text:match("|Hquest:(%d+):?(%-?%d*)")
  t = t:gsub(" anyone else for ", " anyone for ")
  if #raw > 180 or anyOf(t, V.offering.anywhere) or anyOf(t, V.talk) or anyOf(t, V.later) or anyOf(t, V.noService) then return nil end
  for _, p in ipairs(V.offering.selfPatterns) do             -- ("healer lf ab group": he offers himself)
    local w = t:match(p)
    w = w and w:gsub("^%s+", "")
    if w and (V.roles[w] or V.classes[w] or V.classes[w:match("%S+$") or ""]) then return nil end
  end
  local two = V.roles[t:match("^ (%S+ %S+) ") or ""]         -- ("holy pally, geared ... lf hyjal")
  if two and two ~= "ANY" and has(t, "lf") then return nil end
  for _, p in ipairs(V.offering.ifPatterns) do if t:find(p) then return nil end end
  local strong, count = anyOf(t, V.looking.strong) ~= nil, nil
  for _, p in ipairs(V.looking.strongPatterns) do local n = t:match(p) if n then strong, count = true, count or tonumber(n) end end
  for _, p in ipairs(V.looking.strongWithRole) do local n, w = t:match(p) if n and V.roles[w] then strong, count = true, count or tonumber(n) end end
  if has(t, "need one more") or has(t, "need 1 more") then count = 1 end
  local weak, invite = anyOf(t, V.looking.weak), anyOf(t, V.looking.invite)
  if not (strong or weak or invite) then return nil end
  local soon = has(t, "tonight") and "tonight" or nil
  local hour = raw:match("%d+:%d%d%s?[ap]m") or raw:match("%f[%d]%d%d?%s?[ap]m%f[%A]")
  local at = hour and ((soon and "tonight " or "") .. hour) or soon

  -- a service comes first: "any lock for a summon to scholo" is not a group
  local zones = findPlaces(t, true, { zone = true }, level)
  local svc = not strong and findService(t)
  if svc then
    if raw:find(V.offering.buyPattern) and not has(t, "my mats") then return nil end
    if anyOf(t, V.offering.beforeService) or has(t, "no") or has(t, "trainer") then return nil end
    local to
    for i, z in ipairs(zones) do if t:sub(1, z.at):find(" to $") then to = i break end end
    for i, z in ipairs(zones) do if not to and not t:sub(1, z.at):find(" from $") then to = i end end
    local place = to and zones[to].p.name
    if svc.class == "WARLOCK" and not place then local d = findPlaces(t, true, { dungeon = true, raid = true }, level)[1] place = d and d.p.name end
    return { kind = svc.kind, class = svc.class, prof = svc.prof, place = place, roles = {}, at = at }
  end
  local ql = raw:match(V.help.questPattern)
  if ql or quest then return { kind = "help", roles = {}, count = count, quest = tonumber(quest), level = tonumber(ql) or tonumber(qlevel), title = bare(text):match("%[%[[%d+]+%]%s*([^%[%]]+)%]") or bare(text):match("%[([^%[%]]+)%]") } end
  if anyOf(t, V.help.words) then return { kind = "help", place = zones[1] and zones[1].p.name, roles = {} } end

  local roles, n, rest = findRoles(t)
  local found = findPlaces(t, strong or n > 0 or invite ~= nil, { dungeon = true, raid = true, bg = true }, level)
  local p = found[1]
  for _, f in ipairs(found) do if f.p.name ~= "Battlegrounds" then p = f break end end
  if not p then
    if (n > 0 or count) and not anyOf(t, V.loot) then return nil, { roles = roles, count = count } end
    return nil
  end
  if not strong then
    if not invite and n == 0 or anyOf(t, V.loot) then return nil end
    if n == 0 then for _, w in ipairs(V.offering.selfTail) do if has(t, p.w .. " " .. w) then return nil end end end
  end
  -- "have tank and heals" and no role asked for: the ones not named
  local have = n == 0 and (t:match(" have (.*)$") or t:match(" got (.*)$"))
  if have then
    local r, k = findRoles(" " .. have)
    if k > 0 then for _, x in ipairs(ROLES) do roles[x] = not r[x] or nil end end
  end
  -- classes: the only ones wanted when they stand for the role ("need a mage"), or behind it in brackets ("dps (lock, hunter)")
  local classes
  local list = raw:match("%((.-)%)")
  local inside = list and clean(list) and select(2, clean(list)) or n == 0 and rest or nil
  if inside then for w, c in pairs(V.classes) do if has(inside, w) then classes = classes or {} classes[c] = true end end end
  return { kind = p.p.kind == "bg" and "bg" or "group", place = p.p.name, roles = roles, count = count, classes = classes, at = at }
end

--- The second half of an ask: a line that only names a place (by anybody), or any line of the same speaker with one in it.
local function placeOnly(text, same, level)
  local _, t = clean(text)
  local found = findPlaces(t, true, { dungeon = true, raid = true, bg = true }, level)[1]
  if not found then return nil end
  local n = 0
  for _ in t:gsub(" " .. found.w:gsub("%p", "%%%0") .. " ", " "):gmatch("%S+") do n = n + 1 end
  if n > (same and 6 or V.pair.maxWords) or anyOf(t, V.talk) then return nil end
  return found.p
end

---------------------------------------------------------------------------------------------------------------------------------
-- ME
---------------------------------------------------------------------------------------------------------------------------------
J.ROLE = { Tank = "TANK", Protection = "TANK", Bear = "TANK", Holy = "HEALER", ["Holy / Disc"] = "HEALER", Resto = "HEALER" }      -- (the rest deals damage)
J.WORD = { TANK = "tank", HEALER = "healer", DAMAGER = "damage" }
local DOES = { TANK = "tank", HEALER = "heal", DAMAGER = "dps" }
local function myKey() return ask(G("UnitGUID"), "player") or "me" end
--- What you go as: your pick for this character, else what your talents say.
function J.Role()
  local mine = J.DB().role[myKey()]
  if mine then return mine, "picked" end
  local tok = select(2, ask(G("UnitClass"), "player"))
  local spec = NS.Consumes and NS.Consumes.TalentSpec and NS.Consumes.TalentSpec(tok)
  return J.ROLE[spec or ""] or "DAMAGER", spec and "talents" or "guess"
end
function J.SetRole(r) J.DB().role[myKey()] = r dirty() end
local function myLevel() return tonumber((ask(G("UnitLevel"), "player"))) or 60 end
--- "Shaman here", "Level 34 shaman here"
local function here()
  local name = ask(G("UnitClass"), "player") or "Hi"
  local l = myLevel()
  return l < 60 and ("Level %d %s here"):format(l, name:lower()) or name .. " here"
end
--- My profession, by the game's own list: true / false.
function J.HasProf(name)
  local line = ({ Enchanting = 333, Leatherworking = 165, Blacksmithing = 164, Tailoring = 197, Alchemy = 171, Engineering = 202, Cooking = 185 })[name]
  local P, I = G("GetProfessions"), G("GetProfessionInfo")
  if not (line and P and I) then return false end
  local l = { pcall(P) }
  for i = 2, 8 do
    local v = l[1] and plain(l[i])
    if v then
      local ok, _, _, _, _, _, _, id = pcall(I, v)
      if ok and plain(id) == line then return true end
    end
  end
  return false
end

---------------------------------------------------------------------------------------------------------------------------------
-- SOURCES
---------------------------------------------------------------------------------------------------------------------------------
--- A kind of job. Answers true, or nil and why.
function J.Source(def)
  if type(def) ~= "table" or type(def.key) ~= "string" or type(def.name) ~= "string" then return nil, "key and name" end
  if type(def.say) ~= "function" and type(def.accept) ~= "function" then return nil, "say or accept" end
  if not J.sources[def.key] then J.order[#J.order + 1] = def.key end
  J.sources[def.key] = def
  return true
end
function J.On(key) return J.DB().off[key] ~= true end
function J.Switch(key, on) J.DB().off[key] = not on or nil dirty() end

local function grouped() return ask(G("IsInGroup")) == true end
local function needs(job)
  local l = {}
  for _, r in ipairs(ROLES) do if job.roles[r] then l[#l + 1] = J.WORD[r]:upper() end end
  if #l == 0 then return job.count and ("Needs %d more"):format(job.count) or "Anyone fits" end
  return "Needs: " .. table.concat(l, ", ")
end
--- A fight for a group: the role, the class, the level.
local function fits(job)
  if grouped() then return false, "you are in a group" end
  local role = J.Role()
  if next(job.roles) and not job.roles[role] then return false, needs(job):lower() end
  if job.classes and not job.classes[select(2, ask(G("UnitClass"), "player")) or ""] then return false, "needs another class" end
  local p, l = J.Place(job.place), myLevel()
  local lo, hi = p and (p.min or p.near and p.near - 2), p and (p.max or p.near and p.near + 5)
  if lo and l < lo - J.LOW then return false, "you are too low" end
  if hi and hi < 60 and l > hi + J.HIGH then return false, "you are past it" end
  return true
end
--- What the trip pays, by your own runs there (the Gold app's record): "+15g", "51 min". Nothing on record: nothing said.
function J.Fare(place)
  local p = J.Place(place)
  if not (p and NS.Gold and NS.Gold.Fare) then return nil end
  local kept, secs = NS.Gold.Fare(p.name, p.map)
  if not kept or kept < 100 then return nil end
  return kept >= 10000 and ("+%dg"):format(kept / 10000 + 0.5) or ("+%ds"):format(kept / 100), secs >= 60 and ("%d min"):format(secs / 60 + 0.5) or nil
end
local function fare(job) return J.Fare(job.place) end
local function role() return "You go as: " .. J.WORD[J.Role()]:upper() end

J.Source{ key = "group", name = "Dungeons and raids", about = "They need your role", head = "New trip", fit = fits, need = needs, note = role, pay = fare,
  say = function(job) return ("%s, I can %s %s. Inv me!"):format(here(), DOES[J.Role()], job.place) end }
J.Source{ key = "bg", name = "Battlegrounds", about = "Somebody queues", head = "New battle", need = needs, note = role,
  fit = function(job)
    if ask(G("IsInInstance")) then return false, "you are inside" end
    return fits(job)
  end,
  say = function(job) return ("%s, in for %s. Inv me!"):format(here(), job.place == "Battlegrounds" and "battlegrounds" or job.place) end }
J.Source{ key = "craft", name = "Crafting", about = "A profession of yours", head = "New order",
  fit = function(job)
    if not J.HasProf(job.prof) then return false, "needs " .. job.prof:lower() end
    -- a recipe of ours is named: only when you know it
    local Rc = NS.Recipes
    local id = Rc and (Rc.Reads and job.text and Rc.Reads(job.text, true))
    if id then job.recipe = Rc.Name and Rc.Name(id) or nil if not Rc.Knows(id) then return false, "you do not know that recipe" end end
    return true
  end,
  title = function(job) return job.prof end,
  need = function(job) return job.recipe and "Wants: " .. job.recipe or job.place and "In " .. job.place or "Your profession" end,
  say = function(job) return (job.recipe and "I can do " .. job.recipe or "I'm your " .. (job.prof == "Enchanting" and "enchanter" or job.prof:lower() .. " hand")) .. ". Where are you?" end }
local SERVICE = { MAGE = { "Portal or water", "I'm a mage, I can help. Where are you?" }, WARLOCK = { "Summon", "Warlock here, I can help. Where are you?" },
  ROGUE = { "Locked box", "Rogue here, I can open it. Where are you?" } }
J.Source{ key = "service", name = "Your class", about = "Portals, summons, locked boxes", head = "New customer",
  fit = function(job)
    if select(2, ask(G("UnitClass"), "player")) ~= job.class then return false, "needs a " .. job.class:lower() end
    return true
  end,
  title = function(job) return SERVICE[job.class] and SERVICE[job.class][1] or "Your class" end,
  need = function(job) return job.place and "For: " .. job.place or "They did not say where" end,
  say = function(job) return SERVICE[job.class] and SERVICE[job.class][2] or here() .. ", I can help. Where are you?" end }
J.HELP = 6                   -- levels from the quest's that still make sense
J.Source{ key = "help", name = "Quest help", about = "In your log, or near your level", head = "Help wanted",
  fit = function(job)
    if grouped() then return false, "you are in a group" end
    local Q = G("C_QuestLog")
    if job.quest and Q and ask(Q.IsOnQuest, job.quest) == true then job.mine = true return true end
    if not job.level or job.level <= 0 then return false, "no level said" end
    if math.abs(job.level - myLevel()) > J.HELP then return false, "a level " .. job.level .. " quest" end
    return true
  end,
  title = function(job) return job.title and (job.title:gsub("^%l", string.upper)) or "A quest" end,
  need = function(job) return job.mine and "You have this quest too" or "Level " .. job.level end,
  say = function() return here() .. ", I can help with that quest. Inv me!" end }

---------------------------------------------------------------------------------------------------------------------------------
-- RINGING
---------------------------------------------------------------------------------------------------------------------------------
--- Name and what it came to, newest first.
local function keep(job, state, why)
  local l = J.DB().log
  local e = { t = wall(), who = job.who, title = job.shown or job.place or "?", src = job.src, state = state, why = why, place = job.place, test = job.test }
  table.insert(l, 1, e)
  while #l > J.KEEP do table.remove(l) end
  dirty()
  return e
end
local function closed()
  local C = G("C_ChatInfo")
  return ask(C and C.InChatMessagingLockdown) == true
end
local function whisper(words, to)
  local C = G("C_ChatInfo")
  local fn = C and C.SendChatMessage or G("SendChatMessage")
  return type(fn) == "function" and pcall(fn, words:sub(1, 255), "WHISPER", nil, to) or false
end
local function given(def, k, job, other)
  local v = def[k]
  if type(v) == "function" then local ok, x = pcall(v, job) v = ok and x or nil end
  return type(v) == "string" and v ~= "" and v or other
end
local function pays(def, job)
  if type(def.pay) ~= "function" then return type(def.pay) == "string" and def.pay or nil end
  local ok, a, b = pcall(def.pay, job)
  if ok then return type(a) == "string" and a or nil, type(b) == "string" and b or nil end
end
local function same(a, b) return a:lower() == b:lower() end

--- Ring for a job of this source. true / "waits" = it rings; nil, why = it does not (and that is written down).
function J.Offer(key, job)
  local def, D = J.sources[key], deck()
  if not def then return nil, "no such source" end
  if type(job) ~= "table" or type(job.who) ~= "string" or job.who == "" then return nil, "who asks" end
  job.src, job.roles = key, type(job.roles) == "table" and job.roles or {}
  job.shown = given(def, "title", job, job.title or job.place or def.name)
  if not R:Enabled("jobs") then return nil, "switched off" end
  if not J.On(key) then keep(job, "quiet", def.name .. " is off") return nil, "off" end
  if not job.test then
    if ask(G("IsInInstance")) then keep(job, "quiet", "you were inside") return nil, "inside" end
    if type(def.fit) == "function" then
      local ok, yes, why = pcall(def.fit, job)
      if not ok then if geterrorhandler then pcall(geterrorhandler(), yes) end return nil, "error" end
      if not yes then keep(job, "quiet", why or "not for you") return nil, why end
      job.shown = given(def, "title", job, job.shown)
    end
    for i = #J.open, 1, -1 do
      local o = J.open[i]
      if now() - o.at > J.SAME then table.remove(J.open, i)
      elseif same(o.who, job.who) and o.src == key and o.shown == job.shown then return nil, "again" end
    end
  end
  if not (D and D.Ring) then return nil, "no phone" end
  J.n = (J.n or 0) + 1
  local id = "job" .. J.n
  local entry
  local function put(state, why) if entry then entry.state, entry.why = state, why dirty() else entry = keep(job, state, why) end end
  local words = given(def, "say", job, nil)
  local pay, paySub = pays(def, job)
  local got, why = D.Ring{ id = id, pay = pay, paySub = paySub, kind = J.KIND, app = "BiSTools:tool-jobs", head = given(def, "head", job, "New job"), title = job.shown, need = given(def, "need", job, ""),
    note = table.concat({ job.who, job.at or given(def, "note", job, nil) }, "  -  "), ink = "gold", secs = def.secs or J.SECS,
    yes = { word = "ACCEPT", fn = function()
      if job.test then put("yes", "a test") return "Test: nothing was sent" end
      if type(def.accept) == "function" then local ok, v = pcall(def.accept, job) put("yes") return ok and v or "Accepted" end
      if closed() then put("missed", "chat was closed") return "Chat is closed right now" end
      if not (words and whisper(words, job.who)) then put("missed", "could not whisper") return "The whisper did not go out" end
      put("yes")
      return "Told " .. job.who
    end },
    no = { word = "IGNORE" },
    gone = function(how)
      if NS.Link then NS.Link.Over(id) end
      if how == "yes" then return end
      put(how, how == "off" and "silenced" or how == "fight" and "a fight began" or nil)
      if (how == "missed" or how == "fight") and not job.test and NS.Notices then NS.Notices.Job(id, job.shown, job.who) end
    end }
  if not got then
    keep(job, "quiet", why == "quiet" and "silenced" or why == "list" and "only in the list" or why == "off" and "you switched its notifications off" or why == "fight" and "you were fighting" or why)
    if why == "list" and not job.test and NS.Notices then NS.Notices.Job(id, job.shown, job.who) end
    return nil, why
  end
  entry = keep(job, "ringing")
  if NS.Link and not job.test then NS.Link.Tell{ id = id, kind = "jobs", title = job.shown, line = job.who, number = pay } end      -- (your other phone hears of it; ACCEPT is here)
  local n = 0
  for _ in pairs(job.roles) do n = n + 1 end
  if not job.test then
    J.open[#J.open + 1] = { id = id, who = job.who, src = key, shown = job.shown, at = now(), one = job.count == 1 or (not job.count and n == 1),
      taken = function() if NS.Link then NS.Link.Over(id) end if D.RingDrop(id) or entry.state == "missed" then put("taken") end end }
  end
  return got
end

--- Somebody says the job is gone: the asker ("nvm, got one"), or anybody with a bare yes to a one man job.
function J.Closes(text, who)
  local _, t = clean(text)
  local mine = anyOf(t, V.taken) ~= nil
  local bare = false
  for _, w in ipairs(V.yes) do if t == " " .. w .. " " then bare = true break end end
  if not (mine or bare) then return end
  for i = #J.open, 1, -1 do
    local o = J.open[i]
    local s = now() - o.at
    if s <= J.SAME and ((mine and same(o.who, who)) or (bare and o.one and s <= J.YES and not same(o.who, who))) then
      o.taken()
      if mine then table.remove(J.open, i) end
    end
  end
end

local function roster(who)                                   -- (a guildmate's level: only asked for "dm", which is two dungeons)
  local n = tonumber((ask(G("GetNumGuildMembers")))) or 0
  for i = 1, math.min(n, 1000) do
    local name, _, _, level = ask(G("GetGuildRosterInfo"), i)
    if type(name) == "string" and same(name:match("^[^%-]+") or name, who:match("^[^%-]+") or who) then return tonumber(level) end
  end
end
local function me(who, guid)
  if guid and guid == ask(G("UnitGUID"), "player") then return true end
  local a, b = ask(G("GetUnitName"), "player", true), ask(G("UnitName"), "player")
  return (type(a) == "string" and same(a, who)) or (type(b) == "string" and same(b, who)) or false
end
--- A guild line. `test` = my own finger on TEST: whoever I am and wherever I stand.
function J.Hear(text, who, flag, guid, test)
  text, who, flag, guid = plain(text), plain(who), plain(flag), plain(guid)
  if type(text) ~= "string" or type(who) ~= "string" or who == "" then return nil, "hidden" end
  if flag == "DISCORD" or text:find("|K", 1, true) then return nil, "from Discord" end      -- (the words are hidden from addons)
  if not test and me(who, guid) then return nil, "you" end
  local T0 = now()
  if not test then J.Closes(text, who) end
  local level = text:lower():find("%f[%a]dm%f[%A]") and roster(who) or nil
  for _, key in ipairs(J.order) do                           -- (a source with ears of its own first)
    local def = J.sources[key]
    if type(def.read) == "function" then
      local ok, job = pcall(def.read, clean(text), text, who)
      if ok and type(job) == "table" then job.who, job.test, job.text = job.who or who, test, text return J.Offer(key, job) end
    end
  end
  local job, half = J.Read(text, level)
  local h = J.held
  if not job and h and T0 - h.at <= V.pair.window then
    local p = placeOnly(text, same(h.who, who), h.level)
    if p then job, who = { kind = p.kind == "bg" and "bg" or "group", place = p.name, roles = h.roles, count = h.count }, h.who end
  end
  if job then
    J.held = nil
    job.who, job.test, job.text = who, test, text
    return J.Offer(job.kind, job)
  end
  if half then J.held = { who = who, roles = half.roles, count = half.count, at = T0, level = level } return nil, "no place yet" end
  if not test then
    local _, t = clean(text)
    if anyOf(t, V.looking.strong) or anyOf(t, V.looking.invite) or t:find("^ lf") or t:find("^ need") or t:find("^ any") then
      local l = J.DB().lines
      l[#l + 1] = text:sub(1, 160)
      while #l > J.LINES do table.remove(l, 1) end
    end
  end
  return nil, "no ask in it"
end

J.TESTER = "Test Guildmate"
--- A pretend guild line, to see the card: ACCEPT sends nothing.
function J.Test(line)
  local D = deck()
  local own = type(line) == "string" and line ~= ""
  if not own then
    line = ("lfm %s need %s"):format(({ "scholo", "brd", "strat", "ubrs" })[(J.tested or 0) % 4 + 1], ({ TANK = "a tank and dps", HEALER = "heals and dps", DAMAGER = "dps and heals" })[J.Role()])
    J.tested = (J.tested or 0) + 1
  end
  if D and D.RingLeft and D.RingLeft(J.KIND) then return nil, "silenced", line end
  local got, why = J.Hear(line, J.TESTER, nil, nil, true)
  J.held = nil
  return got, why, line
end

---------------------------------------------------------------------------------------------------------------------------------
-- AFTER IT: a star for the driver, as those apps do
---------------------------------------------------------------------------------------------------------------------------------
--- 5, 4, 3, 2, 1, none.
function J.Rate(e) e.stars = not e.stars and 5 or e.stars > 1 and e.stars - 1 or nil dirty() end
function J.Rating()
  local n, sum = 0, 0
  for _, e in ipairs(J.DB().log) do if e.stars then n, sum = n + 1, sum + e.stars end end
  return n > 0 and sum / n or nil, n
end
--- Nav takes you there (when it is on and the place has a door).
function J.Drive(place)
  if not (NS.Nav and R:Enabled("nav") and NS.DeckPages) then return false end
  NS.Nav.Words(place)
  return NS.DeckPages.OpenApp("nav")
end

function J.Listen(on)
  if not J.ev then
    J.ev = CreateFrame("Frame")
    J.ev:SetScript("OnEvent", function(_, _, text, who, _, _, _, flag, _, _, _, _, _, guid) J.Hear(text, who, flag, guid) end)
  end
  pcall(on and J.ev.RegisterEvent or J.ev.UnregisterEvent, J.ev, "CHAT_MSG_GUILD")
  if not on then
    J.held, J.open = nil, {}
    local D = deck()
    if D and D.RingClear then D.RingClear(J.KIND) end
  end
end

local WHY = { quiet = "silenced", off = "that kind is switched off", ["no ask in it"] = "nobody asks for anything in that line", ["no place yet"] = "it does not say where: it waits for the place" }
function J.Slash(args)
  local word, rest = tostring(args or ""):match("^%s*(%S*)%s*(.-)%s*$")
  local D = deck()
  word = word:lower()
  if word == "test" then
    local got, why, line = J.Test(rest)
    if got then return NS.Print("jobs: a pretend guild line rings: \"%s\"", line) end
    return NS.Print("jobs: \"%s\" does not ring: %s", line, WHY[why] or tostring(why))
  elseif word == "quiet" or word == "silent" then
    local m = tonumber(rest)
    if D and D.RingQuiet then D.RingQuiet(J.KIND, m and math.max(1, m) or true) NS.Print("jobs: %s", (D.RingWords(J.KIND) or ""):lower()) end
  elseif word == "ring" then
    if D and D.RingQuiet then D.RingQuiet(J.KIND, nil) NS.Print("jobs: it rings again") end
  elseif not (NS.DeckPages and NS.DeckPages.OpenApp("jobs")) then NS.Print("jobs: test, quiet [minutes], ring. The app itself needs the phone: /bist on deck") end
end

R:Register({
  name = "jobs",
  desc = "your phone rings when somebody in guild chat needs what you are: your role, your profession, a battleground",
  usage = "/bist jobs [test | quiet 5 | ring]",
  defaults = {},
  defaultOff = true,
  options = {
    { kind = "toggle", label = "ring sound", help = "The sound when a job comes in. Off: only the card.",
      get = function() local D = deck() return not (D and D.Store().ring and D.Store().ring.mute) end,
      set = function(_, v) local D = deck() if not D then return end local st = D.Store() st.ring = st.ring or {} st.ring.mute = not v or nil D.Save() end },
  },
  OnLogin = function() J.Listen(true) end,
  OnEnable = function() J.Listen(true) end,
  OnDisable = function() J.Listen(false) end,
  OnSlash = function(_, _, args) J.Slash(args) end,
})
