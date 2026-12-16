local _, addon = ...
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

Header(panel, addon.title)
local category = Settings.RegisterCanvasLayoutCategory(panel, addon.title)
Settings.RegisterAddOnCategory(category)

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
    local back = Button(page, "Inicio", 70, function() Settings.OpenToCategory(category:GetID()) end)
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

local function Choice(page, refresh, y, caption, read, write)
    local box = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
    box:SetSize(24, 24)
    box:SetPoint("TOPLEFT", 17, y)
    local label = Text(box, "GameFontHighlight", caption)
    label:SetPoint("LEFT", box, "RIGHT", 6, 0)
    local function Sync() box:SetChecked(read()) end
    local function Choose()
        write(box:GetChecked())
        Sync()
    end
    box:SetScript("OnClick", Choose)
    local labelButton = CreateFrame("Button", nil, box)
    labelButton:SetAllPoints(label)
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
    local reset = Button(page, "Restablecer", 90, function() slider:SetValue(range.default) end)
    reset:SetPoint("LEFT", slider, "RIGHT", 12, 0)

    refresh[#refresh + 1] = function()
        local value = addon.ReadNavigationSize(key)
        sync = true
        slider:SetValue(value)
        Update(slider, value)
        sync = false
    end
end

local general, generalRefresh = Page("Movimiento y misiones",
    "Clic derecho, botín y diálogo con personajes", "Ability_Rogue_Sprint", -78)
Heading(general, -80, "Movimiento y botín")
Choice(general, generalRefresh, -101, "Moverme con clic derecho",
    function() return addon.ReadMovement() == "1" end,
    function(value)
        if addon.SetMovement(value) then MovimientoPorClicDB.initialized = true end
    end)
Choice(general, generalRefresh, -133, "Recoger botín automáticamente",
    function() return C_CVar.GetCVar("autoLootDefault") == "1" end,
    function(enabled)
        local value = enabled and "1" or "0"
        pcall(C_CVar.SetCVar, "autoLootDefault", value)
        if C_CVar.GetCVar("autoLootDefault") ~= value then
            addon.Say("WoW no pudo cambiar el ajuste de botín automático.")
        end
    end)
Heading(general, -179, "Diálogos de misión")
Toggle(general, generalRefresh, -200, "Aceptar misiones al hablar con el personaje", "autoAccept")
Toggle(general, generalRefresh, -232, "Entregar misiones sin elección de recompensa", "autoTurnIn")
Note(general, -268, "Mantén Mayús al iniciar un diálogo para hacerlo manualmente.")

local nav, navRefresh, navCategory = Page("Navegación",
    "Flecha, brújula, marca en el mundo y rutas", "INV_Misc_Map_01", -140)
Heading(nav, -80, "Indicadores en pantalla")
Toggle(nav, navRefresh, -101, "Mostrar la flecha de misiones", "questArrow", addon.RefreshArrow)
SizeSlider(nav, navRefresh, -133, "TrailwardQuestArrowSize", "Tamaño de la flecha", "questArrowSize")
Toggle(nav, navRefresh, -166, "Mostrar la brújula horizontal", "questCompass", addon.RefreshArrow)
SizeSlider(nav, navRefresh, -198, "TrailwardQuestCompassSize", "Tamaño de la brújula", "questCompassSize")
Toggle(nav, navRefresh, -231, "Mostrar la marca en el mundo y avisar al llegar", "questWorldMarker", addon.RefreshArrow)
Toggle(nav, navRefresh, -263, "Usar yardas y millas", "imperialDistance", addon.RefreshArrow)
Heading(nav, -309, "Posición de la flecha y la brújula")
local preview = Button(nav, "Previsualizar y mover", 164, function()
    SettingsPanel:Close(true)
    if not SettingsPanel:IsShown() then
        addon.ToggleNavigationPreview(function() Settings.OpenToCategory(navCategory:GetID()) end)
    end
end)
preview:SetPoint("TOPLEFT", 18, -331)
local resetPositions = Button(nav, "Restablecer posiciones", 165, addon.ResetNavigationPositions)
resetPositions:SetPoint("LEFT", preview, "RIGHT", 8, 0)
Note(nav, -363, "Arrastra los indicadores y pulsa Listo.")
Heading(nav, -394, "Rutas de misiones")
local routeButton = Button(nav, "Abrir menú de rutas", 155, addon.OpenRouteMenu)
routeButton:SetPoint("TOPLEFT", 18, -416)
Note(nav, -450, "También puedes abrir Ruta desde el mapa del mundo.")

local bags, bagsRefresh = Page("Mochila",
    "Vista con B, orden automático y aviso de espacio", "INV_Misc_Bag_08", -202)
Heading(bags, -80, "Inventario")
Toggle(bags, bagsRefresh, -101, "Abrir la mochila por categorías con B", "bagCategoriesOnB", addon.RefreshBagShortcut)
Toggle(bags, bagsRefresh, -133, "Ordenar las bolsas al abrir la mochila y al recoger botín", "autoSortBags")
Toggle(bags, bagsRefresh, -165, "Avisar cuando queden tres espacios libres o menos", "bagSpaceWarning", addon.CheckBagSpace)
local openBags = Button(bags, "Ver por categorías", 150, function()
    SettingsPanel:Close(true)
    if not SettingsPanel:IsShown() then addon.OpenBags() end
end)
openBags:SetPoint("TOPLEFT", 18, -215)
Note(bags, -249, "En la mochila de Trailward, usa Alt + clic izquierdo para cambiar un favorito.")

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
end

local bars, barsRefresh = Page("Barras de vida",
    "Enemigos, compañeros y personaje propio", "Ability_Warrior_Challange", -264)
Heading(bars, -80, "Enemigos · Visibilidad sobre el nombre")
Dropdown(bars, barsRefresh, -101, {
    {key = "off", label = "Desactivadas"},
    {key = "siempre", label = "Siempre visibles"},
    {key = "combate", label = "Solo en combate contigo"},
}, function() return MovimientoPorClicDB and MovimientoPorClicDB.barras or "off" end, addon.BarsCommand)
Heading(bars, -145, "Enemigos · Texto de vida")
Dropdown(bars, barsRefresh, -166, {
    {key = "off", label = "Sin texto"},
    {key = "numero", label = "Número"},
    {key = "porcentaje", label = "Porcentaje"},
    {key = "ambos", label = "Número y porcentaje"},
}, function() return MovimientoPorClicDB and MovimientoPorClicDB.enemyHealthText or "off" end,
    function(value)
        MovimientoPorClicDB.enemyHealthText = value
        addon.RefreshBars()
    end)

local function ResourceToggle(y, key)
    Choice(bars, barsRefresh, y, "Incluir barra de maná, energía u otro recurso",
        function() return MovimientoPorClicDB[key] ~= false end,
        function(value)
            MovimientoPorClicDB[key] = value == true
            addon.RefreshBars()
        end)
end

Heading(bars, -214, "Compañeros de grupo o banda")
Toggle(bars, barsRefresh, -234, "Mostrar sus barras de vida a la izquierda", "barsGroup", addon.RefreshBars)
ResourceToggle(-264, "barsGroupPower")
Heading(bars, -310, "Personaje propio")
Toggle(bars, barsRefresh, -330, "Mostrar mi barra de vida en el centro inferior", "barsPlayer", addon.RefreshBars)
ResourceToggle(-360, "barsPlayerPower")

function addon.OpenOptions()
    Settings.OpenToCategory(category:GetID())
end
