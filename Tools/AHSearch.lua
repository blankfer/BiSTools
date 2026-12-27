-- BiSTools / Tools / AHSearch.lua - LOOK IT UP AT THE AUCTION HOUSE (NS.AH, 22 Dec 2026): the flipper's FIND and the consumes app's
-- AH keys (Arn, 22 Dec: "a button there to search auction house like flipper").
--
-- Three windows, three ways. NOTHING HERE BUYS, BIDS OR POSTS: that stays your own click in the auction house's window.
--   TSM's window up (TSM_API.IsUIVisible "AUCTION"):
--     words ("Mageblood Elixir" finds every level; several searches "a;b/exact" in one) go into TSM's search box ONLY when that box is
--     the one you are typing in, it is EMPTY and it sits inside a TSM window (TSM keeps each of its windows in _G under the frame's own
--     tostring - read in TSM's ApplicationFrame). Its Browse tab puts you there when it opens ("search auto focus", on by default).
--     The words go in the way TSM's own auto-complete hands them over (OnTextChanged as typed), then its Enter.
--     Else the first item's link through ChatEdit_InsertLink: TSM's own shift-click - its Browse tab searches that one item, exact. Its words then show which
--     box is TSM's (AH.Spoken), and a list of several goes in whole.
--   The game's window (AuctionHouseFrame shown): the words in its search bar, then its search.
--   The old window (AuctionFrame + BrowseName, UNVERIFIED on Forever): the words in its name box, then its search.
--   Shut: nothing (the caller says "open the auction house first").
-- LEAN: nothing runs by itself - no event, no ticker. Only a press.
local _, NS = ...
local AH = {}
NS.AH = AH

local function plain(v)
  if issecretvalue and issecretvalue(v) then return nil end
  return v
end
local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b = pcall(fn, ...)
  if not ok then return nil end
  return plain(a), plain(b)
end
-- obj:method(...), asked safely (a frame, or anything that looks like one)
local function call(obj, method, ...)
  if type(obj) ~= "table" then return nil end
  return ask(obj[method], obj, ...)
end
AH.call = call

--- An item's link (the game's, else "item:<id>": TSM reads both).
function AH.Link(id)
  local _, link = ask(C_Item and C_Item.GetItemInfo, id)
  return type(link) == "string" and link or ("item:" .. tostring(id))
end

--- Is TSM's auction window up?
function AH.TSMOpen()
  local api = rawget(_G, "TSM_API")
  return type(api) == "table" and ask(api.IsUIVisible, "AUCTION") == true
end
--- The game's auction window's search bar, when that window shows.
function AH.Bar()
  local f = rawget(_G, "AuctionHouseFrame")
  local bar = type(f) == "table" and call(f, "IsShown") and f.SearchBar
  return type(bar) == "table" and type(bar.SearchBox) == "table" and bar or nil
end
--- The old window's name box, when that window shows.
function AH.Old()
  local f, box = rawget(_G, "AuctionFrame"), rawget(_G, "BrowseName")
  return type(f) == "table" and call(f, "IsShown") and type(box) == "table" and box or nil
end
function AH.Open() return AH.TSMOpen() or AH.Bar() ~= nil or AH.Old() ~= nil end

-- TSM keeps each of its windows in _G under the frame's own tostring ("table: 0000...")
local function tsmWindow(f) return rawget(_G, tostring(f)) == f end
--- TSM's search box, only when it is safe to type in: the box you are typing in, empty, one line, not a number box, not named (every
--- chat box is), not the chat box, inside a TSM window, TSM's auction window up. nil otherwise.
local function inTSM(box)
  local f = box
  for _ = 1, 40 do
    f = call(f, "GetParent")
    if type(f) ~= "table" then return false end
    if tsmWindow(f) then return true end
  end
  return false
