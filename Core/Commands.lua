local _, addon = ...

SLASH_HP2MUSIC1 = "/hp2"
SLASH_HP2MUSIC2 = "/hp2music"

SlashCmdList.HP2MUSIC = function(input)
    local cmd, arg = (input or ""):match(
        "^%s*(%S*)%s*(.-)%s*$"
    )

    cmd = (cmd or ""):lower()

    if cmd == "on" then
        addon:SetEnabled(true)

    elseif cmd == "off" or cmd == "stop" then
        addon:SetEnabled(false)

    elseif cmd == "next" then
        if addon:GetDB().enabled then
            addon:Next(addon:GetMode())
        else
            addon:Print("Tape /hp2 on pour activer l'addon.")
        end

    elseif cmd == "play" then
        local id = tonumber(arg)

        if not id
            or id ~= math.floor(id)
            or not addon.tracks[id] then

            addon:Print(
                "Piste inconnue/supprimee. Utilise /hp2 list."
            )

        elseif not addon:GetDB().enabled then
            addon:Print("Active d'abord l'addon : /hp2 on")

        else
            addon:Play(id, addon:GetMode())
        end

    elseif cmd == "danger" then
        local n = tonumber(arg)

        if not n
            or n ~= math.floor(n)
            or n < 1
            or n > 20 then

            addon:Print(
                "Exemple : /hp2 danger 5 (seuil de 1 a 20)."
            )

        else
            addon:GetDB().dangerOffset = n
            addon.lastDangerSeen = -1000000

            addon:Print(
                "Seuil : joueur + " .. n
                .. " niveaux (ou elite / boss)."
            )

            addon:Refresh(false)
        end

    elseif cmd == "list" then
        local ids = {}

        for id in pairs(addon.tracks) do
            ids[#ids + 1] = id
        end

        table.sort(ids)

        addon:Print(
            tostring(#ids)
            .. " pistes ; 24, 38 et 46 supprimees."
        )

        for _, id in ipairs(ids) do
            addon:Print(string.format(
                "%02d = %s",
                id,
                addon.tracks[id].name
            ))
        end

    elseif cmd == "status" then
        local id = addon.currentTrack

        local song = id
            and addon.tracks[id].name
            or "aucune"

        local status = addon:GetDB().enabled
            and "ON"
            or "OFF"

        addon:Print(string.format(
            "%s | zone : %s | sous-zone : %s "
            .. "| ambiance : %s | piste : %s",
            status,
            addon:RealZone(),
            addon:SubZone(),
            addon:GetMode(),
            song
        ))

    else
        addon:Print(
            "/hp2 on | off | next | play NUM "
            .. "| list | status | danger 5"
        )
    end
end