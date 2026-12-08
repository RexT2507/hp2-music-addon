local _, addon = ...

addon.currentTrack = nil
addon.currentMode = nil
addon.lastTrack = nil
addon.playVersion = 0

function addon:Stop()
    self.playVersion = self.playVersion + 1

    self.currentTrack = nil
    self.currentMode = nil

    if StopMusic then
        StopMusic()
    end
end

function addon:Play(id, mode)
    local track = self.tracks[id]

    if not track then
        self:Print("Piste inexistante : " .. tostring(id))
        return false
    end

    if not PlayMusic then
        self:Print("L'API PlayMusic est indisponible.")
        return false
    end

    local path = string.format(
        "Interface\\AddOns\\%s\\Music\\%02d.mp3",
        self.name,
        id
    )

    local ok, result = pcall(PlayMusic, path)

    if not ok or result == false then
        self:Print("Lecture impossible : " .. path)
        return false
    end

    -- Nouvelle generation de lecture.
    self.playVersion = self.playVersion + 1

    local version = self.playVersion

    self.currentTrack = id
    self.lastTrack = id
    self.currentMode = mode or self:GetMode()

    self:Print(string.format(
        "%02d - %s [%s]",
        id,
        track.name,
        self.currentMode
    ))

    -- Musique Dumbledore : boucle AFK.
    if id == 60 then
        return true
    end

    if not C_Timer or not C_Timer.After then
        self:Print("C_Timer.After indisponible.")
        return true
    end

    C_Timer.After(track.seconds, function()
        if version ~= addon.playVersion then
            return
        end

        if not addon:GetDB().enabled then
            return
        end

        addon:Next(addon:GetMode())
    end)

    return true
end

function addon:Next(mode)
    if not self:GetDB().enabled then
        return
    end

    mode = mode or self:GetMode()

    local pool = self.playlists[mode]
        or self.playlists.adventure

    if #pool == 0 then
        return
    end

    local candidates = {}

    -- Eviter de rejouer immediatement la meme piste.
    for _, id in ipairs(pool) do
        if id ~= self.lastTrack and self.tracks[id] then
            candidates[#candidates + 1] = id
        end
    end

    if #candidates == 0 then
        candidates = pool
    end

    local id = candidates[math.random(1, #candidates)]

    return self:Play(id, mode)
end

function addon:Refresh(force)
    if not self.ready then return end
    if not self:GetDB().enabled then return end

    local mode = self:GetMode()

    if force
        or mode ~= self.currentMode
        or not self.currentTrack then

        self:Next(mode)
    end
end

function addon:SetEnabled(enabled)
    self:GetDB().enabled = enabled

    if enabled then
        self.ready = true
        self.lastDangerSeen = -1000000

        self:Refresh(true)

        self:Print(
            "ACTIVE : AFK, danger, combat, "
            .. "cimetiere, nuit et zones."
        )
    else
        self:Stop()

        self:Print(
            "DESACTIVE. /reload peut etre necessaire "
            .. "pour la BO de WoW."
        )
    end
end