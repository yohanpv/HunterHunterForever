HunterHunterAbilityVisualState = {}

function HunterHunterAbilityVisualState.Resolve(petRank, hunterRank, source)
    petRank = tonumber(petRank) or 0
    hunterRank = tonumber(hunterRank) or 0
    local petLearned = petRank > 0
    local hunterRecorded = source == "wild" and hunterRank >= petRank
    return petLearned, petLearned and hunterRecorded
end
