---@diagnostic disable: undefined-global
local min, max = math.min, math.max
local INV_255_92 = 0.92 / 255.0

local loopWidth = 1920
local bgClearFade = 0
local lastClearFade = -1
local bgScrollX = 0
local downTx = nil
local scrollTx = nil

function clearIn(player) end
function clearOut(player) end

function onStart()
    downTx = TEXTURE:CreateTextureSync("Down.png")
    scrollTx = TEXTURE:CreateTextureSync("Down_Scroll.png")
    bgClearFade = 0
    lastClearFade = -1
    bgScrollX = 0
end

function update(timestamp, state)
    local dt = fps.deltaTime
    if state.isClear[0] then
        bgClearFade = min(bgClearFade + (1200 * dt), 255)
    else
        bgClearFade = max(bgClearFade - (1200 * dt), 0)
    end
    bgScrollX = (bgScrollX + (95 * dt)) % loopWidth
end

function draw(state)
    downTx:Draw(0, 540)
    if bgClearFade > 0 then
        if bgClearFade ~= lastClearFade then
            lastClearFade = bgClearFade
            scrollTx:SetOpacity(bgClearFade * INV_255_92)
        end
        scrollTx:DrawRect(0, 540, bgScrollX, 0, 1920, 474)
    end
end

function onDestroy()
    if downTx ~= nil then downTx:Dispose(); downTx = nil end
    if scrollTx ~= nil then scrollTx:Dispose(); scrollTx = nil end
end
