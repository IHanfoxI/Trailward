local _, addon = ...
local driver = CreateFrame("Frame")
local units = {}
local overlays = {}
local originalAlpha = {}
local enemiesCVar = "nameplateShowEnemies"
local syncPending

local modes = {
    off = "Desactivadas. Se usan las barras de WoW.",
    siempre = "Sobre el nombre de los enemigos cercanos.",
    combate = "Sobre el nombre, solo en combate con ese enemigo.",
}

local function SyncEnemyPlates()
    local db = MovimientoPorClicDB
    if not db then return end
    local mode = db.barras
    local enabled = mode == "siempre" or mode == "combate"
    syncPending = false
    if not enabled and not db.enabledEnemyPlates then return end

    local current = C_CVar.GetCVar(enemiesCVar)
    if current ~= "0" and current ~= "1" then return end
    local desired = enabled and "1" or "0"
    if current == desired then
        if not enabled then db.enabledEnemyPlates = nil end
        return
    end
    if InCombatLockdown() then
        syncPending = true
        return
    end
    local wasEnabledByAddon = db.enabledEnemyPlates
    if enabled then db.enabledEnemyPlates = true end
    pcall(C_CVar.SetCVar, enemiesCVar, desired)
    if C_CVar.GetCVar(enemiesCVar) ~= desired then
        db.enabledEnemyPlates = wasEnabledByAddon
        syncPending = true
    elseif not enabled then
        db.enabledEnemyPlates = nil
    end
end

local function Public(value)
    if not issecretvalue or not issecretvalue(value) then return value end
end

local function CanAccess(frame)
    return frame and frame.IsForbidden and not frame:IsForbidden()
        and (not frame.CanBeAccessedInContext or Public(frame:CanBeAccessedInContext()) == true)
end

local function Engaged(unit)
    if Public(UnitAffectingCombat("player")) ~= true then return false end
    if type(Public(UnitThreatSituation("player", unit))) == "number" then return true end
    return Public(UnitAffectingCombat(unit)) == true
        and Public(UnitIsUnit(unit .. "target", "player")) == true
end

local function CreateBar(parent, height, r, g, b)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetSize(104, height)
    bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    bar:SetStatusBarColor(r, g, b)
    local background = bar:CreateTexture(nil, "BACKGROUND")
    background:SetPoint("TOPLEFT", -1, 1)
    background:SetPoint("BOTTOMRIGHT", 1, -1)
    background:SetColorTexture(0.04, 0.04, 0.04, 0.9)
    return bar
end

local function GetOverlay(base, name)
    local overlay = overlays[base]
    if not overlay then
        overlay = CreateFrame("Frame", nil, base)
        overlay:SetSize(104, 1)
        overlay:Hide()
        overlay.health = CreateBar(overlay, 8, 0.86, 0.19, 0.16)
        overlay.power = CreateBar(overlay, 4, 0.24, 0.49, 0.92)
        overlay.power:SetPoint("BOTTOM", overlay, "BOTTOM")
        overlay.name = overlay:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        overlay.name:SetPoint("TOP", overlay, "BOTTOM", 0, -2)
        overlay.name:SetTextColor(1, 0.36, 0.27)
        overlays[base] = overlay
    end
    if overlay.anchorName ~= name then
        overlay:ClearAllPoints()
        if name and pcall(overlay.SetPoint, overlay, "BOTTOM", name, "TOP", 0, 3) then
            overlay.anchorName = name
        else
            overlay:SetPoint("BOTTOM", base, "TOP", 0, name and 12 or 5)
            overlay.anchorName = name or false
        end
    end
    return overlay
end

