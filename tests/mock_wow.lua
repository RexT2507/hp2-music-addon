
--[[
    HP2Music - Mock World of Warcraft API
    Version: 7.0.0

    Integration tests without launching WoW.

    Supported commands:
      lua5.1 tests/mock_wow.lua

    Or from the tests directory:
      lua5.1 mock_wow.lua
]]

-- ==========================================
-- 1. TEST ENVIRONMENT
-- ==========================================

local addon = {}

local currentZone = "Elwynn Forest"
local currentSubZone = ""
local hour = 12
local now = 100

local afk = false
local combat = false
local playerLevel = 20

local units = {}
local frames = {}
local timers = {}
local played = {}

local testCount = 0

-- ==========================================
-- 2. PROJECT ROOT DETECTION
-- ==========================================

local function fileExists(path)
    local file = io.open(path, "r")

    if file then
        file:close()
        return true
    end

    return false
end

local projectRoot = ""

if fileExists("Core/Bootstrap.lua") then
    projectRoot = ""
elseif fileExists("../Core/Bootstrap.lua") then
    projectRoot = "../"
else
    error(
        "HP2Music project root not found. " ..
        "Run the tests from the project root " ..
        "or from the tests directory."
    )
end

-- ==========================================
-- 3. MOCK WOW API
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
-- 4. MOCK AUDIO ENGINE
-- ==========================================

