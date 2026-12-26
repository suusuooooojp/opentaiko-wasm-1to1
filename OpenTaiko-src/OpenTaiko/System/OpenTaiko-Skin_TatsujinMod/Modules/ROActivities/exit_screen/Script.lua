---@diagnostic disable: undefined-global, undefined-field, need-check-nil, unused-local
-- exit_screen ROActivity (OpenTaiko 0.7.0.20 Lua API)
-- Clean backdrop + rotating circles + twinkling stars + logo + localized speech + random Don/Kat character

local Config = require("Core.Config")
local Layout = Config.load("Config/layout.json")
local Animation = Config.load("Config/animation.json")

local CENTER = Layout.center or { x = 540, y = 540 }
local CHARS = Layout.characters or {}
local SPEEDS = Animation.circle_speeds_deg_per_s or { 30, -20, 10 }
local SPEECH_LANGS = { en = true, es = true, fr = true, ja = true, ru = true, zh = true }

local tx = {}
local timer = 0
local charPos = { x = 1058, y = 131 }

local function loadTex(path)
    if not STORAGE:FileExists(path) then return nil end
    return TEXTURE:CreateTextureSync(path)
end

local function freeAll()
    for _, t in pairs(tx) do
        if t ~= nil then pcall(function() t:Dispose() end) end
    end
    tx = {}
end

local function resolveLang()
    local lang = "en"
    pcall(function() lang = LANG:GetLanguageId() end)
    if not SPEECH_LANGS[lang] then lang = "en" end
    return lang
end

function onStart() end

function activate()
    freeAll()
    timer = 0
    local lang = resolveLang()
    local count = math.max(1, #CHARS)
    local charIdx = math.random(1, count)
    charPos = CHARS[charIdx] or { x = 1058, y = 131 }

    tx.bg     = loadTex("Textures/Background.png")
    tx.effect = loadTex("Textures/Effect.png")
    tx.c1     = loadTex("Textures/Circle1.png")
    tx.c2     = loadTex("Textures/Circle2.png")
    tx.c3     = loadTex("Textures/Circle3.png")
    tx.logo   = loadTex("Textures/Logo.png")
    tx.speech = loadTex("Textures/Speech/" .. lang .. ".png")
    tx.chara  = loadTex("Textures/Character/" .. charIdx .. ".png")
end

function deactivate()
    freeAll()
end

function update()
    timer = timer + fps.deltaTime
end

function draw()
    if tx.bg ~= nil then tx.bg:Draw(0, 0) end
    if tx.effect ~= nil then tx.effect:Draw(0, 0) end

    local circles = { tx.c1, tx.c2, tx.c3 }
    for i = 3, 1, -1 do
        local c = circles[i]
        if c ~= nil then
            c:SetRotation((timer * (SPEEDS[i] or 0)) % 360)
            c:DrawAtAnchor(CENTER.x, CENTER.y, "center")
            c:SetRotation(0)
        end
    end

    if tx.logo ~= nil then tx.logo:DrawAtAnchor(CENTER.x, CENTER.y, "center") end
    if tx.speech ~= nil then tx.speech:DrawAtAnchor(CENTER.x, CENTER.y, "center") end
    if tx.chara ~= nil then tx.chara:Draw(charPos.x, charPos.y) end
end

function afterSongEnum() end

function onDestroy()
    freeAll()
end
