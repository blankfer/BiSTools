-- BiSTools / Tools / Call.lua - CALLING SOMEBODY (NS.Call, tool `calls`, 24 Dec 2026).
--
-- Arn: "phone calls first" - "they arent in the same guild and wont be in the same party so they will need to find a way to communicate". His picks on
-- https://claude.ai/artifact/4vtYsjCqXzAzRSMLpudxQM: while you talk only the black pill stays wide; the green telephone stands in a conversation and on
-- somebody's page; guild, friends and my group may ring; the microphone is off until you press it.
-- A CALL = a ring over Wire.lua's hidden line, then the game's own invite (its voice knows parties only), then the party's voice, joined MUTED.
--   C.Dial{ name =, tag = }     C.Accept()     C.Hang()     C.Mute()     C.Why(to) = why this one can't be rung now, or nil     C.Can() (see there)
-- WHAT IS SAID (a line is "1" + a letter + this):
--   c id:can:guid:name   I ring you         r id   it rings here        a id:way:name   yes       n id   no       e id   it is over
--   can = "s" I am alone, "l" I may invite.  way = "i" you invite me, "g" I invite you, "=" we are in one group, "x" we are in two groups.
-- Nobody is told why a phone stays quiet: a fight, silence, a stranger, a call already: they hear nothing but "did not answer".
-- NEVER voice without your own click (CALL or ACCEPT), nothing is ever recorded, and your microphone, login and room are put back as they were.
-- One PC has one voice: two accounts beside each other throw each other out (measured 24 Dec), the call itself goes on in the group.
-- LEAN: nothing runs without a call; during one a few events and the pill's own look (DeckTalk.lua).
local _, NS = ...
local R, W, L = NS.Registry, NS.Wire, NS.Link
local C = { rang = {} }
NS.Call = C
C.NEAR, C.RINGS, C.WAIT, C.JOIN, C.VOICE = 3, 20, 24, 15, 15          -- s: their phone must say it rings, it rings, no answer, the group, the voice
C.TWICE, C.REST, C.KEEP = 2, 600, 30                                  -- one caller rings so often in so many s; calls in the list
C.TONE = 4                                                            -- s from one tone in your ear to the next, while it rings over there
C.LATE = 4                                                            -- s after the login the room is asked for, if no event came

local function plain(v) if v == nil or (issecretvalue and issecretvalue(v)) then return nil end return v end
local function G(n) return rawget(_G, n) end
local function ask(fn, ...) if type(fn) ~= "function" then return nil end local ok, a, b = pcall(fn, ...) if ok then return plain(a), plain(b) end end
local function now() return ask(G("GetTime")) or 0 end
local function wall() return ask(G("GetServerTime")) or 0 end
local function after(s, fn) local T = G("C_Timer") if T and T.After then T.After(s, fn) end end
local function deck() local T = G("BiSTheme") local D = T and T.Deck return D and D.Talk and D.Ring and D or nil end
local function dirty() local D = deck() if D then D.Dirty(true) end end
function C.On() return R:Enabled("calls") and W.live and true or false end
function C.DB()
  local db = L.DB()
  db.recent = type(db.recent) == "table" and db.recent or {}
  return db
end
local function clock(s) s = math.max(0, math.floor(s)) return ("%d:%02d"):format(math.floor(s / 60), s % 60) end
C.Clock = clock

-- WHO, AND IN WHICH GROUP ---------------------------------------------------------------------------------------------------------------
--- "s" = alone, "l" = in a group and I may invite one more, "m" = in a group and I may not.
function C.Can()
  if not ask(G("IsInGroup")) then return "s" end
  local P = NS.Party
  local n = tonumber((ask(G("GetNumGroupMembers")))) or 0
  return P and P.Leads() and (ask(G("IsInRaid")) or n < 5) and "l" or "m"
end
--- In my group? nil = the game does not say now (names are hidden in some fights): never a reason to hang up.
function C.With(key)
  if not ask(G("IsInGroup")) then return false end
  if NS.Status.Group(key) then return true end
  if ask(G("InCombatLockdown")) or W.Closed() then return nil end
  return false
end
local function linked(name) for _, l in ipairs(L.List()) do if W.Key(l.name) == W.Key(name) then return true end end return false end
function C.May(name, guid, bn) return bn and true or linked(name) or L.Knows(name, guid) end
function C.Why(to)
  if not C.On() then return "Phone is off" end
  if C.now then return "You are on the phone" end
  if W.Closed() then return "Not in a boss fight" end
  if to.name and W.Key(to.name) == W.Key(W.Me() or "") then return "That is you" end
  if C.Can() == "m" and not (to.name and C.With(W.Key(to.name))) then return "Your group's leader has to invite" end
