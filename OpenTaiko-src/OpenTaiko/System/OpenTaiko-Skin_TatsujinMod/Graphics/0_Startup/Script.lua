---@diagnostic disable: undefined-global  -- TEXTURE/fps injected by CLuaScript at runtime
-- startup loading background (Nijiiro sleeping Don-chan, 72 frames @ 60 FPS, zero per-frame GC)

local currentTime = 0
local frameCount  = 72
local bgTex       = nil
local frames      = {}

function clearIn(player)
end

function clearOut(player)
end

function onStart()
    bgTex = TEXTURE:CreateTextureSync("Background.png")
    for i = 0, frameCount - 1 do
        frames[i] = TEXTURE:CreateTextureSync("Loading/1/" .. i .. ".png")
    end
end

function update(timestamp, state)
    currentTime = currentTime + fps.deltaTime
end

function draw(state)
    if bgTex ~= nil then bgTex:Draw(0, 0) end
    local tex = frames[math.floor(currentTime * 60) % frameCount]
    if tex ~= nil then tex:Draw(1706, 860) end
end

function onDestroy()
    if bgTex ~= nil then bgTex:Dispose(); bgTex = nil end
    for i = 0, frameCount - 1 do
        if frames[i] ~= nil then frames[i]:Dispose() end
    end
    frames = {}
end