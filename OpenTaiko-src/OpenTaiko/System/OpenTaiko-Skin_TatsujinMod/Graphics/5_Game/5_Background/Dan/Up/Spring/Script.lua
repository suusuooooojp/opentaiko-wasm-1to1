---@diagnostic disable: undefined-global  -- TEXTURE/fps injected by CLuaScript at runtime
-- dan up background: spring (culled off-screen cloud/flower draws, direct texture locals)

local sin, cos = math.sin, math.cos

local bgWidth_1 = 1984
local bgScrollX_1 = 0

local flowerScrollX_1 = 0
local flowerScrollX_2 = 150
local flowerScrollX_3 = 300
local flowerScrollY_1 = 0
local flowerScrollY_2 = 200
local flowerScrollY_3 = 350
local flowerRot1 = 0
local flowerRot2 = 0
local flowerRot3 = 0
local flowerSway_1 = 0
local flowerSwayFinal_1 = 0
local flowerSway_2 = 0
local flowerSwayFinal_2 = 0
local flowerSwayFinal_3 = 0

local skyboxTx, dojoTx, bushTx, cloudsTx, f1Tx, f2Tx, f3Tx

function clearIn(player)
end

function clearOut(player)
end

function onStart()
    skyboxTx = TEXTURE:CreateTextureSync("Skybox.png")
    dojoTx   = TEXTURE:CreateTextureSync("Dojo.png")
    bushTx   = TEXTURE:CreateTextureSync("Bush.png")
    cloudsTx = TEXTURE:CreateTextureSync("Clouds.png")
    f1Tx     = TEXTURE:CreateTextureSync("Flower1.png")
    f2Tx     = TEXTURE:CreateTextureSync("Flower2.png")
    f3Tx     = TEXTURE:CreateTextureSync("Flower3.png")
end

function update(timestamp, state)
    local dt = fps.deltaTime
    bgScrollX_1 = bgScrollX_1 + (59.1 * dt)
    if bgScrollX_1 > bgWidth_1 then
        bgScrollX_1 = bgScrollX_1 - bgWidth_1
    end

    local dx = 75 * dt
    flowerScrollX_1 = flowerScrollX_1 + dx
    flowerScrollX_2 = flowerScrollX_2 + dx
    flowerScrollX_3 = flowerScrollX_3 + dx

    local dy = 100 * dt
    flowerScrollY_1 = flowerScrollY_1 + dy
    if flowerScrollY_1 > 500 then
        flowerScrollY_1 = 0
        flowerScrollX_1 = 0
    end
    flowerScrollY_2 = flowerScrollY_2 + dy
    if flowerScrollY_2 > 500 then
        flowerScrollY_2 = 0
        flowerScrollX_2 = 200
    end
    flowerScrollY_3 = flowerScrollY_3 + dy
    if flowerScrollY_3 > 500 then
        flowerScrollY_3 = 0
        flowerScrollX_3 = -150
    end

    flowerSway_1 = flowerSway_1 + (50 * dt)
    flowerSwayFinal_1 = 70 * cos((5 * flowerSway_1) / 150) * sin((2 * flowerSway_1) / 150)
    flowerSway_2 = flowerSway_2 + (70 * dt)
    flowerSwayFinal_2 = 60 * cos((5 * flowerSway_2) / 120) * sin((2 * flowerSway_2) / 120)
    -- flowerSway_2 on purpose (preserves exact original motion)
    flowerSwayFinal_3 = 40 * cos((5 * flowerSway_2) / 130) * sin((2 * flowerSway_2) / 130)

    flowerRot1 = (flowerRot1 + (28 * dt)) % 360
    flowerRot2 = (flowerRot2 + (40 * dt)) % 360
    flowerRot3 = (flowerRot3 + (50 * dt)) % 360
end

function draw(state)
    skyboxTx:Draw(0, 0)
    -- bgWidth_1=1984 > 1920: only 2 tiles (i=0,1) can ever intersect screen width 0..1920
    cloudsTx:Draw(-bgScrollX_1, 0)
    cloudsTx:Draw(bgWidth_1 - bgScrollX_1, 0)
    dojoTx:Draw(0, 0)
    bushTx:Draw(0, 0)

    local xBase1 = flowerSwayFinal_1 - flowerScrollX_1
    local xBase2 = flowerSwayFinal_2 - flowerScrollX_2
    local xBase3 = flowerSwayFinal_3 - flowerScrollX_3
    local yBase1 = -70 + flowerScrollY_1
    local yBase2 = -70 + flowerScrollY_2
    local yBase3 = -70 + flowerScrollY_3

    for i = 0, 4 do
        local odd = i % 2
        local rotOff = i * 60
        local x1 = (i * 600) + xBase1
        if x1 > -300 and x1 < 2000 then
            f1Tx:SetRotation(flowerRot1 + rotOff)
            f1Tx:Draw(x1, yBase1 - 75 * odd)
        end
        local x2 = (i * 500) + xBase2
        if x2 > -300 and x2 < 2000 then
            f2Tx:SetRotation(flowerRot2 + rotOff)
            f2Tx:Draw(x2, yBase2 - 60 * odd)
        end
        local x3 = (i * 700) + xBase3
        if x3 > -300 and x3 < 2000 then
            f3Tx:SetRotation(flowerRot3 + rotOff)
            f3Tx:Draw(x3, yBase3 - 50 * odd)
        end
    end
end

function onDestroy()
    if skyboxTx then skyboxTx:Dispose(); skyboxTx = nil end
    if dojoTx then dojoTx:Dispose(); dojoTx = nil end
    if bushTx then bushTx:Dispose(); bushTx = nil end
    if cloudsTx then cloudsTx:Dispose(); cloudsTx = nil end
    if f1Tx then f1Tx:Dispose(); f1Tx = nil end
    if f2Tx then f2Tx:Dispose(); f2Tx = nil end
    if f3Tx then f3Tx:Dispose(); f3Tx = nil end
end