end

-- THE LIST ------------------------------------------------------------------------------------------------------------------------------
function C.Keep(c, how, secs)
  local list = C.DB().recent
  table.insert(list, 1, { name = c.name, tag = c.tag, at = wall(), how = how, secs = secs })
  while #list > C.KEEP do table.remove(list) end
  dirty()
end
local function info(c, need, row)                            -- (one small card: what became of it)
  C.said = { words = need, till = now() + 20 }
  local D = deck()
  if D then D.Ring{ id = "callover", kind = "callover", small = not row and true or nil, renew = true, rings = 0, hush = false, secs = row and 12 or nil, title = c.name, need = need, face = c.face, letter = c.name:sub(1, 1), row = row } end
  dirty()
end
function C.Said() local s = C.said if s and now() < s.till then return s.words end C.said = nil end
local function first(c) return c.name:match("^%S+") or c.name end
local function missed(c)
  C.Keep(c, "missed")
  local D = deck()
  if D and D.Notify then
    D.Notify{ kind = "calls", id = "missed:" .. W.Key(c.name), title = c.name, line = "Missed call", letter = c.name:sub(1, 1), quiet = true, again = true, once = true,
      yes = { word = "CALL", fn = function() return C.Dial{ name = c.name, tag = c.tag } and true or false end } }
  end
end

-- VOICE ---------------------------------------------------------------------------------------------------------------------------------
-- As measured 24 Dec: mute, log in, ask for the party's room about 4 s later. Service 1 (Discord's) calls it kind 5, the game's own (0) kind 2.
C.EVENTS = { "VOICE_CHAT_LOGIN", "VOICE_CHAT_LOGOUT", "VOICE_CHAT_CHANNEL_JOINED", "VOICE_CHAT_CHANNEL_REMOVED", "GROUP_ROSTER_UPDATE", "PARTY_INVITE_REQUEST" }
local function V() local v = G("C_VoiceChat") return type(v) == "table" and v or nil end
function C.HasVoice()
  local v = V()
  if not v or not v.RequestJoinChannelByChannelType or not v.SetMuted then return false end
  return ask(v.IsEnabled) ~= false and ask(v.CanPlayerUseVoiceChat) ~= false and ask(v.IsParentalDisabled) ~= true
end
local function kind(v) return ask(v.GetActiveVoiceProviderID) == 1 and 5 or 2 end
local function voiceOut(c, why) c.voice, c.no = "none", why dirty() end
local function askRoom(c)
  local v = V()
  if C.now ~= c or c.voice ~= "wait" or c.asked then return end
  c.asked, C.asking = true, true
  pcall(v.SetMuted, true)
  if not pcall(v.RequestJoinChannelByChannelType, kind(v), true) then voiceOut(c, "no voice here") end
