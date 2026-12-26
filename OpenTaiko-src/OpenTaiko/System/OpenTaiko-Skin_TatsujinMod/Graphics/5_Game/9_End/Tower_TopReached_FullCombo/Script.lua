---@diagnostic disable: undefined-global  -- TEXTURE/fps injected by CLuaScript at runtime
-- end anime: FullCombo (optimized zero-GC O(1) frame array)

local Y_2P = { 156, 420, 0, 0, 0 }
local Y_4P = { -63, 201, 465, 729, 0 }
local Y_5P = { -96, 120, 336, 552, 768 }

local y               = Y_2P
local lastPlayerCount = -1
local animeCounter    = { 0, 0, 0, 0, 0 }
local nowFrame        = { 0, 0, 0, 0, 0 }
local textureCount    = 38
local frames          = {}

function playEndAnime(player)
    local p = player + 1
    animeCounter[p] = 0
    nowFrame[p]     = 0
end

function onStart()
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
    animeCounter[p] = animeCounter[p] + (45.4 * fps.deltaTime)
    nowFrame[p]     = math.min(math.floor(animeCounter[p] + 0.5), textureCount)
end

function draw(state)
    local p   = state.player + 1
    local tex = frames[nowFrame[p]]
    if tex ~= nil then tex:Draw(500, y[p]) end
end

function onDestroy()
    for i = 0, textureCount do
        if frames[i] ~= nil then frames[i]:Dispose() end
    end
    frames = {}
end