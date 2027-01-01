local _, addon = ...
local Public = addon.Public
local media = "Interface\\AddOns\\MovimientoPorClic\\"
local white = "Interface\\Buttons\\WHITE8X8"

-- Frames around the flat bars. x, y: how far the art passes the bars; sliceX, sliceY: its fixed ends, in
-- texels (two per unit). Both repeat frames() in assets/generar_texturas.py. plate, row: height of the
-- health bar. level: from the end of the bars to the centre of the level. effects: to the icons in a list.
-- arc: colour of the thin edge that the player's arcs get instead of a frame.
local styles = {
    classic = {texture = "MarcoClasico", x = 5, y = 5, sliceX = 20, sliceY = 20, plate = 14, row = 22,
        level = 8, effects = 31, medal = true, arc = {0.86, 0.64, 0.34}, fill = media .. "Relleno"},
    steel = {texture = "MarcoAcero", x = 12, y = 5, sliceX = 26, sliceY = 0, plate = 14, row = 22,
        level = 22, effects = 45, arc = {0.72, 0.77, 0.84}, fill = media .. "Relleno"},
    minimal = {texture = "MarcoMinimalista", x = 2.5, y = 2.5, sliceX = 12, sliceY = 12, plate = 8, row = 10,
        level = 14, effects = 37, outside = true, fill = media .. "Relleno"},
    flat = {plate = 14, row = 22, effects = 5, fill = white},
}

local medals = {elite = "MedallonElite", worldboss = "MedallonElite", rare = "MedallonRaro",
    rareelite = "MedallonRaroElite"}

-- The classic frame around a window, whatever the bars use.
function addon.AddRim(parent, region)
    local rim, style = CreateFrame("Frame", nil, parent), styles.classic
    rim:SetScale(0.5)
    rim:SetPoint("TOPLEFT", region, "TOPLEFT", -style.x * 2, style.y * 2)
    rim:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", style.x * 2, -style.y * 2)
    local texture = rim:CreateTexture(nil, "ARTWORK")
    texture:SetAllPoints()
    texture:SetTexture(media .. style.texture)
    texture:SetTextureSliceMargins(style.sliceX, style.sliceY, style.sliceX, style.sliceY)
    return rim
end

local castRims = {}

-- Frames one of WoW's own cast bars. As a child it shows and hides with the bar, and nothing about the
-- cast is read: other units' casts are protected.
function addon.FrameCastBar(bar)
    if not bar or bar.IsForbidden and bar:IsForbidden() then return end
    local style = MovimientoPorClicDB.castFrame ~= false and addon.FrameStyle()
    local rim, border = castRims[bar], bar.Border
    if not style or not style.texture then
        if rim then
            rim:Hide()
            if border and rim.borderAlpha then border:SetAlpha(rim.borderAlpha) end
        end
        return
    end
    if not rim then
        rim = CreateFrame("Frame", nil, bar)
        -- Thinner than around a health bar: cast bars are low and sit right below it.
        rim:SetScale(0.35)
        rim.texture = rim:CreateTexture(nil, "OVERLAY")
        rim.texture:SetAllPoints()
        castRims[bar] = rim
    end
    if rim.style ~= style then
        rim.style = style
        rim.texture:SetTexture(media .. style.texture)
        rim.texture:SetTextureSliceMargins(style.sliceX, style.sliceY, style.sliceX, style.sliceY)
        rim:ClearAllPoints()
        rim:SetPoint("TOPLEFT", bar, "TOPLEFT", -style.x * 2, style.y * 2)
        rim:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", style.x * 2, -style.y * 2)
    end
    rim:Show()
    -- WoW's own border would show inside the frame.
    if border then
        rim.borderAlpha = rim.borderAlpha or Public(border:GetAlpha())
        border:SetAlpha(0)
    end
end

function addon.ReadFrameStyle()
    local key = MovimientoPorClicDB.barFrame
    return styles[key] and key or "classic"
end

function addon.FrameStyle()
    return styles[addon.ReadFrameStyle()]
end

-- Above a nameplate bar and its name; beside a list row, where the row above would cover it.
function addon.PlaceEffects(frame)
    local icon, style = frame.effects and frame.effects[1], addon.FrameStyle()
    if not icon then return end
    icon:ClearAllPoints()
    if frame.listRow then
        icon:SetPoint("LEFT", frame.health, "RIGHT", style.effects, 0)
    else
        icon:SetPoint("BOTTOMLEFT", frame.health, "TOPLEFT", 0, style.texture and 26 or 5)
    end
end

