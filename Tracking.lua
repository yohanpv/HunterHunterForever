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
    local result = T.ReadActiveTracking()
    if result ~= nil then
        T.lastActiveTracking = result
    end
    return result
end

function T.ReadActiveTracking()
    if C_Minimap and C_Minimap.GetNumTrackingTypes and C_Minimap.GetTrackingInfo then
        for index = 1, C_Minimap.GetNumTrackingTypes() or 0 do
            local first, _, third, _, _, sixth = C_Minimap.GetTrackingInfo(index)
            local name, active, spellID
            if type(first) == "table" then
                name, active, spellID = first.name, first.active, first.spellID
            else
                name, active, spellID = first, third, sixth
            end
            if HunterHunterForeverUI and HunterHunterForeverUI.IsSecret(active) then
                return T.lastActiveTracking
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
-- WoW Forever: talents use the modern trait system (C_ClassTalents / C_Traits).
-- Scans the active talent configuration for Improved Tracking; returns its rank, or nil
-- if the configuration cannot be read. The result is cached until talents change.
function T.ScanTraitsForImprovedTracking()
    if not (C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_Traits and C_Traits.GetConfigInfo
        and C_Traits.GetTreeNodes and C_Traits.GetNodeInfo and C_Traits.GetEntryInfo and C_Traits.GetDefinitionInfo) then
        return nil
    end
    local configID = C_ClassTalents.GetActiveConfigID()
    local configInfo = configID and C_Traits.GetConfigInfo(configID)
    if not configInfo or not configInfo.treeIDs then
        return nil
    end
    for _, treeID in ipairs(configInfo.treeIDs) do
        for _, nodeID in ipairs(C_Traits.GetTreeNodes(treeID) or {}) do
            local node = C_Traits.GetNodeInfo(configID, nodeID)
            local entryIDs = node and (node.activeEntry and { node.activeEntry.entryID } or node.entryIDs) or {}
            for _, entryID in ipairs(entryIDs) do
                local entry = C_Traits.GetEntryInfo(configID, entryID)
                local definition = entry and entry.definitionID and C_Traits.GetDefinitionInfo(entry.definitionID)
                local spellID = definition and (definition.spellID or definition.overriddenSpellID)
                local name = (spellID and T.GetSpellName(spellID)) or (definition and definition.overrideName)
                if name and T.IMPROVED_TRACKING_NAMES[name] then
                    T.improvedTrackingSpellID = spellID
                    return node.activeRank or node.currentRank or node.ranksPurchased or 0
                end
            end
        end
    end
    -- The node exists even with no point spent: not finding it means the tree is not loaded yet.
    return nil
end

function T.HasImprovedTracking()
    if not (GetNumTalentTabs and GetNumTalents and GetTalentInfo) then
        if T.improvedTrackingRank == nil then
            local ok, rank = pcall(T.ScanTraitsForImprovedTracking)
            T.improvedTrackingRank = ok and rank or nil
            T.talentSource = ok and "C_Traits" or ("C_Traits error: " .. tostring(rank))
        end
        if T.improvedTrackingRank == nil then
            return nil
        end
        return T.improvedTrackingRank > 0
    end
    T.talentSource = "GetTalentInfo"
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
-- Reads the target's creature type. In combat the value can be secret: fall back to the
-- value read for the same target before combat (refreshed on every target change).
function T.ReadTargetType()
    local _, creatureTypeID = UnitCreatureType("target")
    creatureTypeID = Plain(creatureTypeID)
    if creatureTypeID then
        T.targetType = creatureTypeID
    end
    return creatureTypeID or T.targetType
end

function T.GetWantedSpell(unit)
    local creatureTypeID
    if unit == "target" then
        creatureTypeID = T.ReadTargetType()
    else
        local _, typeID = UnitCreatureType(unit)
        creatureTypeID = Plain(typeID)
    end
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

-- WoW Forever: C_Minimap.SetTracking can switch hunter tracking from addon code, in combat too
-- (tested in game). When available, the key drives an insecure button that picks the tracking
-- for the current target at the moment of the key press. The secure button is the fallback.
function T.CanSwitchDirectly()
    return C_Minimap and C_Minimap.SetTracking and C_Minimap.GetNumTrackingTypes and C_Minimap.GetTrackingInfo and true or false
end

function T.SwitchToSpell(spellID)
    for index = 1, C_Minimap.GetNumTrackingTypes() or 0 do
        local first, _, _, _, _, sixth = C_Minimap.GetTrackingInfo(index)
        local trackingSpellID = type(first) == "table" and first.spellID or sixth
        if Plain(trackingSpellID) == spellID then
            C_Minimap.SetTracking(index, true)
            return true
        end
    end
    return false
end

T.switchButton = CreateFrame("Button", "HunterHunterTrackingSwitch", UIParent)
T.switchButton:RegisterForClicks("AnyDown", "AnyUp")
T.switchButton:SetScript("OnClick", function(_, _, down)
    -- Bindings send both the press and the release: act once, on the press.
    if down == false then return end
    local wanted = Plain(UnitExists("target")) and T.GetWantedSpell("target")
    if not wanted then
        T.lastSwitch = "no tracking for the target"
        return
    end
    local ok, switched = pcall(T.SwitchToSpell, wanted)
    T.lastSwitch = ok and (switched and ("switched to " .. wanted) or "tracking not found") or ("error: " .. tostring(switched))
end)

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
        local target = T.CanSwitchDirectly() and "HunterHunterTrackingSwitch" or "HunterHunterTrackingButton"
        SetOverrideBindingClick(T.button, true, key, target, "LeftButton")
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
-- Target state read on target change. In combat these values can be secret, so the last
-- readable value for the same target is used instead.
T.target = {}
function T.ReadTargetState()
    local state = T.target
    local exists = Plain(UnitExists("target"))
    if exists ~= nil then state.exists = exists end
    local attackable = Plain(UnitCanAttack("player", "target"))
    if attackable ~= nil then state.attackable = attackable end
    local guid = Plain(UnitGUID("target"))
    if guid ~= nil then state.guid = guid end
    return state
