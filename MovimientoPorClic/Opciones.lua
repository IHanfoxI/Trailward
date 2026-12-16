local _, addon = ...
local L = addon.L
local author = "By Hanfox - DCC"
local panel = CreateFrame("Frame")
panel.name = addon.title

local function Text(parent, font, value)
    local text = parent:CreateFontString(nil, "ARTWORK", font)
    text:SetText(value)
    return text
end

local function Button(parent, caption, width, action)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 24)
    button:SetText(caption)
    button:SetScript("OnClick", action)
    return button
end

local function Header(page, name)
    local icon = page:CreateTexture(nil, "ARTWORK")
    icon:SetTexture("Interface\\AddOns\\MovimientoPorClic\\Flecha")
    icon:SetSize(36, 36)
    icon:SetPoint("TOPLEFT", 16, -14)

    local title = Text(page, "GameFontNormalLarge", name)
    title:SetPoint("TOPLEFT", 60, -16)
    local credit = Text(page, "GameFontHighlightSmall", author)
    credit:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    credit:SetTextColor(0.86, 0.77, 0.61)

    local divider = page:CreateTexture(nil, "ARTWORK")
    divider:SetColorTexture(0.8, 0.62, 0.34, 0.52)
    divider:SetHeight(1)
    divider:SetPoint("TOPLEFT", 16, -63)
    divider:SetPoint("RIGHT", page, "RIGHT", -20, 0)
end

local category

local function HomeRow(y, name, description, iconName, destination)
    local row = CreateFrame("Button", nil, panel)
    row:SetHeight(54)
    row:SetPoint("TOPLEFT", 16, y)
    row:SetPoint("RIGHT", panel, "RIGHT", -20, 0)

    local background = row:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0.15, 0.10, 0.065, 0.8)
    local accent = row:CreateTexture(nil, "ARTWORK")
    accent:SetColorTexture(0.84, 0.63, 0.34, 0.60)
    accent:SetWidth(2)
    accent:SetPoint("TOPLEFT")
    accent:SetPoint("BOTTOMLEFT")
    local highlight = row:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(0.94, 0.72, 0.36, 0.13)

    local icon = row:CreateTexture(nil, "ARTWORK")
    icon:SetSize(30, 30)
    icon:SetPoint("LEFT", 12, 0)
    icon:SetTexture("Interface\\Icons\\" .. iconName)
    local title = Text(row, "GameFontNormal", name)
    title:SetPoint("TOPLEFT", 54, -9)
    local detail = Text(row, "GameFontHighlightSmall", description)
    detail:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -5)
    detail:SetPoint("RIGHT", row, "RIGHT", -32, 0)
    detail:SetJustifyH("LEFT")
    detail:SetMaxLines(2)
    local arrow = Text(row, "GameFontNormalLarge", "›")
    arrow:SetPoint("RIGHT", -12, 0)
    row:SetScript("OnClick", function() Settings.OpenToCategory(destination:GetID()) end)
end

local function Page(name, description, icon, y)
    local page = CreateFrame("Frame")
    Header(page, name)
    local back = Button(page, L("Home"), 70, function() Settings.OpenToCategory(category:GetID()) end)
    back:SetPoint("TOPRIGHT", -20, -23)
    local child = Settings.RegisterCanvasLayoutSubcategory(category, page, name)
    HomeRow(y, name, description, icon, child)

    local refresh = {}
    page:SetScript("OnShow", function()
        for _, sync in ipairs(refresh) do sync() end
    end)
    return page, refresh, child
end

local function Heading(page, y, value)
    local text = Text(page, "GameFontNormal", value)
    text:SetPoint("TOPLEFT", 18, y)
end

local function Note(page, y, value)
    local text = Text(page, "GameFontHighlightSmall", value)
    text:SetPoint("TOPLEFT", 18, y)
    text:SetPoint("RIGHT", page, "RIGHT", -24, 0)
    text:SetJustifyH("LEFT")
    text:SetTextColor(0.86, 0.80, 0.70)
end

