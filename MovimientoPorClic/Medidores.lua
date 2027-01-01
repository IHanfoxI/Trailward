local _, addon = ...
local media = "Interface\\AddOns\\MovimientoPorClic\\"
local white = "Interface\\Buttons\\WHITE8X8"
local interpolation = Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.ExponentialEaseOut
local lowHealth = 0.35
local pulseSeconds = 5
local meters = {}

-- Same geometry as arcs() in assets/generar_texturas.py; the shapes have 12 spare units above and below.
local arcWidth, arcLength, arcPadding = 48, 216, 12
local arcRadius = (108 * 108 + 28 * 28) / (2 * 28)

local function Enabled(effect)
    return not MovimientoPorClicDB or MovimientoPorClicDB[effect] ~= false
end

local function Public(value)
    if not issecretvalue or not issecretvalue(value) then return value end
end
addon.Public = Public

local function ArcX(share)
    local y = arcLength * (share - 0.5)
    return 10 + arcRadius - math.sqrt(arcRadius * arcRadius - y * y)
end

local function LowAlpha(share)
    return share > 0 and share <= lowHealth and 1 or 0
end

-- WoW evaluates curves on protected values, so the flare and the pulse also work without reading them.
local function Curve(points)
    if not C_CurveUtil or not C_CurveUtil.CreateCurve then return end
    local ok, curve = pcall(function()
        local result = C_CurveUtil.CreateCurve()
        if Enum.LuaCurveType then result:SetType(Enum.LuaCurveType.Linear) end
        for _, point in ipairs(points) do result:AddPoint(point[1], point[2]) end
        return result
    end)
    return ok and curve or nil
end

local leftPoints, rightPoints = {}, {}
for step = 0, 20 do
    local x = ArcX(step / 20)
    leftPoints[step + 1] = {step / 20, x}
    rightPoints[step + 1] = {step / 20, arcWidth - x}
end
local arcCurves = {Izquierdo = Curve(leftPoints), Derecho = Curve(rightPoints)}
local lowCurve = Curve({{0, 0}, {0.0001, 1}, {lowHealth, 1}, {lowHealth + 0.0001, 0}, {1, 0}})

local function Evaluate(curve, read, unit, powerType)
    if not curve or not read then return end
    local ok, value = pcall(read, unit, powerType, curve)
    if ok and type(value) == "number" then return value end
end

local function Cover(region, frame, padding)
    region:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, padding)
    region:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, -padding)
end

