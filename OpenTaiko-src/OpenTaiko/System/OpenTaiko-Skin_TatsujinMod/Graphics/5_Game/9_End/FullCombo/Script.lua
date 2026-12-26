---@diagnostic disable: undefined-global  -- TEXTURE/fps injected by CLuaScript at runtime
-- end anime: FullCombo (Nijiiro 1080p full-lane 0..65 + loop_0..2 fan-wave, aligned to ScoreRankEffect_old)

local floor = math.floor

local X_POS = 496
local Y_2P  = { 67, 331, 0, 0, 0 }
local Y_4P  = { -152, 112, 376, 640, 0 }
local Y_5P  = { -185, 31, 247, 463, 679 }

local y               = Y_2P
local lastPlayerCount = -1
local animeCounter    = { 0, 0, 0, 0, 0 }
local nowFrame        = { 0, 0, 0, 0, 0 }
local textureCount    = 65
local frames          = {}
local loopFrames      = {}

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
    for i = 0, 2 do
        loopFrames[i] = TEXTURE:CreateTexture("loop_" .. i .. ".png")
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
    nowFrame[p]     = floor(animeCounter[p] + 0.5)
end

function draw(state)
    local p = state.player + 1
    local f = nowFrame[p]
    if f <= textureCount then
        local tex = frames[f]
        if tex ~= nil then tex:Draw(X_POS, y[p]) end
    else
        local li  = floor((f - textureCount - 1) / 3) % 3
        local tex = loopFrames[li]
        if tex ~= nil then tex:Draw(X_POS, y[p] + 219) end
    end
end

function onDestroy()
    for i = 0, textureCount do
        if frames[i] ~= nil then frames[i]:Dispose(); frames[i] = nil end
    end
    frames = {}
    for i = 0, 2 do
        if loopFrames[i] ~= nil then loopFrames[i]:Dispose(); loopFrames[i] = nil end
    end
    loopFrames = {}
end
