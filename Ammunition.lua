HunterHunterAmmunition = {}

local function GetItemInfoCompat(item)
    if C_Item and C_Item.GetItemInfo then return C_Item.GetItemInfo(item) end
    if _G.GetItemInfo then return _G.GetItemInfo(item) end
end

function HunterHunterAmmunition.GetExpectedAmmoItemLevel(playerLevel)
    if playerLevel >= 65 then return 118 end
    if playerLevel >= 55 then return 80 end
    if playerLevel >= 40 then return 45 end
    if playerLevel >= 25 then return 30 end
    if playerLevel >= 10 then return 15 end
    return 5
end

function HunterHunterAmmunition.IsLowLevel(ammoItemLevel, playerLevel)
    return ammoItemLevel and ammoItemLevel < HunterHunterAmmunition.GetExpectedAmmoItemLevel(playerLevel)
end

function HunterHunterAmmunition.ShouldMarkStack(itemFamily, itemLevel, equippedFamily, equippedItemLevel)
    return (itemFamily == 1 or itemFamily == 2)
        and itemFamily == equippedFamily and itemLevel and equippedItemLevel and itemLevel < equippedItemLevel
end

function HunterHunterAmmunition.GetAmmoFamily(itemID)
    if not itemID then return nil end
    local _, _, _, _, _, _, _, _, _, _, _, classID, subclassID = GetItemInfoCompat(itemID)
    if classID ~= 6 then return nil end
    if subclassID == 2 then return 1 end
    if subclassID == 3 then return 2 end
end

function HunterHunterAmmunition.GetItemLevel(itemID)
    return itemID and select(4, GetItemInfoCompat(itemID)) or nil
end

function HunterHunterAmmunition.ForEachButton(buttons, callback)
    for _, button in pairs(buttons or {}) do
        if type(button) == "table" then callback(button) end
    end
end

local function CreatePulse(texture)
    local pulse = texture:CreateAnimationGroup()
    local beatOut = pulse:CreateAnimation("Alpha")
    beatOut:SetFromAlpha(1); beatOut:SetToAlpha(0.3); beatOut:SetDuration(0.14); beatOut:SetOrder(1)
    local beatIn = pulse:CreateAnimation("Alpha")
    beatIn:SetFromAlpha(0.3); beatIn:SetToAlpha(1); beatIn:SetDuration(0.14); beatIn:SetOrder(2)
    local rest = pulse:CreateAnimation("Alpha")
    rest:SetFromAlpha(1); rest:SetToAlpha(0.45); rest:SetDuration(0.72); rest:SetOrder(3)
    pulse:SetLooping("REPEAT")
    return pulse
end

local function SetPulseShown(texture, pulse, shown)
    texture:SetShown(shown)
    if shown then
        if not pulse:IsPlaying() then pulse:Play() end
    else
        pulse:Stop()
        texture:SetAlpha(1)
    end
end

