---@diagnostic disable: undefined-global
-- Moshir Normal/Down/Dango (ported to OpenTaiko 0.7.0.20 Lua API)

local min, max, sin, pi = math.min, math.max, math.sin, math.pi
local INV_255 = 1 / 255

local loopWidth = 1920
local bgClearFade = 0
local lastOp = -1
local bgScrollX = 0
local bgClearAnime = 1
local tx = {}

function clearIn(player)
    bgClearAnime = 0
end

function clearOut(player) end

function onStart()
    tx = {
        down   = TEXTURE:CreateTextureSync("Down.png"),
        clear  = TEXTURE:CreateTextureSync("Down_Clear.png"),
        scroll = TEXTURE:CreateTextureSync("Down_Scroll.png"),
    }
    loopWidth = tx.down.Width
    bgClearFade = 0
    lastOp = -1
    bgScrollX = 0
    bgClearAnime = 1
end

function update(timestamp, state)
    local dt = fps.deltaTime
    if state.isClear[0] then
        bgClearFade = min(bgClearFade + 2000 * dt, 255)
    else
        bgClearFade = max(bgClearFade - 2000 * dt, 0)
    end
    bgScrollX = (bgScrollX + 250 * dt) % loopWidth
    bgClearAnime = min(bgClearAnime + 2 * dt, 1)
end

function draw(state)
    tx.down:Draw(0, 540)
    if bgClearFade > 0 then
        local op = bgClearFade * INV_255
        if op ~= lastOp then
            lastOp = op
            tx.clear:SetOpacity(op)
            tx.scroll:SetOpacity(op)
        end
        tx.clear:Draw(0, 540)

        local moveY = (474 - bgClearAnime * 474) - sin(bgClearAnime * pi) * 250
        for i = 0, 2 do
            tx.scroll:Draw(loopWidth * i - bgScrollX, 540 + moveY)
        end
    end
end

function onDestroy()
    for _, t in pairs(tx) do
        if t ~= nil then t:Dispose() end
    end
    tx = {}
end
