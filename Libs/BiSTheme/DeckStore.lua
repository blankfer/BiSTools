--[[ BiSTheme / DeckStore.lua - EVERY APP THERE IS, IN ONE LIST (24 Dec 2026).
  Arn: "maybe for new people that just installed we make an App Store that's the setting apps button folded into one" - "We could tell in
  the API on others on how to show up on the App Store".
  This file is what the store KNOWS, not how it looks: the settings' tools, the apps other addons hand in (DeckAPI.lua) and the BiS addons
  you could install, each told the same way. The pages ask here; nothing else keeps a list of its own.
    D.StoreList(want) -> { e, ... } ours first, then other addons' apps, then the addons; A to Z in each. `want` = only what is for that (D.WANTS).
      e = { id, kind = "tool" | "own" (another BiS addon's app) | "guest" | "addon", name, about, state, from = the addon that made it (guests only),
            app = the page it opens, or nil; set = its settings page, or nil; wants = { gold = true }, isNew,
            begin = good to start with; roles = { heal = true } or nil (for everybody); level, upto = numbers; needs, tells, news, text = words; met = true / false / nil (what it needs is here / is not / nobody knows);
            how = fn that shows where to get what it needs: somebody who does not have it yet is still offered the app }
      state = "have" | "get" | "stopped" (it broke three times) | "off" (installed, switched off: a reload brings it) | "missing" (not installed)
    D.StoreGet(id) -> "have" | "reload" (it takes a reload: D.StoreReload(id) in a press of its own) | nil, "missing" / "stopped" / "none"
    D.StoreDrop(id) -> true: off the phone. What it saved stays.  D.StoreFits(e): is it for this character?
  The facts come with a tool's entry in the settings list (`shop = {...}`) or with a guest's `store = {...}`: D.StoreFacts keeps what we know,
  cut to length. A fact nobody gave is nil and is not shown: never guess one. After DeckAPI.lua in the TOC. ]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D = T.Deck
if not D or not T.DECK_READY then return end
if (T.DECKSTORE_MINOR or 0) >= 4 then return end
T.DECKSTORE_MINOR = 4

--- What somebody may want from a phone, in the order it is asked.
D.WANTS = { { "way", "Find my way" }, { "gold", "Make gold" }, { "raid", "Raid" }, { "pvp", "PvP" }, { "level", "Level up" }, { "people", "My people" } }
--- What somebody is. An app with `roles` is only offered to those.
D.ROLES = { { "tank", "Tank" }, { "heal", "Heal" }, { "dps", "DPS" } }
local WANT, ROLE = {}, { tank = true, heal = true, dps = true }
for _, w in ipairs(D.WANTS) do WANT[w[1]] = true end

--- The facts we know of what was handed in, plain and cut. `cut(v, most)` = how words are cleaned (a guest's: DeckAPI's own).
function D.StoreFacts(t, cut)
  if type(t) ~= "table" then return { wants = {} } end
  cut = cut or function(v, most) return type(v) == "string" and v:sub(1, most) or nil end
  local function num(v) return type(v) == "number" and v == v and v >= 1 and v <= 200 and math.floor(v) or nil end
  local out = { level = num(t.level), upto = num(t.upto), needs = cut(t.needs, 40), tells = cut(t.tells, 60), news = cut(t.news, 160), text = cut(t.text, 400), isNew = t.isNew == true or nil,
    met = type(t.met) == "function" and t.met or nil, how = type(t.how) == "function" and t.how or nil, begin = t.begin == true or nil, sample = type(t.sample) == "function" and t.sample or nil, wants = {} }
  for _, r in ipairs(type(t.roles) == "table" and t.roles or {}) do if ROLE[r] then out.roles = out.roles or {} out.roles[r] = true end end
  for _, w in ipairs(type(t.wants) == "table" and t.wants or {}) do if WANT[w] then out.wants[w] = true end end
  return out
end

local function byName(a, b)
  local x, y = a.name:lower(), b.name:lower()
  if x ~= y then return x < y end
  return a.id < b.id
end
--- One entry: the facts, then who it is. `def` = who is asked, so that an error is counted against its owner.
local function entry(id, kind, name, about, state, facts, def)
  local e = { id = id, kind = kind, name = tostring(name), about = about ~= "" and about or nil, state = state, def = def }
  for k, v in pairs(facts) do e[k] = v end
  if facts.met then
    local v = D.Call(def, "met", facts.met)
    if v == nil then e.met = nil else e.met = v and true or false end
  end
  return e
end

function D.StoreList(want)
  local tools, guests, addons = {}, {}, {}
  for _, s in ipairs(D.SettingsList()) do
    if s.on and s.set and not s.own then
      local def = D.SetDef(s.id, s.name)
      local app = s.app and D.Call(def, "app", s.app)
      local e = entry(s.id, "tool", s.name, s.about, D.Call(def, "on", s.on) and "have" or "get", D.StoreFacts(s.shop), def)
      if e.state == "have" and D.defs[app or ""] and D.defs[app].parked then e.state = "stopped" end      -- (three errors: it says so)
      e.app, e.set, e.key, e.switch, e.hero = D.defs[app or ""] and app or nil, s.id, s.key, s.set, s.hero
      tools[#tools + 1] = e
    end
  end
  for id, d in pairs(D.defs) do
    if d.guest then
      local e = entry(id, "guest", d.name, d.about, d.parked and "stopped" or D.Added(d) and "have" or "get", d.shop or D.StoreFacts(), d)
      e.app, e.from = d.page and id or nil, d.owner
      guests[#guests + 1] = e
    end
  end
  for _, c in ipairs(D.CATALOG or {}) do
    if c[1] ~= D.HOST then
      local s = D.AddonState(c[1])
      local e = entry("addon:" .. c[1], "addon", c[2]:find("^BiS") and c[2] or "BiS " .. c[2], c[4], s == "on" and "have" or s, D.StoreFacts(c.shop), D.SetDef("addon:" .. c[1], c[2]))
      e.addon = c[1]
      e.app = D.defs[c[1] .. ":app"] and c[1] .. ":app" or nil
      addons[#addons + 1] = e
    end
  end
  -- (what a BiS addon put on the phone itself: nothing to get, but shown or hidden there like the rest)
  local mine, own = {}, {}
  for _, e in ipairs(tools) do if e.app then mine[e.app] = true end end
  for _, e in ipairs(addons) do if e.app then mine[e.app] = true end end
  for id, d in pairs(D.defs) do
    if not mine[id] and not d.guest and not d.hidden and not d.family and not d.catalog and d.owner ~= "BiSDeck" and (d.page or d.open) then
      local e = entry(id, "own", d.name or d.key, type(d.about) == "string" and d.about or nil, d.parked and "stopped" or D.State(d) == "off" and type(d.turnOn) == "table" and "get" or "have", D.StoreFacts(d.shop), d)
      e.app = id
      own[#own + 1] = e
    end
  end
  local out = {}
  for _, l in ipairs({ tools, own, guests, addons }) do
    table.sort(l, byName)
    for _, e in ipairs(l) do if not want or e.wants and e.wants[want] then out[#out + 1] = e end end
  end
  return out
end
function D.StoreOf(id)
  for _, e in ipairs(D.StoreList()) do if e.id == id then return e end end
end

--- Is it for this character: the level, and what it needs. Nobody knows = yes. What can be got (`how`) keeps nobody out (25 Dec 2026: without
--- a price addon "make gold" offered neither Gold nor Flipper, and a new player without Questie never saw Nav).
function D.StoreFits(e)
  local lvl = UnitLevel and UnitLevel("player")
  if type(lvl) == "number" and lvl > 0 then
    if e.level and lvl < e.level then return false end
    if e.upto and lvl > e.upto then return false end
  end
  return e.met ~= false or e.how ~= nil
end

function D.StoreGet(id)
  local e = D.StoreOf(id)
  if not e then return nil, "none" end
  if e.state == "have" then return "have" end
  if e.state == "stopped" or e.state == "missing" then return nil, e.state end
  if e.kind == "addon" then return "reload" end                -- (never by itself: the screen goes dark for a while)
  if e.kind == "guest" then D.SetAdded(e.def, true) return "have" end
  if e.kind == "own" then D.Call(e.def, "turnOn", e.def.turnOn.fn) D.Dirty(true) return "have" end
  D.Call(e.def, "switch", e.switch, true)
  D.setList = nil
  D.Dirty(true)
  return "have"
end
--- An addon that is installed and off: on, and the reload it takes. Only from a press that says so.
function D.StoreReload(id)
  local e = D.StoreOf(id)
  if not (e and e.kind == "addon" and e.state == "off") or not (C_AddOns and C_AddOns.EnableAddOn) then return false end
  C_AddOns.EnableAddOn(e.addon)
  D.Save()
  ReloadUI()
  return true
end
--- Off the phone. An addon of its own is not ours to switch off.
function D.StoreDrop(id)
  local e = D.StoreOf(id)
  if not e or e.kind == "addon" or e.kind == "own" or e.state ~= "have" and e.state ~= "stopped" then return false end
  if e.kind == "guest" then D.SetAdded(e.def, false) return true end
  D.Call(e.def, "switch", e.switch, false)
  D.setList = nil
  D.Dirty(true)
  return true
end
