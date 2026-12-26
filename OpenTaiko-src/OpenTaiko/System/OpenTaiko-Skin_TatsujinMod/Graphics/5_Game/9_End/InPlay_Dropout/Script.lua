---@diagnostic disable: undefined-global  -- TEXTURE/fps injected by CLuaScript at runtime
-- end anime: InPlay_Dropout (zero-GC layout cache, O(1) frame array)

local min, max, floor = math.min, math.max, math.floor

local Y_2P = { 216, 480, 0, 0, 0 }
local Y_4P = { -24, 240, 504, 768, 0 }
local Y_5P = { -5, 196, 412, 628, 844 }
local y = Y_2P
local lastPlayerCount = -1

local animeCounter = { 0, 0, 0, 0, 0 }
local nowFrame = { 0, 0, 0, 0, 0 }
local slideToFallFrameCount = 5
local textureCount = 1
local frameRate = 24
local frames = {}

function playEndAnime(player)
    local p = player + 1
    animeCounter[p] = 0
    nowFrame[p] = 0
end

function onStart()
    frames = {}
    for i = 0, textureCount do
        local name = i .. ".png"
        if STORAGE:FileExists(name) then
            frames[i] = TEXTURE:CreateTextureSync(name)
        end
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
    local c = animeCounter[p] + fps.deltaTime
    animeCounter[p] = c
    local slideIn = min(floor(c * frameRate), 23)
    local fall = max(min(floor(((c - 1.133) * frameRate) + slideToFallFrameCount), 9), 0)
    nowFrame[p] = slideIn + fall
end

function draw(state)
    local p = state.player + 1
    local tex = frames[nowFrame[p]] or frames[0]
    if tex ~= nil then tex:Draw(500, y[p] - 10) end
end

function onDestroy()
    for i = 0, textureCount do
        if frames[i] ~= nil then frames[i]:Dispose() end
    end
    frames = {}
end
