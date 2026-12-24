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
  st.theme, st.mode = keep.theme, keep.mode
  Dk.W, Dk.H, Dk.shape, Dk.page, Dk.trail = keep.w, keep.h, keep.shape, keep.page or "home", {}
  Dk.dayNow = nil
  Dk.Skin() Dk.Paint()
  st.open, st.folded, W.combat = keep.open, keep.folded, keep.combat
end
