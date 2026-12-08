local addonName, addon = ...

addon.name = addonName
addon.version = "7.0.0"

addon.ready = false
addon.inCombat = false

addon.lastDangerSeen = -1000000
addon.dangerGraceSeconds = 4

function addon:Print(message)
    if DEFAULT_CHAT_FRAME then
        DEFAULT_CHAT_FRAME:AddMessage(
            "|cff8cc8ffHP2Music|r : "
            .. tostring(message)
        )
    end
end

function addon:GetDB()
    HP2MusicDB = HP2MusicDB or {}

    if HP2MusicDB.enabled == nil then
        HP2MusicDB.enabled = false
    end

    if type(HP2MusicDB.dangerOffset) ~= "number" then
        HP2MusicDB.dangerOffset = 5
    end

    return HP2MusicDB
end