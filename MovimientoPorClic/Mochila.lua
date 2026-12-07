local _, addon = ...
local bagIndex = Enum.BagIndex
local itemClass = Enum.ItemClass
local groups = {
    "Objetos de misión", "Equipamiento", "Consumibles", "Materiales",
    "Recetas", "Munición", "Llaves", "Otros", "Chatarra", "Espacios libres", "Favoritos",
}
local groupOrder = {11, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10}

local classGroup = {
    [itemClass.Weapon] = 2, [itemClass.Armor] = 2, [itemClass.Profession] = 2,
    [itemClass.Consumable] = 3,
    [itemClass.Tradegoods] = 4, [itemClass.Reagent] = 4, [itemClass.Gem] = 4,
    [itemClass.ItemEnhancement] = 4,
    [itemClass.Recipe] = 5, [itemClass.Projectile] = 6, [itemClass.Key] = 7,
}

local function Category(bag, info, quest)
    if not info then return 10 end
    local _, _, _, _, _, class = C_Item.GetItemInfoInstant(info.itemID)
    if (quest and (quest.isQuestItem or quest.questID)) or class == itemClass.Questitem then
        return 1
    end
    if bag == bagIndex.Keyring then return 7 end
    if info.quality == Enum.ItemQuality.Poor then return 9 end
    return classGroup[class] or 8
end

local window, scroll, content, space, sortButton, search, empty
local headings, slots = {}, {}
local columns, step, width = 8, 44, 388
local looting, sortTimer, sortAfterCombat
local Refresh
local accents = {["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ü"] = "u",
    ["Á"] = "a", ["É"] = "e", ["Í"] = "i", ["Ó"] = "o", ["Ú"] = "u", ["Ü"] = "u", ["Ñ"] = "ñ"}

local function SearchKey(text)
    return text:lower():gsub("[\194-\244][\128-\191]+", accents)
end

local function IsFavorite(info)
    local favorites = MovimientoPorClicDB.bagFavorites
    return info and favorites and favorites[info.itemID] == true
end

local function CursorBusy()
    return GetCursorInfo() ~= nil or SpellIsTargeting() or StackSplitFrame:IsShown()
end

local function CanSort()
    return not InCombatLockdown() and not CursorBusy() and not looting
        and not TradeFrame:IsShown() and not MerchantFrame:IsShown()
end

local function UpdateSortButton()
    if sortButton then sortButton:SetEnabled(CanSort()) end
end

local function AutoSortEnabled()
    return MovimientoPorClicDB and MovimientoPorClicDB.autoSortBags == true
end

local function QueueSort()
    if not AutoSortEnabled() or sortTimer then return end
    sortTimer = C_Timer.NewTimer(0.35, function()
        sortTimer = nil
        if not AutoSortEnabled() then return end
        if InCombatLockdown() then
            sortAfterCombat = true
        elseif CanSort() then
            C_Container.SortBags()
        end
    end)
end

local function ItemButton(bag, slot)
    local key = bag .. ":" .. slot
    local button = slots[key]
    if not button then
        button = CreateFrame("ItemButton", nil, content, "ContainerFrameItemButtonTemplate")
        button:SetBagID(bag)
        button:SetID(slot)
        local click = button:GetScript("OnClick")
        button:SetScript("OnClick", function(self, mouseButton, ...)
            if mouseButton == "LeftButton" and IsAltKeyDown() and not CursorBusy() then
                local info = C_Container.GetContainerItemInfo(bag, slot)
                if info then
                    local db = MovimientoPorClicDB
                    db.bagFavorites = db.bagFavorites or {}
                    db.bagFavorites[info.itemID] = not IsFavorite(info) or nil
                    Refresh()
                    return
                end
            end
            click(self, mouseButton, ...)
        end)
        slots[key] = button
    end
    return button
end

local function DrawItem(button, info, quest)
    button:SetHasItem(info ~= nil)
    button:SetItemButtonTexture(info and info.iconFileID)
    button:SyncAppearanceWithHasItem()
    SetItemButtonQuality(button, info and info.quality, info and info.hyperlink, false, info and info.isBound)
    SetItemButtonCount(button, info and info.stackCount or 0)
    SetItemButtonDesaturated(button, info and info.isLocked or false)
    button:SetReadable(info and info.isReadable)
    button:UpdateQuestItem(quest and quest.isQuestItem, quest and quest.questID, quest and quest.isActive)
    button:UpdateCooldown(info ~= nil)
    button:CheckUpdateTooltip(GameTooltip:GetOwner())
end

