HunterHunterAbilityLibrary = {}

local ABILITIES = {
    "Bite", "Charge", "Claw", "Cower", "Dash", "Demoralizing Screech", "Dismember", "Dive",
    "Dust Cloud", "Furious Howl", "Lava Breath", "Lightning Breath", "Mine!", "Pinch", "Prowl", "Savage Rend",
    "Scorpid Poison", "Shell Shield", "Swipe", "Tendon Rip", "Thunderstomp", "Trickster's Dance", "Web",
}

local KNOWN_GAPS = {}
for key, definition in pairs(HunterHunterAbilityLibraryRanks or {}) do
    if definition.noKnownSource then KNOWN_GAPS[key] = true end
end
local ROW_HEIGHT = 25
local VISIBLE_ROWS = 6

local CONTINENT_ZONES = {
    ["Eastern Kingdoms"] = {
        "Alterac Mountains", "Arathi Highlands", "Badlands", "Blackrock Depths (Dungeon)", "Blackrock Spire (Dungeon)",
        "Blasted Lands", "Burning Steppes", "Dun Morogh", "Duskwood", "Eastern Plaguelands", "Elwynn Forest",
        "Hillsbrad Foothills", "Loch Modan", "Redridge Mountains", "Ruins of Lordaeron (Dungeon)",
        "Scarlet Monastery (Dungeon)", "Searing Gorge", "Silverpine Forest", "Stormwind City", "Stranglethorn Vale",
        "Swamp of Sorrows", "The Hinterlands", "The Temple of Atal'Hakkar (Dungeon)", "Tirisfal Glades",
        "Uldaman (Dungeon)", "Western Plaguelands", "Westfall", "Wetlands", "Zul'Gurub (Raid)",
    },
    Kalimdor = {
        "Ashenvale", "Azshara", "Blackfathom Deeps (Dungeon)", "Darkshore",
        "Desolace", "Durotar", "Dustwallow Marsh", "Felwood", "Feralas", "Maraudon (Dungeon)", "Mulgore",
        "Razorfen Kraul (Dungeon)", "Silithus", "Stonetalon Mountains", "Tanaris", "Teldrassil", "The Barrens",
        "Thousand Needles", "Un'Goro Crater", "Wailing Caverns (Dungeon)", "Winterspring", "Zul'Farrak (Dungeon)",
        "Zephras Isle", "Excavation Site: Wetlands (Dungeon)",
    },
}

local ZONE_CONTINENTS = {}
for continent, zones in pairs(CONTINENT_ZONES) do
    for _, zone in ipairs(zones) do ZONE_CONTINENTS[zone] = continent end
end

function HunterHunterAbilityLibrary.ResolveContinent(zone)
    return ZONE_CONTINENTS[zone]
end

function HunterHunterAbilityLibrary.BuildHierarchy(sources)
    local hierarchy = {}
    for _, source in ipairs(sources or {}) do
        for zone in source.zone:gmatch("[^;]+") do
            zone = zone:match("^%s*(.-)%s*$")
            local continent = ZONE_CONTINENTS[zone]
            if continent then
                hierarchy[continent] = hierarchy[continent] or {}
                hierarchy[continent][zone] = hierarchy[continent][zone] or {}
                table.insert(hierarchy[continent][zone], source)
            end
        end
    end
    return hierarchy
end

local function BuildIndex(sources, beasts)
    local index = {}
    for _, ability in ipairs(ABILITIES) do index[ability] = {} end
    for _, source in ipairs(sources or {}) do
        local ranks = index[source.ability]
        if ranks then
            ranks[source.rank] = ranks[source.rank] or {}
            local record = beasts and beasts[source.npcID]
            table.insert(ranks[source.rank], {
                ability = source.ability,
                rank = source.rank,
                npcID = source.npcID,
                name = record and record.name or source.name,
                en = record and record.en or source.name,
                family = record and record.family or source.family,
                level = source.level,
                zone = source.zone,
                rare = record and record.rare or false,
                elite = record and record.elite or false,
            })
        end
    end
    return index
end

HunterHunterAbilityLibrary.BuildIndex = BuildIndex

