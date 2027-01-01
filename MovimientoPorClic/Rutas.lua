local _, addon = ...
local L = addon.L
local route, mapFrame, overlay
local pins, lines = {}, {}
local pendingRefresh, pendingRestore

local IsCoordinate = addon.IsMapCoordinate

local function QuestPoint(questID, mapID, poi)
    local destinationMap, x, y = C_QuestLog.GetNextWaypoint(questID)
    if destinationMap == mapID and IsCoordinate(x) and IsCoordinate(y) then return x, y end
    if poi and IsCoordinate(poi.x) and IsCoordinate(poi.y) then return poi.x, poi.y end
end

local function MapPoints(mapID)
    local points = {}
    for _, poi in ipairs(C_QuestLog.GetQuestsOnMap(mapID) or {}) do
        if poi.questID and not points[poi.questID] then points[poi.questID] = poi end
    end
    return points
end

local function ZoneQuests(mapID)
    local quests, points = {}, MapPoints(mapID)
    for index = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(index)
        if info and not info.isHeader and not info.isHidden and info.questID and info.questID > 0 then
            local id = info.questID
            local x, y = QuestPoint(id, mapID, points[id])
            if x then
                quests[#quests + 1] = {
                    questID = id, title = info.title, x = x, y = y,
                    turnIn = C_QuestLog.ReadyForTurnIn(id) == true,
                }
            end
        end
    end
    return quests
end

-- Nearest neighbour can leave a far stop for last: reverse stretches while that shortens the walk (2-opt).
local function Uncross(stops, start, width, height)
    local function Length(a, b)
        local dx, dy = (a.x - b.x) * width, (a.y - b.y) * height
        return math.sqrt(dx * dx + dy * dy)
    end
    local improved = true
    while improved do
        improved = false
        for first = 1, #stops - 1 do
            for last = first + 1, #stops do
                local before, after = stops[first - 1] or start, stops[last + 1]
                local gain = Length(before, stops[first]) - Length(before, stops[last])
                if after then gain = gain + Length(stops[last], after) - Length(stops[first], after) end
                if gain > 1e-9 then
                    local low, high = first, last
                    while low < high do
                        stops[low], stops[high] = stops[high], stops[low]
                        low, high = low + 1, high - 1
                    end
                    improved = true
                end
            end
        end
    end
    return stops
end

local function OrderStops(mapID, stops, x, y)
    local width, height = addon.GetMapDimensions(mapID)
    width, height = width or 1, height or 1
    local ordered, start = {}, {x = x, y = y}
    while #stops > 0 do
        local nearest, best = 1, math.huge
        for index, stop in ipairs(stops) do
            local dx, dy = (stop.x - x) * width, (stop.y - y) * height
            local distance = dx * dx + dy * dy
            if distance < best then nearest, best = index, distance end
        end
        local stop = table.remove(stops, nearest)
        ordered[#ordered + 1] = stop
        x, y = stop.x, stop.y
    end
    return Uncross(ordered, start, width, height)
end

local function CreatePin()
    local pin = CreateFrame("Frame", nil, overlay, "BackdropTemplate")
    pin:SetSize(21, 21)
    pin:SetFrameLevel(overlay:GetFrameLevel() + 1)
    pin:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1,
    })
    pin.number = pin:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    pin.number:SetPoint("CENTER")
    return pin
end

local function RefreshMap()
    if not overlay then return end
    if not route or mapFrame:GetMapID() ~= route.mapID or not mapFrame:IsShown() then
        overlay:Hide()
        return
    end

    local width, height = overlay:GetSize()
    local scale = mapFrame:GetCanvasScale()
    if width <= 0 or height <= 0 or not scale or scale <= 0 then return end
    local overlaps = {}
    for index, stop in ipairs(route.stops) do
        local pin = pins[index] or CreatePin()
        pins[index] = pin
        local current, passed = index == route.index, index < route.index
        local key = ("%.3f:%.3f"):format(stop.x, stop.y)
        local offset = overlaps[key] or 0
        overlaps[key] = offset + 1
        pin:ClearAllPoints()
        pin:SetScale(1 / scale)
        pin:SetPoint("CENTER", overlay, "TOPLEFT", stop.x * width * scale + 23 * offset, -stop.y * height * scale)
        pin:SetBackdropColor(current and 0.5 or 0.13, current and 0.26 or 0.09, 0.06, 1)
        pin:SetBackdropBorderColor(0.94, 0.7, 0.35, passed and 0.55 or 1)
        pin.number:SetText(index)
        pin.number:SetTextColor(1, passed and 0.79 or 0.95, passed and 0.55 or 0.76)
        pin:SetAlpha(passed and 0.6 or 1)
        pin:Show()
        if index > 1 then
            local line = lines[index] or overlay:CreateLine(nil, "ARTWORK")
            lines[index] = line
            line:SetThickness(2 / scale)
            line:SetColorTexture(1, 0.72, 0.34, passed and 0.25 or 0.75)
            line:SetStartPoint("CENTER", pins[index - 1])
            line:SetEndPoint("CENTER", pin)
            line:Show()
        end
    end
    for index = #route.stops + 1, #pins do pins[index]:Hide() end
    for index, line in pairs(lines) do
        if index > #route.stops then line:Hide() end
    end
    overlay:Show()
