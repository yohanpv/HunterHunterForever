-- HunterHunter Forever: tracking warning and tracking key binding.
-- Warns in combat when the active tracking does not match the target's creature type
-- (only with at least one point in the Improved Tracking talent), and provides a key binding
-- that casts the right tracking spell. Casting a spell is a protected action, so the key
-- drives a secure button whose spell is prepared out of combat, when the target changes.

HunterHunterTracking = {}
local T = HunterHunterTracking

-- Creature type ID (UnitCreatureType) -> tracking spell ID.
T.SPELL_BY_TYPE = {
    [1] = 1494,  -- Beast -> Track Beasts
    [2] = 19879, -- Dragonkin -> Track Dragonkin
    [3] = 19878, -- Demon -> Track Demons
    [4] = 19880, -- Elemental -> Track Elementals
    [5] = 19882, -- Giant -> Track Giants
    [6] = 19884, -- Undead -> Track Undead
    [7] = 19883, -- Humanoid -> Track Humanoids
}
T.TRACKING_SPELLS = { [19885] = true } -- Track Hidden
for _, spellID in pairs(T.SPELL_BY_TYPE) do
    T.TRACKING_SPELLS[spellID] = true
end
T.IMPROVED_TRACKING_NAMES = {
    ["Improved Tracking"] = true,
    ["Pistage amélioré"] = true,
    ["Verbessertes Aufspüren"] = true,
}

-- Replaced by HunterHunter.lua with the addon's localization function.
T.localize = function(key) return key end

local function Plain(value)
    if HunterHunterForeverUI and HunterHunterForeverUI.IsSecret(value) then
        return nil
    end
    return value
end

function T.GetSpellName(spellID)
    if C_Spell and C_Spell.GetSpellName then
        return C_Spell.GetSpellName(spellID)
    end
    if GetSpellInfo then
        return (GetSpellInfo(spellID))
    end
end

function T.GetSpellTexture(spellID)
    if C_Spell and C_Spell.GetSpellTexture then
        return C_Spell.GetSpellTexture(spellID)
    end
    if GetSpellTexture then
        return GetSpellTexture(spellID)
    end
end

function T.IsKnown(spellID)
    if IsPlayerSpell then
        return IsPlayerSpell(spellID) and true or false
    end
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        return C_SpellBook.IsSpellKnown(spellID) and true or false
    end
    if IsSpellKnown then
        return IsSpellKnown(spellID) and true or false
    end
    return false
end

-- Returns the active tracking spell ID, false if no hunter tracking is active,
-- or nil if the client does not expose the active tracking.
function T.GetActiveTrackingSpellID()
    if C_Minimap and C_Minimap.GetNumTrackingTypes and C_Minimap.GetTrackingInfo then
        for index = 1, C_Minimap.GetNumTrackingTypes() or 0 do
            local first, _, third, _, _, sixth = C_Minimap.GetTrackingInfo(index)
            local name, active, spellID
            if type(first) == "table" then
                name, active, spellID = first.name, first.active, first.spellID
            else
                name, active, spellID = first, third, sixth
            end
            if active then
                if spellID and T.TRACKING_SPELLS[spellID] then
                    return spellID
                end
                for trackingSpellID in pairs(T.TRACKING_SPELLS) do
                    if name and name == T.GetSpellName(trackingSpellID) then
                        return trackingSpellID
                    end
                end
            end
        end
        return false
    end
    if GetTrackingTexture then
        local texture = GetTrackingTexture()
        if not texture then
            return false
        end
        for trackingSpellID in pairs(T.TRACKING_SPELLS) do
            if T.GetSpellTexture(trackingSpellID) == texture then
                return trackingSpellID
            end
        end
        return false
    end
    return nil
end

-- Returns true or false, or nil if the client does not expose talents.
function T.HasImprovedTracking()
    if not (GetNumTalentTabs and GetNumTalents and GetTalentInfo) then
        return nil
    end
    for tab = 1, GetNumTalentTabs() or 0 do
        for index = 1, GetNumTalents(tab) or 0 do
            local name, _, _, _, rank = GetTalentInfo(tab, index)
            if name and T.IMPROVED_TRACKING_NAMES[name] then
                return (rank or 0) > 0
            end
        end
    end
    return false
