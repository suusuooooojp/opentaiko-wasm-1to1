---@diagnostic disable: undefined-global  -- TEXTURE/fps injected by CLuaScript at runtime
-- end anime: AllPerfect / DondaFullCombo (Nijiiro 1080p full-lane 0..61 + bg.png, aligned to ScoreRankEffect_old)

local min, floor = math.min, math.floor

local X_BG  = 499
local X_POS = 496
local Y_2P  = { 288, 552, 0, 0, 0 }
local Y_4P  = { 69, 333, 597, 861, 0 }
local Y_5P  = { 36, 252, 468, 684, 900 }

local y               = Y_2P
local lastPlayerCount = -1
local animeCounter    = { 0, 0, 0, 0, 0 }
local nowFrame        = { 0, 0, 0, 0, 0 }
local textureCount    = 61
local bgTx            = nil
local frames          = {}

function clearIn(player) end
function clearOut(player) end

function playEndAnime(player)
    local p = player + 1
    animeCounter[p] = 0
    nowFrame[p]     = 0
end

function onStart()
    bgTx = TEXTURE:CreateTexture("bg.png")
    for i = 0, textureCount do
        frames[i] = TEXTURE:CreateTexture(i .. ".png")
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
    animeCounter[p] = animeCounter[p] + (30.3 * fps.deltaTime)
    nowFrame[p]     = min(floor(animeCounter[p] + 0.5), textureCount)
end

function draw(state)
    local p  = state.player + 1
    local f  = nowFrame[p]
    local yp = y[p]
    if f >= 34 and bgTx ~= nil then
        bgTx:Draw(X_BG, yp)
    end
    local tex = frames[f]
    if tex ~= nil then tex:Draw(X_POS, yp - 213) end
end

function onDestroy()
    if bgTx ~= nil then bgTx:Dispose(); bgTx = nil end
    for i = 0, textureCount do
        if frames[i] ~= nil then frames[i]:Dispose(); frames[i] = nil end
    end
    frames = {}
end
