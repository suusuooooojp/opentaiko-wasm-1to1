---@diagnostic disable: undefined-global
-- Moshir Normal/Up/0 (ported to OpenTaiko 0.7.0.20 Lua API)

local min, max = math.min, math.max
local INV_255 = 1 / 255

local x = 0
local yPos = { 0, 804 }
local width = 492
local animeCounter = 0
local animeCounter2 = 0
local animeValue2 = 0
local scroll_y = 0
local clearOpacity = { 0, 0 }
local tx = {}

function clearIn(player) end
function clearOut(player) end

local function loadTex(name)
    tx[name] = TEXTURE:CreateTextureSync(name)
end

function onStart()
    tx = {}
    for side = 1, 2 do
        loadTex("1st_" .. side .. "P.png")
        loadTex("2nd_" .. side .. "P.png")
        loadTex("3rd_0_" .. side .. "P.png")
        for i = 0, 2 do
            loadTex("3rd_1_" .. i .. "_" .. side .. "P.png")
            loadTex("3rd_2_" .. i .. "_" .. side .. "P.png")
            loadTex("3rd_2_" .. i .. "_Alt_" .. side .. "P.png")
            loadTex("3rd_3_" .. i .. "_" .. side .. "P.png")
        end
    end
    loadTex("1st_Clear.png")
    loadTex("2nd_Clear.png")
    loadTex("3rd_0_Clear.png")
    for i = 0, 2 do
        loadTex("3rd_1_" .. i .. "_Clear.png")
        loadTex("3rd_2_" .. i .. "_Clear.png")
        loadTex("3rd_2_" .. i .. "_Alt_Clear.png")
        loadTex("3rd_3_" .. i .. "_Clear.png")
    end
end

function update(timestamp, state)
    local dt = fps.deltaTime
    x = x - 90 * dt
    if x < -width * 3 then x = 0 end

    animeCounter = (animeCounter + 0.85 * dt) % 2
    scroll_y = (animeCounter < 1) and animeCounter or (2.0 - animeCounter)

    animeCounter2 = (animeCounter2 + 0.45 * dt) % 2
    animeValue2 = (animeCounter2 < 1) and animeCounter2 or max(1.5 - animeCounter2, 0)

    local n = min(state.playerCount, 2)
    for player = 1, n do
        if state.isClear[player - 1] then
            clearOpacity[player] = min(clearOpacity[player] + 1000 * dt, 255)
        else
            clearOpacity[player] = max(clearOpacity[player] - 1000 * dt, 0)
        end
    end
end

local function drawClear(name, px, py, op)
    local t = tx[name]
    t:SetOpacity(op)
    t:Draw(px, py)
end

function draw(state)
    local move_3rd = min(animeValue2 * 10, 1) * 150
    local move_3rd_r = (1.0 - min(animeValue2 * ((animeCounter2 < 1) and 4 or 5), 1)) * 150
    local n = min(state.playerCount, 2)

    for player = 1, n do
        local side = (player == 1 and state.p1IsBlue) and 2 or player
        local y_1st = yPos[player]
        local y_2nd = y_1st - 26 + scroll_y * 20
        local y_3rd = y_1st - 26 + scroll_y * 15
        local op = clearOpacity[player] * INV_255

        for i = 0, 15 do
            local bx = x + width * i
            tx["1st_" .. side .. "P.png"]:Draw(bx, y_1st)
            tx["2nd_" .. side .. "P.png"]:Draw(bx, y_2nd)

            if move_3rd_r == 150 then
                tx["3rd_0_" .. side .. "P.png"]:Draw(bx, y_3rd)
            elseif i % 3 == 0 then
                if move_3rd_r <= 120 then tx["3rd_1_2_" .. side .. "P.png"]:Draw(bx - move_3rd_r, y_3rd) end
                if move_3rd <= 80 then tx["3rd_1_1_" .. side .. "P.png"]:Draw(bx - move_3rd, y_3rd) end
                tx["3rd_1_0_" .. side .. "P.png"]:Draw(bx, y_3rd)
            elseif i % 3 == 1 then
                if move_3rd_r <= 80 then tx["3rd_2_2_" .. side .. "P.png"]:Draw(bx, y_3rd + move_3rd_r)
                elseif move_3rd_r <= 120 then tx["3rd_2_2_Alt_" .. side .. "P.png"]:Draw(bx, y_3rd + move_3rd_r) end
                if move_3rd <= 80 then tx["3rd_2_1_" .. side .. "P.png"]:Draw(bx, y_3rd + move_3rd) end
                tx["3rd_2_0_" .. side .. "P.png"]:Draw(bx, y_3rd)
            else
                if move_3rd_r <= 120 then tx["3rd_3_2_" .. side .. "P.png"]:Draw(bx + move_3rd_r, y_3rd) end
                if move_3rd <= 80 then tx["3rd_3_1_" .. side .. "P.png"]:Draw(bx + move_3rd, y_3rd) end
                tx["3rd_3_0_" .. side .. "P.png"]:Draw(bx, y_3rd)
            end

            if op > 0 then
                drawClear("1st_Clear.png", bx, y_1st, op)
                drawClear("2nd_Clear.png", bx, y_2nd, op)
                if move_3rd_r == 150 then
                    drawClear("3rd_0_Clear.png", bx, y_3rd, op)
                elseif i % 3 == 0 then
                    if move_3rd_r <= 120 then drawClear("3rd_1_2_Clear.png", bx - move_3rd_r, y_3rd, op) end
                    if move_3rd <= 80 then drawClear("3rd_1_1_Clear.png", bx - move_3rd, y_3rd, op) end
                    drawClear("3rd_1_0_Clear.png", bx, y_3rd, op)
                elseif i % 3 == 1 then
                    if move_3rd_r <= 80 then drawClear("3rd_2_2_Clear.png", bx, y_3rd + move_3rd_r, op)
                    elseif move_3rd_r <= 120 then drawClear("3rd_2_2_Alt_Clear.png", bx, y_3rd + move_3rd_r, op) end
                    if move_3rd <= 80 then drawClear("3rd_2_1_Clear.png", bx, y_3rd + move_3rd, op) end
                    drawClear("3rd_2_0_Clear.png", bx, y_3rd, op)
                else
                    if move_3rd_r <= 120 then drawClear("3rd_3_2_Clear.png", bx + move_3rd_r, y_3rd, op) end
                    if move_3rd <= 80 then drawClear("3rd_3_1_Clear.png", bx + move_3rd, y_3rd, op) end
                    drawClear("3rd_3_0_Clear.png", bx, y_3rd, op)
                end
            end
        end
    end
end

function onDestroy()
    for _, t in pairs(tx) do
        if t ~= nil then t:Dispose() end
    end
    tx = {}
end
