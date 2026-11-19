HunterHunterForeverQuestieSpawns = {}

local function AddPoint(points, seen, x, y)
    if type(x) ~= "number" or type(y) ~= "number" or x < 0 or x > 100 or y < 0 or y > 100 then return end
    local key = string.format("%.3f:%.3f", x, y)
    if seen[key] then return end
    seen[key] = true
    table.insert(points, { x = x / 100, y = y / 100 })
end

function HunterHunterForeverQuestieSpawns.Apply(database)
    database = database or LibQuestieDB
    if not database or not database.Npc or not database.Npc.Get then return 0, 0 end
    local sourceZones = {}
    for _, source in ipairs(HunterHunterAbilityLibrarySources or {}) do
        sourceZones[source.npcID] = sourceZones[source.npcID] or {}
        for zone in source.zone:gmatch("[^;]+") do
            zone = zone:match("^%s*(.-)%s*$")
            if HunterHunterZoneAreaIDs[zone] then sourceZones[source.npcID][zone] = true end
        end
    end

    local coveredNPCs, pointCount = 0, 0
    for npcID, zones in pairs(sourceZones) do
        local ok, spawns = pcall(database.Npc.Get, npcID, "spawns")
        if ok and type(spawns) == "table" then
            local npcCovered = false
            for zone in pairs(zones) do
                local areaID = HunterHunterZoneAreaIDs[zone]
                local rawPoints = spawns[areaID]
                if type(rawPoints) == "table" then
                    local points, seen = {}, {}
                    for _, point in ipairs(rawPoints) do AddPoint(points, seen, point[1], point[2]) end
                    if #points > 0 then
                        HunterHunterBeastSpawns[npcID] = HunterHunterBeastSpawns[npcID] or {}
                        HunterHunterBeastSpawns[npcID][zone] = points
                        pointCount = pointCount + #points
                        npcCovered = true
                    end
                end
            end
            if npcCovered then coveredNPCs = coveredNPCs + 1 end
        end
    end
    return coveredNPCs, pointCount
end

HunterHunterForeverQuestieSpawns.Apply()
