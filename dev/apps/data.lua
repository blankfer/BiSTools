-- dev/apps/data.lua - the data we ask other addons for (Tools/Data.lua, 23 Dec 2026): what is here, what is not, switching one on.
return function(H)
  local ok, NS, E, Dk = H.ok, H.NS, _G, H.Dk
  local X = NS.Data
  local keep, kLib, kTSM = rawget(E, "C_AddOns"), NS.NavFind.Lib, NS.Flipper.HasTSM
  local G = { QuestieDB = "on", GatherMate2 = "on", GatherMate2_Data = "demand", TradeSkillMaster = "on", Pathlab = "off" }
  local enabled, lib, tsm = {}, {}, true
  NS.NavFind.Lib = function() return lib end
  NS.Flipper.HasTSM = function() return tsm end
  E.C_AddOns = setmetatable({ IsAddOnLoadOnDemand = function(n) return G[n] == "demand" end, IsAddOnLoaded = function(n) return G[n] == "on" end,
    GetAddOnInfo = function(n) if G[n] == "demand" then return n, n, "", false, "DEMAND_LOADED" elseif G[n] == "off" then return n, n, "", false, "DISABLED" elseif G[n] then return n, n, "", true end return n, nil, nil, false, "MISSING" end,
    EnableAddOn = function(n) if type(n) ~= "string" then error("EnableAddOn") end enabled[#enabled + 1] = n end }, { __index = keep })
  local function st() local o = {} for i, s in ipairs(X.LIST) do o[i] = s[1] .. "=" .. X.State(s) end return table.concat(o, " ") end
  ok(st() == "QuestieDB=on GatherMate2=on GatherMate2_Data=on TradeSkillMaster=on Auctionator=none Journalator_Statistics=none Pathlab=off ForeverDungeonJournal=none ForeverTransport=none NovaInstanceTracker=none Syndicator=none", "here, switched off, not here", st())
  ok(X.Missing() == 6, "how many are not in use", X.Missing())
  local function row(name) for i, r in ipairs(X.Rows()) do if r.text == name then return r, i end end end
  ok(row("QuestieDB").right == "ON" and not row("QuestieDB").act and select(2, row("TradeSkillMaster")) < select(2, row("PathLab")), "the ones that work first")
  ok(row("Syndicator").right == "NOT HERE" and row("Syndicator").tip:find("CurseForge app, search \"Syndicator\"", 1, true), "a missing one: how to get it", row("Syndicator").tip)
  ok(row("Auctionator").right == "NOT NEEDED" and row("Auctionator").sub == "You have TradeSkillMaster", "TSM is here: the other one is not missing")
  G.TradeSkillMaster = nil ok(row("Auctionator").right == "NOT HERE" and X.Missing() == 8, "neither: both are", X.Missing())
  G.Auctionator = "on" ok(row("Auctionator").right == "UPDATE", "there, but no such function: update") E.Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function() end } } }
  ok(row("Auctionator").right == "ON" and row("TradeSkillMaster").right == "NOT NEEDED" and X.Missing() == 6, "the other way round", X.Missing()) G.Auctionator, E.Auctionator, G.TradeSkillMaster = nil, nil, "on"
  lib = nil ok(X.State(X.LIST[1]) == "odd" and row("QuestieDB").right == "UPDATE", "loaded, but it does not answer: update") lib = {}
  NS.NavFind.Lib = function() error("theirs broke") end ok(X.State(X.LIST[1]) == "odd", "theirs breaks: the same, no error") NS.NavFind.Lib = function() return lib end
  ok(row("PathLab").verb == "TURN ON" and #enabled == 0, "one that is switched off: a button, nothing by itself")
  row("PathLab").act.fn() ok(enabled[1] == "Pathlab" and row("PathLab").right == "NEXT /RELOAD" and not row("PathLab").act, "pressed: on at the next /reload")
  X.turned = {}
  do local kb = E.ForeverTransportDB G.ForeverTransport = "on" E.ForeverTransportDB = nil ok(row("ForeverTransport").right == "UPDATE", "there, but its table is another one: update") E.ForeverTransportDB = { anchors = {} }
    ok(row("ForeverTransport").right == "ON", "and with it: on") G.ForeverTransport, E.ForeverTransportDB = nil, kb end
  -- WHAT THE GAME'S OWN LIST SAYS FOR THE NEXT LOGIN (25 Dec 2026, Arn's pictures: QuestieDB "ON" here while Nav asked for it)
  G.QuestieDB = "ticked" ok(X.State(X.LIST[1]) == "next" and row("QuestieDB").right == "NEXT /RELOAD" and not row("QuestieDB").act and select(2, row("QuestieDB")) > select(2, row("GatherMate2")), "ticked, not loaded: not ON", row("QuestieDB").right) G.QuestieDB = "on"
  do local C = E.C_AddOns local info = C.GetAddOnInfo C.GetAddOnInfo = function(n) if n == "GatherMate2" then return n, n, "", false, "DISABLED" end return info(n) end
    ok(X.State(X.LIST[2]) == "on" and row("GatherMate2").right == "UNTIL /RELOAD" and row("QuestieDB").right == "ON", "here, but ticked off", row("GatherMate2").right) C.GetAddOnInfo = info end
  -- THE PAGE IN THE PHONE
  BiSTheme.DECK_LOGIN = true
  local on = H.R:Enabled("deck") H.R:SetEnabled("deck", true)
  ok(NS.DeckPages.OpenSettings("data", true), "SETTINGS > Data opens") Dk.Paint()
  local n, title = 0 for _, w in ipairs(Dk.frame.pieces) do if w:IsShown() and w.kind == "row" then n = n + 1 elseif w:IsShown() and w.kind == "title" then title = w.a.said end end
  ok(title == "Data" and n >= 5, "its page, with its rows", tostring(title) .. " " .. n)
  -- THE TWO LISTS SAY THE SAME: what the phone names and we could look up is an optional dependency on CurseForge, and in the TOC
  local fh = io.open("dev/release.ps1") local ps = fh:read("*a") fh:close()
  local rel = ps:match("%$Relations = @%((.-)%)") local c = 0 for _ in rel:gmatch('"[%w%-_]+"') do c = c + 1 end
  ok(c == 9 and ps:find("Depth 5", 1, true), "the release names them (and the list is not cut at depth 2)", c)
  fh = io.open("BiSTools.toc") local deps = fh:read("*a"):match("OptionalDeps:([^\r\n]*)") fh:close()
  for _, s in ipairs(X.LIST) do if s[1] ~= "GatherMate2_Data" then ok(deps:find(s[1], 1, true), "loads before us: " .. s[1]) end end
  Dk.page = "home" Dk.Hide() H.R:SetEnabled("deck", on)
  E.C_AddOns, NS.NavFind.Lib, NS.Flipper.HasTSM = keep, kLib, kTSM
end
