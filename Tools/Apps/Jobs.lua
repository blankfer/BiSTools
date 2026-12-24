-- BiSTools / Tools / Apps / Jobs.lua - the jobs tool in the phone (dev/APPS.md; 23 Dec 2026): is it ringing (ON, 5 MIN, 1 HOUR, OFF),
-- what you go as, which kinds ring, and what came in lately - with the reason when it stayed quiet. The card itself is the kit's
-- (BiSTheme DeckRing.lua); the reading and the fitting are Tools/Jobs.lua's.
local _, NS = ...
local DP = NS.DeckPages
if not (DP and DP.App) then return end

DP.App.jobs = function()
  local J = NS.Jobs
  local function deck() local T = rawget(_G, "BiSTheme") return T and T.Deck end
  local WORD = { ringing = "RINGING", yes = "TAKEN BY YOU", no = "IGNORED", missed = "MISSED", taken = "GONE", off = "SILENCED", fight = "FIGHT", quiet = "QUIET" }
  local INK = { ringing = "gold", yes = "good", no = "dim", missed = "warn", taken = "dim", off = "dim", fight = "dim", quiet = "dim" }
  local ROLES = { "AUTO", "TANK", "HEALER", "DAMAGER" }
  local function ago(t)
    local ok, n = pcall(rawget(_G, "GetServerTime"))
    local s = ok and type(n) == "number" and t and n - t or 0
    if s < 60 then return "just now" end
    return s < 3600 and ("%d min ago"):format(s / 60) or s < 86400 and ("%d h ago"):format(s / 3600) or ("%d d ago"):format(s / 86400)
  end
  local function trips() local n = 0 for _, e in ipairs(J.DB().log) do if e.state == "yes" and not e.test then n = n + 1 end end return n end

  --- A job that rings while this page is in front of you: it stands here, not on the black pill (Arn: "come in regular in the app").
  local function here() local D = deck() if D and D.RingIn then return D.RingIn(J.KIND) end end

  return {
    name = "Jobs",
    page = {
      tick = true,
      kicker = function() local o, s, said = here() if o then return said and "DONE" or ("%s  0:%02d"):format(tostring(o.head):upper(), s) end local D = deck() return D and D.RingLeft and D.RingLeft(J.KIND) and "SILENT" or "WAITING FOR A JOB" end,
      tour = { { text = "Somebody in guild chat needs what you are: your phone rings. ACCEPT whispers them, and only your tap does.",
        note = "TEST RING shows the card. The silence buttons are on the card too." } },
      boxes = function()
        local stars, n = J.Rating()
        return { { "YOU GO AS", J.WORD[J.Role()]:upper(), "gold", tip = "From your talents, or your own pick below" },
          { "TRIPS", tostring(trips()), "ink", tip = "Jobs you took, of the last " .. J.KEEP },
          { "RATING", stars and ("%.1f"):format(stars) or "-", "good", tip = n > 0 and "Your own stars" or "Press RATE on a trip you took" } }
      end,
      rows = function()
        local D = deck()
        local out = {}
        local ring, _, said = here()
        if ring then
          out[#out + 1] = { head = true, text = ring.title, right = not said and ring.pay or nil, card = "ring", cardInk = "gold" }
          if said then out[#out + 1] = { text = said, ink = "good", card = "ring", flush = true }
          else
            out[#out + 1] = { text = ring.need ~= "" and ring.need or "They need you", sub = ring.note, right = ring.paySub, card = "ring", flush = true }
            out[#out + 1] = { text = "Not this one", verb = "IGNORE", card = "ring", flush = true, act = { word = "IGNORE", peek = true, fn = function() D.RingAnswer(false) end } }
          end
        end
        local left = D and D.RingLeft and D.RingLeft(J.KIND)
        out[#out + 1] = { head = true, text = "The bell", card = "bell", cardInk = not left and "gold" or nil }
        out[#out + 1] = { text = left and D.RingWords(J.KIND) or "It rings", sub = "guild chat only, never in a fight", card = "bell",
          seg = { values = { "ON", "5 MIN", "1 HOUR", "OFF" }, at = not left and 1 or left == true and 4 or left <= 300 and 2 or 3,
            pick = function(i) if D and D.RingQuiet then D.RingQuiet(J.KIND, ({ nil, 5, 60, true })[i]) end end } }
        local role, how = J.Role()
        local at = 1
        if how == "picked" then for i, r in ipairs(ROLES) do if r == role then at = i end end end
        out[#out + 1] = { text = "You go as " .. J.WORD[role], sub = how == "picked" and "your own pick" or how == "talents" and "your talents say so" or "a guess: pick one", card = "bell",
          seg = { values = { "AUTO", "TANK", "HEAL", "DPS" }, at = at, pick = function(i) J.SetRole(i > 1 and ROLES[i] or nil) end } }
        out[#out + 1] = { head = true, text = "What rings", card = "kinds" }
        for _, key in ipairs(J.order) do
          local def = J.sources[key]
          out[#out + 1] = { text = def.name, sub = def.about, sw = J.On(key), card = "kinds",
            act = { word = J.On(key) and "off" or "on", peek = true, fn = function() J.Switch(key, not J.On(key)) end } }
        end
        local log = J.DB().log
        out[#out + 1] = { head = true, text = "Lately", right = #log > 0 and tostring(#log) or nil, card = "log" }
        if #log == 0 then out[#out + 1] = { text = "Nothing yet", sub = "asks it understood come here", card = "log" } end
        for _, e in ipairs(log) do
          local r = { text = e.title, right = WORD[e.state] or "", ink = INK[e.state] or "dim", card = "log",
            sub = (e.who or "?") .. ", " .. ago(e.t) .. (e.why and ", " .. e.why or "") }
          if e.state == "yes" then
            r.right = e.stars and ("%d / 5"):format(e.stars) or "TAKEN"
            r.act = { word = "RATE", peek = true, tip = "How was the trip? Press again for one star less", fn = function() J.Rate(e) end }
          end
          out[#out + 1] = r
        end
        return out
      end,
      big = function()
        local o, _, said = here()
        if not o or said then return nil end
        return { word = "ACCEPT", tip = o.need, fn = function() deck().RingAnswer(true) end }
      end,
      keys = function()
        local out = { { word = "TEST RING", peek = true, tip = "A pretend guild line. ACCEPT sends nothing.", fn = function()
          local got, why = J.Test()
          if not got then NS.Print("jobs: it does not ring: %s", why == "silenced" and "you silenced it" or tostring(why)) end
        end } }
        local e = J.DB().log[1]
        if e and e.state == "yes" and e.place and NS.Nav and NS.Registry:Enabled("nav") then
          out[#out + 1] = { word = "DRIVE ME", peek = true, tip = "Nav: the way to " .. e.place, fn = function() J.Drive(e.place) end }
        end
        return out
      end,
    },
  }
end
