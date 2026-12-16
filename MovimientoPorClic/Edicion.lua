local _, addon = ...
local L = addon.L
local ui = addon.ui
local gridSize, snapSize = 40, 10
local toolbar, grid, dragging, afterEdit
local handles = {}
local snap, together = true, true
local names = {health = "Health", power = "Resource", row = "Your character"}

local function Clamp(value, limit)
    return math.max(-limit, math.min(limit, value))
end

-- Keeps the center of the bar on the screen and, when asked, on the grid.
local function Place(handle, x, y)
    local piece = handle.piece
    local homeX, homeY = addon.PlayerPieceHome(piece)
    local targetX, targetY = homeX + x, homeY + y
    if snap then
        targetX = math.floor(targetX / snapSize + 0.5) * snapSize
        targetY = math.floor(targetY / snapSize + 0.5) * snapSize
    end
    x = Clamp(targetX, UIParent:GetWidth() / 2 - 20) - homeX
    y = Clamp(targetY, UIParent:GetHeight() / 2 - 20) - homeY
    addon.SetPlayerOffset(piece, x, y)
    if together and piece ~= "row" then
        addon.SetPlayerOffset(piece == "health" and "power" or "health", -x, y)
    end
    addon.ApplyPlayerBars()
end

local function Cursor()
    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    return x / scale, y / scale
end

local function Refresh()
    for piece, handle in pairs(handles) do
        local frame = addon.PlayerPiece(piece)
        handle:SetShown(frame ~= nil and frame:IsVisible())
        if frame and handle.frame ~= frame then
            handle.frame = frame
            handle:ClearAllPoints()
            handle:SetPoint("TOPLEFT", frame, "TOPLEFT", -8, 8)
            handle:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 8, -8)
        end
    end
end

local function CreateHandle(piece)
    local handle = CreateFrame("Button", nil, toolbar, "BackdropTemplate")
    handle.piece = piece
    handle:SetFrameStrata("DIALOG")
    ui.Box(handle, 0.93, 0.74, 0.38, 0.12, 0.6)
    ui.Fill(handle, "HIGHLIGHT", 0.93, 0.74, 0.38, 0.15):SetAllPoints()
    local label = ui.Text(handle, "GameFontHighlightSmall", L(names[piece]))
    label:SetPoint("BOTTOM", handle, "TOP", 0, 3)
    handle:RegisterForDrag("LeftButton")
    handle:RegisterForClicks("RightButtonUp")
    handle:EnableMouseWheel(true)
    handle:SetScript("OnDragStart", function()
        local x, y = Cursor()
        local offsetX, offsetY = addon.PlayerOffset(piece)
        dragging = {handle = handle, x = offsetX - x, y = offsetY - y}
    end)
    handle:SetScript("OnDragStop", function() dragging = nil end)
    handle:SetScript("OnClick", function()
        dragging = nil
        addon.SetPlayerOffset(piece)
        if together and piece ~= "row" then
            addon.SetPlayerOffset(piece == "health" and "power" or "health")
        end
        addon.ApplyPlayerBars()
    end)
    handle:SetScript("OnMouseWheel", function(_, direction)
        local range = addon.playerBars.playerBarSize
        local size = addon.ReadPlayerBar("playerBarSize") + direction * range.step
        MovimientoPorClicDB.playerBarSize = math.max(range.minimum, math.min(range.maximum, size))
        addon.ApplyPlayerBars()
    end)
    handles[piece] = handle
end

local function CreateGrid()
    grid = CreateFrame("Frame", nil, toolbar)
    grid:SetAllPoints(UIParent)
    grid:SetFrameStrata("BACKGROUND")
    local width, height = UIParent:GetWidth(), UIParent:GetHeight()
    local function Line(vertical, offset)
        local line = ui.Fill(grid, "BACKGROUND", 1, offset == 0 and 0.82 or 1, offset == 0 and 0.45 or 1,
            offset == 0 and 0.7 or 0.12)
        if vertical then
            line:SetSize(1, height)
            line:SetPoint("CENTER", offset, 0)
        else
            line:SetSize(width, 1)
            line:SetPoint("CENTER", 0, offset)
        end
    end
    for offset = 0, width / 2, gridSize do
        Line(true, offset)
        if offset > 0 then Line(true, -offset) end
    end
    for offset = 0, height / 2, gridSize do
        Line(false, offset)
        if offset > 0 then Line(false, -offset) end
    end
end

local function CreateToolbar()
    toolbar = CreateFrame("Frame", "TrailwardEditMode", UIParent, "BackdropTemplate")
    toolbar:Hide()
    toolbar:SetSize(690, 92)
    toolbar:SetPoint("TOP", 0, -130)
    toolbar:SetFrameStrata("DIALOG")
    toolbar:EnableMouse(true)
    ui.Box(toolbar, 0.07, 0.07, 0.08, 0.96, 0.34)
    table.insert(UISpecialFrames, toolbar:GetName())
    local title = ui.Text(toolbar, "GameFontNormal", L("Edit mode"))
    title:SetPoint("TOPLEFT", 14, -10)
    local hint = ui.Text(toolbar, "GameFontHighlightSmall",
        L("Drag a bar to move it. Mouse wheel: size. Right-click: default position."))
    hint:SetPoint("TOPLEFT", 14, -31)

    local snapButton, togetherButton
    local function Captions()
        snapButton:SetText(snap and L("Snap to grid: on") or L("Snap to grid: off"))
        togetherButton:SetText(together and L("Move arcs together: on") or L("Move arcs together: off"))
    end
    snapButton = ui.Button(toolbar, "", 170, function() snap = not snap; Captions() end)
    snapButton:SetPoint("BOTTOMLEFT", 12, 10)
    togetherButton = ui.Button(toolbar, "", 200, function() together = not together; Captions() end)
    togetherButton:SetPoint("LEFT", snapButton, "RIGHT", 8, 0)
    local reset = ui.Button(toolbar, L("Reset positions"), 160, addon.ResetPlayerBars)
    reset:SetPoint("LEFT", togetherButton, "RIGHT", 8, 0)
    local done = ui.Button(toolbar, L("Done"), 110, function() toolbar:Hide() end, true)
    done:SetPoint("BOTTOMRIGHT", -12, 10)
    Captions()

    CreateGrid()
    for piece in pairs(names) do CreateHandle(piece) end
    toolbar:SetScript("OnUpdate", function()
        Refresh()
        if not dragging then return end
        local x, y = Cursor()
        Place(dragging.handle, dragging.x + x, dragging.y + y)
    end)
    -- Escape, Done, and entering combat all end here.
    toolbar:SetScript("OnHide", function()
        dragging = nil
        addon.editingBars = nil
        addon.RefreshBars()
        local callback = afterEdit
        afterEdit = nil
        -- Escape closes every open window in one pass, so wait for it before opening another.
        if callback then
            C_Timer.After(0, function()
                if not InCombatLockdown() then callback() end
            end)
        end
    end)
    toolbar:RegisterEvent("PLAYER_REGEN_DISABLED")
    toolbar:SetScript("OnEvent", function()
        afterEdit = nil
        toolbar:Hide()
    end)
end

function addon.OpenEditMode(onFinish)
    if InCombatLockdown() then
        addon.Say(L("Edit mode is not available in combat."))
        return false
    end
    if not toolbar then CreateToolbar() end
    afterEdit = type(onFinish) == "function" and onFinish or nil
    -- The player's bars are shown while editing even if they are turned off.
    addon.editingBars = true
    addon.RefreshBars()
    toolbar:Show()
    Refresh()
    return true
end
