---@diagnostic disable: undefined-global  -- TEXTURE/fps injected by CLuaScript at runtime
-- dan up background: summer (culled off-screen cloud/leaf draws, direct texture locals)

local sin, cos = math.sin, math.cos

local bgWidth_1 = 1984
local bgScrollX_1 = 0

local leafScrollX_1 = 0
local leafScrollX_2 = 150
local leafScrollX_3 = 300
local leafScrollY_1 = 0
local leafScrollY_2 = 200
local leafScrollY_3 = 350
local leafRot1 = 0
local leafRot2 = 0
local leafRot3 = 0
local leafSway_1 = 0
local leafSwayFinal_1 = 0
local leafSway_2 = 0
local leafSwayFinal_2 = 0
local leafSwayFinal_3 = 0

local skyboxTx, dojoTx, bushTx, cloudsTx, l1Tx, l2Tx, l3Tx

function clearIn(player)
end

function clearOut(player)
end

function onStart()
    skyboxTx = TEXTURE:CreateTextureSync("Skybox.png")
    dojoTx   = TEXTURE:CreateTextureSync("Dojo.png")
    bushTx   = TEXTURE:CreateTextureSync("Bush.png")
    cloudsTx = TEXTURE:CreateTextureSync("Clouds.png")
    l1Tx     = TEXTURE:CreateTextureSync("Leaf1.png")
    l2Tx     = TEXTURE:CreateTextureSync("Leaf2.png")
    l3Tx     = TEXTURE:CreateTextureSync("Leaf3.png")
end

function update(timestamp, state)
    local dt = fps.deltaTime
    bgScrollX_1 = bgScrollX_1 + (59.1 * dt)
    if bgScrollX_1 > bgWidth_1 then
        bgScrollX_1 = bgScrollX_1 - bgWidth_1
    end

    local dx = 75 * dt
    leafScrollX_1 = leafScrollX_1 + dx
    leafScrollX_2 = leafScrollX_2 + dx
    leafScrollX_3 = leafScrollX_3 + dx

    local dy = 100 * dt
    leafScrollY_1 = leafScrollY_1 + dy
    if leafScrollY_1 > 500 then
        leafScrollY_1 = 0
        leafScrollX_1 = 0
    end
    leafScrollY_2 = leafScrollY_2 + dy
    if leafScrollY_2 > 500 then
        leafScrollY_2 = 0
        leafScrollX_2 = 200
    end
    leafScrollY_3 = leafScrollY_3 + dy
    if leafScrollY_3 > 500 then
        leafScrollY_3 = 0
        leafScrollX_3 = -150
    end

    leafSway_1 = leafSway_1 + (50 * dt)
    leafSwayFinal_1 = 70 * cos((5 * leafSway_1) / 150) * sin((2 * leafSway_1) / 150)
    leafSway_2 = leafSway_2 + (70 * dt)
    leafSwayFinal_2 = 60 * cos((5 * leafSway_2) / 120) * sin((2 * leafSway_2) / 120)
    -- leafSway_2 on purpose (preserves exact original motion)
    leafSwayFinal_3 = 40 * cos((5 * leafSway_2) / 130) * sin((2 * leafSway_2) / 130)

    leafRot1 = (leafRot1 + (28 * dt)) % 360
    leafRot2 = (leafRot2 + (40 * dt)) % 360
    leafRot3 = (leafRot3 + (50 * dt)) % 360
end

function draw(state)
    skyboxTx:Draw(0, 0)
    cloudsTx:Draw(-bgScrollX_1, 0)
    cloudsTx:Draw(bgWidth_1 - bgScrollX_1, 0)
    dojoTx:Draw(0, 0)
    bushTx:Draw(0, 0)

    local xBase1 = leafSwayFinal_1 - leafScrollX_1
    local xBase2 = leafSwayFinal_2 - leafScrollX_2
    local xBase3 = leafSwayFinal_3 - leafScrollX_3
    local yBase1 = -70 + leafScrollY_1
    local yBase2 = -70 + leafScrollY_2
    local yBase3 = -70 + leafScrollY_3

    for i = 0, 4 do
        local odd = i % 2
        local rotOff = i * 60
        local x1 = (i * 600) + xBase1
        if x1 > -300 and x1 < 2000 then
            l1Tx:SetRotation(leafRot1 + rotOff)
            l1Tx:Draw(x1, yBase1 - 75 * odd)
        end
        local x2 = (i * 500) + xBase2
        if x2 > -300 and x2 < 2000 then
            l2Tx:SetRotation(leafRot2 + rotOff)
            l2Tx:Draw(x2, yBase2 - 60 * odd)
        end
        local x3 = (i * 700) + xBase3
        if x3 > -300 and x3 < 2000 then
            l3Tx:SetRotation(leafRot3 + rotOff)
            l3Tx:Draw(x3, yBase3 - 50 * odd)
        end
    end
end

function onDestroy()
    if skyboxTx then skyboxTx:Dispose(); skyboxTx = nil end
    if dojoTx then dojoTx:Dispose(); dojoTx = nil end
    if bushTx then bushTx:Dispose(); bushTx = nil end
    if cloudsTx then cloudsTx:Dispose(); cloudsTx = nil end
    if l1Tx then l1Tx:Dispose(); l1Tx = nil end
    if l2Tx then l2Tx:Dispose(); l2Tx = nil end
    if l3Tx then l3Tx:Dispose(); l3Tx = nil end
end
