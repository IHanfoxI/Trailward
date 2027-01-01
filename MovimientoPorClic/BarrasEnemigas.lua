local _, addon = ...
local L = addon.L
local Public = addon.Public
local driver = CreateFrame("Frame")
local units, teammates = {}, {}
local overlays = {}
local originalAlpha = {}
local plateWidth, rowWidth, rowStep = 136, 168, 34
local enemyColor, friendColor = {0.90, 0.22, 0.18}, {0.25, 0.82, 0.35}
local maxEnemyRows = 10
local lists = {}
local playerArcs, playerRow

local modes = {
    off = "Disabled. WoW's bars are used.",
    siempre = "Above nearby enemy names.",
    combate = "Above the name, only while fighting that enemy.",
}

-- Nameplate settings that the addon turns on when it needs them, and off again if it did.
local plateSettings = {
    {cvar = "nameplateShowEnemies", flag = "enabledEnemyPlates", wanted = function(db)
        return db.barras == "siempre" or db.barras == "combate"
    end},
    {cvar = "nameplateShowFriendlyPlayers", flag = "enabledFriendlyPlates", wanted = function(db)
        return db.barsGroup == true and db.groupPlace == "above"
    end},
}

local function SyncPlate(db, plate)
    local enabled = plate.wanted(db)
    plate.pending = false
    if not enabled and not db[plate.flag] then return end

    local current = C_CVar.GetCVar(plate.cvar)
    if current ~= "0" and current ~= "1" then return end
    local desired = enabled and "1" or "0"
    if current == desired then
        if not enabled then db[plate.flag] = nil end
        return
    end
    if InCombatLockdown() then
        plate.pending = true
        return
    end
    local wasEnabledByAddon = db[plate.flag]
    if enabled then db[plate.flag] = true end
    pcall(C_CVar.SetCVar, plate.cvar, desired)
    if C_CVar.GetCVar(plate.cvar) ~= desired then
        db[plate.flag] = wasEnabledByAddon
        plate.pending = true
    elseif not enabled then
        db[plate.flag] = nil
    end
end

local function SyncPlates(onlyPending)
    local db = MovimientoPorClicDB
    if not db then return end
    for _, plate in ipairs(plateSettings) do
        if not onlyPending or plate.pending then SyncPlate(db, plate) end
    end
end

local function CanAccess(frame)
    return frame and frame.IsForbidden and not frame:IsForbidden()
        and (not frame.CanBeAccessedInContext or Public(frame:CanBeAccessedInContext()) == true)
end

local function Engaged(unit)
    if Public(UnitAffectingCombat("player")) ~= true then return false end
    if type(Public(UnitThreatSituation("player", unit))) == "number" then return true end
    -- Threat can be hidden, and a pulled enemy may chase a pet: the target always counts.
    if Public(UnitIsUnit(unit, "target")) == true then return true end
    return Public(UnitAffectingCombat(unit)) == true
        and Public(UnitIsUnit(unit .. "target", "player")) == true
end

local function CreateText(parent, template)
    local text = parent:CreateFontString(nil, "OVERLAY", template)
    local font, size = text:GetFont()
    text:SetFont(font, size, "OUTLINE")
    return text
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

local function ReadHealthCurve(unit, _, curve)
    return UnitHealthPercent(unit, false, curve)
end

local function ReadPowerCurve(unit, powerType, curve)
    return UnitPowerPercent(unit, powerType, false, curve)
end

-- WoW's threat states: 1 about to pull it, 2 and 3 it attacks the player.
local threatColors = {[1] = {1, 0.6, 0.1}, [2] = {1, 0.15, 0.1}, [3] = {1, 0.15, 0.1}}

