local _, addon = ...
local Public = addon.Public
local button, shownItem

-- Classic quests rarely flag their item, so a usable quest item that the quest names also counts.
local function NamedItem(questID, index)
    local parts = {}
    if GetQuestLogQuestText then
        local description, objectives = GetQuestLogQuestText(index)
        parts[1], parts[2] = description or "", objectives or ""
    end
    for _, objective in ipairs(C_QuestLog.GetQuestObjectives(questID) or {}) do
        parts[#parts + 1] = objective.text or ""
    end
    local text = table.concat(parts, "\n"):lower()
    local spell = C_Item.GetItemSpell or GetItemSpell
    for bag = Enum.BagIndex.Backpack, Enum.BagIndex.Bag_4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.itemName and text:find(info.itemName:lower(), 1, true) then
                local _, _, _, _, _, class = C_Item.GetItemInfoInstant(info.itemID)
                if class == Enum.ItemClass.Questitem and spell(info.itemID) then return info.itemID end
            end
        end
    end
end

local function QuestItem(questID)
    local index = C_QuestLog.GetLogIndexForQuestID and C_QuestLog.GetLogIndexForQuestID(questID)
    if not index then return end
    local ready = C_QuestLog.ReadyForTurnIn(questID)
    if GetQuestLogSpecialItemInfo then
        local link, _, _, showWhenComplete = GetQuestLogSpecialItemInfo(index)
        local item = link and tonumber(link:match("item:(%d+)"))
        if item and (showWhenComplete or not ready) then return item end
    end
    if not ready then return NamedItem(questID, index) end
end

-- The quest of the route stop, else the tracked one, else the one the arrow points to.
local function CurrentQuest()
    local map = C_Map.GetBestMapForUnit("player")
    local stop = map and addon.GetRouteStop(map)
    if stop then return stop.questID end
    local tracked = Public(C_SuperTrack.GetSuperTrackedQuestID())
    if tracked and tracked > 0 then return tracked end
    return addon.DestinationQuest()
end

local function Count(item)
    return (C_Item.GetItemCount or GetItemCount)(item)
end

local function Place()
    local position = MovimientoPorClicDB.questItemPosition
    button:ClearAllPoints()
    if position then
        button:SetPoint("CENTER", UIParent, "CENTER", position.x, position.y)
    else
        button:SetPoint("CENTER", UIParent, "TOP", 235, -80)
    end
end

-- A secure button must not hang from the arrow: that would lock the arrow during combat.
local function CreateButton()
    button = CreateFrame("Button", "TrailwardQuestItemButton", UIParent, "SecureActionButtonTemplate")
    button:SetSize(36, 36)
    button:SetAttribute("type", "item")
    -- Shift is for moving it, so a Shift-click uses nothing.
    button:SetAttribute("shift-type1", "")
    button:RegisterForClicks("AnyDown", "AnyUp")
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    button.cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
    button.cooldown:SetAllPoints()
    button.count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    button.count:SetPoint("BOTTOMRIGHT", -2, 2)
    addon.AddRim(button, button)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetItemByID(shownItem)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    button:SetMovable(true)
    button:SetClampedToScreen(true)
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnDragStart", function(self)
        if IsShiftKeyDown() and not InCombatLockdown() then self:StartMoving() end
    end)
    button:SetScript("OnDragStop", function(self)
        if InCombatLockdown() then return end
        self:StopMovingOrSizing()
        local x, y = self:GetCenter()
        local parentX, parentY = UIParent:GetCenter()
        MovimientoPorClicDB.questItemPosition = {x = x - parentX, y = y - parentY}
        Place()
    end)
    Place()
end

local function UpdateCooldown()
    if not button or not shownItem then return end
    local start, duration = (C_Container.GetItemCooldown or GetItemCooldown)(shownItem)
    start, duration = Public(start), Public(duration)
    if start and duration then button.cooldown:SetCooldown(start, duration) end
end

local function Update()
    local db = MovimientoPorClicDB
    -- A secure button cannot change during combat: it keeps the item it had.
    if not db or InCombatLockdown() then return end
    local questID = db.questItemButton ~= false and CurrentQuest()
    local item = questID and QuestItem(questID)
    if item and Count(item) == 0 then item = nil end
    if not item then
        shownItem = nil
        if button then button:Hide() end
        return
    end
    if not button then CreateButton() end
    shownItem = item
    button:SetAttribute("item", "item:" .. item)
    button.icon:SetTexture((C_Item.GetItemIconByID or GetItemIcon)(item))
    local count = Count(item)
    button.count:SetText(count > 1 and count or "")
    UpdateCooldown()
    button:Show()
end
addon.RefreshQuestItem = Update

function addon.ResetQuestItemPosition()
    MovimientoPorClicDB.questItemPosition = nil
    if button and not InCombatLockdown() then Place() end
end

local events, elapsed = CreateFrame("Frame"), 0
for _, event in ipairs({
    "PLAYER_ENTERING_WORLD", "QUEST_LOG_UPDATE", "SUPER_TRACKING_CHANGED", "BAG_UPDATE_DELAYED",
    "BAG_UPDATE_COOLDOWN", "PLAYER_REGEN_ENABLED",
}) do events:RegisterEvent(event) end
events:SetScript("OnEvent", function(_, event)
    if event == "BAG_UPDATE_COOLDOWN" then UpdateCooldown() else Update() end
end)
-- The destination changes as the player walks, without any event.
events:SetScript("OnUpdate", function(_, delta)
    elapsed = elapsed + delta
    if elapsed < 1 then return end
    elapsed = 0
    Update()
end)
