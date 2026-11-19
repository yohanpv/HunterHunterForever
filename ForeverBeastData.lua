-- Merge Petopia Forever source records into the shared Classic beast metadata.
-- Unknown values such as diet and attack speed intentionally remain unset.
local prepared = {}
local forbiddenFamilies = {
    ["Dragonhawk"] = true, ["Nether Ray"] = true, ["Ravager"] = true,
    ["Serpent"] = true, ["Sporebat"] = true, ["Warp Stalker"] = true,
}
local forbiddenZones = {
    ["Azuremyst Isle"] = true, ["Bloodmyst Isle"] = true, ["Eversong Woods"] = true,
    ["Ghostlands"] = true, ["Hellfire Peninsula"] = true, ["Zangarmarsh"] = true,
    ["Terokkar Forest"] = true, ["Nagrand"] = true, ["Blade's Edge Mountains"] = true,
    ["Netherstorm"] = true, ["Shadowmoon Valley"] = true,
    ["Old Hillsbrad Foothills (Dungeon)"] = true, ["Sethekk Halls (Dungeon)"] = true,
    ["The Botanica (Dungeon)"] = true, ["Tempest Keep: The Eye (Raid)"] = true,
    ["The Underbog (Dungeon)"] = true, ["The Slave Pens (Dungeon)"] = true,
    ["The Black Morass (Dungeon)"] = true,
}

for npcID, record in pairs(HunterHunterWildBeasts) do
    local remove = forbiddenFamilies[record.family]
    if not remove then
        local hasZone, hasAllowedZone = false, false
        for zone in (record.zone or ""):gmatch("[^;]+") do
            hasZone = true
            zone = zone:match("^%s*(.-)%s*$")
            if not forbiddenZones[zone] then hasAllowedZone = true end
        end
        remove = hasZone and not hasAllowedZone
    end
    if remove then
        HunterHunterWildBeasts[npcID] = nil
    elseif record.family == "Owl" then
        record.family = "Bird of Prey"
    end
end

for _, source in ipairs(HunterHunterAbilityLibrarySources or {}) do
    local record = HunterHunterWildBeasts[source.npcID]
    if not record then
        record = {
            name = source.name,
            en = source.name,
            family = source.family,
            level = { source.level[1], source.level[2] },
            zone = source.zone,
            tameable = true,
            abilitiesKnown = true,
            rare = false,
            elite = false,
        }
        HunterHunterWildBeasts[source.npcID] = record
    end

    if not prepared[source.npcID] then
        record.en = source.name
        record.family = source.family
        record.level = { source.level[1], source.level[2] }
        record.zone = source.zone
        record.tameable = true
        record.abilitiesKnown = true
        record.abilities = {}
        prepared[source.npcID] = true
    end
    record.abilities[source.ability] = math.max(record.abilities[source.ability] or 0, source.rank)
end
