---@diagnostic disable: undefined-global
-- Moshir Normal/Up/Clouds (ported to OpenTaiko 0.7.0.20 Lua API)

local min, max, sin, pi = math.min, math.max, math.sin, math.pi
local INV_255 = 1 / 255

local loopWidth = 648
local loopHeight = 280
local bgScrollX = 0
local bgScrollX2 = 0
local bgClearFade = { 0, 0, 0, 0, 0 }
local animeCounter1 = 0
local animeCounter2 = 0
local tx = {}

function clearIn(player) end
function clearOut(player) end

function onStart()
    tx = {}
    for _, name in ipairs({
        "1P_Up_1st.png", "2P_Up_1st.png", "1P_Up_3rd.png", "2P_Up_3rd.png",
        "Clear_Up_1st.png", "Clear_Up_2nd.png", "Clear_Up_3rd.png"
    }) do
        tx[name] = TEXTURE:CreateTextureSync(name)
    end
    loopWidth = tx["1P_Up_1st.png"].Width
    loopHeight = tx["1P_Up_1st.png"].Height
end

function update(timestamp, state)
    local dt = fps.deltaTime
    bgScrollX = (bgScrollX + 59 * dt) % loopWidth
    bgScrollX2 = (bgScrollX2 + 100 * dt) % (loopWidth * 2)
    animeCounter1 = animeCounter1 + 0.5 * dt
    animeCounter2 = (animeCounter2 + dt) % 2

    for player = 0, state.playerCount - 1 do
        local idx = player + 1
        if state.isClear[player] then
            bgClearFade[idx] = min((bgClearFade[idx] or 0) + 2000 * dt, 255)
        else
            bgClearFade[idx] = max((bgClearFade[idx] or 0) - 2000 * dt, 0)
        end
    end
end

local function drawUp3rdClear(x, y, op)
    if animeCounter2 >= 1 or op <= 0 then return end
    local move = (animeCounter2 - 0.5) * 800
    local t = tx["Clear_Up_3rd.png"]
    t:SetOpacity(op)
    t:SetRotation(45)
    t:Draw(x - move, y + move)
    t:SetRotation(0)
end

local function drawPlayerBand(sidePrefix, y, op)
    local bobY = sin(animeCounter1 * pi) * 10
    tx[sidePrefix .. "1st.png"]:DrawRect(0, y, bgScrollX, 0, 1920, loopHeight)
    tx[sidePrefix .. "3rd.png"]:DrawRect(0, y + bobY, bgScrollX, 0, 1920, 349)
    if op > 0 then
        local c1, c2 = tx["Clear_Up_1st.png"], tx["Clear_Up_2nd.png"]
        c1:SetOpacity(op); c2:SetOpacity(op)
        c1:DrawRect(0, y, bgScrollX, 0, 1920, loopHeight)
        c2:DrawRect(0, y + bobY, bgScrollX, 0, 1920, 349)
        for i = 0, 5 do
            drawUp3rdClear((loopWidth * 2 * i) - bgScrollX2, y, op)
        end
    end
end

function draw(state)
    local pc = state.playerCount
    if pc == 1 then
        local side = state.p1IsBlue and "2P_Up_" or "1P_Up_"
        drawPlayerBand(side, 0, bgClearFade[1] * INV_255)
    elseif pc == 2 then
        drawPlayerBand("1P_Up_", 0, bgClearFade[1] * INV_255)
        drawPlayerBand("2P_Up_", 804, bgClearFade[2] * INV_255)
    elseif pc == 3 then
        local c1, c2 = tx["Clear_Up_1st.png"], tx["Clear_Up_2nd.png"]
        c1:SetOpacity(1); c2:SetOpacity(1)
        c1:DrawRect(0, 0, bgScrollX, 0, 1920, 288)
        c1:DrawRect(0, 804, bgScrollX, 0, 1920, 288)
        c2:DrawRect(0, 804 + sin(animeCounter1 * pi) * 10, bgScrollX, 0, 1920, 349)
        for i = 0, 5 do
            drawUp3rdClear((loopWidth * 2 * i) - bgScrollX2, 804, 1)
        end
    elseif pc == 4 then
        local c1 = tx["Clear_Up_1st.png"]
        c1:SetOpacity(1)
        c1:DrawRect(0, 0, bgScrollX, 0, 1920, 1080)
    end
end

function onDestroy()
    for _, t in pairs(tx) do
        if t ~= nil then t:Dispose() end
    end
    tx = {}
end
