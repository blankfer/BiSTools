-- dev/apps/looks.lua - every app of BiS Tools in the phone's new looks (BiSTheme/DeckLook.lua): by day and by night, at the
-- phone's normal size and a small one. Nothing breaks, no word keeps another look's colour, nothing stands outside the screen.
return function(H)
  local ok, Dk, W = H.ok, H.Dk, H.W
  local st = Dk.Store()
  local keep = { w = Dk.W, h = Dk.H, shape = Dk.shape, page = Dk.page, theme = st.theme, mode = st.mode, combat = W.combat, open = st.open, folded = st.folded }
  W.combat = false
  Dk.Show()
  local pages = { "home", "switches", "settings", "set:look" }
  for id, d in pairs(Dk.defs) do if d.page then pages[#pages + 1] = id end end
  table.sort(pages)
  local bad, n, off = {}, 0, {}
  for _, look in ipairs({ { "glass", "light" }, { "cards", "dark" }, { "quiet", "light" }, { "wall", "dark" } }) do
    Dk.SetTheme(look[1]) Dk.SetLook("mode", look[2])
    for _, size in ipairs({ { 260, 462 }, { 220, 380 } }) do
      Dk.W, Dk.H, Dk.shape = size[1], size[2], BiSTheme.DeckShape(size[1], size[2])
      for _, id in ipairs(pages) do
        Dk.page, Dk.trail = id, {}
        local fine, why = pcall(Dk.Paint)
        if not fine then bad[#bad + 1] = look[1] .. " " .. id .. ": " .. tostring(why) end
        n = n + 1
        for _, w in ipairs(Dk.frame.pieces) do
          if w:IsShown() then
            for _, fs in ipairs({ w.a, w.b, w.c }) do if fs.said and fs.said ~= "" and fs.worn ~= Dk.worn then off[#off + 1] = look[1] .. " " .. id .. " " .. tostring(w.kind) .. ": " .. fs.said end end
          end
        end
      end
    end
  end
  ok(#bad == 0, "every page opens in every new look", table.concat(bad, " / "):sub(1, 400))
  ok(#off == 0, "no word in another look's colour", table.concat(off, " / "):sub(1, 400))
  ok(n >= 6 * 20, "(that was all of them)", n)
  -- EVERY APP OUT OF THE PHONE, AS EACH OF THE THREE KINDS (24 Dec 2026): nothing breaks, a bar always has words, all of it stands inside
  do
    bad, n = {}, 0
    local offWas, stateWas = st.off, Dk.State st.off = nil Dk.State = function() return "on" end      -- (every app, its tool on or not)
    for id in pairs(Dk.Wins()) do Dk.WinClose(id) end
    for _, look in ipairs({ { "glass", "dark" }, { "cards", "light" }, { "dark", "dark" } }) do
      Dk.SetTheme(look[1]) Dk.SetLook("mode", look[2])
      for _, id in ipairs(pages) do
        local d = Dk.defs[id]
        if d and d.page and not d.open and Dk.WinCan(id) then
          for _, kind in ipairs(Dk.KINDS) do
            local fine, why = pcall(function()
              Dk.WinOut(id, nil, kind)
              local s = Dk.winSurfs[id]
              Dk.WinPaint(id, true)
              if s.kind ~= kind then error("came out as " .. tostring(s.kind)) end
              local words, line = 0, {}
              for _, w in ipairs(s.frame.pieces) do
                if w:IsShown() then
                  words = words + (((w.a.said or "") ~= "") and 1 or 0)
                  if kind == "phone" and (w.kind == "status" or w.kind == "clock" or w.kind == "pill") and w.act then error("can be pressed: " .. w.kind) end
                  if kind == "bar" then line[#line + 1] = w.kind .. "=" .. tostring(w.a.said) .. "|" .. tostring(w.b.said) end
                  if w.at and not w.at[6] and (w.at[3] + w:GetHeight() > s.H + 1 or w.at[2] + w:GetWidth() > s.W + 1) and not w.glides then error("outside: " .. tostring(w.kind)) end
                end
              end
              if words == 0 then error("no words") end
              if kind == "bar" and look[1] == "glass" and _G.SHOWBARS then print(id, table.concat(line, "  ")) end
            end)
            Dk.WinClose(id) Dk.Store().outAs = nil
            if not fine then bad[#bad + 1] = look[1] .. " " .. id .. " " .. kind .. ": " .. tostring(why) end
            n = n + 1
          end
        end
      end
    end
    st.off, Dk.State = offWas, stateWas
    ok(#bad == 0 and n > 60, "every app as a phone, just enough and a bar", #bad .. " of " .. n .. ": " .. table.concat(bad, " / "):sub(1, 900))
  end
  st.theme, st.mode = keep.theme, keep.mode
  Dk.W, Dk.H, Dk.shape, Dk.page, Dk.trail = keep.w, keep.h, keep.shape, keep.page or "home", {}
  Dk.dayNow = nil
  Dk.Skin() Dk.Paint()
  st.open, st.folded, W.combat = keep.open, keep.folded, keep.combat
end
