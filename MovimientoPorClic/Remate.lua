local _, addon = ...
local Public = addon.Public
local white = "Interface\\Buttons\\WHITE8X8"
local samplesKept, maxMeshHits = 10, 8
local pulsing = {}

-- Each class's abilities by their first rank, best first: the first one learned is used, so low
-- levels fall back to a basic attack. combo: the damage depends on combo points. power: only in
-- the form with that power type (druids). execute: Execute's damage grows with rage and it only
-- works below 20% health.
local abilities = {
    ROGUE = {{id = 2098, combo = true}},                         -- Eviscerate
    DRUID = {{id = 22568, combo = true, power = 3}, {id = 5176, power = 0}}, -- Ferocious Bite, Wrath
    PALADIN = {{id = 20271, seal = true}},                       -- Judgement: it does what the active seal says
    WARRIOR = {{id = 5308, execute = true}, {id = 78}},          -- Execute, Heroic Strike
    MAGE = {{id = 2136}, {id = 133}},                            -- Fire Blast, Fireball
    WARLOCK = {{id = 17877}, {id = 5676}, {id = 686}},           -- Shadowburn, Searing Pain, Shadow Bolt
    SHAMAN = {{id = 8042}, {id = 403}},                          -- Earth Shock, Lightning Bolt
    HUNTER = {{id = 3044}},                                      -- Arcane Shot
    PRIEST = {{id = 8092}, {id = 585}},                          -- Mind Blast, Smite
}
local executeShare, executeCost = 0.2, 15
-- One spell of each seal, for its localized name, and whether judging it does damage.
local seals = {
    [21084] = true, [20375] = true, [1311649] = true,              -- Righteousness, Command, Fury
    [21082] = false, [20165] = false, [20166] = false, [20164] = false, -- Crusader, Light, Wisdom, Justice
}
local seal -- spell id of the active seal, when judging it does damage
local fought, sent = {}, {} -- this fight's casts by ability, and the casts on their way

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

-- The middle of the damage range a text starts with, else its first number.
local function Middle(text)
    local low, gap, high = text:match("(%d+)(%D+)(%d+)")
    low, high = tonumber(low or text:match("%d+")), tonumber(high)
    -- Numbers farther apart are not a range, such as a damage and a duration.
    if high and #gap <= 8 and high >= low then return math.floor((low + high) / 2) end
    return low
end

-- Damage as the tooltip states it: a number, or a table by combo points.
function addon.ParseKillDamage(text, combo)
    if not combo then return Middle(text) end
    local byPoints
    for line in text:gmatch("[^\n]+") do
        local numbers = {}
        for number in line:gmatch("%d+") do numbers[#numbers + 1] = tonumber(number) end
        if #numbers >= 3 and numbers[1] >= 1 and numbers[1] <= 5 then
            byPoints = byPoints or {}
            byPoints[numbers[1]] = math.floor((numbers[2] + numbers[3]) / 2)
        end
    end
    return byPoints
end

local function Description(id)
    local read = C_Spell and C_Spell.GetSpellDescription or GetSpellDescription
    local text = read and read(id)
    return type(text) == "string" and text or ""
end

-- true or false for a seal, by its name; nil for anything else.
local function Judges(name)
    if not name then return end
    for id, damaging in pairs(seals) do
        if SpellInfo(id) == name then return damaging end
    end
end

-- The buffs say which seal is on. In combat WoW can hide them; then the last seal cast stands.
local function ReadSeal()
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) or InCombatLockdown()
        or C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() then return end
    seal = nil
    for index = 1, 40 do
        local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", index, "HELPFUL")
        if not ok or not aura then break end
        if Judges(Public(aura.name)) then seal = Public(aura.spellId) end
    end
end

-- What the tooltip says the ability does now, and the name its learning goes under.
local function Stated()
    local entry, known = Current()
    if not entry then return end
    if entry.execute then
        -- Base damage, then damage for each point of rage above the cost.
        local base, perRage = Description(known):match("(%d+)%D+(%d+)")
        local rage = Public(UnitPower("player", 1))
        if not base or type(rage) ~= "number" or rage < executeCost then return end
        return tonumber(base) + tonumber(perRage) * (rage - executeCost), entry, entry.name
    end
    if entry.seal then
        ReadSeal()
        -- The judging sentence is the last paragraph of a seal's tooltip.
        local unleash = seal and Description(seal):match("[\r\n]%s*([^\r\n]+)%s*$")
        if unleash then return Middle(unleash), entry, SpellInfo(seal) end
        return
    end
    local points = entry.combo and Points() or 0
    if entry.combo and points < 1 then return end
    local parsed = addon.ParseKillDamage(Description(known), entry.combo)
    if entry.combo then parsed = parsed and parsed[points] end
    return parsed, entry, entry.name