-- Tints the frame, or without one draws an outline outside the black border, which shows against a red bar.
local function PaintThreat(meter, unit)
    local db = MovimientoPorClicDB
    local status = db.threatBorder ~= false and meter.border and IsInGroup and IsInGroup()
        and Public(UnitCanAttack("player", unit)) == true and Public(UnitThreatSituation("player", unit))
    local color = threatColors[status] or meter.border and addon.DispelColor and addon.DispelColor(unit)
    local framed = meter.rim and meter.rim:IsShown()
    if framed then
        if color then
            meter.rim.texture:SetVertexColor(color[1], color[2], color[3])
        else
            meter.rim.texture:SetVertexColor(1, 1, 1)
        end
    end
    if framed or not color then
        if meter.threat then meter.threat:Hide() end
        return
    end
    if not meter.threat then
        meter.threat = meter:CreateTexture(nil, "BACKGROUND", nil, -1)
        meter.threat:SetPoint("TOPLEFT", -3, 3)
        meter.threat:SetPoint("BOTTOMRIGHT", 3, -3)
    end
    meter.threat:SetColorTexture(color[1], color[2], color[3], 1)
    meter.threat:Show()
end

local function UpdateBars(frame, unit, entry, healthFormat, allowPower)
    local maximum, health = UnitHealthMax(unit), UnitHealth(unit)
    if type(maximum) ~= "number" or type(health) ~= "number" or Public(maximum) == 0 then
        return false
    end
    if frame.unit ~= unit then
        frame.unit = unit
        addon.ResetMeter(frame.health)
        addon.ResetMeter(frame.power)
    end
    addon.SetMeter(frame.health, health, maximum, true, ReadHealthCurve, unit)
    if addon.UpdateKill then addon.UpdateKill(frame.health, unit, health, maximum) end
    if addon.UpdateEffects then addon.UpdateEffects(frame, unit) end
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
            id, token = Public(id), Public(token)
            -- WoW's own mana blue is too dark to read over the world.
            local color = token ~= "MANA" and PowerBarColor
                and (PowerBarColor[token or ""] or PowerBarColor[id or -1])
            addon.PaintMeter(frame.power, color and color.r or 0.25, color and color.g or 0.55,
                color and color.b or 1)
            addon.SetMeter(frame.power, power, powerMax, false, ReadPowerCurve, unit, id)
            if frame.powerText then frame.powerText:SetFormattedText("%.0f", power) end
        end
    end
    frame.power:SetShown(showPower)
    addon.UpdateFrame(frame, unit, showPower)
    PaintThreat(frame.health, unit)
    return true
end

local function GetOverlay(base, name, native)
    local overlay = overlays[base]
    if not overlay then
        overlay = CreateFrame("Frame", nil, base)
        overlay:SetSize(plateWidth, 1)
        overlay:Hide()
        overlay.health = addon.CreateMeter(overlay, plateWidth, 14)
        overlay.power = addon.CreateMeter(overlay, plateWidth, 4)
        overlay.power:SetPoint("BOTTOM")
        overlay.healthText = CreateText(overlay.health.top, "GameFontHighlightSmall")
        overlay.name = overlay:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        overlays[base] = overlay
    end
    local style = addon.FrameStyle()
    if overlay.anchorName ~= name or overlay.anchorStyle ~= style or overlay.anchorNative ~= native then
        overlay.anchorStyle, overlay.anchorNative = style, native
        overlay.name:ClearAllPoints()
        if style.texture then
            overlay.name:SetPoint("BOTTOM", overlay, "TOP", 0, style.y + 2)
        else
            overlay.name:SetPoint("TOP", overlay, "BOTTOM", 0, -2)
        end
        overlay:ClearAllPoints()
        -- With a frame the bars take the place of WoW's own and grow upwards, clear of the cast bar below.
        if style.texture and pcall(overlay.SetPoint, overlay, "BOTTOM", native, "BOTTOM", 0, style.y - 1) then
            overlay.anchorName = name
        elseif name and pcall(overlay.SetPoint, overlay, "BOTTOM", name, "TOP", 0, 3) then
            overlay.anchorName = name
        else
            overlay:SetPoint("BOTTOM", base, "TOP", 0, name and 12 or 5)
            overlay.anchorName = name or false
        end
    end
    return overlay
end

-- Hides one of WoW's regions while a framed bar shows the same thing in its own place.
local function Replace(entry, key, region)
    local alpha = CanAccess(region) and (originalAlpha[region] or Public(region:GetAlpha()))
    if not alpha then return end
    originalAlpha[region] = alpha
    region:SetAlpha(0)
    entry[key] = region
