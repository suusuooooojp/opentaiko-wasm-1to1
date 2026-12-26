---@diagnostic disable: undefined-global  -- CONFIG/TEXTURE injected by CLuaScript at runtime

-- modicons ROActivity: 8 mod icons for a player (Textures/Mods/)
-- modicons:Draw(x, y, player, layout): "menu" single row (default), "game" 2x4 grid
-- Optimized: zero per-frame table/closure/string allocations & cached icon dimensions

local Config = require("Core.Config")
local Layout = Config.load("Config/layout.json")

local strFormat = string.format

local _isActive = false

-- loaded in onStart(), disposed in onDestroy()
local tx = {}
local txDim = {}      -- LuaTexture -> { halfW, valY, maxW }
local valueFont       -- scroll / song speed value font
local colWhite

-- ==== Layouts ====
local OFFSET_X_MENU = Layout.menu.offset_x
local OFFSET_Y_MENU = Layout.menu.offset_y
local OFFSET_X_GAME = Layout.game.offset_x
local OFFSET_Y_GAME = Layout.game.offset_y

-- ==== Speed values ====
local SCROLL_SPEED_NORMAL = CONFIG.SCROLLSPEED.Normal
local SONG_SPEED_NORMAL = CONFIG.SONGSPEED.Normal
local VALUE_FONT_SIZE = Layout.value.font_size
local HALF_VALUE_FONT = VALUE_FONT_SIZE * 0.5
local INV_255 = 1 / 255

-- Pre-built static mod lookup maps (zero per-frame table/string allocations)
local SPECIAL_ICONS = { [2] = "Flawless", [3] = "Timed", [4] = "TimedHard" }
local FUN_KEYS = { [1] = "Fun_1", [2] = "Fun_2", [3] = "Fun_3" }
local TIMING_KEYS = { [0] = "Timing_0", [1] = "Timing_1", [2] = "Timing_2", [3] = "Timing_3", [4] = "Timing_4" }

local STEALTH_MAP = nil
local RANDOM_MAP  = nil
local JUST_MAP    = nil
local TIMING_NORMAL = nil

local FLAG_STEALTH = nil
local FLAG_RANDOM  = nil
local FLAG_FUN     = nil
local FLAG_JUST    = nil
local FLAG_SPECIAL = nil

local scrollStrCache = {}
local songStrCache   = {}

local function ensureConfigMaps()
    if STEALTH_MAP ~= nil then return end
    local STEALTH = CONFIG.STEALTH
    STEALTH_MAP = {
        [STEALTH.Doron]   = "Doron",
        [STEALTH.Stealth] = "Stealth",
    }
    if STEALTH.Hidden     then STEALTH_MAP[STEALTH.Hidden]     = "Hidden" end
    if STEALTH.Flashlight then STEALTH_MAP[STEALTH.Flashlight] = "Flashlight" end

    local RANDOM = CONFIG.RANDOM
    RANDOM_MAP = {
        [RANDOM.Random]       = "Random",
        [RANDOM.Mirror]       = "Mirror",
        [RANDOM.SuperRandom]  = "Super",
        [RANDOM.MirrorRandom] = "Hyper",
    }

    local JUST = CONFIG.JUSTICE
    JUST_MAP = {
        [JUST.Just] = "Just",
        [JUST.Safe] = "Safe",
    }

    TIMING_NORMAL = CONFIG.TIMINGZONE.Normal
end

