---@diagnostic disable: undefined-global  -- TEXTURE/fps injected by CLuaScript at runtime
-- end anime: Clear (Nijiiro Japanese クリア成功 + 2 Bachi-O, OpenTaiko 0.7.0.20 API, zero-GC)

local min, max, floor = math.min, math.max, math.floor

local Y_2P = { 315, 579, 0, 0, 0 }
local Y_4P = { 96, 360, 624, 888, 0 }
local Y_5P = { 54, 255, 471, 687, 903 }
local y = Y_2P
local lastPlayerCount = -1

local animeCounter = { 0, 0, 0, 0, 0 }
local nowFrame     = { 0, 0, 0, 0, 0 }

local TEXT_SCALES = {
    1.04, 1.11, 1.15, 1.19, 1.23, 1.26, 1.30, 1.31, 1.32, 1.32,
    1.32, 1.30, 1.30, 1.26, 1.25, 1.19, 1.15, 1.11, 1.05, 1.0
}
local TEXT_OPACITIES = {
    43/255, 85/255, 128/255, 170/255, 213/255, 1.0, 1.0, 1.0, 1.0, 1.0,
    1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0
}
local SIDE_RET = { 1.0, 0.99, 0.98, 0.97, 0.96, 0.95, 0.96, 0.97, 0.98, 0.99, 1.0 }

-- 5 Japanese cells (ク リ ア 成 功, each 135x135) centered on lane (CX=1211.5, matching ScoreRankEffect_old)
local CHAR_X     = { 928, 1036, 1144, 1252, 1360 }
local CHAR_START = { 17,  19,  21,   23,   25   }
local CHAR_SRC_X = { 0,   135, 270,  405,  540  }

local textTx   = nil
local effectTx = nil
local leftTx   = {}
local rightTx  = {}

function clearIn(player) end
function clearOut(player) end

function playEndAnime(player)
    local p = player + 1
    animeCounter[p] = 0
    nowFrame[p] = 0
end

function onStart()
    textTx   = TEXTURE:CreateTexture("Clear_Text.png")
    effectTx = TEXTURE:CreateTexture("Clear_Text_Effect.png")
    for i = 0, 4 do
        leftTx[i]  = TEXTURE:CreateTexture("Clear_L_" .. i .. ".png")
        rightTx[i] = TEXTURE:CreateTexture("Clear_R_" .. i .. ".png")
    end
end

function update(timestamp, state)
    local pc = state.playerCount
    if pc ~= lastPlayerCount then
        lastPlayerCount = pc
        if pc <= 2 then y = Y_2P
        elseif pc == 5 then y = Y_5P
        else y = Y_4P end
    end

    local p = state.player + 1
    local c = animeCounter[p] + (45.4 * fps.deltaTime)
    animeCounter[p] = c
    nowFrame[p] = floor(c + 0.5)
end

