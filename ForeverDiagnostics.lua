HunterHunterForeverDiagnostics = HunterHunterForeverDiagnostics or { errors = {} }

local previousErrorHandler = geterrorhandler and geterrorhandler()
if seterrorhandler and previousErrorHandler then
    seterrorhandler(function(message)
        local text = tostring(message or "")
        if text:find("HunterHunter", 1, true) then
            table.insert(HunterHunterForeverDiagnostics.errors, text)
            if HunterHunterForeverDB then
                HunterHunterForeverDB.diagnosticErrors = HunterHunterForeverDB.diagnosticErrors or {}
                table.insert(HunterHunterForeverDB.diagnosticErrors, text)
            end
        end
        return previousErrorHandler(message)
    end)
end

local function Bool(value) return value and "yes" or "no" end
local function PrintReport()
    local version, build, date, interfaceVersion = GetBuildInfo()
    local _, class = UnitClass("player")
    local creatureType, creatureTypeID = UnitCreatureType("target")
    local lines = {
        "HunterHunter Forever diagnostic",
        "client=" .. tostring(version) .. " build=" .. tostring(build) .. " interface=" .. tostring(interfaceVersion),
        "class=" .. tostring(class) .. " targetType=" .. tostring(creatureType) .. " targetTypeID=" .. tostring(creatureTypeID),
        "PetFrame=" .. Bool(PetFrame) .. " TargetFrame=" .. Bool(TargetFrame) .. " WorldMapFrame=" .. Bool(WorldMapFrame),
        "settings=" .. Bool(_G.HunterHunterForeverSettings) .. " petInfo=" .. Bool(_G.HunterHunterForeverPetInfo)
            .. " targetInfo=" .. Bool(_G.HunterHunterForeverTargetInfo),
        "QuestieDB=" .. Bool(LibQuestieDB) .. " errors=" .. tostring(#HunterHunterForeverDiagnostics.errors),
    }
    for _, line in ipairs(lines) do print("|cffffd100[HHF]|r " .. line) end
    for index, message in ipairs(HunterHunterForeverDiagnostics.errors) do
        print("|cffff5555[HHF error " .. index .. "]|r " .. message)
    end
end

SLASH_HUNTERHUNTERFOREVERDIAG1 = "/hhfdiag"
SlashCmdList.HUNTERHUNTERFOREVERDIAG = PrintReport
