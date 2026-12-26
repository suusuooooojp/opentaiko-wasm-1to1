---@diagnostic disable: undefined-global
local min, max = math.min, math.max
local INV_255 = 1 / 255

local bgScrollX = 0
local clrScrollX = 0
local bgLoopW = 2960
local clrLoopW = 1920
local clearFade = { 0, 0 }
local lastClearOp = -1
local upTx = nil
local clrTx = nil

function clearIn(player) end
function clearOut(player) end

function onStart()
    upTx = TEXTURE:CreateTextureSync("Up.png")
    clrTx = TEXTURE:CreateTextureSync("Up_Clear.png")
    upTx:SetOpacity(1.0)
    bgLoopW = upTx.Width
    clrLoopW = clrTx.Width
    bgScrollX = 0
    clrScrollX = 0
    clearFade = { 0, 0 }
    lastClearOp = -1
end

function update(timestamp, state)
    local dt = fps.deltaTime
    local step = dt * 55
    bgScrollX = (bgScrollX + step) % bgLoopW
    clrScrollX = (clrScrollX + step) % clrLoopW
    for player = 0, min(state.playerCount, 2) - 1 do
        local idx = player + 1
        if state.isClear[player] then
            clearFade[idx] = min(clearFade[idx] + (1500 * dt), 255)
        else
            clearFade[idx] = max(clearFade[idx] - (1500 * dt), 0)
        end
    end
end

function draw(state)
    local count = min(state.playerCount, 2)
    for player = 0, count - 1 do
        local y = (player == 1) and 804 or 0
        upTx:DrawRect(0, y, bgScrollX, 0, 1920, 288)
        local fade = clearFade[player + 1]
        if fade > 0 then
            local op = fade * INV_255
            if op ~= lastClearOp then
                lastClearOp = op
                clrTx:SetOpacity(op)
            end
            clrTx:DrawRect(0, y, clrScrollX, 0, 1920, 288)
        end
    end
end

function onDestroy()
    if upTx ~= nil then upTx:Dispose(); upTx = nil end
    if clrTx ~= nil then clrTx:Dispose(); clrTx = nil end
end
