-- BiSTools / Tools / Sounds.lua - THE SOUND EXPLORER (5 Nov 2026), `/bist sounds`.
--
-- Arn, 5 Nov: "i want a sound explorer for wow sounds where i can play the sound i uploaded and then i click on a in
-- game sound to see if they sound similar" - then: "put the sound thing in bis tools not bishealing if its good we
-- keep it in there for peoplke to use as a tool".
--
-- Every sound the game names (its own SOUNDKIT table: NAME = kit id, one row per id), searchable by word or id, a box
-- for any kit id it does not name, and a box for YOUR OWN .ogg anywhere under Interface\AddOns - an addon's own sound
-- file plays on Forever (heard 23 Oct); only the game's file paths are silent. Click a row: hear it. Shift-click: a
-- star (kept); `/bist sounds favs` prints the stars with their ids. Everything plays on the effects channel.
--
-- WHAT IT COSTS: nothing until it is opened - no event, no ticker. The list is read from SOUNDKIT once, on first open.
local _, NS = ...
local R = NS.Registry
local X = {}
NS.Sounds = X

X.FILES_MAX = 6              -- remembered paths of your own files

-- a few kits worth hearing that SOUNDKIT may not name (heard on Forever: 839, 3081, 8959)
X.EXTRA = {
  { name = "(options tick)", id = 856 }, { name = "(options untick)", id = 857 },
  { name = "(whisper bell)", id = 3081 }, { name = "(raid warning)", id = 8959 }, { name = "(heard 839)", id = 839 },
}

--- Every named sound: { name, id }, by name, read once from the game's own SOUNDKIT table.
function X.All()
  if X.all then return X.all end
  local out, seen = {}, {}
  local kits = rawget(_G, "SOUNDKIT")
  if type(kits) == "table" then
    for name, id in pairs(kits) do
      if type(name) == "string" and type(id) == "number" and not seen[id] then
        seen[id] = true
        out[#out + 1] = { name = name, id = id }
      end
    end
  end
  for _, e in ipairs(X.EXTRA) do
    if not seen[e.id] then seen[e.id] = true out[#out + 1] = { name = e.name, id = e.id } end
  end
  table.sort(out, function(a, b) return a.name < b.name end)
  X.all = out
  return out
end

--- The named sounds with this word in them, or this number.
function X.Found(word)
  local want = tostring(word or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
  if want == "" then return X.All() end
  local out = {}
  for _, e in ipairs(X.All()) do
    if e.name:lower():find(want, 1, true) or tostring(e.id) == want then out[#out + 1] = e end
  end
  return out
end

--- The game's file path for something typed: "BiSHealing\Media\click.ogg" -> Interface\AddOns\BiSHealing\Media\click.ogg
function X.Path(typed)
  local p = tostring(typed or ""):gsub("^%s+", ""):gsub("%s+$", ""):gsub("/", "\\")
  if p == "" then return nil end
  if not p:lower():find("^interface\\") then p = "Interface\\AddOns\\" .. p end
  return p
end

--- STOP (Arn, 5 Nov: "whatrs the command to stop sound loop?" - some kits loop forever). The handle the client gives
--- back for the last sound started here, stopped. Every new play stops the one before, so a loop never keeps running
--- under the next one you are comparing it with.
function X.Stop()
  local h = X.handle
  X.handle = nil
  if h == nil or not StopSound then return false end
  return pcall(StopSound, h) and true or false
end

--- Hear a row (or a kit id): a kit through PlaySound, a file through PlaySoundFile; the effects channel.
function X.Play(e)
  if type(e) == "number" then e = { id = e } end
  if type(e) ~= "table" then return false end
  X.Stop()
  local ok, will, handle
  if e.file then
    if not PlaySoundFile then return false end
    ok, will, handle = pcall(PlaySoundFile, X.Path(e.file), "SFX")
    if not (ok and will) then
      NS.Print("sounds: %s did not play - is it under Interface\\AddOns, and was the game restarted since the file was put there?", tostring(e.file))
      return false
    end
  else
    if not (PlaySound and type(e.id) == "number") then return false end
    ok, will, handle = pcall(PlaySound, e.id, "SFX")
  end
  if ok and will and handle ~= nil then X.handle = handle end
  X.last = e.file or e.id
  return ok and will ~= false
end

--- Remember a typed path at the top of the list (newest first, at most X.FILES_MAX).
function X.AddFile(db, typed)
  local p = tostring(typed or ""):gsub("^%s+", ""):gsub("%s+$", ""):gsub("/", "\\")
  if p == "" then return nil end
  db.files = db.files or {}
  for i = #db.files, 1, -1 do if db.files[i]:lower() == p:lower() then table.remove(db.files, i) end end
  table.insert(db.files, 1, p)
  while #db.files > X.FILES_MAX do table.remove(db.files) end
  return p
end

--- Star a kit (kept), or forget a remembered file.
function X.Star(db, e)
  if not e then return false end
  if e.file then
    for i = #(db.files or {}), 1, -1 do if db.files[i] == e.file then table.remove(db.files, i) end end
    NS.Print("sounds: forgot %s", e.file)
    return false
  end
  db.favs = db.favs or {}
  if db.favs[e.id] then
    db.favs[e.id] = nil
    NS.Print("sounds: unstarred %s (%d)", tostring(e.name), e.id)
    return false
  end
  db.favs[e.id] = e.typed and ("id " .. e.id) or e.name
  NS.Print("sounds: |cffffd100*|r %s (|cff4fd0cf%d|r) - /bist sounds favs lists your stars", tostring(e.name), e.id)
  return true
end

--- The stars, for chat: "NAME 1234", by name.
function X.Favs(db)
  local out = {}
  for id, name in pairs(db.favs or {}) do out[#out + 1] = { id = id, name = tostring(name) } end
  table.sort(out, function(a, b) return a.name < b.name end)
  return out
end

R:Register({
  name = "sounds",
  desc = "hear every sound the game has, and your own .ogg files",
  usage = "/bist sounds [word | id | favs]",
  defaults = { favs = {}, files = {} },
  OnInit = function(_, db) X.db = db end,
  OnDisable = function() X.Stop() end,
  OnSlash = function(_, db, args)
    X.db = db
    args = tostring(args or ""):gsub("^%s+", ""):gsub("%s+$", "")
    if args == "" and not (NS.DeckPages and NS.DeckPages.IsOn()) then return NS.NeedPhone("the sound explorer") end
    if args == "favs" or args == "" then
      local favs = X.Favs(db)
      if #favs == 0 then return NS.Print("sounds: no stars yet. STAR a sound in /bist sounds") end
      for _, e in ipairs(favs) do NS.Print("sounds: * %s %d", e.name, e.id) end
      return
    end
    local n = tonumber(args)
    if n then X.Play(n) end
    if not (X.Seek and X.Seek(args)) and not n then NS.NeedPhone("the sound explorer") end
  end,
})
