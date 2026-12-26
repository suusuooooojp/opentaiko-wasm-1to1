---@diagnostic disable: undefined-global  -- TEXTURE/fps injected by CLuaScript at runtime
-- config screen background (smooth Nijiiro scroll @ native FPS) and header

local bg_width = 1920
local x = 0
local tx = {}

function clearIn(player)
end

function clearOut(player)
end

function onStart()
    tx["Background.png"] = TEXTURE:CreateTextureSync("Background.png")
    tx["Header.png"] = TEXTURE:CreateTextureSync("Header.png")
end

function update(timestamp, state)
    x = x - (bg_width * fps.deltaTime / 20.0)
    if x <= -bg_width then
        x = x + bg_width
    end
end

function draw(state)
    tx["Background.png"]:Draw(x, 0)
    tx["Background.png"]:Draw(x + bg_width, 0)
    tx["Header.png"]:Draw(0, 0)
end

function onDestroy()
    for _, t in pairs(tx) do
        if t ~= nil then t:Dispose() end
    end
    tx = {}
end