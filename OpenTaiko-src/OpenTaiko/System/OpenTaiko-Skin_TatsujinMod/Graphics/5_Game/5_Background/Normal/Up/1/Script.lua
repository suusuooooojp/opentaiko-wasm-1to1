---@diagnostic disable: undefined-global
-- Moshir Normal/Up/1 (ported to OpenTaiko 0.7.0.20 Lua API)

local min, max, sin, pi = math.min, math.max, math.sin, math.pi
local INV_255 = 1 / 255

local loopWidth = 492
local loopHeight = 231
local bgScrollX = 0
local bgScrollX_3rd = 0
local bgScrollY = 0
local bgScrollY_3rd = 0
local bg3rdAnime = 0
local bgClearFade = { 0, 0 }
local bgChangeCount = 0
local tx = {}

function clearIn(player) end
function clearOut(player) end

function onStart()
    tx = {}
    local suffixes = { "1st", "2nd", "3rd", "4rd", "5rd", "6rd" }
    for _, suf in ipairs(suffixes) do
        for _, pfx in ipairs({ "1P_Up_", "2P_Up_", "Clear_Up_" }) do
            local name = pfx .. suf .. ".png"
            tx[name] = TEXTURE:CreateTextureSync(name)
        end
    end
end

function update(timestamp, state)
    local dt = fps.deltaTime
    bgScrollX = bgScrollX - 90 * dt
    bgScrollY = bgScrollY + 14 * dt
    bg3rdAnime = bg3rdAnime + 300 * dt

    for player = 0, state.playerCount - 1 do
        local idx = player + 1
        if state.isClear[player] then
            bgClearFade[idx] = min((bgClearFade[idx] or 0) + 2000 * dt, 255)
        else
            bgClearFade[idx] = max((bgClearFade[idx] or 0) - 2000 * dt, 0)
        end
    end

    if bgScrollX < -loopWidth then bgScrollX = 0 end
    if bgScrollY > loopHeight then bgScrollY = 0 end
    if bg3rdAnime > 600 then
        bg3rdAnime = 0
        bgChangeCount = (bgChangeCount + 1) % 4
    end

    if bg3rdAnime < 270 then
        bgScrollX_3rd = bg3rdAnime * 0.9258
        bgScrollY_3rd = sin(bg3rdAnime * (pi / 270.0)) * 40.0
    else
        bgScrollX_3rd = 250 + (bg3rdAnime - 270) * 0.24
        if bg3rdAnime < 490 then
            bgScrollY_3rd = -sin((bg3rdAnime - 270) * (pi / 170.0)) * 15.0
        else
            local base = sin(220 * (pi / 170.0)) * 15.0
            bgScrollY_3rd = -base + ((bg3rdAnime - 490) / 110) * base
        end
    end
end

local function drawTile(basePrefix, clrName, x, y, op)
    tx[basePrefix]:Draw(x, y)
    if op > 0 then
        local ct = tx[clrName]
        ct:SetOpacity(op)
        ct:Draw(x, y)
    end
end

function draw(state)
    local s3 = { "3rd", "4rd", "5rd", "6rd" }
    for player = 0, min(state.playerCount, 2) - 1 do
        local side = (player == 0 and not state.p1IsBlue) and "1P_Up_" or "2P_Up_"
        local op = (bgClearFade[player + 1] or 0) * INV_255
        local y = (player == 1) and 804 or 0

        for i = 0, 5 do
            local bx = bgScrollX + loopWidth * i
            for i2 = -2, 1 do
                drawTile(side .. "1st.png", "Clear_Up_1st.png", bx, y + loopHeight * i2 + bgScrollY, op)
            end
            for i2 = -1, 2 do
                drawTile(side .. "2nd.png", "Clear_Up_2nd.png", bx, y + loopHeight * i2 - bgScrollY, op)
            end
        end
        for i = 0, 5 do
            local suf = s3[((i + bgChangeCount) % 4) + 1]
            drawTile(side .. suf .. ".png", "Clear_Up_" .. suf .. ".png",
                loopWidth * i - bgScrollX_3rd * 1.5, y - bgScrollY_3rd * 1.5, op)
        end
    end
end

function onDestroy()
    for _, t in pairs(tx) do
        if t ~= nil then t:Dispose() end
    end
    tx = {}
end
