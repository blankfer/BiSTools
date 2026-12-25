--[[ BiSTheme / DeckStorePage.lua - THE STORE (24 Dec 2026).
  Arn: "maybe for new people that just installed we make an App Store that's the setting apps button folded into one". His picks, the same night:
  the word at the foot of home is STORE; "C the first time, then A"; the real page, live, in an app's own page; other addons' apps mixed in
  with ours, A to Z; a new phone is one big key; the phone's own settings are a word of their own on home.
  DeckStore.lua knows the apps, this file shows them. It took the place of the Apps page (ICONS / CARDS / STORE) and of the tools' tiles on the
  settings page: nothing is in two places.
    D.StoreOpen(entry, tab)  the store (tab 1 for you, 2 all), or one app's page there.   D.StoreFor(def id) -> its entry's id, or nil
    D.StoreNew() -> has this phone still to be set up, how many tools are on
    D.HomeRows(def)          shown on home, its live card and that card's size: under the app's settings, or on its store page if it has none
  THE LOOK INTO AN APP: D.LiveShow paints the app's real page on a small surface of its own over the hero `art = "live"`: with the app's own
  code and the look you wear. `sample` in its facts = a fn run just before (it may put pretend things in and answer the fn that takes them out
  again). An error there is nobody's: no picture, and the app is not counted as broken (D.trying). Nothing on it can be pressed. ]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D = T.Deck
if not D or not T.DECK_READY or not D.StoreList then return end
if (T.DECKSTOREPAGE_MINOR or 0) >= 6 then return end
T.DECKSTOREPAGE_MINOR = 6

local ID = "BiSDeck:store"
D.STORE = ID
D.STOREVIEW = { few = 5, more = 6, share = 0.42, pad = 8, again = 2 }      -- (few: with so many tools on, nobody is new; again: seconds, the look into an app is not drawn more often)
local V = D.STOREVIEW
local ANY = "Interface\\Icons\\INV_Misc_Gear_01"

-- WHO IS HERE --------------------------------------------------------------------------------------------------------

--- What was picked: { look = true (its look is picked), ready = true, role = "heal", wants = { gold = true } }. Per character, like everything on the phone.
local function mine(write)
  local st = D.Mine()
  if type(st.shop) ~= "table" then
    if not write then return {} end
    st.shop = {}
  end
  if write and type(st.shop.wants) ~= "table" then st.shop.wants = {} end
  return st.shop
end
function D.StoreNew()
  if mine().ready then return false, 0 end
  local have, all = 0, 0
  for _, s in ipairs(D.SettingsList()) do
    if s.on and s.set and not s.own then
      all = all + 1
      if D.Call(D.SetDef(s.id, s.name), "on", s.on) then have = have + 1 end
    end
  end
  if have >= V.few then                                      -- (an old friend)
    mine(true).ready = true
    D.Save()
    return false, have
  end
  return all > 0, have
end

-- THE LIST, ONCE A PAINT -----------------------------------------------------------------------------------------------

local kept, keptAt
local function list()
  if kept and keptAt == (D.paints or 0) then return kept end
  kept, keptAt = D.StoreList(), D.paints or 0
  return kept
end
local function changed() kept, D.setList = nil, nil end
local function of(id) for _, e in ipairs(list()) do if e.id == id then return e end end end
function D.StoreFor(def)
  for _, e in ipairs(list()) do if e.app == def or e.id == def then return e.id end end
end
local function asked(e, my)
  if e.roles and my.role and not e.roles[my.role] then return false end
  return true
end
--- What fits this character and what they picked, the best first. `strict` = only what was asked for (the first time: GET ALL).
local function picks(strict)
  local my, out = mine(), {}
  local wants = type(my.wants) == "table" and my.wants or {}
  for _, e in ipairs(list()) do
    if e.state == "get" and (e.kind == "tool" or not strict and e.kind == "guest") and D.StoreFits(e) and asked(e, my) then
      local n = 0
      for w in pairs(e.wants) do if wants[w] then n = n + 1 end end
      if n > 0 or not strict then out[#out + 1] = e e.score = n * 10 + (e.begin and 4 or 0) + (e.isNew and 2 or 0) end
    end
  end
  table.sort(out, function(a, b)
    if a.score ~= b.score then return a.score > b.score end
    return a.name:lower() < b.name:lower()
  end)
  return out
end
D.StorePicks = picks

-- WHERE YOU ARE IN IT ----------------------------------------------------------------------------------------------------

--- `at` = the app whose page it is, `from` = came from the store's own list (so back goes there), `skip` = where that list stood.
local S = {}
D.storeS = S
local function top(skip) D.skip, D.glide, D.list = skip or 0, nil, nil end
local function look(e)
  S.at, S.from, S.skip, S.arm, D.storeApp = e.id, true, D.skip, nil, nil
  top()
  D.Dirty(true)
end
function D.StoreOpen(id, tab, app)                            -- (`app` = whose page asked for it: DONE goes back there)
  if D.surf ~= D.mainSurf then return D.Phone(D.StoreOpen, id, tab, app) end
  if D.fight then return false end
  if not D.defs[ID] then D.Apps() end                        -- (the phone was never opened yet)
  local d = D.defs[ID]
  if not d then return false end
  changed()
  local was = D.page
  S.at, S.from, S.arm, S.words = id, nil, nil, nil
  S.self = tab and true or nil                               -- (asked for a list: nobody is asked who they are first)
  if tab then d.tab = tab end
  D.storeBack, D.storeApp = was == "settings" and was or nil, app
  top()
  D.page = was
  if was == ID and not D.locked and D.frame and D.frame:IsShown() then D.Dirty(true) return true end
  return D.Open(ID)
end
--- DONE: home, or away if only the settings were asked for.
function D.StoreEnd()
  local app = D.storeApp
  S.at, S.self, S.words, D.storeBack, D.storeApp = nil, nil, nil, nil, nil
  if D.visit then return D.Close() end
  if app and D.defs[app] and D.page == ID then return D.Back() end
  D.trail, D.page = {}, "home"
  D.Dirty(true)
end
local function view()
  if S.at and of(S.at) then return "app", of(S.at) end
  S.at = nil
  if not S.self and D.StoreNew() then return D.LookRows and not mine().look and "look" or "first" end
  return "list"
end

-- GET IT -----------------------------------------------------------------------------------------------------------------

local function ready() mine(true).ready = true D.Save() end
local function get(e)
  D.StoreGet(e.id)
  ready()
  changed()
  D.Dirty(true)
end
local function open(e)
  if e.app and D.defs[e.app] then return D.Open(e.app) end
  if e.set then D.setApp = ID D.page = e.set D.Dirty(true) end
end
--- Every one of them, one paint.
local function getAll(l)
  for _, e in ipairs(l) do D.Call(e.def, "switch", e.switch, true) end
  ready()
  changed()
  D.StoreEnd()
end

-- ROWS -------------------------------------------------------------------------------------------------------------------

local function pic(e) local d = e.app and D.defs[e.app] return d and (d.art or D.ART[e.app]) or D.ART[e.id] or ANY end
local function row(e, card)
  local about = e.about or ""
  local r = { text = e.name, sub = e.from and ("From " .. e.from .. ". " .. about) or about, pic = pic(e), card = card, act = { word = "look", peek = true, fn = function() look(e) end },
    tip = e.name .. "\n" .. (e.from and "From " .. e.from .. ", not by BiS. " or "") .. about .. "\nClick: what it is" }
  if e.state == "get" then r.side = { word = "GET", tip = "Put it on the phone", fn = function() get(e) end }
  elseif e.state == "have" and (e.app or e.set) then r.side = { word = "OPEN", peek = true, tip = "Open it", fn = function() open(e) end }
  elseif e.state == "stopped" then r.right, r.ink = "STOPPED", "warn" end
  return r
end
local WHEN = { { "use", "After use" }, { "news", "By itself" }, { "off", "Never" } }
local SIZE = { { "auto", "Auto" }, { "S", "S" }, { "M", "M" }, { "L", "L" } }
local function seg(text, sub, choices, now, pick)
  local names, at = {}, nil
  for i, c in ipairs(choices) do names[i] = c[2] if c[1] == now then at = i end end
  return { text = text, sub = sub, flush = true, card = text, seg = { values = names, at = at, pick = function(i) pick(choices[i][1]) D.Dirty(true) end } }
end
function D.HomeRows(def)
  if def.hidden then return {} end                           -- (it has no word there to take away: Disenchant lives in Processing)
  local st, state = D.Store(), D.State(def)
  local is = D.Shown(def, state)
  local fam = D.FamilyOf and D.FamilyOf(def.id)
  local out = { { text = "On the home screen", sub = fam and "Under " .. tostring(fam.name) or nil, sw = is, right = is and "ON" or "OFF", flush = true, card = "home", act = { word = "switch", chip = true, fn = function()
    if is then st.apps[def.id] = false else
      st.apps[def.id] = def.catalog and state ~= "on" and true or nil      -- (one that is not here stands there only by hand)
    end
    D.familyMap = nil
    D.Save()
  end } } }
  if def.card and state == "on" then
    local when = D.When(def)
    out[#out + 1] = seg("Its live card", when == "use" and "Once you used the app" or when == "news" and "When it has news" or "Not on home", WHEN, when, function(v) if D.Hushes()[def.id] then D.HushEnd(def.id) end D.SetWhen(def, v) end)
    if when ~= "off" then out[#out + 1] = seg("The card's size", nil, SIZE, D.SizePick(def.id), function(v) D.SetSize(def.id, v) end) end
  end
  return out
end

--- How many people you heard run this BiS addon (LibBiSComm's versions).
local function heard(name)
  local lib, n = rawget(_G, "LibBiSComm"), 0
  for _, r in pairs(type(lib) == "table" and type(lib.vers) == "table" and lib.vers or {}) do if type(r) == "table" and type(r.addons) == "table" and r.addons[name] then n = n + 1 end end
  return n
end
--- What somebody wants to know before they press GET. A fact nobody gave is not there.
local function facts(e)
  local out = {}
  local function add(text, right, ink) out[#out + 1] = { text = text, right = right, ink = ink, flush = true, card = "facts" } end
  if e.level or e.upto then
    local fits = D.StoreFits({ level = e.level, upto = e.upto })
    add("Level " .. (e.level and e.upto and e.level .. " to " .. e.upto or e.level and e.level .. " and up" or "up to " .. e.upto), not fits and "not yet yours" or nil, "dim")
  end
  if e.needs then add("Needs: " .. e.needs, e.met == true and "you have it" or e.met == false and "missing" or nil, e.met and "good" or "warn") end
  if e.needs and e.met == false and e.how then                -- (what is missing can be got: a key that says where)
    local r = out[#out]
    r.right, r.sub, r.verb, r.act = nil, "Not here yet", "HOW", { word = "HOW", peek = true, tip = "Shows where to get it", fn = function() D.Call(e.def, "how", e.how) end }
  end
  if e.tells then add("Others see: " .. e.tells:sub(1, 1):lower() .. e.tells:sub(2)) end
  local n = e.addon and heard(e.addon) or 0
  if n > 0 then add(n == 1 and "1 player you met has it" or n .. " players you met have it") end
  if e.from then add("Made by " .. e.from .. ", not by BiS") end
  return out
end

-- THE PAGE -----------------------------------------------------------------------------------------------------------------

local function live(e, press)
  if e.app and D.defs[e.app] and D.defs[e.app].page and not D.defs[e.app].parked and not S["no" .. e.id] then return { art = "live", ride = true, share = V.share, entry = e, fn = press } end
  local h = e.hero and D.Call(e.def, "hero", e.hero)
  if type(h) == "table" and h.art ~= "paint" then h.ride = true end      -- (a painting rolls up by itself)
  return type(h) == "table" and h or nil
end
--- THE FIRST STEP (25 Dec 2026, Arn: "have them select a theme wallpaper at onboard like store"): how it looks, on the phone itself: a press and it wears
--- it. A wallpaper pressed = the look that shows it; another look after that keeps it for the locked phone.
local function wear(w)
  if D.SetWall(w.key) and D.Theme().key ~= "wall" then D.SetTheme("wall") end
end
local function few() if D.WallFew then return D.WallFew(4) end return {}, 0 end
local page = {
  title = function() local v, e = view() return v == "app" and e.name or v == "look" and "Your look" or v == "first" and "Your phone" or "Store" end,
  kicker = function()
    local v, e = view()
    if v == "look" then return "1 of 2" end
    if v == "first" then return D.LookRows and "2 of 2" or "ready in a minute" end
    if v == "app" then return e.from and "from " .. e.from or e.state == "have" and "on your phone" or e.state == "off" and "switched off" or e.state == "missing" and "not installed" or e.state == "stopped" and "stopped" or e.isNew and "new" or "by BiS" end
    local n, all = 0, 0
    for _, x in ipairs(list()) do if x.kind ~= "addon" then all = all + 1 if x.state == "have" then n = n + 1 end end end
    return n .. " of " .. all .. " yours"
  end,
  tabs = function() return view() == "list" and { "FOR YOU", "ALL" } or {} end,
  find = function(tab)
    if view() ~= "list" or tab ~= 2 then return nil end
    return { hint = "search every app", get = function() return S.words or "" end, set = function(w) S.words = w ~= "" and w or nil end }
  end,
  hero = function(tab)
    local v, e = view()
    if v == "look" then
      local l = few()
      return #l > 1 and { art = "walls", ride = true, share = D.WallShare(4), list = l, on = D.Theme().key == "wall", pick = wear } or nil
    end
    if v == "app" then return live(e, (e.state == "have") and function() open(e) end or nil) end
    if v == "list" and tab == 1 then local b = picks()[1] return b and live(b, function() look(b) end) or nil end
  end,
  text = function(tab)
    local v, e = view()
    if v == "first" then return nil end
    if v == "look" then
      local l, more = few()
      return #l > 1 and more > 0 and ("%d more are earned by playing."):format(more) or "Press one, the phone wears it."
    end
    if v == "list" then
      if tab == 1 then return #picks() == 0 and "You have everything that fits you. ALL shows the rest." or nil end
      return S.words and #D.StoreSearch(S.words) == 0 and "No app is called that." or nil
    end
    local s = e.text or e.about or ""
    if e.news then s = s .. (s ~= "" and " " or "") .. e.news end
    if e.state == "missing" then s = s .. " Get it in the CurseForge app: search for " .. e.name .. "." end
    if e.state == "stopped" then s = s .. " It broke three times and was stopped. A /reload starts it again." end
    if e.state == "off" then s = s .. " It is installed, but switched off." end
    return s
  end,
  big = function()
    local v, e = view()
    if v == "look" then return { word = "NEXT", peek = true, fn = function() mine(true).look = true D.Save() top() D.Dirty(true) end } end
    if v == "first" then
      local l = picks(true)
      if #l == 0 then return { word = "PICK THEM MYSELF", peek = true, fn = function() S.self = true D.defs[ID].tab = 2 ready() top() D.Dirty(true) end } end
      return { word = #l == 1 and "GET 1 APP" or "GET ALL " .. #l, fn = function() getAll(l) end, tip = "Each of them can go again" }
    end
    if v ~= "app" then return nil end
    if e.state == "get" then return { word = "GET", fn = function() get(e) end } end
    if e.state == "have" and (e.app or e.set) then return { word = "OPEN", peek = true, fn = function() open(e) end } end
    if e.state == "off" then
      if S.arm then return { word = "RELOAD NOW", fn = function() D.StoreReload(e.id) end, tip = "Your screen goes dark for a moment" } end
      return { word = "TURN ON", fn = function() S.arm = true D.Dirty(true) end, tip = "It takes a reload" }
    end
  end,
  rows = function(tab)
    local v, e = view()
    local out = {}
    if v == "look" then
      local all = D.LookRows()                               -- (the Look page's own first rows: the four looks; light, dark or by the clock)
      out[1] = all[1]
      if D.Theme().shape then out[2] = all[2] end
      if T.PadOn and T.PadOn() then                          -- (no mouse for the small phones: their names)
        local on = D.WallNow()
        for _, w in ipairs((few())) do out[#out + 1] = { text = w.name, right = D.Theme().key == "wall" and on and on.key == w.key and "ON" or "", ink = "good", flush = true, card = "walls", act = { word = "pick", peek = true, fn = function() wear(w) end } } end
      end
      return out
    end
    if v == "first" then
      local my = mine()
      local names, at = {}, nil
      if D.LookRows then out[1] = { mark = "<", text = "Back", act = { word = "back", peek = true, fn = function() mine(true).look = nil top() D.Dirty(true) end } } end
      for i, r in ipairs(D.ROLES) do names[i] = r[2] if my.role == r[1] then at = i end end
      out[#out + 1] = { text = "You are", flush = true, card = "role", seg = { values = names, at = at, pick = function(i) mine(true).role = D.ROLES[i][1] D.Save() D.Dirty(true) end } }
      for _, w in ipairs(D.WANTS) do
        local is = type(my.wants) == "table" and my.wants[w[1]] or false
        out[#out + 1] = { text = w[2], sw = is, right = is and "ON" or "OFF", flush = true, card = "wants", act = { word = "switch", chip = true, fn = function() mine(true).wants[w[1]] = not is or nil D.Save() end } }
      end
      return out
    end
    if v == "app" then
      if S.from then out[1] = { mark = "<", text = "Back", act = { word = "back", peek = true, fn = function() S.at, S.arm = nil, nil top(S.skip) end } } end
      for _, r in ipairs(facts(e)) do out[#out + 1] = r end
      local d = e.app and D.defs[e.app]
      if e.kind == "addon" and e.state ~= "have" and d then out[#out + 1] = D.HomeRows(d)[1] end      -- (its gray word on home)
      if e.state == "have" or e.state == "stopped" then
        if e.state == "have" and e.set then
          out[#out + 1] = { text = "Settings", sub = "Its own, its card, its place on home", flush = true, card = "mine", act = { word = "look", peek = true, fn = function() D.setApp = ID D.page = e.set D.Dirty(true) end } }
        elseif e.state == "have" and d and D.State(d) == "on" then for _, r in ipairs(D.HomeRows(d)) do out[#out + 1] = r end end
        if e.kind == "tool" or e.kind == "guest" then
          out[#out + 1] = { text = "Take it off the phone", sub = "What it saved stays", flush = true, card = "off", verb = "OFF", verbInk = "warn", act = { word = "off", fn = function() D.StoreDrop(e.id) changed() end } }
        end
      end
      return out
    end
    if tab == 1 then
      local l = picks()
      for i = 1, math.min(#l, 1 + V.more) do
        if i == 2 then out[#out + 1] = { head = true, text = next(mine().wants or {}) and "MORE THAT FITS YOU" or "GOOD TO BEGIN WITH" } end
        out[#out + 1] = row(l[i], i == 1 and "best" or "more")
      end
      return out
    end
    if S.words then for _, x in ipairs(D.StoreSearch(S.words)) do out[#out + 1] = row(x, "all") end return out end
    -- all of them, whoever made them, A to Z; what has to be installed first stands under them
    local apps, addons = {}, {}
    for _, x in ipairs(list()) do local to = x.kind == "addon" and addons or apps to[#to + 1] = x end
    table.sort(apps, function(a, b) local x, y = a.name:lower(), b.name:lower() if x ~= y then return x < y end return a.id < b.id end)
    for _, x in ipairs(apps) do out[#out + 1] = row(x, "all") end
    if #addons > 0 then out[#out + 1] = { head = true, text = "MORE BIS ADDONS" } end
    for _, x in ipairs(addons) do out[#out + 1] = row(x, "addons") end
    return out
  end,
  say = function() return view() == "first" and "An app's page in the STORE says what others get to see." or nil end,
}

--- What is called that, says that, or is for that ("raid"): names first.
function D.StoreSearch(words)
  words = tostring(words):lower():gsub("^%s+", ""):gsub("%s+$", "")
  local a, b = {}, {}
  for _, e in ipairs(list()) do
    local for_ = false
    for _, w in ipairs(D.WANTS) do if e.wants[w[1]] and w[2]:lower():find(words, 1, true) then for_ = true end end
    if e.name:lower():find(words, 1, true) then a[#a + 1] = e elseif for_ or (e.about or ""):lower():find(words, 1, true) then b[#b + 1] = e end
  end
  for _, e in ipairs(b) do a[#a + 1] = e end
  return a
end

-- THE LOOK INTO AN APP -------------------------------------------------------------------------------------------------------

function D.HERO.live(w, o, h) D.liveAt = { w = w, o = o, h = h, e = h.entry } end

local surf
function D.storeLive() return surf and surf.frame end
local function surface(up)
  if surf then return surf end
  -- (the page is laid out as high as the phone and cut off where the picture ends: laid out in the low picture itself it took the wide shape)
  local cut = CreateFrame("Frame", nil, up)
  if cut.SetClipsChildren then cut:SetClipsChildren(true) end
  local f = CreateFrame("Frame", nil, cut)
  f:SetPoint("TOPLEFT", cut, "TOPLEFT", 0, 0)
  f.cut = cut
  surf = { live = true, frame = f, shape = "portrait", skip = 0 }
  f.pieces, f.surf = {}, surf
  f.bg = D.Rounded(f, "BACKGROUND", D.RADIUS.window)
  f.bg:SetAllPoints(f)
  f.corner = CreateFrame("Frame", nil, f)                    -- (the painter asks for one; there is nothing to pull here)
  -- (over all of it: nothing on it can be pressed, and a press anywhere is the page's own)
  local c = CreateFrame("Button", nil, cut)
  f.cover = c
  c:SetAllPoints(cut)
  c:EnableMouse(true)
  c:RegisterForClicks("LeftButtonUp")
  c:SetScript("OnClick", function() if c.fn and not D.fight then D.Phone(c.fn) end end)
  return surf
end
--- The interface went dark for a clean picture: a creature on it away by hand, all of it painted anew after.
function D.LiveAway()
  local m = surf and surf.frame.model
  if surf then surf.key = nil end
  if m and m:IsShown() then m:Hide() surf.frame.modelKey = nil end
end
--- Where it stands: in its box, and of a box that goes with the list (`rides`) only what the list's window shows. off = how far the sheet has slid since
--- the paint. The list's own window cannot cut it: it is no child of the sheet. Answers whether any of it is in sight.
function D.LiveSlide(off)
  local a = surf and surf.lies
  if not a then return false end
  local f, l, k = surf.frame, a.o.rides and D.list, a.k
  local cut = f.cut
  local y0 = a.o.y + V.pad - (l and off or 0)
  local y1 = y0 + a.high
  local top, foot = y0, y1
  if l then top, foot = math.max(y0, l.y - D.GLIDE.edge), math.min(y1, l.y + l.h + D.GLIDE.edge) end
  if foot - top < 1 then cut:Hide() return false end
  cut:SetSize(D.W, (foot - top) / k)
  cut:ClearAllPoints()
  cut:SetPoint("TOPLEFT", a.w, "TOPLEFT", V.pad / k, -(V.pad + top - y0) / k)
  f:ClearAllPoints()
  f:SetPoint("TOPLEFT", cut, "TOPLEFT", 0, (top - y0) / k)
  -- (a creature is a model, nothing says a window cuts it: it fades as its box goes over the edge, like the heads on a list)
  if f.model then f.model:SetAlpha(math.max(0, 1 - (top - y0) / D.GLIDE.fade)) end
  cut:Show()
  return true
end
function D.LiveShow()
  local at = D.liveAt
  D.liveAt = nil
  if surf then surf.lies = nil end
  if not at or D.fight then if surf and surf.frame:IsShown() then surf.frame:Hide() surf.frame.cut:Hide() end return false end
  local d, e, now = D.defs[at.e.app], at.e, GetTime and GetTime() or 0
  local s = surface(D.frame)
  local f = s.frame
  local wide, high = at.o.w - 2 * V.pad, at.o.h - V.pad
  local k = wide / D.W                                       -- (as wide as the phone, made smaller: what fits under its name is what you see)
  local key = table.concat({ e.id, D.W, at.o.w, at.o.h, D.worn or 0 }, "|")
  local cut = f.cut
  cut:SetScale(k)
  cut:SetFrameLevel((at.w:GetFrameLevel() or 1) + 2)
  f:SetSize(D.W, D.H)
  f:SetFrameLevel(cut:GetFrameLevel() + 1)
  f.cover:SetFrameLevel(cut:GetFrameLevel() + 41)
  s.lies = { w = at.w, o = at.o, high = high, k = k }
  local seen = D.LiveSlide(0)
  f.cover.fn = at.h.fn
  f:Show()
  if s.key == key and (not seen or now - (s.at or 0) < V.again) then return true end
  s.key, s.at = key, now
  s.def, s.page, s.tab, s.W, s.H, s.skip = d, d.id, 1, D.W, D.H, 0
  local faces = D.Shape().faces                              -- (a look without boxes: the picture still has to look like one)
  f.bg:SetColorTexture(D.Kit.rgb(faces and faces.hero == false and "sunken" or "ground"))
  D.trying = true
  local undo = e.sample and D.Call(e.def, "sample", e.sample)
  local fine, why = pcall(D.On, s, D.Paint)
  local bad = not fine and tostring(why) or type(D.trying) == "string" and D.trying or nil
  D.trying = nil
  if type(undo) == "function" then pcall(undo) end
  if f.find then f.find:EnableMouse(false) end
  if bad then                                                -- (no picture of it, this session: its words do)
    S["no" .. e.id], D.liveBad = true, bad
    f:Hide() cut:Hide()
    D.dirty, D.soon = true, true
    return false
  end
  return true
end

-- ON THE PHONE --------------------------------------------------------------------------------------------------------------------

--- Both words (DeckApps.lua's D.Apps, at the first Show after the login).
function D.StoreHand()
  D.Register{ owner = "BiSDeck", key = "store", name = "Store", hidden = true, page = page }
  D.Register{ owner = "BiSDeck", key = "settings", name = "Settings", icon = "*", order = 98, about = "The phone's own: how it looks, what rings, its size.",
    open = function() D.setApp, D.trail = nil, {} D.page = "settings" D.Show() D.Dirty(true) end }
end
