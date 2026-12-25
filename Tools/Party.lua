--[[
  BiSTools :: Tools/Party.lua - the `party` tool: your usual group, one click to invite them all, one
  to break it up.

  Arn, 15 Oct 2026, reading FojjiCore 3.3.8's party helper: "the saved list to invite is nice and a
  disband button" - and, asked where the list comes from, "its own list". Then: "when in a party or
  in a raid new option to add to party list ... when right click".

  - The list: `db.names`, your group's names (at most P.MAX). Filled by `/bist party save` (whoever
    you are grouped with now), `/bist party add|remove <name>`, or "Add to party list" (BiS section) on a
    party or raid member's right-click menu (outside instances: inside one an addon line breaks the
    game's menu - RC.MenuSafe).
  - Inviting them and breaking the group up: the phone's Party app (its window and its loading box went on 25 Dec 2026).
]]
local ADDON, NS = ...
local R = NS.Registry

local P = {}
NS.Party = P
P.MAX = 39                       -- a raid less you
P.PER_PUMP, P.PUMP_GAP = 4, 1.2  -- invites sent at once, and the wait before the next few

local function plain(v)
  if v == nil or (issecretvalue and issecretvalue(v)) then return nil end
  return v
end

--- The name a list entry is compared by: the first name - no surname (Forever's "Darthsidiouz
--- Sithlord" is Darthsidiouz to the game), no realm, any case.
function P.Key(name)
  name = plain(name)
  if type(name) ~= "string" or name == "" then return nil end
  local first = name:match("^([^%s%-]+)")
  return first and first:lower() or nil
end

--- What an invite is sent to: the WHOLE name, surname and all (Arn, 15 Oct: "/invite Nebeon" did
--- nothing, and the game's own chat box completed it to "Nebeon Nolightforu" - Forever addresses a
--- player by first name and surname, as its mail does). The name exactly as the list keeps it.
function P.InviteName(name)
  return name
end

--- The short name, for the box's lines only (a surname wraps them).
function P.Short(name)
  return type(name) == "string" and (name:match("^(%S+)") or name) or name
end

function P.List(db)
  if type(db.names) ~= "table" then db.names = {} end
  return db.names
end

function P.Has(db, name)
  local k = P.Key(name)
  if not k then return false end
  for _, n in ipairs(P.List(db)) do if P.Key(n) == k then return true end end
  return false
end

--- Add a name; false (and why) when it is there already, the list is full, or it is no name.
function P.Add(db, name)
  name = plain(name)
  if not P.Key(name) then return false, "no name" end
  if P.Has(db, name) then return false, "already on the list" end
  local list = P.List(db)
  if #list >= P.MAX then return false, "the list is full" end
  list[#list + 1] = name
  return true
end

function P.Remove(db, name)
  local k, list = P.Key(name), P.List(db)
  for i = #list, 1, -1 do
    if P.Key(list[i]) == k then table.remove(list, i) return true end
  end
  return false
end

function P.Grouped() return (IsInGroup and IsInGroup()) and true or false end

function P.Leads()
  if not P.Grouped() then return true end
  local lead = UnitIsGroupLeader and plain(UnitIsGroupLeader("player"))
  local assist = IsInRaid and IsInRaid() and UnitIsGroupAssistant and plain(UnitIsGroupAssistant("player"))
  return lead == true or assist == true
end

--- Everyone grouped with you (not you): { unit, name, key }. A 40-man walk is 120 calls, so the
--- box walks it once and hands it to each question (the `members` argument below).
function P.Members()
  -- one walk per roster change: the event handler lends its walk to everything it calls (17 Oct)
  local out = {}
  if not P.Grouped() then return out end
  local raid = IsInRaid and IsInRaid()
  local n = raid and (GetNumGroupMembers and GetNumGroupMembers() or 0) or 4
  for i = 1, n do
    local unit = (raid and "raid" or "party") .. i
    if UnitExists(unit) and not UnitIsUnit(unit, "player") then
      local name = plain(GetUnitName and GetUnitName(unit, true) or UnitName(unit))
      local key = P.Key(name)
      if key then out[#out + 1] = { unit = unit, name = name, key = key } end
    end
  end
  return out
end

--- The names on the list who are not with you (never you).
function P.Missing(db, members)
  local here = { [P.Key(UnitName("player")) or "?"] = true }
  for _, m in ipairs(members or P.Members()) do here[m.key] = true end
  local out = {}
  for _, n in ipairs(P.List(db)) do
    if not here[P.Key(n) or "?"] then out[#out + 1] = n end
  end
  return out
end

--- Does anyone on the list share your group?

--- Whoever you are grouped with now becomes the list. The number saved.
function P.SaveGroup(db)
  local members = P.Members()
  if #members == 0 then return 0 end
  db.names = {}
  for _, m in ipairs(members) do P.Add(db, m.name) end
  return #db.names
end

------------------------------------------------------------- invite / disband --

P.queue = {}
-- SAID, NOT SWALLOWED (Arn, 15 Oct: "i dont think it is sending any invites" - the box ran, the game
-- said nothing, and the pcall had eaten whatever went wrong). A refusal lands in the box's log and
-- once in chat, with the game's own words.
local function send(name)
  local invite = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
  if not invite then P.Refused(name, "this client has no invite call") return end
  local ok, err = pcall(invite, P.InviteName(name))
  if not ok then P.Refused(name, err) return end
  local key = P.Key(name)
  if key then P.out[key] = (GetTime and GetTime()) or 0 end
end

--- SUGGEST TO THE LEADER (22 Nov 2026, Arn: "in forever now we can suggest people to the leader to invite"): in a group you do
--- not lead, the game's own invite call becomes a suggestion the leader is asked to confirm. One name at a time, never a burst,
--- never a raid conversion. true = handed to the game (UNVERIFIED live which words the leader sees).
P.suggested = {}
P.SUGGEST_FOR = 60
function P.Suggests() return P.Grouped() and not P.Leads() end
function P.Suggest(name)
  local invite = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
  if not invite then P.Refused(name, "this client has no invite call") return false end
  local ok, err = pcall(invite, P.InviteName(name))
  if not ok then P.Refused(name, err) return false end
  local key = P.Key(name)
  if key then P.suggested[key] = (GetTime and GetTime()) or 0 end
  return true
end
function P.Suggested(name)
  local at = P.suggested[P.Key(name) or "?"]
  return at ~= nil and ((GetTime and GetTime()) or 0) - at < P.SUGGEST_FOR
end

function P.Refused(name, why)
  why = tostring(why or "?")
  repeat local n why, n = why:gsub("^[^%s]-:%d+: ", "") until n == 0      -- no "file.lua:12: " in front
  P.lastError = why
  if not P.saidError then
    P.saidError = true
    NS.Print("party list: the game refused an invite - %s", why)
  end
end

--- A few at a time: a burst of invites is what gets a player's messages throttled.
function P.Pump()
  P.timer = nil
  local n = 0
  while #P.queue > 0 and n < P.PER_PUMP do
    send(table.remove(P.queue, 1))
    n = n + 1
  end
  if #P.queue > 0 and C_Timer and C_Timer.NewTimer then P.timer = C_Timer.NewTimer(P.PUMP_GAP, P.Pump) end
end

--- Invite everyone on the list who is not with you. More than a party holds: a party you lead
--- becomes a raid first (a party of five refuses the sixth).
function P.Invite(db)
  return P.InviteNames(db, P.Missing(db))
end

--- MORE THAN A PARTY HOLDS BECOMES A RAID BY ITSELF (Arn, 21 Oct: "auto turn the party into raid when
--- more than 5 people in the party or if the invited people will be more than 5"). The game counts the
--- invites still out: a party - or you alone - takes five, and the sixth is refused "party is full".
--- And a raid is made only from a party, so alone the first four go out, the rest WAIT (P.held), the
--- first one to join makes it a party, it becomes a raid (P.Held, on GROUP_ROSTER_UPDATE), and then
--- the rest go. Nobody joins in P.HOLD_FOR: the rest are dropped, and Invite again sends them.
--- The invites still out count too, and the game tells an addon nothing about them - so we count our
--- own (P.out): sent, not yet in the group, younger than P.OUT_FOR (an unanswered invite runs out).
P.PARTY, P.HOLD_FOR, P.OUT_FOR = 5, 120, 60
P.KEYWORDS = { "inv", "invite", "123" }      -- the whispered keyword's choices (PartyAuto.lua)
P.out = {}

function P.Out(members)
  local here = {}
  for _, m in ipairs(members or P.Members()) do here[m.key] = true end
  local now, n = (GetTime and GetTime()) or 0, 0
  for k, t in pairs(P.out) do
    if here[k] or now - t > P.OUT_FOR then P.out[k] = nil else n = n + 1 end
  end
  return n
end

function P.Convert()
  local convert = (C_PartyInfo and C_PartyInfo.ConvertToRaid) or ConvertToRaid
  if not convert then return end
  local ok, err = pcall(convert)
  if not ok then P.Refused("the raid", err) end
end

--- The names that wait for the raid, until it exists or P.HOLD_FOR runs out.
function P.Hold(names)
  if P.held then                                  -- more on top of who already waits: same wait
    for _, n in ipairs(names) do P.held.names[#P.held.names + 1] = n end
    NS.Print("party list: %d wait for the raid now", #P.held.names)
    return
  end
  local h = { names = names }
  P.held = h
  NS.Print("party list: %d more wait for the raid - they go out once someone joins (%s)", #names,
    table.concat(names, ", "))
  if C_Timer and C_Timer.After then
    C_Timer.After(P.HOLD_FOR, function()
      if P.held ~= h then return end
      P.held = nil
      NS.Print("party list: nobody joined - %d not invited (%s). Press Invite again.", #names, table.concat(names, ", "))
    end)
  end
end

--- A roster change: the party exists now - make it a raid; the raid exists - send who waited.
function P.Held()
  local h = P.held
  if not h or not P.Grouped() then return end
  if not (IsInRaid and IsInRaid()) then
    if P.Leads() then P.Convert() end
    return
  end
  P.held = nil
  for _, n in ipairs(h.names) do P.queue[#P.queue + 1] = n end
  if not P.timer then P.Pump() end
end

--- Invite these names (none of them with you already): the party list's, or a guild rank's. `quiet`:
--- said by the caller (the phone's app; a whispered keyword, PartyAuto.lua).
function P.InviteNames(db, missing, quiet)
  if #missing == 0 then NS.Print("party list: everyone is already with you") return 0 end
  if not P.Leads() then NS.Print("party list: only the leader (or an assistant) can invite") return 0 end
  local members = P.Members()
  local with = #members + 1 + P.Out(members) + #P.queue      -- in the group, asked, about to be asked
  local now, later = missing, nil
  if not (IsInRaid and IsInRaid()) and with + #missing > P.PARTY then
    if P.Grouped() then P.Convert() end
    now, later = {}, {}
    for i, n in ipairs(missing) do
      if i <= P.PARTY - with then now[#now + 1] = n else later[#later + 1] = n end
    end
  end
  for _, n in ipairs(now) do P.queue[#P.queue + 1] = n end
  if not quiet then P.saidError = nil NS.Print("party list: inviting %d (%s)", #missing, table.concat(missing, ", ")) end
  if later and #later > 0 then P.Hold(later) end
  if not P.timer then P.Pump() end
  return #missing
end

------------------------------------------------------- the list to look over --

--- The lines: a heading per class (most first), then its players.
function P.ConfirmLines(pending, here, off)
  local by, order = {}, {}
  for _, e in ipairs(pending or {}) do
    local k = e.classFile or e.class or "?"
    if not by[k] then by[k] = { file = e.classFile, class = e.class or k, list = {} } order[#order + 1] = by[k] end
    table.insert(by[k].list, e)
  end
  table.sort(order, function(a, b)
    if #a.list ~= #b.list then return #a.list > #b.list end
    return tostring(a.class) < tostring(b.class)
  end)
  local out = {}
  for _, g in ipairs(order) do
    out[#out + 1] = { head = true, text = ("%s (%d)"):format(g.class, #g.list), file = g.file }
    table.sort(g.list, function(a, b) return a.name < b.name end)
    for _, e in ipairs(g.list) do out[#out + 1] = { entry = e, text = P.Short(e.name), file = g.file } end
  end
  -- IN WAVES (Arn, 15 Oct: "the raid leader sends out invites in waves, so once someone is in the
  -- raid or party it should have another column of already in the raid"): last, dimmed, no x
  here = here or {}
  if #here > 0 then
    out[#out + 1] = { head = true, here = true, text = ("Already with you (%d)"):format(#here) }
    local sorted = {}
    for _, e in ipairs(here) do sorted[#sorted + 1] = e end
    table.sort(sorted, function(a, b) return a.name < b.name end)
    for _, e in ipairs(sorted) do out[#out + 1] = { here = true, text = P.Short(e.name) } end
  end
  -- OFFLINE (17 Oct, the party list's check): last, dimmed, no x - the invite would only bounce
  off = off or {}
  if #off > 0 then
    out[#out + 1] = { head = true, here = true, text = ("Offline (%d)"):format(#off) }
    local sorted = {}
    for _, e in ipairs(off) do sorted[#sorted + 1] = e end
    table.sort(sorted, function(a, b) return a.name < b.name end)
    for _, e in ipairs(sorted) do out[#out + 1] = { here = true, text = P.Short(e.name) } end
  end
  return out
end

--- WHO IS ON, AS FAR AS THE CLIENT WILL SAY (Arn, 17 Oct: the party window's invite "sending the
--- invite right away ... i think we need to add the second screen of it doing the check to make sure
--- they are online"). Your guild roster, everyone in it, and your friends list: key -> { online,
--- class, classFile }. Somebody in neither is unknown - nil - and is invited on trust.
function P.Lookup()
  local out = {}
  if IsInGuild and IsInGuild() then
    local okN, n = pcall(GetNumGuildMembers)
    n = okN and plain(n) or 0
    for i = 1, (type(n) == "number" and n or 0) do
      local ok, name, _, _, _, class, _, _, _, online, _, classFile = pcall(GetGuildRosterInfo, i)
      name = ok and plain(name) or nil
      if type(name) == "string" then
        class, classFile, online = plain(class), plain(classFile), plain(online)
        out[P.Key(name) or "?"] = { online = online and true or false,
                                    class = type(class) == "string" and class or nil,
                                    classFile = type(classFile) == "string" and classFile or nil }
      end
    end
  end
  local FL = C_FriendList
  if FL and FL.GetNumFriends and FL.GetFriendInfoByIndex then
    local okN, n = pcall(FL.GetNumFriends)
    n = okN and plain(n) or 0
    for i = 1, (type(n) == "number" and n or 0) do
      local ok, f = pcall(FL.GetFriendInfoByIndex, i)
      local name = ok and type(f) == "table" and plain(f.name) or nil
      if type(name) == "string" and not out[P.Key(name) or "?"] then
        local class = plain(f.className)
        class = type(class) == "string" and class or nil
        -- a friend comes with the class's NAME only ("Mage"); the client's own table gives its file
        local file
        for _, t in ipairs({ LOCALIZED_CLASS_NAMES_MALE or {}, LOCALIZED_CLASS_NAMES_FEMALE or {} }) do
          for k, v in pairs(t) do if v == class then file = k end end
        end
        out[P.Key(name) or "?"] = { online = plain(f.connected) and true or false, class = class, classFile = file }
      end
    end
  end
  return out
end

--- The party list, checked: its missing names to invite (by class where known), those offline,
--- and those on it who are with you already.
function P.PartyEntries(db)
  local who, entries, offline, with = P.Lookup(), {}, {}, {}
  for _, n in ipairs(P.Missing(db)) do
    local w = who[P.Key(n) or "?"]
    if w and w.online == false then
      offline[#offline + 1] = { name = n }
    else
      entries[#entries + 1] = { name = n, class = (w and w.class) or "Unknown", classFile = w and w.classFile }
    end
  end
  local here = {}
  for _, m in ipairs(P.Members()) do here[m.key] = true end
  for _, n in ipairs(P.List(db)) do if here[P.Key(n) or "?"] then with[#with + 1] = { name = n } end end
  return entries, offline, with
end

--- THE OPEN LIST IS ONE LIST (Arn, 17 Oct, the party list open and a rank invited from the guild
--- view: "add to it"). A wave holds what it was built from - your party list, any ranks - and is
--- rebuilt from all of it: nobody twice, the x'd kept out, the header naming every part.
function P.WaveList(w)
  local entries, inGroup, offline, seen = {}, {}, {}, {}
  local function add(list, e)
    local k = P.Key(e.name) or "?"
    if not seen[k] then seen[k] = true list[#list + 1] = e end
  end
  local parts = {}
  if w.party then
    local e, off, with = P.PartyEntries(w.db)
    for _, x in ipairs(with) do add(inGroup, x) end
    for _, x in ipairs(e) do add(entries, x) end
    for _, x in ipairs(off) do add(offline, x) end
    parts[#parts + 1] = "your party list"
  end
  if w.ranks and next(w.ranks) then
    local e, g, found, label = P.RankPeople(w.ranks)
    for _, x in ipairs(g) do add(inGroup, x) end
    for _, x in ipairs(e) do add(entries, x) end
    if found then parts[#parts + 1] = label end
  end
  if w.people then                                          -- handed in from outside (BiSToolsAPI.InviteList): asked on trust
    local here = { [P.Key(UnitName("player")) or "?"] = true }
    for _, m in ipairs(P.Members()) do here[m.key] = true end
    for _, x in ipairs(w.people) do add(here[P.Key(x.name) or "?"] and inGroup or entries, x) end
    parts[#parts + 1] = w.label or "invites"
  end
  local left = {}
  for _, e in ipairs(entries) do if not w.dropped[P.Key(e.name) or "?"] then left[#left + 1] = e end end
  return left, inGroup, offline, #parts > 0 and table.concat(parts, " + ") or "invites"
end

--- LOOK IT OVER, THEN SEND (Arn, 15 Oct: a stray click must never invite in the heat of battle): `grow(w)` says who, the
--- phone's Party app shows them class by class, its SEND asks them. Answers how many wait to be sent. `fresh` = a list of its own.
function P.LookOver(grow, fresh)
  local DP = NS.DeckPages
  if not (DP and DP.PartyWave and DP.IsOn()) then return nil end
  return DP.PartyWave(grow, fresh)
end

-- WHAT THE GAME SAYS BACK (Arn, 15 Oct: "he is in a group, should also throw an error on here").
-- The invite's real answer comes as a system message, by the game's own format strings (so the client's language is the one
-- matched): somebody who said no, or cannot, is no longer ASKED - they can be asked again - and the app says why (`P.answer`).
P.REPLIES = {
  { "ERR_ALREADY_IN_GROUP_S", "%s is already in a group" },
  { "ERR_BAD_PLAYER_NAME_S", "can't find %s (offline?)" },
  { "ERR_DECLINE_GROUP_S", "%s declined" },              -- "Darthsidiouz Sithlord declines your group invitation."
}
local function pattern(fmt)
  if type(fmt) ~= "string" then return nil end
  local p = fmt:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%%%s", "(.+)")
  return "^" .. p .. "$"
end
function P.Heard(msg)
  msg = plain(msg)
  if type(msg) ~= "string" or next(P.out) == nil then return false end
  for _, r in ipairs(P.REPLIES) do
    local pat = pattern(_G[r[1]])
    local who = pat and msg:match(pat)
    local key = who and P.Key(who)
    if key and P.out[key] then
      P.out[key] = nil
      P.answer, P.answerAt = r[2]:format(P.Short(who)), (GetTime and GetTime()) or 0
      return true
    end
  end
  return false
end
do
  local heard = CreateFrame("Frame")
  heard:RegisterEvent("CHAT_MSG_SYSTEM")
  -- a protected call refused shows up as these, not as a Lua error
  heard:RegisterEvent("ADDON_ACTION_BLOCKED")
  heard:RegisterEvent("ADDON_ACTION_FORBIDDEN")
  heard:SetScript("OnEvent", function(_, event, msg, fn)
    if event == "CHAT_MSG_SYSTEM" then
      P.Heard(msg)
    elseif msg == ADDON and type(fn) == "string" and fn:lower():find("invite", 1, true) then
      P.Refused("", ("%s: %s is protected on this client"):format(event == "ADDON_ACTION_FORBIDDEN" and "forbidden" or "blocked", fn))
    end
  end)
  P.heard = heard
end

--- Leading: everyone out. Otherwise: you leave.
function P.Disband()
  if not P.Grouped() then return false end
  local lead = UnitIsGroupLeader and plain(UnitIsGroupLeader("player"))
  if lead == true then
    local uninvite = (C_PartyInfo and C_PartyInfo.UninviteUnit) or UninviteUnit
    for _, m in ipairs(P.Members()) do if uninvite then pcall(uninvite, m.name) end end
    NS.Print("party list: group disbanded")
  else
    local leave = (C_PartyInfo and C_PartyInfo.LeaveParty) or LeaveParty
    if leave then pcall(leave) end
    NS.Print("party list: you left the group")
  end
  return true
end

--- YOUR FRIENDS ONLINE, to pick from (Arn, 20 Oct, once the Friends list's right-click line had to go: "bummer
--- because it was an easy way to add a friend" - he picked a picker in our own window). Character friends
--- who are on, and Battle.net friends playing WoW on your side, by the character they're on: { name,
--- classFile }, by name. Only READS the friends list (as P.Lookup does) - Blizzard's list is never touched.
function P.FriendsOnline()
  local out, seen = {}, {}
  local function add(name, classFile)
    name = type(name) == "string" and name:gsub("%-.*$", "") or nil
    local k = name and P.Key(name)
    if not k or seen[k] or k == P.Key(UnitName("player")) then return end
    seen[k] = true
    out[#out + 1] = { name = name, classFile = classFile }
  end
  local function fileOf(className)
    for _, t in ipairs({ LOCALIZED_CLASS_NAMES_MALE or {}, LOCALIZED_CLASS_NAMES_FEMALE or {} }) do
      for k, v in pairs(t) do if v == className then return k end end
    end
  end
  local FL = C_FriendList
  if FL and FL.GetNumFriends and FL.GetFriendInfoByIndex then
    local okN, n = pcall(FL.GetNumFriends)
    n = okN and plain(n) or 0
    for i = 1, (type(n) == "number" and n or 0) do
      local ok, f = pcall(FL.GetFriendInfoByIndex, i)
      if ok and type(f) == "table" and plain(f.connected) then add(plain(f.name), fileOf(plain(f.className))) end
    end
  end
  local BN = C_BattleNet
  if BNGetNumFriends and BN and BN.GetFriendAccountInfo then
    local okN, n = pcall(BNGetNumFriends)
    n = okN and plain(n) or 0
    local okM, mine = pcall(UnitFactionGroup, "player")
    mine = okM and plain(mine) or nil
    for i = 1, (type(n) == "number" and n or 0) do
      local ok, a = pcall(BN.GetFriendAccountInfo, i)
      local g = ok and type(a) == "table" and plain(a.gameAccountInfo) or nil
      if type(g) == "table" and plain(g.isOnline) and plain(g.clientProgram) == (BNET_CLIENT_WOW or "WoW") then
        local side = plain(g.factionName)
        if not (mine and type(side) == "string" and side ~= mine) then        -- the other side can't be invited
          add(plain(g.characterName), fileOf(plain(g.className)))
        end
      end
    end
  end
  table.sort(out, function(a, b) return a.name < b.name end)
  return out
end

--- Your guildmates online now, not you: { name (no realm), rank, rankIndex }, by name.
function P.GuildOnline()
  local out = {}
  if not (IsInGuild and IsInGuild()) then return out end
  local okN, n = pcall(GetNumGuildMembers)
  n = okN and plain(n) or 0
  local me = P.Key(UnitName("player"))
  for i = 1, (type(n) == "number" and n or 0) do
    local ok, name, rank, rankIndex, _, class, _, _, _, online, _, classFile = pcall(GetGuildRosterInfo, i)
    if not ok then name = nil end
    class = plain(class)
    classFile = plain(classFile)
    name = plain(name)
    rank = plain(rank)
    rankIndex = plain(rankIndex)
    online = plain(online)
    if type(name) == "string" and online and P.Key(name) ~= me then
      out[#out + 1] = { name = (name:gsub("%-.*$", "")), rank = type(rank) == "string" and rank or nil,
                        rankIndex = tonumber(rankIndex) or 99,
                        class = type(class) == "string" and class or nil,
                        classFile = type(classFile) == "string" and classFile or nil }
    end
  end
  table.sort(out, function(a, b) return a.name < b.name end)
  return out
end

--- WHOLE RANKS (Arn, 15 Oct: "invite all rank <raider> and it invites anyone that has raider
--- rank"): the ranks with someone online, highest first, and how many.
function P.Ranks(online)
  local by, out = {}, {}
  -- EVERY RANK, even with nobody else online (Arn, 15 Oct: "im an officer and it does not show that
  -- rank" - he was the only Officer on, and you are never counted): the guild's own ladder first
  local okN, nr = pcall(function() return GuildControlGetNumRanks and GuildControlGetNumRanks() end)
  nr = okN and plain(nr) or 0
  for i = 1, (type(nr) == "number" and nr or 0) do
    local okR, name = pcall(GuildControlGetRankName, i)
    name = okR and plain(name)
    if type(name) == "string" and name ~= "" and not by[name] then
      by[name] = { rank = name, index = i - 1, n = 0 }      -- the roster's rankIndex starts at 0
      out[#out + 1] = by[name]
    end
  end
  for _, m in ipairs(online or P.GuildOnline()) do
    if m.rank then
      local r = by[m.rank]
      if not r then r = { rank = m.rank, index = m.rankIndex, n = 0 } by[m.rank] = r out[#out + 1] = r end
      r.n = r.n + 1
    end
  end
  table.sort(out, function(a, b) return a.index < b.index end)
  return out
end

--- Everyone online with that rank (any case), not with you: on the list to look over.
function P.InviteRank(db, rank)
  rank = (rank or ""):lower()
  -- a number is the rank's place in the list "/bist party rank" prints (Arn typed "rank 1")
  local nth = tonumber(rank)
  if nth then
    local r = P.Ranks()[nth]
    if not r then NS.Print("party list: no rank number %d online (/bist party rank lists them)", nth) return 0 end
    rank = r.rank:lower()
  end
  return P.InviteRanks(db, { [rank] = true })
end

--- SEVERAL RANKS AT ONCE (Arn, 17 Oct: "maybe we can select mutiple ranks raid night gm rank
--- selected officer and raiders"): `ranks` is a set of lower-case rank names. One wave, one list.
function P.InviteRanks(db, ranks)
  local keys, own = {}, {}
  for r in pairs(ranks or {}) do keys[#keys + 1] = r own[r] = true end   -- a copy: the app's picks move on
  ranks = own
  table.sort(keys)
  if #keys == 0 then NS.Print("party list: pick a rank first") return 0 end
  local entries, inGroup, found, label = P.RankPeople(ranks)
  if not found then NS.Print("party list: nobody online with the rank %s", table.concat(keys, ", ")) return 0 end
  if not P.Leads() then NS.Print("party list: only the leader (or an assistant) can invite") return 0 end
  -- A WAVE (Arn, 15 Oct: "the raid leader generates a list, sends out invites, can leave it open - it regenerates with new
  -- people that log on ... and can click invite again"): rebuilt from the same ranks at every look, whoever was taken OUT stays
  -- out, and a list already open takes the ranks in (17 Oct, "add to it").
  local n = P.LookOver(function(w)
    w.ranks = w.ranks or {}
    for r in pairs(ranks) do w.ranks[r] = true end
  end)
  if not n then NS.NeedPhone("the list to look over") return 0 end
  if n == 0 then NS.Print("party list: everyone in %s is already with you", label) end
  return n
end

--- Those ranks' people online: those to invite, those already with you, whether any, the label
--- ("<Officer> + <Raider>", highest rank first). `ranks` is one lower-case name or a set of them.
function P.RankPeople(ranks)
  if type(ranks) == "string" then ranks = { [ranks] = true } end
  local here = { [P.Key(UnitName("player")) or "?"] = true }
  for _, m in ipairs(P.Members()) do here[m.key] = true end
  local entries, inGroup, found, named = {}, {}, false, {}
  for _, m in ipairs(P.GuildOnline()) do
    if m.rank and ranks[m.rank:lower()] then
      found = true
      named[m.rank] = named[m.rank] or (m.rankIndex or 99)
      if not here[P.Key(m.name) or "?"] then entries[#entries + 1] = m else inGroup[#inGroup + 1] = m end
    end
  end
  local order = {}
  for r in pairs(named) do order[#order + 1] = r end
  table.sort(order, function(a, b) if named[a] ~= named[b] then return named[a] < named[b] end return a < b end)
  for i, r in ipairs(order) do order[i] = "<" .. r .. ">" end
  return entries, inGroup, found, found and table.concat(order, " + ") or nil
end

------------------------------------------------------------- the right-click line --
-- "Add to party list", in the BiS section of a party or raid member's menu (Arn, 15 Oct). The game's own
-- Menu.ModifyMenu, as the rivals' lines are; never inside an instance (RC.MenuSafe).
P.MENUS = { "PARTY", "RAID_PLAYER", "RAID", "TARGET", "FOCUS", "PLAYER",
  -- FRIEND is a chat name's menu too. The Friends list's own menus are left alone (Arn's BugGrabber,
  -- 20 Oct: a line there tainted the list's refresh - SearchFriends refused; RC.FromFriendsList):
  -- a friend goes on the party list by /bist party add <name>, or from a chat name
  "FRIEND" }

local function field(ctx, k)
  local ok, v = pcall(function() return ctx[k] end)
  return ok and plain(v) or nil
end

function P.MenuLine(db, root, ctx, kind)
  if not (R:Enabled("party") and root and root.CreateButton) then return end
  local RC = NS.Recap
  if RC and RC.MenuSafe and not RC.MenuSafe() then return end
  if kind ~= "GUILD" and RC and RC.FromFriendsList and RC.FromFriendsList(ctx, kind) then return end   -- (see P.MENUS)
  local name
  if kind == "GUILD" then
    if not db.guildMenu then return end             -- switched off since: nothing until the /reload
    name = RC and RC.MenuName and RC.MenuName(ctx)
  elseif (RC and RC.FRIEND_MENUS and RC.FRIEND_MENUS[kind or ""]) or field(ctx, "bnetIDAccount") ~= nil then
    -- a friend: whoever it is (a Battle.net friend by the character they're playing in this game)
    name = RC and RC.FriendName and RC.FriendName(ctx)
  else
    -- ANY FRIENDLY PLAYER, not just your group (Arn, 15 Oct, right-clicking someone in Orgrimmar:
    -- "why cant i add them to the party list? is that only for people in the party?"). Not you,
    -- and not the other faction - you could not invite them anyway.
    local unit = field(ctx, "unit")
    if type(unit) ~= "string" then return end
    local okP, friendly = pcall(function()
      return UnitIsPlayer(unit) and UnitIsFriend("player", unit) and not UnitIsUnit(unit, "player")
    end)
    if not okP or plain(friendly) ~= true then return end
    name = plain(GetUnitName and GetUnitName(unit, true) or UnitName(unit))
  end
  if not P.Key(name) then return end
  local on = P.Has(db, name)
  if RC and RC.Section then RC.Section(root) elseif root.CreateDivider then root:CreateDivider() end
  root:CreateButton(on and "Remove from party list" or "Add to party list", function()
    if on then P.Remove(db, name) else P.Add(db, name) end
    NS.Print("party list: %s %s (%d on it)", name, on and "removed" or "added", #P.List(db))
  end)
end

-- THE GUILD WINDOW'S MENU (Arn, 15 Oct: "from the guild window to add them to the party list same
-- as from the friend list"). The one menu the family stays out of: Olympus found a line there left
-- promote / demote / remove refused for officers (RC.MenuAllowed). So it is a SWITCH, off by
-- default, and while off the menu is never even hooked; on, it hooks at once. Arn tests it once
-- (add someone, then promote or demote someone) - if Forever refuses, it stays off. Turning it
-- off takes a /reload to unhook.
P.GUILD_MENUS = { "COMMUNITIES_GUILD_MEMBER", "COMMUNITIES_WOW_MEMBER", "GUILD" }
function P.HookGuildMenus(db)
  if P.guildHooked or not db.guildMenu or not (Menu and type(Menu.ModifyMenu) == "function") then return false end
  P.guildHooked = true
  for _, kind in ipairs(P.GUILD_MENUS) do
    pcall(Menu.ModifyMenu, "MENU_UNIT_" .. kind, function(_, root, ctx) P.MenuLine(db, root, ctx, "GUILD") end)
  end
  return true
end

function P.HookMenus(db)
  if P.menusHooked or not (Menu and type(Menu.ModifyMenu) == "function") then return false end
  P.menusHooked = true
  for _, kind in ipairs(P.MENUS) do
    pcall(Menu.ModifyMenu, "MENU_UNIT_" .. kind, function(_, root, ctx) P.MenuLine(db, root, ctx, kind) end)
  end
  return true
end

------------------------------------------------------- when you last grouped --
-- (Arn, 17 Oct, with Blizzard's Recent Allies open: "maybe the list can add a little note of the
-- last time we were partied?") Our own record - the client's Recent Allies is unmeasured on Forever:
-- db.lastWith[key] = { t, zone } for everyone you group with, written at each group change, and
-- again for whoever just LEFT, so the time is when you parted. Event-only; nothing ticks. At most
-- P.LAST_MAX people, the longest-unseen dropped first.
P.LAST_MAX = 200

function P.NoteTogether(db)
  if type(db) ~= "table" then return 0 end
  db.lastWith = type(db.lastWith) == "table" and db.lastWith or {}
  local now = (time and time()) or 0
  local zone = GetRealZoneText and plain(GetRealZoneText())
  zone = type(zone) == "string" and zone ~= "" and zone or nil
  local cur, n = {}, 0
  for _, m in ipairs(P.Members()) do
    cur[m.key] = true
    db.lastWith[m.key] = { t = now, zone = zone }
    n = n + 1
  end
  for k in pairs(P.together or {}) do
    if not cur[k] and db.lastWith[k] then db.lastWith[k].t, db.lastWith[k].zone = now, zone or db.lastWith[k].zone end
  end
  P.together = cur
  local count, oldestK, oldestT = 0, nil, nil
  for k, v in pairs(db.lastWith) do
    count = count + 1
    if not oldestT or (v.t or 0) < oldestT then oldestK, oldestT = k, v.t or 0 end
  end
  if count > P.LAST_MAX and oldestK then db.lastWith[oldestK] = nil end
  return n
end

--- "now", "5m", "3h", "2d", "6w" - short enough to sit after a name.
function P.Ago(t, now)
  if type(t) ~= "number" then return nil end
  local s = math.max(0, (now or (time and time()) or 0) - t)
  if s < 60 then return "now" end
  if s < 3600 then return ("%dm"):format(math.floor(s / 60)) end
  if s < 86400 then return ("%dh"):format(math.floor(s / 3600)) end
  if s < 86400 * 28 then return ("%dd"):format(math.floor(s / 86400)) end
  return ("%dw"):format(math.floor(s / (86400 * 7)))
end

------------------------------------------------------------------ the tool --

local ev = CreateFrame("Frame")
ev:RegisterEvent("GROUP_ROSTER_UPDATE")
ev:RegisterEvent("PLAYER_LOGOUT")
ev:SetScript("OnEvent", function(_, event)
  -- logging out parts you from everyone: the group is still there to read, so write it as now
  if event == "PLAYER_LOGOUT" then
    local db = P.db
    if type(db) == "table" and type(db.lastWith) == "table" then
      local now = (time and time()) or 0
      for k in pairs(P.together or {}) do if db.lastWith[k] then db.lastWith[k].t = now end end
    end
    return
  end
  if P.held then P.Held() end
  if R:Enabled("party") then P.NoteTogether(P.db) end
end)
P.events = ev

R:Register({
  name = "party",
  -- OFF until turned on (Arn, 15 Oct: "start with this option for the party in tools off so the BiS
  -- toolbox is not overwhelming")
  defaultOff = true,
  desc = "your usual group: invite them all, or disband, in one click",
  usage = "/bist party [save | add <name> | remove <name> | list | clear | invite | rank <rank> | keyword <word> | disband]",
  defaults = {},
  options = {
    { kind = "button", label = "save my group as the list", help = "Everyone you're grouped with now becomes your party list. INVITE in the Party app then asks them all back in one click.",
      button = "save", action = function(db)
        local n = P.SaveGroup(db)
        NS.Print(n > 0 and ("party list: %d saved"):format(n) or "party list: you're not in a group - nobody to save")
      end },
    { kind = "toggle", label = "add from the guild window", help = "Puts 'Add to party list' on a guildmate's right-click in the guild window. TEST IT ONCE: the game may then refuse Promote / Demote / Remove for officers until a /reload. Off by default; turning it off needs a /reload.",
      get = function(db) return db.guildMenu == true end,
      set = function(db, on) db.guildMenu = on and true or false if on then P.HookGuildMenus(db) end end },
    -- the hands-off switches (Tools/PartyAuto.lua), all off until turned on
    { kind = "toggle", label = "accept invites from the guild", help = "A guildmate's party invite is accepted for you. Matched by who they really are, not just a first name.",
      get = function(db) return db.acceptGuild == true end, set = function(db, on) db.acceptGuild = on and true or nil end },
    { kind = "toggle", label = "accept invites from friends", help = "A friend's party invite - a character friend or a Battle.net friend - is accepted for you.",
      get = function(db) return db.acceptFriends == true end, set = function(db, on) db.acceptFriends = on and true or nil end },
    { kind = "toggle", label = "invite on a whispered keyword", help = "Whoever whispers you the keyword gets a party invite (you must lead, or be on your own). Past five, the party becomes a raid by itself.",
      get = function(db) return db.keyword == true end, set = function(db, on) db.keyword = on and true or nil end },
    { kind = "seg", label = "keyword", values = P.KEYWORDS, when = function(db) return db.keyword == true end,
      help = "The word to whisper. Any case; spaces around it don't matter. Another word: /bist party keyword <word>.",
      get = function(db) return P.Keyword(db) end, set = function(db, v) db.keywordText = v end },
    { kind = "seg", label = "keyword from", values = { "known", "anyone" }, when = function(db) return db.keyword == true end,
      help = "Who the keyword works for: known - your guild and your friends only; anyone - whoever whispers it.",
      get = function(db) return db.keywordFrom == "anyone" and "anyone" or "known" end,
      set = function(db, v) db.keywordFrom = (v == "anyone") and "anyone" or nil end },
    { kind = "button", label = "clear the list", help = "Empty the party list.",
      button = "clear", action = function(db) db.names = {} NS.Print("party list: cleared") end },
  },
  OnInit = function(_, db) P.db = db end,
  OnLogin = function(_, db) P.db = db P.HookMenus(db) P.HookGuildMenus(db) P.NoteTogether(db) end,
  OnSlash = function(_, db, args)
    P.db = db
    local verb, rest = (args or ""):match("^(%S*)%s*(.-)%s*$")
    verb = (verb or ""):lower()
    if verb == "save" then
      local n = P.SaveGroup(db)
      NS.Print(n > 0 and ("party list: %d saved"):format(n) or "party list: you're not in a group - nobody to save")
    elseif verb == "add" then
      local ok, why = P.Add(db, rest)
      NS.Print(ok and ("party list: %s added (%d on it)"):format(rest, #P.List(db)) or ("party list: " .. tostring(why)))
    elseif verb == "remove" then
      NS.Print(P.Remove(db, rest) and ("party list: %s removed"):format(rest) or ("party list: %s is not on it"):format(rest))
    elseif verb == "clear" then
      db.names = {}
      NS.Print("party list: cleared")
    elseif verb == "invite" then
      P.Invite(db)
    elseif verb == "rank" then
      if rest == "" then
        local ranks = {}
        for i, r in ipairs(P.Ranks()) do ranks[#ranks + 1] = ("%d. %s (%d)"):format(i, r.rank, r.n) end
        NS.Print("ranks online: %s - /bist party rank <name or number> invites them all", #ranks > 0 and table.concat(ranks, ", ") or "nobody")
      else
        P.InviteRank(db, rest)
      end
    elseif verb == "keyword" then
      local word = rest:match("^(%S+)")
      if word then db.keywordText = word:lower() end
      NS.Print("party: the keyword is \"%s\" - invite on it is %s", P.Keyword(db), db.keyword and "on" or "off (options)")
    elseif verb == "disband" then
      if not P.Disband() then NS.Print("party list: you're not in a group") end
    else                                                        -- (the bare word is its app: DP.Command)
      if verb == "" and not (NS.DeckPages and NS.DeckPages.IsOn()) then NS.NeedPhone("your party list") end
      local list = P.List(db)
      NS.Print("party list (%d): %s", #list, #list > 0 and table.concat(list, ", ") or "empty - /bist party save, or right-click a party member")
    end
  end,
})
