local addonName, addon = ...

local frame = CreateFrame("Frame")
local loginVersion = 0

local events = {
    "ADDON_LOADED",
    "PLAYER_ENTERING_WORLD",
    "ZONE_CHANGED_NEW_AREA",
    "ZONE_CHANGED",
    "ZONE_CHANGED_INDOORS",
    "PLAYER_REGEN_DISABLED",
    "PLAYER_REGEN_ENABLED",
    "PLAYER_FLAGS_CHANGED",
    "PLAYER_TARGET_CHANGED",
    "UPDATE_MOUSEOVER_UNIT",
    "PLAYER_FOCUS_CHANGED",
    "NAME_PLATE_UNIT_ADDED",
    "NAME_PLATE_UNIT_REMOVED",
    "PLAYER_LEVEL_UP",
}

for _, event in ipairs(events) do
    frame:RegisterEvent(event)
end

frame:SetScript("OnEvent", function(self, event, unit)
    if event == "ADDON_LOADED" then
        if unit == addonName then
            addon:GetDB()
            self:UnregisterEvent("ADDON_LOADED")
        end
        return
    end

    if event == "PLAYER_ENTERING_WORLD" then
        addon.inCombat = addon:IsFighting()

        loginVersion = loginVersion + 1

        local version = loginVersion

        C_Timer.After(2, function()
            if version ~= loginVersion then
                return
            end

            addon.ready = true
            addon:Refresh(true)
        end)

        return
    end

    if event == "PLAYER_FLAGS_CHANGED"
        and unit ~= "player" then
        return
    end

    if event == "PLAYER_REGEN_DISABLED" then
        addon.inCombat = true
    end

    if event == "PLAYER_REGEN_ENABLED" then
        addon.inCombat = false
    end

    addon:Refresh(false)
end)

C_Timer.NewTicker(2, function()
    addon:Refresh(false)
end)