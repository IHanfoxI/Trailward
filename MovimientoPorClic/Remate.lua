local _, addon = ...
local Public = addon.Public
local white = "Interface\\Buttons\\WHITE8X8"
local samplesKept, maxMeshHits = 5, 8
local lastPoints = 0
local pulsing = {}

-- Each class's abilities by their first rank, best first: the first one learned is used, so low
-- levels fall back to a basic attack. combo: the damage depends on combo points. power: only in
-- the form with that power type (druids). execute: Execute's damage grows with rage and it only
-- works below 20% health, so it is worked out from the tooltip instead of learned.
local abilities = {
    ROGUE = {{id = 2098, combo = true}},                         -- Eviscerate
    DRUID = {{id = 22568, combo = true, power = 3}, {id = 5176, power = 0}}, -- Ferocious Bite, Wrath
    PALADIN = {{id = 20271}},                                    -- Judgement: learned, its tooltip has no numbers
    WARRIOR = {{id = 5308, execute = true}, {id = 78}},          -- Execute, Heroic Strike
    MAGE = {{id = 2136}, {id = 133}},                            -- Fire Blast, Fireball
    WARLOCK = {{id = 17877}, {id = 5676}, {id = 686}},           -- Shadowburn, Searing Pain, Shadow Bolt
    SHAMAN = {{id = 8042}, {id = 403}},                          -- Earth Shock, Lightning Bolt
    HUNTER = {{id = 3044}},                                      -- Arcane Shot
    PRIEST = {{id = 8092}, {id = 585}},                          -- Mind Blast, Smite
}
local executeShare, executeCost = 0.2, 15

local function SpellInfo(spell)
    if C_Spell and C_Spell.GetSpellInfo then
        local info = C_Spell.GetSpellInfo(spell)
        if info then return info.name, info.spellID end
    elseif GetSpellInfo then
        local name, _, _, _, _, _, id = GetSpellInfo(spell)
        return name, id
    end
end

-- The class's ability and the id of its highest known rank, or nothing if it is not learned yet.
local function Current()
    local _, class = UnitClass("player")
    local power = Public(UnitPowerType("player"))
    for _, entry in ipairs(abilities[class] or {}) do
        entry.name = entry.name or SpellInfo(entry.id)
        local known = entry.name and select(2, SpellInfo(entry.name))
        if known and (not IsPlayerSpell or IsPlayerSpell(known))
            and (not entry.power or entry.power == power) then
            return entry, known
        end
    end
end

local function Points()
    local points = GetComboPoints and Public(GetComboPoints("player", "target"))
    if type(points) ~= "number" and UnitPower then points = Public(UnitPower("player", 4)) end
    return type(points) == "number" and points or 0
end

