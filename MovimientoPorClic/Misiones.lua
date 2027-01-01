local _, addon = ...
local L = addon.L
local quest = CreateFrame("Frame")
local selected, lastAction = {}, {}
local editing, moving, arrived, marker, markerAnchor, afterPreview

local function RunOnce(event, key, action, ...)
    local now = GetTime()
    if lastAction[event] and lastAction[event].key == key and now - lastAction[event].time < 1 then return end
    lastAction[event] = {key = key, time = now}
    action(...)
end

local function HandleGossip(db)
    if db.autoTurnIn then
        for _, info in ipairs(C_GossipInfo.GetActiveQuests() or {}) do
            if info.isComplete and info.questID > 0 then
                RunOnce("active", info.questID, C_GossipInfo.SelectActiveQuest, info.questID)
                return
            end
        end
    end
    if db.autoAccept then
        for _, info in ipairs(C_GossipInfo.GetAvailableQuests() or {}) do
            if info.questID > 0 and not info.repeatable and not info.isRepeatable then
                RunOnce("available", info.questID, C_GossipInfo.SelectAvailableQuest, info.questID)
                return
            end
        end
    end
end

local function HasCost()
    return (GetQuestMoneyToGet and (GetQuestMoneyToGet() or 0) > 0)
        or (GetNumQuestCurrencies and (GetNumQuestCurrencies() or 0) > 0)
end

local function HandleGreeting(db)
    if db.autoTurnIn then
        for index = 1, GetNumActiveQuests() do
            local title, complete = GetActiveTitle(index)
            if complete then
                RunOnce("greetingActive", title, SelectActiveQuest, index)
                return
            end
        end
    end
    if db.autoAccept and GetNumAvailableQuests() > 0 then
        RunOnce("greetingAvailable", GetAvailableTitle(1), SelectAvailableQuest, 1)
    end
end

quest:RegisterEvent("GOSSIP_SHOW")
quest:RegisterEvent("QUEST_GREETING")
quest:RegisterEvent("QUEST_DETAIL")
quest:RegisterEvent("QUEST_PROGRESS")
quest:RegisterEvent("QUEST_COMPLETE")
quest:SetScript("OnEvent", function(_, event)
    local db = MovimientoPorClicDB
    if not db or (not db.autoAccept and not db.autoTurnIn) or IsShiftKeyDown() then return end

    if event == "GOSSIP_SHOW" then
        HandleGossip(db)
    elseif event == "QUEST_GREETING" then
        HandleGreeting(db)
    elseif event == "QUEST_DETAIL" and db.autoAccept and UnitExists("questnpc") then
        RunOnce(event, GetQuestID(), AcceptQuest)
    elseif event == "QUEST_PROGRESS" and db.autoTurnIn and IsQuestCompletable() and not HasCost() then
        RunOnce(event, GetQuestID(), CompleteQuest)
    elseif event == "QUEST_COMPLETE" and db.autoTurnIn and GetNumQuestChoices() == 0 and not HasCost() then
        RunOnce(event, GetQuestID(), GetQuestReward, 1)
    end
end)

local arrow = CreateFrame("Frame", nil, UIParent)
arrow:SetSize(260, 83)
arrow:SetPoint("TOP", UIParent, "TOP", 0, -52)
arrow:EnableMouse(false)
arrow:Hide()
local pointer = arrow:CreateTexture(nil, "ARTWORK")
pointer:SetSize(54, 54)
pointer:SetPoint("TOP")
local label = arrow:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
label:SetPoint("TOP", pointer, "BOTTOM", 0, -1)
label:SetWidth(260)
label:SetWordWrap(false)
label:SetTextColor(0.97, 0.88, 0.71)
local progress = arrow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
progress:SetPoint("TOP", label, "BOTTOM", 0, -3)
progress:SetWidth(260)
progress:SetWordWrap(false)
progress:SetTextColor(1, 0.8, 0.43)

