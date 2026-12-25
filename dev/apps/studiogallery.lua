-- dev/apps/studiogallery.lua - the pictures for the store page (25 Dec 2026, Core/StudioGallery.lua): every one stands on its place, as big as it says, with words
-- beside it and nobody real in it, and everything is as it was after.
return function(H)
  local ok, NS, R, W = H.ok, H.NS, H.R, H.W
  local D, ST, G = BiSTheme.Deck, NS.Studio, NS.Studio.Gallery
  local keepUI = rawget(_G, "UIParent")                    -- (the suite has none here; the client always does)
  _G.UIParent = keepUI or CreateFrame("Frame")
  if not (UIParent.GetWidth and (UIParent:GetWidth() or 0) > 0) then UIParent:SetSize(2415, 1358) end
  local combat, had = W.combat, R:Enabled("deck")
  W.combat = false
  R:SetEnabled("deck", true)
  D.Unlock(true) D.ring, D.listOpen = nil, nil
  for id in pairs(D.lives) do D.lives[id] = nil end
  D.page = "home" D.Close()
  local function flat(v, out, path, deep)
    if type(v) ~= "table" or deep > 9 then out[path] = tostring(v) return out end
    for k, x in pairs(v) do flat(x, out, path .. "." .. tostring(k), deep + 1) end
    return out
  end
  D.Store() D.Mine()
  local mineWas = D.Store().mine
  D.Mine().live.pretend = true      -- (somebody who used it: what is his must not be in the pictures)
  local real = D.store
  local was, words = flat(_G.BiSToolsDB, {}, "db", 0), {}
  local pages = {}
  for id, d in pairs(D.defs) do pages[id] = d.page end
  local list, bad = G.Shots(), {}
  ok(#list == 11 and #ST.Shots() > #list, "eleven pictures for the page, handed to the studio with the rest", #list)
  local function said(f, out, deep)                        -- every word on the phone's pieces
    for _, w in ipairs(f.pieces or {}) do if w:IsShown() then for _, k in ipairs({ "a", "b", "c", "e1", "e2" }) do local s = w[k] local t = s and s.GetText and s:GetText() if type(t) == "string" then out[#out + 1] = t end end end end
    return out
  end
  local people, pp = 0, ST.Phone.People
  ST.Phone.People = function(open, cast) people = people + (cast == G.CAST and 1 or -100) return pp(open, cast) end
  for _, s in ipairs(list) do
    local set = s.set
    ok(s.id:match("^gallery%-%d%d%-%l+$") and not s.probe and #s.caption < 300 and #set.head <= 28 and #set.sub <= 95 and set.brand == "BiS>OS", "its words fit: " .. s.id, #set.sub)
    ok(not (s.caption .. set.head .. set.sub):find("\226\128\148"), "no long dash: " .. s.id)
    local handler, err = geterrorhandler and geterrorhandler(), nil
    local fine, f, why = pcall(s.Stage)
    if not (fine and f) then bad[#bad + 1] = s.id .. ": " .. tostring(fine and why or f)
    else
      local p = f.point
      if not f:IsVisible() then bad[#bad + 1] = s.id .. ": not in sight" end
      if p[1] ~= "CENTER" or p[3] ~= "BOTTOMLEFT" then bad[#bad + 1] = s.id .. ": not on its place" end
      local uw, x = UIParent:GetWidth(), p[4] * D.Scale()
      local right = x > uw / 2
      if (set.side == "right") == right then bad[#bad + 1] = s.id .. ": the phone stands on its words" end
      if math.abs((D.Store().scale or 1) - (s.id:find("windows") and 1.45 or 1.75)) > 0.001 then bad[#bad + 1] = s.id .. ": not that big" end
      for id, d in pairs(D.defs) do if d.errors and d.errors ~= 0 and next(type(d.errors) == "table" and d.errors or {}) then bad[#bad + 1] = s.id .. ": an error in " .. id end end
      local all = table.concat(said(f, {}), " | ")
      if D.Mine().live.pretend then bad[#bad + 1] = s.id .. ": what is yours is in it" end
      if math.abs(D.H - 560) > 1 then bad[#bad + 1] = s.id .. ": not that tall " .. D.H end
      words[s.id:match("%d%d%-(%l+)")] = all
      if all:find("Test Friend") or all:find("Longname") then bad[#bad + 1] = s.id .. ": a test name on the page" end
      if s.id:find("windows") then
        local n = 0
        for id, x in pairs(D.winSurfs) do if x.frame:IsShown() then n = n + 1 end end
        ok(n == 2 and D.KindOf("BiSTools:tool-nav") == "bar" and D.KindOf("BiSTools:tool-messages") == "phone", "a second phone and a bar beside it", n)
      end
      if s.id:find("lock") then ok(D.Locked() and D.WallNow().key == "fire", "locked, the campfire on it") end
      if s.id:find("jobs") then ok(D.ring and D.ring.title == "Scholomance", "the job's card is up") end
    end
    s.Clear()
    if #ST.kept > 0 or #ST.shown > 0 or D.store ~= real then bad[#bad + 1] = s.id .. ": not all put back" end
    if D.locked or D.ring or D.frame:IsShown() or D.foot and D.foot:IsShown() then bad[#bad + 1] = s.id .. ": left something behind" end
    for _, x in pairs(D.winSurfs) do if x.frame:IsShown() then bad[#bad + 1] = s.id .. ": a window stayed" end end
    if math.abs(D.frame:GetScale() - D.Scale()) > 1e-6 then bad[#bad + 1] = s.id .. ": the phone kept its size" end
  end
  ST.Phone.People = pp
  ok(people == 4, "wherever people are seen, it is this cast", people)
  ok(#bad == 0, "every picture stands and goes again", table.concat(bad, "  |  "):sub(1, 1500))
  for id, d in pairs(D.defs) do if d.page ~= pages[id] then bad[#bad + 1] = id end end
  ok(#bad == 0, "every app has its own page back", table.concat(bad, " "))
  local now, d = flat(_G.BiSToolsDB, {}, "db", 0), nil
  for k, v in pairs(was) do if now[k] ~= v then d = k end end
  for k in pairs(now) do if was[k] == nil then d = k end end
  ok(not d, "nothing of yours is changed", d)
  ok(words.messages:find("15 agi", 1, true) and words.consumes:find("FLASK & ELIXIRS", 1, true) and words.bosses:find("Greenskin", 1, true) and words.gold:find("Righteous Orb", 1, true) and words.recap:find("killing blow", 1, true) and words.nav:find("NOTHING THERE", 1, true), "each shows what it says")
  -- THE SUMS on the gold page are sums (a picture people read closely)
  local g = G.Gold()
  local sum = 0
  for _, r in ipairs(g.rows) do if r.card == "run" and not r.head then sum = sum + tonumber(r.right:match("%d+")) end end
  ok(sum == 69 and g.boxes[2][2] == "69g" and math.floor(69 * 60 / 34 + 0.5) == 122 and g.boxes[1][2] == "122g", "the run adds up")
  local dmg = 0
  for _, r in ipairs(G.DEATH.rows) do dmg = dmg + tonumber(r.right) end
  ok(dmg == G.DEATH.boxes[1][2] and G.DEATH.boxes[3][2] == #G.DEATH.rows, "the death too", dmg)
  D.Store().mine = mineWas
  D.Mine().live.pretend = nil
  R:SetEnabled("deck", had)
  W.combat = combat
  _G.UIParent = keepUI
end
