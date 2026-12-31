-- dev/apps/settings.lua - every setting of BiS Tools in the phone (Tools/PhoneSettings.lua on the kit's D.SettingsFrom)
return function(H)
  local ok, NS, R, W, Dk, DP = H.ok, H.NS, H.R, H.W, H.Dk, H.DP
  local keep = { combat = W.combat, w = Dk.W, h = Dk.H, shape = Dk.shape }
  local st = Dk.Store()
  local keepSt = { welcomed = st.welcomed, open = st.open, folded = st.folded }
  st.welcomed, W.combat = true, false
  local wasDeck = R:Enabled("deck")
  local function pieces(kind) local out = {} for _, w in ipairs(Dk.frame.pieces) do if w:IsShown() and w.kind == kind then out[#out + 1] = w end end return out end
  local function piece(kind, words) for _, w in ipairs(pieces(kind)) do if w.a.said == words then return w end end end
  local function click(w, b) w:GetScript("OnClick")(w, b or "LeftButton") end
  local function size(w, h) Dk.W, Dk.H, Dk.shape = w, h, BiSTheme.DeckShape(w, h) Dk.Paint() end

  -- THE WORDS: every option has its own, none is for an option that is gone, and nothing is cut at the phone's normal width.
  -- Measured with room to spare: the game's Arial Narrow is about 0.42 of its size a letter; here 0.44.
  local missing, stale, long, n = {}, {}, {}, 0
  local function check(key, options)
    local w, have = DP.WORDS[key], {}
    if not w then missing[#missing + 1] = key return end
    if #w[2] * 13 * 0.44 > 220 then long[#long + 1] = key .. ": " .. w[2] end
    for _, opt in ipairs(options or {}) do
      n = n + 1
      have[opt.label] = true
      if not (w[3] and w[3][opt.label]) then missing[#missing + 1] = key .. ": " .. opt.label end
      local row = DP.OptionRow({ name = key, defaults = {} }, opt)
      -- (what stands at its right: the pill, the two keys and the widest value, a chip; nothing beside a row of choices)
      local right = 0
      if opt.kind == "toggle" then right = Dk.PILL.w + 5
      elseif opt.kind == "step" then right = 58 + 8 * 11 * 0.44 + 6
      elseif opt.kind == "button" then right = #row.right * 6.4 + 24 end
      local room = 240 - 8 - 12 - right
      if #row.text * 13 * 0.44 > room then long[#long + 1] = key .. ": " .. row.text .. " (" .. math.floor(#row.text * 13 * 0.44 - room) .. ")" end
      if row.sub and #row.sub * 11 * 0.44 > room then long[#long + 1] = key .. ": " .. row.sub .. " (" .. math.floor(#row.sub * 11 * 0.44 - room) .. ")" end
    end
    for label in pairs(w[3] or {}) do if not have[label] then stale[#stale + 1] = key .. ": " .. label end end
  end
  for key, tool in R:Each() do if key ~= "deck" then check(key, tool.options) end end
  check(DP.GENERAL, DP.OwnOptions())
  ok(#missing == 0 and n >= 70, "every setting has its words", n .. " " .. table.concat(missing, " / "))
  ok(#stale == 0, "no words for a setting that is gone", table.concat(stale, " / "))
  ok(#long == 0, "none of them is cut at the phone's normal width", table.concat(long, " / "))

  -- THE PHONE SWITCHED OFF: the settings open all the same, for this only
  R:SetEnabled("deck", false)
  st.open, st.folded = false, false
  Dk.page = "home"
  NS.Hub.OpenOptions()
  size(260, 462)
  ok(Dk.frame:IsShown() and Dk.page == "settings" and Dk.visit and st.open == false, "the phone is off: its settings open, and the save does not say it is on")
  local names, tiles = {}, pieces("settile")
  for i, w in ipairs(tiles) do names[i] = w.a.said end
  ok(table.concat(names, " ") == "The phone Look Search Notify Addon Data Reset Apps", "a tile for the phone, its look, its notifications, the addon, its data - and the way to the apps", table.concat(names, " "))
  local list = {} for _, e in ipairs(Dk.StoreList()) do if e.kind == "tool" then list[e.key] = e end end
  for key in R:Each() do if key ~= "deck" then ok(list[key], "every tool is behind Apps: " .. key) end end
  ok(not Dk.defs["BiSTools:tool-deck"] or not piece("settile", "Deck"), "the phone's own switch is on the addon's page, not a tile")
  click(pieces("gear")[1])
  ok(not Dk.frame:IsShown() and not Dk.visit and not (Dk.foot and Dk.foot:IsShown()), "DONE: all of it gone, no header left")
  NS.Hub.OpenOptions() Dk.Fold()
  ok(not Dk.frame:IsShown() and not (Dk.foot and Dk.foot:IsShown()), "Escape the same")

  -- a tool's settings: behind Apps, its page, Settings
  NS.Hub.OpenOptions() size(260, 462)
  local was = R:Enabled("social")
  R:SetEnabled("social", true) Dk.Dirty(true)
  click(piece("settile", "Apps"))
  ok(Dk.page == Dk.STORE and Dk.defs[Dk.STORE].tab == 2 and st.open == false, "Apps: all of them, the phone still off")
  Dk.StoreOpen("set:BiSTools:social")
  click(piece("row", "Settings"))
  local rows = pieces("row")
  ok(Dk.page == "set:BiSTools:social" and #rows == 2 and rows[1].a.said == "Switched on" and rows[1].pill:IsShown() and rows[1].pill.is == true and #Dk.Model().rows == 2, "its page: the switch first, its settings; the phone is off, so nothing about its home", #rows)
  ok(#pieces("hero") == 1 and pieces("hero")[1].a.said == DP.WORDS.social[2], "its painted picture, and what it does on it")
  local db = R:DBFor(R:Get("social"))
  local too = db.groupToo
  db.groupToo = false Dk.Dirty(true)
  click(piece("row", "Groupmates too"))
  ok(db.groupToo == true and piece("row", "Groupmates too").pill.is == true, "a press on a row flips its setting, the pill follows")
  db.groupToo = too
  click(pieces("row")[1])
  ok(not R:Enabled("social") and pieces("row")[1].a.said == "Switched off", "the first row switches the whole tool")
  R:SetEnabled("social", was)
  click(pieces("back")[1])
  ok(Dk.page == Dk.STORE, "back: where you came from", Dk.page)

  -- a choice: every choice in sight, the one that counts lit
  local ddb = R:DBFor(R:Get("disenchant"))
  local wasKey = ddb.key
  Dk.OpenSettings("BiSTools:disenchant", true) size(260, 620)
  local segs = pieces("seg")
  ok(#segs == 4 and segs[1].a.said == "auto", "four keys to hold, all in sight", #segs)
  click(piece("seg", "shift"))
  ok(piece("seg", "shift").lit and not piece("seg", "auto").lit, "a press picks it")
  click(piece("seg", "auto"))
  ddb.key = wasKey
  -- the word to whisper: only while the switch above it is on
  local pdb = R:DBFor(R:Get("party"))
  local wasWord = pdb.keyword
  pdb.keyword = nil
  local without = #DP.ToolRows(R:Get("party"))
  pdb.keyword = true
  ok(#DP.ToolRows(R:Get("party")) == without + 2, "the word and who may whisper it: shown when that is on")
  pdb.keyword = wasWord

  -- the search: a setting of any tool, and it works there
  Dk.OpenSettings(nil, true)
  local e = Dk.frame.find
  e:SetText("crosshair") e:GetScript("OnTextChanged")(e, true)
  Dk.Paint()
  local found = {}
  for _, w in ipairs(pieces("row")) do found[w.a.said .. "/" .. tostring(w.c.said)] = w end
  ok(#pieces("settile") == 0 and found["Crosshair/Rivals"] and found["Crosshair on the mob/Farm"], "found in two tools, each with its tool's name", #pieces("row"))
  e:SetText("zzzz") e:GetScript("OnTextChanged")(e, true) Dk.Paint()
  ok(#pieces("row") == 0 and pieces("text")[1] and pieces("text")[1].a.said:find("Nothing is called that", 1, true), "nothing found says so")
  e:SetText("") e:GetScript("OnTextChanged")(e, true) Dk.Paint()
  ok(#pieces("settile") == 8, "and the tiles are back", #pieces("settile"))

  -- every page paints, small and large
  local errs, keepE = {}, _G.geterrorhandler
  _G.geterrorhandler = function() return function(x) errs[#errs + 1] = tostring(x) end end
  for _, x in ipairs(Dk.SettingsList()) do
    for _, z in ipairs({ { 220, 300 }, { 260, 462 }, { 400, 760 } }) do
      Dk.page = x.id size(z[1], z[2])
      ok(Dk.page == x.id, x.name .. " stays on its page at " .. z[1], Dk.page)
    end
  end
  _G.geterrorhandler = keepE
  ok(#errs == 0, "no error on any of them", errs[1])

  -- the marks on you, beside the phone, while the mouse is on a mark's setting
  local B = NS.BG
  local wasPv, wasAfter = B.preview, C_Timer.After
  B.preview = nil
  local later = {}
  C_Timer.After = function(_, fn) later[#later + 1] = fn end
  Dk.page = "set:BiSTools:rivals" size(260, 462)
  local cross = piece("row", "Crosshair")
  cross:GetScript("OnEnter")(cross)
  ok(B.preview and B.preview:IsShown() and B.preview.mode == "rivals" and B.preview.parent == Dk.frame, "the mouse on Crosshair: the marks on you, beside the phone")
  cross:GetScript("OnLeave")(cross)
  ok(B.preview:IsShown(), "it waits a moment")
  local plus = pieces("plus")[1]
  plus:GetScript("OnEnter")(plus)
  for _, fn in ipairs(later) do fn() end
  ok(B.preview:IsShown(), "on to the row's + : it stays")
  plus:GetScript("OnLeave")(plus)
  for _, fn in ipairs(later) do fn() end
  ok(not B.preview:IsShown(), "off it: gone")
  cross:GetScript("OnEnter")(cross)
  H.fireAll("PLAYER_REGEN_DISABLED")
  ok(not B.preview:IsShown(), "a fight takes it away")
  H.fireAll("PLAYER_REGEN_ENABLED")
  C_Timer.After, B.preview = wasAfter, wasPv
  Dk.Close()

  -- in a fight: words, no window
  W.combat = true
  local said, keepP = nil, NS.Print
  NS.Print = function(s) said = s end
  NS.Hub.OpenOptions()
  NS.Print, W.combat = keepP, false
  ok(not Dk.frame:IsShown() and said and said:find("after the fight", 1, true), "in a fight it says: after the fight", said)

  -- THE PHONE ON: a right-click goes there and back to where you were
  R:SetEnabled("deck", true)
  Dk.Show() Dk.page = "BiSTools:farm" Dk.Paint()
  NS.Hub.OpenOptions()
  ok(Dk.page == "settings" and not Dk.visit, "the phone is on: its settings page")
  do local farmOn = R:Enabled("farm") R:SetEnabled("farm", true) Dk.page = "set:BiSTools:farm"
    local home for _, r in ipairs(Dk.Model().rows) do if r.text == "On the home screen" then home = r end end
    ok(home and home.sw and home.sub == "Under Maps", "the phone on: its place on home stands under its settings, with the word it is under", home and home.sub) R:SetEnabled("farm", farmOn) Dk.page = "settings" end
  NS.Hub.OpenOptions()
  ok(Dk.frame:IsShown() and Dk.page == "BiSTools:farm", "again: back on the page it had", Dk.page)
  Dk.page = "home" Dk.Fold()
  NS.Hub.OpenOptions() NS.Hub.OpenOptions()
  ok(not Dk.frame:IsShown() and Dk.foot:IsShown(), "it was folded: folded again")
  -- the addon's page turns the phone off, and it goes
  NS.Hub.ToggleOptions(true) Dk.page = "set:BiSTools:general" size(260, 620)
  click(piece("row", "The phone"))
  ok(not R:Enabled("deck") and not Dk.frame:IsShown(), "the phone's switch: off, and it goes away")

  -- LEAN: a paint of the tiles asks the client for nothing much, and nothing runs while it is shut
  do
    local Cost = dofile("../_bisdev/dev/cost.lua")
    Dk.OpenSettings(nil, true) size(260, 462)
    local c = Cost.Count(function() for _ = 1, 10 do Dk.Dirty(true) end end)
    print(("   cost: ten paints of the settings tiles = %d calls"):format(c))
    ok(c <= 2500, "ten paints of the tiles", c)
    Dk.Close()
  end

  R:SetEnabled("deck", wasDeck)
  Dk.Hide()
  Dk.page, W.combat = "home", keep.combat
  Dk.W, Dk.H, Dk.shape = keep.w, keep.h, keep.shape
  st.welcomed, st.open, st.folded = keepSt.welcomed, keepSt.open, keepSt.folded

  -- SETTINGS > RESET > START OVER with every tool on (25 Dec 2026, Arn: "they can onboard again as a new person"): the apps go, what they know stays
  do
    local function flat(t, at, out, deep) for k, v in pairs(t) do if type(v) == "table" then if deep < 12 then flat(v, at .. "." .. tostring(k), out, deep + 1) end elseif type(v) ~= "function" then out[at .. "." .. tostring(k)] = tostring(v) end end return out end
    local had = {} for key in R:Each() do had[key] = R:Enabled(key) end
    R:SetEnabled("deck", true) for key in R:Each() do if not R:Enabled(key) then R:SetEnabled(key, true) end end
    local keepShop, keepSt = {}, {} for g, m in pairs(st.mine or {}) do keepShop[g] = m.shop end for k, v in pairs(st) do keepSt[k] = v end
    local before = {} for key, t in pairs(NS.DB().tools) do if key ~= "deck" then flat(t, key, before, 0) end end
    Dk.Show() Dk.Dirty(true)
    ok(Dk.StartOver() ~= false, "START OVER")
    local on = {} for key in R:Each() do if key ~= "deck" and R:Enabled(key) then on[#on + 1] = key end end
    ok(R:Enabled("deck") and Dk.frame:IsShown(), "the phone itself stays on")
    ok(#on == 0, "every app is off it", table.concat(on, " "))
    ok(Dk.page == Dk.STORE and Dk.StoreNew(), "and the first step stands there", Dk.page)
    local after = {} for key, t in pairs(NS.DB().tools) do if key ~= "deck" then flat(t, key, after, 0) end end
    local lost = {} for k, v in pairs(before) do if after[k] ~= v then lost[#lost + 1] = k .. "=" .. v .. ">" .. tostring(after[k]) end end
    ok(#lost == 0, "not one thing an app had saved is gone or changed", table.concat(lost, " | "):sub(1, 600))
    for k in pairs(st) do if keepSt[k] == nil then st[k] = nil end end for k, v in pairs(keepSt) do st[k] = v end for g, m in pairs(st.mine or {}) do m.shop = keepShop[g] end
    for key in R:Each() do if R:Enabled(key) ~= had[key] then R:SetEnabled(key, had[key]) end end
    Dk.page = "home" Dk.Skin() Dk.Dirty(true)
  end
end