local function ensureFlagMaps()
    if FLAG_STEALTH ~= nil then return end
    local MOD = REPLAY.MODFLAG
    FLAG_STEALTH = {
        { MOD.Invisible, "Doron" },
        { MOD.PerfectMemory, "Stealth" },
        { MOD.Hidden or -1, "Hidden" },
        { MOD.Flashlight or -1, "Flashlight" },
    }
    FLAG_RANDOM = {
        { MOD.Mirror | MOD.Random, "Hyper" },
        { MOD.SuperRandom, "Super" },
        { MOD.Random, "Random" },
        { MOD.Mirror, "Mirror" },
    }
    FLAG_FUN = {
        { MOD.Avalanche, "Fun_1" },
        { MOD.Minesweeper, "Fun_2" },
        { MOD.DynamicBeat, "Fun_3" },
    }
    FLAG_JUST = {
        { MOD.Just, "Just" },
        { MOD.Safe, "Safe" },
    }
    FLAG_SPECIAL = {
        { MOD.Flawless or -1, "Flawless" },
        { MOD.TimedHard or -1, "TimedHard" },
        { MOD.Timed or -1, "Timed" },
    }
    if TIMING_NORMAL == nil then TIMING_NORMAL = CONFIG.TIMINGZONE.Normal end
end

-- ==== Helpers ====

local function drawIcon(icon, x, y, alpha)
    if icon == nil then return end
    if alpha ~= nil then icon:SetOpacity(alpha * INV_255) end
    icon:Draw(x, y)
    if alpha ~= nil then icon:SetOpacity(1) end
end

local function getHsIconForSpeed(speed)
    if speed == SCROLL_SPEED_NORMAL then return tx["None"] end
    return tx["HS"]
end

local function scrollValueText(speed)
    if speed == SCROLL_SPEED_NORMAL then return nil end
    local s = scrollStrCache[speed]
    if s == nil then
        s = strFormat("%.1f", CONFIG.SCROLLSPEED:ToActual(speed))
        scrollStrCache[speed] = s
    end
    return s
end

local function songValueText(song)
    if song == SONG_SPEED_NORMAL then return nil end
    local s = songStrCache[song]
    if s == nil then
        s = strFormat("%.2f", CONFIG.SONGSPEED:ToActual(song))
        songStrCache[song] = s
    end
    return s
end

local function drawValue(str, icon, x, y, alpha)
    if str == nil or icon == nil or valueFont == nil then return end
    local d = txDim[icon]
    if d == nil then
        local w, h = icon.Width, icon.Height
        d = { w * 0.5, h - HALF_VALUE_FONT, w + 50 }
        txDim[icon] = d
    end
    valueFont:Draw(str, x + d[1], y + d[2], colWhite, nil,
        (alpha or 255) * INV_255, 1, d[3], "center")
end

local function matchFlag(mods, list, fallbackKey)
    for i = 1, #list do
        local entry = list[i]
        local bits = entry[1]
        if (mods & bits) == bits then return entry[2] end
    end
    return fallbackKey
end

-- ==== Lifecycle ====

function activate()   _isActive = true  end
function deactivate() _isActive = false end

