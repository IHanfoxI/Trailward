local _, addon = ...

-- English text is the key. Each file in Idiomas fills one language; a missing text stays in English.
addon.locales = {}
addon.languages = {
    {key = "en", label = "English"},
    {key = "de", label = "Deutsch"},
    {key = "es", label = "Español"},
    {key = "fr", label = "Français"},
    {key = "it", label = "Italiano"},
    {key = "pt", label = "Português"},
    {key = "ru", label = "Русский (Russian)"},
    {key = "ko", label = "한국어 (Korean)"},
    {key = "zhCN", label = "简体中文 (Simplified Chinese)"},
    {key = "zhTW", label = "繁體中文 (Traditional Chinese)"},
}

local clientLanguages = {
    deDE = "de", esES = "es", esMX = "es", frFR = "fr", itIT = "it", ptBR = "pt", ptPT = "pt",
    ruRU = "ru", koKR = "ko", zhCN = "zhCN", zhTW = "zhTW",
}
-- A client always has the letters of its own language. These files add the others when they exist.
local scriptFonts = {
    ru = "Fonts\\FRIZQT___CYR.TTF", ko = "Fonts\\2002.TTF",
    zhCN = "Fonts\\ARKai_T.ttf", zhTW = "Fonts\\bLEI00D.ttf",
}
local language, probe
local available, fonts = {}, {}

local function ClientLanguage()
    return clientLanguages[GetLocale()] or "en"
end

function addon.HasLanguage(key)
    if key ~= "en" and not addon.locales[key] then return false end
    local font = scriptFonts[key]
    if not font or key == ClientLanguage() then return true end
    if available[key] == nil then
        probe = probe or UIParent:CreateFontString(nil, "BACKGROUND")
        probe:Hide()
        local ok, loaded = pcall(probe.SetFont, probe, font, 12, "")
        available[key] = ok and loaded and true or false
    end
    return available[key]
end

function addon.GetLanguagePreference()
    local db = MovimientoPorClicDB
    local preference = type(db) == "table" and db.language
    if preference and addon.HasLanguage(preference) then return preference end
    return "auto"
end

function addon.InitializeLanguage()
    local preference = addon.GetLanguagePreference()
    language = preference == "auto" and ClientLanguage() or preference
end

function addon.GetLanguage()
    return language
end

function addon.L(text)
    local locale = addon.locales[language]
    return locale and locale[text] or text
end

function addon.UsesDecimalComma()
    return language ~= "en" and language ~= "ko" and language ~= "zhCN" and language ~= "zhTW"
end

-- The name of a font like the given one that has the letters of the chosen language.
function addon.Font(template)
    local file = scriptFonts[language]
    if not file or language == ClientLanguage() then return template end
    local name = "Trailward" .. template
    if not fonts[name] then
        local font, base = CreateFont(name), _G[template]
        font:CopyFontObject(base)
        local _, size, flags = base:GetFont()
        font:SetFont(file, size, flags or "")
        fonts[name] = true
    end
    return name
end

function addon.ApplyButtonFont(button)
    if addon.Font("GameFontNormal") == "GameFontNormal" then return end
    button:SetNormalFontObject(addon.Font("GameFontNormal"))
    button:SetHighlightFontObject(addon.Font("GameFontHighlight"))
    button:SetDisabledFontObject(addon.Font("GameFontDisable"))
end
