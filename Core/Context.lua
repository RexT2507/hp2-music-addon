local _, addon = ...

local fixedUnits = {
    "target", "mouseover", "focus",
    "boss1", "boss2", "boss3", "boss4", "boss5"
}

function addon:RealZone()
    local name = (GetRealZoneText and GetRealZoneText()) or ""
    if name == "" then
        name = (GetZoneText and GetZoneText()) or ""
    end
    return name
end

function addon:SubZone()
    local name = (GetSubZoneText and GetSubZoneText()) or ""
    if name == "" then
        name = (GetMinimapZoneText and GetMinimapZoneText()) or ""
    end
    return name
end

function addon:IsCemetery()
    local area = string.lower(
        self:RealZone() .. " " .. self:SubZone()
    )

    for _, marker in ipairs(self.cemeteryMarkers) do
        if string.find(area, marker, 1, true) then
            return true
        end
    end

    return false
end

function addon:IsNight()
    if not GetGameTime then return false end

    local hour = GetGameTime()

    return type(hour) == "number"
        and (hour >= 20 or hour < 6)
end

function addon:IsAFK()
    if not UnitIsAFK then return false end

    local ok, state = pcall(UnitIsAFK, "player")

    return ok and state ~= nil and state ~= false
end

function addon:IsFighting()
    if UnitAffectingCombat then
        local ok, state = pcall(
            UnitAffectingCombat, "player"
        )

        if ok and state ~= nil then
            return not not state
        end
    end

    return self.inCombat
end

function addon:IsDangerousUnit(unit, playerLevel, offset)
    local ok, dangerous = pcall(function()
        if not UnitExists or not UnitExists(unit) then
            return false
        end

        if UnitIsPlayer and UnitIsPlayer(unit) then
            return false
        end

        if UnitIsDead and UnitIsDead(unit) then
            return false
        end

        if UnitCanAttack
            and not UnitCanAttack("player", unit) then
            return false
        end

        local rank = UnitClassification
            and UnitClassification(unit)

        if issecretvalue and issecretvalue(rank) then
            rank = nil
        end

        -- Un boss peut avoir un niveau masque (-1).
        if rank == "worldboss" then
            return true
        end

        local level = UnitLevel and UnitLevel(unit)

        if issecretvalue and issecretvalue(level) then
            return false
        end

        if type(level) ~= "number" or level < 1 then
            return false
        end

        if level >= playerLevel + offset then
            return true
        end

        return (rank == "elite" or rank == "rareelite")
            and level >= playerLevel
    end)

    return ok and dangerous == true
end

function addon:HasDangerousMob()
    if not UnitLevel then return false end

    local ok, playerLevel = pcall(UnitLevel, "player")

    if not ok
        or type(playerLevel) ~= "number"
        or playerLevel < 1 then
        return false
    end

    local offset = self:GetDB().dangerOffset

    for _, unit in ipairs(fixedUnits) do
        if self:IsDangerousUnit(unit, playerLevel, offset) then
            return true
        end
    end

    for index = 1, 40 do
        local unit = "nameplate" .. index

        if self:IsDangerousUnit(unit, playerLevel, offset) then
            return true
        end
    end

    return false
end

function addon:DangerNearby()
    local now = GetTime and GetTime() or 0

    if self:HasDangerousMob() then
        self.lastDangerSeen = now
        return true
    end

    return (now - self.lastDangerSeen)
        < self.dangerGraceSeconds
end

function addon:GetMode()
    -- Priorite descendante.
    if self:IsAFK() then return "afk" end
    if self:DangerNearby() then return "danger" end
    if self:IsFighting() then return "combat" end
    if self:IsCemetery() then return "cemetery" end
    if self:IsNight() then return "night" end

    return self.zonePools[self:RealZone()]
        or "adventure"
end