function draw(x, y, player, layout, alpha)
    if not _isActive then return end
    ensureConfigMaps()

    local ox = (layout == "game") and OFFSET_X_GAME or OFFSET_X_MENU
    local oy = (layout == "game") and OFFSET_Y_GAME or OFFSET_Y_MENU
    local noneTx = tx["None"]

    -- slot 1: scroll speed
    local scroll = CONFIG:GetScrollSpeed(player)
    local hsIcon = getHsIconForSpeed(scroll)
    drawIcon(hsIcon, x + ox[1], y + oy[1], alpha)
    drawValue(scrollValueText(scroll), hsIcon, x + ox[1], y + oy[1], alpha)

    -- slot 2: Doron / Stealth / Hidden / Flashlight
    local stealthKey = STEALTH_MAP[CONFIG:GetStealthMod(player)]
    drawIcon(stealthKey and tx[stealthKey] or noneTx, x + ox[2], y + oy[2], alpha)

    -- slot 3: Random / Mirror / Super / Hyper
    local randomKey = RANDOM_MAP[CONFIG:GetRandomMod(player)]
    drawIcon(randomKey and tx[randomKey] or noneTx, x + ox[3], y + oy[3], alpha)

    -- slot 4: Fun Mod
    local fun = CONFIG:GetFunMod(player)
    if fun > 0 then
        local fk = FUN_KEYS[fun]
        drawIcon(fk and tx[fk] or tx["Fun_" .. fun], x + ox[4], y + oy[4], alpha)
    else
        drawIcon(noneTx, x + ox[4], y + oy[4], alpha)
    end

    -- slot 5: Just / Safe
    local justKey = JUST_MAP[CONFIG:GetJusticeMod(player)]
    drawIcon(justKey and tx[justKey] or noneTx, x + ox[5], y + oy[5], alpha)

    -- slot 6: timing zone (2 = Normal: no icon)
    local timing = CONFIG:GetTimingZone(player)
    if timing - 2 ~= TIMING_NORMAL then
        local tk = TIMING_KEYS[timing]
        drawIcon(tk and tx[tk] or tx["Timing_" .. timing], x + ox[6], y + oy[6], alpha)
    else
        drawIcon(noneTx, x + ox[6], y + oy[6], alpha)
    end

    -- slot 7: song speed (20 = x1: no icon)
    local songSpeed = CONFIG.SongSpeed
    local ssIcon = (songSpeed > SONG_SPEED_NORMAL) and tx["SongSpeed_1"]
        or (songSpeed < SONG_SPEED_NORMAL) and tx["SongSpeed_0"]
        or noneTx
    drawIcon(ssIcon, x + ox[7], y + oy[7], alpha)
    drawValue(songValueText(songSpeed), ssIcon, x + ox[7], y + oy[7], alpha)

    -- slot 8: special mod, else Auto (auto-play or replay); the AI battle's AI shows none
    local special = SPECIAL_ICONS[CONFIG:GetSpecialMod(player)]
    if CONFIG.IsAIBattleMode and player == 1 then special = nil end
    if special ~= nil then                   drawIcon(tx[special], x + ox[8], y + oy[8], alpha)
    elseif CONFIG:GetAutoStatus(player) then drawIcon(tx["Auto"],  x + ox[8], y + oy[8], alpha)
    else                                     drawIcon(noneTx,      x + ox[8], y + oy[8], alpha)
    end
end

function drawFlags(x, y, mods, scroll, song, timing, layout, alpha)
    if not _isActive then return end
    ensureFlagMaps()
    mods = mods or 0

    local ox = (layout == "game") and OFFSET_X_GAME or OFFSET_X_MENU
    local oy = (layout == "game") and OFFSET_Y_GAME or OFFSET_Y_MENU
    local noneTx = tx["None"]

    -- slot 1: scroll speed
    local sc = scroll or SCROLL_SPEED_NORMAL
    local hsIcon = getHsIconForSpeed(sc)
    drawIcon(hsIcon, x + ox[1], y + oy[1], alpha)
    drawValue(scrollValueText(sc), hsIcon, x + ox[1], y + oy[1], alpha)

    -- slot 2: Doron / Stealth / Hidden / Flashlight
    drawIcon(tx[matchFlag(mods, FLAG_STEALTH, "None")], x + ox[2], y + oy[2], alpha)

    -- slot 3: Random / Mirror / Super / Hyper
    drawIcon(tx[matchFlag(mods, FLAG_RANDOM, "None")], x + ox[3], y + oy[3], alpha)

    -- slot 4: Fun Mod
    drawIcon(tx[matchFlag(mods, FLAG_FUN, "None")], x + ox[4], y + oy[4], alpha)

    -- slot 5: Just / Safe
    drawIcon(tx[matchFlag(mods, FLAG_JUST, "None")], x + ox[5], y + oy[5], alpha)

    -- slot 6: timing zone (2 = Normal: no icon)
    if timing ~= nil and timing - 2 ~= TIMING_NORMAL then
        local tk = TIMING_KEYS[timing]
        drawIcon(tk and tx[tk] or tx["Timing_" .. timing], x + ox[6], y + oy[6], alpha)
    else
        drawIcon(noneTx, x + ox[6], y + oy[6], alpha)
    end

    -- slot 7: song speed (20 = x1: no icon)
    local sp = song or SONG_SPEED_NORMAL
    local ssIcon = (sp > SONG_SPEED_NORMAL) and tx["SongSpeed_1"]
        or (sp < SONG_SPEED_NORMAL) and tx["SongSpeed_0"]
        or noneTx
    drawIcon(ssIcon, x + ox[7], y + oy[7], alpha)
    drawValue(songValueText(sp), ssIcon, x + ox[7], y + oy[7], alpha)

    -- slot 8: Flawless / Timed / Timed (Hard)
    local spKey = matchFlag(mods, FLAG_SPECIAL, nil)
    if spKey ~= nil then
        drawIcon(tx[spKey], x + ox[8], y + oy[8], alpha)
    end
