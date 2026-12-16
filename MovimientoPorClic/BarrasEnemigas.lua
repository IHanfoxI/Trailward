local _, addon = ...
local L = addon.L
local driver = CreateFrame("Frame")
local units = {}
local overlays = {}
local originalAlpha = {}
local enemiesCVar = "nameplateShowEnemies"
local syncPending
local width = 136
local groupRows = {}
local playerRow

local modes = {
    off = "Disabled. WoW's bars are used.",
    siempre = "Above nearby enemy names.",
    combate = "Above the name, only while fighting that enemy.",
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
    bar:SetSize(width, height)
    bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
    bar:SetStatusBarColor(r, g, b)
    local border = bar:CreateTexture(nil, "BACKGROUND", nil, -2)
    border:SetPoint("TOPLEFT", -1, 1)
    border:SetPoint("BOTTOMRIGHT", 1, -1)
    border:SetColorTexture(0.55, 0.42, 0.26, 0.95)
    local background = bar:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0.075, 0.055, 0.045, 0.95)
    local highlight = bar:CreateTexture(nil, "ARTWORK", nil, 1)
    highlight:SetPoint("TOPLEFT")
    highlight:SetPoint("TOPRIGHT")
    highlight:SetHeight(1)
    highlight:SetColorTexture(1, 0.86, 0.68, 0.22)
    return bar
end

local function CreateBars(parent, r, g, b)
    parent.health = CreateBar(parent, 14, r, g, b)
    parent.power = CreateBar(parent, 4, 0.24, 0.49, 0.92)
    parent.power:SetPoint("BOTTOM", parent, "BOTTOM")
    parent.healthText = parent.health:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    local font, size = parent.healthText:GetFont()
    parent.healthText:SetFont(font, size, "OUTLINE")
    parent.healthText:SetPoint("CENTER")
end

local function UpdateHealthText(text, unit, mode, health, maximum)
    if mode ~= "numero" and mode ~= "porcentaje" and mode ~= "ambos" then
        text:Hide()
        return
    end
    local percent
    if mode ~= "numero" then
        local current, max = Public(health), Public(maximum)
        if current and max and max > 0 then
            percent = current / max * 100
        elseif UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then
            percent = UnitHealthPercent(unit, false, CurveConstants.ScaleTo100)
        end
    end

    if mode == "ambos" and type(percent) == "number" then
        text:SetFormattedText("%.0f  ·  %.0f%%", health, percent)
    elseif mode == "numero" or mode == "ambos" then
        text:SetFormattedText("%.0f", health)
    elseif type(percent) == "number" then
        text:SetFormattedText("%.0f%%", percent)
    else
        text:Hide()
        return
    end
    text:Show()
end

local function UpdateBars(frame, unit, entry, healthFormat, allowPower)
    local maximum, health = UnitHealthMax(unit), UnitHealth(unit)
    if type(maximum) ~= "number" or type(health) ~= "number" or Public(maximum) == 0 then
        return false
    end
    -- The widgets accept protected values directly.
    frame.health:SetMinMaxValues(0, maximum)
    frame.health:SetValue(health)
    UpdateHealthText(frame.healthText, unit, healthFormat, health, maximum)

    local showPower = false
    if allowPower then
        local powerMax, power = UnitPowerMax(unit), UnitPower(unit)
        local knownMax = Public(powerMax)
        if type(knownMax) == "number" then entry.hasPower = knownMax > 0 end
        if entry.hasPower == nil and Public(UnitIsPlayer(unit)) == true then entry.hasPower = true end
        showPower = entry.hasPower == true and type(powerMax) == "number" and type(power) == "number"
        if showPower then
            local id, token = UnitPowerType(unit)
            local color = PowerBarColor and (PowerBarColor[Public(token) or ""]
                or PowerBarColor[Public(id) or -1])
            frame.power:SetStatusBarColor(color and color.r or 0.24, color and color.g or 0.49,
                color and color.b or 0.92)
            frame.power:SetMinMaxValues(0, powerMax)
            frame.power:SetValue(power)
        end
    end
    frame.power:SetShown(showPower)
    local healthOffset = showPower and 7 or 0
    if frame.healthOffset ~= healthOffset then
        frame.health:ClearAllPoints()
        frame.health:SetPoint("BOTTOM", frame, "BOTTOM", 0, healthOffset)
        frame.healthOffset = healthOffset
    end
    return true
end

local function GetOverlay(base, name)
    local overlay = overlays[base]
    if not overlay then
        overlay = CreateFrame("Frame", nil, base)
        overlay:SetSize(width, 1)
        overlay:Hide()
        CreateBars(overlay, 0.70, 0.18, 0.16)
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