Refresh = function()
    if not window or not window:IsShown() then return end
    UpdateSortButton()
    -- Keep the target under the cursor in place during a drag or stack split.
    if CursorBusy() and next(slots) then return end

    local items, shown, free, capacity = {}, {}, 0, 0
    local query = SearchKey(search:GetText():match("^%s*(.-)%s*$"))
    for index in ipairs(groups) do items[index] = {} end
    for bag = bagIndex.Keyring, bagIndex.ReagentBag do
        local count = bag == bagIndex.Keyring and GetKeyRingSize() or C_Container.GetContainerNumSlots(bag)
        if bag ~= bagIndex.Keyring then capacity = capacity + count end
        for slot = 1, count do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info or bag ~= bagIndex.Keyring then
                if not info then free = free + 1 end
                local quest = info and C_Container.GetContainerItemQuestInfo(bag, slot)
                local group = Category(bag, info, quest)
                local favorite = IsFavorite(info)
                if query == "" or (info and (
                    SearchKey(info.itemName or ""):find(query, 1, true)
                    or SearchKey(groups[group]):find(query, 1, true)
                    or favorite and SearchKey(groups[11]):find(query, 1, true))) then
                    local category = items[favorite and 11 or group]
                    category[#category + 1] = {bag = bag, slot = slot, info = info, quest = quest}
                end
            end
        end
    end

    local y = 4
    for _, index in ipairs(groupOrder) do
        local entries, heading = items[index], headings[index]
        heading:SetShown(#entries > 0)
        if #entries > 0 then
            heading:ClearAllPoints()
            heading:SetPoint("TOPLEFT", content, "TOPLEFT", 3, -y)
            heading:SetText(groups[index])
            y = y + 20
            for position, entry in ipairs(entries) do
                local button = ItemButton(entry.bag, entry.slot)
                local row, column = math.floor((position - 1) / columns), (position - 1) % columns
                button:ClearAllPoints()
                button:SetPoint("TOPLEFT", content, "TOPLEFT", 3 + column * step, -y - row * step)
                button:Show()
                DrawItem(button, entry.info, entry.quest)
                shown[button] = true
            end
            y = y + math.ceil(#entries / columns) * step + 6
        end
    end
    empty:SetShown(not next(shown))
    for _, button in pairs(slots) do
        if not shown[button] then button:Hide() end
    end
    local viewport = math.min(440, UIParent:GetHeight() * 0.7)
    local height = math.max(76, math.min(viewport, y))
    content:SetHeight(math.max(y, height))
    window:SetHeight(height + 103)
    scroll:SetVerticalScroll(math.min(scroll:GetVerticalScroll(), math.max(0, y - height)))
    space:SetText(("%d de %d espacios libres"):format(free, capacity))
end

local function CreateWindow()
    window = CreateFrame("Frame", "TrailwardBagWindow", UIParent, "BackdropTemplate")
    window:SetWidth(width)
    window:SetPoint("RIGHT", UIParent, "RIGHT", -240, 0)
    window:SetFrameStrata("DIALOG")
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:EnableMouse(true)
    window:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
        insets = {left = 3, right = 3, top = 3, bottom = 3},
    })
    window:SetBackdropColor(0.10, 0.07, 0.05, 0.98)
    window:SetBackdropBorderColor(0.83, 0.65, 0.36)
    table.insert(UISpecialFrames, window:GetName())

    local header = CreateFrame("Frame", nil, window)
    header:SetPoint("TOPLEFT", 12, -5)
    header:SetPoint("TOPRIGHT", -34, -5)
    header:SetHeight(30)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() window:StartMoving() end)
    header:SetScript("OnDragStop", function() window:StopMovingOrSizing() end)
    window:SetScript("OnHide", function()
        window:StopMovingOrSizing()
        for _, button in pairs(slots) do
            if GameTooltip:IsOwned(button) then GameTooltip:Hide(); break end
        end
    end)

    local title = header:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("LEFT", 1, 0)
    title:SetText("Mochila por categorías")
    local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -3, -3)
    close:SetScript("OnClick", function() window:Hide() end)

    scroll = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 12, -67)
    scroll:SetPoint("BOTTOMRIGHT", -24, 36)
    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(width - 36, 1)
    scroll:SetScrollChild(content)
    for index in ipairs(groups) do
        headings[index] = content:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    end
    empty = content:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    empty:SetPoint("TOPLEFT", 3, -8)
    empty:SetText("No hay objetos que coincidan.")

    search = CreateFrame("EditBox", nil, window, "SearchBoxTemplate")
    search:SetSize(168, 22)
    search:SetPoint("TOPLEFT", 17, -36)
    search:SetAutoFocus(false)
    search:HookScript("OnTextChanged", function()
        scroll:SetVerticalScroll(0)
        if sortButton then Refresh() end
    end)
    local favoriteHint = window:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    favoriteHint:SetPoint("TOPRIGHT", -16, -43)
    favoriteHint:SetText("Alt + clic para favoritos")

    space = window:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    space:SetPoint("BOTTOMLEFT", 14, 14)
    sortButton = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
    sortButton:SetSize(106, 22)
    sortButton:SetPoint("BOTTOMRIGHT", -12, 9)
    sortButton:SetText("Ordenar ahora")
    sortButton:SetScript("OnClick", function()
        if CanSort() then C_Container.SortBags() end
    end)
    StackSplitFrame:HookScript("OnHide", function() C_Timer.After(0, Refresh) end)
