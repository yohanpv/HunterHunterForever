HunterHunterOnboardingState = {}

function HunterHunterOnboardingState.ShouldPulse(enabled, seen, unitExists, isBeast)
    return enabled and not seen and unitExists and isBeast
end

function HunterHunterOnboardingState.ApplyVersion(state, version)
    if state.onboardingVersion ~= version then
        state.petInfoViewed = nil
        state.targetInfoViewed = nil
        state.settingsButtonViewed = nil
        state.abilityLibraryViewed = nil
        state.onboardingVersion = version
        return true
    end
    return false
end