local function Refresh(unit, entry, mode, healthFormat)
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
    if show then
        local overlay = GetOverlay(base, name)
        if not UpdateBars(overlay, unit, entry, healthFormat, true) then return end
        overlay.name:SetShown(not name)
        if not name then
            local unitName = UnitName(unit)
            overlay.name:SetText(type(unitName) == "string" and unitName or "")
        end
        overlay:Show()
        overlay.used = true
    end

    originalAlpha[native] = alpha
    -- Keep the native bar in the layout for its name and cast anchors.
    if Public(native:GetAlpha()) ~= 0 then native:SetAlpha(0) end
    entry.native = native
end

local function CreateUnitRow(r, g, b)
    local row = CreateFrame("Frame", nil, UIParent)
    row:SetSize(width, 36)
    row:Hide()
    CreateBars(row, r, g, b)
    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    row.name:SetPoint("TOPLEFT", 2, 0)
    row.name:SetPoint("RIGHT", -2, 0)
    row.name:SetJustifyH("LEFT")
    row.name:SetMaxLines(1)
    return row
end

local function UpdateUnitRow(row, unit, showPower)
    if row.unit ~= unit then
        row.unit = unit
        row.hasPower = nil
    end
    local shown = UpdateBars(row, unit, row, "ambos", showPower)
    if shown then
        local name = UnitName(unit)
        row.name:SetText(type(name) == "string" and name or "")
    end
    row:SetShown(shown)
end

local function UpdateFriendlyBars(db)
    if db.barsPlayer then
        if not playerRow then
            playerRow = CreateUnitRow(0.20, 0.54, 0.53)
            playerRow:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 180)
        end
        UpdateUnitRow(playerRow, "player", db.barsPlayerPower ~= false)
    elseif playerRow then
        playerRow:Hide()
    end

    local used = 0
    if db.barsGroup then
        local raid = IsInRaid()
        local prefix = raid and "raid" or "party"
        local count = raid and GetNumGroupMembers() or GetNumSubgroupMembers()
        local playerIndex = raid and Public(UnitInRaid("player"))
        for index = 1, count do
            local unit = prefix .. index
            if playerIndex ~= index and Public(UnitIsUnit(unit, "player")) ~= true
                and Public(UnitExists(unit)) == true then
                used = used + 1
                local row = groupRows[used]
                if not row then
                    row = CreateUnitRow(0.27, 0.55, 0.29)
                    row:SetPoint("TOPLEFT", UIParent, "LEFT", 24 + math.floor((used - 1) / 10) * (width + 10),
                        190 - ((used - 1) % 10) * 41)
                    groupRows[used] = row
                end
                UpdateUnitRow(row, unit, db.barsGroupPower ~= false)
            end
        end
    end
    for index = used + 1, #groupRows do
        groupRows[index]:Hide()
        groupRows[index].unit = nil
    end
end

local function Update()
    local db = MovimientoPorClicDB
    if not db then return end
    local mode = db.barras or "off"
    local activeNative = {}
    for _, overlay in pairs(overlays) do overlay.used = false end
    for unit, entry in pairs(units) do
        entry.native = nil
        if mode ~= "off" then Refresh(unit, entry, mode, db.enemyHealthText) end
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
    UpdateFriendlyBars(db)
end
addon.RefreshBars = Update

driver:RegisterEvent("NAME_PLATE_UNIT_ADDED")
driver:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
driver:RegisterEvent("PLAYER_ENTERING_WORLD")
driver:RegisterEvent("PLAYER_REGEN_ENABLED")
driver:RegisterEvent("PLAYER_REGEN_DISABLED")
driver:RegisterEvent("GROUP_ROSTER_UPDATE")
driver:RegisterEvent("UNIT_DISPLAYPOWER")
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
    elseif event == "GROUP_ROSTER_UPDATE" then
        for _, row in ipairs(groupRows) do row.unit = nil end
    end
    Update()
end)

local elapsed = 0
driver:SetScript("OnUpdate", function(_, delta)
    local db = MovimientoPorClicDB
    if not db then return end
    local mode = db.barras
    if (not mode or mode == "off") and not db.barsGroup and not db.barsPlayer
        and not next(originalAlpha) then return end
    elapsed = elapsed + delta
    if elapsed < 0.2 then return end
    elapsed = 0
    Update()
end)

function addon.BarsCommand(command)
    if command == "always" then command = "siempre" end
    if command == "combat" then command = "combate" end
    if modes[command] then
        MovimientoPorClicDB.barras = command
        if command ~= "off" then MovimientoPorClicDB.barsCombat = command == "combate" end
        SyncEnemyPlates()
        Update()
    end
    addon.Say(L(modes[MovimientoPorClicDB.barras] or modes.off))
    if syncPending then addon.Say(L("Enemy nameplates will be updated when combat ends.")) end
    if command ~= "" and modes[command] then return end
    addon.Say(L("Use /trailward bars always, /trailward bars combat, or /trailward bars off."))
end
