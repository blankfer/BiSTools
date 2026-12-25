-- dev/apps/studiophone.lua - the studio's pictures of the whole phone (24 Dec 2026, Core/StudioPhone.lua): every one stands, nothing of yours is changed
-- by any of them, and the look at the words finds what is wrong with them (and nothing that is not).
return function(H)
  local ok, NS, R, W = H.ok, H.NS, H.R, H.W
  local D, ST, P = BiSTheme.Deck, NS.Studio, NS.Studio.Phone
  local on, combat = {}, W.combat
  W.combat = false
  for _, k in ipairs({ "deck", "nav", "messages", "gold", "mail", "town" }) do on[k] = R:Enabled(k) R:SetEnabled(k, true) end
  D.Unlock(true) D.ring, D.listOpen = nil, nil
  for id in pairs(D.lives) do D.lives[id] = nil end
  D.page = "home" D.Close()
  local function copy(v, seen) return ST.Copy(v, seen) end
  local function diff(a, b, path, deep)
    if type(a) ~= type(b) then return path end
    if type(a) ~= "table" then return a ~= b and path or nil end
    if deep > 9 then return nil end
    for k, v in pairs(a) do local d = diff(v, b[k], path .. "." .. tostring(k), deep + 1) if d then return d end end
    for k in pairs(b) do if a[k] == nil then return path .. "." .. tostring(k) end end
  end
  local list, ids = P.Shots(), {}
  for _, s in ipairs(list) do ok(not ids[s.id] and s.probe and s.id:match("^[a-z0-9]+[a-z0-9%-]*$"), "an id once, never for the gallery: " .. s.id) ids[s.id] = s end
  for _, id in ipairs({ "phone-home", "phone-folded", "phone-locked", "phone-app-messages-chat", "phone-set", "phone-new", "phone-store-first", "phone-store-you", "phone-store-all", "phone-store-nav", "phone-look-glass-light-home", "phone-pill-trip", "phone-card-call", "phone-list", "wall-road" }) do ok(ids[id], "there is " .. id) end
  for id, d in pairs(D.defs) do
    if type(d.page) == "table" and not d.open and not d.parked and id ~= D.STORE then
      local want = "phone-app-" .. id:gsub("^BiSTools:", ""):gsub("^tool%-", ""):lower():gsub("[^%w]+", "-")
      ok(ids[want] or ids[want .. "-1"], "every app is in it: " .. id)
    end
  end
  -- ONE OF EACH ON A PAGE (24 Dec 2026, Arn: "There is a lot of redundancy"): no tab SETTINGS beside the word at the foot, no second POP OUT
  do
    local was, seen = { D.page, D.defs["BiSTools:farm"].tab }, 0
    for id, d in pairs(D.defs) do
      if type(d.page) == "table" and id:find("^BiSTools:") and not d.open and not d.parked and D.SetOf(d) then
        D.page = id
        local m = D.Model()
        if m.def == d and not m.about then
          seen = seen + 1
          for _, t in ipairs(m.tabs) do ok(t ~= "SETTINGS", "one SETTINGS: " .. id) end
          for _, k in ipairs(m.keys) do ok(k.word ~= "POP OUT", "one POP OUT: " .. id) end
          ok(m.kicker ~= "BiS>OS", "no empty words: " .. id)
        end
      end
    end
    ok(seen >= 12, "most apps were looked at", seen)
    local farm, bosses = D.defs["BiSTools:farm"].page, D.defs["BiSTools:bosses"].page
    ok((farm.text(2) or "") ~= "" or #farm.rows(2) > 0, "an empty SPOTS says why") ok((bosses.text(2) or "") ~= "" or #bosses.rows(2) > 0, "an empty QUESTS too")
    D.page, D.defs["BiSTools:farm"].tab = was[1], was[2]
  end
  -- the store's look into Messages: the pretend people on the picture, never the real ones
  do
    local f, who = ids["phone-store-messages"].Stage(), nil
    for _, x in ipairs(f and D.storeLive().pieces or {}) do if x:IsShown() and x.kind == "row" and x.a.said == "Test Friend" then who = true end end
    ok(who, "pretend people in the store's picture of Messages") ST.Clear()
  end
  -- A FEW WALLS ARE ENOUGH HERE (all are one stage), every other picture is taken
  local walls, todo = 0, {}
  for _, s in ipairs(list) do if s.id:find("^wall%-") then walls = walls + 1 end if not s.id:find("^wall%-") or walls <= 3 then todo[#todo + 1] = s end end
  D.Store() D.Mine()
  local was, live = copy(_G.BiSToolsDB), D.LiveNow()
  local bad = {}
  -- EVERY ROW'S WORDS FIT (25 Dec 2026: the probe found seven cut lines on Arn's phone): the page drawn again with the real letters' widths, each row's
  -- words against the room up to the word at its right, its key or the ">". Rows of two lines without a line under them wrap; `dots` = may end in "...".
  local widths, rows = dofile("../BiSTheme/dev/widths.lua"), 0
  local function answers(o) return widths(o:GetText(), o.px or 11) end
  local function measure(id)
    local new
    for _, w in ipairs(D.frame.pieces) do
      for _, k in ipairs({ "a", "b", "c", "v" }) do local fs = w[k] if fs and fs.GetUnboundedStringWidth ~= answers then fs.GetUnboundedStringWidth, fs.fitKey, fs.lineKey, new = answers, nil, nil, true end end
    end
    if new then D.Paint() end
    for _, w in ipairs(D.frame.pieces) do
      if w:IsShown() and w.kind == "row" and w.a and w.b and not w.tall and not w.iconRow and not w.bubble and not w.a.wraps then
        rows = rows + 1
        local x = w.room or w.picOn and (w.sub and (D.Shape().group and 41 or 36) or w.picBig and (D.Shape().group and 35 or 31)) or w.flush and 8 or 24
        local room = w:GetWidth() - x - (w.keys and 62 or w.chip and w.chip + 5 or 6) - answers(w.b) - 6
        if answers(w.a) > room then bad[#bad + 1] = id .. ": cut: " .. w.a:GetText() end
        if w.sub and not w.c.dots and answers(w.c) > room then bad[#bad + 1] = id .. ": cut: " .. w.c:GetText() end
      end
    end
  end
  for _, s in ipairs(todo) do
    local fine, f, why = pcall(s.Stage)
    if not (fine and f) then bad[#bad + 1] = s.id .. ": " .. tostring(fine and why or f)
    else
      if not f:IsVisible() then bad[#bad + 1] = s.id .. ": not in sight" end
      if type(s.Check()) ~= "table" then bad[#bad + 1] = s.id .. ": no check" end
      if f == D.frame and not D.Locked() then measure(s.id) end
      if s.id == "phone-app-messages-1" or s.id == "phone-app-messages" then
        local seen for _, w in ipairs(D.frame.pieces) do if w:IsShown() and w.a and tostring(w.a.said or w.a:GetText()):find("Longname") then seen = true end end
        ok(seen, "Messages: the people who do not exist") end
      if s.id == "phone-card-job" then ok(D.ring and D.ring.title == "Scholomance", "the job's card is up") end
      if s.id == "phone-list" then ok(D.listOpen and #D.notes == 8, "the list is down, its pretend notes in it") end
      if s.id == "phone-look-glass-light-home" then ok(D.Theme().key == "glass" and D.IsDay(), "in the look it says") end
      if s.id == "phone-locked" then ok(D.Locked(), "locked") end
      if s.id == "phone-folded" then ok(f == D.foot, "folded: the header") end
    end
    s.Clear()
    if #ST.kept > 0 or #ST.shown > 0 then bad[#bad + 1] = s.id .. ": not all put back" end
    if D.locked or D.ring or D.listOpen or D.lives.studio then bad[#bad + 1] = s.id .. ": left something behind" end
    if D.frame:IsShown() or D.foot and D.foot:IsShown() then bad[#bad + 1] = s.id .. ": the phone stayed" end
  end
  ok(#bad == 0, #todo .. " pictures stand and go again", table.concat(bad, "  |  "):sub(1, 1500))
  ok(rows > 200, "the rows were measured", rows)
  for _, w in ipairs(D.frame.pieces) do for _, k in ipairs({ "a", "b", "c", "v" }) do local fs = w[k] if fs and fs.GetUnboundedStringWidth == answers then fs.GetUnboundedStringWidth, fs.fitKey, fs.lineKey = nil, nil, nil end end end
  local d = diff(was, _G.BiSToolsDB, "db", 0)
  ok(not d, "nothing of yours is changed by any of them", d)
  ok(D.LiveNow() == live and #D.notes == 0, "nothing left in the pill or the list")
  -- LOCKED BEFORE, LOCKED AFTER
  D.Show() D.Lock() D.LockRest()
  ids["phone-home"].Stage() ok(not D.Locked(), "a locked phone opens for the picture") ST.Clear()
  ok(D.Locked() and D.frame:IsShown(), "and is locked again") D.Unlock(true) D.Close()
  -- NOT IN A FIGHT, NOT OVER A REAL CARD
  W.combat = true local f, why = ids["phone-home"].Stage() ok(not f and why == "in a fight", "never in a fight", why) ST.Clear() W.combat = false
  D.ring = { id = "real" } f, why = ids["phone-card-call"].Stage() ok(not f and why == "a real card is up" and D.ring.id == "real", "a real card is not covered", why) D.ring = nil ST.Clear()

  -- THE LOOK AT THE WORDS, on frames made up here
  local function word(text, l, r, t, b, o)
    o = o or {}
    local x = { GetObjectType = function() return "FontString" end, IsVisible = function() return not o.gone end, GetAlpha = function() return 1 end, GetText = function() return text end,
      GetLeft = function() return l end, GetRight = function() return r end, GetTop = function() return t end, GetBottom = function() return b end,
      GetStringWidth = function() return o.w or r - l end, GetStringHeight = function() return t - b end, GetJustifyH = function() return o.how or "LEFT" end, IsTruncated = function() return o.cut end, dots = o.dots }
    return x
  end
  local function box(regions, kids, clip)
    return { GetRegions = function() return unpack(regions) end, GetChildren = function() return unpack(kids or {}) end, IsVisible = function() return true end, GetEffectiveAlpha = function() return 1 end,
      GetEffectiveScale = function() return 1 end, GetLeft = function() return 0 end, GetRight = function() return 200 end, DoesClipChildren = function() return clip end }
  end
  local function said(...) return table.concat(P.Audit(...), " / ") end
  ok(said(box({ word("one", 10, 60, 100, 88), word("two", 70, 120, 100, 88) })) == "", "side by side: nothing to say")
  ok(said(box({ word("a long name", 10, 60, 100, 88, { cut = true }) })):find('^cut: "a long name"$'), "a cut word")
  ok(said(box({ word("their words", 10, 60, 100, 88, { cut = true, dots = true }) })) == "", "somebody's own words in a list may end in dots")
  ok(said(box({ word("too far", 150, 220, 100, 88) })):find("^outside"), "one that stands out of the phone")
  ok(said(box({ word("one", 10, 60, 100, 88) }, { box({ word("two", 40, 90, 98, 86) }) })):find("^over each other"), "two over each other, on two frames")
  ok(said(box({ word("one", 10, 190, 100, 88, { w = 30 }), word("two", 100, 190, 100, 88, { w = 30, how = "RIGHT" }) })) == "", "wide boxes, short words: they do not touch")
  ok(said(box({ word("one", 10, 60, 100, 88), word("gone", 10, 60, 100, 88, { gone = true }) })) == "", "a hidden one does not count")
  ok(said(box({ word("the foot", 10, 60, 100, 88) }, { box({ word("a row under it", 10, 60, 100, 88) }, nil, true) })) == "", "a list slides under what is round it: cut there on purpose")
  local name = word("Dormant Heart of the Mountain", 10, 60, 100, 88, { cut = true })
  local item = box({ name }) item.bagItem = { 0, 1 }
  ok(said(item):find("cut: ", 1, true), "a line of an item's row still may not be cut") item.a = name
  ok(said(item) == "", "an item's name: the game's tooltip says it whole")
  local look, was2 = box({ word("under the picture", 10, 60, 100, 88, { cut = true }) }), D.storeLive
  local store = box({ word("Others see: nothing", 10, 60, 100, 88) }, { look })
  ok(said(store):find("over each other", 1, true) and said(store):find("cut: ", 1, true), "two over each other in the store")
  D.storeLive = function() return { cut = look } end
  ok(said(store) == "", "but the look into an app is not looked at: most of it lies cut off, and its own page is")
  D.storeLive = was2
  for k, v in pairs(on) do R:SetEnabled(k, v) end
  W.combat = combat
end
