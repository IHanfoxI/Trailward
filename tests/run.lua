local methods = {}
local objects = {}
local function new(kind, parent, template, name)
    local object = setmetatable({kind = kind, parent = parent, template = template, shown = true, alpha = 1,
        registered = {}, name = name, text = "", scroll = 0},
        {__index = methods})
    objects[#objects + 1] = object
    return object
end
CreateFrame = function(kind, name, parent, template) return new(kind, parent, template, name) end
UIParent = new("Frame")
function methods:CreateTexture() return new("Texture", self) end
function methods:CreateFontString() return new("FontString", self) end
function methods:CreateMaskTexture() return new("MaskTexture", self) end
function methods:SetScript(event, callback)
    assert(self.kind ~= "ItemButton" or event ~= "OnClick", "Replacing this handler blocks protected item use")
    self[event] = callback
end
function methods:HookScript(event, callback)
    local first = self[event]
    self[event] = function(...)
        if first then first(...) end
        callback(...)
    end
end
function methods:GetScript(event) return self[event] or function() end end
function methods:RegisterEvent(event)
    assert(event ~= "CURSOR_UPDATE", "WoW rejects this event and stops loading the file")
    self.registered[event] = true
end
function methods:UnregisterEvent(event) self.registered[event] = nil end
function methods:Hide() self.shown = false end
function methods:Show() self.shown = true end
function methods:SetShown(value) self.shown = value end
function methods:IsShown() return self.shown end
function methods:IsForbidden() return false end
function methods:SetAlpha(value) self.alpha = value end
function methods:GetAlpha() return self.alpha end
function methods:SetText(value) self.text = value end
function methods:GetText() return self.text end
function methods:SetFormattedText(format, ...) self.text = string.format(format, ...) end
function methods:SetValue(value) self.value = value end
function methods:SetMinMaxValues(_, max) self.max = max end
function methods:SetStatusBarColor(...) self.color = {...} end
function methods:SetStatusBarTexture() self.fill = new("Texture", self) end
function methods:GetStatusBarTexture() return self.fill end
function methods:GetFrameLevel() return self.level or 1 end
function methods:SetFrameLevel(value) self.level = value end
function methods:SetTexture(value) self.texture = value end
function methods:SetCooldown(start, duration) self.cooldown = {start, duration} end
function methods:SetColorTexture(...) self.color = {...} end
function methods:SetVertexColor(...) self.tint = {...} end
function methods:SetPoint(...) self.point = {...} end
function methods:GetTextColor() return 1, 0.8, 0.8 end
function methods:GetFont() return "Example", 10 end
function methods:SetupMenu(callback) self.menu = callback end
function methods:SetChecked(value) self.checked = value end
function methods:GetChecked() return self.checked end
function methods:SetEnabled(value) self.enabled = value end
function methods:Disable() self:SetEnabled(false) end
function methods:GetCenter() return 0, 0 end
function methods:GetEffectiveScale() return 1 end
function methods:GetName() return self.name end
function methods:GetHeight() return 800 end
function methods:GetWidth() return 1400 end
function methods:IsVisible()
    return self.shown and (not self.parent or self.parent:IsVisible())
end
function methods:SetVerticalScroll(value) self.scroll = value end
function methods:GetVerticalScroll() return self.scroll end
function methods:SetBagID(value) self.bag = value end
function methods:SetID(value) self.id = value end
function methods:GetID() return self.id end
function methods:SetHasItem(value) self.hasItem = value end
function methods:HasItem() return self.hasItem end
function methods:SetItemButtonTexture(value) self.icon = value end
function methods:GenerateMenu() self.generated = true end
function methods:SetAttribute(key, value)
    self.attributes = self.attributes or {}
    self.attributes[key] = value
end
function methods:SetSize(width) self.size = width end
for _, name in ipairs({"SetWidth", "SetHeight", "SetAllPoints",
    "ClearAllPoints", "SetTextureSliceMargins", "SetDrawEdge", "SetGradient", "SetBlendMode", "AddMaskTexture",
    "SetOrientation", "SetTexCoord", "SetToplevel", "SetFontObject",
    "SetHighlightFontObject", "CopyFontObject", "RegisterForClicks", "EnableMouseWheel", "StartMoving", "Raise", "SetNormalFontObject", "SetDisabledFontObject",
    "SetFont", "SetJustifyH",
    "SetMaxLines", "SetTextColor", "SetDefaultText", "SetValueStep", "SetObeyStepOnDrag",
    "SetWordWrap", "SetRotation", "SetScale", "SetMovable", "SetClampedToScreen", "RegisterForDrag",
    "EnableMouse", "SetFrameStrata", "SetBackdrop", "SetBackdropColor", "SetBackdropBorderColor",
    "SetScrollChild", "SetAutoFocus", "SyncAppearanceWithHasItem", "SetReadable", "UpdateQuestItem",
    "UpdateCooldown", "CheckUpdateTooltip", "AddMessage", "StopMovingOrSizing"}) do
    methods[name] = function() end
end

local tokens = {
    nameplate1 = {700, 1000, 50, 100, "MANA"},
    player = {600, 1000, 35, 100, "ENERGY"},
    party1 = {444, 888, 12, 100, "RAGE"},
    party2 = {400, 800, 0, 0, nil},
}
local base = new("Frame", UIParent)
base.UnitFrame = new("Frame", base)
base.UnitFrame.name = base.UnitFrame:CreateFontString()
base.UnitFrame.healthBar = new("StatusBar", base.UnitFrame)
local native = base.UnitFrame.healthBar
base.UnitFrame.PlayerLevelDiffFrame = new("Frame", base.UnitFrame)
local badge = base.UnitFrame.PlayerLevelDiffFrame
friendBase = new("Frame", UIParent)
friendBase.UnitFrame = new("Frame", friendBase)
friendBase.UnitFrame.name = friendBase.UnitFrame:CreateFontString()
friendBase.UnitFrame.healthBar = new("StatusBar", friendBase.UnitFrame)
local CVars = {nameplateShowEnemies = "0", nameplateShowFriendlyPlayers = "0", autoInteract = "1", autoLootDefault = "0"}
local inRaid, engaged, lockedDown = false, false, false
MovimientoPorClicDB = {}
C_CVar = {
    GetCVar = function(key) return CVars[key] end,
    SetCVar = function(key, value) CVars[key] = value end,
}
C_NamePlate = {GetNamePlateForUnit = function(unit) if unit == "nameplate1" then return base end
    if unit == "party1" then return friendBase end
end}
UnitCanAttack = function(_, unit) return unit == "nameplate1" end
UnitNameplateShowsWidgetsOnly = function() return false end
UnitAffectingCombat = function() return engaged end
UnitThreatSituation = function() if engaged then return 0 end end
InCombatLockdown = function() return lockedDown end
UnitExists = function(unit) return tokens[unit] ~= nil end
UnitIsUnit = function(unit, reference) return unit == reference or (unit == "raid2" and reference == "player") end
UnitIsPlayer = function(unit) return unit ~= "nameplate1" end
UnitHealth = function(unit) return tokens[unit][1] end
UnitHealthMax = function(unit) return tokens[unit][2] end
UnitPower = function(unit) return tokens[unit][3] end
UnitPowerMax = function(unit) return tokens[unit][4] end
UnitPowerType = function(unit) return 0, tokens[unit][5] end
UnitName = function(unit) return unit end
local enemyLevel = 21
UnitLevel = function() return enemyLevel end
local classification = "normal"
UnitClassification = function() return classification end
IsInRaid = function() return inRaid end
UnitInRaid = function() return 2 end
GetNumSubgroupMembers = function() return 2 end
GetNumGroupMembers = function() return 40 end
PowerBarColor = {ENERGY = {r = 1, g = 1, b = 0}, RAGE = {r = 1, g = 0, b = 0}}
UnitHealthPercent = function(unit, _, curve) return evaluate(curve, tokens[unit][1] / tokens[unit][2]) end
UnitPowerPercent = function(unit, _, _, curve) return evaluate(curve, tokens[unit][3] / tokens[unit][4]) end
wipe = function(table) for key in pairs(table) do table[key] = nil end end

Enum = {}
CreateColor = function(...) return {...} end
CreateFont = function(name) _G[name] = new("Font", nil, nil, name) return _G[name] end
for _, name in ipairs({"Normal", "NormalSmall", "NormalLarge", "Highlight", "HighlightSmall", "HighlightLarge",
    "Disable", "DisableSmall"}) do CreateFont("GameFont" .. name) end
local secret = {}
issecretvalue = function(value) return secret[value] == true end
C_CurveUtil = {CreateCurve = function()
    local curve = {points = {}}
    function curve:AddPoint(x, y) self.points[#self.points + 1] = {x, y} end
    return curve
end}
function evaluate(curve, x)
    for index = 2, #curve.points do
        local a, b = curve.points[index - 1], curve.points[index]
        if x <= b[1] then return a[2] + (b[2] - a[2]) * (x - a[1]) / (b[1] - a[1]) end
    end
end

local locale = "enUS"
GetLocale = function() return locale end
local root = "MovimientoPorClic/"
local addon = {Say = function() end}
local languages = {"de", "es", "fr", "it", "ko", "pt", "ru", "zhCN", "zhTW"}
assert(loadfile(root .. "Idioma.lua"))("MovimientoPorClic", addon)
for _, key in ipairs(languages) do
    assert(loadfile(root .. "Idiomas/" .. key .. ".lua"))("MovimientoPorClic", addon)
end
for _, name in ipairs({"Medidores.lua", "Marcos.lua", "BarrasEnemigas.lua", "Remate.lua", "Efectos.lua"}) do
    assert(loadfile(root .. name))("MovimientoPorClic", addon)
end
addon.InitializeLanguage()
local driver
for _, frame in ipairs(objects) do
    if frame.registered.NAME_PLATE_UNIT_ADDED then driver = frame end
end
driver:OnEvent("PLAYER_ENTERING_WORLD")
assert(native.alpha == 1 and CVars.nameplateShowEnemies == "0")
addon.BarsCommand("siempre")
local enemy
for _, frame in ipairs(objects) do if frame.parent == base and frame.health then enemy = frame end end
assert(enemy.shown and native.alpha == 0 and CVars.nameplateShowEnemies == "1")
assert(enemy.health.bar.value == 700 and enemy.power.shown and enemy.power.bar.value == 50)
assert(not enemy.healthText.shown)
assert(addon.ReadFrameStyle() == "classic" and enemy.rim.shown and enemy.rim.texture.texture:find("MarcoClasico"))
assert(enemy.levelText.text == 21 and enemy.medal.shown and badge.alpha == 0, "The frame replaces WoW's level")
assert(enemy.point[1] == "BOTTOM" and enemy.point[2] == native and enemy.point[3] == "BOTTOM" and enemy.point[5] >= 0,
    "Framed bars must leave the cast bar below clear")
assert(base.UnitFrame.name.alpha == 0 and enemy.name.shown and enemy.name.text == "nameplate1")
enemyLevel = -1
MovimientoPorClicDB.barFrame = "steel"
addon.RefreshBars()
assert(enemy.rim.texture.texture:find("MarcoAcero") and enemy.levelText.text == "??" and not enemy.medal.shown)
for kind, medal in pairs({elite = "MedallonElite", worldboss = "MedallonElite", rare = "MedallonRaro",
    rareelite = "MedallonRaroElite"}) do
    classification = kind
    addon.RefreshBars()
    assert(enemy.medal.shown and enemy.medal.texture:match("%w+$") == medal, "Elites and rares stand out in every frame")
end
classification = "normal"
MovimientoPorClicDB.barFrame = "minimal"
addon.RefreshBars()
assert(enemy.rim.texture.texture:find("MarcoMinimalista") and enemy.healthText.point[1] == "RIGHT")
MovimientoPorClicDB.barFrame = "flat"
addon.RefreshBars()
assert(not enemy.rim.shown and not enemy.levelText.shown and not enemy.medal.shown and badge.alpha == 1)
assert(base.UnitFrame.name.alpha == 1 and not enemy.name.shown and enemy.point[2] == base.UnitFrame.name)
assert(enemy.point[1] == "BOTTOM" and enemy.healthText.point[1] == "CENTER", "No frame keeps the old look")
MovimientoPorClicDB.barFrame, enemyLevel = "removed style", 21
assert(addon.ReadFrameStyle() == "classic")
MovimientoPorClicDB.barFrame = nil
addon.RefreshBars()
for _, mode in ipairs({"numero", "porcentaje", "ambos", "off"}) do
    MovimientoPorClicDB.enemyHealthText = mode
    addon.RefreshBars()
    local expected = ({numero = "700", porcentaje = "70%", ambos = "700  ·  70%"})[mode]
    assert(enemy.healthText.shown == (expected ~= nil))
    if expected then assert(enemy.healthText.text == expected) end
end
addon.BarsCommand("combate")
assert(not enemy.shown)
engaged = true
driver:OnEvent("PLAYER_REGEN_DISABLED")
assert(enemy.shown)
driver:OnEvent("NAME_PLATE_UNIT_REMOVED", "nameplate1")
assert(not enemy.shown and native.alpha == 1 and badge.alpha == 1 and base.UnitFrame.name.alpha == 1)
addon.BarsCommand("off")
assert(CVars.nameplateShowEnemies == "0")

local function visibleRows()
    local rows = {}
    for _, frame in ipairs(objects) do
        if frame.health and frame.unit and frame.parent ~= base and frame.parent ~= friendBase and frame.shown then rows[frame.unit] = frame end
    end
    return rows
end
assert(not next(visibleRows()))
MovimientoPorClicDB.barsGroup = true
addon.RefreshBars()
local rows = visibleRows()
assert(rows.party1.power.shown and rows.party1.power.bar.color[1] == 1)
assert(rows.party1.rim.shown and rows.party1.levelText.shown)
assert(not rows.party2.power.shown and not rows.player)
assert(rows.party1.healthText.text == "444  ·  50%")
MovimientoPorClicDB.barsPlayer = true
MovimientoPorClicDB.barsGroupPower = false
addon.RefreshBars()
rows = visibleRows()
assert(rows.player.power.shown and rows.player.power.bar.color[2] == 1 and not rows.party1.power.shown)
tokens.player[1], tokens.player[3], tokens.player[5] = 500, 17, "RAGE"
driver:OnUpdate(0.25)
assert(rows.player.health.bar.color[2] > rows.player.health.bar.color[1], "Player health must be green")
assert(rows.player.healthText.text == "500  ·  50%" and rows.player.powerText.text == "17")
assert(rows.player.health.bar.value == 500 and rows.player.power.bar.value == 17 and rows.player.power.bar.color[2] == 0)
inRaid = true
for index = 1, 40 do tokens["raid" .. index] = tokens.party1 end
driver:OnEvent("GROUP_ROSTER_UPDATE")
rows = visibleRows()
local count = 0
for _ in pairs(rows) do count = count + 1 end
assert(count == 40 and not rows.raid2 and rows.raid40 and not rows.party1 and rows.player)
MovimientoPorClicDB.barsGroup = false
MovimientoPorClicDB.barsPlayerPower = false
addon.RefreshBars()
rows = visibleRows()
assert(rows.player and not rows.player.power.shown and not rows.raid40)
MovimientoPorClicDB.barsPlayer = false
addon.RefreshBars()
assert(not next(visibleRows()))


MovimientoPorClicDB.playerBarSize = 9000
assert(addon.ReadPlayerBar("playerBarSize") == 180 and addon.ReadPlayerBar("playerArcDistance") == 205)
addon.ApplyPlayerBars()

-- Player styles
inRaid = false
tokens.player[1] = 200
MovimientoPorClicDB.barsPlayer, MovimientoPorClicDB.barsPlayerPower = true, true
addon.RefreshBars()
local arcs = visibleRows().player
assert(not arcs.rim and arcs.health.edge.shown and arcs.power.edge.shown, "The arcs only get an edge")
MovimientoPorClicDB.barFrame = "flat"
addon.RefreshBars()
assert(not arcs.health.edge.shown)
MovimientoPorClicDB.barFrame = nil
assert(arcs.health.side == "Izquierdo" and arcs.health.warning.alpha == 1, "Low health must warn")
local clock, savedTime = 0, GetTime
GetTime = function() return clock end
local last
for step = 0, 60 do
    clock = step / 10
    addon.barPulse:OnUpdate()
    local alpha = arcs.health.alert.alpha
    assert(alpha == arcs.power.alert.alpha, "Every bar must pulse together")
    assert(alpha >= 0.29 and alpha <= 0.51 and math.abs(alpha - (last or alpha)) < 0.013, "The pulse must be slow")
    last = alpha
end
GetTime = savedTime
local flareAt = arcs.health.guide.value
secret[200], secret[1000] = true, true
addon.RefreshBars()
assert(math.abs(arcs.health.guide.value - flareAt) < 0.3 and arcs.health.warning.alpha == 1 and arcs.health.flare.shown,
    "Protected health must place the flare and the warning through curves")
secret = {}
for _, style in ipairs({"above", "below"}) do
    MovimientoPorClicDB.playerBarStyle = style
    MovimientoPorClicDB.playerHealthText = "porcentaje"
    addon.RefreshBars()
    addon.ApplyPlayerBars()
    local row = visibleRows().player
    assert(row ~= arcs and not arcs.shown and not row.health.side and row.healthText.text == "20%")
    assert(math.abs(row.point[5] * 1.8 - (style == "above" and 130 or -205)) < 0.01)
end
for _, effect in ipairs({"barFlare", "barGlow", "barLowHealth", "barTrail", "barSmooth"}) do
    MovimientoPorClicDB[effect] = false
end
addon.ApplyBarEffects()
local plain = visibleRows().player.health
assert(not plain.flare.shown and not plain.glow[1].shown and not plain.alert.shown and plain.trail.fill.alpha == 0)
MovimientoPorClicDB.barsPlayer = false

-- Places
MovimientoPorClicDB.barsGroup, MovimientoPorClicDB.groupPlace = true, "above"
MovimientoPorClicDB.groupHealthText = "numero"
lockedDown = true
addon.ApplyBarPlaces()
assert(CVars.nameplateShowFriendlyPlayers == "0", "Nameplate settings must wait for combat to end")
lockedDown = false
driver:OnEvent("PLAYER_REGEN_ENABLED")
assert(CVars.nameplateShowFriendlyPlayers == "1" and not next(visibleRows()))
local friend
for _, frame in ipairs(objects) do if frame.parent == friendBase and frame.health then friend = frame end end
assert(friend.shown and friend.healthText.text == "444" and friendBase.UnitFrame.healthBar.alpha == 0)
MovimientoPorClicDB.groupPlace = "list"
addon.ApplyBarPlaces()
assert(visibleRows().party1 and not friend.shown and friendBase.UnitFrame.healthBar.alpha == 1)
assert(CVars.nameplateShowFriendlyPlayers == "0", "The addon must undo the nameplate setting it changed")
MovimientoPorClicDB.barsGroup = false
MovimientoPorClicDB.enemyPlace, MovimientoPorClicDB.enemyHealthText = "list", "ambos"
driver:OnEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
addon.BarsCommand("always")
assert(visibleRows().nameplate1.healthText.text == "700  ·  70%" and not enemy.shown and native.alpha == 1)
addon.BarsCommand("off")
assert(not next(visibleRows()))
addon.ToggleListHandle("enemy")
addon.ResetList("enemy")
MovimientoPorClicDB = {}
addon.ApplyBarEffects()
print("Enemy, party, raid, and player bars")

-- Kill zone on the target's bar
local class, comboPoints, target = "MAGE", 0, "nameplate1"
UnitClass = function() return "Class", class end
local spellNames = {[2136] = "Fire Blast", [2098] = "Eviscerate", [20271] = "Judgement"}
local knownRanks = {["Fire Blast"] = 8412, Eviscerate = 11300, Judgement = 20271}
GetSpellInfo = function(spell)
    local name = spellNames[spell] or spell
    if knownRanks[name] then return name, nil, nil, nil, nil, nil, knownRanks[name] end
end
descriptions = {[8412] = "Blasts the enemy for 431 to 509 Fire damage.",
    [11300] = "Finishing move that causes damage per combo point:\n 1 point  : 245-355 damage\n 2 points: 430-540 damage"}
GetSpellDescription = function(id) return descriptions[id] end
GetComboPoints = function() return comboPoints end
local plainIsUnit = UnitIsUnit
UnitIsUnit = function(unit, reference)
    if reference == "target" then return unit == target end
    return plainIsUnit(unit, reference)
end
tokens.nameplate1[1] = 700
addon.BarsCommand("siempre")
local kill = enemy.health.kill
assert(kill and kill.shown and kill.value == 470 and kill.color[4] == 0.16, "Fire Blast must mark the middle of its range")
tokens.nameplate1[1] = 400
addon.RefreshBars()
assert(kill.color[4] == 0.45, "The band must brighten when one cast kills")
tokens.nameplate1[1] = 700
descriptions[8412] = "Blasts the enemy for 200 to 240 Fire damage."
addon.RefreshBars()
assert(kill.value == 220 and kill.ticks[2].shown and not kill.ticks[3], "One mark for each further cast")
assert(kill.ticks[1].point[4] == 1400 * 2 * 220 / 1000)
secret[700], secret[1000] = true, true
addon.RefreshBars()
assert(kill.shown and kill.value == 220 and kill.color[4] == 0.16 and kill.alpha == 1 and not kill.ticks[1].shown,
    "Protected health keeps the band but not the marks")
secret = {}
class = "ROGUE"
addon.RefreshBars()
assert(not kill.shown, "Without combo points there is nothing to mark")
comboPoints = 2
addon.RefreshBars()
assert(kill.shown and kill.value == 485 and not kill.ticks[1].shown)
class = "PALADIN"
addon.RefreshBars()
assert(not kill.shown, "Without a seal there is nothing to judge")
-- Judgement does what the active seal's tooltip says.
spellNames[1311649], spellNames[20163], spellNames[21082] = "Seal of Fury", "Seal of Fury", "Seal of the Crusader"
knownRanks["Seal of Fury"], knownRanks["Seal of the Crusader"] = 20163, 21082
descriptions[20163] = "Holy fury for 30 sec.\r\n\r\nUnleashing this Seal's energy causes 72 to 77 Holy damage."
local buff = {name = "Seal of Fury", spellId = 20163}
C_UnitAuras = {GetAuraDataByIndex = function(_, index) return index == 1 and buff or nil end}
addon.RefreshBars()
assert(kill.shown and kill.value == 74, "Judgement takes the middle of the seal's range")
-- In combat the buffs may be hidden, so the seals cast are remembered.
local function cast(id)
    for _, frame in ipairs(objects) do
        if frame.registered.UNIT_SPELLCAST_SUCCEEDED then frame:OnEvent("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", id) end
    end
end
lockedDown = true
cast(21082)
addon.RefreshBars()
assert(not kill.shown, "The Crusader seal judges for no damage")
cast(20163)
addon.RefreshBars()
assert(kill.shown and kill.value == 74)
-- Hits are hidden, so what Judgement really does comes from the damage meter after each fight.
local function fightEnds()
    for _, frame in ipairs(objects) do
        if frame.registered.UNIT_SPELLCAST_SUCCEEDED then frame:OnEvent("PLAYER_REGEN_ENABLED") end
    end
end
local plainTimer, plainEnum = C_Timer, Enum
C_Timer = {After = function(_, callback) callback() end}
Enum = {DamageMeterSessionType = {Current = 1}, DamageMeterType = {DamageDone = 0}}
UnitGUID = UnitGUID or function() return "Player-1" end
local dealt = 283
C_DamageMeter = {GetCombatSessionSourceFromType = function()
    return {combatSpells = {{spellID = 20183, totalAmount = dealt}, {spellID = 6603, totalAmount = 537}}}
end}
spellNames[20183], knownRanks["Judgement of Fury"] = "Judgement of Fury", 20183
lockedDown = false
cast(20271)
cast(20271)
fightEnds()
addon.RefreshBars()
assert(kill.value == 141, "Damage over casts is what one Judgement does")
dealt = 900
lockedDown = true
cast(20271)
fightEnds()
addon.RefreshBars()
assert(kill.value == 141, "Numbers hidden by a new fight teach nothing")
lockedDown = false
fightEnds()
addon.RefreshBars()
assert(kill.value == 141, "A fight without Judgements teaches nothing")
-- Every class learns the same way. A finisher is priced before the cast spends its combo points.
class, comboPoints, spellNames[2098] = "ROGUE", 2, "Eviscerate"
C_DamageMeter = {GetCombatSessionSourceFromType = function()
    return {combatSpells = {{spellID = 2098, totalAmount = 970}}}
end}
local function spellEvent(event, ...)
    for _, frame in ipairs(objects) do
        if frame.registered.UNIT_SPELLCAST_SENT then frame:OnEvent(event, "player", ...) end
    end
end
spellEvent("UNIT_SPELLCAST_SENT", "Target", "guid-1", 2098)
comboPoints = 0
spellEvent("UNIT_SPELLCAST_SUCCEEDED", "guid-1", 2098)
fightEnds()
comboPoints = 2
addon.RefreshBars()
assert(kill.value == 970, "Twice what the tooltip said, so twice from now on")
comboPoints = 1
addon.RefreshBars()
assert(kill.value == 600, "The correction applies to any number of combo points")
addon.ResetKillLearning()
assert(kill.value == 300, "Forgetting goes back to the tooltip")
class = "PALADIN"
MovimientoPorClicDB.killRatios = nil
C_Timer, Enum, C_DamageMeter = plainTimer, plainEnum, nil
lockedDown, buff = false, nil
addon.RefreshBars()
assert(not kill.shown, "No seal, nothing to judge")
C_UnitAuras = nil
class = "WARRIOR"
spellNames[78], spellNames[5308] = "Heroic Strike", "Execute"
knownRanks["Heroic Strike"] = 78
descriptions = {[78] = "A strong attack that increases melee damage by 11.",
    [5308] = "Attempt to finish off a wounded foe, causing 125 damage and converting each extra point of rage into 3 additional damage. Only usable on enemies that have less than 20% health."}
addon.RefreshBars()
assert(kill.shown and kill.value == 11, "Before Execute, warriors fall back to Heroic Strike")
knownRanks.Execute = 5308
tokens.player[3] = 10
addon.RefreshBars()
assert(not kill.shown, "Execute needs its rage")
tokens.player[3] = 35
addon.RefreshBars()
assert(kill.value == 185 and not kill.ticks[1].shown, "Execute adds the damage of the extra rage")
tokens.player[3] = 65
addon.RefreshBars()
assert(kill.value == 200, "Execute only kills below 20%")
class = "DRUID"
spellNames[22568], spellNames[5176] = "Ferocious Bite", "Wrath"
knownRanks["Ferocious Bite"], knownRanks.Wrath = 22568, 5176
descriptions[5176] = "Causes 13 to 16 Nature damage to the target."
addon.RefreshBars()
assert(kill.value == 14, "Druids out of cat form use Wrath")
local plainPowerType = UnitPowerType
UnitPowerType = function() return 3, "ENERGY" end
comboPoints = 0
addon.RefreshBars()
assert(not kill.shown, "In cat form, Wrath does not apply")
UnitPowerType = plainPowerType
tokens.player[3] = 17
local auras = {{icon = 136118, applications = 3, duration = 15, expirationTime = 20},
    {icon = 135817, applications = 0, duration = 0, expirationTime = 0}}
C_UnitAuras = {GetAuraDataByIndex = function(unit, index, filter)
    assert(filter == "HARMFUL|PLAYER", "Only the player's own effects")
    return unit == "nameplate1" and auras[index] or nil
end}
addon.RefreshBars()
local effects = enemy.effects
assert(effects[1].shown and effects[1].texture.texture == 136118 and effects[1].count.text == 3)
assert(effects[1].cooldown.cooldown[1] == 5 and effects[1].cooldown.cooldown[2] == 15)
assert(effects[2].shown and effects[2].count.text == "" and not effects[2].cooldown.shown and not effects[3])
auras[2] = nil
addon.RefreshBars()
assert(effects[1].shown and not effects[2].shown)
local readAura = C_UnitAuras.GetAuraDataByIndex
C_UnitAuras.GetAuraDataByIndex = function() error("Auras cannot be accessed when secret") end
addon.RefreshBars()
assert(not effects[1].shown, "Secret auras show no icons and raise no errors")
local aurasSecret = true
C_Secrets = {ShouldAurasBeSecret = function() return aurasSecret end}
C_UnitAuras.GetAuraDataByIndex = function() aurasSecret = "called" end
addon.RefreshBars()
assert(aurasSecret == true, "Secret auras are not requested")
aurasSecret, C_UnitAuras.GetAuraDataByIndex = false, readAura
addon.RefreshBars()
assert(effects[1].shown, "The icons return once auras can be read")
C_Secrets = nil
MovimientoPorClicDB.targetEffects = false
addon.RefreshBars()
assert(not effects[1].shown)
MovimientoPorClicDB.targetEffects = nil
local threat, grouped = 3, false
local plainThreat = UnitThreatSituation
UnitThreatSituation = function() return threat end
IsInGroup = function() return true end
addon.RefreshBars()
assert(not enemy.health.threat and enemy.rim.texture.tint[2] == 0.15, "Threat tints the frame")
threat = 0
addon.RefreshBars()
assert(enemy.rim.texture.tint[2] == 1)
threat = 3
MovimientoPorClicDB.barFrame = "flat"
IsInGroup = function() return grouped end
addon.RefreshBars()
assert(not enemy.health.threat, "Alone, the enemy always attacks the player")
grouped = true
addon.RefreshBars()
assert(enemy.health.threat.shown and enemy.health.threat.color[2] == 0.15, "Red when it attacks the player")
threat = 1
addon.RefreshBars()
assert(enemy.health.threat.color[2] == 0.6, "Orange when the player is about to pull it")
threat = 0
addon.RefreshBars()
assert(not enemy.health.threat.shown)
threat = 3
MovimientoPorClicDB.threatBorder = false
addon.RefreshBars()
assert(not enemy.health.threat.shown)
UnitThreatSituation, IsInGroup = plainThreat, nil
engaged = true
UnitThreatSituation = function() end
addon.BarsCommand("combate")
assert(enemy.shown, "In combat, the target gets its bar even when threat is hidden")
target = nil
addon.RefreshBars()
assert(not enemy.shown, "Other enemies still need threat or to be attacking the player")
target, engaged, UnitThreatSituation = "nameplate1", false, plainThreat
addon.BarsCommand("siempre")
MovimientoPorClicDB.killHint = false
addon.RefreshBars()
assert(not kill.shown)
MovimientoPorClicDB.killHint = nil
target = nil
addon.RefreshBars()
assert(not kill.shown, "Only the target gets the band")
UnitIsUnit = plainIsUnit
addon.BarsCommand("off")
MovimientoPorClicDB = {}
print("Kill zone, cast marks, my effects, and threat outline on the target")

local function fire(event, ...)
    for _, frame in ipairs(objects) do
        if frame.registered[event] then frame:OnEvent(event, ...) end
    end
end

local function find(kind, text)
    for _, frame in ipairs(objects) do
        if frame.kind == kind and frame.text == text then return frame end
    end
end

local function load(name)
    assert(loadfile(root .. name .. ".lua"))("MovimientoPorClic", addon)
end

local tracked, pin, trackingPin = 10, nil, false
local queued = {}
C_Timer = {After = function(_, callback) queued[#queued + 1] = callback end}
local function flushTimers()
    local callbacks = queued
    queued = {}
    for _, callback in ipairs(callbacks) do callback() end
end
local map, width, height, now = 1, 0, 0, 10
local points = {{questID = 10, x = 0.55, y = 0.20}, {questID = 12, x = 0.22, y = 0.20}}
local questLog = {{isHeader = true}, {questID = 10, title = "Quest A"}, {questID = 12, title = "Quest B"}}
local ready = {}
local function point(x, y) return {GetXY = function() return x, y end} end
C_Map = {
    GetBestMapForUnit = function() return map end,
    GetMapWorldSize = function() return width, height end,
    GetPlayerMapPosition = function() return point(0.20, 0.20) end,
    GetUserWaypoint = function() return pin end,
}
C_SuperTrack = {
    GetSuperTrackedQuestID = function() return tracked end,
    IsSuperTrackingUserWaypoint = function() return trackingPin end,
    IsSuperTrackingAnything = function() return trackingPin or tracked > 0 end,
    SetSuperTrackedQuestID = function(id) tracked, trackingPin = id, false end,
    SetSuperTrackedUserWaypoint = function() tracked, trackingPin = 0, true end,
    ClearAllSuperTracked = function() tracked, trackingPin = 0, false end,
}
C_QuestLog = {
    GetQuestsOnMap = function() return points end,
    GetNumQuestLogEntries = function() return #questLog end,
    GetInfo = function(index) return questLog[index] end,
    GetNextWaypoint = function() end,
    GetNextWaypointForMap = function() end,
    GetTitleForQuestID = function(id) return id == 10 and "Quest A" or "Quest B" end,
    IsOnQuest = function(id) return id == 10 or id == 12 end,
    ReadyForTurnIn = function(id) return ready[id] end,
    GetQuestObjectives = function() return {} end,
}
GetPlayerFacing = function() return 0 end
GetTime = function() return now end
GetBindingAction = function() return "" end
UIErrorsFrame = new("Frame")
SlashCmdList = {}

local lastMenu
local function menu()
    local rootMenu = {buttons = {}, titles = {}, radios = {}}
    function rootMenu:CreateButton(title, callback)
        self.buttons[title] = callback
        return menu()
    end
    function rootMenu:CreateTitle(title) self.titles[title] = true end
    function rootMenu:CreateCheckbox() end
    function rootMenu:CreateDivider() end
    function rootMenu:SetScrollMode() end
    function rootMenu:CreateRadio(_, read, write, key)
        self.radios[key] = {read = read, write = write}
        return {AddInitializer = function() end}
    end
    return rootMenu
end
MenuUtil = {CreateContextMenu = function(_, generator)
    lastMenu = menu()
    generator(nil, lastMenu)
end}
Menu = {ModifyMenu = function() end}
EventRegistry = {RegisterCallback = function() end}
local categories = {}
local function register(frame, label)
    local category = {frame = frame, label = label, GetID = function(self) return self.label end}
    categories[label] = category
    return category
end
Settings = {
    RegisterCanvasLayoutCategory = register,
    RegisterAddOnCategory = function() end,
}
SettingsPanel = {Close = function() end}

Enum = {
    BagIndex = {Keyring = -1, Characterbanktab = -2, Backpack = 0, Bag_4 = 4,
        ReagentBag = 5, CharacterBankTab_1 = 6},
    ItemClass = {Questitem = 12, Consumable = 0, Weapon = 2},
    ItemQuality = {Poor = 0},
}
Constants = {InventoryConstants = {NumReagentBagSlots = 0}}
UISpecialFrames = {}
GameTooltip = {GetOwner = function() end, IsOwned = function() return false end}
GetCursorInfo = function() end
SpellIsTargeting = function() return false end
local alt = false
IsAltKeyDown = function() return alt end
SetItemButtonQuality = function() end
SetItemButtonCount = function() end
SetItemButtonDesaturated = function() end
C_Item = {GetItemInfoInstant = function() return nil, nil, nil, nil, nil, 0 end}
local bagItems = {
    [-2] = {{itemID = 11, itemName = "Bank item", iconFileID = 11}},
    [-1] = {[32] = {itemID = 22, itemName = "Key", iconFileID = 22}},
    [0] = {{itemID = 33, itemName = "Poción", iconFileID = 33}},
    [5] = {{itemID = 50, itemName = "Unavailable reagent bag", iconFileID = 50}},
    [6] = {{itemID = 55, itemName = "Bank bag item", iconFileID = 55}},
}
C_Container = {
    GetContainerNumSlots = function(bag) return bag == -1 and 32 or (bagItems[bag] and 2 or 0) end,
    GetContainerNumFreeSlots = function() return 0, 0 end,
    GetContainerItemInfo = function(bag, slot) return bagItems[bag] and bagItems[bag][slot] end,
    GetContainerItemQuestInfo = function() return {questID = 0} end,
}
local reloads = 0
ReloadUI = function() reloads = reloads + 1 end

for _, file in ipairs({"MovimientoPorClic", "Brujula", "Misiones", "Rutas", "ObjetoMision", "Mochila", "Vendedor", "Opciones", "Edicion"}) do load(file) end
locale = "esMX"
MovimientoPorClicDB = {initialized = true, bagFavorites = {[33] = true}, autoSortBags = true}
fire("ADDON_LOADED", "UnrelatedAddon")
assert(next(categories) == nil)
fire("ADDON_LOADED", "MovimientoPorClic")
assert(addon.GetLanguage() == "es" and addon.GetLanguagePreference() == "auto")
assert(find("Button", "Misiones") and find("FontString", "NO"))
assert(categories.Trailward and not find("Button", "Cerrar"))
find("Button", "Abrir ajustes"):OnClick()
local window = find("Button", "Cerrar").parent
assert(window.shown)
find("Button", "Cerrar"):OnClick()
assert(not window.shown)
SlashCmdList.MOVIMIENTOPORCLIC("options")
assert(window.shown)

local function option(caption, position)
    for _, frame in ipairs(objects) do
        if frame.kind == "CheckButton" and frame.parent.label and frame.parent.label.text == caption then
            position = (position or 1) - 1
            if position == 0 then return frame end
        end
    end
end
local arrowOption = option("Mostrar la flecha de misiones")
local sortOption = option("Ordenar las bolsas al abrir la mochila y al recoger botín")
local moveOption = option("Moverme con clic derecho")
assert(arrowOption.checked and sortOption.checked and moveOption.checked,
    "Active settings must look active the first time the window opens")
arrowOption:OnClick()
sortOption:OnClick()
moveOption:OnClick()
assert(MovimientoPorClicDB.questArrow == false and MovimientoPorClicDB.autoSortBags == false
    and CVars.autoInteract == "0", "One click must turn an active setting off")
assert(not arrowOption.checked and not sortOption.checked and not moveOption.checked)
arrowOption:OnClick()
moveOption:OnClick()
assert(MovimientoPorClicDB.questArrow and CVars.autoInteract == "1")

local designs = 0
for _, frame in ipairs(objects) do
    if frame.design then
        designs = designs + 1
        frame:OnClick()
        local texture = addon.compassMarker.texture
        local file = assert(io.open((texture:gsub("^Interface\\AddOns\\", ""):gsub("\\", "/")) .. ".tga", "rb"), texture)
        file:close()
        assert(MovimientoPorClicDB.arrowDesign == frame.design)
    end
end
assert(designs == 11, "The classic arrow and ten races")
print("Settings window opens in sync and turns options off")

local languageMenu = menu()
window.language.menu(nil, languageMenu)
assert(languageMenu.radios.auto.read("auto"))
languageMenu.radios.en.write("en")
assert(MovimientoPorClicDB.language == nil and reloads == 0)
local apply = find("Button", "Aplicar y recargar interfaz")
lockedDown = true
fire("PLAYER_REGEN_DISABLED")
assert(apply.enabled == false)
apply:OnClick()
assert(MovimientoPorClicDB.language == nil and reloads == 0)
lockedDown = false
fire("PLAYER_REGEN_ENABLED")
assert(apply.enabled == true)
apply:OnClick()
assert(MovimientoPorClicDB.language == "en" and reloads == 1)
assert(addon.GetLanguage() == "es")
addon.InitializeLanguage()
assert(addon.GetLanguage() == "en")
MovimientoPorClicDB.language = "es"
locale = "enUS"
addon.InitializeLanguage()
assert(addon.GetLanguage() == "es")
MovimientoPorClicDB.language = "invalid"
locale = "esES"
addon.InitializeLanguage()
assert(addon.GetLanguage() == "es")
for client, key in pairs({ptBR = "pt", deDE = "de", frFR = "fr", itIT = "it", ruRU = "ru", koKR = "ko",
    zhCN = "zhCN", zhTW = "zhTW", enGB = "en"}) do
    locale = client
    addon.InitializeLanguage()
    assert(addon.GetLanguage() == key)
    assert(addon.Font("GameFontNormal") == "GameFontNormal")
end
locale = "enUS"
MovimientoPorClicDB.language = "ko"
addon.InitializeLanguage()
assert(addon.GetLanguage() == "en", "A language without its font must not be used")
MovimientoPorClicDB.language = "de"
addon.InitializeLanguage()
assert(addon.GetLanguage() == "de" and addon.L("Close") == "Schließen")
MovimientoPorClicDB.language = nil
addon.InitializeLanguage()
print("Locale, settings initialization, language apply, and command aliases")

local resourceOption = "Incluir barra de maná, energía u otro recurso"
local playerResource, groupResource = option(resourceOption, 1), option(resourceOption, 2)
assert(playerResource.enabled == false and groupResource.enabled == false)
option("Mostrar sus barras de vida"):OnClick()
assert(groupResource.enabled and not playerResource.enabled)
for _, frame in ipairs(objects) do
    if frame.kind == "DropdownButton" then
        local choices = menu()
        frame.menu(nil, choices)
        if choices.radios.ambos then
            choices.radios.porcentaje.write("porcentaje")
            assert(choices.radios.porcentaje.read("porcentaje"))
        end
    end
end
for _, key in ipairs({"playerHealthText", "groupHealthText", "enemyHealthText"}) do
    assert(MovimientoPorClicDB[key] == "porcentaje", "Each kind of bar must have its own text")
end
SlashCmdList.MOVIMIENTOPORCLIC("bars combat")
assert(MovimientoPorClicDB.barras == "combate")
SlashCmdList.MOVIMIENTOPORCLIC("barras off")
assert(MovimientoPorClicDB.barras == "off")
print("Health bar menu dependencies and legacy and English slash commands")

-- Edit mode
local cursorX, cursorY = 0, 0
GetCursorPosition = function() return cursorX, cursorY end
addon.ResetPlayerBars()
MovimientoPorClicDB.barsPlayer = false
SlashCmdList.MOVIMIENTOPORCLIC("edit")
local toolbar
for _, frame in ipairs(objects) do if frame.name == "TrailwardEditMode" then toolbar = frame end end
toolbar:OnUpdate()
local function handle(piece)
    for _, frame in ipairs(objects) do if frame.piece == piece then return frame end end
end
assert(toolbar.shown and handle("health").shown and handle("power").shown and not handle("row").shown,
    "Edit mode must show the bars even when they are off")
handle("health"):OnDragStart()
cursorX, cursorY = -52, 33
toolbar:OnUpdate()
handle("health"):OnDragStop()
local x, y = addon.PlayerOffset("health")
assert(x == -55 and y == 30, "Dragging must follow the cursor and snap to the grid")
x, y = addon.PlayerOffset("power")
assert(x == 55 and y == 30, "The other arc must mirror it")
local arc = addon.PlayerPiece("health")
assert(arc.point[4] == -260 and arc.point[5] == 30)
cursorX = 500
toolbar:OnUpdate()
assert(addon.PlayerOffset("health") == -55, "A released bar must stay")
handle("power"):OnMouseWheel(1)
assert(MovimientoPorClicDB.playerBarSize == 105)
handle("health"):OnClick("RightButton")
assert(addon.PlayerOffset("health") == 0 and MovimientoPorClicDB.playerHealthOffset == nil)
fire("PLAYER_REGEN_DISABLED")
assert(not toolbar.shown, "Combat must end edit mode")
toolbar:OnHide()
assert(not addon.PlayerPiece("health"):IsVisible())
lockedDown = true
assert(addon.OpenEditMode() == false and not toolbar.shown)
lockedDown = false
local returned = false
queued = {}
addon.OpenEditMode(function() returned = true end)
toolbar:Hide()
toolbar:OnHide()
assert(not returned and #queued == 1, "Settings must reopen after Escape has finished")
queued[1]()
assert(returned)
queued = {}
MovimientoPorClicDB.playerBarSize = nil
print("Edit mode")

addon.RefreshArrow()
assert(find("FontString", "Quest A"), "A zero-size map must not report arrival")
pin = {uiMapID = map, position = point(0.9, 0.9)}
width, height = 100, 100
addon.RefreshArrow()
assert(find("FontString", "Quest A  •  32 m"), "A saved pin must not replace a tracked quest")
trackingPin, tracked = true, 0
addon.RefreshArrow()
assert(find("FontString", "Map pin  •  91 m"), "An explicitly tracked pin must still work")
pin = nil
tracked, trackingPin = 10, false
addon.OpenRouteMenu(UIParent)
lastMenu.buttons["Start route"]()
assert(tracked == 12, "The nearest quest must be first")
addon.OpenRouteMenu(UIParent)
lastMenu.buttons["End route"]()
assert(tracked == 10 and not addon.GetRouteStop(map), "Ending at a different stop restores the original quest")
addon.OpenRouteMenu(UIParent)
lastMenu.buttons["Start route"]()
addon.OpenRouteMenu(UIParent)
lastMenu.buttons["Skip this stop"]()
assert(tracked == 10, "Skipping advances to the next quest")
tracked = 99
fire("SUPER_TRACKING_CHANGED")
flushTimers()
assert(tracked == 99 and not addon.GetRouteStop(map), "The route must yield to manually tracking another quest")
tracked = 10
addon.OpenRouteMenu(UIParent)
lastMenu.buttons["Start route"]()
tracked = 0
ready[12] = true
fire("SUPER_TRACKING_CHANGED")
flushTimers()
assert(tracked == 10 and addon.GetRouteStop(map).questID == 10, "WoW clearing completed tracking must advance the route")
pin = {uiMapID = map, position = point(0.9, 0.9)}
trackingPin, tracked = true, 0
fire("SUPER_TRACKING_CHANGED")
flushTimers()
assert(trackingPin and not addon.GetRouteStop(map), "The route must yield to an explicitly tracked pin")
pin, trackingPin = nil, false
print("Navigation scale, pin priority, route order, advance, manual tracking, and restoration")

local shift, selections, accepting, rewards = false, 0, 0, 0
local cost, choiceCount = 0, 0
tokens.questnpc = {}
C_GossipInfo = {
    GetAvailableQuests = function() return {{questID = 22}} end,
    SelectAvailableQuest = function(id) assert(id == 22); selections = selections + 1 end,
    GetActiveQuests = function() return {} end,
}
IsShiftKeyDown = function() return shift end
GetQuestID = function() return 22 end
AcceptQuest = function() accepting = accepting + 1 end
GetNumQuestChoices = function() return choiceCount end
GetQuestMoneyToGet = function() return cost end
GetQuestReward = function() rewards = rewards + 1 end
MovimientoPorClicDB.autoAccept = true
MovimientoPorClicDB.autoTurnIn = true
shift = true
fire("GOSSIP_SHOW")
assert(selections == 0)
shift = false
fire("GOSSIP_SHOW")
fire("GOSSIP_SHOW")
assert(selections == 1)
fire("QUEST_DETAIL")
assert(accepting == 1)
cost, choiceCount = 100, 0
fire("QUEST_COMPLETE")
assert(rewards == 0)
cost, choiceCount = 0, 2
fire("QUEST_COMPLETE")
assert(rewards == 0)
choiceCount = 0
fire("QUEST_COMPLETE")
assert(rewards == 1)
print("Quest dialogue holds, duplicate events, payment, and reward choices")

SlashCmdList.MOVIMIENTOPORCLIC("bags")
local function visibleItem(icon)
    for _, frame in ipairs(objects) do
        if frame.kind == "ItemButton" and frame.icon == icon and frame.shown then return frame end
    end
end
assert(visibleItem(22) and visibleItem(33))
assert(not visibleItem(11) and not visibleItem(55), "Bank items must never appear in the backpack")
assert(not visibleItem(50), "An unavailable reagent bag must never appear in the backpack")
assert(find("FontString", "1 of 2 slots free"), "The keyring and bank must not contribute to backpack capacity")
local label = find("FontString", "Favorites only")
assert(label and label.parent)
label.parent:SetChecked(true)
label.parent:OnClick()
assert(visibleItem(33) and not visibleItem(22))
local searchBox = find("EditBox", "")
searchBox:SetText("pocion")
searchBox:OnTextChanged()
assert(visibleItem(33), "Search must ignore Spanish accents")
visibleItem(33):OnClick("LeftButton")
assert(MovimientoPorClicDB.bagFavorites[33], "A plain click must not change favorites")
alt = true
visibleItem(33):OnClick("LeftButton")
assert(MovimientoPorClicDB.bagFavorites[33] == nil and not visibleItem(33))
print("Bag boundaries, free-space count, favoriting, and accent-insensitive search")

-- A route survives a reload, and its order does not leave a far stop for last.
questLog[#questLog + 1] = {questID = 14, title = "Quest C"}
C_QuestLog.IsOnQuest = function(id) return id == 10 or id == 12 or id == 14 end
ready, width, height, tracked, trackingPin, pin = {}, 100, 100, 10, false, nil
points = {{questID = 10, x = 0.30, y = 0.20}, {questID = 12, x = 0.05, y = 0.20}, {questID = 14, x = 0.60, y = 0.20}}
addon.OpenRouteMenu(UIParent)
lastMenu.buttons["Start route"]()
assert(addon.GetRouteStop(map).questID == 12, "Going to the nearest stop first would walk further")
local saved = MovimientoPorClicCharDB.route
assert(saved, "The route must be saved for the character")
addon.StopRoute()
assert(not MovimientoPorClicCharDB.route, "An ended route must not come back")
MovimientoPorClicCharDB.route, tracked = saved, 0
local savedEntries = C_QuestLog.IsOnQuest
C_QuestLog.IsOnQuest = function() return false end
fire("QUEST_LOG_UPDATE")
flushTimers()
assert(not addon.GetRouteStop(map) and MovimientoPorClicCharDB.route, "An empty quest log must not lose the route")
C_QuestLog.IsOnQuest = savedEntries
fire("QUEST_LOG_UPDATE")
flushTimers()
assert(addon.GetRouteStop(map).questID == 12 and tracked == 12, "The saved route resumes")
addon.StopRoute()
print("Route order without detours, and routes kept across reloads")

-- Automatic world arrow: WoW only marks what it tracks
C_Navigation = {HasValidScreenPosition = function() return false end, WasClampedToScreen = function() return false end}
points = {{questID = 10, x = 0.60, y = 0.20}, {questID = 12, x = 0.25, y = 0.20}}
tracked, MovimientoPorClicCharDB = 0, {}
addon.RefreshArrow()
assert(tracked == 0, "Off by default")
addon.SetAutoWorldArrow(true)
assert(MovimientoPorClicDB.questWorldMarker and tracked == 12, "The nearest quest gets tracked")
points[1].x = 0.24
addon.RefreshArrow()
assert(tracked == 12, "A slightly closer quest must not make the arrow jump")
points[1].x = 0.21
addon.RefreshArrow()
assert(tracked == 10, "A clearly closer one takes over")
tracked, points[1].x = 12, 0.21
addon.RefreshArrow()
assert(tracked == 12, "A quest the player picks stays")
MovimientoPorClicCharDB.autoTracked = 12
lockedDown = true
addon.RefreshArrow()
assert(tracked == 12, "Tracking does not change in combat")
lockedDown = false
addon.SetAutoWorldArrow(false)
addon.RefreshArrow()
assert(tracked == 12)
MovimientoPorClicDB.questWorldMarker = nil
print("Automatic world arrow")

-- World arrow: its own size and, if wanted, its own design
C_Navigation = {HasValidScreenPosition = function() return true end, WasClampedToScreen = function() return false end,
    GetFrame = function() return UIParent end}
MovimientoPorClicDB.questWorldMarker, MovimientoPorClicDB.arrowDesign, tracked = true, "orc", 12
points[2].x = 0.70
addon.RefreshArrow()
local mark
for _, frame in ipairs(objects) do if frame.icon and type(frame.icon) == "table" and frame.parent == UIParent then mark = frame end end
assert(mark.shown and mark.size == 35 and mark.icon.texture:find("Orco"), "By default it is as before")
MovimientoPorClicDB.worldMarkerSize, MovimientoPorClicDB.worldArrowDesign = 200, "gnome"
addon.ApplyArrowDesign()
assert(mark.size == 70 and mark.icon.texture:find("Gnomo") and addon.compassMarker.texture:find("Orco"),
    "Only the world arrow changes")
MovimientoPorClicDB.worldMarkerSize = 9000
assert(addon.ReadNavigationSize("worldMarkerSize") == 300 and addon.ReadNavigationSize("questArrowSize") == 100)
MovimientoPorClicDB.worldArrowDesign, MovimientoPorClicDB.worldMarkerSize = "same", nil
addon.ApplyArrowDesign()
assert(mark.size == 35 and mark.icon.texture:find("Orco"))
-- Up close WoW's anchor jumps around: the arrow leaves, and returns only once well away.
local standing = C_Map.GetPlayerMapPosition
for _, step in ipairs({{0.40, false}, {0.25, false}, {0.10, true}, {0.25, true}}) do
    C_Map.GetPlayerMapPosition = function() return point(step[1], 0.20) end
    addon.RefreshArrow()
    assert(mark.shown == step[2], "World arrow from " .. step[1])
end
C_Map.GetPlayerMapPosition = standing
-- WoW's own distance to its anchor wins over the map: here the map still says 50 yards.
for _, step in ipairs({{15, false}, {80, true}}) do
    C_Navigation.GetDistance = function() return step[1] end
    addon.RefreshArrow()
    assert(mark.shown == step[2], "World arrow with the anchor at " .. step[1])
end
C_Navigation.GetDistance = nil
-- A ghost is led to the body, even with the quest arrow off, until it lives again.
local ghost, wasArrow = true, MovimientoPorClicDB.questArrow
UnitIsGhost = function() return ghost end
C_DeathInfo = {GetCorpseMapPosition = function() return point(0.60, 0.20) end}
MovimientoPorClicDB.questArrow = false
addon.RefreshArrow()
local body
for _, object in ipairs(objects) do
    if type(object.text) == "string" and object.text:find("Your body", 1, true) then body = object end
end
assert(body and body.parent.shown and not mark.shown, "The arrow leads back to the body, with WoW's own marker")
MovimientoPorClicDB.corpseArrow = false
addon.RefreshArrow()
assert(not body.parent.shown, "The corpse arrow can be turned off")
MovimientoPorClicDB.corpseArrow = nil
addon.RefreshArrow()
assert(body.parent.shown)
ghost = false
addon.RefreshArrow()
assert(not body.parent.shown, "Alive again, the quest arrow setting rules")
MovimientoPorClicDB.questArrow = wasArrow
UnitIsGhost, C_DeathInfo = nil, nil
addon.RefreshArrow()
-- Inside a quest area nothing points anywhere.
local function shows(text)
    for _, object in ipairs(objects) do
        if type(object.text) == "string" and object.text:find(text, 1, true) then return object end
    end
end
MovimientoPorClicDB.questArrow = true
C_Minimap = {IsInsideQuestBlob = function(id) return id == 12 end}
addon.RefreshArrow()
assert(shows("In the area") and not mark.shown, "Inside the area the arrows leave")
local wasReady = ready
ready = {[12] = true, [14] = true}
addon.RefreshArrow()
assert(mark.shown and not shows("In the area"), "A finished quest points at where to hand it in")

-- Completed quests show on WoW's experience bar what they will pay.
GetQuestLogRewardXP = function(id) return id * 10 end
UnitXP, UnitXPMax = function() return 250 end, function() return 1000 end
hooksecurefunc = function(object, name, callback)
    local original = object[name]
    object[name] = function(...) original(...) callback(...) end
end
local xpBar = {StatusBar = CreateFrame("StatusBar"), OverlayFrame = {Text = CreateFrame("Frame")}, currXP = 250}
function xpBar:SetBarText(text) self.OverlayFrame.Text:SetText(text) end
function xpBar:UpdateCurrentText() self:SetBarText("XP 250 / 1000") end
StatusTrackingBarManager = {barContainers = {{bars = {[4] = xpBar}}}}
local before = #objects
fire("QUEST_LOG_UPDATE")
local done, faint = objects[before + 1], objects[before + 2]
if done.color[4] < faint.color[4] then done, faint = faint, done end
assert(done.parent == xpBar.StatusBar and done.shown and done.point[2] == 1400 / 4, "The gain starts where the fill ends")
assert(faint.shown and faint.point[2] == 1400 * (250 + 260) / 1000, "The unfinished quests follow the finished ones")
local text = xpBar.OverlayFrame.Text.text
assert(text:find("^XP 250 / 1000  |cffffc033%+260|r  |cffb09458%(%+%d+%)|r$"), text)
ready = {}
fire("QUEST_LOG_UPDATE")
assert(not done.shown and faint.point[2] == 1400 / 4, "Nothing to hand in, only the faint stretch")
MovimientoPorClicDB.questExperience = false
addon.RefreshExperience()
assert(not done.shown and not faint.shown and xpBar.OverlayFrame.Text.text == "XP 250 / 1000", "Turned off")
MovimientoPorClicDB.questExperience = nil
ready, C_Minimap, GetQuestLogRewardXP, MovimientoPorClicDB.questArrow = wasReady, nil, nil, nil
StatusTrackingBarManager = nil
addon.RefreshArrow()
MovimientoPorClicDB.questWorldMarker, MovimientoPorClicDB.arrowDesign = nil, nil
print("World arrow size, design and arrival")

-- Merchant: grey items and repairs
local usedSlots, repairs, money = {}, 0, 50
bagItems[0] = {{itemID = 60, itemName = "Broken fang", quality = 0}, {itemID = 61, itemName = "Lucky junk", quality = 0}}
bagItems[1] = {{itemID = 62, itemName = "Sword", quality = 2}, {itemID = 63, itemName = "Unsellable", quality = 0, hasNoValue = true}}
C_Container.UseContainerItem = function(bag, slot) usedSlots[#usedSlots + 1] = bag .. ":" .. slot end
CanMerchantRepair = function() return true end
GetRepairAllCost = function() return 100, true end
GetMoney = function() return money end
RepairAllItems = function() repairs = repairs + 1 end
GetCoinTextureString = tostring
MovimientoPorClicDB.bagFavorites = {[61] = true}
fire("MERCHANT_SHOW")
assert(#usedSlots == 0 and repairs == 0, "Selling and repairing are off by default")
MovimientoPorClicDB.autoSellJunk, MovimientoPorClicDB.autoRepair = true, true
shift = true
fire("MERCHANT_SHOW")
assert(#usedSlots == 0, "Shift skips the merchant")
shift = false
fire("MERCHANT_SHOW")
assert(#usedSlots == 1 and usedSlots[1] == "0:1", "Only grey items with value that are not favorites")
assert(repairs == 0, "Without money there is no repair")
money = 500
fire("MERCHANT_SHOW")
assert(repairs == 1)
MovimientoPorClicDB.autoSellJunk, MovimientoPorClicDB.autoRepair = nil, nil
print("Junk selling and repairs at a merchant")

-- Item level on equipment in the backpack
Enum.ItemClass.Armor = 4
bagItems[0] = {{itemID = 33, itemName = "Blade", iconFileID = 33, hyperlink = "item:33"}}
bagItems[1] = nil
C_Item.GetItemInfoInstant = function() return nil, nil, nil, nil, nil, 2 end
C_Item.GetDetailedItemLevelInfo = function() return 17 end
searchBox:SetText("")
label.parent:SetChecked(false)
addon.OpenBags()
assert(visibleItem(33).level.text == 17)
MovimientoPorClicDB.bagItemLevel = false
addon.RefreshBags()
assert(visibleItem(33).level.text == "")
MovimientoPorClicDB.bagItemLevel = nil
print("Item level on equipment")

-- Quest item button
C_QuestLog.GetLogIndexForQuestID = function(id) return id end
local special = "|Hitem:700:|h[Totem]|h"
GetQuestLogSpecialItemInfo = function() return special end
C_Item.GetItemCount = function() return 1 end
C_Item.GetItemIconByID = function(id) return id end
C_Container.GetItemCooldown = function() return 0, 0 end
tracked = 10
addon.RefreshQuestItem()
local use
for _, frame in ipairs(objects) do if frame.name == "TrailwardQuestItemButton" then use = frame end end
assert(use.shown and use.attributes.item == "item:700" and use.attributes["shift-type1"] == "")
assert(use.parent == UIParent, "A secure button must not hang from the arrow")
lockedDown, special = true, nil
addon.RefreshQuestItem()
assert(use.shown, "Nothing secure changes during combat")
lockedDown = false
bagItems[0] = {{itemID = 701, itemName = "Blackwood Totem"}}
C_Item.GetItemInfoInstant = function() return nil, nil, nil, nil, nil, 12 end
C_Item.GetItemSpell = function() return "Use" end
C_QuestLog.GetQuestObjectives = function() return {} end
addon.RefreshQuestItem()
assert(not use.shown, "An item the quest does not name is not offered")
GetQuestLogQuestText = function() return "Use the Blackwood Totem at the shrine.", "" end
addon.RefreshQuestItem()
assert(use.shown and use.attributes.item == "item:701")
MovimientoPorClicDB.questItemButton = false
addon.RefreshQuestItem()
assert(not use.shown)
MovimientoPorClicDB.questItemButton = nil
print("Quest item button")

-- WoW's cast bars get the frame without reading the cast
local cast = new("StatusBar", base.UnitFrame)
cast.Border = new("Texture", cast)
base.UnitFrame.castBar = cast
driver:OnEvent("NAME_PLATE_UNIT_ADDED", "nameplate1")
local castRim
for _, frame in ipairs(objects) do if frame.parent == cast and frame.kind == "Frame" then castRim = frame end end
assert(castRim.shown and cast.Border.alpha == 0)
MovimientoPorClicDB.castFrame = false
addon.RefreshBars()
assert(not castRim.shown and cast.Border.alpha == 1, "Turning it off gives WoW's bar back")
MovimientoPorClicDB.castFrame = nil
print("Framed cast bars")

-- Teammates with effects the player can dispel
C_UnitAuras.GetAuraDataByIndex = function(unit, _, filter)
    if unit == "party1" and filter == "HARMFUL|RAID" then return {dispelName = "Poison"} end
end
assert(addon.DispelColor("party1")[2] == 0.85 and not addon.DispelColor("party2"))
assert(not addon.DispelColor("nameplate1"), "Only teammates")
inRaid, IsInGroup = false, function() return true end
MovimientoPorClicDB.barsGroup = true
addon.RefreshBars()
assert(visibleRows().party1.rim.texture.tint[2] == 0.85)
MovimientoPorClicDB.dispelWarning = false
addon.RefreshBars()
assert(visibleRows().party1.rim.texture.tint[2] == 1)
MovimientoPorClicDB.dispelWarning, MovimientoPorClicDB.barsGroup, IsInGroup = nil, false, nil
addon.RefreshBars()
print("Dispel outline on teammates")

-- Every text in the code must be in every language, with the same placeholders.
for _, name in ipairs({"MovimientoPorClic", "BarrasEnemigas", "Misiones", "Rutas", "Mochila", "Vendedor", "Opciones", "Edicion"}) do
    local file = assert(io.open(root .. name .. ".lua", "rb"))
    local source = file:read("*a")
    file:close()
    for text in source:gmatch('%f[%w]L%("([^"]+)"%)') do
        for _, key in ipairs(languages) do
            assert(addon.locales[key][text], key .. " is missing: " .. text)
        end
    end
end
for _, key in ipairs(languages) do
    for text, value in pairs(addon.locales[key]) do
        assert(addon.locales.es[text], key .. " has an extra text: " .. text)
        assert(text:gsub("[^%%]*(%%?%a?)[^%%]*", "%1") == value:gsub("[^%%]*(%%?%a?)[^%%]*", "%1") or not text:find("%%"),
            key .. " has other placeholders: " .. text)
    end
end

-- Every file in the .toc must exist.
for line in io.lines(root .. "MovimientoPorClic.toc") do
    local name = line:match("^([%w\\]+%.lua)")
    if name then assert(io.open(root .. name:gsub("\\", "/"), "rb"), name):close() end
end
print("Complete languages and addon files")
