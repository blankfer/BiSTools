--[[
  BiSTheme / DeckHub.lua  --  THE PHONE LISTENS (1 Jan 2027): every addon that says what it has (Hub.lua) is an app here, in the phone's own look.

  This file is the only place that knows how a person, a debt, a choice, a switch look on the phone. An addon never does: no row, no colour, no
  class picture, no Back, no card of its own. Made here for everybody: the card (it comes when something is asked of you, NOT NOW puts that one
  away), the number on the icon, a page behind a row and the way back, SETTINGS at the foot, the door to the addon's own window.

  OURS AND ANYBODY'S (Arn: "our special sauce is that we controll the bis os and pws and the apps that go in it so we can make them extra better but someone
  that just makes an addon can see how we want infomation presented and bis os and phone os will get them 90% of the way there"). The same labels for both.
  ANOTHER AUTHOR'S app stands in the STORE until the player presses GET, says "from <addon>", its card never comes before ours, and no colour code or
  picture of its own gets through. OURS may add what only this phone has: page.extra = { phone = { hero = fn, find = fn, face = fn, steps = fn } }.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D, Hub = T.Deck, T.Hub
if not D or not T.DECK_READY or not Hub or not Hub.Listen then return end
if (T.DECKHUB_MINOR or 0) >= 1 then return end
T.DECKHUB_MINOR = 1

local INK, clean = Hub.INK, Hub.Clean
local function caps(s) return s and tostring(s):upper() or nil end

local EXTRA = { "hero", "find", "face", "steps", "bar" }
local GUEST_PRIO, GUEST_APPS = 5, 2
local phone
local function build(app)
  local guest = not Hub.Ours(app.owner)
  if guest then
    local n = 0
    for _, d in pairs(D.defs or {}) do if d.hub and d.owner == app.owner and d.key ~= app.key then n = n + 1 end end
    if n >= GUEST_APPS then return end
  end
  local id = app.owner .. ":" .. app.key
  local trail, later = {}, nil                             -- the pages behind rows, last = the one you see; the ask you said NOT NOW to
  local def
  local function pages() return Hub.Pages(app) end
  local function at(tab) return trail[#trail] or pages()[tab or 1] or pages()[1] or {} end
  local function go(key) for i, p in ipairs(pages()) do if p.key == key then trail = {} def.tab = i end end end
  local function button(d) return Hub.Key(d, { caps = true, go = go }) end

  -- a page is laid out once a paint: the phone asks for its title, its boxes, its rows one after the other
  local kept, keptAt, keptTab
  local function plan(tab)
    tab = tab or def and def.tab or 1
    local page = at(tab)
    if not kept or keptAt ~= D.paints or keptTab ~= page or not D.paints then
      kept, keptAt, keptTab = Hub.Meet(phone, app, page), D.paints, page
    end
    return kept
  end

  local function rows(things)
    return Hub.Rows(app, things, { caps = true, pic = D.ClassPic, go = go, open = function(p) trail[#trail + 1] = p end })
  end

  -- the card: only when something is asked of you, or when you pulled it out
  local function asks()
    local n = Hub.Now(app)
    if n.ask == "invite" and later ~= nil and n.id == later then n.ask = nil end
    return n
  end
  local card = app.now and {
    tick = true,
    prio = function(out) local n = asks() local k = Hub.ASK[n.ask or ""] or (out and 1) or nil return k and guest and math.min(k, GUEST_PRIO) or k end,
    lines = function()
      local n, list = asks(), {}
      local nx = type(n.next) == "table" and n.next or {}
      local v, tone = Hub.Say(n.value)
      for _, f in ipairs(n.facts or {}) do if #list < 3 then list[#list + 1] = { f.word, (Hub.Say(f.value)) or "-" } end end
      return { caps(app.name), "", clean(n.words or nx.word or app.about or ""), clean(v or ""), INK[n.tone or tone] or "ink2", hot = not guest and (n.ask == "turn" or n.ask == "invite") or nil, list = list }
    end,
    buttons = function()
      local n = asks()
      local nx = n.ask and n.ask ~= "here" and n.next and not n.next.off and button({ word = Hub.Fit(n.next, phone.room.word), why = n.next.why, fn = n.next.fn, go = n.next.go })
      if nx and n.ask == "invite" then return { nx, { word = "NOT NOW", peek = true, fn = function() later = n.id or false end } } end
      return { nx or { word = "OPEN", peek = true, fn = function() D.Open(id) end } }
    end,
  } or nil

  def = { owner = app.owner, key = app.key, name = clean(app.name, 16), icon = clean(app.icon or app.name, 2), order = guest and 500 or app.order, about = clean(app.about, 120), card = card, hub = true,
    guest = guest or nil, shop = guest and {} or nil,
    badge = app.now and function() local a = asks().ask return (a == "turn" or a == "invite") and 1 or nil end or nil,
    page = {
      tick = true, settings = app.settings and id or nil,
      title = function() return plan().title end,
      kicker = function() return plan().under or guest and "from " .. app.owner or nil end,
      tabs = function() local out = {} 
        local all = pages()
        for i, p in ipairs(all) do out[i] = caps(#all > 3 and p.short or Hub.Fit({ word = p.name or p.key, short = p.short }, phone.room.name)) end      -- (four side by side: the short one)
        return out
      end,
      boxes = function(tab) local out = {} for i, f in ipairs(plan(tab).facts) do out[i] = { caps(f.word), f.value, INK[f.tone] } end return out end,
      rows = function(tab)
        local out = rows(plan(tab).things)
        if #trail > 0 then table.insert(out, 1, { mark = "<", text = "Back", act = { word = "back", peek = true, fn = function() trail[#trail] = nil end } }) end
        return out
      end,
      text = function(tab) return plan(tab).empty end,
      say = function(tab) local p = plan(tab) return p.wait or p.words end,
      big = function(tab) return button(plan(tab).next) end,
      keys = function(tab)
        local p, out = plan(tab), {}
        for _, d in ipairs(p.more) do out[#out + 1] = button(d) end
        return out
      end,
    } }
  for _, k in ipairs(guest and {} or EXTRA) do               -- ours only: what no label says yet
    for _, p in ipairs(type(app.pages) == "table" and app.pages or {}) do
      if p.extra and p.extra.phone and p.extra.phone[k] then
        def.page[k] = function(tab) local e = at(tab or def.tab).extra e = e and e.phone and e.phone[k] return e and Hub.Ask(app, k, e, tab) or nil end
      end
    end
  end
  D.Register(def)
  if app.settings then
    D.hubSets = D.hubSets or {}
    D.hubSets[app.owner] = D.hubSets[app.owner] or {}
    D.hubSets[app.owner][app.key] = { key = app.key, name = app.name, about = app.about, plain = true, rows = function()
      local out = {}
      for _, r in ipairs(rows(Hub.Sets(phone, app))) do for _, k in ipairs({ "act", "side" }) do if r[k] then r[k].peek = true end end out[#out + 1] = r end
      return out
    end }
    D.SettingsFrom(app.owner, function() local out = {} for _, e in pairs(D.hubSets[app.owner]) do out[#out + 1] = e end table.sort(out, function(a, b) return a.key < b.key end) return out end)
  end
end

phone = Hub.Listen{ key = "phone", off = false, room = { word = 16, facts = 4, more = 3, name = 11, what = 48, beside = 62 },
  kinds = { person = true, debt = true, choice = true, switch = true, step = true, picks = true, deed = true, head = true },
  take = build, changed = function() D.Dirty() end }

--- FOR ANOTHER ADDON'S AUTHOR: BiSDeckAPI.Tell("MyAddon", { key, name, about, now, pages, settings, window }) -> handle with Changed(), or nil and why.
--- The words are in Hub.lua's head and in docs/hub.md. Nothing else of ours has to be touched.
if _G.BiSDeckAPI then
  function _G.BiSDeckAPI.Tell(addon, app)
    if type(addon) ~= "string" or type(app) ~= "table" then return nil, "words" end
    if Hub.Ours(addon) or addon:find("^BiS") then return nil, "ours" end
    local mine = {}
    for k, v in pairs(app) do mine[k] = v end
    mine.owner = addon
    return Hub.Tell(mine)
  end
end