local function QuestProgress(questID)
    if not questID then return end
    if C_QuestLog.ReadyForTurnIn(questID) then return L("Ready to turn in") end
    for _, objective in ipairs(C_QuestLog.GetQuestObjectives(questID) or {}) do
        if not objective.finished and objective.text and objective.text ~= "" then
            return objective.text
        end
    end
end

-- Experience in the quest log: ready to hand in, and still to finish.
local function QuestExperience()
    local ready, unfinished = 0, 0
    local db = MovimientoPorClicDB
    if not GetQuestLogRewardXP or db and db.questExperience == false then return ready, unfinished end
    for index = 1, C_QuestLog.GetNumQuestLogEntries() do
        local info = C_QuestLog.GetInfo(index)
        if info and not info.isHeader and not info.isHidden and info.questID and info.questID > 0 then
            local amount = GetQuestLogRewardXP(info.questID) or 0
            if C_QuestLog.ReadyForTurnIn(info.questID) then
                ready = ready + amount
            else
                unfinished = unfinished + amount
            end
        end
    end
    return ready, unfinished
end

-- On WoW's experience bar: gold after the fill for the finished quests, fainter for the rest,
-- and both amounts beside the bar's own text.
local gains, readyXP, unfinishedXP = {}, 0, 0
local reward = CreateFrame("Frame")

local function Stretch(texture, left, size)
    texture:SetShown(size > 0)
    texture:SetPoint("TOPLEFT", left, 0)
    texture:SetPoint("BOTTOMLEFT", left, 0)
    texture:SetWidth(math.max(size, 1))
end

local function DrawExperience()
    if not StatusTrackingBarManager then return end
    readyXP, unfinishedXP = QuestExperience()
    local current, max = UnitXP("player"), UnitXPMax("player")
    for _, container in ipairs(StatusTrackingBarManager.barContainers or {}) do
        local bar = container.bars and container.bars[4] -- 4 is the experience bar
        if bar then
            local gain = gains[bar]
            if not gain then
                gain = {}
                for key, alpha in pairs({ready = 0.75, unfinished = 0.3}) do
                    gain[key] = bar.StatusBar:CreateTexture(nil, "ARTWORK", nil, 1)
                    gain[key]:SetColorTexture(1, 0.75, 0.2, alpha)
                end
                gains[bar] = gain
                hooksecurefunc(bar, "SetBarText", function(self, text)
                    if readyXP + unfinishedXP == 0 then return end
                    if readyXP > 0 then text = ("%s  |cffffc033+%d|r"):format(text, readyXP) end
                    if unfinishedXP > 0 then text = ("%s  |cffb09458(+%d)|r"):format(text, unfinishedXP) end
                    self.OverlayFrame.Text:SetText(text)
                end)
            end
            local width = bar.StatusBar:GetWidth()
            local left, first, second = 0, 0, 0
            if max > 0 then
                left = width * current / max
                first = math.min(width - left, width * readyXP / max)
                second = math.min(width - left - first, width * unfinishedXP / max)
            end
            Stretch(gain.ready, left, first)
            Stretch(gain.unfinished, left + first, second)
            if bar.currXP then bar:UpdateCurrentText() end
        end
    end
end
addon.RefreshExperience = DrawExperience
reward:RegisterEvent("PLAYER_ENTERING_WORLD")
reward:RegisterEvent("PLAYER_XP_UPDATE")
reward:RegisterEvent("PLAYER_LEVEL_UP")
reward:RegisterEvent("QUEST_LOG_UPDATE")
reward:SetScript("OnEvent", DrawExperience)