end

-- Draws the bars over a nameplate and hides WoW's own health bar there.
local function RefreshPlate(unit, entry, show, color, healthFormat, allowPower)
    local base = C_NamePlate.GetNamePlateForUnit(unit)
    local frame = CanAccess(base) and base.UnitFrame
    if not CanAccess(frame) then return end

    local name = frame.name
    if not CanAccess(name) or not name.IsShown or Public(name:IsShown()) ~= true then name = false end
    local native = frame.HealthBarsContainer or frame.healthBar
    if not CanAccess(native) then return end

    local alpha = originalAlpha[native] or Public(native:GetAlpha())
    if alpha == nil then return end
    if show then
        local overlay = GetOverlay(base, name, native)
        if not UpdateBars(overlay, unit, entry, healthFormat, allowPower) then return end
        addon.PaintMeter(overlay.health, color[1], color[2], color[3])
        -- The health bar sits right above the name when there is no resource bar.
        local healthOffset = overlay.power:IsShown() and 5 or 0
        if overlay.healthOffset ~= healthOffset then
            overlay.health:ClearAllPoints()
            overlay.health:SetPoint("BOTTOM", overlay, "BOTTOM", 0, healthOffset)
            overlay.healthOffset = healthOffset
        end
        overlay:SetHeight(overlay.frameStyle.plate + healthOffset)
        local framed = overlay.frameStyle.texture ~= nil
        overlay.name:SetShown(framed or not name)
        if framed or not name then
            local unitName = UnitName(unit)
            overlay.name:SetText(type(unitName) == "string" and unitName or "")
            local r, g, b = color[1], color[2], color[3]
            if name then
                -- Taller than WoW's bar, the frame reaches its name, so the same name goes above.
                local font, size, flags = name:GetFont()
                if font then overlay.name:SetFont(font, size, flags) end
                local red, green, blue = name:GetTextColor()
                if Public(red) and Public(green) and Public(blue) then r, g, b = red, green, blue end
            end
            overlay.name:SetTextColor(r, g, b)
        end
        overlay:Show()
        overlay.used = true
        if framed then
            Replace(entry, "badge", frame.PlayerLevelDiffFrame)
            Replace(entry, "name", name)
        end
    end

    originalAlpha[native] = alpha
    -- Keep the native bar in the layout for its name and cast anchors.
    if Public(native:GetAlpha()) ~= 0 then native:SetAlpha(0) end
    entry.native = native
end

local function CreateRow(parent, color)
    local row = CreateFrame("Frame", nil, parent)
    row.listRow = true
    row:SetSize(rowWidth, 27)
    row:Hide()
    row.health = addon.CreateMeter(row, rowWidth, 22)
    row.power = addon.CreateMeter(row, rowWidth, 4)
    row.power:SetPoint("BOTTOM")
    addon.PaintMeter(row.health, color[1], color[2], color[3])
    row.healthText = CreateText(row.health.top, "GameFontHighlightSmall")
    row.name = CreateText(row.health.top, "GameFontHighlightSmall")
    row.name:SetJustifyH("LEFT")
    row.name:SetMaxLines(1)
    return row
end

local function UpdateUnit(frame, unit, healthFormat, allowPower)
    if frame.unit ~= unit then frame.hasPower = nil end
    local shown = UpdateBars(frame, unit, frame, healthFormat, allowPower)
    if shown and frame.name then
        local name = UnitName(unit)
        frame.name:SetText(type(name) == "string" and name or "")
    end
    frame:SetShown(shown)
    return shown
end

local listSettings = {
    group = {key = "groupListPosition", color = friendColor, point = "LEFT", x = 108, y = 200},
    enemy = {key = "enemyListPosition", color = enemyColor, point = "RIGHT", x = -340, y = 120},
}

local function PlaceList(list)
    local settings = list.settings
    local position = MovimientoPorClicDB[settings.key]
    list:ClearAllPoints()
    if position then
        list:SetPoint("CENTER", UIParent, "CENTER", position.x, position.y)
    else
        list:SetPoint("CENTER", UIParent, settings.point, settings.x, settings.y)
    end
