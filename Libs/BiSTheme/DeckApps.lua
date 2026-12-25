--[[
  BiSTheme / DeckApps.lua  --  every BiS addon's icon and the ways to install them (22 Nov 2026).

  Arn, 22 Nov: "Put my tools in there but grayed out that way when I need the probe deck I can just click it since I have it
  installed stuff like that".

  TWO THINGS, all data for Deck.lua (no frame here):
   - THE CATALOGUE: one icon for each public BiS addon. Installed = its own window opens. Switched off in the AddOns list, or
     not installed = gray, with OFF / GET on it, and a page that says what it is. An addon that hands in its own "app" wins.
   - THE APPS PAGE is gone (MINOR 10, 24 Dec 2026): the store has all of it (DeckStorePage.lua).
  The welcome walk-through is gone (25 Nov 2026, MINOR 3: no onboarding anywhere).
  Our own tools (BiSProbe ...) are not here: they hand themselves in with `dev = true`, so only who has them sees them.
]]
BiSTheme = BiSTheme or {}
local T = BiSTheme
local D = T.Deck
if not D or not T.DECK_READY then return end
local MINOR = 11                      -- 2 (24 Nov 2026): no welcome by itself; 3 (25 Nov): no welcome at all; 4 (21 Dec): `catalog = true` (Deck MINOR 10 hides one when the addon has its own app of that name)
if (T.DECKAPPS_MINOR or 0) >= MINOR then return end
T.DECKAPPS_MINOR = MINOR

local function ask(fn, ...)
  if type(fn) ~= "function" then return nil end
  local ok, a, b, c, d, e = pcall(fn, ...)
  if not ok then return nil end
  return a, b, c, d, e
end

-- THE CATALOGUE ------------------------------------------------------------------------------------------------------

--- Run an addon's own door: its API's Open, else its slash word.
function D.Door(api, slash, word)
  local a = api and rawget(_G, api)
  if type(a) == "table" and type(a.Open) == "function" then a.Open() return true end
  local s = slash and SlashCmdList and SlashCmdList[slash]
  if type(s) == "function" then s(word or "") return true end
  return false
end

D.CATALOG = {
  { "BiSTools", "BiS>OS", "OS", "The phone: the way to anything, your whispers, jobs, gold, bosses, what killed you. Every app has its own switch.", slash = "BISTOOLS", word = "hub", find = "BiS>OS" },
  { "BiSHealing", "Healing", "He", "Click a health bar to heal it. Binds, shields, heals on the way and cues for every healer.", slash = "BISHEALING", word = "options", find = "BiS Healing" },
  { "BiSMemories", "Memories", "Me", "Takes a picture when something worth remembering happens, and keeps the album.", slash = "BISMEMORIES", word = "book", find = "BiS Memories" },
  { "BiSGuild", "Guild", "Gu", "Raid nights from your own logs: who was there, what they used, what comes next.", api = "BiSGuildAPI", slash = "BISGUILD", find = "BiS Guild" },
  { "BiSGamba", "Gamba", "Ga", "Rolls for gold on raid nights: the table, who owes whom, the board.", api = "BiSGambaAPI", slash = "BISGAMBA", find = "BiS Gamba" },
  { "Nebbinator", "Nebbinator", "Ne", "Recruiting for the whole guild: the ad, one list of recruits, the party scout.", api = "NebbinatorAPI", slash = "NEBBINATOR", find = "Nebbinator" },
  { "BiSShell", "Shell", "Sh", "A computer inside the game: what your addons cost, and the games hidden on floppy disks.", api = "BiSShellAPI", slash = "BISSHELL", find = "BiS Shell" },
}

