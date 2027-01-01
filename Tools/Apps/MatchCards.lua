--[[
  BiSTools / Tools / Apps / MatchCards.lua - THE MATCH CARDS DRAWN (30 Dec 2026): the BG app's MATCH tab. Who and what: Tools/MatchCards.lua (MC).
  One stage (DP.Match.stage) for the phone's picture (D.HERO.match, a drawer of our own beside the kit's): three cards of your side, one line, three
  of theirs. The faces ROLL like a slot machine, the MVP's reel last; then the MVP's card grows, the bodies cheer or cry, the crowd's grey numbers
  climb and the real votes come in gold. A press anywhere while it rolls = there at once. A press on a card = your vote; again = what to do with them.
  THE BODIES: somebody in sight = as they are (SetUnit), else a body of their class and race. A model keeps its legs out of sight: the card's own
  ground comes up over them. A model that was hidden is asked for again at every showing (docs/solved.md).
  LEAN: one OnUpdate, only while something rolls or the crowd counts; nothing after it.
]]
local _, NS = ...
local DP, MC, RC = NS.DeckPages, NS.MatchCards, NS.Recap
if not (DP and DP.App and MC) then return end
local D = BiSTheme and BiSTheme.Deck
local R = NS.Registry
local MD = {}
DP.Match = MD
local ID, TAB = "BiSTools:tool-bg", 3
MD.TAB = TAB
MD.FIRST, MD.EACH, MD.LONG, MD.RATE = 1.1, 0.32, 1.3, 9      -- s till the first reel stands, each next one, the MVP's extra; faces a second
MD.GROW, MD.GROW_SECS = 1.14, 0.3                            -- the MVP's card, and how long it takes to get there
MD.STEP, MD.STEPS = 0.3, 22                                  -- the crowd: a pull every so many s, so many pulls
MD.ZOOM, MD.GAP, MD.MID, MD.SAY = 0.6, 5, 22, 16             -- how near the camera, the room between cards, the line between the sides, the line at the foot
MD.WORDS = 46                                                -- a card narrower than this has no words on it
MD.CHEER, MD.CRY, MD.FLEX, MD.CLAP = 68, 77, 82, 80          -- the client's own emote animations
MD.CROWD = { "The crowd goes wild for", "The crowd stamps its feet for", "The crowd throws flowers at", "The crowd chants the name of" }
MD.SIDE = { [true] = { { 0.09, 0.17, 0.29 }, { 0.30, 0.55, 1.00 } }, [false] = { { 0.28, 0.12, 0.12 }, { 0.91, 0.27, 0.24 } } }      -- art (a team's own colours)
MD.GOLD, MD.STAR = { 1, 0.79, 0.30 }, "Interface\\TargetingFrame\\UI-RaidTargetingIcon_1"      -- art
local floor, max, min = math.floor, math.max, math.min
local function call(o, name, ...) if o and o[name] then return pcall(o[name], o, ...) end end

-- ONE CARD ------------------------------------------------------------------------------------------------------------------------------------
local function pose(c)
  call(c.body, "SetPortraitZoom", MD.ZOOM)
  call(c.body, "SetFacing", 0)
  if c.anim then call(c.body, "SetAnimation", c.anim) end
end
local function loaded(c)
  local ok, f = call(c.body, "GetModelFileID")
  return ok and type(f) == "number" and f > 0
end
local function card(st)
  local c = CreateFrame("Button", nil, st)
  c:RegisterForClicks("LeftButtonUp")
  c.rim = D.Rounded(c, "BACKGROUND", 8)
  c.ground = D.Rounded(c, "BORDER", 7, 2)
  c.reel = CreateFrame("Frame", nil, c)                      -- the faces that go by, cut at its edge
  c.reel:SetPoint("TOPLEFT", c, "TOPLEFT", 3, -3) c.reel:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -3, 3)
  if c.reel.SetClipsChildren then c.reel:SetClipsChildren(true) end
  c.a, c.b = c.reel:CreateTexture(nil, "ARTWORK"), c.reel:CreateTexture(nil, "ARTWORK")
  local ok, m = pcall(CreateFrame, "PlayerModel", nil, c)
  c.body = ok and m or nil
  if c.body then
    c.body:SetPoint("TOPLEFT", c.reel, "TOPLEFT", 0, 0) c.body:SetPoint("BOTTOMRIGHT", c.reel, "BOTTOMRIGHT", 0, 0)
    c.body:EnableMouse(false)
    c.body:SetScript("OnModelLoaded", function() pose(c) end)
  end
  c.over = CreateFrame("Frame", nil, c)
  c.over:SetAllPoints(c.reel)
  c.fade = c.over:CreateTexture(nil, "BACKGROUND")
  c.name, c.said = c.over:CreateFontString(nil, "OVERLAY"), c.over:CreateFontString(nil, "OVERLAY")
  c.said:SetPoint("BOTTOM", c.over, "BOTTOM", 0, 3) c.name:SetPoint("BOTTOM", c.over, "BOTTOM", 0, 16)
  c.name:SetWordWrap(false) c.said:SetWordWrap(false)
  c.votes = c.over:CreateTexture(nil, "BORDER")
  c.star = c.over:CreateTexture(nil, "ARTWORK")
  c.star:SetTexture(MD.STAR) c.star:SetSize(11, 11)
  c.real, c.crowd, c.tag = c.over:CreateFontString(nil, "OVERLAY"), c.over:CreateFontString(nil, "OVERLAY"), c.over:CreateFontString(nil, "OVERLAY")
  c.real:SetPoint("TOPRIGHT", c.over, "TOPRIGHT", -3, -3)
  c.star:SetPoint("RIGHT", c.real, "LEFT", -2, 0)
  c.tag:SetPoint("TOPLEFT", c.over, "TOPLEFT", 3, -3)
  c.votes:SetPoint("TOPRIGHT", c.over, "TOPRIGHT", 0, 0)
  c:SetScript("OnClick", function() MD.Press(c.who and c.who.name) end)
  c:SetScript("OnEnter", function() if GameTooltip and c.who and not (MD.stage.run and not MD.stage.run.landed) then GameTooltip:SetOwner(c, "ANCHOR_RIGHT") GameTooltip:SetText(MD.TipWords(c.who)) GameTooltip:Show() end end)
  c:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
  return c