local function Choice(page, refresh, y, caption, read, write, available)
    local box = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
    box:SetSize(24, 24)
    box:SetPoint("TOPLEFT", 17, y)
    local label = Text(box, "GameFontHighlight", caption)
    label:SetPoint("LEFT", box, "RIGHT", 6, 0)
    local labelButton = CreateFrame("Button", nil, box)
    labelButton:SetAllPoints(label)
    local function Sync()
        local enabled = not available or available()
        box:SetChecked(read())
        box:SetEnabled(enabled)
        labelButton:SetEnabled(enabled)
        label:SetAlpha(enabled and 1 or 0.45)
    end
    local function Choose()
        write(box:GetChecked())
        Sync()
    end
    box:SetScript("OnClick", Choose)
    labelButton:SetScript("OnClick", function() box:Click() end)
    refresh[#refresh + 1] = Sync
end

local function Toggle(page, refresh, y, caption, key, change)
    Choice(page, refresh, y, caption,
        function() return MovimientoPorClicDB[key] == true end,
        function(value)
            MovimientoPorClicDB[key] = value == true
            if change then change() end
        end)
end

local function SizeSlider(page, refresh, y, name, caption, key)
    local range = addon.navigationSize
    local slider = CreateFrame("Slider", name, page, "OptionsSliderTemplate")
    slider:SetSize(195, 16)
    slider:SetPoint("TOPLEFT", 46, y - 17)
    slider:SetMinMaxValues(range.minimum, range.maximum)
    slider:SetValueStep(range.step)
    slider:SetObeyStepOnDrag(true)
    local title = slider.Text or _G[name .. "Text"]
    local low = slider.Low or _G[name .. "Low"]
    local high = slider.High or _G[name .. "High"]
    if title then title:Hide() end
    if low then low:Hide() end
    if high then high:Hide() end

    local sync
    local valueText = Text(page, "GameFontHighlightSmall", "")
    valueText:SetPoint("BOTTOMLEFT", slider, "TOPLEFT", 0, 2)
    local function Update(_, value)
        valueText:SetText(("%s · %d %%"):format(caption, value))
        if sync then return end
        MovimientoPorClicDB[key] = value
        addon.ApplyNavigationSizes()
    end
    slider:HookScript("OnValueChanged", Update)
    local reset = Button(page, L("Reset"), 90, function() slider:SetValue(range.default) end)
    reset:SetPoint("LEFT", slider, "RIGHT", 12, 0)

    refresh[#refresh + 1] = function()
        local value = addon.ReadNavigationSize(key)
        sync = true
        slider:SetValue(value)
        Update(slider, value)
        sync = false
    end
end

local function Dropdown(page, refresh, y, options, read, write)
    local control = CreateFrame("DropdownButton", nil, page, "WowStyle1DropdownTemplate")
    control:SetPoint("TOPLEFT", 17, y)
    control:SetWidth(220)
    control:SetDefaultText(options[1].label)
    control:SetupMenu(function(_, menu)
        for _, option in ipairs(options) do
            menu:CreateRadio(option.label, function(value) return read() == value end, write, option.key)
        end
    end)
    refresh[#refresh + 1] = function() control:GenerateMenu() end
    return control
end

function addon.InitializeOptions()
    Header(panel, addon.title)
    category = Settings.RegisterCanvasLayoutCategory(panel, addon.title)
    Settings.RegisterAddOnCategory(category)

    Heading(panel, -338, L("Addon language"))
    local languageRefresh = {}
    local selectedLanguage = addon.GetLanguagePreference()
    local applyLanguage
    local function RefreshLanguageButton()
        applyLanguage:SetEnabled(selectedLanguage ~= addon.GetLanguagePreference() and not InCombatLockdown())
    end
    local languageControl = Dropdown(panel, languageRefresh, -359, {
        {key = "auto", label = L("Game language")},
        {key = "es", label = "Español"},
        {key = "en", label = "English"},
    }, function() return selectedLanguage end, function(value)
        selectedLanguage = value
        RefreshLanguageButton()
    end)
    applyLanguage = Button(panel, L("Apply and reload UI"), 158, function()
        if InCombatLockdown() then return end
        MovimientoPorClicDB.language = selectedLanguage
        ReloadUI()
    end)
    applyLanguage:SetPoint("LEFT", languageControl, "RIGHT", 8, 0)
    RefreshLanguageButton()
    panel:SetScript("OnShow", function()
        selectedLanguage = addon.GetLanguagePreference()
        RefreshLanguageButton()
        for _, sync in ipairs(languageRefresh) do sync() end
    end)
    panel:RegisterEvent("PLAYER_REGEN_DISABLED")
    panel:RegisterEvent("PLAYER_REGEN_ENABLED")
    panel:SetScript("OnEvent", RefreshLanguageButton)

    local general, generalRefresh = Page(L("Movement and quests"),
        L("Right-click movement, loot, and quest dialogue"), "Ability_Rogue_Sprint", -78)
    Heading(general, -80, L("Movement and loot"))
    Choice(general, generalRefresh, -101, L("Move with right-click"),
        function() return addon.ReadMovement() == "1" end,
        function(value)
            if addon.SetMovement(value) then MovimientoPorClicDB.initialized = true end
        end)
    Choice(general, generalRefresh, -133, L("Auto-loot items"),
        function() return C_CVar.GetCVar("autoLootDefault") == "1" end,
        function(enabled)
            local value = enabled and "1" or "0"
            pcall(C_CVar.SetCVar, "autoLootDefault", value)
            if C_CVar.GetCVar("autoLootDefault") ~= value then
                addon.Say(L("WoW could not change the auto-loot setting."))
            end
        end)
    Heading(general, -179, L("Quest dialogue"))
    Toggle(general, generalRefresh, -200, L("Accept quests when talking to the quest giver"), "autoAccept")
    Toggle(general, generalRefresh, -232, L("Turn in quests with no reward choice"), "autoTurnIn")
    Note(general, -268, L("Hold Shift when starting a conversation to handle it manually."))

    local nav, navRefresh, navCategory = Page(L("Navigation"),
        L("Arrow, compass, world marker, and routes"), "INV_Misc_Map_01", -140)
    Heading(nav, -80, L("On-screen navigation"))
    Toggle(nav, navRefresh, -101, L("Show the quest arrow"), "questArrow", addon.RefreshArrow)
    SizeSlider(nav, navRefresh, -133, "TrailwardQuestArrowSize", L("Arrow size"), "questArrowSize")
    Toggle(nav, navRefresh, -166, L("Show the horizontal compass"), "questCompass", addon.RefreshArrow)
    SizeSlider(nav, navRefresh, -198, "TrailwardQuestCompassSize", L("Compass size"), "questCompassSize")
    Toggle(nav, navRefresh, -231, L("Show the world marker and announce arrival"), "questWorldMarker", addon.RefreshArrow)
    Toggle(nav, navRefresh, -263, L("Use yards and miles"), "imperialDistance", addon.RefreshArrow)
    Heading(nav, -309, L("Arrow and compass position"))
    local preview = Button(nav, L("Preview and move"), 164, function()
        SettingsPanel:Close(true)
        if not SettingsPanel:IsShown() then
            addon.ToggleNavigationPreview(function() Settings.OpenToCategory(navCategory:GetID()) end)
        end
    end)
    preview:SetPoint("TOPLEFT", 18, -331)
    local resetPositions = Button(nav, L("Reset positions"), 165, addon.ResetNavigationPositions)
    resetPositions:SetPoint("LEFT", preview, "RIGHT", 8, 0)
    Note(nav, -363, L("Drag the indicators and click Done."))
    Heading(nav, -394, L("Quest routes"))
    local routeButton = Button(nav, L("Open route menu"), 155, addon.OpenRouteMenu)
    routeButton:SetPoint("TOPLEFT", 18, -416)
    Note(nav, -450, L("You can also open Route from the world map."))

    local bags, bagsRefresh = Page(L("Backpack"),
        L("B shortcut, auto-sort, and bag space alert"), "INV_Misc_Bag_08", -202)
    Heading(bags, -80, L("Inventory"))
    Toggle(bags, bagsRefresh, -101, L("Open the categorized backpack with B"), "bagCategoriesOnB", addon.RefreshBagShortcut)
    Toggle(bags, bagsRefresh, -133, L("Sort bags when opening the backpack or looting"), "autoSortBags")
    Toggle(bags, bagsRefresh, -165, L("Warn when three or fewer general bag slots are free"), "bagSpaceWarning", addon.CheckBagSpace)
    local openBags = Button(bags, L("View categories"), 150, function()
        SettingsPanel:Close(true)
        if not SettingsPanel:IsShown() then addon.OpenBags() end
    end)
    openBags:SetPoint("TOPLEFT", 18, -215)
    Note(bags, -249, L("In Trailward's backpack, Alt-left-click to change a favorite."))

    local bars, barsRefresh = Page(L("Health bars"),
        L("Enemies, teammates, and your character"), "Ability_Warrior_Challange", -264)
    Heading(bars, -80, L("Enemies · Visibility above the name"))
    Dropdown(bars, barsRefresh, -101, {
        {key = "off", label = L("Disabled")},
        {key = "siempre", label = L("Always visible")},
        {key = "combate", label = L("Only in combat with you")},
    }, function() return MovimientoPorClicDB and MovimientoPorClicDB.barras or "off" end, addon.BarsCommand)
    Heading(bars, -145, L("Enemies · Health text"))
    Dropdown(bars, barsRefresh, -166, {
        {key = "off", label = L("No text")},
        {key = "numero", label = L("Number")},
        {key = "porcentaje", label = L("Percentage")},
        {key = "ambos", label = L("Number and percentage")},
    }, function() return MovimientoPorClicDB and MovimientoPorClicDB.enemyHealthText or "off" end,
        function(value)
            MovimientoPorClicDB.enemyHealthText = value
            addon.RefreshBars()
        end)

    local function ResourceToggle(y, key, visibilityKey)
        Choice(bars, barsRefresh, y, L("Show the mana, energy, or other resource bar"),
            function() return MovimientoPorClicDB[key] ~= false end,
            function(value)
                MovimientoPorClicDB[key] = value == true
                addon.RefreshBars()
            end, function() return MovimientoPorClicDB[visibilityKey] == true end)
    end

    local function RefreshFriendlyControls()
        addon.RefreshBars()
        for _, sync in ipairs(barsRefresh) do sync() end
    end

    Heading(bars, -214, L("Party or raid members"))
    Toggle(bars, barsRefresh, -234, L("Show their health bars on the left"), "barsGroup", RefreshFriendlyControls)
    ResourceToggle(-264, "barsGroupPower", "barsGroup")
    Heading(bars, -310, L("Your character"))
    Toggle(bars, barsRefresh, -330, L("Show my health bar at the bottom center"), "barsPlayer", RefreshFriendlyControls)
    ResourceToggle(-360, "barsPlayerPower", "barsPlayer")
end

function addon.OpenOptions()
    if category then Settings.OpenToCategory(category:GetID()) end
end