function HunterHunterAbilityLibrary.Create(parent, dependencies)
    local library = {
        dependencies = dependencies,
        index = BuildIndex(dependencies.sources, dependencies.beasts),
        selectedAbility = ABILITIES[1],
        selectedRank = 1,
        selectedContinent = nil,
        selectedZone = nil,
        hierarchy = {},
        abilityButtons = {}, rankButtons = {}, rows = {}, sources = {},
    }

    local title = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 18, -16)
    library.title = title

    local hint = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -5)
    hint:SetWidth(390)
    hint:SetJustifyH("LEFT")
    library.hint = hint

    for index, ability in ipairs(ABILITIES) do
        local buttonAbility = ability
        local button = CreateFrame("Button", nil, parent)
        button:SetSize(29, 29)
        button:SetPoint("TOPLEFT", 18 + (((index - 1) % 11) * 35), -61 - (math.floor((index - 1) / 11) * 38))
        button.icon = button:CreateTexture(nil, "ARTWORK")
        button.icon:SetAllPoints()
        button.icon:SetTexture(dependencies.icons[buttonAbility])
        button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        button.selectedBorder = button:CreateTexture(nil, "OVERLAY")
        button.selectedBorder:SetPoint("CENTER")
        button.selectedBorder:SetSize(58, 58)
        button.selectedBorder:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        button.selectedBorder:SetBlendMode("ADD")
        button.selectedBorder:SetVertexColor(1, 0.75, 0.15)
        button.selectedBorder:SetAlpha(0.65)
        button.selectedBorder:Hide()
        button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        button:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(dependencies.displayAbilityName(buttonAbility))
            GameTooltip:Show()
        end)
        button:SetScript("OnLeave", GameTooltip_Hide)
        button:SetScript("OnClick", function()
            HunterHunterForeverDB = HunterHunterForeverDB or {}
            HunterHunterForeverDB.abilityLibraryViewed = true
            library.selectedAbility = buttonAbility
            library.selectedRank = 1
            library.selectedContinent = nil
            library.selectedZone = nil
            library:Refresh()
        end)
        library.abilityButtons[index] = { button = button, ability = buttonAbility }
    end

    local firstPulse = CreateFrame("Frame", nil, library.abilityButtons[1].button)
    firstPulse:SetSize(43, 43)
    firstPulse:SetPoint("CENTER")
    firstPulse:SetFrameLevel(library.abilityButtons[1].button:GetFrameLevel() + 5)
    firstPulse:EnableMouse(false)
    local firstPulseTexture = firstPulse:CreateTexture(nil, "OVERLAY")
    firstPulseTexture:SetAllPoints()
    firstPulseTexture:SetTexture("Interface\\AddOns\\HunterHunterForever\\Media\\OnboardingRing")
    firstPulseTexture:SetBlendMode("ADD")
    local firstPulseAnimation = firstPulse:CreateAnimationGroup()
    local firstFadeOut = firstPulseAnimation:CreateAnimation("Alpha")
    firstFadeOut:SetFromAlpha(1); firstFadeOut:SetToAlpha(0.25); firstFadeOut:SetDuration(0.8); firstFadeOut:SetOrder(1)
    local firstFadeIn = firstPulseAnimation:CreateAnimation("Alpha")
    firstFadeIn:SetFromAlpha(0.25); firstFadeIn:SetToAlpha(1); firstFadeIn:SetDuration(0.8); firstFadeIn:SetOrder(2)
    firstPulseAnimation:SetLooping("REPEAT")
    firstPulse.animation = firstPulseAnimation
    library.firstPulse = firstPulse

    local selectedName = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    selectedName:SetPoint("TOPLEFT", 18, -141)
    selectedName:SetWidth(390)
    selectedName:SetJustifyH("LEFT")
    library.selectedName = selectedName

    local ranksTitle = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    ranksTitle:SetPoint("TOPLEFT", 18, -164)
    library.ranksTitle = ranksTitle

    for rank = 1, 9 do
        local buttonRank = rank
        local button = CreateFrame("Button", nil, parent)
        button:SetSize(34, 34)
        button:SetPoint("TOPLEFT", 18 + ((rank - 1) * 40), -181)
        button.icon = button:CreateTexture(nil, "ARTWORK")
        button.icon:SetAllPoints()
        button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        button.rankText = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        button.rankText:SetPoint("BOTTOMRIGHT", 1, -1)
        button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        button:SetScript("OnClick", function()
            library.selectedRank = buttonRank
            library.selectedContinent = nil
            library.selectedZone = nil
            library:Refresh()
        end)
        library.rankButtons[buttonRank] = button
    end

    local scroll
    local backButton = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    backButton:SetSize(58, 22)
    backButton:SetPoint("TOPLEFT", 18, -224)
    backButton:SetScript("OnClick", function()
        if library.selectedZone then
            library.selectedZone = nil
        elseif library.selectedContinent then
            library.selectedContinent = nil
        end
        scroll:SetVerticalScroll(0)
        library:RefreshRows()
    end)
    library.backButton = backButton

    local sourcesTitle = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    sourcesTitle:SetPoint("LEFT", backButton, "RIGHT", 8, 0)
    sourcesTitle:SetWidth(315)
    sourcesTitle:SetJustifyH("LEFT")
    library.sourcesTitle = sourcesTitle

    scroll = CreateFrame("ScrollFrame", nil, parent, "FauxScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 14, -252)
    scroll:SetPoint("BOTTOMRIGHT", -30, 14)
    library.scroll = scroll

    function library:RefreshRows()
        self.rowsData = {}
        if self.noSource then
            table.insert(self.rowsData, { kind = "message", text = dependencies.localize("noWildTrainingSource") })
        elseif not self.selectedContinent then
            for _, continent in ipairs({ "Eastern Kingdoms", "Kalimdor" }) do
                if self.hierarchy[continent] then
                    table.insert(self.rowsData, { kind = "continent", continent = continent })
                end
            end
        elseif not self.selectedZone then
            for zone in pairs(self.hierarchy[self.selectedContinent] or {}) do
                table.insert(self.rowsData, { kind = "zone", zone = zone })
            end
            table.sort(self.rowsData, function(left, right)
                return dependencies.translateZoneList(left.zone) < dependencies.translateZoneList(right.zone)
            end)
        else
            for _, source in ipairs((self.hierarchy[self.selectedContinent] or {})[self.selectedZone] or {}) do
                table.insert(self.rowsData, { kind = "beast", source = source })
            end
            table.sort(self.rowsData, function(left, right)
                if left.source.level[1] ~= right.source.level[1] then return left.source.level[1] < right.source.level[1] end
                local leftName = dependencies.getLanguage() == "enUS" and left.source.en or left.source.name
                local rightName = dependencies.getLanguage() == "enUS" and right.source.en or right.source.name
                if leftName ~= rightName then return leftName < rightName end
                return left.source.npcID < right.source.npcID
            end)
        end

        local continentKeys = { ["Eastern Kingdoms"] = "continentEasternKingdoms", Kalimdor = "continentKalimdor" }
        self.backButton:SetText(dependencies.localize("back"))
        self.backButton:SetShown(self.selectedContinent ~= nil)
        if self.noSource then
            self.sourcesTitle:SetText(dependencies.localize("beastSources"))
        elseif self.selectedZone then
            self.sourcesTitle:SetText(dependencies.localize(continentKeys[self.selectedContinent]) .. " > "
                .. dependencies.translateZoneList(self.selectedZone) .. " > " .. dependencies.localize("beasts"))
        elseif self.selectedContinent then
            self.sourcesTitle:SetText(dependencies.localize(continentKeys[self.selectedContinent]) .. " > " .. dependencies.localize("zones"))
        else
            self.sourcesTitle:SetText(dependencies.localize("continents"))
        end

        FauxScrollFrame_Update(scroll, #self.rowsData, VISIBLE_ROWS, ROW_HEIGHT)
        local offset = FauxScrollFrame_GetOffset(scroll)
        for rowIndex, row in ipairs(self.rows) do
            local data = self.rowsData[offset + rowIndex]
            if data and data.kind == "beast" then
                local source = data.source
                local levelText = source.level[1] == source.level[2] and tostring(source.level[1])
                    or source.level[1] .. "-" .. source.level[2]
                local name = dependencies.getLanguage() == "enUS" and source.en or source.name
                row.text:SetText(name .. "  |cffaaaaaa" .. dependencies.localize("level") .. " " .. levelText
                    .. " · " .. dependencies.displayFamilyName(source.family) .. "|r")
                row.source = source
                row.data = data
                row:Show()
            elseif data and data.kind == "continent" then
                local key = data.continent == "Eastern Kingdoms" and "continentEasternKingdoms"
                    or "continentKalimdor"
                row.text:SetText("|cffffd100> " .. dependencies.localize(key) .. "|r")
                row.source = nil
                row.data = data
                row:Show()
            elseif data and data.kind == "zone" then
                row.text:SetText("|cffffd100> " .. dependencies.translateZoneList(data.zone) .. "|r")
                row.source = nil
                row.data = data
                row:Show()
            elseif data and data.kind == "message" then
                row.text:SetText("|cffff6666" .. data.text .. "|r")
                row.source = nil
                row.data = data
                row:Show()
            else
                row.source = nil
                row.data = nil
                row:Hide()
            end
        end
    end
    scroll:SetScript("OnVerticalScroll", function(self, offset)
        FauxScrollFrame_OnVerticalScroll(self, offset, ROW_HEIGHT, function() library:RefreshRows() end)
    end)

    for rowIndex = 1, VISIBLE_ROWS do
        local row = CreateFrame("Button", nil, parent)
        row:SetSize(374, ROW_HEIGHT - 1)
        row:SetPoint("TOPLEFT", 18, -254 - ((rowIndex - 1) * ROW_HEIGHT))
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.text:SetPoint("LEFT", 4, 0)
        row.text:SetWidth(365)
        row.text:SetHeight(ROW_HEIGHT - 2)
        row.text:SetJustifyH("LEFT")
        row:SetScript("OnClick", function(self)
            if self.data and self.data.kind == "continent" then
                library.selectedContinent = self.data.continent
                scroll:SetVerticalScroll(0)
                library:RefreshRows()
            elseif self.data and self.data.kind == "zone" then
                library.selectedZone = self.data.zone
                scroll:SetVerticalScroll(0)
                library:RefreshRows()
            elseif self.source and library.onBeastClick then
                library.onBeastClick(self.source.npcID, self.source, self.source.ability, self.source.rank,
                    library.selectedContinent, library.selectedZone)
            end
        end)
        row:SetScript("OnEnter", function(self)
            if not self.source then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetText(dependencies.getLanguage() == "enUS" and self.source.en or self.source.name)
            local levelText = self.source.level[1] == self.source.level[2] and tostring(self.source.level[1])
                or self.source.level[1] .. "-" .. self.source.level[2]
            GameTooltip:AddLine(dependencies.localize("rank") .. " " .. self.source.rank
                .. " · " .. dependencies.localize("level") .. " " .. levelText, 1, 1, 1)
            GameTooltip:AddLine(dependencies.displayFamilyName(self.source.family)
                .. " · " .. dependencies.translateZoneList(self.source.zone), 0.8, 0.8, 0.8, true)
            GameTooltip:AddLine(dependencies.localize("beastDetailsComingSoon"), 0.7, 0.8, 1, true)
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", GameTooltip_Hide)
        library.rows[rowIndex] = row
    end

    function library:SetBeastClickHandler(handler) self.onBeastClick = handler end

    function library:SelectAbility(ability)
        if not self.index[ability] then return false end
        self.selectedAbility = ability
        self.selectedRank = 1
        self.selectedContinent = nil
        self.selectedZone = nil
        self:Refresh()
        return true
    end

    function library:Refresh()
        local maxRank = dependencies.maxRanks[self.selectedAbility] or 1
        self.selectedName:SetText(dependencies.displayAbilityName(self.selectedAbility))
        self.ranksTitle:SetText(dependencies.localize("availableRanks"))
        for rank, button in ipairs(self.rankButtons) do
            button:SetShown(rank <= maxRank)
            button.icon:SetTexture(dependencies.icons[self.selectedAbility])
            button.icon:SetDesaturated(self.selectedRank ~= rank)
            button.icon:SetAlpha(self.selectedRank == rank and 1 or 0.55)
            button.rankText:SetText(rank .. "/" .. maxRank)
        end
        for _, entry in ipairs(self.abilityButtons) do
            entry.button.icon:SetAlpha(entry.ability == self.selectedAbility and 1 or 0.65)
            entry.button.selectedBorder:SetShown(entry.ability == self.selectedAbility)
        end

        self.sources = {}
        local ranks = self.index[self.selectedAbility] or {}
        for rank = 1, maxRank do
            if self.selectedRank == rank then
                for _, source in ipairs(ranks[rank] or {}) do table.insert(self.sources, source) end
            end
        end
        table.sort(self.sources, function(left, right)
            if left.rank ~= right.rank then return left.rank < right.rank end
            if left.level[1] ~= right.level[1] then return left.level[1] < right.level[1] end
            local leftName = dependencies.getLanguage() == "enUS" and left.en or left.name
            local rightName = dependencies.getLanguage() == "enUS" and right.en or right.name
            if leftName ~= rightName then return leftName < rightName end
            return left.npcID < right.npcID
        end)
        self.hierarchy = HunterHunterAbilityLibrary.BuildHierarchy(self.sources)
        self.selectedContinent = nil
        self.selectedZone = nil
        local gap = KNOWN_GAPS[self.selectedAbility .. ":" .. self.selectedRank]
        self.noSource = gap or #self.sources == 0
        local showPulse = (not HunterHunterForeverDB or HunterHunterForeverDB.onboardingPulse ~= false) and not (HunterHunterForeverDB and HunterHunterForeverDB.abilityLibraryViewed)
        self.firstPulse:SetShown(showPulse)
        if showPulse then
            if not self.firstPulse.animation:IsPlaying() then self.firstPulse.animation:Play() end
        else
            self.firstPulse.animation:Stop()
            self.firstPulse:SetAlpha(1)
        end
        scroll:SetVerticalScroll(0)
        self:RefreshRows()
    end

    function library:RefreshLocale()
        self.title:SetText(dependencies.localize("abilityLibraryTitle"))
        self.hint:SetText(dependencies.localize("abilityLibraryHint"))
        self:Refresh()
    end

    parent:SetScript("OnShow", function() library:RefreshLocale() end)
    library:RefreshLocale()
    return library
end
