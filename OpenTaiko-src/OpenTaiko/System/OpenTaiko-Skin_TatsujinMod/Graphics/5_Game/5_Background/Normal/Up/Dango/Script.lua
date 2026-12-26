---@diagnostic disable: undefined-global
-- Moshir Normal/Up/Dango (ported to OpenTaiko 0.7.0.20 Lua API)

local min, max, sin, pi = math.min, math.max, math.sin, math.pi
local INV_255 = 1 / 255

local loopWidth = 1920
local loopHeight = 288
local secondPlayerY = 804

local bgScrollX = 0
local bgScrollY = 0
local dangoCounter = 0
local bgClearFade = { 0, 0 }
local tx = {}

function clearIn(player) end
function clearOut(player) end

function onStart()
    tx = {}
    for _, p in ipairs({ "BG_Red.png", "BG_Blue.png", "BG_Clear.png",
        "Dot_Red.png", "Dot_Blue.png", "Dot_Clear.png",
        "Dango_Red.png", "Dango_Blue.png", "Dango_Clear.png" }) do
        tx[p] = TEXTURE:CreateTextureSync(p)
    end
end

function update(timestamp, state)
    local dt = fps.deltaTime
    bgScrollX = (bgScrollX + 59 * dt) % loopWidth
    bgScrollY = (bgScrollY + 14 * dt) % loopHeight
    dangoCounter = (dangoCounter + dt) % 3

    if state.playerCount < 3 then
        for player = 0, state.playerCount - 1 do
            local idx = player + 1
            if state.isClear[player] then
                bgClearFade[idx] = min(bgClearFade[idx] + 2000 * dt, 255)
            else
                bgClearFade[idx] = max(bgClearFade[idx] - 2000 * dt, 0)
            end
        end
    end
end

local function drawDangoLayer(suffix, yPos, dangoOffset, scaleY, op)
    local bg = tx["BG_" .. suffix .. ".png"]
    local dot = tx["Dot_" .. suffix .. ".png"]
    local dango = tx["Dango_" .. suffix .. ".png"]
    bg:SetOpacity(op); dot:SetOpacity(op); dango:SetOpacity(op)
    bg:Draw(0, yPos)
    dot:DrawRect(0, yPos, bgScrollX, bgScrollY, loopWidth, loopHeight)
    dango:SetScale(1, scaleY)
    dango:DrawRect(0, yPos + dangoOffset, bgScrollX, 0, loopWidth, loopHeight)
    dango:SetScale(1, 1)
end

function draw(state)
    local moveY = sin(min(dangoCounter, 1) * pi) * 30
    local moveY2 = sin(min(max((dangoCounter - 1) * 4, 0), 1) * pi) / 12.0
    local dangoOffset = -moveY + 274 * moveY2 - 36
    local scaleY = 1.0 - moveY2
    local pc = state.playerCount

    if pc == 1 then
        drawDangoLayer(state.p1IsBlue and "Blue" or "Red", 0, dangoOffset, scaleY, 1)
        local op = bgClearFade[1] * INV_255
        if op > 0 then drawDangoLayer("Clear", 0, dangoOffset, scaleY, op) end
    elseif pc == 2 then
        drawDangoLayer("Red", 0, dangoOffset, scaleY, 1)
        drawDangoLayer("Blue", secondPlayerY, dangoOffset, scaleY, 1)
        for player = 0, 1 do
            local op = bgClearFade[player + 1] * INV_255
            if op > 0 then drawDangoLayer("Clear", player * secondPlayerY, dangoOffset, scaleY, op) end
        end
    elseif pc == 3 then
        local bg, dot, dango = tx["BG_Clear.png"], tx["Dot_Clear.png"], tx["Dango_Clear.png"]
        bg:SetOpacity(1); dot:SetOpacity(1); dango:SetOpacity(1)
        bg:DrawRect(0, 0, 0, 0, loopWidth, 1920)
        dot:DrawRect(0, 0, bgScrollX, bgScrollY, loopWidth, 1920)
        dango:SetScale(1, scaleY)
        dango:DrawRect(0, secondPlayerY + dangoOffset, bgScrollX, 0, loopWidth, loopHeight)
        dango:SetScale(1, 1)
    elseif pc == 4 then
        local bg, dot = tx["BG_Clear.png"], tx["Dot_Clear.png"]
        bg:SetOpacity(1); dot:SetOpacity(1)
        bg:DrawRect(0, 0, 0, 0, loopWidth, 1920)
        dot:DrawRect(0, 0, bgScrollX, bgScrollY, loopWidth, 1920)
    end
end

function onDestroy()
    for _, t in pairs(tx) do
        if t ~= nil then t:Dispose() end
    end
    tx = {}
end