end
--- Who voted stands under the mouse.
function MD.TipWords(who)
  local n, list = MC.Votes(who.name)
  return who.name .. "\n" .. (who.full and who.full .. "\n" or "") .. who.why .. (n > 0 and MC.Get("vote") ~= "crowd" and "\nVotes: " .. table.concat(list, ", ", 1, min(n, 8)) .. (n > 8 and " and " .. n - 8 .. " more" or "") or "")
end
--- A flat face for the reel: their body's portrait, else their class's sign.
local function face(t, who)
  if t.who == who then return end
  t.who = who
  local d = MC.Display(who)
  if d and SetPortraitTextureFromCreatureDisplayID and pcall(SetPortraitTextureFromCreatureDisplayID, t, d) then t:SetTexCoord(0, 1, 0, 1) return end
  t:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
  local k = CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[who.class or ""]
  if k then t:SetTexCoord(k[1], k[2], k[3], k[4]) else t:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark") t:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
end
--- The unit somebody of your side is, if they stand in sight.
local function unitOf(who)
  if not who.guid or not UnitTokenFromGUID then return nil end
  local ok, u = pcall(UnitTokenFromGUID, who.guid)
  if not ok or (issecretvalue and issecretvalue(u)) or type(u) ~= "string" then return nil end
  local fine, seen = pcall(UnitIsVisible, u)
  return fine and not (issecretvalue and issecretvalue(seen)) and seen and u or nil
end
--- Their body on the card; asked again while it has not come (once a paint, a few times).
local function dress(c)
  local who, m = c.who, c.body
  if not m then return end
  if D.ModelAway and D.ModelAway() then m:Hide() c.on = nil return end
  m:Show()
  if c.on == who then
    if loaded(c) or c.tries >= 6 then return end
  else c.on, c.tries = who, 0 end
  c.tries = c.tries + 1
  call(m, "ClearModel")
  local u, d = unitOf(who), MC.Display(who)
  if u and call(m, "SetUnit", u) then c.kept = u
  elseif d then call(m, "SetDisplayInfo", d) end
  pose(c)