end

local function SaveRoute()
    MovimientoPorClicCharDB = MovimientoPorClicCharDB or {}
    MovimientoPorClicCharDB.route = route
end

local function RestoreTracking()
    if not pendingRestore or InCombatLockdown() then return end
    local previous = pendingRestore
    pendingRestore = nil
    local tracked = C_SuperTrack.GetSuperTrackedQuestID()
    if tracked ~= previous.owned
        and (not previous.owned or C_SuperTrack.IsSuperTrackingAnything()) then return end

    if previous.pin and C_Map.GetUserWaypoint() then
        C_SuperTrack.SetSuperTrackedUserWaypoint(true)
    elseif previous.questID and previous.questID > 0 and C_QuestLog.IsOnQuest(previous.questID) then
        C_SuperTrack.SetSuperTrackedQuestID(previous.questID)
    elseif tracked == previous.owned and previous.owned then
        C_SuperTrack.ClearAllSuperTracked()
    end
end

function addon.StopRoute(finished, changingTarget)
    if not route then
        if changingTarget then pendingRestore = nil end
        return
    end
    pendingRestore = not changingTarget and route.previous or nil
    route = nil
    SaveRoute()
    RestoreTracking()
    RefreshMap()
    addon.RefreshArrow()
    if finished then addon.Say(L("Quest route finished.")) end
end

local function RefreshRoute()
    if not route then return end
    local ownedQuest = route.previous.owned
    local trackedQuest = C_SuperTrack.GetSuperTrackedQuestID()
    if ownedQuest and trackedQuest ~= ownedQuest and C_SuperTrack.IsSuperTrackingAnything() then
        addon.StopRoute(false, true)
        return
    end

    local stop = route.stops[route.index]
    while stop and (not C_QuestLog.IsOnQuest(stop.questID)
        or not stop.turnIn and C_QuestLog.ReadyForTurnIn(stop.questID)) do
        route.index = route.index + 1
        stop = route.stops[route.index]
    end
    if not stop then addon.StopRoute(true); return end
    local x, y = QuestPoint(stop.questID, route.mapID, MapPoints(route.mapID)[stop.questID])
    if x then stop.x, stop.y = x, y end
    if trackedQuest == stop.questID then
        route.previous.owned = stop.questID
    elseif not InCombatLockdown() and C_Map.GetBestMapForUnit("player") == route.mapID then
        C_SuperTrack.SetSuperTrackedQuestID(stop.questID)
        if C_SuperTrack.GetSuperTrackedQuestID() == stop.questID then
            route.previous.owned = stop.questID
        end
    end
    RefreshMap()
    addon.RefreshArrow()
end

-- Waits until the quest log confirms a stop: it can still be empty right after logging in.
local function ResumeRoute()
    local saved = MovimientoPorClicCharDB and MovimientoPorClicCharDB.route
    if route or not saved or type(saved.stops) ~= "table" or type(saved.previous) ~= "table" then return end
    for index = saved.index, #saved.stops do
        if C_QuestLog.IsOnQuest(saved.stops[index].questID) then
            -- Whatever WoW tracks after loading is not the player giving up on the route.
            saved.previous.owned = nil
            route = saved
            return
        end
    end
end

local function ScheduleRouteRefresh()
    ResumeRoute()
    if not route or pendingRefresh then return end
    pendingRefresh = true
    C_Timer.After(0, function()
        pendingRefresh = nil
        RefreshRoute()
    end)
end

