---@diagnostic disable: undefined-global
-- Moshir Normal/Down/Dashy (ported to OpenTaiko 0.7.0.20 Lua API)

local min, max = math.min, math.max
local INV_255 = 1 / 255

local effectLoopHeight = 544
local bgClearFade = 0
local lastOp = -1
local effectBGScrollY = 0
local effectFGScrollY = 0
local tx = {}

function clearIn(player) end
function clearOut(player) end

function onStart()
    tx = {
        down  = TEXTURE:CreateTextureSync("Down.png"),
        clear = TEXTURE:CreateTextureSync("Down_Clear.png"),
        ebg   = TEXTURE:CreateTextureSync("EffectBG.png"),
        efg   = TEXTURE:CreateTextureSync("EffectFG.png"),
    }
    effectLoopHeight = tx.ebg.Height
    bgClearFade = 0
    lastOp = -1
    effectBGScrollY = 0
    effectFGScrollY = 0
end

function update(timestamp, state)
    local dt = fps.deltaTime
    if state.isClear[0] then
        bgClearFade = min(bgClearFade + 2000 * dt, 255)
    else
        bgClearFade = max(bgClearFade - 2000 * dt, 0)
    end
    effectBGScrollY = (effectBGScrollY - 60 * dt) % effectLoopHeight
    effectFGScrollY = (effectFGScrollY - 100 * dt) % effectLoopHeight
end

function draw(state)
    tx.down:Draw(0, 540)
    if bgClearFade > 0 then
        local op = bgClearFade * INV_255
        if op ~= lastOp then
            lastOp = op
            tx.ebg:SetOpacity(op)
            tx.clear:SetOpacity(op)
            tx.efg:SetOpacity(op)
        end
        tx.ebg:DrawRect(0, 540, 0, effectBGScrollY, 1920, effectLoopHeight)
        tx.clear:Draw(0, 540)
        tx.efg:DrawRect(0, 540, 0, effectFGScrollY, 1920, effectLoopHeight)
    end
end

function onDestroy()
    for _, t in pairs(tx) do
        if t ~= nil then t:Dispose() end
    end
    tx = {}
end
