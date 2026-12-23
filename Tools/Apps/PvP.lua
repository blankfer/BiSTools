-- BiSTools / Tools / Apps / PvP.lua - the pvp tool in the phone (dev/APPS.md), Arn's pick C (22 Dec 2026,
-- https://claude.ai/artifact/7dDKi176xTQNJbtTLadh9X): ONE CARD PER BATTLEGROUND. Each card: its name and your queue, how many you
-- played and won (the game's own statistics, all your life), your last games as W / L, the faction and how many wins to its next
-- level, and QUEUE - a press targets the battlemaster, your next Interact talks, and their line is picked for you.
-- All the sums are NS.PvP's; this file only says them.
local _, NS = ...
local DP = NS.DeckPages
if not (DP and DP.App) then return end

local WORD = { "HATED", "HOSTILE", "UNFRIENDLY", "NEUTRAL", "FRIENDLY", "HONORED", "REVERED", "EXALTED" }

local function clock(s)
  if not s then return "" end
  return ("%d:%02d"):format(math.floor(s / 60), s % 60)
end
local function num(n)
  n = math.floor((n or 0) + 0.5)
  local s = tostring(n)
  while true do
    local k
    s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
    if k == 0 then return s end
  end
end
--- the last games as the mock-up drew them (Arn, 22 Dec: "in the mock up they are red and green"): W green, L red, the mock's own shades
local App = {}
App.WIN, App.LOSS = "8fe3a8", "ff8a80"
function App.Results(last)
  local out = {}
  for i, r in ipairs(last) do out[i] = ("|cff%s%s|r"):format(r == "W" and App.WIN or App.LOSS, r) end
  return table.concat(out, " ")
end
local function pct(won, played) return played > 0 and math.floor(won / played * 100 + 0.5) or nil end

--- the goal's words: "~38 wins to Friendly", "play a game here to guess", "EXALTED"
local function goalWords(g)
  if not g then return "the game does not say" end
  if g.done then return "EXALTED" end
  local next = WORD[(g.reaction or 4) + 1] or "the next level"
  next = next:sub(1, 1) .. next:sub(2):lower()
  if g.wins then return ("~%d wins to %s, ~%d to Exalted"):format(g.wins, next, g.winsEx) end
  if g.games then return ("~%d games to %s, ~%d to Exalted"):format(g.games, next, g.gamesEx) end
  return ("%s to %s - win one here to guess"):format(num(g.next), next)
end

DP.App.pvp = function(tool, db)
  local P = NS.PvP
  return {
    name = "PvP",
    page = {
      tour = { { text = "One card per battleground: how you do there, your faction and how many wins to its next level.",
        note = "QUEUE targets the battlemaster; then press your Interact key to talk. The line is picked for you." } },
      kicker = function()
        local played, won = P.Life()
        local p = pct(won, played)
        return p and ("%d GAMES  ·  %d%% WON"):format(played, p) or "BATTLEGROUNDS"
      end,
      boxes = function()
        local played, won = P.Life()
        local p = pct(won, played)
        local h, cap = P.Honor()
        local lvl, earned, thr = P.Rank()
        return { { "WON", p and (p .. "%") or "-", p and p >= 50 and "good" or "ink" },
          { "HONOR", h and num(h) or "-", h and cap and h >= cap and "warn" or "ink" },
          { "RANK", lvl and tostring(lvl) or "-", "gold", tip = earned and thr and ("%s of %s points to rank %s"):format(num(earned), num(thr), (lvl or 0) + 1) or nil } }
      end,
      rows = function()
        local out = {}
        -- THE RANK CARD first (Arn, 22 Dec): how far to the next rank, and where the points come fastest
        local lvl, earned, thr, cap = P.Rank()
        out[#out + 1] = { head = true, text = "PvP Rank", right = lvl and ("RANK " .. lvl) or "", card = "rank" }
        if earned and thr then
          local best = P.RankBest()[1]
          local left = thr - earned
          out[#out + 1] = { text = ("%s / %s points"):format(num(earned), num(thr)), right = cap and ("cap rank " .. cap) or nil, ink = "gold",
            sub = (best and best.game and best.game > 0) and ("~%d games of %s to rank %d"):format(math.ceil(left / best.game), best.name, (lvl or 0) + 1) or
              ("%s to rank %d"):format(num(left), (lvl or 0) + 1),
            tip = cap and ("This week you can reach rank %s."):format(cap) or nil }
        end
        for i, e in ipairs(P.RankBest()) do
          out[#out + 1] = { text = (e.none and "-" or tostring(i)) .. "  " .. e.name,
            right = e.none and "no rank points" or e.hour and ("~%s an hour"):format(num(e.hour)) or "no games yet",
            ink = e.none and "dim" or (i == 1 and e.hour) and "good" or e.hour and "ink" or "dim",
            sub = e.game and ("~%s a game, %d recorded"):format(num(e.game), e.n) or nil,
            tip = e.none and "Alterac Valley pays no rank points any more." or e.hour and "From your own games here: points earned over the time spent, won or lost." or
              "Play one here and it is measured." }
        end
        local queues = P.Queues()
        for _, b in ipairs(P.BG) do
          local q = queues[b.key]
          local qWord = q and (q.status == "queued" and ("QUEUED " .. clock(q.waited)) or q.status == "confirm" and "READY!" or
            q.status == "active" and P.Now(b.key) or q.status:upper()) or ""
          local asker = P.Wanted(b.key)
          out[#out + 1] = { head = true, text = b.name, right = asker and (asker .. " WANTS IT") or qWord, ink = asker and "gold" or nil,
            card = b.key, cardInk = (asker or q) and "gold" or nil }
          local played, won = P.Life(b)
          local a = P.Averages(b.key)
          local who = P.Master(b.key)
          local act
          local leader = P.Leader()
          if leader then                                   -- (in a group, not its leader: the leader queues - ask them)
            act = { word = "ASK", fn = function() P.AskLeader(b.key) end,
              tip = ("Tells %s (your group's leader) you want %s. Only if they have BiS Tools."):format(leader, b.name) }
          elseif who then
            act = { word = "QUEUE", macro = "/targetexact " .. who, ok = function() return P.Want(b.key, who) end,
              tip = "Targets " .. who .. ". Then press " .. P.InteractWord() .. " to talk: the battleground's line is picked for you." }
          end
          local p = pct(won, played)
          out[#out + 1] = { text = played > 0 and ("%d%% won  ·  %d games"):format(p, played) or "no games yet",
            right = #a.last > 0 and App.Results(a.last) or nil, ink = p and "ink" or "dim", act = act,
            sub = a.honW and ("%s honor a win%s"):format(num(a.honW), P.NO_RANK[b.key] and "  ·  no rank points" or "") or nil,
            tip = ("All your life: %d played, %d won (the game's own count).%s"):format(played, won,
              a.n > 0 and ("\nRecorded: %d games, %d won%s."):format(a.n, a.wins, a.nova > 0 and (" (%d from Nova Instance Tracker)"):format(a.nova) or "") or "\nEach game you play from now is recorded here.") }
          if b.key == "av" then                              -- THE HAND-INS (22 Dec): who takes what you carry, a TURN IN each
            for _, h in ipairs(P.HandIns()) do
              out[#out + 1] = { text = ("%d %s"):format(h.have, h.what), right = h.times > 1 and ("x" .. h.times) or nil, ink = "gold",
                sub = "to " .. h.who, act = { word = "TURN IN", macro = "/targetexact " .. h.who, ok = function() return P.WantTurn(h.who) end,
                  tip = ("Targets %s. Then press %s: everything you carry for them is turned in."):format(h.who, P.InteractWord()) } }
            end
          end
          local g = P.Goal(b)
          if g then
            local done = g.done
            out[#out + 1] = { text = (g.name or "faction") .. "  " .. (WORD[g.reaction or 0] or ""), ink = done and "good" or "ink",
              right = done and "" or (num(g.standing - (g.low or 0)) .. " / " .. num((g.high or 0) - (g.low or 0))),
              sub = goalWords(g), tip = done and "Exalted: nothing left to earn here." or
                (("%s to the next level, %s to Exalted.%s"):format(num(g.next), num(g.exalted),
                  g.per and ("\nAbout %s a %s here, from your own games."):format(num(g.per), g.wins and "win" or "game") or "")) }
          end
        end
        -- one rounded box a card (Arn, 22 Dec: "so i know where one card starts and one ends"): a heading's card for the rows under it
        local key, ink
        for _, r in ipairs(out) do
          if r.head then key, ink = r.card, r.cardInk end
          r.card, r.cardInk = key, ink
        end
        return out
      end,
      say = function() return P.said end,
    },
  }
end
