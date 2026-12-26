---@diagnostic disable: undefined-global  -- TEXTURE/fps injected by CLuaScript at runtime
-- end anime: ClearFailed (Nijiiro Japanese クリア失敗 + 2 crying Bachi-O, OpenTaiko 0.7.0.20 API)

local min, floor = math.min, math.floor

local X_POS = 758
local Y_2P  = { 217, 481, 0, 0, 0 }
local Y_4P  = { -1, 262, 526, 790, 0 }
local Y_5P  = { 34, 181, 397, 613, 829 }
local y = Y_2P
local lastPlayerCount = -1

local animeCounter = { 0, 0, 0, 0, 0 }
local nowFrame     = { 0, 0, 0, 0, 0 }
local textureCount = 25

local frames  = {}
local fail0Tx = nil
local fail1Tx = nil
local fail2Tx = nil

function clearIn(player) end
function clearOut(player) end

function playEndAnime(player)
    local p = player + 1
    animeCounter[p] = 0
    nowFrame[p]     = 0
end

function onStart()
    for i = 0, textureCount do
        frames[i] = TEXTURE:CreateTexture(i .. ".png")
    end
    fail0Tx = TEXTURE:CreateTexture("Clear_Failed.png")
    fail1Tx = TEXTURE:CreateTexture("Clear_Failed1.png")
    fail2Tx = TEXTURE:CreateTexture("Clear_Failed2.png")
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
    local c = animeCounter[p] + (33.3 * fps.deltaTime)
    animeCounter[p] = c
    nowFrame[p] = floor(c + 0.5)
end

function draw(state)
    local p  = state.player + 1
    local f  = nowFrame[p]
    local yp = y[p]

    if f <= 20 then
        local tex = frames[min(f, textureCount)]
        if tex ~= nil then tex:Draw(X_POS, yp) end
    elseif f <= 67 then
        if fail0Tx ~= nil then fail0Tx:Draw(X_POS - 5, yp + 71) end
    elseif f == 68 then
        if fail1Tx ~= nil then fail1Tx:Draw(X_POS - 5, yp + 71) end
    else
        if fail2Tx ~= nil then fail2Tx:Draw(X_POS - 5, yp + 71) end
    end
end

function onDestroy()
    for i = 0, textureCount do
        if frames[i] ~= nil then frames[i]:Dispose(); frames[i] = nil end
    end
    frames = {}
    if fail0Tx ~= nil then fail0Tx:Dispose(); fail0Tx = nil end
    if fail1Tx ~= nil then fail1Tx:Dispose(); fail1Tx = nil end
    if fail2Tx ~= nil then fail2Tx:Dispose(); fail2Tx = nil end
end