end

-- Records why the last check stopped, shown by /hhpistage.
local function Stop(reason)
    T.lastCheck = reason
end

function T.DoCheckAndWarn()
    if not (HunterHunterForeverDB and HunterHunterForeverDB.trackingWarning) then return Stop("option off") end
    if not T.inCombat then return Stop("not in combat") end
    if not T.IsHunter() then return Stop("not a hunter") end
    if T.HasImprovedTracking() ~= true then return Stop("no Improved Tracking") end
    local state = T.ReadTargetState()
    if not state.exists then return Stop("no target") end
    if not state.attackable then return Stop("target not attackable") end
    local wanted = T.GetWantedSpell("target")
    if not wanted then return Stop("no tracking for this creature type") end
    local active = T.GetActiveTrackingSpellID()
    if active == nil then return Stop("active tracking unreadable") end
    if active == wanted then return Stop("tracking already correct") end
    if state.guid and T.lastWarnedGUID == state.guid then return Stop("already warned for this target") end
    T.lastWarnedGUID = state.guid

    local text = T.localize("trackingWarning"):format(T.GetSpellName(wanted) or "?")
    local keyText = T.KeyText(HunterHunterForeverDB.trackingKey)
    if keyText then
        -- The key's spell can only be changed out of combat (protected action). If it was
        -- prepared for another creature type, say so instead of pointing to the key.
        local keySpell = Plain(T.button:GetAttribute("spell"))
        if not T.CanSwitchDirectly() and InCombatLockdown() and keySpell ~= T.GetSpellName(wanted) then
            text = text .. " (" .. T.localize("trackingKeyLocked") .. ")"
        else
            text = text .. " (" .. T.localize("trackingKeyHint"):format(keyText) .. ")"
        end
    end
    local shown = false
    if RaidNotice_AddMessage and RaidWarningFrame then
        shown = pcall(RaidNotice_AddMessage, RaidWarningFrame, text, ChatTypeInfo and ChatTypeInfo["RAID_WARNING"] or { r = 1, g = 0.3, b = 0.1 })
    end
    if not shown and UIErrorsFrame then
        UIErrorsFrame:AddMessage(text, 1, 0.3, 0.1)
    end
    pcall(PlaySound, (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959)
    Stop("warning shown")
end

function T.CheckAndWarn()
    local ok, err = pcall(T.DoCheckAndWarn)
    if not ok then
        T.lastCheck = "error: " .. tostring(err)
    end
end

T.events = CreateFrame("Frame")
for _, event in ipairs({ "PLAYER_LOGIN", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_TARGET_CHANGED",
    "TRAIT_CONFIG_UPDATED", "PLAYER_TALENT_UPDATE", "ACTIVE_PLAYER_SPECIALIZATION_CHANGED", "CHARACTER_POINTS_CHANGED" }) do
    pcall(T.events.RegisterEvent, T.events, event)
end
T.events:SetScript("OnEvent", function(_, event)
    if event == "TRAIT_CONFIG_UPDATED" or event == "PLAYER_TALENT_UPDATE"
        or event == "ACTIVE_PLAYER_SPECIALIZATION_CHANGED" or event == "CHARACTER_POINTS_CHANGED" then
        T.improvedTrackingRank = nil
        return
    end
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
        T.targetType = nil
        T.target = {}
        T.ReadTargetType()
        T.ReadTargetState()
        T.PrepareButton()
        T.CheckAndWarn()
    end
end)

local function Describe(value)
    if HunterHunterForeverUI and HunterHunterForeverUI.IsSecret(value) then
        return "secret"
    end
    return tostring(value)
end

SLASH_HUNTERHUNTERTRACKING1 = "/hhpistage"
SLASH_HUNTERHUNTERTRACKING2 = "/hhtracking"
SlashCmdList.HUNTERHUNTERTRACKING = function()
    local _, typeID = UnitCreatureType("target")
    local wanted = T.GetWantedSpell("target")
    local active = T.GetActiveTrackingSpellID()
    print("|cffffd200HunterHunter - pistage|r")
    print("option:", Describe(HunterHunterForeverDB and HunterHunterForeverDB.trackingWarning),
        "talent:", Describe(T.HasImprovedTracking()), "rang:", Describe(T.improvedTrackingRank),
        "source:", Describe(T.talentSource), "sort:", Describe(T.improvedTrackingSpellID),
        "combat:", Describe(T.inCombat), "InCombatLockdown:", Describe(InCombatLockdown()))
    print("cible:", Describe(UnitExists("target")), "attaquable:", Describe(UnitCanAttack("player", "target")),
        "type:", Describe(typeID), "type retenu:", Describe(T.targetType))
    print("pistage voulu:", Describe(wanted), wanted and (T.GetSpellName(wanted) or "?") or "",
        "connu:", Describe(wanted and T.IsKnown(wanted)))
    print("pistage actif:", Describe(active),
        "API:", (C_Minimap and C_Minimap.GetTrackingInfo) and "C_Minimap" or (GetTrackingTexture and "GetTrackingTexture") or "aucune")
    print("dernière vérification:", Describe(T.lastCheck))
    print("touche:", Describe(HunterHunterForeverDB and HunterHunterForeverDB.trackingKey),
        "mode:", T.CanSwitchDirectly() and "SetTracking" or "sort sécurisé",
        "dernier appui:", Describe(T.lastSwitch))
end
