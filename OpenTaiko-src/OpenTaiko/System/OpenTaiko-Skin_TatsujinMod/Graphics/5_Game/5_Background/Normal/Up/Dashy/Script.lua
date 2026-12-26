---@diagnostic disable: undefined-global
-- Moshir Normal/Up/Dashy (ported to OpenTaiko 0.7.0.20 Lua API)

local min = math.min

local ribbon0LoopWidth = 1566
local ribbon1LoopWidth = 1566
local ribbon0ScrollX = 250
local ribbon1ScrollX = 914
local tx = {}

function clearIn(player) end
function clearOut(player) end

function onStart()
    tx = {
        bg = TEXTURE:CreateTextureSync("BG.png"),
        r0 = TEXTURE:CreateTextureSync("Ribbon0.png"),
        r1 = TEXTURE:CreateTextureSync("Ribbon1.png"),
    }
    ribbon0LoopWidth = tx.r0.Width
    ribbon1LoopWidth = tx.r1.Width
    ribbon0ScrollX = 250
    ribbon1ScrollX = 914
end

function update(timestamp, state)
    local dt = fps.deltaTime
    ribbon0ScrollX = (ribbon0ScrollX + dt * 59) % ribbon0LoopWidth
    ribbon1ScrollX = (ribbon1ScrollX + dt * 27) % ribbon1LoopWidth
end

function draw(state)
    local maxPlayerLoop = min(state.playerCount - 1, 1)
    for player = 0, maxPlayerLoop do
        local y = (player == 1) and 804 or 0
        tx.bg:Draw(0, y)
        for i = 0, 3 do
            tx.r0:Draw(ribbon0LoopWidth * i - ribbon0ScrollX, y)
            tx.r1:Draw(ribbon1LoopWidth * i - ribbon1ScrollX, y)
        end
    end
end

function onDestroy()
    for _, t in pairs(tx) do
        if t ~= nil then t:Dispose() end
    end
    tx = {}
end