local function Refresh(unit, entry, mode)
    local base = C_NamePlate.GetNamePlateForUnit(unit)
    local frame = CanAccess(base) and base.UnitFrame
    if not CanAccess(frame) or Public(UnitCanAttack("player", unit)) ~= true
        or Public(UnitNameplateShowsWidgetsOnly(unit)) == true then
        return
    end

    local name = frame.name
    if not CanAccess(name) or not name.IsShown or Public(name:IsShown()) ~= true then name = false end
    local native = frame.HealthBarsContainer or frame.healthBar
    if not CanAccess(native) then return end

    local show = mode == "siempre" or Engaged(unit)
    local alpha = originalAlpha[native] or Public(native:GetAlpha())
    if alpha == nil then return end
    local powerMax = UnitPowerMax(unit)
    local knownMax = Public(powerMax)
    if type(knownMax) == "number" then entry.hasPower = knownMax > 0 end
    if entry.hasPower == nil and Public(UnitIsPlayer(unit)) == true then entry.hasPower = true end
    if show then
        local maximum, health = UnitHealthMax(unit), UnitHealth(unit)
        if type(maximum) ~= "number" or type(health) ~= "number" then return end
        local overlay = GetOverlay(base, name)
        overlay.name:SetShown(not name)
        if not name then
            local unitName = UnitName(unit)
            if type(unitName) == "string" then overlay.name:SetText(unitName) end
        end
        -- Protected health and power values can go directly into StatusBars.
        overlay.health:SetMinMaxValues(0, maximum)
        overlay.health:SetValue(health)

        local power = UnitPower(unit)
        local showPower = entry.hasPower and type(powerMax) == "number" and type(power) == "number"
        overlay.power:SetShown(showPower == true)
        if showPower then
            local _, token = UnitPowerType(unit)
            local color = PowerBarColor and PowerBarColor[Public(token) or ""]
            overlay.power:SetStatusBarColor(color and color.r or 0.24, color and color.g or 0.49,
                color and color.b or 0.92)
            overlay.power:SetMinMaxValues(0, powerMax)
            overlay.power:SetValue(power)
        end
        local healthOffset = showPower and 6 or 0
        if overlay.healthOffset ~= healthOffset then
            overlay.health:ClearAllPoints()
            overlay.health:SetPoint("BOTTOM", overlay, "BOTTOM", 0, healthOffset)
            overlay.healthOffset = healthOffset
        end
        overlay:Show()
        overlay.used = true
    end

    originalAlpha[native] = alpha
    -- Keep the native bar in the layout for its name and cast anchors.
    if Public(native:GetAlpha()) ~= 0 then native:SetAlpha(0) end
    entry.native = native
end

local function Update()
    local mode = MovimientoPorClicDB and MovimientoPorClicDB.barras or "off"
    local activeNative = {}
    for _, overlay in pairs(overlays) do overlay.used = false end
    for unit, entry in pairs(units) do
        entry.native = nil
        if mode ~= "off" then Refresh(unit, entry, mode) end
        if entry.native then activeNative[entry.native] = true end
    end
    for _, overlay in pairs(overlays) do
        if not overlay.used then overlay:Hide() end
    end
    for native, alpha in pairs(originalAlpha) do
        if not activeNative[native] and CanAccess(native) then
            native:SetAlpha(alpha)
            originalAlpha[native] = nil
        end
    end
end

driver:RegisterEvent("NAME_PLATE_UNIT_ADDED")
driver:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
driver:RegisterEvent("PLAYER_ENTERING_WORLD")
driver:RegisterEvent("PLAYER_REGEN_ENABLED")
driver:RegisterEvent("PLAYER_REGEN_DISABLED")
driver:SetScript("OnEvent", function(_, event, unit)
    if event == "NAME_PLATE_UNIT_ADDED" then
        units[unit] = {}
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        units[unit] = nil
    elseif event == "PLAYER_ENTERING_WORLD" then
        wipe(units)
        for index = 1, 40 do
            local token = "nameplate" .. index
            if C_NamePlate.GetNamePlateForUnit(token) then units[token] = {} end
        end
        SyncEnemyPlates()
    elseif event == "PLAYER_REGEN_ENABLED" and syncPending then
        SyncEnemyPlates()
    end
    Update()
end)

local elapsed = 0
driver:SetScript("OnUpdate", function(_, delta)
    local mode = MovimientoPorClicDB and MovimientoPorClicDB.barras
    if (not mode or mode == "off") and not next(originalAlpha) then return end
    elapsed = elapsed + delta
    if elapsed < 0.2 then return end
    elapsed = 0
    Update()
end)

function addon.BarsCommand(command)
    if modes[command] then
        MovimientoPorClicDB.barras = command
        if command ~= "off" then MovimientoPorClicDB.barsCombat = command == "combate" end
        SyncEnemyPlates()
        Update()
    end
    addon.Say(modes[MovimientoPorClicDB.barras] or modes.off)
    if syncPending then addon.Say("El ajuste de placas enemigas se volverá a aplicar al salir de combate.") end
    if command ~= "" and modes[command] then return end
    addon.Say("Usa /trailward barras siempre, /trailward barras combate o /trailward barras off.")
end
