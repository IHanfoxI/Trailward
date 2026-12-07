local _, addon = ...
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
        Say("El ajuste de movimiento por clic no está disponible.")
        return false
    end

    local desired = enabled and "1" or "0"
    if current ~= desired then
        pcall(C_CVar.SetCVar, setting, desired)
        if ReadSetting() ~= desired then
            Say("WoW no aplicó el cambio. Vuelve a intentarlo fuera de combate.")
            return false
        end
    end

    Say(enabled and "Activado. Haz clic derecho en el suelo para moverte." or "Desactivado.")
    return true
end
addon.SetMovement = SetMovement
addon.ReadMovement = ReadSetting

SLASH_MOVIMIENTOPORCLIC1 = "/moverclic"
SLASH_MOVIMIENTOPORCLIC2 = "/trailward"
SlashCmdList.MOVIMIENTOPORCLIC = function(message)
    local command = message:match("^%s*(.-)%s*$"):lower()
    local bars = command:match("^barras%s+(.*)$")
    if command == "" or command == "opciones" then
        addon.OpenOptions()
    elseif command == "mochila" then
        addon.ToggleBags()
    elseif command == "ruta" then
        addon.OpenRouteMenu(UIParent)
    elseif command == "barras" or bars then
        addon.BarsCommand(bars or "")
    elseif command == "on" or command == "off" then
        if SetMovement(command == "on") then
            MovimientoPorClicDB.initialized = true
        end
    elseif command == "estado" then
        local value = ReadSetting()
        if value == nil then
            Say("El ajuste de movimiento por clic no está disponible.")
        else
            Say(value == "1" and "Activado." or "Desactivado.")
        end
        Say("Usa /moverclic on o /moverclic off.")
        Say("Usa /moverclic barras para configurar las barras enemigas.")
    else
        Say("Usa /trailward para abrir las opciones o /trailward estado para ver el movimiento.")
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
    -- Activate once. After that, WoW remembers the setting, including changes in Options.
    if not MovimientoPorClicDB.initialized and SetMovement(true) then
        MovimientoPorClicDB.initialized = true
    end
end)
