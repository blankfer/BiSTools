-- dev/apps/fight.lua - THE PHONE IN A FIGHT (Arn, 29 Dec 2026: "cant we leave it movable and just lock anyhting that cant be clicked in combat"):
-- every app is opened in a fight and every key that is not grey is pressed. The mock refuses what the client refuses (a secure button written,
-- shown, hidden or moved), so a plain key that touches one fails here and not in front of a boss.
return function(H)
  local ok, Dk, W = H.ok, H.Dk, H.W
  local st = Dk.Store()
  local keep = { page = Dk.page, combat = W.combat, open = st.open, folded = st.folded, off = st.off, state = Dk.State }
  local lock, refused, why = _G.InCombatLockdown, {}, nil
  local function pressable(w) return w:IsShown() and w.act and not Dk.Waits(w) end
  W.combat = false
  Dk.Show()
  local pages = { "home" }
  for id, d in pairs(Dk.defs) do if d.page then pages[#pages + 1] = id end end
  table.sort(pages)
  -- a secure call the client would refuse, also when somebody swallowed the error
  local frame = _G.CreateFrame("Button", nil, _G.UIParent, "SecureActionButtonTemplate")
  local err0 = _G.error
  _G.error = function(e, l)
    if type(e) == "string" and (e:find("in combat", 1, true) or e:find("BLOCKED", 1, true)) then refused[#refused + 1] = e end
    return err0(e, (l or 1) + 1)
  end
  _G.InCombatLockdown = function() return true end
  W.combat = true
  ok(not pcall(frame.SetAttribute, frame, "type1", "spell") and #refused == 1, "(the mock refuses a secure write in a fight, and we hear it)", #refused)
  refused = {}
  st.off, Dk.State = nil, function() return "on" end          -- (every app, its tool on or not)
  Dk.Fight(true)
  local shown, pressed, waits, bad = 0, 0, 0, {}
  local todo = {}
  for _, id in ipairs(pages) do
    local tabs = Dk.defs[id] and Dk.defs[id].page and Dk.defs[id].page.tabs
    if type(tabs) == "function" then local good, t = pcall(tabs) tabs = good and t or nil end
    for t = 1, type(tabs) == "table" and #tabs or 1 do todo[#todo + 1] = { id, t } end
  end
  for _, one in ipairs(todo) do
    local id = one[1]
    local def = Dk.defs[id]
    if def then def.tab = one[2] end
    Dk.trail, Dk.page = {}, id
    local fine, err = pcall(Dk.Paint)
    if not fine then bad[#bad + 1] = id .. " paint: " .. tostring(err) end
    shown = shown + 1
    local n = #Dk.frame.pieces
    for i = 1, n do
      if Dk.page ~= id or not Dk.frame:IsShown() then Dk.trail, Dk.page = {}, id Dk.Show() pcall(Dk.Paint) end
      local w = Dk.frame.pieces[i]
      if w and w:IsShown() and w.act then
        if Dk.Waits(w) then
          waits = waits + 1
          if w.tip ~= Dk.AFTER_FIGHT then bad[#bad + 1] = id .. " " .. tostring(w.kind) .. ": waits and does not say so" end
        elseif pressable(w) then
          local word = tostring(w.a.said)
          local good, e = pcall(w.act, "LeftButton")
          pressed = pressed + 1
          if #refused > 0 then good, e, refused = false, refused[1], {} end
          if def then def.tab = one[2] end
          if not good then bad[#bad + 1] = id .. " " .. tostring(w.kind) .. " " .. word .. ": " .. tostring(e) end
        end
      end
    end
  end
  if _G.SHOWFIGHT then print("fight:", shown, "pages", pressed, "pressed", waits, "wait") for _, b in ipairs(bad) do print("  ", b) end end
  ok(#bad == 0, "every app works in a fight, nothing the game refuses", #bad .. ": " .. table.concat(bad, " / "):sub(1, 1500))
  ok(shown > 20 and pressed > 100 and waits > 0, "(that was all of them)", shown .. "/" .. pressed .. "/" .. waits)
  _G.error, Dk.State = err0, keep.state
  W.combat = keep.combat
  _G.InCombatLockdown = lock
  Dk.Fight(false)
  Dk.page, Dk.trail = keep.page or "home", {}
  Dk.Paint()
  st.open, st.folded, st.off = keep.open, keep.folded, keep.off
end