-- THE ICONS: the game's own pictures, by the app's id (an app's own `art` wins; none = its letters). All of them are icons the
-- first game had, so every client has them.
local function I(name) return "Interface\\Icons\\" .. name end
D.ART = D.ART or {}
for id, name in pairs({
  ["BiSTools:bosses"] = "INV_Misc_Bone_HumanSkull_01", ["BiSTools:run"] = "INV_Misc_Note_01", ["BiSTools:farm"] = "Ability_Hunter_SniperShot",
  ["BiSTools:rides"] = "Ability_Mount_Raptor", ["BiSTools:tool-recap"] = "Ability_Creature_Cursed_02", ["BiSTools:tool-rivals"] = "Ability_DualWield",
  ["BiSTools:tool-social"] = "INV_Letter_15", ["BiSTools:tool-bg"] = "INV_BannerPVP_01", ["BiSTools:tool-map"] = "INV_Misc_Map_01",
  ["BiSTools:tool-party"] = "Spell_Holy_PrayerOfHealing", ["BiSTools:tool-summon"] = "Spell_Holy_PrayerOfHealing", ["BiSTools:tool-sounds"] = "INV_Misc_Bell_01", ["BiSTools:tool-xp"] = "INV_Misc_Rune_01",
  ["BiSTools:tool-disenchant"] = "INV_Enchant_Disenchant", ["BiSTools:tool-processing"] = "INV_Misc_Gear_01", ["BiSTools:tool-codex"] = "INV_Misc_Book_11",
  ["BiSTools:tool-alts"] = "INV_Misc_GroupLooking", ["BiSTools:tool-combo"] = "Spell_Nature_LightningShield", ["BiSTools:tool-innervate"] = "Spell_Nature_Lightning", ["BiSTools:tool-jobs"] = "INV_Misc_Horn_02", ["BiSTools:tool-town"] = "INV_Misc_Key_03", ["BiSTools:tool-mail"] = "INV_Letter_15", ["BiSTools:tool-bank"] = "INV_Box_02", ["BiSTools:tool-windfury"] = "Spell_Nature_Cyclone",
  ["BiSShell:fm"] = "INV_Misc_Drum_01", ["BiSShell:play"] = "Ability_Warrior_Challange", ["BiSShell:games"] = "INV_Misc_Dice_01",
  ["BiSHealing:app"] = "Spell_Nature_HealingWaveGreater", ["BiSMemories:app"] = "INV_Misc_Spyglass_03",
  ["BiSGuild:app"] = "INV_Shirt_GuildTabard_01", ["BiSGamba:app"] = "INV_Misc_Coin_02", ["Nebbinator:app"] = "INV_Misc_GroupNeedMore", ["BiSShell:app"] = "Spell_Holy_PowerWordShield",
  ["BiSProbe:deck"] = "INV_Misc_EngGizmos_27", ["BiSProbe:reload"] = "Spell_Nature_TimeStop", ["BiSProbe:errors"] = "Ability_Spy",
}) do D.ART[id] = I(name) end
D.ART["BiSTools:app"] = "Interface\\AddOns\\BiSTools\\Media\\OS"      -- (its own icon, not one of the game's)

--- Is this addon loaded, there but off, or not there? Asked once: it cannot change before a reload.
D.states = D.states or {}
function D.AddonState(name)
  if D.states[name] then return D.states[name] end
  local A = C_AddOns
  if not (A and A.IsAddOnLoaded and A.GetAddOnInfo) then return "on" end
  local s
  if ask(A.IsAddOnLoaded, name) then s = "on"
  else
    local got, _, _, _, reason = ask(A.GetAddOnInfo, name)
    s = (not got or reason == "MISSING") and "missing" or "off"
  end
  D.states[name] = s
  return s
end

--- Hand all of it in (at the first Show after the login, so every addon has had its turn).
function D.Apps()
  if not D.appsIn then
    D.appsIn = true
    if C_AddOns and C_AddOns.GetAddOnInfo then
      for i, c in ipairs(D.CATALOG) do
        local name = c[1]
        -- (the addon this phone lives in is no app on it: its word only opened the phone you were looking at - seen live, 24 Dec 2026)
        if not D.defs[name .. ":app"] and name ~= D.HOST then
          D.Register{ owner = name, key = "app", name = c[2], icon = c[3], about = c[4], find = c.find, order = 60 + i, catalog = true,
            state = function() return D.AddonState(name) end,
            open = function() if not D.Door(c.api, c.slash, c.word) then D.page = name .. ":app" D.Dirty(true) end end,
            turnOn = { word = "TURN ON (RELOADS)", fn = function()
              if C_AddOns.EnableAddOn then C_AddOns.EnableAddOn(name) end
              D.Save()
              ReloadUI()
            end } }
        end
      end
    end
    if D.StoreHand then D.StoreHand() end                    -- (the store and the phone's settings: DeckStorePage.lua)
    -- NO WELCOME AT ALL (MINOR 3, 25 Nov 2026, Arn: "only leave the try deck, no more onboarding per app" - "remove the
    -- button"): the walk-through, its page and the typed way back to it are gone. MINOR 2 (24 Nov) had taken it off the
    -- first opening ("best thing we can do it just have a easy to read ui").
  end
end