local function OpenQuestMenu(self)
    MenuUtil.CreateContextMenu(self, function(_, menu)
        menu:SetScrollMode(370)
        menu:CreateTitle(L("Track quest"))
        if addon.AddRouteControls then
            local routeMenu = menu:CreateButton(L("Quest route"))
            routeMenu:SetScrollMode(370)
            addon.AddRouteControls(routeMenu)
            menu:CreateDivider()
        end
        local pin = C_Map.GetUserWaypoint()
        if pin then
            menu:CreateButton(L("Map pin"), function()
                if addon.StopRoute then addon.StopRoute(false, true) end
                C_SuperTrack.SetSuperTrackedUserWaypoint(true)
                addon.RefreshArrow()
            end)
        end
        local hasQuest
        for index = 1, C_QuestLog.GetNumQuestLogEntries() do
            local info = C_QuestLog.GetInfo(index)
            if info and not info.isHeader and not info.isHidden and info.questID and info.questID > 0 then
                hasQuest = true
                local questID = info.questID
                menu:CreateButton(info.title, function()
                    if addon.StopRoute then addon.StopRoute(false, true) end
                    if MovimientoPorClicCharDB then MovimientoPorClicCharDB.autoTracked = nil end
                    C_SuperTrack.SetSuperTrackedQuestID(questID)
                    addon.RefreshArrow()
                end)
            end
        end
        if not hasQuest and not pin then menu:CreateTitle(L("No quests in the log")) end
    end)
end

local choose = CreateFrame("Button", nil, arrow, "UIPanelButtonTemplate")
choose:SetSize(69, 21)
choose:SetPoint("TOPLEFT", arrow, "TOP", 34, -16)
choose:SetScript("OnClick", OpenQuestMenu)

local function PublicNumber(value)
    return type(value) == "number" and (not issecretvalue or not issecretvalue(value))
        and value > -math.huge and value < math.huge
end

local function IsCoordinate(value)
    return PublicNumber(value) and value >= 0 and value <= 1
end
addon.IsMapCoordinate = IsCoordinate

local function GetMapDimensions(map)
    local width, height = C_Map.GetMapWorldSize(map)
    if PublicNumber(width) and PublicNumber(height) and width > 0 and height > 0 then
        return width, height
    end
end
addon.GetMapDimensions = GetMapDimensions

local function NearestQuest(quests, x, y, width, height)
    local nearest, distance
    for _, poi in ipairs(quests) do
        if poi.questID and poi.questID > 0 and IsCoordinate(poi.x) and IsCoordinate(poi.y) then
            local dx, dy = (poi.x - x) * width, (poi.y - y) * height
            local squared = dx * dx + dy * dy
            if not distance or squared < distance then nearest, distance = poi, squared end
        end
    end
    return nearest, distance
end

-- WoW only places the world arrow on something it tracks, so with the automatic arrow Trailward tracks the
-- nearest quest itself. A quest the player picks stays until it leaves the log. Routes do their own tracking.
local function AutoTrack(map, quests, x, y, tracked)
    local db = MovimientoPorClicDB
    if not db.autoWorldArrow or not db.questWorldMarker or InCombatLockdown()
        or addon.HasRoute and addon.HasRoute() or C_SuperTrack.IsSuperTrackingUserWaypoint() then return end
    MovimientoPorClicCharDB = MovimientoPorClicCharDB or {}
    local char = MovimientoPorClicCharDB
    local tracking = PublicNumber(tracked) and tracked > 0
    if tracking and tracked ~= char.autoTracked and C_QuestLog.IsOnQuest(tracked) then return end

    local width, height = GetMapDimensions(map)
    width, height = width or 1, height or 1
    local best, distance = NearestQuest(quests, x, y, width, height)
    if not best then return end
    -- Stay on the current quest unless another is clearly closer, so the arrow does not jump back and forth.
    for _, poi in ipairs(quests) do
        if poi.questID == tracked then
            local _, current = NearestQuest({poi}, x, y, width, height)
            if current and distance > current * 0.49 then best = poi end
        end
    end
    -- Saved first: tracking fires an event that picks the destination again.
    char.autoTracked = best.questID
    if best.questID ~= tracked then C_SuperTrack.SetSuperTrackedQuestID(best.questID) end
    return best.questID
end

-- Turning the option on takes over whatever quest is tracked now.
function addon.SetAutoWorldArrow(enabled)
    local db = MovimientoPorClicDB
    db.autoWorldArrow = enabled
    if enabled then
        db.questWorldMarker = true
        MovimientoPorClicCharDB = MovimientoPorClicCharDB or {}
        MovimientoPorClicCharDB.autoTracked = C_SuperTrack.GetSuperTrackedQuestID()
    end
    addon.RefreshArrow()
