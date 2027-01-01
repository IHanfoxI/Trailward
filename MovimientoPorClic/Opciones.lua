local _, addon = ...
local L = addon.L
local media = "Interface\\AddOns\\MovimientoPorClic\\"
local white = "Interface\\Buttons\\WHITE8X8"
local gold = {0.93, 0.74, 0.38}
local sidebarWidth, pageWidth, windowHeight, rowHeight = 190, 560, 680, 36
local window, selectedPage, selectedLanguage, applyLanguage
local pages = {}

local function Text(parent, font, value)
    local text = parent:CreateFontString(nil, "ARTWORK", addon.Font(font))
    text:SetText(value)
    return text
end

local function Fill(parent, layer, r, g, b, a)
    local texture = parent:CreateTexture(nil, layer)
    texture:SetColorTexture(r, g, b, a)
    return texture
end

local function Box(frame, r, g, b, a, border)
    frame:SetBackdrop({bgFile = white, edgeFile = white, edgeSize = 1})
    frame:SetBackdropColor(r, g, b, a)
    frame:SetBackdropBorderColor(border, border, border, 1)
end

local function Button(parent, caption, width, action, accent)
    local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
    button:SetSize(width, 26)
    Box(button, 0.11, 0.11, 0.12, 1, 0.34)
    if accent then button:SetBackdropBorderColor(gold[1], gold[2], gold[3]) end
    button:SetNormalFontObject(addon.Font("GameFontHighlightSmall"))
    button:SetDisabledFontObject(addon.Font("GameFontDisableSmall"))
    button:SetText(caption)
    local highlight = Fill(button, "HIGHLIGHT", gold[1], gold[2], gold[3], 0.16)
    highlight:SetPoint("TOPLEFT", 1, -1)
    highlight:SetPoint("BOTTOMRIGHT", -1, 1)
    button:SetScript("OnClick", action)
    return button
end

addon.ui = {Text = Text, Fill = Fill, Box = Box, Button = Button}

-- Controls read their setting again whenever the window opens, a page is selected, or anything
-- changes. OnShow is not enough: WoW does not fire it for a frame that is already shown.
local function Sync()
    if not window then return end
    for _, page in ipairs(pages) do
        for _, sync in ipairs(page.sync) do sync() end
    end
    applyLanguage:SetEnabled(selectedLanguage ~= addon.GetLanguagePreference() and not InCombatLockdown())
end

local function SelectPage(page)
    selectedPage = page
    for _, other in ipairs(pages) do
        local selected = other == page
        other.frame:SetShown(selected)
        other.tab.accent:SetShown(selected)
        other.tab.background:SetShown(selected)
        other.tab.label:SetTextColor(selected and gold[1] or 0.86, selected and gold[2] or 0.86,
            selected and gold[3] or 0.86)
    end
    Sync()
end