local function Masked(frame, texture, shape)
    local mask = frame:CreateMaskTexture()
    Cover(mask, frame, arcPadding)
    mask:SetTexture(media .. shape, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    texture:AddMaskTexture(mask)
end

local function Layer(frame, layer, level, mode)
    local texture = frame:CreateTexture(nil, layer, nil, level)
    texture:SetTexture(white)
    if mode then texture:SetBlendMode(mode) end
    return texture
end

local function StatusBar(meter, level)
    local bar = CreateFrame("StatusBar", nil, meter)
    bar:SetAllPoints()
    bar:SetFrameLevel(meter:GetFrameLevel() + level)
    if meter.side then bar:SetOrientation("VERTICAL") end
    bar:SetStatusBarTexture(white)
    return bar
end

local function Child(meter, level)
    local frame = CreateFrame("Frame", nil, meter)
    frame:SetAllPoints()
    frame:SetFrameLevel(meter:GetFrameLevel() + level)
    return frame
end

function addon.PaintMeter(meter, r, g, b)
    if meter.r == r and meter.g == g and meter.b == b then return end
    meter.r, meter.g, meter.b = r, g, b
    meter.bar:SetStatusBarColor(r, g, b)
    meter.fill:SetGradient("VERTICAL", CreateColor(r * 0.6, g * 0.6, b * 0.6, 1), CreateColor(r, g, b, 1))
    meter.trail:SetStatusBarColor(0.6 + r * 0.4, 0.6 + g * 0.4, 0.6 + b * 0.4, 0.6)
    meter.flare:SetVertexColor(0.75 + r * 0.25, 0.75 + g * 0.25, 0.75 + b * 0.25)
    if meter.side then
        meter.glow[1]:SetVertexColor(r, g, b, 0.55)
    else
        meter.glow[1]:SetGradient("VERTICAL", CreateColor(r, g, b, 0.45), CreateColor(r, g, b, 0))
        meter.glow[2]:SetGradient("VERTICAL", CreateColor(r, g, b, 0), CreateColor(r, g, b, 0.45))
    end
end

local function ApplyEffects(meter)
    for _, texture in ipairs(meter.glow) do texture:SetShown(Enabled("barGlow")) end
    meter.trail:GetStatusBarTexture():SetAlpha(Enabled("barTrail") and 1 or 0)
    meter.alert:SetShown(Enabled("barLowHealth"))
    meter.smooth = Enabled("barSmooth") and interpolation or nil
end

function addon.ApplyBarEffects()
    for _, meter in ipairs(meters) do ApplyEffects(meter) end
    addon.RefreshBars()
end

local function DrawArc(meter, track, core, warning)
    local side = meter.side
    Cover(track, meter, arcPadding)
    track:SetTexture(media .. "Arco" .. side)
    track:SetVertexColor(0.04, 0.03, 0.03, 0.6)
    meter.edge = Layer(meter.trail, "BACKGROUND", 1)
    Cover(meter.edge, meter, arcPadding)
    meter.edge:SetTexture(media .. "ArcoBorde" .. side)
    Masked(meter.trail, meter.trail:GetStatusBarTexture(), "Arco" .. side)
    Masked(meter.bar, meter.fill, "Arco" .. side)
    local glow = Layer(meter.bar, "BACKGROUND", 0, "ADD")
    glow:SetAllPoints(meter.fill)
    Masked(meter.bar, glow, "ArcoBrillo" .. side)
    meter.glow = {glow}
    core:SetAllPoints(meter.fill)
    core:SetVertexColor(1, 1, 1, 0.55)
    Masked(meter.bar, core, "ArcoNucleo" .. side)
    Cover(warning, meter, arcPadding)
    warning:SetTexture(media .. "ArcoBrillo" .. side)
    -- An invisible bar lying on the end of the fill: its own end marks the arc's horizontal position.
    meter.guide = CreateFrame("StatusBar", nil, meter.top)
    meter.guide:SetSize(arcWidth, 1)
    meter.guide:SetPoint("BOTTOMLEFT", meter.fill, "TOPLEFT")
    meter.guide:SetStatusBarTexture(white)
    meter.guide:SetStatusBarColor(1, 1, 1, 0)
    meter.guide:SetMinMaxValues(0, arcWidth)
    meter.flare:SetSize(26, 26)
    meter.flare:SetPoint("CENTER", meter.guide:GetStatusBarTexture(), "RIGHT")
end

local function DrawFlat(meter, track, core, warning, height)
    track:SetAllPoints()
    track:SetColorTexture(0.07, 0.07, 0.08, 0.9)
    local border = meter:CreateTexture(nil, "BACKGROUND")
    border:SetPoint("TOPLEFT", -1, 1)
    border:SetPoint("BOTTOMRIGHT", 1, -1)
    border:SetColorTexture(0, 0, 0, 0.9)
    meter.border = border
    local above, below = Layer(meter.bar, "BACKGROUND", 0, "ADD"), Layer(meter.bar, "BACKGROUND", 0, "ADD")
    above:SetPoint("BOTTOMLEFT", meter.fill, "TOPLEFT", 0, 1)
    above:SetPoint("BOTTOMRIGHT", meter.fill, "TOPRIGHT", 0, 1)
    below:SetPoint("TOPLEFT", meter.fill, "BOTTOMLEFT", 0, -1)
    below:SetPoint("TOPRIGHT", meter.fill, "BOTTOMRIGHT", 0, -1)
    above:SetHeight(5)
    below:SetHeight(5)
    meter.glow = {above, below}
    core:SetPoint("TOPLEFT", meter.fill, "TOPLEFT")
    core:SetPoint("BOTTOMRIGHT", meter.fill, "RIGHT")
    core:SetGradient("VERTICAL", CreateColor(1, 1, 1, 0.04), CreateColor(1, 1, 1, 0.28))
    warning:SetAllPoints()
    local size = math.max(12, height * 1.5)
    meter.flare:SetSize(size, size)
    meter.flare:SetPoint("CENTER", meter.fill, "RIGHT")
end

-- A bar with its effects. With a side ("Izquierdo" or "Derecho") it is an arc, otherwise a flat bar.
function addon.CreateMeter(parent, width, height, side)
    local meter = CreateFrame("Frame", nil, parent)
    meter.side = side
    meter:SetSize(side and arcWidth or width, side and arcLength or height)
    meter.trail = StatusBar(meter, 1)
    meter.bar = StatusBar(meter, 2)
    meter.fill = meter.bar:GetStatusBarTexture()
    meter.alert = Child(meter, 3)
    meter.top = Child(meter, 4)

    local track = meter.trail:CreateTexture(nil, "BACKGROUND")
    local core = Layer(meter.bar, "ARTWORK", 1, "ADD")
    meter.warning = Layer(meter.alert, "ARTWORK", 0, "ADD")
    meter.flare = Layer(meter.top, "ARTWORK", 0, "ADD")
    meter.flare:SetTexture(media .. "Destello")
    if side then
        DrawArc(meter, track, core, meter.warning)
    else
        DrawFlat(meter, track, core, meter.warning, height)
    end
    meter.warning:SetVertexColor(1, 0.12, 0.08)
    meter.warning:SetAlpha(0)

    meters[#meters + 1] = meter
    ApplyEffects(meter)
    return meter
end

-- One clock for every bar: separate pulses drift apart and together look like fast flickering.
local pulse = CreateFrame("Frame")
pulse:SetScript("OnUpdate", function()
    local alpha = 0.4 + 0.1 * math.sin(GetTime() * 2 * math.pi / pulseSeconds)
    for _, meter in ipairs(meters) do meter.alert:SetAlpha(alpha) end
end)
addon.barPulse = pulse

-- Forget the previous unit, so that the bar does not slide from its values.
function addon.ResetMeter(meter)
    meter.recent, meter.older = nil, nil
end

-- read(unit, powerType, curve) is used when the values are protected.
function addon.SetMeter(meter, value, maximum, isHealth, read, unit, powerType)
    local current, limit = Public(value), Public(maximum)
    local share = current and limit and limit > 0 and math.max(0, math.min(1, current / limit))
    local smooth = meter.recent ~= nil and meter.smooth or nil
    meter.bar:SetMinMaxValues(0, maximum)
    meter.bar:SetValue(value, smooth)
    -- The trail shows the value from two updates ago.
    meter.trail:SetMinMaxValues(0, maximum)
    meter.trail:SetValue(meter.older or meter.recent or value, smooth)
    meter.older, meter.recent = meter.recent, value

    local showFlare = Enabled("barFlare") and share ~= 0
    if meter.side then
        local x
        if share then
            x = ArcX(share)
            if meter.side == "Derecho" then x = arcWidth - x end
        else
            x = Evaluate(arcCurves[meter.side], read, unit, powerType)
        end
        if x then meter.guide:SetValue(x, smooth) else showFlare = false end
    end
    meter.flare:SetShown(showFlare)
    if isHealth then
        meter.warning:SetAlpha(share and LowAlpha(share) or Evaluate(lowCurve, read, unit, powerType) or 0)
    end
end
