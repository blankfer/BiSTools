-- dev/apps/newplayer.lua - "/bist new" (25 Dec 2026, Arn, on his own phone: "the game starts here i dont see waht a new player would see"): one login as
-- a new player. THE REAL SAVE IS NOT TOUCHED, whatever is done in it, and the login after it is your own again.
return function(H)
  local ok, NS, R = H.ok, H.NS, H.R
  local E, D = _G, BiSTheme.Deck
  local function copy(v) if type(v) ~= "table" then return v end local o = {} for k, x in pairs(v) do o[k] = copy(x) end return o end
  local function same(a, b, at)
    if type(a) ~= type(b) then return false, at end
    if type(a) ~= "table" then return a == b, at end
    for k, v in pairs(a) do local s, w = same(v, b[k], (at or "") .. "." .. tostring(k)) if not s then return false, w end end
    for k in pairs(b) do if a[k] == nil then return false, (at or "") .. "." .. tostring(k) end end
    return true
  end
  local function shown(kind) for _, w in ipairs(D.frame.pieces) do if w:IsShown() and w.kind == kind then return w end end end
  local real, alts, store, said, alone = E.BiSToolsDB, rawget(E, "BiSToolsAlts"), D.store, NS.Print, D.alone
  local words = {}
  NS.Print = function(f, ...) words[#words + 1] = tostring(f):format(...) end
  -- somebody who uses it: tools on, a link, his own alts, and another addon that keeps the phone's state too
  local mine = NS.OpenDB({ forever10 = true, enabled = { deck = true, nav = true, gold = true, calls = true }, tools = { calls = { links = { tok = { name = "Other One" } } }, nav = { sound = false } }, comm = true })
  E.BiSToolsDB, E.BiSToolsAlts = mine, { v = 1, keep = {}, roster = { ["Some One"] = { level = 60 } }, sends = {}, keepAt = {} }
  local theirs = { deck = { at = 5, theme = "quiet" } }
  D.Register{ owner = "BiSPal", key = "keeps", name = "Keeps", hidden = true, store = function() return theirs end, page = { rows = function() return {} end } }
  local was, wasAlts, wasTheirs = copy(mine), copy(E.BiSToolsAlts), copy(theirs)
  local slash = SlashCmdList.BISTOOLS
  slash("new")
  ok(mine.visitNew and not NS.visit and NS.DB() == mine and words[#words]:find("/reload", 1, true), "/bist new: nothing yet, it says what to type", words[#words])

  -- THE LOGIN AFTER IT
  H.core(nil, "ADDON_LOADED", "BiSTools")
  local v = NS.visit
  ok(v and NS.DB() == v and E.BiSToolsDB == mine and mine.visitNew == nil, "a table of its own; the real one stays where the client saves it, its mark gone")
  local on = {} for key in R:Each() do if R:Enabled(key) then on[#on + 1] = key end end
  ok(#on == 1 and on[1] == "deck", "as a new install: only the phone is on", table.concat(on, " "))
  ok(next(NS.Link.DB().links) == nil and next(NS.Alts.Data().roster) == nil, "no linked phone, no characters it knows")
  H.core(nil, "PLAYER_LOGIN")
  ok(words[#words]:find("your own phone is back", 1, true), "it says so, and the way back", words[#words])
  slash("new") ok(mine.visitNew == nil and words[#words]:find("you are in it", 1, true), "again: you are in it")
  -- WHAT HE SEES: the header, the phone with one big key, the store's questions, his apps
  BiSTheme.DECK_LOGIN = true
  D.Unlock(true) D.setList, D.sorted, D.page, D.appFind = nil, nil, "home", nil
  ok(D.Store().theme == "glass" and D.Store().folded == true, "a phone of its own: folded, in Glass, not the other addon's copy", D.Store().theme)
  D.HeadPaint(D.Foot()) ok(D.foot.b.said == D.NEWPHONE, "the header asks him in", D.foot.b.said)
  D.Show() D.Paint()
  ok(shown("big") and shown("big").a.said == "GET APPS", "the phone: one big key", shown("big") and shown("big").a.said)
  shown("big").act() D.Paint()
  ok(D.page == D.STORE and shown("title").a.said == "Your look", "first how it looks", shown("title").a.said)
  local few, more = D.WallFew(4) ok(#few >= 3 and more > 50 and D.wallFew:IsShown(), "with the wallpapers everybody has from the start", #few .. " and " .. more)
  shown("big").act() D.Paint()
  ok(shown("title").a.said == "Your phone", "then who he is", shown("title").a.said)
  -- he plays with all of it, and logs out
  for key in R:Each() do R:SetEnabled(key, true) end
  D.SetTheme("cards") D.Save() NS.Nav.DB().sound = "x" NS.Alts.Data().roster.x = {} NS.Comm.Lib():SetEnabled(false)
  H.core(nil, "PLAYER_LOGOUT") D.Leave() D.Save()
  local fine, at = same(was, mine) ok(fine, "his real save: not a letter of it changed", at)
  fine, at = same(wasAlts, E.BiSToolsAlts) ok(fine, "nor what it knows of his characters", at)
  fine, at = same(wasTheirs, theirs) ok(fine, "nor the phone's state in another addon's save", at)
  NS.Comm.Lib():SetEnabled(true)

  -- THE ONE AFTER THAT: himself again
  for key in R:Each() do if R:Enabled(key) then R:SetEnabled(key, false) end end
  NS.visit, D.alone, D.store = nil, nil, nil
  H.core(nil, "ADDON_LOADED", "BiSTools")
  ok(not NS.visit and NS.DB() == mine and R:Enabled("nav") and NS.Link.DB().links.tok and NS.Nav.DB().sound == false and D.Store().theme == "quiet", "the /reload after it: his own phone")
  ok(not NS.VisitNext() == false and mine.visitNew, "and it can be asked for again") mine.visitNew = nil

  -- nobody reads the save by its own name but Core/Init.lua (it would read the real one in a visit, and write it)
  local bad = {}
  local fh = io.open("BiSTools.toc") local toc = fh:read("*a") fh:close()
  for f in toc:gmatch("[^\r\n]+") do
    f = f:gsub("\\", "/")
    if f:find("%.lua$") and not f:find("^Libs/") and f ~= "Core/Init.lua" then
      local h = io.open(f) local n = 0
      for l in h:lines() do n = n + 1 if l:gsub("%-%-.*", ""):find("BiSToolsDB") then bad[#bad + 1] = f .. ":" .. n end end h:close()
    end
  end
  ok(#bad == 0, "every tool asks NS.DB()", table.concat(bad, " "))

  D.Hide() D.defs["BiSPal:keeps"], D.sorted, D.setList = nil, nil, nil
  E.BiSToolsDB, E.BiSToolsAlts, D.store, NS.Print, D.alone, D.page = real, alts, store, said, alone, "home"
  H.core(nil, "ADDON_LOADED", "BiSTools")
end