end
function C.JoinVoice(c)
  local v = V()
  if ask(G("IsInRaid")) then return voiceOut(c, "you are in a raid") end      -- (its room is everybody's)
  if not C.HasVoice() then return voiceOut(c, "voice is off in the game") end
  c.was = { muted = ask(v.IsMuted) and true or false, on = ask(v.IsLoggedIn) and true or false }
  local room = ask(v.GetActiveChannelID)
  if room then
    local ch = ask(v.GetChannel, room)
    if type(ch) == "table" and plain(ch.channelType) == kind(v) then c.voice, c.room = "in", room return dirty() end      -- (you were in it already: it stays yours)
    c.was = nil
    return voiceOut(c, "you are in another voice room")
  end
  c.voice, c.ours = "wait", true
  pcall(v.SetMuted, true)
  if c.was.on then askRoom(c)
  else
    if v.RestoreActiveVoiceProvider then pcall(v.RestoreActiveVoiceProvider) end
    pcall(v.Login, kind(v))
    after(C.LATE, function() askRoom(c) end)
  end
  after(C.VOICE, function() if C.now == c and c.voice == "wait" then voiceOut(c, "no voice came") end end)
end
--- Your voice as it was. `quick` = the game is closing: no time for a second look.
local function putBack(c, quick)
  local v, was = V(), c.was
  if not (v and was) then return end
  c.was = nil
  pcall(v.SetMuted, true)
  if c.ours then
    local room = c.room or ask(v.GetActiveChannelID)
    if room then pcall(v.LeaveChannel, room) end
  end
  local function rest()
    if C.now and C.now.was then C.now.was = was return end    -- (a new call already: it puts back what was before both)
    if c.ours and not was.on then pcall(v.Logout) end
    pcall(v.SetMuted, was.muted)
  end
  if quick or not c.ours then rest() else after(2, rest) end
end
function C.Muted() local v = V() return not v or ask(v.IsMuted) ~= false end
function C.Mute()
  local c, v = C.now, V()
  if not (c and v and c.voice == "in") then return end
  pcall(v.SetMuted, not C.Muted())
end

-- THE PILL ------------------------------------------------------------------------------------------------------------------------------
local STATE = { dial = "Calling", ring = "Ringing", join = "Connecting" }
--- What the pill says under the name.
function C.Line()
  local c = C.now
  if not c then return "" end
  if c.state ~= "talk" then return STATE[c.state], "ink2" end
  local t = clock(now() - c.since)
  if c.voice == "wait" then return t .. "  voice is coming", "ink2" end
  if c.voice ~= "in" then return t .. "  in your group, no voice", "warn" end
  if C.Muted() then return t .. "  your mic is off", "ink2" end
  local v = V()
  return t .. (ask(v.GetCommunicationMode) == 0 and "  hold your talk key" or "  they hear you"), "good"
end
local function pill(c)
  local D = deck()
  if D then D.Talk{ name = c.name, face = c.face, letter = c.name:sub(1, 1), sub = C.Line, hang = function() C.Hang() end, press = C.Mute,
    key = function() return C.now == c and c.state == "talk" and c.voice == "in" and (C.Muted() and "UNMUTE" or "MUTE") or nil end } end
end
local function listen(on)
  if on and not C.ev then
    C.ev = CreateFrame("Frame")
    C.ev:SetScript("OnEvent", function(_, e, ...) C.OnEvent(e, ...) end)
  end
  if C.ev then for _, e in ipairs(C.EVENTS) do pcall(on and C.ev.RegisterEvent or C.ev.UnregisterEvent, C.ev, e) end end
end
local function face(c)
  local F = NS.Faces
  if not (F and F.Of) then return nil end
  local ok, f = pcall(F.Of, W.Key(c.name), { name = c.name, guid = c.guid })
  return ok and f or nil
end
local function say(c, letter, rest, keep) return W.Send(c.to, "1" .. letter .. c.id .. (rest and ":" .. rest or ""), keep) end
local function start(c) c.face = face(c) C.now, C.said = c, nil listen(true) return c end
--- It is over: `words` for the card (nil = none), `tell` = say so over there.
local function over(c, words, tell, row)
  if C.now ~= c then return end
  local D = deck()
  local secs = c.since and now() - c.since or nil
  if tell then say(c, "e", nil, true) end
  C.now = nil
  if D then D.ToneStop() D.RingDrop("call:" .. c.id) D.TalkDone() end
  L.Over("call:" .. c.id)
  putBack(c)
  if not c.missed then C.Keep(c, c.out and "out" or "in", secs) end
  after(C.VOICE + 5, function() if not C.now then listen(false) C.asking = nil end end)      -- (a room that still comes in is left again: OnEvent)
  if words then info(c, words, row) end
  dirty()
end
C.Over = over

-- RINGING SOMEBODY ----------------------------------------------------------------------------------------------------------------------
local function invite(name)
  local I = G("C_PartyInfo")
  local ok = pcall(I and I.InviteUnit or G("InviteUnit"), name)
  return ok
end
local function id() local t = {} for i = 1, 8 do t[i] = string.char(97 + math.random(0, 25)) end return table.concat(t) end
--- In your click. -> true, or nil and why (C.said has it for the page too).
function C.Dial(to)
  local why = C.Why(to)
  local name = to.name or to.tag and tostring(to.tag):gsub("#.*$", "")
  if not why and not name then why = "Nobody to call" end
  if why then C.said = { words = why, till = now() + 10 } dirty() return nil, why end
  local c = start{ id = id(), out = true, name = name, tag = to.tag, key = W.Key(name), to = { name = to.name, tag = to.tag }, state = "dial", at = now() }
  local ok, no = say(c, "c", C.Can() .. ":" .. (ask(G("UnitGUID"), "player") or "") .. ":" .. (W.Me() or ""))
  if not ok then over(c, no == "offline" and "Not online" or no == "closed" and "Not in a boss fight" or "The call did not go out") return nil, no end
  pill(c)
  after(C.NEAR, function() if C.now == c and c.state == "dial" then C.NoPhone(c) end end)
  after(C.WAIT, function() if C.now == c and (c.state == "ring" or c.state == "dial") then over(c, "No answer", true) end end)
  return true
end
--- Nothing rang over there: no BiS Tools, Phone switched off, or a phone that stays quiet. We do not know which, and say so.
function C.NoPhone(c)
  local row = {}
  if c.to.name then
    row[1] = { word = "WHISPER", main = true, fn = function() if NS.Messages and NS.Messages.Start then NS.Messages.Start(c.name) end NS.DeckPages.OpenApp("messages") end }
    if C.Can() ~= "m" and not C.With(c.key) then row[2] = { word = "INVITE", fn = function() return invite(c.name) and "Invited" or "It did not go out" end } end
  end
  over(c, "Their phone did not answer", true, row[1] and row or nil)
end

-- BEING RUNG ----------------------------------------------------------------------------------------------------------------------------
local function often(key)                                    -- (one caller, twice in ten minutes; then only the list knows)
  local t, r = now(), C.rang[key]
  if not r or t - r.at > C.REST then r = { at = t, n = 0 } C.rang[key] = r end
  r.n = r.n + 1
  return r.n > C.TWICE
end
W.On("c", function(rest, who)
  local cid, can, guid, name = rest:match("^(%l+):([slm]):([^:]*):(.*)$")
  name = who.name or W.Name(name)
  if not (C.On() and cid and #cid == 8 and name) or who.bn and not W.Plays(who.bn, name) then return end
  if not C.May(name, guid, who.bn) then return end
  local c = { id = cid, name = name, key = W.Key(name), to = { name = who.name, bn = who.bn }, tag = nil, can = can, guid = guid:match("^Player%-[%w%-]+$"), state = "in", at = now() }
  local D, o = deck(), C.now
  if o and o.out and o.key == c.key and (o.state == "dial" or o.state == "ring") then      -- (you ring each other: one of the two calls stays, no phone rings)
    if o.id < c.id then return end
    L.Over("call:" .. o.id)
    C.now, c.gone = c, function() end
    return C.Accept(c)
  end
  if o or often(c.key) or not D then return missed(c) end
  c.face = face(c)
  local function gone(how)
    L.Over("call:" .. c.id)
    if how == "yes" then return end
    if C.now == c then C.now = nil listen(false) end
    if how == "no" then say(c, "n") C.Keep(c, "no") else missed(c) end
  end
  local got = D.Ring{ id = "call:" .. c.id, kind = "calls", kindName = "Calls", call = true, secs = C.RINGS, head = "CALL", title = c.name, need = "is calling", face = c.face, letter = c.name:sub(1, 1),
    yes = { word = "ACCEPT", fn = function() C.Accept(c) end }, no = { word = "DECLINE" }, gone = gone }
  if not got then return missed(c) end
  C.now, c.gone = c, gone
  say(c, "r")
  L.Tell({ id = "call:" .. c.id, kind = "calls", title = c.name, line = "is calling" }, c.key)
end)
--- The green telephone, in your click.
function C.Accept(c)
  c = c or C.now
  if not c or C.now ~= c or c.state ~= "in" then return nil end
  local D, mine = deck(), C.Can()
  if D then D.RingDrop("call:" .. c.id) end                  -- (the pill goes on from here)
  L.Over("call:" .. c.id)
  C.rang[c.key] = nil
  local way = C.With(c.key) and "=" or mine == "s" and c.can ~= "m" and "i" or mine == "l" and c.can == "s" and "g" or "x"
  if way == "i" then c.expect = now() + C.JOIN end
  start(c)
  if not say(c, "a", way .. ":" .. (W.Me() or "")) then return over(c, "They are gone") end
  if way == "x" then return over(c, "You are both in a group already") end
  if way == "g" then invite(c.name) end
  c.state = "join"
  pill(c)
  C.Meet(c)
end
--- Both in one group? Then we talk; else for so long.
function C.Meet(c)
  if C.now ~= c or c.state ~= "join" then return end
  if C.With(c.key) then
    c.state, c.since, c.expect = "talk", now(), nil
    C.JoinVoice(c)
    pill(c)
    return dirty()
  end
  if not c.meet then
    c.meet = true
    after(C.JOIN, function() if C.now == c and c.state == "join" then over(c, "You did not get into one group", true) end end)
  end
end

-- WHAT THEY SAY -------------------------------------------------------------------------------------------------------------------------
local function mine(cid, who)                                -- (only the one this call is with)
  local c = C.now
  if not c or c.id ~= cid then return nil end
  if who.bn then return (c.tag or c.to.bn) and c or nil end
  return W.Key(who.name) == c.key and c or nil
end
--- What you hear while it rings over there.
local function ear(c)
  local D = deck()
  if C.now ~= c or c.state ~= "ring" or not D then return end
  D.Tone("dial")
  after(C.TONE, function() ear(c) end)
end
W.On("r", function(cid, who) local c = mine(cid, who) if c and c.out and c.state == "dial" then c.state = "ring" ear(c) end end)
W.On("n", function(cid, who) local c = mine(cid, who) if c and c.out and c.state ~= "talk" then over(c, first(c) .. " can't talk now") end end)
W.On("a", function(rest, who)
  local cid, way, name = rest:match("^(%l+):([ig=x]):(.*)$")
  local c = cid and mine(cid, who)
  if not (c and c.out and (c.state == "dial" or c.state == "ring")) then return end
  name = who.name or W.Name(name)
  if name and (who.name or W.Plays(who.bn, name)) then c.name, c.key = name, W.Key(name) end      -- (a Battle.net friend: who they play)
  if way == "x" then return over(c, "You are both in a group already") end
  c.state = "join"
  if deck() then deck().ToneStop() end
  if way == "i" then invite(c.name) elseif way == "g" then c.expect = now() + C.JOIN end
  pill(c)
  C.Meet(c)
end)
local function stay(c)                                       -- (the group the call made: yours to leave)
  if not c.made or ask(G("InCombatLockdown")) or (tonumber((ask(G("GetNumGroupMembers")))) or 0) > 2 then return nil end
  return { { word = "STAY", main = true, fn = function() end }, { word = "LEAVE GROUP", fn = function() local I = G("C_PartyInfo") pcall(I and I.LeaveParty or G("LeaveParty")) end } }
end
W.On("e", function(cid, who)
  local c = mine(cid, who)
  if not c then return end
  if c.state == "in" then
    local D = deck()
    if D then D.RingDrop("call:" .. c.id) end
    return c.gone("missed")
  end
  over(c, c.since and "Call over, " .. clock(now() - c.since) or first(c) .. " hung up", nil, c.since and stay(c))
end)
--- The red telephone.
function C.Hang()
  local c = C.now
  if not c then return false end
  if c.state == "in" then local D = deck() if D then D.RingDrop("call:" .. c.id) end c.gone("no") return true end
  local row = c.since and stay(c)
  over(c, row and "Call over, " .. clock(now() - c.since) or nil, true, row)
  return true
end
--- The game is closing, or a /reload: no room and no open microphone stay behind.
function C.Bye()
  local c = C.now
  if not c then return end
  say(c, c.state == "in" and "n" or "e")
  C.Keep(c, c.out and "out" or c.state == "in" and "missed" or "in", c.since and now() - c.since or nil)      -- (it was a call all the same)
  C.now = nil
  if deck() then deck().ToneStop() end
  putBack(c, true)
end
function C.Gone(key)                                         -- ("No player named ...": the wire heard it)
  local c = C.now
  if c and c.out and c.state == "dial" and c.key == key then over(c, "Not online") end
end

function C.OnEvent(event, ...)
  local c = C.now
  if event == "PARTY_INVITE_REQUEST" then
    if not (c and c.expect and now() < c.expect) then return end
    local name = plain((...))
    if type(name) ~= "string" then return end
    local key = W.Key(name)
    if key ~= c.key and not (not key:find(" ", 1, true) and key == c.key:match("^%S+")) then return end      -- (that one invite, nobody else's)
    c.expect = nil
    if pcall(G("AcceptGroup")) then if G("StaticPopup_Hide") then pcall(G("StaticPopup_Hide"), "PARTY_INVITE") end end
  elseif event == "GROUP_ROSTER_UPDATE" then
    if not c then return end
    if c.state == "join" then
      C.Meet(c)
      if c.state == "talk" then c.made = (tonumber((ask(G("GetNumGroupMembers")))) or 0) == 2 end
    elseif c.state == "talk" and C.With(c.key) == false then over(c, "Call over, " .. clock(now() - c.since), true) end
  elseif event == "VOICE_CHAT_LOGIN" then if c then askRoom(c) end
  elseif event == "VOICE_CHAT_CHANNEL_JOINED" then
    local v = V()
    if c and c.voice == "wait" then
      C.asking = nil
      c.voice, c.room = "in", ask(v.GetActiveChannelID) or plain((select(2, ...)))
      pcall(v.SetMuted, true)
      dirty()
    elseif not c and C.asking then                           -- (you hung up while it was on its way)
      C.asking = nil
      local room = ask(v.GetActiveChannelID) or plain((select(2, ...)))
      if room then pcall(v.LeaveChannel, room) end
    end
  elseif event == "VOICE_CHAT_LOGOUT" or event == "VOICE_CHAT_CHANNEL_REMOVED" then
    if c and c.voice == "in" and (event == "VOICE_CHAT_LOGOUT" or plain((...)) == c.room) then voiceOut(c, "voice went away") end
  end
end

--- The ringtones (dev/ringtones.py made them). The kit asks which one when it rings.
C.TONES = { harp = "RingHarp", bell = "RingBell", wood = "RingWood" }
do
  local T, P = G("BiSTheme"), "Interface\\AddOns\\BiSTools\\Media\\Phone\\"
  if T and T.Deck and T.Deck.ART then
    T.Deck.ART.tone = { ring = function() return P .. (C.TONES[L.DB().tone] or C.TONES.harp) .. ".ogg" end, dial = P .. "Dial.ogg", job = P .. "Chime.ogg" }
  end
end
--- TWO GAMES ON ONE PC: the one you do not look at is silent if the game says so, and its phone with it. true = that is so.
C.CVAR = "Sound_EnableSoundWhenGameIsInBG"
function C.Deaf() local V_ = G("C_CVar") return ask(V_ and V_.GetCVar or G("GetCVar"), C.CVAR) == "0" end
function C.Undeaf() local V_ = G("C_CVar") pcall(V_ and V_.SetCVar or G("SetCVar"), C.CVAR, "1") return not C.Deaf() end
function C.Kinds()
  local D = deck()
  if C.kinds or not (D and D.Kind) then return end
  C.kinds = true
  D.Kind{ key = "calls", name = "Calls", about = "Somebody you know rings you, or did.", level = "ring", dungeon = true, app = "BiSTools:tool-calls" }
end
function C.Switch(on)
  if on == (C.up or false) then return end
  C.up = on and true or nil
  if on then
    W.Gone = function(key) L.Gone(key) C.Gone(key) end
    W.Listen(true)
    C.Kinds()
    L.Switch(true)
  else
    if C.now then C.Hang() end
    L.Switch(false)
    W.Listen(false)
  end
end
R:Register({
  name = "calls", title = "Phone",
  desc = "ring somebody and talk in the game's party voice; link the phones of your two accounts",
  usage = "/bist call [name | link name | end]",
  defaults = {},
  defaultOff = true,
  options = {
    { kind = "seg", label = "ringtone", values = { "harp", "bell", "wood" }, help = "What your phone plays when somebody calls you. A press plays it once. Our own sounds; if you hear nothing, close the game and start it again.",
      get = function(db) return C.TONES[db.tone] and db.tone or "harp" end,
      set = function(db, v) db.tone = v local D = deck() if D then D.Tone("ring") end end },
  },
  OnLogin = function() C.Switch(true) end,
  OnEnable = function() C.Switch(true) end,
  OnDisable = function() C.Switch(false) end,
  OnLogout = function() C.Bye() L.Bye() end,
  OnSlash = function(_, _, args)
    args = type(args) == "string" and args:match("^%s*(.-)%s*$") or ""
    local link = args:match("^[Ll][Ii][Nn][Kk]%s+(.+)$")
    if link then L.Ask(link) return NS.Print("phone: %s", (L.Said())) end
    if args:lower() == "end" then return NS.Print("phone: %s", C.Hang() and "hung up" or "no call") end
    if args == "" then if not NS.DeckPages.OpenApp("calls") then NS.Print("phone: /bist call Name") end return end
    local name = W.Name(args)
    local ok, why = name and C.Dial{ name = name }
    if not ok then NS.Print("phone: %s", name and why or "type the whole name") end
  end,
})