end

-- A ghost has one place to go.
local function SeeksCorpse()
    local db = MovimientoPorClicDB
    return db and db.corpseArrow ~= false and UnitIsGhost and UnitIsGhost("player")
        and C_DeathInfo and C_DeathInfo.GetCorpseMapPosition and true
end

local function PickDestination(map, x, y)
    if SeeksCorpse() then
        -- shortcut: nothing to point at when the body lies on another zone's map.
        local spot = C_DeathInfo.GetCorpseMapPosition(map)
        if not spot then return end
        local cx, cy = spot:GetXY()
        if IsCoordinate(cx) and IsCoordinate(cy) then return cx, cy, L("Your body"), nil, true end
        return
    end
    local stop, index, total
    if addon.GetRouteStop then stop, index, total = addon.GetRouteStop(map) end
    if stop then
        return stop.x, stop.y, (L("Route %d/%d • %s")):format(index, total, stop.title), stop.questID
    end
    local pin = C_Map.GetUserWaypoint()
    local tracked = C_SuperTrack.GetSuperTrackedQuestID()
    local tracksQuest = PublicNumber(tracked) and tracked > 0
    if pin and pin.uiMapID == map and (C_SuperTrack.IsSuperTrackingUserWaypoint() or not tracksQuest) then
        local px, py = pin.position:GetXY()
        if IsCoordinate(px) and IsCoordinate(py) then return px, py, L("Map pin") end
    end

    local quests = C_QuestLog.GetQuestsOnMap(map) or {}
    local automatic = AutoTrack(map, quests, x, y, tracked)
    if automatic then tracked, tracksQuest = automatic, true end
    if tracksQuest then
        local qx, qy = C_QuestLog.GetNextWaypointForMap(tracked, map)
        local title = C_QuestLog.GetTitleForQuestID(tracked) or L("Tracked quest")
        if IsCoordinate(qx) and IsCoordinate(qy) then return qx, qy, title, tracked end
        for _, poi in ipairs(quests) do
            if poi.questID == tracked and IsCoordinate(poi.x) and IsCoordinate(poi.y) then
                return poi.x, poi.y, title, tracked
            end
        end
        return
    end

    local width, height = GetMapDimensions(map)
    local nearest = NearestQuest(quests, x, y, width or 1, height or 1)
    if nearest then
        return nearest.x, nearest.y, C_QuestLog.GetTitleForQuestID(nearest.questID) or L("Nearby quest"), nearest.questID
    end
end

-- The classic arrow and one for each race of WoW Forever.
addon.arrowDesigns = {
    {key = "classic", name = "Classic"},
    {key = "human", name = "Human", file = "Humano"},
    {key = "dwarf", name = "Dwarf", file = "Enano"},
    {key = "nightelf", name = "Night Elf", file = "ElfoNoche"},
    {key = "gnome", name = "Gnome", file = "Gnomo"},
    {key = "highorder", name = "High Order Skyborne", file = "AltaOrden"},
    {key = "orc", name = "Orc", file = "Orco"},
    {key = "undead", name = "Undead", file = "NoMuerto"},
    {key = "tauren", name = "Tauren", file = "Tauren"},
    {key = "troll", name = "Troll", file = "Trol"},
    {key = "windshaper", name = "Windshaper Skyborne", file = "Formavientos"},
}

function addon.ReadArrowDesign(key)
    local saved = MovimientoPorClicDB and MovimientoPorClicDB[key or "arrowDesign"]
    for _, design in ipairs(addon.arrowDesigns) do
        if design.key == saved then return design end
    end
    return addon.arrowDesigns[1]
end

function addon.ArrowTexture(design)
    return "Interface\\AddOns\\MovimientoPorClic\\" .. (design.file and "Flechas\\" .. design.file or "Flecha")
end

