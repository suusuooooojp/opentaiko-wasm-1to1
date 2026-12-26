---@diagnostic disable: undefined-global  -- TEXTURE/fps injected by CLuaScript at runtime
-- dan up background: winter (culled 30 off-screen cloud/snow draws per frame, single sin call)

local sin = math.sin

local bgWidth_1 = 1984
local bgWidth_4 = 962
local bgScrollX_1 = 0
local snowHeight = 276
local snowSway = 0
local snowSwayFinal_1 = 0
local snowSwayFinal_2 = 0
local snowSwayFinal_3 = 0
local snowScrollY_1 = 0
local snowScrollY_2 = 0
local snowScrollY_3 = 0

local skyboxTx, dojoTx, bushTx, cloudsTx, s1Tx, s2Tx, s3Tx

function clearIn(player)
end

function clearOut(player)
end

function onStart()
    skyboxTx = TEXTURE:CreateTextureSync("Skybox.png")
    dojoTx   = TEXTURE:CreateTextureSync("Dojo.png")
    bushTx   = TEXTURE:CreateTextureSync("Bush.png")
    cloudsTx = TEXTURE:CreateTextureSync("Clouds.png")
    s1Tx     = TEXTURE:CreateTextureSync("Snow1.png")
    s2Tx     = TEXTURE:CreateTextureSync("Snow2.png")
    s3Tx     = TEXTURE:CreateTextureSync("Snow3.png")
end

function update(timestamp, state)
    local dt = fps.deltaTime
    bgScrollX_1 = bgScrollX_1 + (59.1 * dt)
    if bgScrollX_1 > bgWidth_1 then
        bgScrollX_1 = bgScrollX_1 - bgWidth_1
    end

    snowSway = snowSway + (50 * dt)
    local sw = sin((2 * snowSway) / 150)
    snowSwayFinal_1 = 30 * sw
    snowSwayFinal_2 = 25 * sw
    snowSwayFinal_3 = 20 * sw

    snowScrollY_1 = snowScrollY_1 + (60 * dt)
    if snowScrollY_1 > snowHeight then snowScrollY_1 = snowScrollY_1 - snowHeight end
    snowScrollY_2 = snowScrollY_2 + (75 * dt)
    if snowScrollY_2 > snowHeight then snowScrollY_2 = snowScrollY_2 - snowHeight end
    snowScrollY_3 = snowScrollY_3 + (90 * dt)
    if snowScrollY_3 > snowHeight then snowScrollY_3 = snowScrollY_3 - snowHeight end
end

function draw(state)
    skyboxTx:Draw(0, 0)
    -- bgWidth_1=1984 > 1920: only 2 cloud tiles can ever intersect screen
    cloudsTx:Draw(-bgScrollX_1, 0)
    cloudsTx:Draw(bgWidth_1 - bgScrollX_1, 0)
    dojoTx:Draw(0, 0)
    bushTx:Draw(0, 0)

    -- bgWidth_4=962, x=-300+i*962: only i=0..2 cover 0..1920 (i=3,4 are >=2586 off-screen)
    -- snowHeight=276, scrollY in 0..276: only j=0,1 intersect y>=0 (j=2 is -552..-276 off-screen)
    local x1Base = -300 - snowSwayFinal_1
    local x2Base = -300 - snowSwayFinal_2
    local x3Base = -300 - snowSwayFinal_3
    for i = 0, 2 do
        local xOff = i * bgWidth_4
        local x1, x2, x3 = xOff + x1Base, xOff + x2Base, xOff + x3Base
        s1Tx:Draw(x1, snowScrollY_1)
        s1Tx:Draw(x1, snowScrollY_1 - snowHeight)
        s2Tx:Draw(x2, snowScrollY_2)
        s2Tx:Draw(x2, snowScrollY_2 - snowHeight)
        s3Tx:Draw(x3, snowScrollY_3)
        s3Tx:Draw(x3, snowScrollY_3 - snowHeight)
    end
end

function onDestroy()
    if skyboxTx then skyboxTx:Dispose(); skyboxTx = nil end
    if dojoTx then dojoTx:Dispose(); dojoTx = nil end
    if bushTx then bushTx:Dispose(); bushTx = nil end
    if cloudsTx then cloudsTx:Dispose(); cloudsTx = nil end
    if s1Tx then s1Tx:Dispose(); s1Tx = nil end
    if s2Tx then s2Tx:Dispose(); s2Tx = nil end
    if s3Tx then s3Tx:Dispose(); s3Tx = nil end
end
