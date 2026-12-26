---@diagnostic disable: undefined-global  -- TEXTURE/fps injected by CLuaScript at runtime
-- end anime: Tower_TopReached_Pass (zero-GC layout cache, direct texture local)

local min, floor = math.min, math.floor

local Y_2P = { 196, 460, 0, 0, 0 }
local Y_4P = { -44, 220, 484, 748, 0 }
local Y_5P = { -25, 176, 392, 608, 824 }
local y = Y_2P
local lastPlayerCount = -1

local textureCount = 23
local w = 653
local h = 327

local animeCounter = { 0, 0, 0, 0, 0 }
local nowFrame = { 0, 0, 0, 0, 0 }
local assetsTx = nil

function playEndAnime(player)
    local p = player + 1
    animeCounter[p] = 0
    nowFrame[p] = 0
end

function onStart()
    assetsTx = TEXTURE:CreateTexture("Assets.png")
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
    nowFrame[p] = min(floor(c + 0.5), textureCount)
end

function draw(state)
    local p = state.player + 1
    local f = nowFrame[p]
    assetsTx:DrawRect(883.5, y[p] + 4.5, w * floor(f / 8), h * (f % 8), w, h)
end

function onDestroy()
    if assetsTx ~= nil then assetsTx:Dispose(); assetsTx = nil end
end