-- The world arrow looks like the one above unless it is given a design of its own.
local function StyleWorldMarker()
    if not marker then return end
    local db = MovimientoPorClicDB
    local own = db and db.worldArrowDesign and db.worldArrowDesign ~= "same"
    marker.icon:SetTexture(addon.ArrowTexture(addon.ReadArrowDesign(own and "worldArrowDesign" or nil)))
    local size = 35 * addon.ReadNavigationSize("worldMarkerSize") / 100
    marker:SetSize(size, size)
end

function addon.ApplyArrowDesign()
    local texture = addon.ArrowTexture(addon.ReadArrowDesign())
    pointer:SetTexture(texture)
    addon.compassMarker:SetTexture(texture)
    StyleWorldMarker()
end

local function TracksSelection()
    -- WoW marks the body in the world by itself.
    if selected.corpse then return false end
    if selected.questID then return C_SuperTrack.GetSuperTrackedQuestID() == selected.questID end
    return C_SuperTrack.IsSuperTrackingUserWaypoint()
end

local function DrawWorldMarker(db, active)
    local anchor
    if db and db.questWorldMarker and active and not editing then
        if TracksSelection() and C_Navigation.HasValidScreenPosition() and not C_Navigation.WasClampedToScreen() then
            anchor = C_Navigation.GetFrame()
        end
    end
    if not anchor then
        if marker then marker:Hide() end
        return
    end
    if not marker then
        marker = CreateFrame("Frame", nil, UIParent)
        marker:SetFrameStrata("LOW")
        marker.icon = marker:CreateTexture(nil, "ARTWORK")
        marker.icon:SetAllPoints()
        marker.icon:SetRotation(math.pi)
        addon.ApplyArrowDesign()
    end
    if anchor ~= markerAnchor then
        marker:ClearAllPoints()
        marker:SetPoint("BOTTOM", anchor, "CENTER", 0, 3)
        markerAnchor = anchor
    end
    marker:Show()
end

local nextSearch = 0
local function FormatDistance(yards, imperial)
    local distance = imperial and yards or yards * 0.9144
    local perLargeUnit = imperial and 1760 or 1000
    if distance < perLargeUnit - 0.5 then
        return ("%d %s"):format(math.floor(distance + 0.5), imperial and "yd" or "m")
    end
    local formatted = ("%.1f %s"):format(distance / perLargeUnit, imperial and "mi" or "km")
    if addon.UsesDecimalComma() then formatted = formatted:gsub("%.", ",") end
    return formatted
end

