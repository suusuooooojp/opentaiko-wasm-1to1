---@diagnostic disable: undefined-global
-- Nijiro Tower Upper Background (Pagoda + Torii + Parallax Clouds, upscaled 1080p, OpenTaiko 0.7.0.20 Lua API)

local bgWidth = { 1984, 1920, 1920, 962, 958 }
local bgScrollX = { 0, 0, 0, 0, 0 }
local lastNightNum = -1
local tx = {}

function clearIn(player) end
function clearOut(player) end

function onStart()
    tx = {}
    for i = 0, 7 do
        tx[i] = TEXTURE:CreateTextureSync(i .. ".png")
    end
    bgWidth[1] = tx[1].Width
    bgWidth[2] = tx[2].Width
    bgWidth[3] = tx[3].Width
    bgWidth[4] = tx[4].Width
    bgWidth[5] = tx[5].Width
    bgScrollX = { 0, 0, 0, 0, 0 }
    lastNightNum = -1
end

function update(timestamp, state)
    local dt = fps.deltaTime
    bgScrollX[1] = (bgScrollX[1] + 88.65 * dt) % bgWidth[1]
    bgScrollX[2] = (bgScrollX[2] + 68.85 * dt) % bgWidth[2]
    bgScrollX[3] = (bgScrollX[3] + 65.7 * dt) % bgWidth[3]
    bgScrollX[4] = (bgScrollX[4] + 150 * dt) % (bgWidth[4] + 300)
    bgScrollX[5] = (bgScrollX[5] + 68.85 * dt) % bgWidth[5]
end

function draw(state)
    local night = state.towerNightNum or 0
    if night ~= lastNightNum then
        lastNightNum = night
        tx[7]:SetOpacity(night)
        local col = 0.5 + (1 - night) * 0.5
        for k = 1, 3 do
            tx[k]:SetColor(col, col, col)
            tx[k]:SetOpacity(col)
        end
    end

    tx[0]:Draw(0, 0)
    if night > 0 then
        tx[7]:Draw(0, 0)
    end

    for i = 0, 4 do
        tx[1]:Draw(i * bgWidth[1] - bgScrollX[1], 0)
        tx[2]:Draw(i * bgWidth[2] - bgScrollX[2], 0)
        tx[3]:Draw(i * bgWidth[3] - bgScrollX[3], 0)
    end
    tx[6]:Draw(0, 0)
    for i = 0, 4 do
        tx[4]:Draw(i * bgWidth[4] - bgScrollX[4], -300 + bgScrollX[4])
        tx[5]:Draw(i * bgWidth[5] - bgScrollX[5], 0)
    end
end

function onDestroy()
    for _, t in pairs(tx) do
        if t ~= nil then t:Dispose() end
    end
    tx = {}
end
