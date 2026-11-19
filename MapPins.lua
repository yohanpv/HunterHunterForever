HunterHunterMapPins = {}

HunterHunterMapPinMixin = CreateFromMixins(MapCanvasPinMixin)

function HunterHunterMapPinMixin:OnLoad()
    self:UseFrameLevelType("PIN_FRAME_LEVEL_AREA_POI")
    self:SetScalingLimits(1, 1, 1)
end

function HunterHunterMapPinMixin:OnAcquired(provider, point)
    self:SetDataProvider(provider)
    self.point = point
    if point.isInstanceEntrance then
        self:UseFrameLevelType("PIN_FRAME_LEVEL_VIGNETTE", 1000)
    else
        self:UseFrameLevelType("PIN_FRAME_LEVEL_AREA_POI")
    end
    self:SetSize(point.isInstanceEntrance and 24 or 10, point.isInstanceEntrance and 24 or 10)
    self.Border:SetSize(point.isInstanceEntrance and 30 or 12, point.isInstanceEntrance and 30 or 12)
    self:SetPosition(point.x, point.y)
end

function HunterHunterMapPinMixin:OnReleased()
    if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    self.point = nil
    self:SetDataProvider(nil)
end

function HunterHunterMapPinMixin:OnMouseEnter()
    if not self.point then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(self.point.name)
    GameTooltip:AddLine(string.format("%.1f, %.1f", self.point.x * 100, self.point.y * 100), 1, 0.82, 0)
    GameTooltip:Show()
end

function HunterHunterMapPinMixin:OnMouseLeave()
    GameTooltip:Hide()
end

local ProviderMixin = CreateFromMixins(MapCanvasDataProviderMixin)
function ProviderMixin:RemoveAllData()
    local map = self:GetMap()
    map:RemoveAllPinsByTemplate("HunterHunterMapPinTemplate")
    wipe(self.pins)
end

function ProviderMixin:RefreshAllData()
    self:RemoveAllData()
    local selection = HunterHunterMapPins.selection
    local map = self:GetMap()
    if not selection or map:GetMapID() ~= selection.uiMapID then return end
    for _, point in ipairs(selection.points) do
        local pin = map:AcquirePin("HunterHunterMapPinTemplate", self, {
            x = point.x, y = point.y, name = selection.name, isInstanceEntrance = selection.isInstanceEntrance,
        })
        self.pins[pin] = true
    end
end

function HunterHunterMapPins.Initialize()
    if HunterHunterMapPins.provider then return end
    local provider = CreateFromMixins(ProviderMixin)
    provider.pins = {}
    HunterHunterMapPins.provider = provider
    WorldMapFrame:AddDataProvider(provider)
    WorldMapFrame:HookScript("OnHide", function() HunterHunterMapPins.Clear() end)
end

local function ResolveLocation(npcID, zone)
    local points = HunterHunterBeastSpawns and HunterHunterBeastSpawns[npcID]
    points = points and points[zone]
    if points and HunterHunterZoneMapIDs and HunterHunterZoneMapIDs[zone] then return zone, points, false end
    local entrance = HunterHunterInstanceEntrances and HunterHunterInstanceEntrances[zone]
    if entrance then return entrance.zone, { { x = entrance.x, y = entrance.y } }, true end
end

function HunterHunterMapPins.GetPointCount(npcID, zone)
    local _, points = ResolveLocation(npcID, zone)
    return points and #points or 0
end

function HunterHunterMapPins.Show(npcID, zone, name)
    HunterHunterMapPins.Initialize()
    local mapZone, points, isInstanceEntrance = ResolveLocation(npcID, zone)
    local uiMapID = HunterHunterZoneMapIDs and HunterHunterZoneMapIDs[mapZone]
    HunterHunterMapPins.selection = nil

    if not uiMapID then
        HunterHunterMapPins.provider:RefreshAllData()
        return 0
    end
    HunterHunterMapPins.selection = uiMapID and points and {
        npcID = npcID, zone = mapZone, name = name, uiMapID = uiMapID, points = points,
        isInstanceEntrance = isInstanceEntrance,
    } or nil
    HunterHunterMapPins.requestToken = (HunterHunterMapPins.requestToken or 0) + 1
    local requestToken = HunterHunterMapPins.requestToken
    if not WorldMapFrame:IsShown() then ShowUIPanel(WorldMapFrame) end
    C_Timer.After(0, function()
        if requestToken ~= HunterHunterMapPins.requestToken then return end
        WorldMapFrame:SetMapID(uiMapID)
        C_Timer.After(0, function()
            if requestToken ~= HunterHunterMapPins.requestToken then return end
            WorldMapFrame:ResetZoom()
            HunterHunterMapPins.provider:RefreshAllData()
        end)
    end)
    return points and #points or 0
end

function HunterHunterMapPins.Clear()
    HunterHunterMapPins.requestToken = (HunterHunterMapPins.requestToken or 0) + 1
    HunterHunterMapPins.selection = nil
    if HunterHunterMapPins.provider then HunterHunterMapPins.provider:RefreshAllData() end
end