function HunterHunterAmmunition.Initialize(getSettings, getWarningText, getStackText)
    local displays = {}
    local markedButtons = {}
    local viewedAmmo = {}
    local bagButtons = { CharacterBag0Slot, CharacterBag1Slot, CharacterBag2Slot, CharacterBag3Slot }

    for bagID, button in ipairs(bagButtons) do
        local text = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        text:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -2, 3)
        text:SetTextColor(1, 1, 1)
        text:SetShadowColor(0, 0, 0, 1)
        text:SetShadowOffset(1, -1)
        text:Hide()
        local warningGlow = button:CreateTexture(nil, "OVERLAY")
        warningGlow:SetPoint("CENTER")
        warningGlow:SetSize(44, 44)
        warningGlow:SetTexture("Interface\\AddOns\\HunterHunterForever\\Media\\OnboardingRing")
        warningGlow:SetBlendMode("ADD")
        warningGlow:SetVertexColor(1, 0.82, 0)
        warningGlow:Hide()
        local pulse = CreatePulse(warningGlow)
        local display = {
            bagID = bagID,
            buttonCount = _G[button:GetName() .. "Count"] or button.Count,
            icon = _G[button:GetName() .. "IconTexture"] or button.icon,
            pulse = pulse,
            text = text,
            warningGlow = warningGlow,
        }
        button:HookScript("OnEnter", function(self)
            if not display.lowLevelAmmo or not GameTooltip:IsOwned(self) then return end
            local title, message = getWarningText()
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(title, 1, 0.82, 0)
            GameTooltip:AddLine(message, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        table.insert(displays, display)
    end

    local function GetButtonLocation(button)
        local parent = button:GetParent()
        return button.GetBagID and button:GetBagID() or parent and parent:GetID(), button:GetID()
    end

    local function EnsureStackGlow(button)
        if button.HunterHunterAmmoGlow then return end
        local glow = button:CreateTexture(nil, "OVERLAY")
        glow:SetPoint("CENTER")
        glow:SetSize(44, 44)
        glow:SetTexture("Interface\\AddOns\\HunterHunterForever\\Media\\OnboardingRing")
        glow:SetBlendMode("ADD")
        glow:SetVertexColor(1, 0.82, 0)
        glow:Hide()
        button.HunterHunterAmmoGlow = glow
        button.HunterHunterAmmoPulse = CreatePulse(glow)
        button:HookScript("OnEnter", function(self)
            local location = markedButtons[self]
            if not location then return end
            viewedAmmo[location.itemID] = true
            SetPulseShown(self.HunterHunterAmmoGlow, self.HunterHunterAmmoPulse, true)
            self.HunterHunterAmmoPulse:Stop()
            self.HunterHunterAmmoGlow:SetAlpha(1)
            C_Timer.After(0, function()
                if not self:IsMouseOver() or not GameTooltip:IsShown() then return end
                local title, instruction, attribution = getStackText()
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine(title, 1, 0.82, 0)
                GameTooltip:AddLine(instruction, 0.65, 0.82, 1, true)
                GameTooltip:AddLine(attribution, 0.45, 0.65, 0.75)
                GameTooltip:Show()
            end)
        end)
    end

    local function UpdateContainerButtons(ammoFamily, ammoItemLevel, enabled)
        wipe(markedButtons)
        local function UpdateButton(button, bagID, slot, itemInfo)
            EnsureStackGlow(button)
            local itemFamily = itemInfo and HunterHunterAmmunition.GetAmmoFamily(itemInfo.itemID)
            local itemLevel = itemInfo and HunterHunterAmmunition.GetItemLevel(itemInfo.itemID)
            local marked = enabled and HunterHunterAmmunition.ShouldMarkStack(
                itemFamily, itemLevel, ammoFamily, ammoItemLevel)
            markedButtons[button] = marked and { bagID = bagID, slot = slot, itemID = itemInfo.itemID } or nil
            SetPulseShown(button.HunterHunterAmmoGlow, button.HunterHunterAmmoPulse, marked)
            if marked and viewedAmmo[itemInfo.itemID] then
                button.HunterHunterAmmoPulse:Stop()
                button.HunterHunterAmmoGlow:SetAlpha(1)
            end
        end

        for frameIndex = 1, (NUM_CONTAINER_FRAMES or 13) do
            local container = _G["ContainerFrame" .. frameIndex]
            if container then
                for buttonIndex = 1, (container.size or 36) do
                    local button = _G[container:GetName() .. "Item" .. buttonIndex]
                    if button then
                        local bagID, slot = GetButtonLocation(button)
                        local itemInfo = bagID and C_Container.GetContainerItemInfo(bagID, slot)
                        UpdateButton(button, bagID, slot, itemInfo)
                    end
                end
            end
        end

        local bagnonItems = Bagnon and Bagnon.ContainerItem and Bagnon.ContainerItem.__frames
        HunterHunterAmmunition.ForEachButton(bagnonItems, function(button)
            if button.IsShown and button:IsShown() and button.bag and button.info then
                UpdateButton(button, button.bag, button:GetID(), button.info)
            elseif button.HunterHunterAmmoGlow then
                markedButtons[button] = nil
                SetPulseShown(button.HunterHunterAmmoGlow, button.HunterHunterAmmoPulse, false)
            end
        end)
    end

    local function Update()
        local ammoSlot = GetInventorySlotInfo("AmmoSlot")
        local ammoID = ammoSlot and GetInventoryItemID("player", ammoSlot)
        local ammoFamily = HunterHunterAmmunition.GetAmmoFamily(ammoID)
        local ammoItemLevel = HunterHunterAmmunition.GetItemLevel(ammoID)
        local playerLevel = UnitLevel("player") or 1
        local _, _, _, qualityWarningEnabled = getSettings()
        local lowLevelAmmo = qualityWarningEnabled and HunterHunterAmmunition.IsLowLevel(ammoItemLevel, playerLevel)
        UpdateContainerButtons(ammoFamily, ammoItemLevel, qualityWarningEnabled)
        for _, display in ipairs(displays) do
            local bagID = display.bagID
            local _, bagFamily = C_Container.GetContainerNumFreeSlots(bagID)

            if bagFamily == 1 or bagFamily == 2 then
                local count = 0
                for slot = 1, C_Container.GetContainerNumSlots(bagID) do
                    local itemInfo = C_Container.GetContainerItemInfo(bagID, slot)
                    if itemInfo and bit.band(HunterHunterAmmunition.GetAmmoFamily(itemInfo.itemID) or 0, bagFamily) ~= 0 then
                        count = count + itemInfo.stackCount
                    end
                end
                display.buttonCount:SetAlpha(0)
                display.text:SetText(count)
                local enabled, yellowThreshold, redThreshold = getSettings()
                if not enabled then
                    display.text:SetTextColor(1, 1, 1)
                    display.icon:SetVertexColor(1, 1, 1)
                elseif count < redThreshold then
                    display.text:SetTextColor(1, 0.15, 0.10)
                    display.icon:SetVertexColor(1, 0.25, 0.20)
                elseif count < yellowThreshold then
                    display.text:SetTextColor(1, 0.82, 0)
                    display.icon:SetVertexColor(1, 0.75, 0.20)
                else
                    display.text:SetTextColor(1, 1, 1)
                    display.icon:SetVertexColor(1, 1, 1)
                end
                display.lowLevelAmmo = lowLevelAmmo and bit.band(ammoFamily or 0, bagFamily) ~= 0
                SetPulseShown(display.warningGlow, display.pulse, display.lowLevelAmmo)
                display.text:Show()
            else
                display.buttonCount:SetAlpha(1)
                display.icon:SetVertexColor(1, 1, 1)
                display.lowLevelAmmo = false
                display.pulse:Stop()
                display.warningGlow:SetAlpha(1)
                display.warningGlow:Hide()
                display.text:Hide()
            end
        end
    end

    -- WoW Forever : ContainerFrame_Update n'existe plus sur les clients modernes.
    if type(ContainerFrame_Update) == "function" then
        hooksecurefunc("ContainerFrame_Update", Update)
    else
        local containerFrames = {}
        if ContainerFrameCombinedBags then table.insert(containerFrames, ContainerFrameCombinedBags) end
        for frameIndex = 1, (NUM_CONTAINER_FRAMES or 13) do
            local container = _G["ContainerFrame" .. frameIndex]
            if container then table.insert(containerFrames, container) end
        end
        for _, container in ipairs(containerFrames) do
            do
                if type(container.UpdateItems) == "function" then
                    hooksecurefunc(container, "UpdateItems", Update)
                end
                container:HookScript("OnShow", Update)
            end
        end
    end
    local bagnonHooked
    local function HookBagnon()
        if bagnonHooked or not Bagnon or not Bagnon.ContainerItem then return end
        hooksecurefunc(Bagnon.ContainerItem, "Update", Update)
        bagnonHooked = true
        Update()
    end
    HookBagnon()

    local events = CreateFrame("Frame")
    events:RegisterEvent("ADDON_LOADED")
    events:RegisterEvent("PLAYER_ENTERING_WORLD")
    events:RegisterEvent("BAG_UPDATE_DELAYED")
    events:RegisterEvent("UNIT_INVENTORY_CHANGED")
    events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
    events:RegisterEvent("PLAYER_LEVEL_UP")
    events:SetScript("OnEvent", function(_, event, unit)
        if event == "ADDON_LOADED" then HookBagnon() end
        if event ~= "UNIT_INVENTORY_CHANGED" or unit == "player" then Update() end
    end)

    return Update
end