local function StartRoute(mapID, choices)
    if route then return end
    local position = C_Map.GetPlayerMapPosition(mapID, "player")
    local x, y
    if position then x, y = position:GetXY() end
    if C_Map.GetBestMapForUnit("player") ~= mapID or not IsCoordinate(x) or not IsCoordinate(y) then
        addon.Say(L("Return to the zone to start the route."))
        return
    end
    local stops = {}
    for _, stop in ipairs(ZoneQuests(mapID)) do
        if choices[stop.questID] then stops[#stops + 1] = stop end
    end
    if #stops == 0 then addon.Say(L("Select at least one quest with a destination in this zone.")); return end
    RestoreTracking()
    route = {
        mapID = mapID, stops = OrderStops(mapID, stops, x, y), index = 1,
        previous = pendingRestore or {
            questID = C_SuperTrack.GetSuperTrackedQuestID(),
            pin = C_SuperTrack.IsSuperTrackingUserWaypoint(),
        },
    }
    pendingRestore = nil
    SaveRoute()
    RefreshRoute()
end

function addon.HasRoute()
    return route ~= nil
end

function addon.GetRouteStop(mapID)
    if route and route.mapID == mapID then
        return route.stops[route.index], route.index, #route.stops
    end
end

function addon.AddRouteControls(menu)
    if route then
        local current, index = route, route.index
        local stop = current.stops[index]
        menu:CreateTitle(("%d/%d • %s"):format(index, #current.stops, stop.title))
        menu:CreateButton(L("Skip this stop"), function()
            if route ~= current or route.index ~= index then return end
            route.index = route.index + 1
            RefreshRoute()
        end)
        menu:CreateButton(L("End route"), function()
            if route == current then addon.StopRoute() end
        end)
        return
    end

    local mapID = C_Map.GetBestMapForUnit("player")
    local quests = mapID and ZoneQuests(mapID)
    if not quests or #quests == 0 then
        menu:CreateTitle(L("No quests with destinations in this zone"))
        return
    end
    local choices = {}
    menu:CreateButton(L("Start route"), function() StartRoute(mapID, choices) end)
    menu:CreateTitle(L("Quests in your zone"))
    for _, stop in ipairs(quests) do
        local id = stop.questID
        choices[id] = true
        menu:CreateCheckbox(stop.title, function() return choices[id] end,
            function() choices[id] = not choices[id] end)
    end
end

function addon.OpenRouteMenu(owner)
    MenuUtil.CreateContextMenu(owner, function(_, menu)
        menu:SetScrollMode(370)
        menu:CreateTitle(L("Quest route"))
        addon.AddRouteControls(menu)
    end)
end

local function AttachToMap()
    if mapFrame or not addon.GetLanguage() or not WorldMapFrame or not WorldMapFrame.GetCanvas then return end
    mapFrame = WorldMapFrame
    local canvas = mapFrame:GetCanvas()
    overlay = CreateFrame("Frame", nil, canvas)
    overlay:SetAllPoints(canvas)
    overlay:SetFrameLevel(canvas:GetFrameLevel() + 12)
    overlay:Hide()
    canvas:HookScript("OnSizeChanged", RefreshMap)
    mapFrame:HookScript("OnShow", RefreshMap)
    hooksecurefunc(mapFrame, "OnMapChanged", RefreshMap)
    hooksecurefunc(mapFrame, "OnCanvasScaleChanged", RefreshMap)

    local button = CreateFrame("Button", nil, mapFrame, "UIPanelButtonTemplate")
    button:SetSize(78, 23)
    button:SetPoint("BOTTOMLEFT", mapFrame:GetCanvasContainer(), "BOTTOMLEFT", 9, 9)
    button:SetFrameLevel(mapFrame:GetCanvasContainer():GetFrameLevel() + 30)
    addon.ApplyButtonFont(button)
    button:SetText(L("Route"))
    button:SetScript("OnClick", addon.OpenRouteMenu)
end

local driver = CreateFrame("Frame")
for _, event in ipairs({
    "ADDON_LOADED", "PLAYER_ENTERING_WORLD", "QUEST_LOG_UPDATE", "QUEST_TURNED_IN",
    "ZONE_CHANGED", "ZONE_CHANGED_NEW_AREA", "PLAYER_REGEN_ENABLED", "SUPER_TRACKING_CHANGED",
}) do driver:RegisterEvent(event) end
driver:SetScript("OnEvent", function(self, event)
    if event == "ADDON_LOADED" or event == "PLAYER_ENTERING_WORLD" then
        AttachToMap()
        if mapFrame then self:UnregisterEvent("ADDON_LOADED") end
    end
    if event == "PLAYER_REGEN_ENABLED" then RestoreTracking() end
    if event ~= "ADDON_LOADED" then ScheduleRouteRefresh() end
end)