local function DrawNavigation()
    local db = MovimientoPorClicDB
    if editing then
        DrawWorldMarker(db, false)
        addon.DrawCompass(0, math.rad(-35))
        pointer:SetShown(true)
        pointer:SetRotation(math.rad(-35))
        choose:Hide()
        label:SetText(L("The Burning Blade medallion  •  320 m"))
        progress:SetText(L("2/5 items collected"))
        arrow:Show()
        return
    end
    local facing = GetPlayerFacing()
    if not db or not (db.questArrow or db.questCompass or db.questWorldMarker or SeeksCorpse())
        or not PublicNumber(facing) then
        arrow:Hide()
        addon.DrawCompass(nil)
        DrawWorldMarker(db, false)
        return
    end
    local map = C_Map.GetBestMapForUnit("player")
    local position = map and C_Map.GetPlayerMapPosition(map, "player")
    local questText, bearing, atMarker
    if position then
        local x, y = position:GetXY()
        if IsCoordinate(x) and IsCoordinate(y) then
            local now = GetTime()
            if now >= nextSearch or map ~= selected.map then
                selected.x, selected.y, selected.title, selected.questID, selected.corpse = PickDestination(map, x, y)
                selected.progress = QuestProgress(selected.questID)
                selected.map = map
                nextSearch = now + 0.7
            end
            if selected.x and selected.y then
                local width, height = GetMapDimensions(map)
                local hasScale = width ~= nil
                local dx = (selected.x - x) * (width or 1)
                local dy = (selected.y - y) * (height or 1)
                local distance = math.sqrt(dx * dx + dy * dy)
                local here = distance < (hasScale and 6 or 0.003)
                -- Inside the area of an unfinished quest there is nowhere left to point at.
                local inArea = selected.questID and C_Minimap and C_Minimap.IsInsideQuestBlob
                    and not C_QuestLog.ReadyForTurnIn(selected.questID)
                    and C_Minimap.IsInsideQuestBlob(selected.questID)
                if db.questWorldMarker and not selected.corpse then
                    local target = ("%d:%d:%.4f:%.4f"):format(map, selected.questID or 0, selected.x, selected.y)
                    -- WoW's anchor swings wildly up close, so the world arrow leaves well before "Here".
                    -- It comes back a bit farther out, so that it does not blink at the edge.
                    local range, near, far = distance, hasScale and 40 or 0.02, hasScale and 50 or 0.025
                    -- The arrow hangs on WoW's anchor, which is not always over the point on the map.
                    local toAnchor = C_Navigation.GetDistance and TracksSelection() and C_Navigation.GetDistance()
                    if PublicNumber(toAnchor) and toAnchor > 0 then range, near, far = toAnchor, 40, 50 end
                    if range < near then
                        if arrived ~= target then
                            UIErrorsFrame:AddMessage(L("Trailward • You reached the quest location"), 1, 0.79, 0.4)
                            arrived = target
                        end
                    elseif range >= far then
                        arrived = nil
                    end
                    atMarker = arrived == target
                end
                atMarker = atMarker or inArea
                if not here and not inArea then bearing = math.atan2(-dx, -dy) - facing end
                local suffix = inArea and L("  •  In the area") or here and L("  •  Here")
                    or (hasScale and "  •  " .. FormatDistance(distance, db.imperialDistance) or "")
                questText = selected.title .. suffix
            end
        end
    end
    DrawWorldMarker(db, questText ~= nil and not atMarker)
    if db.questCompass then
        addon.DrawCompass(facing, bearing, not db.questArrow and questText or nil)
    else
        addon.DrawCompass(nil)
    end
    -- The way back to the body has its own option, so it shows even with the quest arrow off.
    if not (db.questArrow or selected.corpse) or not questText then arrow:Hide(); return end
    pointer:SetShown(bearing ~= nil)
    choose:Show()
    if bearing ~= nil then pointer:SetRotation(bearing) end
    label:SetText(questText)
    progress:SetText(selected.progress or "")
    arrow:Show()
end

local ticker, elapsed = CreateFrame("Frame"), 0
ticker:SetScript("OnUpdate", function(_, delta)
    local db = MovimientoPorClicDB
    if editing or not db or not (db.questArrow or db.questCompass or db.questWorldMarker or SeeksCorpse()) then return end
    elapsed = elapsed + delta
    if elapsed < 0.1 then return end
    elapsed = 0
    DrawNavigation()
end)

local minSize, maxSize, stepSize, defaultSize = 60, 150, 5, 100
addon.navigationSize = {minimum = minSize, maximum = maxSize, step = stepSize, default = defaultSize}
-- A percentage too. It is small to begin with, so it can grow more than the others.
addon.worldMarkerSize = {minimum = 50, maximum = 300, step = 10, default = 100}

function addon.ReadNavigationSize(key)
    local range = key == "worldMarkerSize" and addon.worldMarkerSize or addon.navigationSize
    local saved = MovimientoPorClicDB and MovimientoPorClicDB[key]
    local size = type(saved) == "number" and saved == saved and saved or range.default
    return math.max(range.minimum, math.min(range.maximum, math.floor(size / range.step + 0.5) * range.step))
end

