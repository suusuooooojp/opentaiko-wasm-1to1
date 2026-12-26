---@diagnostic disable: undefined-global  -- TEXTURE/fps injected by CLuaScript at runtime
-- TaikoClassic upper background (Japanese lattice + stars + opposite-phase bobbing clouds)

local min, max, sin, pi = math.min, math.max, math.sin, math.pi
local INV_255 = 1 / 255

local bgLoopWidth = 320
local fgLoopWidth = 960
local padY = 32

local bgScrollX = 0
local fgScrollX = 0
local bobTimer = 0
local bobClouds = 0

local clearOpacity = { 0, 0 }
local tx = {}
local variants = {}

function clearIn(player)
end

function clearOut(player)
end

local function makeVariant(name)
    local bg = TEXTURE:CreateTextureSync("BG_" .. name .. ".png")
    local st = TEXTURE:CreateTextureSync("Star_" .. name .. ".png")
    local c1 = TEXTURE:CreateTextureSync("Cloud1_" .. name .. ".png")
    local c2 = TEXTURE:CreateTextureSync("Cloud2_" .. name .. ".png")
    tx[#tx + 1] = bg
    tx[#tx + 1] = st
    tx[#tx + 1] = c1
    tx[#tx + 1] = c2
    return { bg = bg, st = st, c1 = c1, c2 = c2, lastOp = -1 }
end

function onStart()
    tx = {}
    variants.Red   = makeVariant("Red")
    variants.Blue  = makeVariant("Blue")
    variants.Clear = makeVariant("Clear")

    bgLoopWidth = variants.Red.bg.Width
    fgLoopWidth = variants.Red.st.Width

    bgScrollX = 0
    fgScrollX = 0
    bobTimer = 0
    bobClouds = 0
end

function update(timestamp, state)
    local dt = fps.deltaTime
    bgScrollX = (bgScrollX + (dt * 40)) % bgLoopWidth
    fgScrollX = (fgScrollX + (dt * 68)) % fgLoopWidth
    bobTimer = (bobTimer + dt) % 2.0
    bobClouds = sin(bobTimer * pi) * 14

    local fadeStep = 2000 * dt
    if state.isClear[0] then
        clearOpacity[1] = min(clearOpacity[1] + fadeStep, 255)
    else
        clearOpacity[1] = max(clearOpacity[1] - fadeStep, 0)
    end

    if state.playerCount == 2 then
        if state.isClear[1] then
            clearOpacity[2] = min(clearOpacity[2] + fadeStep, 255)
        else
            clearOpacity[2] = max(clearOpacity[2] - fadeStep, 0)
        end
    end
end

local function drawVariant(v, yPos, h, opacity)
    if opacity ~= nil and v.lastOp ~= opacity then
        v.lastOp = opacity
        v.bg:SetOpacity(opacity)
        v.st:SetOpacity(opacity)
        v.c1:SetOpacity(opacity)
        v.c2:SetOpacity(opacity)
    end

    local cloudY = padY - bobClouds
    v.bg:DrawRect(0, yPos, bgScrollX, 0, 1920, h)
    v.st:DrawRect(0, yPos, fgScrollX, padY, 1920, h)
    v.c1:DrawRect(0, yPos, fgScrollX, cloudY, 1920, h)
    v.c2:DrawRect(0, yPos, fgScrollX, cloudY, 1920, h)
end

function draw(state)
    local pc = state.playerCount
    if pc == 1 then
        local c1 = clearOpacity[1]
        if c1 < 255 then
            drawVariant(state.p1IsBlue and variants.Blue or variants.Red, 0, 288, 1.0)
        end
        if c1 > 0 then
            drawVariant(variants.Clear, 0, 288, c1 * INV_255)
        end
    elseif pc == 2 then
        local c1, c2 = clearOpacity[1], clearOpacity[2]
        if c1 < 255 then
            drawVariant(variants.Red, 0, 288, 1.0)
        end
        if c1 > 0 then
            drawVariant(variants.Clear, 0, 288, c1 * INV_255)
        end
        if c2 < 255 then
            drawVariant(variants.Blue, 804, 288, 1.0)
        end
        if c2 > 0 then
            drawVariant(variants.Clear, 804, 288, c2 * INV_255)
        end
    elseif pc == 3 then
        drawVariant(variants.Clear, 804, 288, 1.0)
    elseif pc == 4 then
        local vc = variants.Clear
        if vc.lastOp ~= 1.0 then
            vc.lastOp = 1.0
            vc.bg:SetOpacity(1.0)
            vc.st:SetOpacity(1.0)
            vc.c1:SetOpacity(1.0)
            vc.c2:SetOpacity(1.0)
        end
        vc.bg:DrawRect(0, 0, bgScrollX, 0, 1920, 1080)
    end
end

function onDestroy()
    for i = 1, #tx do
        if tx[i] ~= nil then tx[i]:Dispose() end
    end
    tx = {}
    variants = {}
end