end

-- Tracking spell matching the unit's creature type, if the player knows it.
function T.GetWantedSpell(unit)
    local _, creatureTypeID = UnitCreatureType(unit)
    creatureTypeID = Plain(creatureTypeID)
    local spellID = creatureTypeID and T.SPELL_BY_TYPE[creatureTypeID]
    if spellID and T.IsKnown(spellID) then
        return spellID
    end
end

function T.IsHunter()
    local _, class = UnitClass("player")
    return class == "HUNTER"
end

-- Secure button driven by the key binding.
T.button = CreateFrame("Button", "HunterHunterTrackingButton", UIParent, "SecureActionButtonTemplate")
T.button:SetAttribute("type", "spell")
T.button:RegisterForClicks((GetCVarBool and GetCVarBool("ActionButtonUseKeyDown")) and "AnyDown" or "AnyUp")

-- Prepares the button with the tracking spell for the current target (out of combat only).
function T.PrepareButton()
    if InCombatLockdown() then
        return
    end
    local spellID = Plain(UnitExists("target")) and T.GetWantedSpell("target")
    if spellID then
        T.button:SetAttribute("spell", T.GetSpellName(spellID))
    end
end

-- Applies the key binding stored in the settings (out of combat only).
function T.ApplyBinding()
    if InCombatLockdown() then
        T.bindingPending = true
        return
    end
    ClearOverrideBindings(T.button)
    local key = HunterHunterForeverDB and HunterHunterForeverDB.trackingKey
    if key and key ~= "" then
        SetOverrideBindingClick(T.button, true, key, "HunterHunterTrackingButton", "LeftButton")
    end
    T.bindingPending = nil
end

function T.KeyText(key)
    if not key or key == "" then
        return nil
    end
    return GetBindingText and GetBindingText(key) or key
end

-- Warns once per target and per combat when the active tracking does not match.
function T.CheckAndWarn()
    if not (HunterHunterForeverDB and HunterHunterForeverDB.trackingWarning) then return end
    if not T.inCombat or not T.IsHunter() then return end
    if T.HasImprovedTracking() ~= true then return end
    if not Plain(UnitExists("target")) or not Plain(UnitCanAttack("player", "target")) then return end
    local wanted = T.GetWantedSpell("target")
    if not wanted then return end
    local active = T.GetActiveTrackingSpellID()
    if active == nil or active == wanted then return end
    local guid = Plain(UnitGUID("target"))
    if guid and T.lastWarnedGUID == guid then return end
    T.lastWarnedGUID = guid

    local text = T.localize("trackingWarning"):format(T.GetSpellName(wanted) or "?")
    local keyText = T.KeyText(HunterHunterForeverDB.trackingKey)
    if keyText then
        text = text .. " (" .. T.localize("trackingKeyHint"):format(keyText) .. ")"
    end
    if RaidNotice_AddMessage and RaidWarningFrame then
        RaidNotice_AddMessage(RaidWarningFrame, text, ChatTypeInfo and ChatTypeInfo["RAID_WARNING"] or { r = 1, g = 0.3, b = 0.1 })
    elseif UIErrorsFrame then
        UIErrorsFrame:AddMessage(text, 1, 0.3, 0.1)
    end
    pcall(PlaySound, (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959)
end

T.events = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_LOGIN", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_TARGET_CHANGED" }) do
    T.events:RegisterEvent(event)
end
T.events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        T.ApplyBinding()
        T.PrepareButton()
    elseif event == "PLAYER_REGEN_DISABLED" then
        T.inCombat = true
        T.lastWarnedGUID = nil
        T.CheckAndWarn()
    elseif event == "PLAYER_REGEN_ENABLED" then
        T.inCombat = false
        if T.bindingPending then T.ApplyBinding() end
        T.PrepareButton()
    elseif event == "PLAYER_TARGET_CHANGED" then
        T.PrepareButton()
        T.CheckAndWarn()
    end
end)