end

local function GetList(name)
    local list = lists[name]
    if list then return list end
    list = CreateFrame("Frame", nil, UIParent)
    list.settings = listSettings[name]
    list.rows = {}
    list:SetSize(rowWidth, 24)
    list:SetMovable(true)
    list:SetClampedToScreen(true)
    lists[name] = list
    PlaceList(list)
    return list
end

local function ListRow(list, index)
    local row = list.rows[index]
    if not row then
        row = CreateRow(list, list.settings.color)
        list.rows[index] = row
    end
    local style = addon.FrameStyle()
    if row.placedStyle ~= style then
        row.placedStyle = style
        -- Frames need room around each bar, and the level at its end.
        local across, down = style.texture and 44 or 10, style.texture and 5 or 0
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", list, "BOTTOMLEFT", math.floor((index - 1) / 10) * (rowWidth + across),
            -4 - down - ((index - 1) % 10) * (rowStep + down))
    end
    return row
end

local function TrimList(name, used)
    local list = lists[name]
    if not list then return end
    for index = used + 1, #list.rows do
        list.rows[index]:Hide()
        list.rows[index].unit = nil
    end
end

-- Shows or hides the handle that moves a list.
function addon.ToggleListHandle(name)
    local list = GetList(name)
    if not list.handle then
        local white = "Interface\\Buttons\\WHITE8X8"
        local handle = CreateFrame("Button", nil, list, "BackdropTemplate")
        handle:SetAllPoints()
        handle:SetFrameStrata("DIALOG")
        handle:SetBackdrop({bgFile = white, edgeFile = white, edgeSize = 1})
        handle:SetBackdropColor(0.07, 0.07, 0.08, 0.95)
        handle:SetBackdropBorderColor(0.93, 0.74, 0.38)
        local text = handle:CreateFontString(nil, "OVERLAY", addon.Font("GameFontHighlightSmall"))
        text:SetPoint("LEFT", 3, 0)
        text:SetPoint("RIGHT", -3, 0)
        text:SetText(L("Drag to move, click to finish"))
        handle:RegisterForDrag("LeftButton")
        handle:SetScript("OnDragStart", function() list:StartMoving() end)
        handle:SetScript("OnDragStop", function()
            list:StopMovingOrSizing()
            local x, y = list:GetCenter()
            local parentX, parentY = UIParent:GetCenter()
            MovimientoPorClicDB[list.settings.key] = {x = x - parentX, y = y - parentY}
            PlaceList(list)
        end)
        handle:SetScript("OnClick", function() handle:Hide() end)
        handle:Hide()
        list.handle = handle
    end
    list.handle:SetShown(not list.handle:IsShown())
end

function addon.ResetList(name)
    MovimientoPorClicDB[listSettings[name].key] = nil
    PlaceList(GetList(name))
end

-- Size is a percentage; distance and height are added to each style's own position.
addon.playerBars = {
    playerBarSize = {minimum = 60, maximum = 180, step = 5, default = 100},
    playerArcDistance = {minimum = 80, maximum = 500, step = 5, default = 205},
    playerBarHeight = {minimum = -400, maximum = 400, step = 10, default = 0},
}

function addon.ReadPlayerBar(key)
    local range, saved = addon.playerBars[key], MovimientoPorClicDB[key]
    if type(saved) ~= "number" or saved ~= saved then return range.default end
    return math.max(range.minimum, math.min(range.maximum, saved))
end

function addon.ReadPlayerStyle()
    local style = MovimientoPorClicDB.playerBarStyle
    return (style == "above" or style == "below") and style or "arcs"
end

local offsetKeys = {health = "playerHealthOffset", power = "playerPowerOffset", row = "playerRowOffset"}

-- How far each piece was dragged from the place that the settings give it.
function addon.PlayerOffset(piece)
    local saved = MovimientoPorClicDB[offsetKeys[piece]]
    if type(saved) ~= "table" then return 0, 0 end
    return tonumber(saved.x) or 0, tonumber(saved.y) or 0
end

