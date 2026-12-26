---@diagnostic disable: undefined-global  -- TEXTURE/fps injected by CLuaScript at runtime
-- tower up background 0 (cached night tint/opacity, wrapped scrolls, skip zero-alpha night draw)

local bgWidth = 1920
local bgHeight = 276
local bgScrollX_1 = 0
local bgScrollX_2 = 0
local bgScrollX_3 = 0
local lastNightNum = -1

local dayTx, nightTx, tx1, tx2, tx3

function clearIn(player)
end

function clearOut(player)
end

function onStart()
    dayTx   = TEXTURE:CreateTexture("day.png")
    nightTx = TEXTURE:CreateTexture("night.png")
    tx1     = TEXTURE:CreateTexture("1.png")
    tx2     = TEXTURE:CreateTexture("2.png")
    tx3     = TEXTURE:CreateTexture("3.png")
    lastNightNum = -1
end

function update(timestamp, state)
    local dt = fps.deltaTime
    bgScrollX_1 = (bgScrollX_1 + (88.65 * dt)) % bgWidth
    bgScrollX_2 = (bgScrollX_2 + (68.85 * dt)) % bgWidth
    bgScrollX_3 = (bgScrollX_3 + (65.7 * dt)) % bgWidth
end

function draw(state)
    local night = state.towerNightNum
    if night ~= lastNightNum then
        lastNightNum = night
        nightTx:SetOpacity(night)
        local colorTmp = 0.5 + (1 - night) * 0.5
        tx1:SetColor(colorTmp, colorTmp, colorTmp)
        tx2:SetColor(colorTmp, colorTmp, colorTmp)
        tx3:SetColor(colorTmp, colorTmp, colorTmp)
        tx1:SetOpacity(colorTmp)
        tx2:SetOpacity(colorTmp)
        tx3:SetOpacity(colorTmp)
    end

    dayTx:Draw(0, 0)
    if night > 0 then
        nightTx:Draw(0, 0)
    end

    tx1:DrawRect(0, 0, bgScrollX_1, 0, bgWidth, bgHeight)
    tx2:DrawRect(0, 0, bgScrollX_2, 0, bgWidth, bgHeight)
    tx3:DrawRect(0, 0, bgScrollX_3, 0, bgWidth, bgHeight)
end

function onDestroy()
    if dayTx then dayTx:Dispose(); dayTx = nil end
    if nightTx then nightTx:Dispose(); nightTx = nil end
    if tx1 then tx1:Dispose(); tx1 = nil end
    if tx2 then tx2:Dispose(); tx2 = nil end
    if tx3 then tx3:Dispose(); tx3 = nil end
end
