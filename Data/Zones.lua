local _, addon = ...

addon.zonePools = {}

local function addZones(pool, names)
    for _, name in ipairs(names) do
        addon.zonePools[name] = pool
    end
end

addZones("city", {
    "Hurlevent", "Stormwind City",
    "Forgefer", "Ironforge", "Darnassus",
    "Orgrimmar", "Les Pitons-du-Tonnerre",
    "Thunder Bluff", "Fossoyeuse", "Undercity",
})

addZones("forest", {
    "Forêt d'Elwynn", "Foret d'Elwynn",
    "Elwynn Forest", "Dun Morogh", "Loch Modan",
    "Teldrassil", "Sombrivage", "Darkshore",
    "Ashenvale", "Orneval", "Feralas", "Mulgore",
    "Les Carmines", "Redridge Mountains",
    "Les Paluns", "Wetlands",
    "Contreforts de Hautebrande",
    "Hillsbrad Foothills",
})

addZones("dark", {
    "Bois de la Pénombre", "Bois de la Penombre",
    "Duskwood", "Clairières de Tirisfal",
    "Tirisfal Glades", "Forêt des Pins argentés",
    "Silverpine Forest", "Désolace", "Desolace",
    "Marais des Chagrins", "Swamp of Sorrows",
    "Marécage d'Âprefange", "Dustwallow Marsh",
    "Terres foudroyées", "Blasted Lands",
    "Maleterres de l'Est", "Eastern Plaguelands",
    "Maleterres de l'Ouest", "Western Plaguelands",
    "Gorge des Vents brûlants", "Searing Gorge",
    "Steppes ardentes", "Burning Steppes",
})

addZones("adventure", {
    "Marche de l'Ouest", "Westfall", "Durotar",
    "Les Tarides", "The Barrens",
    "Vallée de Strangleronce", "Stranglethorn Vale",
    "Strangleronce", "Tanaris",
    "Hautes-terres d'Arathi", "Arathi Highlands",
    "Terres ingrates", "Badlands",
    "Mille pointes", "Thousand Needles",
    "Les Serres-Rocheuses", "Stonetalon Mountains",
})

addon.cemeteryMarkers = {
    "cimeti",
    "graveyard",
    "cemetery",
    "burial ground",
    "sepul",
    "sépul",
    "raven hill",
    "colline-aux-corbeaux",
    "colline aux corbeaux"
}