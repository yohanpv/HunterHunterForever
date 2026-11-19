local _, playerClass = UnitClass("player")
if playerClass ~= "HUNTER" then return end

HunterHunterBroker = HunterHunterBroker or {
    type = "launcher",
    label = "HunterHunter",
    icon = "Interface\\AddOns\\HunterHunterForever\\Media\\HunterHunterLogo",
}

local function RegisterBroker()
    if HunterHunterBroker.registered or not LibStub then return end
    local broker = LibStub:GetLibrary("LibDataBroker-1.1", true)
    if not broker then return end

    HunterHunterBroker = broker:GetDataObjectByName("HunterHunter")
        or broker:NewDataObject("HunterHunter", HunterHunterBroker)
    HunterHunterBroker.registered = true
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", RegisterBroker)
RegisterBroker()
