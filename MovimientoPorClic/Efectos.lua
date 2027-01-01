local _, addon = ...
local Public = addon.Public
local maxIcons, iconSize = 4, 18

-- The player's own harmful effects on a unit: icon, stacks, duration, expiration.
local function Aura(unit, index)
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        -- While auras are secret the call itself raises an error, so filtering its result is too late.
        if C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() then return end
        local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, index, "HARMFUL|PLAYER")
        if ok and aura then return Public(aura.icon), aura.applications, aura.duration, aura.expirationTime end
    elseif UnitDebuff then
        local name, icon, count, _, duration, expiration = UnitDebuff(unit, index, "PLAYER")
        if name then return icon, count, duration, expiration end
    end
end

local dispelColors = {
    Magic = {0.2, 0.6, 1}, Curse = {0.7, 0.3, 1}, Disease = {0.8, 0.55, 0.15}, Poison = {0.2, 0.85, 0.2},
}

-- The color of a harmful effect on a teammate that the player can dispel: WoW's RAID filter picks them.
function addon.DispelColor(unit)
    if MovimientoPorClicDB.dispelWarning == false
        or not (unit:match("^party%d") or unit:match("^raid%d")) then return end
    local kind
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        if C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() then return end
        local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, 1, "HARMFUL|RAID")
        if not ok or not aura then return end
        kind = Public(aura.dispelName)
    elseif UnitDebuff then
        local name, _, _, dispel = UnitDebuff(unit, 1, "RAID")
        if not name then return end
        kind = dispel
    else
        return
    end
    return dispelColors[kind] or dispelColors.Magic
end

local function Icon(frame, index)
    frame.effects = frame.effects or {}
    local icon = frame.effects[index]
    if icon then return icon end
    icon = CreateFrame("Frame", nil, frame)
    icon:SetSize(iconSize, iconSize)
    icon:SetFrameLevel(frame.health:GetFrameLevel() + 6)
    local border = icon:CreateTexture(nil, "BACKGROUND")
    border:SetPoint("TOPLEFT", -1, 1)
    border:SetPoint("BOTTOMRIGHT", 1, -1)
    border:SetColorTexture(0, 0, 0, 0.9)
    icon.texture = icon:CreateTexture(nil, "ARTWORK")
    icon.texture:SetAllPoints()
    icon.texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    icon.cooldown = CreateFrame("Cooldown", nil, icon, "CooldownFrameTemplate")
    icon.cooldown:SetAllPoints()
    if icon.cooldown.SetDrawEdge then icon.cooldown:SetDrawEdge(false) end
    icon.count = icon:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
    icon.count:SetPoint("BOTTOMRIGHT", 2, -2)
    if index == 1 then
        frame.effects[1] = icon
        addon.PlaceEffects(frame)
    else
        icon:SetPoint("LEFT", frame.effects[index - 1], "RIGHT", 3, 0)
        frame.effects[index] = icon
    end
    return icon
end

-- Shows what the player has applied to the target, with the time left, over its bar.
function addon.UpdateEffects(frame, unit)
    local db, shown = MovimientoPorClicDB, 0
    if db and db.targetEffects ~= false and frame.health and not frame.health.side
        and Public(UnitIsUnit(unit, "target")) == true and Public(UnitCanAttack("player", unit)) == true then
        for index = 1, maxIcons do
            local texture, stacks, duration, expiration = Aura(unit, index)
            if not texture then break end
            shown = index
            local icon = Icon(frame, index)
            icon.texture:SetTexture(texture)
            stacks, duration, expiration = Public(stacks), Public(duration), Public(expiration)
            icon.count:SetText(type(stacks) == "number" and stacks > 1 and stacks or "")
            if type(duration) == "number" and duration > 0 and type(expiration) == "number" then
                icon.cooldown:SetCooldown(expiration - duration, duration)
                icon.cooldown:Show()
            else
                icon.cooldown:Hide()
            end
            icon:Show()
        end
    end
    for index = shown + 1, #(frame.effects or {}) do frame.effects[index]:Hide() end
end
