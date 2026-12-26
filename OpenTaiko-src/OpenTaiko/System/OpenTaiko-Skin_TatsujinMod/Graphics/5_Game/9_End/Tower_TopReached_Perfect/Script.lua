---@diagnostic disable: undefined-global  -- TEXTURE/fps injected by CLuaScript at runtime
-- end anime: AllPerfect (optimized zero-GC O(1) frame array, removed unused missing bg.png)

local X_POS = { 498, 498, 498, 498, 498 }
local Y_2P  = { 158, 422, 0, 0, 0 }
local Y_4P  = { -106, 160, 423, 687, 0 }
local Y_5P  = { -117, 99, 315, 531, 747 }

local y               = Y_2P
local imageHeight     = 324
local lastPlayerCount = -1
local animeCounter    = { 0, 0, 0, 0, 0 }
local nowFrame        = { 0, 0, 0, 0, 0 }
local textureCount    = 61
local frames          = {}

function clearIn(player)
end

function clearOut(player)
end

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
        if pc <= 2 then
            y = Y_2P; imageHeight = 324
        elseif pc == 5 then
            y = Y_5P; imageHeight = 288
        else
            y = Y_4P; imageHeight = 324
        end
    end
    local p = state.player + 1
    animeCounter[p] = animeCounter[p] + (30.3 * fps.deltaTime)
    nowFrame[p]     = math.min(math.floor(animeCounter[p] + 0.5), textureCount)
end

function draw(state)
    local p   = state.player + 1
    local tex = frames[nowFrame[p]]
    if tex ~= nil then tex:DrawRect(X_POS[p], y[p], 0, 0, 1426, imageHeight) end
end

function onDestroy()
    for i = 0, textureCount do
        if frames[i] ~= nil then frames[i]:Dispose() end
    end
    frames = {}
end