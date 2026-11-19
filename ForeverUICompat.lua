HunterHunterForeverUI = {}

function HunterHunterForeverUI.IsBeast(creatureType, creatureTypeID, localizedBeast)
    if creatureTypeID == 1 then return true end
    if type(creatureType) ~= "string" then return false end
    local value = creatureType:lower()
    return value == "beast" or value == "wildtier"
        or (type(localizedBeast) == "string" and value == localizedBeast:lower())
end

function HunterHunterForeverUI.AddUniqueFrame(frames, seen, frame)
    if frame and frame.HookScript and not seen[frame] then
        seen[frame] = true
        table.insert(frames, frame)
    end
end

function HunterHunterForeverUI.RunOnce(state, key, callback)
    if state[key] then return false end
    state[key] = true
    callback()
    return true
end
