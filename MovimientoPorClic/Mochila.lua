local _, addon = ...
local L = addon.L
local bagIndex = Enum.BagIndex
local itemClass = Enum.ItemClass
local groups = {
    "Quest items", "Equipment", "Consumables", "Materials",
    "Recipes", "Ammo", "Keys", "Other", "Junk", "Empty slots", "Favorites",
}
local groupOrder = {11, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10}
local carriedBags = {}
if bagIndex.Keyring then carriedBags[#carriedBags + 1] = bagIndex.Keyring end
for bag = bagIndex.Backpack, bagIndex.Bag_4 do carriedBags[#carriedBags + 1] = bag end
local inventory = Constants and Constants.InventoryConstants
if bagIndex.ReagentBag and inventory and (inventory.NumReagentBagSlots or 0) > 0 then
    carriedBags[#carriedBags + 1] = bagIndex.ReagentBag
end

local groupsByClassName = {
    Weapon = 2, Armor = 2, Profession = 2, Consumable = 3,
    Tradegoods = 4, Reagent = 4, Gem = 4, ItemEnhancement = 4,
    Recipe = 5, Projectile = 6, Key = 7,
}
local classGroup = {}
for name, group in pairs(groupsByClassName) do
    local class = itemClass[name]
    if class then classGroup[class] = group end
end

local function Category(bag, info, quest)
    if not info then return 10 end
    local _, _, _, _, _, class = C_Item.GetItemInfoInstant(info.itemID)
    if (quest and (quest.isQuestItem or (quest.questID or 0) > 0)) or (class and class == itemClass.Questitem) then
        return 1
    end
    if bag == bagIndex.Keyring then return 7 end
    if info.quality == Enum.ItemQuality.Poor then return 9 end
    return classGroup[class] or 8
end

local window, scroll, content, space, sortButton, search, empty, favoritesOnly
local headings, slots = {}, {}
local columns, step, width = 8, 44, 388
local looting, sortTimer, sortAfterCombat
local Refresh
local accents = {["á"] = "a", ["é"] = "e", ["í"] = "i", ["ó"] = "o", ["ú"] = "u", ["ü"] = "u",
    ["Á"] = "a", ["É"] = "e", ["Í"] = "i", ["Ó"] = "o", ["Ú"] = "u", ["Ü"] = "u", ["Ñ"] = "ñ"}

local function SearchKey(text)
    local normalized = text:gsub("[\194-\244][\128-\191]+", accents)
    return (normalized:gsub("[A-Z]", string.lower))
end

local function IsFavorite(info)
    local favorites = MovimientoPorClicDB.bagFavorites
    return info and favorites and favorites[info.itemID] == true
end

local function IsShown(frame)
    return frame and frame:IsShown()
end

local function CursorBusy()
    return GetCursorInfo() ~= nil or SpellIsTargeting() or IsShown(StackSplitFrame)
end

local function CanSort()
    return not InCombatLockdown() and not CursorBusy() and not looting
        and not IsShown(TradeFrame) and not IsShown(MerchantFrame)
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
        -- Hooked, never replaced: calling WoW's handler from here would block protected item use.
        button:HookScript("OnClick", function(_, mouseButton)
            if mouseButton == "LeftButton" and IsAltKeyDown() and not CursorBusy() then
                local info = C_Container.GetContainerItemInfo(bag, slot)
                if info then
                    local db = MovimientoPorClicDB
                    db.bagFavorites = db.bagFavorites or {}
                    db.bagFavorites[info.itemID] = not IsFavorite(info) or nil
                    Refresh()
                end
            end
        end)
        slots[key] = button
    end
    return button
end

local function ItemLevel(info)
    if not info or not info.hyperlink or MovimientoPorClicDB.bagItemLevel == false then return end
    local _, _, _, _, _, class = C_Item.GetItemInfoInstant(info.itemID)
    if class ~= itemClass.Weapon and class ~= itemClass.Armor then return end
    local read = C_Item.GetDetailedItemLevelInfo or GetDetailedItemLevelInfo
    local level = read and read(info.hyperlink)
    -- Shirts and tabards are level 1.
    return type(level) == "number" and level > 1 and level or nil
end

local function DrawItem(button, info, quest)
    if not button.level then
        button.level = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        button.level:SetPoint("TOPRIGHT", -2, -2)
    end
    button.level:SetText(ItemLevel(info) or "")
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
    local onlyFavorites = favoritesOnly:GetChecked()
    for _, bag in ipairs(carriedBags) do
        local count = C_Container.GetContainerNumSlots(bag)
        if bag ~= bagIndex.Keyring then capacity = capacity + count end
        for slot = 1, count do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info or bag ~= bagIndex.Keyring then
                if not info then free = free + 1 end
                local quest = info and C_Container.GetContainerItemQuestInfo(bag, slot)
                local group = Category(bag, info, quest)
                local favorite = IsFavorite(info)
                if (not onlyFavorites or favorite) and (query == "" or (info and (
                    SearchKey(info.itemName or ""):find(query, 1, true)
                    or SearchKey(L(groups[group])):find(query, 1, true)
                    or favorite and SearchKey(L(groups[11])):find(query, 1, true)))) then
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
            heading:SetText(L(groups[index]))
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
    local hasResults = next(shown) ~= nil
    if not hasResults then
        empty:SetText(onlyFavorites and query == "" and L("There are no favorite items in your backpack.")
            or L("No matching items."))
    end
    empty:SetShown(not hasResults)
    for _, button in pairs(slots) do
        if not shown[button] then button:Hide() end
    end
    local viewport = math.min(440, UIParent:GetHeight() * 0.7)
    local height = math.max(76, math.min(viewport, y))
    content:SetHeight(math.max(y, height))
    window:SetHeight(height + 103)
    scroll:SetVerticalScroll(math.min(scroll:GetVerticalScroll(), math.max(0, y - height)))
    space:SetText((L("%d of %d slots free")):format(free, capacity))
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
    })
    addon.AddRim(window, window)
    window:SetBackdropColor(0.10, 0.07, 0.05, 0.98)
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

    local title = header:CreateFontString(nil, "ARTWORK", addon.Font("GameFontNormalLarge"))
    title:SetPoint("LEFT", 1, 0)
    title:SetText(L("Categorized backpack"))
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
        headings[index] = content:CreateFontString(nil, "ARTWORK", addon.Font("GameFontNormal"))
    end
    empty = content:CreateFontString(nil, "ARTWORK", addon.Font("GameFontHighlight"))
    empty:SetPoint("TOPLEFT", 3, -8)

    search = CreateFrame("EditBox", nil, window, "SearchBoxTemplate")
    search:SetSize(168, 22)
    search:SetPoint("TOPLEFT", 17, -36)
    search:SetAutoFocus(false)
    search:HookScript("OnTextChanged", function()
        if CursorBusy() then return end
        scroll:SetVerticalScroll(0)
        if sortButton then Refresh() end
    end)
    favoritesOnly = CreateFrame("CheckButton", nil, window, "UICheckButtonTemplate")
    favoritesOnly:SetSize(23, 23)
    favoritesOnly:SetPoint("LEFT", search, "RIGHT", 13, 0)
    local favoriteLabel = favoritesOnly:CreateFontString(nil, "ARTWORK", addon.Font("GameFontHighlightSmall"))
    favoriteLabel:SetPoint("LEFT", favoritesOnly, "RIGHT", 3, 0)
    favoriteLabel:SetText(L("Favorites only"))
    favoritesOnly:SetScript("OnClick", function()
        if CursorBusy() then return end
        scroll:SetVerticalScroll(0)
        Refresh()
    end)

    space = window:CreateFontString(nil, "ARTWORK", addon.Font("GameFontHighlightSmall"))
    space:SetPoint("BOTTOMLEFT", 14, 14)
    sortButton = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
    sortButton:SetSize(106, 22)
    sortButton:SetPoint("BOTTOMRIGHT", -12, 9)
    addon.ApplyButtonFont(sortButton)
    sortButton:SetText(L("Sort now"))
    sortButton:SetScript("OnClick", function()
        if CanSort() then C_Container.SortBags() end
    end)
    if StackSplitFrame then
        StackSplitFrame:HookScript("OnHide", function() C_Timer.After(0, Refresh) end)
    end
end

function addon.RefreshBags()
    Refresh()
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
        UIErrorsFrame:AddMessage((L("Trailward • General bag slots free: %d")):format(free), 1, 0.79, 0.4)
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
    root:CreateButton(L("View categories with Trailward"), addon.OpenBags)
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
    "GET_ITEM_INFO_RECEIVED", "UNIT_QUEST_LOG_CHANGED", "CURSOR_CHANGED", "CURRENT_SPELL_CAST_CHANGED",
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