PlayMusic = function(path)
    played[#played + 1] = path
    return true
end

StopMusic = function()
    played[#played + 1] = "STOP"
end

-- ==========================================
-- 5. MOCK WOW EVENTS
-- ==========================================

CreateFrame = function()
    local frame = {}

    function frame:RegisterEvent(event)
        self.events = self.events or {}
        self.events[event] = true
    end

    function frame:UnregisterEvent(event)
        if self.events then
            self.events[event] = nil
        end
    end

    function frame:SetScript(scriptType, callback)
        if scriptType == "OnEvent" then
            self.handler = callback
        end
    end

    frames[#frames + 1] = frame

    return frame
end

-- ==========================================
-- 6. MOCK TIMERS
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
    end
}

SlashCmdList = {}

-- ==========================================
-- 7. LOAD ADDON MODULES
-- ==========================================

local files = {
    "Core/Bootstrap.lua",
    "Data/Tracks.lua",
    "Data/Playlists.lua",
    "Data/Zones.lua",
    "Core/Context.lua",
    "Core/Audio.lua",
    "Core/Commands.lua",
    "Core/Events.lua"
}

print("=====================================")
print(" HP2Music - Automated Tests")
print("=====================================")

for _, file in ipairs(files) do
    local path = projectRoot .. file

    local chunk, err = loadfile(path)

    if not chunk then
        error("Unable to load " .. path .. ": " .. tostring(err))
    end

    -- Simulate WoW addon namespace arguments.
    chunk("HP2Music", addon)

    print("[LOAD] " .. file)
end

-- ==========================================
-- 8. INITIALIZE ADDON
-- ==========================================

local frame = assert(
    frames[1],
    "No WoW frame was created"
)

frame.handler(
    frame,
    "ADDON_LOADED",
    "HP2Music"
)

frame.handler(
    frame,
    "PLAYER_ENTERING_WORLD"
)

-- Execute delayed initialization.
-- Copy the scheduled timers first to avoid
-- executing newly scheduled music timers.
local initTimers = {}

for _, timer in ipairs(timers) do
    if timer.seconds == 2 then
        initTimers[#initTimers + 1] = timer
    end
end

for _, timer in ipairs(initTimers) do
    timer.callback()
end

-- ==========================================
-- 9. TEST HELPERS
-- ==========================================

local function check(condition, message)
    testCount = testCount + 1

    if not condition then
        error(
            "[FAIL] " .. message,
            2
        )
    end

    print("[PASS] " .. message)
end

local function countTracks()
    local count = 0

    for _ in pairs(addon.tracks) do
        count = count + 1
    end

    return count
end

-- ==========================================
-- 10. MUSIC CATALOG TESTS
-- ==========================================

check(
    countTracks() == 57,
    "Music catalog contains 57 tracks"
)

check(
    addon.tracks[24] == nil
    and addon.tracks[38] == nil
    and addon.tracks[46] == nil,
    "Removed tracks are excluded"
)

for name, pool in pairs(addon.playlists) do
    for _, id in ipairs(pool) do
        check(
            addon.tracks[id] ~= nil,
            "Valid playlist track: " .. name .. "/" .. id
        )
    end
end

-- ==========================================
-- 11. EXPLORATION TEST
-- ==========================================

SlashCmdList.HP2MUSIC("on")

check(
    addon.currentMode == "forest",
    "Daytime forest exploration"
)

check(
    addon.currentTrack ~= 5
    and addon.currentTrack ~= 10,
    "Night-only tracks excluded during daytime"
)

-- ==========================================
-- 12. NIGHTTIME TEST
-- ==========================================

hour = 22

addon:Refresh(false)

check(
    addon.currentMode == "night",
    "Nighttime music activation"
)

-- ==========================================
-- 13. GRAVEYARD TEST
-- ==========================================

currentSubZone = "Cimetière de la Colline-aux-Corbeaux"

addon:Refresh(false)

check(
    addon.currentMode == "cemetery"
    and addon.currentTrack == 6,
    "Graveyard plays Death Day"
)

-- ==========================================
-- 14. COMBAT TEST
-- ==========================================

combat = true

addon:Refresh(false)

check(
    addon.currentMode == "combat",
    "Combat takes priority over graveyard"
)

-- ==========================================
-- 15. DANGEROUS ENEMY TEST
-- ==========================================

units.target = {
    level = 25,
    hostile = true,
    rank = "normal"
}

addon:Refresh(false)

check(
    addon.currentMode == "danger",
    "High-level enemy detection"
)

check(
    addon.currentTrack == 9
    or addon.currentTrack == 21,
    "Danger selects a boss soundtrack"
)

-- ==========================================
-- 16. WORLD BOSS TEST
-- ==========================================

units.target = {
    level = -1,
    hostile = true,
    rank = "worldboss"
}

check(
    addon:HasDangerousMob(),
    "World boss with hidden level is detected"
)

-- ==========================================
-- 17. AFK TEST
-- ==========================================

afk = true

addon:Refresh(false)

check(
    addon.currentMode == "afk",
    "AFK mode activation"
)

check(
    addon.currentTrack == 60,
    "AFK plays Dumbledore Theme"
)

check(
    string.find(
        played[#played],
        "60.mp3",
        1,
        true
    ) ~= nil,
    "Dumbledore audio path is correct"
)

-- ==========================================
-- 18. RETURN FROM AFK
-- ==========================================

afk = false
combat = false

units.target = nil

currentSubZone = ""
hour = 12

now = now + 6

addon:Refresh(false)

check(
    addon.currentMode == "forest",
    "Exploration resumes after AFK"
)

check(
    addon.currentTrack ~= 60,
    "AFK soundtrack is stopped"
)

-- ==========================================
-- 19. CHAT COMMAND TESTS
-- ==========================================

local previousTrack = addon.currentTrack

SlashCmdList.HP2MUSIC("play 24")

check(
    addon.currentTrack == previousTrack,
    "Removed track cannot be played"
)

SlashCmdList.HP2MUSIC("danger 7")

check(
    HP2MusicDB.dangerOffset == 7,
    "Danger threshold saved correctly"
)

SlashCmdList.HP2MUSIC("off")

check(
    HP2MusicDB.enabled == false,
    "Addon can be disabled"
)

check(
    addon.currentTrack == nil,
    "Audio stops when addon is disabled"
)

-- ==========================================
-- 20. FINAL RESULTS
-- ==========================================

print("")
print("=====================================")
print(" HP2Music TEST RESULTS")
print("=====================================")

print("[SUCCESS] All tests passed!")
print("[SUCCESS] Assertions: " .. testCount)
print("[SUCCESS] Loaded modules: " .. #files)

print("=====================================")