function draw(state)
    local p  = state.player + 1
    local f  = nowFrame[p]
    local yp = y[p]

    -- Draw 5 bouncing Japanese characters: ク リ ア 成 功
    if textTx ~= nil then
        for i = 1, 5 do
            local sf = CHAR_START[i]
            if f >= sf then
                local ef = sf + 19
                if f <= ef then
                    local idx = f - sf + 1
                    local sc  = TEXT_SCALES[idx]
                    textTx:SetScale(1.0, sc)
                    textTx:SetOpacity(TEXT_OPACITIES[idx])
                    textTx:DrawRect(CHAR_X[i], yp - ((135 * sc) - 135), CHAR_SRC_X[i], 0, 135, 135)
                else
                    textTx:SetScale(1.0, 1.0)
                    textTx:SetOpacity(1.0)
                    textTx:DrawRect(CHAR_X[i], yp, CHAR_SRC_X[i], 0, 135, 135)
                end
            end
        end
        textTx:SetScale(1.0, 1.0)
        textTx:SetOpacity(1.0)
    end

    -- Golden-white flash pulse over クリア成功 (frames 50..89)
    if effectTx ~= nil and f >= 50 and f < 90 then
        local op = (f < 70) and ((f - 50) / 20.0) or (1.0 - ((f - 70) / 20.0))
        effectTx:SetOpacity(max(0.0, min(1.0, op)))
        for i = 1, 5 do
            effectTx:DrawRect(CHAR_X[i], yp, CHAR_SRC_X[i], 0, 135, 135)
        end
        effectTx:SetOpacity(1.0)
    end

    -- Left & Right Bachi-O characters (1.35x native 1080p proportion: 197px tall, Y=309..506, aligned to ScoreRankEffect_old)
    local BS = 1.35
    local by = yp - 36
    if f <= 11 then
        local op = min(1.0, max(0.0, f / 11.0))
        local l1, r1 = leftTx[1], rightTx[1]
        if l1 ~= nil then l1:SetScale(BS, BS); l1:SetOpacity(op); l1:Draw(1072, by); l1:SetOpacity(1.0); l1:SetScale(1.0, 1.0) end
        if r1 ~= nil then r1:SetScale(BS, BS); r1:SetOpacity(op); r1:Draw(1108, by); r1:SetOpacity(1.0); r1:SetScale(1.0, 1.0) end
    elseif f <= 35 then
        local step = (f - 12) * 15.0
        local l0, r0 = leftTx[0], rightTx[0]
        if l0 ~= nil then l0:SetScale(BS, BS); l0:Draw(1072 - step, by); l0:SetScale(1.0, 1.0) end
        if r0 ~= nil then r0:SetScale(BS, BS); r0:Draw(1108 + step, by); r0:SetScale(1.0, 1.0) end
    elseif f <= 46 then
        local sr = SIDE_RET[f - 36 + 1]
        local l0, r0 = leftTx[0], rightTx[0]
        if l0 ~= nil then l0:SetScale(BS * sr, BS); l0:Draw(716, by); l0:SetScale(1.0, 1.0) end
        if r0 ~= nil then r0:SetScale(BS * sr, BS); r0:Draw(1707 - 243 * sr, by); r0:SetScale(1.0, 1.0) end
    elseif f <= 49 then
        if leftTx[1]  ~= nil then leftTx[1]:SetScale(BS, BS); leftTx[1]:Draw(716, by); leftTx[1]:SetScale(1.0, 1.0) end
        if rightTx[1] ~= nil then rightTx[1]:SetScale(BS, BS); rightTx[1]:Draw(1464, by); rightTx[1]:SetScale(1.0, 1.0) end
    elseif f <= 54 then
        if leftTx[2]  ~= nil then leftTx[2]:SetScale(BS, BS); leftTx[2]:Draw(716, by); leftTx[2]:SetScale(1.0, 1.0) end
        if rightTx[2] ~= nil then rightTx[2]:SetScale(BS, BS); rightTx[2]:Draw(1464, by); rightTx[2]:SetScale(1.0, 1.0) end
    elseif f <= 58 then
        if leftTx[3]  ~= nil then leftTx[3]:SetScale(BS, BS); leftTx[3]:Draw(716, by); leftTx[3]:SetScale(1.0, 1.0) end
        if rightTx[3] ~= nil then rightTx[3]:SetScale(BS, BS); rightTx[3]:Draw(1464, by); rightTx[3]:SetScale(1.0, 1.0) end
    else
        if leftTx[4]  ~= nil then leftTx[4]:SetScale(BS, BS); leftTx[4]:Draw(716, by); leftTx[4]:SetScale(1.0, 1.0) end
        if rightTx[4] ~= nil then rightTx[4]:SetScale(BS, BS); rightTx[4]:Draw(1464, by); rightTx[4]:SetScale(1.0, 1.0) end
    end
end

function onDestroy()
    if textTx ~= nil then textTx:Dispose(); textTx = nil end
    if effectTx ~= nil then effectTx:Dispose(); effectTx = nil end
    for i = 0, 4 do
        if leftTx[i]  ~= nil then leftTx[i]:Dispose();  leftTx[i]  = nil end
        if rightTx[i] ~= nil then rightTx[i]:Dispose(); rightTx[i] = nil end
    end
end
