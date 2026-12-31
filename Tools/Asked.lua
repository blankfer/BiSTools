-- BiS Tools / Tools/Asked.lua  --  WHO AND WHERE, FOR THE SEARCH LINE (30 Dec 2026, Arn: "also auto fill like names and commands").
-- The register is the library's (Libs/BiSKit/Ask.lua, drawn by DeckFind.lua); here BiS>OS hands in what only it knows: the people on your phone and your pals, the places
-- Nav knows by name, and three things to do with them. A name only fills the line. MESSAGE opens the conversation and sends nothing. CALL rings by your own Enter.
local _, NS = ...
local Ask = BiSTheme and BiSTheme.Ask
if not Ask then return end
local AK = {}
NS.Asked = AK

local function on(key) return NS.Registry and NS.Registry:Enabled(key) and true or false end
local function name(n)
  if n == nil or (issecretvalue and issecretvalue(n)) then return nil end
  return type(n) == "string" and n ~= "" and (n:gsub("%-.*$", "")) or nil
end
--- Your other accounts, who you write with (a Battle.net friend is no character: left out), your pals. (Who you point at, the group, friends and guild: the library, after these.)
function AK.People()
  local out = {}
  if not NS.DB() then return out end
  for _, l in ipairs(NS.Link and NS.Link.List() or {}) do
    local p = { name(l.name), sub = "your linked phone", order = 1 }
    if not l.here then p.on, p.sub = false, "your linked phone, not online" end
    if p[1] then out[#out + 1] = p end
  end
  local M = NS.Messages
  if M and on("messages") then
    for _, e in ipairs(M.List()) do
      local n = name(e.p.name)
      if n and not e.p.tag and n ~= M.TESTER then out[#out + 1] = { n, sub = "in your messages", order = 25 } end
    end
  end
  if NS.Recap and NS.Recap.Pals then
    for who in pairs(NS.Recap.Pals(NS.Recap.DB())) do local n = name(who) if n then out[#out + 1] = { n, sub = "your pal", order = 45 } end end
  end
  return out
end
--- What Nav knows by name without looking through its big book: what a town has, the towns, the zones.
function AK.Places()
  local out, F = {}, NS.NavFind
  if not F or not on("nav") then return out end
  for _, s in ipairs(F.SERVICES or {}) do out[#out + 1] = { s[2], sub = "the nearest", order = 10 } end
  for _, t in ipairs(F.Towns()) do out[#out + 1] = { t.name, sub = t.zone, order = 20 } end
  for _, z in ipairs((F.Zones())) do out[#out + 1] = { z.name, sub = "a zone", order = 30 } end
  return out
end
function AK.List()
  local out, DP = {}, NS.DeckPages
  if not (DP and NS.DB()) then return out end
  if on("messages") and NS.Messages then
    out[#out + 1] = { key = "message", name = "Message", also = { "whisper", "write" }, about = "opens your conversation", takes = "player", care = "free", run = function(who)
      if not NS.Messages.Start(who) then return nil end
      return DP.OpenApp("messages") and { text = "", gone = true } or nil
    end }
  end
  if NS.Call then
    out[#out + 1] = { key = "call", name = "Call", about = "rings their phone", takes = "player", care = "press", run = function(who)
      local ok, why = NS.Call.Dial{ name = who }
      if not ok then return { text = tostring(why or "The call did not go out") .. ".", ink = "warn" } end
      return { text = "Ringing " .. who .. "." }
    end }
  end
  if on("nav") and NS.Nav then
    out[#out + 1] = { key = "go", name = "Go to", about = "Nav takes you there", takes = "place", any = true, care = "free", run = function(where)
      NS.Nav.Words(where)
      return DP.OpenApp("nav") and { text = "", gone = true } or nil
    end }
  end
  -- what Nav has a word for, found by a whole sentence too (Arn typed "i want to turn in all my quests" while Nav said "10 to hand in")
  if on("nav") and NS.Nav and NS.NavFind then
    local Tq = NS.NavQuests
    for i, s in ipairs(NS.NavFind.SERVICES or {}) do
      if s.quests and Tq then
        out[#out + 1] = { key = "near" .. i, name = "Hand in your quests", quiet = true, care = "free", verb = "GO", where = "Nav", words = s[1] .. " finished done complete completed ready reward all round", tip = "A round by everybody who takes a finished quest, the nearest first.",
          now = function() local n = 0 for _, x in ipairs((Tq.List())) do n = n + #x.quests end return n > 0 and n .. " ready" or "none" end,
          run = function()
            if #(Tq.List(true)) == 0 then return { text = "None of your quests is ready to hand in." } end
            Tq.Round()
            return DP.OpenApp("nav") and { text = "On the way.", gone = true } or nil
          end }
      elseif not s.quests then
        out[#out + 1] = { key = "near" .. i, name = "Nearest " .. s[2]:gsub("^%u%l", string.lower):gsub("^your ", ""), quiet = true, care = "free", verb = "GO", where = "Nav", words = s[1] .. " nearest closest near nearby way", tip = "Nav takes you to the nearest one.", run = function()
          NS.Nav.Words(s[1]:match("^%S+"))
          return DP.OpenApp("nav") and { text = "", gone = true } or nil
        end }
      end
    end
  end
  local RC = NS.Recap
  if on("rivals") and RC and RC.RivalFromTarget then              -- (what it does, in its own words: "how do I mark a rival" finds it by them)
    out[#out + 1] = { key = "rival", name = "Mark a rival", quiet = true, takes = "player", care = "press", verb = "MARK", where = "Rivals", tip = "An enemy player you want to meet again: a mark over their head, a sound when they are near. RIVAL beside whoever killed you does the same.",
      words = "add rivals enemy player killed me revenge", how = "Target them, then ask again.",
      run = function(who)
        if RC.Find(RC.DB(), who) then return { text = who .. " is a rival already." } end      -- (the call below is a switch: asked twice it would take them off)
        local now_on = RC.RivalFromTarget(RC.DB())
        return { text = now_on == nil and "Only an enemy player can be a rival." or now_on and "Marked as a rival." or "No rival any more." } end,
      go = function() return DP.OpenApp("rivals") and { text = "", gone = true } or nil end }
  end
  return out
end
Ask.Kind("player", { owner = "BiSTools", order = 10, values = AK.People })
Ask.Kind("place", { owner = "BiSTools", order = 10, values = AK.Places })
Ask.Sign{ owner = "BiSTools", order = 40, title = "BiS>OS", root = "BiSTools", list = AK.List }
-- "Keep my data" and "pull from my other addons" are answered once for every BiS addon (Arn, 30 Dec 2026: "saving for one addon saves for all addons"): the answer stands here too.
if Ask.Hold then Ask.Hold("BiSTools", function() return NS.DB() end) end