local function CreateRim(frame)
    local rim = CreateFrame("Frame", nil, frame)
    rim:SetScale(0.5)
    rim:SetFrameLevel(frame.health:GetFrameLevel() + 3)
    rim.texture = rim:CreateTexture(nil, "ARTWORK")
    rim.texture:SetAllPoints()
    frame.rim, frame.health.rim = rim, rim
    frame.medal = frame.health.top:CreateTexture(nil, "ARTWORK")
    frame.levelText = frame.health.top:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    frame.medal:SetPoint("CENTER", frame.levelText)
end

local function PlaceTexts(frame, style)
    local text, name = frame.healthText, frame.listRow and frame.name
    text:ClearAllPoints()
    if name then
        name:ClearAllPoints()
        if style.outside then
            name:SetPoint("BOTTOMLEFT", frame.health, "TOPLEFT", 0, 3)
            name:SetPoint("BOTTOMRIGHT", frame.health, "TOPRIGHT", -86, 3)
            text:SetPoint("BOTTOMRIGHT", frame.health, "TOPRIGHT", 0, 3)
        else
            name:SetPoint("LEFT", frame.health, "LEFT", 5, 0)
            name:SetPoint("RIGHT", frame.health, "RIGHT", -86, 0)
            text:SetPoint("RIGHT", frame.health, "RIGHT", -5, 0)
        end
    elseif style.outside then
        text:SetPoint("RIGHT", frame.health, "LEFT", -6, 0)
    else
        text:SetPoint("CENTER", frame.health)
    end
end

local function Restyle(frame, style)
    local height = frame.listRow and style.row or style.plate
    for _, meter in ipairs({frame.health, frame.power}) do meter.fill:SetTexture(style.fill) end
    frame.health:SetHeight(height)
    frame.health.flare:SetSize(math.max(12, height * 1.5), math.max(12, height * 1.5))
    if frame.listRow then
        frame.health:ClearAllPoints()
        frame.health:SetPoint("BOTTOM", 0, 5)
    end
    PlaceTexts(frame, style)
    if style.texture then
        if not frame.rim then CreateRim(frame) end
        frame.rim.texture:SetTexture(media .. style.texture)
        frame.rim.texture:SetTextureSliceMargins(style.sliceX, style.sliceY, style.sliceX, style.sliceY)
    end
    if frame.rim then frame.rim:SetShown(style.texture ~= nil) end
    addon.PlaceEffects(frame)
end

local function UpdateLevel(frame, unit, style)
    local level = style.texture and unit ~= "player" and Public(UnitLevel(unit))
    local known = type(level) == "number"
    frame.levelText:SetShown(known)
    -- Elites and rares get their medallion in every frame.
    local special = known and medals[Public(UnitClassification(unit)) or ""]
    frame.medal:SetShown(known and (special ~= nil or style.medal == true))
    if not known then return end
    frame.medal:SetTexture(media .. (special or "Medallon"))
    frame.medal:SetSize(special and 34 or 26, special and 34 or 26)
    frame.levelText:SetText(level > 0 and level or "??")
    local color = level > 0 and GetCreatureDifficultyColor and GetCreatureDifficultyColor(level)
    if level <= 0 then
        frame.levelText:SetTextColor(1, 0.1, 0.1)
    else
        frame.levelText:SetTextColor(color and color.r or 1, color and color.g or 0.82, color and color.b or 0)
    end
end

-- Draws the chosen frame around a unit's bars. The arcs have their own shape and only take its colour.
function addon.UpdateFrame(frame, unit, showPower)
    local style = addon.FrameStyle()
    if frame.health.side then
        for _, meter in ipairs({frame.health, frame.power}) do
            meter.edge:SetShown(style.arc ~= nil)
            if style.arc then meter.edge:SetVertexColor(style.arc[1], style.arc[2], style.arc[3]) end
        end
        return
    end
    local restyled = frame.frameStyle ~= style
    if restyled then
        Restyle(frame, style)
        frame.frameStyle = style
    end
    if not frame.rim then return end
    if style.texture and (restyled or frame.framedPower ~= showPower) then
        frame.framedPower = showPower
        local last = showPower and frame.power or frame.health
        frame.rim:ClearAllPoints()
        frame.rim:SetPoint("TOPLEFT", frame.health, "TOPLEFT", -style.x * 2, style.y * 2)
        frame.rim:SetPoint("BOTTOMRIGHT", last, "BOTTOMRIGHT", style.x * 2, -style.y * 2)
        frame.levelText:ClearAllPoints()
        frame.levelText:SetPoint("CENTER", frame.health, "RIGHT", style.level, showPower and -2.5 or 0)
    end
    UpdateLevel(frame, unit, style)
end