local function Page(name, description, iconName)
    local page = {sync = {}, y = -84}
    page.frame = CreateFrame("Frame", nil, window)
    page.frame:SetPoint("TOPLEFT", sidebarWidth, 0)
    page.frame:SetPoint("BOTTOMRIGHT", 0, 50)
    local title = Text(page.frame, "GameFontHighlightLarge", name)
    title:SetPoint("TOPLEFT", 22, -20)
    local detail = Text(page.frame, "GameFontHighlightSmall", description)
    detail:SetPoint("TOPLEFT", 22, -44)
    detail:SetTextColor(0.62, 0.62, 0.65)

    local tab = CreateFrame("Button", nil, window)
    tab:SetSize(sidebarWidth - 20, 38)
    tab:SetPoint("TOPLEFT", 10, -84 - #pages * 42)
    tab.background = Fill(tab, "BACKGROUND", 1, 1, 1, 0.08)
    tab.background:SetAllPoints()
    tab.accent = Fill(tab, "ARTWORK", gold[1], gold[2], gold[3], 1)
    tab.accent:SetPoint("TOPLEFT")
    tab.accent:SetPoint("BOTTOMLEFT")
    tab.accent:SetWidth(3)
    Fill(tab, "HIGHLIGHT", 1, 1, 1, 0.05):SetAllPoints()
    local icon = tab:CreateTexture(nil, "ARTWORK")
    icon:SetSize(24, 24)
    icon:SetPoint("LEFT", 12, 0)
    icon:SetTexture("Interface\\Icons\\" .. iconName)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    tab.label = Text(tab, "GameFontHighlight", name)
    tab.label:SetPoint("LEFT", icon, "RIGHT", 10, 0)
    tab.label:SetPoint("RIGHT", -4, 0)
    tab.label:SetJustifyH("LEFT")
    tab:SetScript("OnClick", function() SelectPage(page) end)
    page.tab = tab
    pages[#pages + 1] = page
    return page
end

local function Section(page, name)
    if page.y < -84 then page.y = page.y - 14 end
    local text = Text(page.frame, "GameFontHighlightSmall", name)
    text:SetPoint("TOPLEFT", 22, page.y)
    text:SetTextColor(0.62, 0.62, 0.65)
    page.y = page.y - 18
end

local function Row(page, caption, height)
    height = height or rowHeight
    local row = CreateFrame("Frame", nil, page.frame, "BackdropTemplate")
    row:SetSize(pageWidth - 44, height)
    row:SetPoint("TOPLEFT", 22, page.y)
    Box(row, 0.13, 0.13, 0.14, 1, 0.22)
    -- Neighbouring rows share a border line.
    page.y = page.y - height + 1
    if caption then
        row.label = Text(row, "GameFontHighlight", caption)
        row.label:SetPoint("LEFT", 14, 0)
    end
    return row
end

local function Note(page, value)
    local text = Text(page.frame, "GameFontHighlightSmall", value)
    text:SetPoint("TOPLEFT", 24, page.y - 8)
    text:SetWidth(pageWidth - 48)
    text:SetJustifyH("LEFT")
    text:SetTextColor(0.62, 0.62, 0.65)
    page.y = page.y - 26
end

local function Choice(page, caption, read, write, available)
    local row = Row(page, caption)
    local switch = CreateFrame("CheckButton", nil, row)
    switch:SetAllPoints()
    Fill(switch, "HIGHLIGHT", 1, 1, 1, 0.03):SetAllPoints()
    local track = switch:CreateTexture(nil, "ARTWORK")
    track:SetTexture(media .. "Pildora")
    track:SetSize(40, 20)
    track:SetPoint("RIGHT", -14, 0)
    local knob = switch:CreateTexture(nil, "OVERLAY")
    knob:SetTexture(media .. "Circulo")
    knob:SetSize(16, 16)

    page.sync[#page.sync + 1] = function()
        local on, enabled = read() == true, not available or available()
        switch:SetChecked(on)
        switch:SetEnabled(enabled)
        knob:ClearAllPoints()
        knob:SetPoint("CENTER", track, "CENTER", on and 10 or -10, 0)
        track:SetVertexColor(on and 0.83 or 0.31, on and 0.66 or 0.31, on and 0.36 or 0.34)
        row:SetAlpha(enabled and 1 or 0.45)
    end
    switch:SetScript("OnClick", function()
        write(not read())
        Sync()
    end)
    return switch
end

local function Toggle(page, caption, key, change)
    return Choice(page, caption,
        function() return MovimientoPorClicDB[key] == true end,
        function(value)
            MovimientoPorClicDB[key] = value
            if change then change() end
        end)
end

local function Stepper(page, caption, key, range, read, change, unit, available)
    local row = Row(page, caption)
    local value = Text(row, "GameFontHighlightSmall", "")
    local function Change(direction)
        local changed = read(key) + direction * range.step
        MovimientoPorClicDB[key] = math.max(range.minimum, math.min(range.maximum, changed))
        change()
        Sync()
    end
    local plus = Button(row, "+", 28, function() Change(1) end)
    plus:SetPoint("RIGHT", -14, 0)
    value:SetPoint("RIGHT", plus, "LEFT", 0, 0)
    value:SetWidth(58)
    local minus = Button(row, "-", 28, function() Change(-1) end)
    minus:SetPoint("RIGHT", value, "LEFT", 0, 0)
    page.sync[#page.sync + 1] = function()
        local current = read(key)
        value:SetText(("%d%s"):format(current, unit or ""))
        local enabled = not available or available()
        minus:SetEnabled(enabled and current > range.minimum)
        plus:SetEnabled(enabled and current < range.maximum)
        row:SetAlpha(enabled and 1 or 0.45)
    end
end

local function DropdownControl(parent, width, options, read, write)
    local control = CreateFrame("DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
    control:SetWidth(width)
    control:SetDefaultText(options[1].label)
    if control.Text then control.Text:SetFontObject(addon.Font("GameFontHighlight")) end
    control:SetupMenu(function(_, menu)
        for _, option in ipairs(options) do
            local radio = menu:CreateRadio(option.label, function(value) return read() == value end, write, option.key)
            if addon.Font("GameFontHighlight") ~= "GameFontHighlight" then
                radio:AddInitializer(function(button)
                    button.fontString:SetFontObject(addon.Font("GameFontHighlight"))
                end)
            end
        end
    end)
    return control
end

local function Dropdown(page, caption, options, read, write)
    local control = DropdownControl(Row(page, caption), 220, options, read, write)
    control:SetPoint("RIGHT", -12, 0)
    page.sync[#page.sync + 1] = function() control:GenerateMenu() end
end

local function ButtonRow(page, ...)
    local row, previous = Row(page), nil
    for _, info in ipairs({...}) do
        local button = Button(row, info[1], 190, info[2])
        if previous then
            button:SetPoint("LEFT", previous, "RIGHT", 10, 0)
        else
            button:SetPoint("LEFT", 14, 0)
        end
        previous = button
    end
end

-- Thumbnails of every arrow design in one row.
local function ArrowPicker(page)
    local row = Row(page, nil, 58)
    local name = Text(row, "GameFontHighlightSmall", "")
    name:SetPoint("BOTTOM", 0, 5)
    name:SetTextColor(gold[1], gold[2], gold[3])
    local step = (pageWidth - 52) / #addon.arrowDesigns
    for index, design in ipairs(addon.arrowDesigns) do
        local button = CreateFrame("Button", nil, row)
        button:SetSize(step - 4, 38)
        button:SetPoint("TOPLEFT", 4 + (index - 1) * step, -3)
        local selected = Fill(button, "BACKGROUND", gold[1], gold[2], gold[3], 0.3)
        selected:SetAllPoints()
        Fill(button, "HIGHLIGHT", 1, 1, 1, 0.1):SetAllPoints()
        local icon = button:CreateTexture(nil, "ARTWORK")
        icon:SetSize(34, 34)
        icon:SetPoint("CENTER")
        icon:SetTexture(addon.ArrowTexture(design))
        button.design = design.key
        button:SetScript("OnEnter", function() name:SetText(L(design.name)) end)
        button:SetScript("OnLeave", function() name:SetText(L(addon.ReadArrowDesign().name)) end)
        button:SetScript("OnClick", function()
            MovimientoPorClicDB.arrowDesign = design.key
            addon.ApplyArrowDesign()
            Sync()
        end)
        page.sync[#page.sync + 1] = function() selected:SetShown(addon.ReadArrowDesign() == design) end
    end
    page.sync[#page.sync + 1] = function() name:SetText(L(addon.ReadArrowDesign().name)) end
end

local function HealthTextDropdown(page, key, default)
    Dropdown(page, L("Health text"), {
        {key = "off", label = L("No text")},
        {key = "numero", label = L("Number")},
        {key = "porcentaje", label = L("Percentage")},
        {key = "ambos", label = L("Number and percentage")},
    }, function() return MovimientoPorClicDB[key] or default end, function(value)
        MovimientoPorClicDB[key] = value
        addon.RefreshBars()
    end)
end

local function PlaceDropdown(page, key, default)
    Dropdown(page, L("Where to show them"), {
        {key = "above", label = L("Above them")},
        {key = "list", label = L("In a list on screen")},
    }, function() return MovimientoPorClicDB[key] or default end, function(value)
        MovimientoPorClicDB[key] = value
        addon.ApplyBarPlaces()
    end)
end

local function ListButtons(page, name)
    Section(page, L("List position"))
    ButtonRow(page, {L("Move the list"), function() addon.ToggleListHandle(name) end},
        {L("Reset position"), function() addon.ResetList(name) end})
end

local function ResourceToggle(page, key, visibilityKey)
    Choice(page, L("Show the mana, energy, or other resource bar"),
        function() return MovimientoPorClicDB[key] ~= false end,
        function(value)
            MovimientoPorClicDB[key] = value
            addon.RefreshBars()
        end, function() return MovimientoPorClicDB[visibilityKey] == true end)
end

local function BuildGeneral()
    local page = Page(L("Movement and quests"), L("Right-click movement, loot, and quest dialogue"),
        "Ability_Rogue_Sprint")
    Section(page, L("Movement and loot"))
    Choice(page, L("Move with right-click"),
        function() return addon.ReadMovement() == "1" end,
        function(value)
            if addon.SetMovement(value) then MovimientoPorClicDB.initialized = true end
        end)
    Choice(page, L("Auto-loot items"),
        function() return C_CVar.GetCVar("autoLootDefault") == "1" end,
        function(enabled)
            local value = enabled and "1" or "0"
            pcall(C_CVar.SetCVar, "autoLootDefault", value)
            if C_CVar.GetCVar("autoLootDefault") ~= value then
                addon.Say(L("WoW could not change the auto-loot setting."))
            end
        end)
    Section(page, L("Quest dialogue"))
    Toggle(page, L("Accept quests when talking to the quest giver"), "autoAccept")
    Toggle(page, L("Turn in quests with no reward choice"), "autoTurnIn")
    Note(page, L("Hold Shift when starting a conversation to handle it manually."))
end

local function BuildNavigation()
    local page = Page(L("Navigation"), L("Arrow, compass, and routes"), "INV_Misc_Map_01")
    local size, read = addon.navigationSize, addon.ReadNavigationSize
    Section(page, L("On-screen navigation"))
    Toggle(page, L("Show the quest arrow"), "questArrow", addon.RefreshArrow)
    Stepper(page, L("Arrow size"), "questArrowSize", size, read, addon.ApplyNavigationSizes, "%")
    Toggle(page, L("Show the horizontal compass"), "questCompass", addon.RefreshArrow)
    Stepper(page, L("Compass size"), "questCompassSize", size, read, addon.ApplyNavigationSizes, "%")
    Toggle(page, L("Use yards and miles"), "imperialDistance", addon.RefreshArrow)
    Choice(page, L("Arrow back to your body when you die"),
        function() return MovimientoPorClicDB.corpseArrow ~= false end,
        function(value)
            MovimientoPorClicDB.corpseArrow = value
            addon.RefreshArrow()
        end)
    Choice(page, L("Quest experience on the XP bar"),
        function() return MovimientoPorClicDB.questExperience ~= false end,
        function(value)
            MovimientoPorClicDB.questExperience = value
            addon.RefreshExperience()
        end)
    Choice(page, L("Quest item button (Shift-drag to move)"),
        function() return MovimientoPorClicDB.questItemButton ~= false end,
        function(value)
            MovimientoPorClicDB.questItemButton = value
            addon.RefreshQuestItem()
        end)
    Section(page, L("Arrow design"))
    ArrowPicker(page)
    Section(page, L("Arrow and compass position"))
    ButtonRow(page, {L("Preview and move"), function()
        window:Hide()
        addon.ToggleNavigationPreview(addon.OpenOptions)
    end}, {L("Reset positions"), addon.ResetNavigationPositions})
    Note(page, L("Drag the indicators and click Done."))
    Section(page, L("Quest routes"))
    ButtonRow(page, {L("Open route menu"), addon.OpenRouteMenu})
    Note(page, L("You can also open Route from the world map."))
end

local function BuildWorldArrow()
    local page = Page(L("World arrow"), L("The marker over your destination in the world"), "Ability_Hunter_SniperShot")
    Section(page, L("World arrow"))
    Toggle(page, L("Show the world marker and announce arrival"), "questWorldMarker", addon.RefreshArrow)
    Choice(page, L("Set the world arrow automatically"),
        function() return MovimientoPorClicDB.autoWorldArrow == true and MovimientoPorClicDB.questWorldMarker == true end,
        addon.SetAutoWorldArrow)
    Stepper(page, L("Size"), "worldMarkerSize", addon.worldMarkerSize, addon.ReadNavigationSize,
        addon.ApplyArrowDesign, "%")
    local designs = {{key = "same", label = L("Same as the top arrow")}}
    for _, design in ipairs(addon.arrowDesigns) do
        designs[#designs + 1] = {key = design.key, label = L(design.name)}
    end
    Dropdown(page, L("Arrow design"), designs,
        function() return MovimientoPorClicDB.worldArrowDesign or "same" end,
        function(value)
            MovimientoPorClicDB.worldArrowDesign = value
            addon.ApplyArrowDesign()
        end)
end

local function BuildBackpack()
    local page = Page(L("Backpack"), L("B shortcut, auto-sort, and bag space alert"), "INV_Misc_Bag_08")
    Section(page, L("Inventory"))
    Toggle(page, L("Open the categorized backpack with B"), "bagCategoriesOnB", addon.RefreshBagShortcut)
    Toggle(page, L("Sort bags when opening the backpack or looting"), "autoSortBags")
    Toggle(page, L("Warn when three or fewer general bag slots are free"), "bagSpaceWarning", addon.CheckBagSpace)
    Choice(page, L("Show item level on equipment"),
        function() return MovimientoPorClicDB.bagItemLevel ~= false end,
        function(value)
            MovimientoPorClicDB.bagItemLevel = value
            addon.RefreshBags()
        end)
    Section(page, L("At a merchant"))
    Toggle(page, L("Sell grey items automatically"), "autoSellJunk")
    Toggle(page, L("Repair automatically"), "autoRepair")
    Note(page, L("Hold Shift to skip both. Favorites are never sold."))
    Section(page, L("Categorized backpack"))
    ButtonRow(page, {L("View categories"), function()
        window:Hide()
        addon.OpenBags()
    end})
    Note(page, L("In Trailward's backpack, Alt-left-click to change a favorite."))
end

local function BuildPlayerBars()
    local page = Page(L("Your character"), L("Style, text, and position of your own bars"), "Spell_Holy_PowerWordShield")
    Section(page, L("Health and resource"))
    Toggle(page, L("Show my health and resource"), "barsPlayer", addon.RefreshBars)
    ResourceToggle(page, "barsPlayerPower", "barsPlayer")
    Dropdown(page, L("Bar style"), {
        {key = "arcs", label = L("Arcs beside my character")},
        {key = "above", label = L("Bar above my character")},
        {key = "below", label = L("Fixed bar at the bottom")},
    }, addon.ReadPlayerStyle, function(value)
        MovimientoPorClicDB.playerBarStyle = value
        addon.RefreshBars()
        addon.ApplyPlayerBars()
        Sync()
    end)
    HealthTextDropdown(page, "playerHealthText", "ambos")
    Section(page, L("Size and position"))
    for _, bar in ipairs({
        {"playerBarSize", L("Size"), "%"},
        {"playerBarHeight", L("Height on screen")},
        {"playerArcDistance", L("Distance between the arcs and my character"), nil,
            function() return addon.ReadPlayerStyle() == "arcs" end},
    }) do
        Stepper(page, bar[2], bar[1], addon.playerBars[bar[1]], addon.ReadPlayerBar, addon.ApplyPlayerBars,
            bar[3], bar[4])
    end
    ButtonRow(page, {L("Edit mode"), function()
        if addon.OpenEditMode(addon.OpenOptions) then window:Hide() end
    end}, {L("Reset positions"), function()
        addon.ResetPlayerBars()
        Sync()
    end})
    Note(page, L("In edit mode you move the bars with the mouse. You can also type /trailward edit."))
end

local function BuildGroupBars()
    local page = Page(L("Group"), L("Health and resource of your party or raid"), "Spell_Holy_PrayerOfHealing")
    Section(page, L("Party or raid members"))
    Toggle(page, L("Show their health bars"), "barsGroup", addon.ApplyBarPlaces)
    ResourceToggle(page, "barsGroupPower", "barsGroup")
    PlaceDropdown(page, "groupPlace", "list")
    HealthTextDropdown(page, "groupHealthText", "ambos")
    Choice(page, L("Outline teammates with effects I can dispel"),
        function() return MovimientoPorClicDB.dispelWarning ~= false end,
        function(value)
            MovimientoPorClicDB.dispelWarning = value
            addon.RefreshBars()
        end)
    ListButtons(page, "group")
    Note(page, L("If WoW blocks your teammates' nameplates, as in dungeons, use the list."))
    page.y = page.y - 14
    Note(page, L("WoW can hide effects in combat. While it does, the dispel outline cannot show."))
end

local function BuildEnemyBars()
    local page = Page(L("Enemies"), L("Health and resource of nearby enemies"), "Ability_Warrior_Challange")
    Section(page, L("Enemies"))
    Dropdown(page, L("When to show them"), {
        {key = "off", label = L("Disabled")},
        {key = "siempre", label = L("Always visible")},
        {key = "combate", label = L("Only in combat with you")},
    }, function() return MovimientoPorClicDB.barras or "off" end, addon.BarsCommand)
    PlaceDropdown(page, "enemyPlace", "above")
    HealthTextDropdown(page, "enemyHealthText", "off")
    Choice(page, L("Mark what my finishing ability takes from my target"),
        function() return MovimientoPorClicDB.killHint ~= false end,
        function(value)
            MovimientoPorClicDB.killHint = value
            addon.RefreshBars()
        end)
    ButtonRow(page, {L("Forget learned damage"), function() addon.ResetKillLearning() end})
    Choice(page, L("Show my effects on my target"),
        function() return MovimientoPorClicDB.targetEffects ~= false end,
        function(value)
            MovimientoPorClicDB.targetEffects = value
            addon.RefreshBars()
        end)
    Choice(page, L("In a group, outline enemies attacking me or about to"),
        function() return MovimientoPorClicDB.threatBorder ~= false end,
        function(value)
            MovimientoPorClicDB.threatBorder = value
            addon.RefreshBars()
        end)
    Note(page, L("WoW can hide your effects in combat. While it does, their icons are not shown."))
    ListButtons(page, "enemy")
end

local function BuildEffects()
    local page = Page(L("Bar effects"), L("These effects apply to every Trailward bar"), "Spell_Holy_HolyBolt")
    Section(page, L("Frame"))
    Dropdown(page, L("Frame style"), {
        {key = "classic", label = L("Classic bronze")},
        {key = "steel", label = L("Steel")},
        {key = "minimal", label = L("Minimal")},
        {key = "flat", label = L("No frame")},
    }, addon.ReadFrameStyle, function(value)
        MovimientoPorClicDB.barFrame = value
        addon.RefreshBars()
    end)
    Note(page, L("The arcs beside your character take a thin edge in the frame's color."))
    Choice(page, L("Frame WoW's cast bars too"),
        function() return MovimientoPorClicDB.castFrame ~= false end,
        function(value)
            MovimientoPorClicDB.castFrame = value
            addon.RefreshBars()
        end)
    Section(page, L("Effects"))
    for _, effect in ipairs({
        {"barFlare", L("Bright flare at the tip")},
        {"barGlow", L("Glow around the bar")},
        {"barSmooth", L("Smooth movement")},
        {"barTrail", L("Light trail when losing health")},
        {"barLowHealth", L("Red pulse at low health")},
    }) do
        local key = effect[1]
        Choice(page, effect[2], function() return MovimientoPorClicDB[key] ~= false end, function(value)
            MovimientoPorClicDB[key] = value
            addon.ApplyBarEffects()
        end)
    end
end

local function BuildLanguage()
    applyLanguage = Button(window, L("Apply and reload UI"), sidebarWidth - 20, function()
        if InCombatLockdown() then return end
        MovimientoPorClicDB.language = selectedLanguage
        ReloadUI()
    end)
    applyLanguage:SetPoint("BOTTOMLEFT", 10, 34)
    local options = {{key = "auto", label = L("Game language")}}
    for _, option in ipairs(addon.languages) do
        if addon.HasLanguage(option.key) then options[#options + 1] = option end
    end
    local control = DropdownControl(window, sidebarWidth - 20, options, function() return selectedLanguage end, function(value)
        selectedLanguage = value
        Sync()
    end)
    control:SetPoint("BOTTOMLEFT", applyLanguage, "TOPLEFT", 0, 8)
    window.language = control
    local label = Text(window, "GameFontHighlightSmall", L("Addon language"))
    label:SetPoint("BOTTOMLEFT", control, "TOPLEFT", 2, 5)
    label:SetTextColor(0.62, 0.62, 0.65)
    local credit = Text(window, "GameFontDisableSmall", "By Hanfox - DCC")
    credit:SetPoint("BOTTOMLEFT", 12, 12)
end

local function CreateWindow()
    window = CreateFrame("Frame", "TrailwardOptionsWindow", UIParent, "BackdropTemplate")
    window:Hide()
    window:SetSize(sidebarWidth + pageWidth, windowHeight)
    window:SetPoint("CENTER")
    window:SetFrameStrata("HIGH")
    window:SetToplevel(true)
    window:SetClampedToScreen(true)
    window:SetMovable(true)
    window:EnableMouse(true)
    window:RegisterForDrag("LeftButton")
    window:SetScript("OnDragStart", window.StartMoving)
    window:SetScript("OnDragStop", window.StopMovingOrSizing)
    window:SetScript("OnHide", window.StopMovingOrSizing)
    Box(window, 0.07, 0.07, 0.08, 0.98, 0.28)
    addon.AddRim(window, window)
    table.insert(UISpecialFrames, window:GetName())

    local sidebar = Fill(window, "BACKGROUND", 0, 0, 0, 0.55)
    sidebar:SetPoint("TOPLEFT", 1, -1)
    sidebar:SetPoint("BOTTOMLEFT", 1, 1)
    sidebar:SetWidth(sidebarWidth - 1)
    for _, y in ipairs({-70, 50 - windowHeight}) do
        local divider = Fill(window, "ARTWORK", 0.28, 0.28, 0.28, 1)
        divider:SetHeight(1)
        divider:SetPoint("TOPLEFT", sidebarWidth, y)
        divider:SetPoint("TOPRIGHT", -1, y)
    end

    local logo = window:CreateTexture(nil, "ARTWORK")
    logo:SetTexture(media .. "Flecha")
    logo:SetSize(44, 44)
    logo:SetPoint("TOPLEFT", 12, -16)
    local title = Text(window, "GameFontNormalLarge", addon.title)
    title:SetPoint("TOPLEFT", 62, -20)
    local subtitle = Text(window, "GameFontHighlightSmall", L("Settings"))
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    subtitle:SetTextColor(0.62, 0.62, 0.65)

    local function Close() window:Hide() end
    Button(window, "X", 26, Close):SetPoint("TOPRIGHT", -16, -18)
    Button(window, L("Close"), 130, Close, true):SetPoint("BOTTOMRIGHT", -16, 12)

    BuildGeneral()
    BuildNavigation()
    BuildWorldArrow()
    BuildBackpack()
    BuildPlayerBars()
    BuildGroupBars()
    BuildEnemyBars()
    BuildEffects()
    BuildLanguage()
    window:RegisterEvent("PLAYER_REGEN_DISABLED")
    window:RegisterEvent("PLAYER_REGEN_ENABLED")
    window:SetScript("OnEvent", Sync)
end

function addon.OpenOptions()
    if not window then CreateWindow() end
    selectedLanguage = addon.GetLanguagePreference()
    window.language:GenerateMenu()
    window:Show()
    window:Raise()
    SelectPage(selectedPage or pages[1])
end

-- WoW's own settings only list a button that opens the window.
function addon.InitializeOptions()
    local panel = CreateFrame("Frame")
    panel.name = addon.title
    local title = Text(panel, "GameFontNormalLarge", addon.title)
    title:SetPoint("TOPLEFT", 16, -16)
    local detail = Text(panel, "GameFontHighlight", L("All settings are in Trailward's window. You can also type /trailward."))
    detail:SetPoint("TOPLEFT", 16, -44)
    local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    open:SetSize(180, 26)
    open:SetPoint("TOPLEFT", 16, -72)
    addon.ApplyButtonFont(open)
    open:SetText(L("Open settings"))
    open:SetScript("OnClick", function()
        SettingsPanel:Close(true)
        addon.OpenOptions()
    end)
    Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(panel, addon.title))
end
