local _, addon = ...
local L = addon.L
local trackWidth = 300
local halfArc = math.rad(75)
local fullCircle = 2 * math.pi
local compass = CreateFrame("Frame", nil, UIParent)
compass:SetSize(386, 48)
compass:SetPoint("TOP", UIParent, "TOP", 0, -39)
compass:EnableMouse(false)
compass:Hide()
addon.compassFrame = compass

local plate = compass:CreateTexture(nil, "BACKGROUND")
plate:SetTexture("Interface\\AddOns\\MovimientoPorClic\\Brujula")
plate:SetAllPoints(compass)

local function Line(parent, layer, width, height, r, g, b, a)
    local texture = parent:CreateTexture(nil, layer)
    texture:SetSize(width, height)
    texture:SetColorTexture(r, g, b, a)
    return texture
end

local center = Line(compass, "ARTWORK", 2, 15, 1, 0.81, 0.43, 0.95)
center:SetPoint("CENTER", 0, 1)

local ticks = {}
local directions = {[0] = "N", [3] = "NW", [6] = "W", [9] = "SW",
    [12] = "S", [15] = "SE", [18] = "E", [21] = "NE"}
for index = 0, 23 do
    local direction = directions[index]
    local region
    if direction then
        region = compass:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        region:SetTextColor(0.98, 0.88, 0.67)
    else
        region = Line(compass, "ARTWORK", 1, index % 2 == 0 and 7 or 4, 0.82, 0.68, 0.46, 0.85)
    end
    ticks[#ticks + 1] = {region = region, heading = index * fullCircle / 24,
        y = direction and 2 or 0, direction = direction}
end

local marker = compass:CreateTexture(nil, "OVERLAY")
addon.compassMarker = marker
marker:SetSize(22, 22)

local label = compass:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
label:SetWidth(360)
label:SetPoint("TOP", compass, "BOTTOM", 0, -1)
label:SetWordWrap(false)
label:SetTextColor(0.97, 0.88, 0.71)

function addon.ApplyCompassLanguage()
    for _, tick in ipairs(ticks) do
        if tick.direction then
            tick.region:SetFontObject(addon.Font("GameFontNormal"))
            tick.region:SetTextColor(0.98, 0.88, 0.67)
            tick.region:SetText(L(tick.direction))
        end
    end
    label:SetFontObject(addon.Font("GameFontHighlight"))
    label:SetTextColor(0.97, 0.88, 0.71)
end

local function Wrap(angle)
    return (angle + math.pi) % fullCircle - math.pi
end

function addon.DrawCompass(facing, bearing, questText)
    if facing == nil then compass:Hide(); return end
    for _, tick in ipairs(ticks) do
        local offset = Wrap(tick.heading - facing)
        local visible = math.abs(offset) <= halfArc
        if visible then
            tick.region:ClearAllPoints()
            tick.region:SetPoint("CENTER", compass, "CENTER", -offset / halfArc * trackWidth / 2, tick.y)
        end
        tick.region:SetShown(visible)
    end
    if bearing ~= nil then
        local relative = Wrap(bearing)
        local clamped = math.max(-halfArc, math.min(halfArc, relative))
        marker:ClearAllPoints()
        marker:SetPoint("CENTER", compass, "CENTER", -clamped / halfArc * trackWidth / 2, -15)
        local rotation = 0
        if relative > halfArc then rotation = math.pi / 2 end
        if relative < -halfArc then rotation = -math.pi / 2 end
        marker:SetRotation(rotation)
    end
    marker:SetShown(bearing ~= nil)
    if questText then label:SetText(questText) end
    label:SetShown(questText ~= nil)
    compass:Show()
end