end

-- The tooltip's figure, corrected by how much the player's recent casts really did compared with it.
local function Damage()
    local stated, entry, key = Stated()
    if not stated then return end
    local db = MovimientoPorClicDB
    local ratios = db.killRatios and db.killRatios[key]
    if not ratios then return stated, entry end
    local total = 0
    for _, ratio in ipairs(ratios) do total = total + ratio end
    return math.floor(stated * total / #ratios), entry
end

-- Hits are hidden from addons, but after a fight the game's damage meter tells what each ability added
-- up to: that, against what the tooltip promised for the casts made, is what to expect.
local function Learn(done)
    if InCombatLockdown() or not (C_DamageMeter and C_DamageMeter.GetCombatSessionSourceFromType) then return end
    local ok, source = pcall(C_DamageMeter.GetCombatSessionSourceFromType,
        Enum.DamageMeterSessionType.Current, Enum.DamageMeterType.DamageDone, UnitGUID("player"))
    if not ok or not source then return end
    local db = MovimientoPorClicDB
    for ability, fight in pairs(done) do
        local total = 0
        for _, spell in ipairs(source.combatSpells) do
            local id, amount = Public(spell.spellID), Public(spell.totalAmount)
            local name = id and SpellInfo(id)
            -- "Judgement of Fury" and the like carry the ability's name in every language.
            if name and type(amount) == "number"
                and (name == ability or fight.seal and name:find(ability, 1, true)) then
                total = total + amount
            end
        end
        if total > 0 and not fight.mixed and fight.stated > 0 then
            db.killRatios = db.killRatios or {}
            local ratios = db.killRatios[fight.key] or {}
            db.killRatios[fight.key] = ratios
            for _ = 1, fight.casts do
                ratios[#ratios + 1] = total / fight.stated
                if #ratios > samplesKept then table.remove(ratios, 1) end
            end
        end
    end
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

-- The cast of the ability the band follows, when this spell is it.
local function Followed(spell)
    local entry = Current()
    if not entry or SpellInfo(spell) ~= entry.name then return end
    local stated, _, key = Stated()
    return {ability = entry.name, seal = entry.seal, key = key, stated = stated}
end

local function Count(cast)
    -- Judging without a damaging seal adds nothing to the meter, so there is nothing to count.
    if cast.seal and not cast.stated then return end
    local fight = fought[cast.ability] or {key = cast.key, seal = cast.seal, stated = 0, casts = 0}
    fought[cast.ability] = fight
    -- A cast the tooltip cannot price, or two seals in one fight, make the total impossible to split.
    if not cast.stated or cast.key ~= fight.key then
        fight.mixed = true
    else
        fight.stated, fight.casts = fight.stated + cast.stated, fight.casts + 1
    end
end

-- For when new gear or talents leave the learned figures behind.
function addon.ResetKillLearning()
    MovimientoPorClicDB.killRatios = nil
    addon.RefreshBars()
    print("|cff62d9ffTrailward:|r " .. addon.L("Learned damage forgotten. Your next fights will teach it again."))
end

local events = CreateFrame("Frame")
events:RegisterEvent("UNIT_SPELLCAST_SENT")
events:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event, unit, first, second, third)
    if not MovimientoPorClicDB then return end
    if event == "PLAYER_REGEN_ENABLED" then
        local done = fought
        fought, sent = {}, {}
        -- The meter's numbers stay hidden for a moment after the fight.
        if next(done) then C_Timer.After(1, function() Learn(done) end) end
        return
    end
    if unit ~= "player" then return end
    -- Combo points and rage are gone by the time a cast succeeds, so it is priced when it is sent.
    if event == "UNIT_SPELLCAST_SENT" then
        local guid, id = Public(second), Public(third)
        if guid and id then sent[guid] = Followed(id) end
        return
    end
    local guid, id = Public(first), Public(second)
    if not id then return end
    local cast = guid and sent[guid] or Followed(id)
    if guid then sent[guid] = nil end
    if cast then return Count(cast) end
    local judges = Judges(SpellInfo(id))
    if judges ~= nil then seal = judges and id or nil end
end)

local watcher = CreateFrame("Frame")
watcher:SetScript("OnUpdate", function()
    -- Faster than the low-health pulse: this one means "cast now".
    if next(pulsing) then
        local alpha = 0.75 + 0.25 * math.sin(GetTime() * 2 * math.pi / 1.2)
        for kill in pairs(pulsing) do kill:SetAlpha(alpha) end
    end
end)
