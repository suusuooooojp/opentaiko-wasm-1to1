---@diagnostic disable: undefined-global  -- TEXTURE/fps injected by CLuaScript at runtime
-- TaikoMatsuri lower background (Japanese summer festival Yatai stalls + festive Clear glow & sparkles)

local min, max = math.min, math.max
local INV_255 = 1 / 255

local loopWidth = 1920
local bgClearFade = 0
local lastClearFade = -1
local bgScrollX = 0
local downTx = nil
local clearTx = nil
local scrollTx = nil

function clearIn(player)
end

function clearOut(player)
end

function onStart()
    downTx = TEXTURE:CreateTextureSync("Down.png")
    clearTx = TEXTURE:CreateTextureSync("Down_Clear.png")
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
            local op = bgClearFade * INV_255
            clearTx:SetOpacity(op)
            scrollTx:SetOpacity(op * 0.9)
        end
        clearTx:Draw(0, 540)
        scrollTx:DrawRect(0, 540, bgScrollX, 0, 1920, 474)
    end
end

function onDestroy()
    if downTx ~= nil then downTx:Dispose(); downTx = nil end
    if clearTx ~= nil then clearTx:Dispose(); clearTx = nil end
    if scrollTx ~= nil then scrollTx:Dispose(); scrollTx = nil end
end