-- Lowest damage as the tooltip states it: a number, or a table by combo points.
function addon.ParseKillDamage(text, combo)
    if not combo then return tonumber(text:match("%d+")) end
    local byPoints
    for line in text:gmatch("[^\n]+") do
        local numbers = {}
        for number in line:gmatch("%d+") do numbers[#numbers + 1] = tonumber(number) end
        if #numbers >= 3 and numbers[1] >= 1 and numbers[1] <= 5 then
            byPoints = byPoints or {}
            byPoints[numbers[1]] = numbers[2]
        end
    end
    return byPoints
end

local function Description(id)
    local read = C_Spell and C_Spell.GetSpellDescription or GetSpellDescription
    local text = read and read(id)
    return type(text) == "string" and text or ""
end

-- The least the ability will do now: the lowest of the player's recent hits, else the tooltip.
local function Damage()
    local entry, known = Current()
    if not entry then return end
    if entry.execute then
        -- Base damage, then damage for each point of rage above the cost.
        local base, perRage = Description(known):match("(%d+)%D+(%d+)")
        local rage = Public(UnitPower("player", 1))
        if not base or type(rage) ~= "number" or rage < executeCost then return end
        return tonumber(base) + tonumber(perRage) * (rage - executeCost), entry
    end
    local points = entry.combo and Points() or 0
    if entry.combo and points < 1 then return end
    local saved = MovimientoPorClicDB.killSamples and MovimientoPorClicDB.killSamples[entry.id]
    local hits = saved and saved[points]
    if hits and #hits > 0 then return math.min(unpack(hits)), entry end
    local parsed = addon.ParseKillDamage(Description(known), entry.combo)
    if entry.combo then parsed = parsed and parsed[points] end
    return parsed, entry
end

function addon.RecordKillHit(spellName, amount)
    local db, entry = MovimientoPorClicDB, Current()
    if not db or not entry or entry.execute or type(spellName) ~= "string"
        or not spellName:find(entry.name, 1, true) then return end
    local points = entry.combo and lastPoints or 0
    if entry.combo and points < 1 then return end
    db.killSamples = db.killSamples or {}
    local saved = db.killSamples[entry.id]
    -- Each seal judges for a different amount, so a new one starts over.
    if not saved or saved.name ~= spellName then
        saved = {name = spellName}
        db.killSamples[entry.id] = saved
    end
    local hits = saved[points] or {}
    saved[points] = hits
    hits[#hits + 1] = amount
    if #hits > samplesKept then table.remove(hits, 1) end
end

local function Parts(meter)
    if meter.kill then return meter.kill end
    local kill = CreateFrame("StatusBar", nil, meter)
    kill:SetAllPoints()
    kill:SetFrameLevel(meter:GetFrameLevel() + 3)
    kill:SetStatusBarTexture(white)
    local edge = kill:GetStatusBarTexture()
    -- Thin gold rims frame the band so the bar's own colour still shows through it.
    for _, side in ipairs({"TOP", "BOTTOM"}) do
        local rim = kill:CreateTexture(nil, "ARTWORK")
        rim:SetColorTexture(1, 0.85, 0.35, 0.9)
        rim:SetHeight(1)
        rim:SetPoint(side .. "LEFT", edge, side .. "LEFT")
        rim:SetPoint(side .. "RIGHT", edge, side .. "RIGHT")
    end
    -- A soft glow on both sides of the line that marks where one cast kills.
    for index, point in ipairs({"RIGHT", "LEFT"}) do
        local glow = kill:CreateTexture(nil, "ARTWORK")
        glow:SetTexture(white)
        glow:SetBlendMode("ADD")
        glow:SetWidth(8)
        glow:SetPoint("TOP" .. point, edge, "TOPRIGHT")
        glow:SetPoint("BOTTOM" .. point, edge, "BOTTOMRIGHT")
        local clear, lit = CreateColor(1, 0.8, 0.3, 0), CreateColor(1, 0.8, 0.3, 0.55)
        glow:SetGradient("HORIZONTAL", index == 1 and clear or lit, index == 1 and lit or clear)
    end
    -- The line sticks out of the bar a little, like a notch, so it reads even over a gold fill.
    local line = kill:CreateTexture(nil, "OVERLAY")
    line:SetColorTexture(1, 0.95, 0.7, 1)
    line:SetWidth(2)
    line:SetPoint("TOP", edge, "TOPRIGHT", 0, 3)
    line:SetPoint("BOTTOM", edge, "BOTTOMRIGHT", 0, -3)
    kill.ticks = {}
    meter.kill = kill
    return kill
end

-- A gold band over the health that the ability takes in one cast, and a mark for each further cast.
-- The band is a status bar, so it also works when the health values are protected.
function addon.UpdateKill(meter, unit, health, maximum)
    local db = MovimientoPorClicDB
    local damage, entry
    if db and db.killHint ~= false and not meter.side and Public(UnitIsUnit(unit, "target")) == true
        and Public(UnitCanAttack("player", unit)) == true then
        damage, entry = Damage()
    end
    if type(damage) ~= "number" or damage <= 0 then
        if meter.kill then
            meter.kill:Hide()
            pulsing[meter.kill] = nil
        end
        return
    end
    local current, limit = Public(health), Public(maximum)
    local known = current and limit and limit > 0
    -- Execute cannot be cast above 20%, so it only kills below that too.
    -- shortcut: with protected health the cap is skipped, upgrade with a curve if that shows up.
    if entry.execute and known then damage = math.min(damage, limit * executeShare) end
    local kill = Parts(meter)
    kill:SetMinMaxValues(0, maximum)
    kill:SetValue(damage)
    kill:Show()
    local ready = known and current <= damage
    kill:SetStatusBarColor(1, 0.82, 0.25, ready and 0.45 or 0.16)
    pulsing[kill] = ready or nil
    if not ready then kill:SetAlpha(1) end

    -- Finishers need combo points or rage between casts, so counting casts only fits the others.
    local hits = known and not entry.combo and not entry.execute and math.ceil(current / damage) or 0
    local marks = hits <= maxMeshHits and math.max(0, hits - 2) or 0
    local width = meter:GetWidth()
    for index = 1, math.max(marks, #kill.ticks) do
        local tick = kill.ticks[index]
        if index <= marks then
            if not tick then
                -- A dark cut with a light edge beside it reads as a groove on any bar colour.
                tick = kill:CreateTexture(nil, "OVERLAY")
                tick:SetColorTexture(0, 0, 0, 0.6)
                tick:SetWidth(1)
                tick.light = kill:CreateTexture(nil, "OVERLAY")
                tick.light:SetColorTexture(1, 1, 1, 0.22)
                tick.light:SetWidth(1)
                tick.light:SetPoint("TOPLEFT", tick, "TOPRIGHT")
                tick.light:SetPoint("BOTTOMLEFT", tick, "BOTTOMRIGHT")
                kill.ticks[index] = tick
            end
            local x = width * (index + 1) * damage / limit
            tick:ClearAllPoints()
            tick:SetPoint("TOPLEFT", meter, "TOPLEFT", x, -2)
            tick:SetPoint("BOTTOMLEFT", meter, "BOTTOMLEFT", x, 2)
            tick:Show()
            tick.light:Show()
        elseif tick then
            tick:Hide()
            tick.light:Hide()
        end
    end
end

local watcher = CreateFrame("Frame")
-- Combo points are already spent when the hit arrives, so remember the last ones seen.
local elapsed = 0
watcher:SetScript("OnUpdate", function(_, delta)
    -- Faster than the low-health pulse: this one means "cast now".
    if next(pulsing) then
        local alpha = 0.75 + 0.25 * math.sin(GetTime() * 2 * math.pi / 1.2)
        for kill in pairs(pulsing) do kill:SetAlpha(alpha) end
    end
    elapsed = elapsed + delta
    if elapsed < 0.1 then return end
    elapsed = 0
    local points = Points()
    if points > 0 then lastPoints = points end
end)

-- Learning needs the combat log; if this client does not offer it, the tooltip is used alone.
if CombatLogGetCurrentEventInfo and pcall(watcher.RegisterEvent, watcher, "COMBAT_LOG_EVENT_UNFILTERED") then
    watcher:SetScript("OnEvent", function()
        local _, subevent, _, source, _, _, _, _, _, _, _, _, spellName, _, amount, _, _, resisted, _, _, critical =
            CombatLogGetCurrentEventInfo()
        if Public(subevent) ~= "SPELL_DAMAGE" or Public(source) ~= UnitGUID("player") then return end
        amount, resisted, critical = Public(amount), Public(resisted), Public(critical)
        -- Crits and partial resists would distort the lowest normal hit.
        if type(amount) ~= "number" or critical or (type(resisted) == "number" and resisted > 0) then return end
        addon.RecordKillHit(Public(spellName), amount)
    end)
end