end

local lowSpace
local function CheckBagSpace()
    local db = MovimientoPorClicDB
    if not db or not db.bagSpaceWarning then lowSpace = nil; return end
    local free, capacity = 0, 0
    for bag = bagIndex.Backpack, bagIndex.Bag_4 do
        local available, family = C_Container.GetContainerNumFreeSlots(bag)
        if family == 0 then
            free = free + (available or 0)
            capacity = capacity + C_Container.GetContainerNumSlots(bag)
        end
    end
    if capacity == 0 then return end
    if free > 3 then
        lowSpace = nil
    elseif not lowSpace then
        lowSpace = true
        UIErrorsFrame:AddMessage(("Trailward • Espacios libres en bolsas generales: %d"):format(free), 1, 0.79, 0.4)
    end
end
addon.CheckBagSpace = CheckBagSpace

function addon.OpenBags()
    if not window then CreateWindow() end
    window:Show()
    Refresh()
    QueueSort()
end

function addon.ToggleBags()
    if window and window:IsShown() then
        window:Hide()
    else
        addon.OpenBags()
    end
end

local bagShortcut, shortcutBound

function addon.RefreshBagShortcut()
    if InCombatLockdown() then return end
    local db = MovimientoPorClicDB
    local action = GetBindingAction("B")
    local useCategories = db and db.bagCategoriesOnB == true
        and (action == "" or action == "TOGGLEBACKPACK" or action == "OPENALLBAGS" or action == "TOGGLEALLBAGS")
    if useCategories then
        if shortcutBound then return end
        if not bagShortcut then
            bagShortcut = CreateFrame("Button", "TrailwardCategorizedBackpackShortcut", UIParent)
            bagShortcut:RegisterForClicks("AnyUp")
            bagShortcut:SetScript("OnClick", addon.ToggleBags)
        end
        shortcutBound = true
        SetOverrideBindingClick(bagShortcut, false, "B", bagShortcut:GetName())
    elseif shortcutBound then
        shortcutBound = nil
        ClearOverrideBindings(bagShortcut)
    end
end

local function AddCategoryMenu(_, root)
    root:CreateDivider()
    root:CreateButton("Ver por categorías con Trailward", addon.OpenBags)
end
Menu.ModifyMenu("MENU_CONTAINER_FRAME_COMBINED", AddCategoryMenu)
Menu.ModifyMenu("MENU_CONTAINER_FRAME", function(owner, root)
    if owner:GetParent():GetBagID() == bagIndex.Backpack then
        AddCategoryMenu(owner, root)
    end
end)

EventRegistry:RegisterCallback("ContainerFrame.OpenBag", function(_, container)
    if container:IsCombinedBagContainer() or container:GetBagID() == bagIndex.Backpack then
        QueueSort()
    end
end, addon)

local events = CreateFrame("Frame")
for _, event in ipairs({
    "BAG_UPDATE_DELAYED", "BAG_UPDATE_COOLDOWN", "ITEM_LOCK_CHANGED",
    "GET_ITEM_INFO_RECEIVED", "UNIT_QUEST_LOG_CHANGED", "CURSOR_UPDATE", "CURRENT_SPELL_CAST_CHANGED",
    "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "LOOT_OPENED", "LOOT_CLOSED",
    "TRADE_SHOW", "TRADE_CLOSED", "MERCHANT_SHOW", "MERCHANT_CLOSED", "DISPLAY_SIZE_CHANGED",
    "PLAYER_ENTERING_WORLD", "UPDATE_BINDINGS",
}) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_ENTERING_WORLD" or event == "UPDATE_BINDINGS" or event == "PLAYER_REGEN_ENABLED" then
        addon.RefreshBagShortcut()
    end
    if event == "UPDATE_BINDINGS" then return end
    if event == "BAG_UPDATE_DELAYED" or event == "PLAYER_ENTERING_WORLD" then CheckBagSpace() end
    if event == "LOOT_OPENED" then
        looting = true
    elseif event == "LOOT_CLOSED" then
        if looting then QueueSort() end
        looting = false
    elseif event == "PLAYER_REGEN_ENABLED" and sortAfterCombat then
        sortAfterCombat = nil
        QueueSort()
    end
    if event == "BAG_UPDATE_COOLDOWN" then
        if window and window:IsShown() then
            for _, button in pairs(slots) do
                if button:IsShown() then button:UpdateCooldown(button:HasItem()) end
            end
        end
    else
        Refresh()
    end
end)
