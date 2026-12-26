---@diagnostic disable: undefined-global  -- TEXTURE/fps injected by CLuaScript at runtime
-- AI up background 0 (precomputed positions & O(1) texture arrays, zero per-frame trig/concat)

local floor, abs, sin, cos, pi = math.floor, math.abs, math.sin, math.cos, math.pi

local inAnimeCounter = -20
local animeCounter = 0
local nowAnimeFrame = 0
local maxAnimeFrame = 5

local baseTx = nil
local frameTx = nil
local down1Tx = nil
local down2Tx = nil
local up1Tx = {}
local up2Tx = {}
local animTx = {}

-- Precompute static tile coordinates & reveal thresholds once at load
local tilePos = {}
local tileReveal = {}
local tileUpX = {}
local tileDownX = {}
for i = 0, 18 do
    local pos = i - 9
    local angle = (pos / 9.0) * pi
    local offset1 = -(sin(angle) * 6)
    local offset2 = 0
    if pos > 0 then
        offset2 = cos(angle) * 5
    elseif pos < 0 then
        offset2 = -(cos(angle) * 5)
    end
    tilePos[i] = pos
    tileReveal[i] = 9 - abs(pos)
    tileUpX[i] = 756 + (91 * pos) + offset1 + offset2
    tileDownX[i] = -32 + (106.5 * i)
end

function clearIn(player)
end

function clearOut(player)
end

function onStart()
    baseTx  = TEXTURE:CreateTextureSync("Base.png")
    frameTx = TEXTURE:CreateTextureSync("Frame.png")
    down1Tx = TEXTURE:CreateTextureSync("Down_1P/Default.png")
    down2Tx = TEXTURE:CreateTextureSync("Down_2P/Default.png")
    for i = 0, 18 do
        up1Tx[i] = TEXTURE:CreateTextureSync("Up_1P/" .. i .. ".png")
        up2Tx[i] = TEXTURE:CreateTextureSync("Up_2P/" .. i .. ".png")
    end
    for i = 0, maxAnimeFrame do
        animTx[i] = TEXTURE:CreateTextureSync("Animation/" .. i .. ".png")
    end
end

function update(timestamp, state)
    local dt = fps.deltaTime
    if inAnimeCounter < 10 then
        inAnimeCounter = inAnimeCounter + (20 * dt)
    end

    animeCounter = animeCounter + (10 * dt)
    nowAnimeFrame = floor(animeCounter + 0.5)
    if nowAnimeFrame > maxAnimeFrame then
        animeCounter = 0
        nowAnimeFrame = 0
    end
end

function draw(state)
    baseTx:Draw(0, 0)

    local battleState = state.battleState
    local cnt = inAnimeCounter
    for i = 0, 18 do
        if tileReveal[i] <= cnt then
            if tilePos[i] <= battleState then
                up1Tx[i]:Draw(tileUpX[i], 57)
                down1Tx:Draw(tileDownX[i], 804)
            else
                up2Tx[i]:Draw(tileUpX[i], 57)
                down2Tx:Draw(tileDownX[i], 804)
            end
        end
    end

    frameTx:Draw(0, 0)
    animTx[nowAnimeFrame]:Draw(0, 0)
end

function onDestroy()
    if baseTx ~= nil then baseTx:Dispose(); baseTx = nil end
    if frameTx ~= nil then frameTx:Dispose(); frameTx = nil end
    if down1Tx ~= nil then down1Tx:Dispose(); down1Tx = nil end
    if down2Tx ~= nil then down2Tx:Dispose(); down2Tx = nil end
    for i = 0, 18 do
        if up1Tx[i] ~= nil then up1Tx[i]:Dispose() end
        if up2Tx[i] ~= nil then up2Tx[i]:Dispose() end
    end
    for i = 0, maxAnimeFrame do
        if animTx[i] ~= nil then animTx[i]:Dispose() end
    end
    up1Tx, up2Tx, animTx = {}, {}, {}
end
