---@diagnostic disable: undefined-global
-- Moshir Normal/Down/Clouds (ported to OpenTaiko 0.7.0.20 Lua API)

local min, max = math.min, math.max
local INV_255 = 1 / 255

local loopWidth = 1920
local bgClearFade = 0
local lastOp = -1
local bgScrollX = 0
local tx = {}
local layers = {}

function clearIn(player) end
function clearOut(player) end

function onStart()
    tx = {
        down  = TEXTURE:CreateTextureSync("Down.png"),
        clear = TEXTURE:CreateTextureSync("Down_Clear.png"),
        s1    = TEXTURE:CreateTextureSync("Down_Scroll_1.png"),
        s2    = TEXTURE:CreateTextureSync("Down_Scroll_2.png"),
        s3    = TEXTURE:CreateTextureSync("Down_Scroll_3.png"),
        s4    = TEXTURE:CreateTextureSync("Down_Scroll_4.png"),
        s5    = TEXTURE:CreateTextureSync("Down_Scroll_5.png"),
    }
    layers = { tx.s1, tx.s2, tx.s3, tx.s4, tx.s5 }
    loopWidth = tx.down.Width
    bgClearFade = 0
    lastOp = -1
    bgScrollX = 0
end

function update(timestamp, state)
    local dt = fps.deltaTime
    if state.isClear[0] then
        bgClearFade = min(bgClearFade + 2000 * dt, 255)
    else
        bgClearFade = max(bgClearFade - 2000 * dt, 0)
    end
    bgScrollX = (bgScrollX + 100 * dt) % loopWidth
end

function draw(state)
    tx.down:Draw(0, 540)
    if bgClearFade > 0 then
        local op = bgClearFade * INV_255
        if op ~= lastOp then
            lastOp = op
            tx.clear:SetOpacity(op)
            for j = 1, 5 do
                layers[j]:SetOpacity(op)
            end
        end
        tx.clear:Draw(0, 540)
        for i = 0, 2 do
            for j = 5, 1, -1 do
                layers[j]:Draw(loopWidth * i - ((bgScrollX * (6 - j)) % loopWidth), 540)
            end
        end
    end
end

function onDestroy()
    for _, t in pairs(tx) do
        if t ~= nil then t:Dispose() end
    end
    tx = {}
    layers = {}
end