function addon.ApplyNavigationSizes()
    if moving then return end
    local compass = addon.compassFrame
    local arrowScale = addon.ReadNavigationSize("questArrowSize") / 100
    local compassScale = addon.ReadNavigationSize("questCompassSize") / 100
    arrow:SetScale(arrowScale)
    compass:SetScale(compassScale)
    compass:ClearAllPoints()
    local db = MovimientoPorClicDB
    local compassPosition = db and db.compassPosition
    local arrowPosition = db and db.arrowPosition
    if compassPosition then
        compass:SetPoint("CENTER", UIParent, "CENTER", compassPosition.x / compassScale, compassPosition.y / compassScale)
    else
        compass:SetPoint("TOP", UIParent, "TOP", 0, -39 / compassScale)
    end
    arrow:ClearAllPoints()
    if arrowPosition then
        arrow:SetPoint("CENTER", UIParent, "CENTER", arrowPosition.x / arrowScale, arrowPosition.y / arrowScale)
    elseif (editing or db and db.questCompass) and not compassPosition then
        arrow:SetPoint("TOP", compass, "BOTTOM", 0, -6)
    elseif editing or db and db.questCompass then
        arrow:SetPoint("TOP", UIParent, "TOP", 0, -(39 + 48 * compassScale) / arrowScale - 6)
    else
        arrow:SetPoint("TOP", UIParent, "TOP", 0, -52 / arrowScale)
    end
end

local function ConfigureDrag(frame, key)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self)
        if editing then moving = self; self:StartMoving() end
    end)
    frame:SetScript("OnDragStop", function(self)
        if moving ~= self then return end
        self:StopMovingOrSizing()
        moving = nil
        local x, y = self:GetCenter()
        local parentX, parentY = UIParent:GetCenter()
        local factor = self:GetEffectiveScale() / UIParent:GetEffectiveScale()
        MovimientoPorClicDB[key] = {x = x * factor - parentX, y = y * factor - parentY}
        addon.ApplyNavigationSizes()
    end)
end

ConfigureDrag(arrow, "arrowPosition")
ConfigureDrag(addon.compassFrame, "compassPosition")
local done = CreateFrame("Button", nil, arrow, "UIPanelButtonTemplate")
done:SetSize(62, 22)
done:SetPoint("TOPLEFT", arrow, "TOP", 36, -16)
done:Hide()

function addon.ApplyNavigationLanguage()
    addon.ApplyArrowDesign()
    label:SetFontObject(addon.Font("GameFontHighlight"))
    label:SetTextColor(0.97, 0.88, 0.71)
    progress:SetFontObject(addon.Font("GameFontHighlightSmall"))
    progress:SetTextColor(1, 0.8, 0.43)
    for button, text in pairs({[choose] = "Quests", [done] = "Done"}) do
        addon.ApplyButtonFont(button)
        button:SetText(L(text))
    end
end

function addon.ToggleNavigationPreview(onFinish)
    editing = not editing
    if editing and type(onFinish) == "function" then afterPreview = onFinish end
    for _, frame in ipairs({arrow, addon.compassFrame}) do
        frame:EnableMouse(editing)
        frame:SetFrameStrata(editing and "DIALOG" or "MEDIUM")
    end
    done:SetShown(editing)
    addon.RefreshArrow()
    if not editing and afterPreview then
        local callback = afterPreview
        afterPreview = nil
        callback()
    end
end
done:SetScript("OnClick", addon.ToggleNavigationPreview)

function addon.DestinationQuest()
    return selected.questID
end

function addon.ResetNavigationPositions()
    addon.ResetQuestItemPosition()
    MovimientoPorClicDB.arrowPosition = nil
    MovimientoPorClicDB.compassPosition = nil
    addon.RefreshArrow()
end

function addon.RefreshArrow()
    nextSearch = 0
    addon.ApplyNavigationSizes()
    DrawNavigation()
end

ticker:RegisterEvent("PLAYER_ENTERING_WORLD")
ticker:RegisterEvent("SUPER_TRACKING_CHANGED")
ticker:RegisterEvent("QUEST_LOG_UPDATE")
-- Releasing the spirit and coming back to life.
ticker:RegisterEvent("PLAYER_ALIVE")
ticker:RegisterEvent("PLAYER_UNGHOST")
ticker:SetScript("OnEvent", addon.RefreshArrow)
