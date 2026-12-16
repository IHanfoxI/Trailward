local _, addon = ...
local L = addon.L
local setting = "autoInteract"
addon.title = "Trailward"

local function Say(message)
    print("|cff62d9ff" .. addon.title .. ":|r " .. message)
end
addon.Say = Say

local function ReadSetting()
    local ok, value = pcall(C_CVar.GetCVar, setting)
    if ok and (value == "1" or value == "0") then
        return value
    end
end

local function SetMovement(enabled)
    local current = ReadSetting()
    if current == nil then
        Say(L("The click-to-move setting is unavailable."))
        return false
    end

    local desired = enabled and "1" or "0"
    if current ~= desired then
        pcall(C_CVar.SetCVar, setting, desired)
        if ReadSetting() ~= desired then
            Say(L("WoW could not apply the change. Try again out of combat."))
            return false
        end
    end

    Say(enabled and L("Enabled. Right-click the ground to move.") or L("Disabled."))
    return true
end
addon.SetMovement = SetMovement
addon.ReadMovement = ReadSetting

SLASH_MOVIMIENTOPORCLIC1 = "/moverclic"
SLASH_MOVIMIENTOPORCLIC2 = "/trailward"
SlashCmdList.MOVIMIENTOPORCLIC = function(message)
    local command = message:match("^%s*(.-)%s*$"):lower()
    local bars = command:match("^barras%s+(.*)$") or command:match("^bars%s+(.*)$")
    if command == "" or command == "opciones" or command == "options" then
        addon.OpenOptions()
    elseif command == "mochila" or command == "bags" then
        addon.ToggleBags()
    elseif command == "ruta" or command == "route" then
        addon.OpenRouteMenu(UIParent)
    elseif command == "editar" or command == "edit" then
        addon.OpenEditMode()
    elseif command == "barras" or command == "bars" or bars then
        addon.BarsCommand(bars or "")
    elseif command == "on" or command == "off" then
        if SetMovement(command == "on") then
            MovimientoPorClicDB.initialized = true
        end
    elseif command == "estado" or command == "status" then
        local value = ReadSetting()
        if value == nil then
            Say(L("The click-to-move setting is unavailable."))
        else
            Say(value == "1" and L("Enabled.") or L("Disabled."))
        end
        Say(L("Use /trailward on or /trailward off."))
        Say(L("Use /trailward bars to configure enemy bars."))
    else
        Say(L("Use /trailward to open settings or /trailward status to check click-to-move."))
    end
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, addonName)
    if addonName ~= "MovimientoPorClic" then return end
    self:UnregisterEvent("ADDON_LOADED")

    if type(MovimientoPorClicDB) ~= "table" then
        MovimientoPorClicDB = {}
    end
    if MovimientoPorClicDB.questArrow == nil then
        MovimientoPorClicDB.questArrow = true
    end
    addon.InitializeLanguage()
    addon.ApplyCompassLanguage()
    addon.ApplyNavigationLanguage()
    addon.InitializeOptions()
    -- Activate once. After that, WoW remembers the setting, including changes in Options.
    if not MovimientoPorClicDB.initialized and SetMovement(true) then
        MovimientoPorClicDB.initialized = true
    end
end)