function addon.SetPlayerOffset(piece, x, y)
    MovimientoPorClicDB[offsetKeys[piece]] = x and {x = x, y = y} or nil
end

-- That place, measured from the center of the screen.
function addon.PlayerPieceHome(piece)
    local height = addon.ReadPlayerBar("playerBarHeight")
    if piece == "row" then
        if addon.ReadPlayerStyle() == "above" then return 0, 130 + height end
        return 0, 195 + height - UIParent:GetHeight() / 2
    end
    local distance = addon.ReadPlayerBar("playerArcDistance")
    return piece == "health" and -distance or distance, height
end

function addon.PlayerPiece(piece)
    if piece == "row" then return playerRow end
    return playerArcs and playerArcs[piece]
end

local function PlacePiece(piece, scale)
    local frame = addon.PlayerPiece(piece)
    local x, y = addon.PlayerPieceHome(piece)
    local offsetX, offsetY = addon.PlayerOffset(piece)
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "CENTER", (x + offsetX) / scale, (y + offsetY) / scale)
end

function addon.ResetPlayerBars()
    for _, key in pairs(offsetKeys) do MovimientoPorClicDB[key] = nil end
    MovimientoPorClicDB.playerArcDistance, MovimientoPorClicDB.playerBarHeight = nil, nil
    addon.ApplyPlayerBars()
end

function addon.ApplyPlayerBars()
    local scale = addon.ReadPlayerBar("playerBarSize") / 100
    if playerArcs then
        playerArcs:SetScale(scale)
        PlacePiece("health", scale)
        PlacePiece("power", scale)
    end
    if playerRow then
        playerRow:SetScale(scale)
        PlacePiece("row", scale)
    end
end

local function CreatePlayerArcs()
    playerArcs = CreateFrame("Frame", nil, UIParent)
    playerArcs:SetSize(1, 1)
    playerArcs:SetPoint("CENTER")
    playerArcs:SetFrameStrata("LOW")
    playerArcs.health = addon.CreateMeter(playerArcs, nil, nil, "Izquierdo")
    playerArcs.power = addon.CreateMeter(playerArcs, nil, nil, "Derecho")
    addon.PaintMeter(playerArcs.health, 0.25, 0.9, 0.35)
    playerArcs.healthText = CreateText(playerArcs.health.top, "GameFontHighlight")
    playerArcs.healthText:SetPoint("TOP", playerArcs.health, "BOTTOM", 0, -8)
    playerArcs.powerText = CreateText(playerArcs.power.top, "GameFontHighlight")
    playerArcs.powerText:SetPoint("TOP", playerArcs.power, "BOTTOM", 0, -8)
end

local function UpdatePlayer(db)
    local enabled = db.barsPlayer or addon.editingBars
    local arcs = enabled and addon.ReadPlayerStyle() == "arcs"
    local row = enabled and not arcs
    if arcs and not playerArcs then
        CreatePlayerArcs()
        addon.ApplyPlayerBars()
    elseif row and not playerRow then
        playerRow = CreateRow(UIParent, friendColor)
        addon.ApplyPlayerBars()
    end
    if playerArcs and not arcs then playerArcs:Hide() end
    if playerRow and not row then playerRow:Hide() end
    if arcs or row then
        local format = db.playerHealthText or "ambos"
        local frame = arcs and playerArcs or playerRow
        UpdateUnit(frame, "player", format, db.barsPlayerPower ~= false)
        if arcs then frame.powerText:SetShown(format ~= "off") end
    end
end

local function UpdateGroup(db)
    local used = 0
    if db.barsGroup then
        local above = db.groupPlace == "above"
        local format, showPower = db.groupHealthText or "ambos", db.barsGroupPower ~= false
        local raid = IsInRaid()
        local prefix = raid and "raid" or "party"
        local count = raid and GetNumGroupMembers() or GetNumSubgroupMembers()
        local playerIndex = raid and Public(UnitInRaid("player"))
        for index = 1, count do
            local unit = prefix .. index
            if playerIndex ~= index and Public(UnitIsUnit(unit, "player")) ~= true
                and Public(UnitExists(unit)) == true then
                if above then
                    local entry = teammates[unit] or {}
                    teammates[unit] = entry
                    RefreshPlate(unit, entry, true, friendColor, format, showPower)
                else
                    used = used + 1
                    UpdateUnit(ListRow(GetList("group"), used), unit, format, showPower)
                end
            end
        end
    end
    TrimList("group", used)