end

function update(...) end

local GFX_MODS = "../../../Graphics/5_Game/21_ModIcons/"

function onStart()
    tx["None"]       = TEXTURE:CreateTexture(GFX_MODS .. "None.png")
    tx["Auto"]       = TEXTURE:CreateTexture(GFX_MODS .. "Auto.png")
    tx["Flawless"]   = TEXTURE:CreateTexture("Textures/Mods/Flawless.png")
    tx["Timed"]      = TEXTURE:CreateTexture("Textures/Mods/Timed.png")
    tx["TimedHard"]  = TEXTURE:CreateTexture("Textures/Mods/TimedHard.png")
    tx["Doron"]      = TEXTURE:CreateTexture(GFX_MODS .. "Doron.png")
    tx["Stealth"]    = TEXTURE:CreateTexture(GFX_MODS .. "Stealth.png")
    tx["Hidden"]     = TEXTURE:CreateTexture(GFX_MODS .. "Hidden.png")
    tx["Flashlight"] = TEXTURE:CreateTexture(GFX_MODS .. "Flashlight.png")
    tx["Just"]       = TEXTURE:CreateTexture(GFX_MODS .. "Just.png")
    tx["Safe"]       = TEXTURE:CreateTexture(GFX_MODS .. "Safe.png")
    tx["Mirror"]     = TEXTURE:CreateTexture(GFX_MODS .. "Mirror.png")
    tx["Random"]     = TEXTURE:CreateTexture(GFX_MODS .. "Random.png")
    tx["Super"]      = TEXTURE:CreateTexture(GFX_MODS .. "Super.png")
    tx["Hyper"]      = TEXTURE:CreateTexture(GFX_MODS .. "Hyper.png")
    tx["SongSpeed_0"] = TEXTURE:CreateTexture(GFX_MODS .. "SongSpeed/0.png")
    tx["SongSpeed_1"] = TEXTURE:CreateTexture(GFX_MODS .. "SongSpeed/1.png")
    tx["HS"]         = TEXTURE:CreateTexture("Textures/Mods/HS.png")

    valueFont = TEXT:CreateGlyphCached(VALUE_FONT_SIZE)
    colWhite  = Config.color(Layout.value.color)

    tx["Fun_1"] = TEXTURE:CreateTexture(GFX_MODS .. "Fun/1.png")
    tx["Fun_2"] = TEXTURE:CreateTexture(GFX_MODS .. "Fun/2.png")
    tx["Fun_3"] = TEXTURE:CreateTexture(GFX_MODS .. "Fun/4.png")
    for i = 0, 4 do
        tx["Timing_" .. i] = TEXTURE:CreateTexture(GFX_MODS .. "Timing/" .. i .. ".png")
    end
    txDim = {}
end

function onDestroy()
    for _, t in pairs(tx) do
        if t ~= nil then t:Dispose() end
    end
    tx = {}
    txDim = {}
    if valueFont ~= nil then valueFont:Dispose(); valueFont = nil end
end