end
--- THE BOX BY ITS WORDS (26 Dec 2026, Arn's shot: "Find them" had looked up one of two). After any search by a link TSM's box says "Thorium Bar/exact", and nothing but its search
--- box ever says that: an unnamed box in sight, inside a TSM window, whose words end so. Every frame is walked, so only from a press, and only while the box is not known.
AH.WALK = 200000
local function spoken(f)
  if f.IsForbidden and f:IsForbidden() then return false end
  if f:GetObjectType() ~= "EditBox" or not f:IsVisible() then return false end
  local words = plain(f:GetText())
  return type(words) == "string" and words:find("/exact$") ~= nil and not f:IsMultiLine() and not f:IsNumeric() and f:GetName() == nil and inTSM(f)
end
function AH.Spoken()
  local next = rawget(_G, "EnumerateFrames")
  if type(next) ~= "function" then return nil end
  local f = ask(next)
  for _ = 1, AH.WALK do
    if type(f) ~= "table" then return nil end
    local ok, yes = pcall(spoken, f)
    if ok and yes then return f end
    f = ask(next, f)
  end
end
function AH.TSMBox()
  if not AH.TSMOpen() then return nil end
  -- THE BOX WE TYPED IN BEFORE (22 Dec, live: after a search TSM's box is no longer the one you type in, so the next press fell back
  -- to one item, exact): still shown, still inside a TSM window = ours to type over
  local kept = AH.box
  if kept and call(kept, "IsVisible") and inTSM(kept) then return kept end
  AH.box = AH.Spoken()
  if AH.box then return AH.box end
  local box = ask(rawget(_G, "GetCurrentKeyBoardFocus"))
  if type(box) ~= "table" or call(box, "GetObjectType") ~= "EditBox" or not call(box, "IsVisible") then return nil end
  if call(box, "IsMultiLine") or call(box, "IsNumeric") or call(box, "GetName") ~= nil then return nil end
  if box == ask(rawget(_G, "ChatEdit_GetActiveWindow")) then return nil end
  if call(box, "GetText") ~= "" then return nil end
  if not inTSM(box) then return nil end
  AH.box = box
  return box
end

-- the words into a box as if typed, then its Enter. false = typed, Enter not pressed.
local function typeIn(box, words)
  call(box, "SetText", words)
  local changed = call(box, "GetScript", "OnTextChanged")
  if type(changed) == "function" then pcall(changed, box, true) end
  local enter = call(box, "GetScript", "OnEnterPressed")
  if type(enter) ~= "function" then return false end
  pcall(enter, box)
  return true
end

local function joined(list)
  local t = {}
  for i, it in ipairs(list) do t[i] = it.words .. (it.exact and "/exact" or "") end
  return table.concat(t, ";")
end
--- One item, the flipper's way (21 Dec): its link for TSM's search (shift-click), its name in the game's search bar.
function AH.Find(id, name)
  local put = rawget(_G, "ChatEdit_InsertLink")
  if type(put) == "function" then pcall(put, AH.Link(id)) end
  local bar = AH.Bar()
  if bar and type(bar.SearchBox.SetText) == "function" then
    pcall(bar.SearchBox.SetText, bar.SearchBox, name)
    call(bar, "StartSearch")
  end
  return true
end

--- Look up `list` = { { id, words, exact }, ... }. Answers ok, how, n (how many searched):
---   true "tsm" n = all in TSM's box, searched | true "typed" n = in TSM's box, press Enter there | true "link" 1 = TSM, the first item
---   by its link | true "game" 1 / "old" 1 = the first item's words in the game's window | false "shut" 0 | false "none" 0 (empty list)
---   | false "click" 0 = TSM, words for every size and no box of TSM's yet (one click in its search box, then again).
function AH.Search(list)
  if type(list) ~= "table" or not list[1] then return false, "none", 0 end
  if AH.TSMOpen() then
    local box = AH.TSMBox()
    if box then
      return true, typeIn(box, joined(list)) and "tsm" or "typed", #list
    end
    -- (words that find every size cannot go by a link - a link is one item, exact: ask for a click in TSM's box once)
    for _, it in ipairs(list) do if not it.exact then return false, "click", 0 end end
    local put = rawget(_G, "ChatEdit_InsertLink")
    if type(put) == "function" then pcall(put, AH.Link(list[1].id)) end
    if #list > 1 then                                        -- the link was the way in: now its words stand in the box, and the whole list goes over them
      local function all()
        local b = AH.TSMBox()
        return b and typeIn(b, joined(list)) and true or false
      end
      if all() then return true, "tsm", #list end
      if C_Timer and C_Timer.After then C_Timer.After(0.2, all) end
    end
    return true, "link", 1
  end
  local bar = AH.Bar()
  if bar then
    call(bar.SearchBox, "SetText", list[1].words)
    call(bar, "StartSearch")
    return true, "game", 1
  end
  local old = AH.Old()
  if old then
    call(old, "SetText", list[1].words)
    ask(rawget(_G, "AuctionFrameBrowse_Search"))
    return true, "old", 1
  end
  return false, "shut", 0
end