end

local function UpdateEnemies(db)
    local mode, used = db.barras or "off", 0
    local inList = db.enemyPlace == "list"
    -- Nameplate order keeps every enemy in the same row while it is listed.
    for index = 1, 40 do
        local unit = "nameplate" .. index
        local entry = units[unit]
        if entry and mode ~= "off" and Public(UnitCanAttack("player", unit)) == true
            and Public(UnitNameplateShowsWidgetsOnly(unit)) ~= true then
            local show = mode == "siempre" or Engaged(unit)
            if not inList then
                RefreshPlate(unit, entry, show, enemyColor, db.enemyHealthText, true)
            elseif show and used < maxEnemyRows
                and UpdateUnit(ListRow(GetList("enemy"), used + 1), unit, db.enemyHealthText, true) then
                used = used + 1
            end
        end
    end
    TrimList("enemy", used)
end

local function FrameCastBars()
    addon.FrameCastBar(PlayerCastingBarFrame or CastingBarFrame)
    for unit in pairs(units) do
        local base = C_NamePlate.GetNamePlateForUnit(unit)
        local frame = CanAccess(base) and base.UnitFrame
        if CanAccess(frame) then addon.FrameCastBar(frame.castBar) end
    end
end

local function Update()
    local db = MovimientoPorClicDB
    if not db then return end
    for _, overlay in pairs(overlays) do overlay.used = false end
    for _, entries in ipairs({units, teammates}) do
        for _, entry in pairs(entries) do entry.native, entry.badge, entry.name = nil, nil, nil end
    end
    UpdatePlayer(db)
    UpdateGroup(db)
    UpdateEnemies(db)
    FrameCastBars()

    local activeNative = {}
    for _, entries in ipairs({units, teammates}) do
        for _, entry in pairs(entries) do
            if entry.native then activeNative[entry.native] = true end
            if entry.badge then activeNative[entry.badge] = true end
            if entry.name then activeNative[entry.name] = true end
        end
    end
    for _, overlay in pairs(overlays) do
        if not overlay.used then
            overlay:Hide()
            overlay.unit = nil
        end
    end
    for native, alpha in pairs(originalAlpha) do
        if not activeNative[native] and CanAccess(native) then
            native:SetAlpha(alpha)
            originalAlpha[native] = nil
        end
    end
end
addon.RefreshBars = Update

-- For settings that decide which nameplates are needed.
function addon.ApplyBarPlaces()
    SyncPlates()
    Update()
    for _, plate in ipairs(plateSettings) do
        if plate.pending then
            addon.Say(L("Nameplates will be updated when combat ends."))
            break
        end
    end
end

for _, event in ipairs({
    "NAME_PLATE_UNIT_ADDED", "NAME_PLATE_UNIT_REMOVED", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED",
    "PLAYER_REGEN_DISABLED", "GROUP_ROSTER_UPDATE", "UNIT_DISPLAYPOWER",
}) do driver:RegisterEvent(event) end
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
        SyncPlates()
    elseif event == "PLAYER_REGEN_ENABLED" then
        SyncPlates(true)
    elseif event == "GROUP_ROSTER_UPDATE" then
        wipe(teammates)
        TrimList("group", 0)
    end
    Update()
end)

local elapsed = 0
driver:SetScript("OnUpdate", function(_, delta)
    local db = MovimientoPorClicDB
    if not db then return end
    local mode = db.barras
    if (not mode or mode == "off") and not db.barsGroup and not db.barsPlayer
        and not addon.editingBars and not next(originalAlpha) then return end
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
        addon.ApplyBarPlaces()
    end
    addon.Say(L(modes[MovimientoPorClicDB.barras] or modes.off))
    if modes[command] then return end
    addon.Say(L("Use /trailward bars always, /trailward bars combat, or /trailward bars off."))
end
