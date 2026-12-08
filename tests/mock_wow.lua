
-- Test d'integration hors-jeu avec API WoW simulee.
-- Lancer depuis la racine du depot : lua5.1 tests/mock_wow.lua

local addon = {}

local currentZone, currentSubZone, hour, now =
    "Elwynn Forest", "", 12, 100

local afk, combat, playerLevel = false, false, 20

local units = {}
local frames, timers, played = {}, {}, {}

-- ==========================================
-- 1. SIMULATION DE L'API WORLD OF WARCRAFT
-- ==========================================

DEFAULT_CHAT_FRAME = {
    AddMessage = function() end
}

GetRealZoneText = function()
    return currentZone
end

GetZoneText = GetRealZoneText

GetSubZoneText = function()
    return currentSubZone
end

GetMinimapZoneText = GetSubZoneText

GetGameTime = function()
    return hour, 0
end

GetTime = function()
    return now
end

UnitIsAFK = function()
    return afk
end

UnitAffectingCombat = function()
    return combat
end

UnitLevel = function(unit)
    if unit == "player" then
        return playerLevel
    end

    return units[unit] and units[unit].level
end

UnitExists = function(unit)
    return units[unit] ~= nil
end

UnitIsPlayer = function(unit)
    return units[unit] and units[unit].player
end

UnitIsDead = function(unit)
    return units[unit] and units[unit].dead
end

UnitCanAttack = function(_, unit)
    return units[unit] and units[unit].hostile
end

UnitClassification = function(unit)
    return units[unit] and units[unit].rank
end

-- ==========================================
-- 2. SIMULATION DU MOTEUR AUDIO
-- ==========================================

PlayMusic = function(path)
    played[#played + 1] = path
end

StopMusic = function()
    played[#played + 1] = "STOP"
end

-- ==========================================
-- 3. SIMULATION DES EVENEMENTS WOW
-- ==========================================

CreateFrame = function()
    local f = {}

    function f:RegisterEvent()
    end

    function f:UnregisterEvent()
    end

    function f:SetScript(_, callback)
        self.handler = callback
    end

    frames[#frames + 1] = f

    return f
end

-- ==========================================
-- 4. SIMULATION DES TIMERS WOW
-- ==========================================

C_Timer = {
    After = function(seconds, callback)
        timers[#timers + 1] = {
            seconds = seconds,
            callback = callback
        }
    end,

    NewTicker = function(_, callback)
        _G.tick = callback
    end,
}

SlashCmdList = {}

-- ==========================================
-- 5. CHARGEMENT DES MODULES HP2MUSIC
-- ==========================================

local files = {
    "Core/Bootstrap.lua",
    "Data/Tracks.lua",
    "Data/Playlists.lua",
    "Data/Zones.lua",
    "Core/Context.lua",
    "Core/Audio.lua",
    "Core/Commands.lua",
    "Core/Events.lua",
}

for _, file in ipairs(files) do
    local chunk = assert(
        loadfile("HP2Music/" .. file)
    )

    chunk("HP2Music", addon)
end

-- ==========================================
-- 6. INITIALISATION SIMULEE DE L'ADDON
-- ==========================================

local frame = assert(frames[1])

frame.handler(
    frame,
    "ADDON_LOADED",
    "HP2Music"
)

frame.handler(
    frame,
    "PLAYER_ENTERING_WORLD"
)

for _, timer in ipairs(timers) do
    if timer.seconds == 2 then
        timer.callback()
    end
end

-- ==========================================
-- 7. FONCTION DE VALIDATION
-- ==========================================

local function check(test, message)
    assert(test, message)
end

-- ==========================================
-- 8. TEST DU CATALOGUE MUSICAL
-- ==========================================

local count = 0

for _ in pairs(addon.tracks) do
    count = count + 1
end

check(
    count == 57,
    "57 pistes attendues"
)

check(
    not addon.tracks[24]
    and not addon.tracks[38]
    and not addon.tracks[46],
    "pistes supprimees"
)

-- Chaque piste des playlists doit exister.
for name, pool in pairs(addon.playlists) do
    for _, id in ipairs(pool) do
        check(
            addon.tracks[id],
            "piste invalide : " .. name .. "/" .. id
        )
    end
end

-- ==========================================
-- 9. TEST DE L'EXPLORATION EN JOURNEE
-- ==========================================

SlashCmdList.HP2MUSIC("on")

check(
    addon.currentMode == "forest",
    "exploration de jour"
)

check(
    addon.currentTrack ~= 5
    and addon.currentTrack ~= 10,
    "musique de nuit joue de jour"
)

-- ==========================================
-- 10. TEST DE L'AMBIANCE NOCTURNE
-- ==========================================

hour = 22

addon:Refresh(false)

check(
    addon.currentMode == "night",
    "ambiance nuit"
)

-- ==========================================
-- 11. TEST DES CIMETIERES
-- ==========================================

currentSubZone =
    "Cimetière de la Colline-aux-Corbeaux"

addon:Refresh(false)

check(
    addon.currentMode == "cemetery"
    and addon.currentTrack == 6,
    "ambiance cimetiere"
)

-- ==========================================
-- 12. TEST DES COMBATS
-- ==========================================

combat = true

addon:Refresh(false)

check(
    addon.currentMode == "combat",
    "combat prioritaire sur cimetiere"
)

-- ==========================================
-- 13. TEST DES ENNEMIS DANGEREUX
-- ==========================================

units.target = {
    level = 25,
    hostile = true,
    rank = "normal"
}

addon:Refresh(false)

check(
    addon.currentMode == "danger"
    and (
        addon.currentTrack == 9
        or addon.currentTrack == 21
    ),
    "menace forte"
)

-- ==========================================
-- 14. TEST DES BOSS DE NIVEAU MASQUE
-- ==========================================

units.target = {
    level = -1,
    hostile = true,
    rank = "worldboss"
}

addon:Refresh(false)

check(
    addon.currentMode == "danger",
    "boss de niveau masque"
)

-- ==========================================
-- 15. TEST DU MODE AFK
-- ==========================================

afk = true

addon:Refresh(false)

check(
    addon.currentMode == "afk"
    and addon.currentTrack == 60,
    "AFK Dumbledore"
)

check(
    string.find(
        played[#played],
        "60.mp3",
        1,
        true
    ) ~= nil,
    "fichier Dumbledore"
)

-- ==========================================
-- 16. TEST DU RETOUR APRES AFK
-- ==========================================

afk = false
units.target = nil
now = now + 6
combat = false
currentSubZone = ""
hour = 12

addon:Refresh(false)

check(
    addon.currentMode == "forest"
    and addon.currentTrack ~= 60,
    "retour AFK"
)

-- ==========================================
-- 17. TEST DES COMMANDES DU JOUEUR
-- ==========================================

local before = addon.currentTrack

-- Une piste supprimee doit etre refusee.
SlashCmdList.HP2MUSIC("play 24")

check(
    addon.currentTrack == before,
    "num 24 doit etre refuse"
)

-- Verification des parametres sauvegardes.
SlashCmdList.HP2MUSIC("danger 7")

check(
    HP2MusicDB.dangerOffset == 7,
    "reglage sauvegarde"
)

-- Verification de l'arret de l'addon.
SlashCmdList.HP2MUSIC("off")

check(
    not HP2MusicDB.enabled
    and not addon.currentTrack,
    "arret"
)

-- ==========================================
-- 18. RESULTAT DES TESTS
-- ==========================================

print(
    "OK : 57 titres, playlists, nuit, "
    .. "cimetiere, combat, danger, "
    .. "worldboss, AFK, commandes"
)