end

-- THE STAGE -------------------------------------------------------------------------------------------------------------------------------------
local function stage()
  if MD.stage then return MD.stage end
  local st = CreateFrame("Frame", nil, UIParent)
  MD.stage = st
  st:Hide()
  st.cards = {}
  for i = 1, 6 do st.cards[i] = card(st) end
  st.mid, st.say = st:CreateFontString(nil, "OVERLAY"), st:CreateFontString(nil, "OVERLAY")
  st.say:SetPoint("BOTTOM", st, "BOTTOM", 0, 1)
  st:SetScript("OnHide", function() for _, c in ipairs(st.cards) do c.on = nil end end)
  return st
end
--- Where the six stand. k = how far the MVP's card has grown (0..1). The rows lean on the line between them, so a bigger card grows outward.
function MD.Lay(k)
  local st = MD.stage
  local W, H = st.w, st.h
  local big = 1 + (MD.GROW - 1) * k
  local rowH = floor((H - MD.MID - MD.SAY - 4) / 2)
  local w = floor(min((W - 2 * MD.GAP) / (2 + MD.GROW), rowH / MD.GROW * 0.78))
  local h = floor(min(rowH / MD.GROW, w * 1.6))
  local top = floor((H - MD.SAY - MD.MID - 2 * h * MD.GROW) / 2 + h * MD.GROW)      -- (the line's upper edge, from the top)
  local n = { 0, 0 }
  for _, c in ipairs(st.cards) do if c.who then n[c.row] = n[c.row] + (c.who.best and big or 1) end end
  local x, count = {}, { 0, 0 }
  for _, c in ipairs(st.cards) do if c.who then count[c.row] = count[c.row] + 1 end end
  for r = 1, 2 do x[r] = (W - n[r] * w - max(0, count[r] - 1) * MD.GAP) / 2 end
  for _, c in ipairs(st.cards) do
    if c.who then
      local g = c.who.best and big or 1
      c:SetSize(w * g, h * g)
      c:ClearAllPoints()
      if c.row == 1 then c:SetPoint("BOTTOMLEFT", st, "TOPLEFT", x[1], -top) else c:SetPoint("TOPLEFT", st, "TOPLEFT", x[2], -(top + MD.MID)) end
      x[c.row] = x[c.row] + w * g + MD.GAP
      c.rim:Fit() c.ground:Fit()
      c.cw, c.ch = w * g - 6, h * g - 6
      c.name:SetWidth(c.cw) c.said:SetWidth(c.cw)
      c.a:SetSize(c.cw, c.cw) c.b:SetSize(c.cw, c.cw)
      c.fade:ClearAllPoints()
      c.fade:SetPoint("BOTTOMLEFT", c.over, "BOTTOMLEFT", 0, 0) c.fade:SetPoint("TOPRIGHT", c.over, "BOTTOMRIGHT", 0, floor(c.ch * 0.62))
      MD.Reel(c, c.pos or 0)
    end
  end
  st.mid:ClearAllPoints()
  st.mid:SetPoint("CENTER", st, "TOP", 0, -(top + MD.MID / 2))
  st.k = k
end
--- The reel `pos` faces before its end (0 = their own face).
function MD.Reel(c, pos)
  c.pos = pos
  local i = floor(pos)
  local off = (pos - i) * c.ch
  local list = c.mates
  face(c.a, list[(c.nth - 1 + i) % #list + 1])
  face(c.b, list[(c.nth + i) % #list + 1])
  c.a:SetPoint("CENTER", c.reel, "CENTER", 0, 4 - off)
  c.b:SetPoint("CENTER", c.reel, "CENTER", 0, 4 - off + c.ch)
end
--- It stands: the body comes out of the reel (the flat face stays where there is none).
local function stand(c, on)
  c.still = on
  local out = on and c.body and loaded(c)
  if c.body then c.body:SetAlpha(out and 1 or 0) end
  c.reel:SetAlpha(out and 0 or 1)
  c.name:SetAlpha(on and 1 or 0) c.said:SetAlpha(on and 1 or 0)      -- (a name under a face that still rolls would tell)
end
local function tint(fs, t) fs:SetTextColor(t[1], t[2], t[3], 1) end
local WHITE, GREY = { 1, 1, 1 }, { 0.72, 0.72, 0.75 }       -- art (words on a card, dark in every look)
local function votes(c)
  local m, show = MC.last, MC.Get("vote")
  local real = show ~= "crowd" and MC.Votes(c.who.name) or 0
  local crowd = show ~= "real" and m.crowd and m.crowd[c.who.name] or 0
  D.Kit.say(c.real, real > 0 and tostring(real) or "", 13, "gold", "RIGHT") tint(c.real, MD.GOLD)
  c.star:SetShown(real > 0)
  c.crowd:ClearAllPoints()
  if real > 0 then c.crowd:SetPoint("TOPRIGHT", c.real, "BOTTOMRIGHT", 0, -1) else c.crowd:SetPoint("TOPRIGHT", c.over, "TOPRIGHT", -3, -3) end
  D.Kit.say(c.crowd, crowd > 0 and tostring(crowd) or "", 11, "ink2", "RIGHT") tint(c.crowd, GREY)
  c.votes:SetShown(real > 0 or crowd > 0)
  c.votes:SetSize(real > 0 and 30 or 26, (real > 0 and 16 or 0) + (crowd > 0 and 14 or 0) + 3)
  local mine = MC.mine == c.who.name
  local s = MD.SIDE[c.who.us]
  local r = mine and WHITE or (c.who.best and MD.stage.crowned) and MD.GOLD or s[2]
  c.rim:SetColorTexture(r[1], r[2], r[3], (mine or c.who.best and MD.stage.crowned) and 1 or 0.7)
end
local function crown(on)
  MD.stage.crowned = on
  for _, c in ipairs(MD.stage.cards) do
    if c.who then D.Kit.say(c.tag, on and c.who.best and "MVP" or "", 11, "gold", "LEFT") tint(c.tag, MD.GOLD) votes(c) end
  end
end
local function emote(c, on)
  local how, m = MC.Get("emote"), MC.last
  local id = 0
  if on and (how == "yes" or how == "mvp" and c.who.best) then
    id = c.who.best and MD.stage.crowned and MD.FLEX or m.won == nil and MD.CLAP or (m.won == c.who.us) and MD.CHEER or MD.CRY
  end
  if c.anim ~= id then c.anim = id call(c.body, "SetAnimation", id) end
end
function MD.Says(words) local st = MD.stage if st then st.words = words D.Kit.fit(st.say, words or "", { 12, 11, 10 }, "ink2", "CENTER", (st.w or 240) - 6) end end

-- IT ROLLS --------------------------------------------------------------------------------------------------------------------------------------
local function ease(x)
  if x >= 1 then return 1 end
  return 1 - (1 - x) ^ 2.6 + math.sin(max(0, (x - 0.8) / 0.2) * math.pi) * 0.012      -- (a breath over the mark, and back)
end
function MD.Run()
  local st, m = MD.stage, MC.last
  m.spun, m.crowd = true, {}
  local run = { t = 0, reels = {}, step = 0 }
  local how = MC.Get("spin")
  local order = {}
  for _, c in ipairs(st.cards) do if c.who and not (how == "long" and c.who.best) then order[#order + 1] = c end end
  for _, c in ipairs(st.cards) do if c.who and how == "long" and c.who.best then order[#order + 1] = c end end
  st.run = run
  crown(false)
  for i, c in ipairs(order) do
    local secs = how == "none" and 0 or MD.FIRST + (how == "all" and 0 or (i - 1) * MD.EACH) + (how == "long" and c.who.best and MD.LONG or 0)
    run.reels[i] = { c = c, secs = secs, n = floor(secs * MD.RATE + 0.5) }
    stand(c, false) emote(c, false)
    MD.Reel(c, run.reels[i].n)
    run.over = max(run.over or 0, secs)
  end
  MD.Lay(0)
  MD.Says(nil)
  st:SetScript("OnUpdate", MD.Tick)
end
--- Everything stands: the MVP is told, the bodies move, the crowd starts to count.
function MD.Landed()
  local st, run = MD.stage, MD.stage.run
  for _, r in ipairs(run.reels) do if not r.done then r.done = true MD.Reel(r.c, 0) end stand(r.c, true) end
  run.landed = run.t
  crown(true)
  for _, r in ipairs(run.reels) do emote(r.c, true) end
  local b = MC.Best()
  if b then MD.Says(MC.Short(b.name) .. ": " .. b.why) end
end
local function pull(m)
  local st = MD.stage
  local most
  for _ = 1, 3 do
    local i = math.random(#m.cards + 2)                      -- (the MVP is pulled a little more often; it changes nothing else)
    local who = i > #m.cards and MC.Best() or m.cards[i]
    if who then m.crowd[who.name] = (m.crowd[who.name] or 0) + math.random(4) most = who end
  end
  for _, c in ipairs(st.cards) do if c.who then votes(c) end end
  return most
end
function MD.Tick(st, el)
  local run, m = st.run, MC.last
  if not (run and m) or st.m ~= m then st:SetScript("OnUpdate", nil) return end      -- (another match came in: the next paint deals its cards)
  run.t = run.t + min(el or 0, 0.1)
  if not run.landed then
    for _, r in ipairs(run.reels) do
      if not r.done then
        local x = run.t / max(0.001, r.secs)
        if x >= 1 then r.done = true MD.Reel(r.c, 0) stand(r.c, true) emote(r.c, not r.c.who.best) else MD.Reel(r.c, max(0, r.n * (1 - ease(x)))) end
      end
    end
    if run.t >= run.over then MD.Landed() end
    return
  end
  local g = min(1, (run.t - run.landed) / MD.GROW_SECS)
  if st.k ~= g then MD.Lay(BiSTheme.Motion and g < 1 and BiSTheme.Motion.Out(g) or g) st.k = g end
  local at = floor((run.t - run.landed - 1.2) / MD.STEP)
  if at > run.step then
    run.step = at
    if MC.Get("vote") ~= "real" and at <= MD.STEPS then
      local who = pull(m)
      if who and at % 5 == 0 and not run.heard then MD.Says(MD.CROWD[at / 5 % #MD.CROWD + 1] .. " " .. MC.Short(who.name) .. ".") end
      run.heard = nil
    end
  end
  if at >= MD.STEPS then MD.Rest() end
end
--- All said: nothing runs any more.
function MD.Rest()
  local st = MD.stage
  st.run = nil
  st:SetScript("OnUpdate", nil)
  MD.Lay(1)
  for _, c in ipairs(st.cards) do if c.who then emote(c, false) end end
end
--- A press while it rolls: there at once.
function MD.Skip()
  local run = MD.stage and MD.stage.run
  if not run or run.landed then return false end
  run.t = run.over
  MD.Landed()
  return true
end
MC.OnNews = function()
  local st, n = MD.stage, MC.news
  if not (st and st:IsShown() and n) then return end
  if st.run then st.run.heard = true end
  MD.Says(MC.Short(n.who) .. " votes for " .. MC.Short(n.name) .. ".")
end

-- THE KIT'S DOOR -----------------------------------------------------------------------------------------------------------------------------------
local function draw(w, o)
  local st, m = stage(), MC.last
  if not m then st:Hide() return end
  if st.w ~= o.w or st.h ~= o.h or st.m ~= m or st.dealt ~= m.cards then
    if st.m ~= m or st.dealt ~= m.cards then
      if st.run then st.run = nil st:SetScript("OnUpdate", nil) end
      local nth, side = { 0, 0 }, { {}, {} }
      for i, c in ipairs(st.cards) do
        local who = m.cards[i]
        c.who = who
        c:SetShown(who ~= nil)
        if who then
          c.row = who.us and 1 or 2
          nth[c.row] = nth[c.row] + 1
          c.nth, c.mates = nth[c.row], side[c.row]
          c.mates[c.nth] = who
          c.on, c.anim, c.pos = nil, 0, 0
          local s = MD.SIDE[who.us][1]
          c.ground:SetColorTexture(s[1], s[2], s[3], 1)
          c.fade:SetColorTexture(1, 1, 1, 1)
          if not (c.fade.SetGradient and CreateColor and pcall(c.fade.SetGradient, c.fade, "VERTICAL", CreateColor(s[1], s[2], s[3], 1), CreateColor(s[1], s[2], s[3], 0))) then c.fade:SetColorTexture(s[1], s[2], s[3], 0.5) end
          c.votes:SetColorTexture(s[1] * 0.4, s[2] * 0.4, s[3] * 0.4, 0.85)
        end
      end
      st.m, st.dealt, st.crowned, st.words = m, m.cards, true, nil
    end
    st.w, st.h = o.w, o.h
    st:SetParent(w)
    st:ClearAllPoints()
    st:SetPoint("TOPLEFT", w, "TOPLEFT", 0, 0)
    st:SetSize(o.w, o.h)
    MD.Lay(st.run and (st.run.landed and st.k or 0) or 1)
  end
  if st:GetParent() ~= w then st:SetParent(w) st:ClearAllPoints() st:SetPoint("TOPLEFT", w, "TOPLEFT", 0, 0) end
  st.w_ = w
  local L = (w.GetFrameLevel and w:GetFrameLevel() or 1) + 1
  if st.level ~= L then
    st.level = L
    st:SetFrameLevel(L)
    for _, c in ipairs(st.cards) do c:SetFrameLevel(L + 1) c.reel:SetFrameLevel(L + 2) if c.body then c.body:SetFrameLevel(L + 3) end c.over:SetFrameLevel(L + 4) end
  end
  st:Show()
  for _, c in ipairs(st.cards) do
    if c.who then
      local room = c.cw - 4
      local small = c.cw < MD.WORDS                          -- (the smallest phone: faces only, the words are under the mouse)
      c.name:SetShown(not small) c.said:SetShown(not small) c.fade:SetShown(not small)
      D.Kit.fit(c.name, MC.Short(c.who.name), { 13, 12, 11, 10 }, "ink", "CENTER", room)
      local k = RAID_CLASS_COLORS and RAID_CLASS_COLORS[c.who.class or ""]
      if k then c.name:SetTextColor(k.r, k.g, k.b, 1) else tint(c.name, WHITE) end
      D.Kit.fit(c.said, c.who.said, { 11, 10 }, "ink", "CENTER", room) tint(c.said, WHITE)
      dress(c)
    end
  end
  local won = m.won == nil and "Over" or m.won and "Won" or "Lost"
  D.Kit.fit(st.mid, won .. (m.map and ", " .. m.map or "") .. (m.secs and m.secs >= 60 and ", " .. floor(m.secs / 60 + 0.5) .. " min" or ""), { 14, 13, 12, 11, 10 }, m.won == false and "ink2" or "gold", "CENTER", o.w - 6)
  if not m.spun then MD.Run() elseif not st.run then crown(true) for _, c in ipairs(st.cards) do if c.who then stand(c, true) end end else for _, c in ipairs(st.cards) do if c.who then votes(c) if c.still then stand(c, true) end end end end
  if not st.words and not st.run then local b = MC.Best() MD.Says(b and MC.Short(b.name) .. ": " .. b.why) end
  w.aloud = "Match cards, " .. won
end
--- The pieces of a page are used again for another: our stage goes when its piece is somebody else's.
function MD.After()
  local st = MD.stage
  if st and st:IsShown() and not (st.w_ and st.w_.heroArt == "match" and st.w_.kind == "hero") then st:Hide() end
end
function MD.Arm()
  if not (D and D.HERO) then return false end
  D.HERO.match = draw
  if not MD.armed and hooksecurefunc then MD.armed = true hooksecurefunc(D, "Paint", MD.After) end
  return true
end
MD.Arm()

-- PRESSES -----------------------------------------------------------------------------------------------------------------------------------------
--- One press = your vote (while votes count), the next = what you can do with them.
function MD.Press(name)
  local who = name and MC.Card(name)
  if not who then return end
  if MD.Skip() then return end
  if MC.VotesOpen() and MC.mine ~= name and MD.sel ~= name then
    MD.sel = nil
    MC.Vote(name)
    MD.Says("Your vote goes to " .. MC.Short(name) .. ". Press again for more.")
  else
    MD.sel = MD.sel ~= name and name or nil
    MD.Says(MD.sel and MC.Short(name) .. ": " .. who.why or nil)
  end
  for _, c in ipairs(MD.stage.cards) do if c.who then votes(c) end end
  D.Dirty()
end
local function me(name) local ok, n = pcall(UnitName, "player") return ok and type(n) == "string" and not (issecretvalue and issecretvalue(n)) and MC.Short(n) == MC.Short(name) end
function MD.Invite(name)
  if InCombatLockdown and InCombatLockdown() then return false end
  return (pcall(C_PartyInfo and C_PartyInfo.InviteUnit or InviteUnit, name))
end
function MD.Rival(who)
  local db = R:DBFor(R:Get("recap"))
  local on = RC.ToggleRival(db, { player = true, title = who.name, class = who.class, key = who.guid })
  local r = on and RC.Rivals(db)[who.name]
  if r then r.bg = nil end                                   -- (picked off a card, after the match: kept, not for a match that is over)
  return on
end

-- THE TAB -------------------------------------------------------------------------------------------------------------------------------------------
function MD.Hero() return MC.last and { art = "match", share = 1 } or nil end
function MD.Text() return not MC.last and "After a battleground the best three of each side stand here, and the MVP. Nothing to show yet: see how it looks with six made-up people." or nil end
function MD.Spin() local m = MC.last if m then m.spun = nil MD.sel = nil D.Dirty() end end
function MD.Keys()
  local m = MC.last
  if not m then return { { word = "SHOW ME", tip = "Six made-up people", fn = function() MC.ShowMe(true) end } } end
  local who = MD.sel and MC.Card(MD.sel)
  if who and not m.pretend and not me(who.name) then
    if not who.us then
      local on = RC.Rivals(R:DBFor(R:Get("recap")))[who.name]
      return { { word = on and "NOT A RIVAL" or "RIVAL", tip = who.name, fn = function() MD.Rival(who) end } }
    end
    local _, pal = RC.PalNamed(R:DBFor(R:Get("recap")), who.name)
    return { { word = "WHISPER", tip = who.name, fn = function() NS.Messages.Start(who.name) end }, { word = "INVITE", tip = who.name, fn = function() MD.Invite(who.name) end },
      { word = pal and "NOT A PAL" or "PAL", tip = who.name, fn = function() RC.PalByName(R:DBFor(R:Get("recap")), who.name) end } }
  end
  local out = { { word = "SPIN", tip = "Once more", fn = MD.Spin } }
  if m.pretend then out[2] = { word = "DONE", tip = "Away with the made-up six", fn = function() MC.ShowMe(false) end } end
  return out
end
function DP.OpenMatch()
  if not (D and D.defs and D.defs[ID] and DP.IsOn() and MC.last) then return false end
  MD.sel = nil
  D.defs[ID].tab = TAB
  return D.Open(ID)
end

-- ITS SWITCHES (the BG tool's settings) -----------------------------------------------------------------------------------------------------------------
MD.ROWS = {
  { "open", "after a battleground", "The match cards: by themselves once the match is over (never in a fight), only when you press the black pill, or never." },
  { "spin", "how the reels stop", "The MVP's reel goes on alone for a moment, all six stop together, or nothing spins." },
  { "vote", "votes on the cards", "Real votes are gold and come from people in your group with BiS>OS. The crowd is made up: grey, without names, and it decides nothing." },
  { "emote", "who cheers", "The bodies on the cards cheer, cry or flex. Nobody's real character does anything." },
  { "how", "who gets a card", "A job each: most kills, most healing, most for the goals of the match. Or the three who did the most in all." },
  { "mvp", "how many MVPs", "One of all six, or one on each side. The numbers decide it." },
}
do
  local tool = R:Get("bg")
  for _, r in ipairs(tool and tool.options and MD.ROWS or {}) do
    local key, list, words = r[1], MC.PICKS[r[1]], {}
    for i, o in ipairs(list) do words[i] = o[2] end
    tool.options[#tool.options + 1] = { kind = "seg", label = r[2], help = r[3], group = "Match cards", values = words,
      get = function() for _, o in ipairs(list) do if o[1] == MC.Get(key) then return o[2] end end end,
      set = function(_, v) for _, o in ipairs(list) do if o[2] == v then MC.Set(key, o[1]) end end end }
  end
end
