---@diagnostic disable: undefined-global
-- Multi-layer Mob 7 (ported from Moshir to OpenTaiko 0.7.0.20 Lua API)

local min, abs, sin, cos, fmod, pi = math.min, math.abs, math.sin, math.cos, math.fmod, math.pi
local HALF_PI = pi * 0.5
local INV_60 = 1 / 60.0
local INV_30 = 1 / 30.0
local INV_65 = 1 / 65.0

local mob_x = 0
local mob_front_y = 1080
local mob_back_y = 1080
local mob_back2_y = 1080
local mob_back3_y = 1080
local mob_height = 600
local mob_counter = 0
local mob_action_counter = 0
local mob_in_counter = 0
local mob_out_counter = 0
local mob_state = 0

local tx = {}

local function mobIn()
    mob_state = 1
    mob_in_counter = 0
end

local function mobOut()
    mob_state = 2
    mob_out_counter = 0
end

function onStart()
    tx = {
        front  = TEXTURE:CreateTextureSync("Mob_Front.png"),
        back0  = TEXTURE:CreateTextureSync("Mob_Back_0.png"),
        back1  = TEXTURE:CreateTextureSync("Mob_Back_1.png"),
        back20 = TEXTURE:CreateTextureSync("Mob_Back2_0.png"),
        back21 = TEXTURE:CreateTextureSync("Mob_Back2_1.png"),
        back30 = TEXTURE:CreateTextureSync("Mob_Back3_0.png"),
        back31 = TEXTURE:CreateTextureSync("Mob_Back3_1.png"),
    }
    mob_height = tx.front.Height
    mob_state = 0
    mob_counter = 0
    mob_in_counter = 0
    mob_out_counter = 0
    mob_action_counter = 0
    mob_front_y, mob_back_y, mob_back2_y, mob_back3_y = 1080, 1080, 1080, 1080
end

function update(timestamp, state)
    local dt = fps.deltaTime
    local bpm = abs(state.bpm[0])

    if mob_state == 3 and state.gauge[0] < 100 then
        mobOut()
    end

    if mob_state == 0 then
        if state.gauge[0] == 100 then
            mobIn()
        end
    elseif mob_state == 1 then
        local v = min(1, mob_in_counter + bpm * dt * INV_30)
        if v == v then
            mob_in_counter = v
            if v >= 1 then
                mob_state = 3
                mob_counter = 0.5
                mob_action_counter = 0
            end
        end
        local y = 1080 + 540 * (1.0 - sin(mob_in_counter * HALF_PI))
        mob_front_y, mob_back_y, mob_back2_y, mob_back3_y = y, y, y, y
    elseif mob_state == 2 then
        local v = min(1, mob_out_counter + bpm * dt * INV_30)
        if v == v then
            mob_out_counter = v
            if v >= 1 then mob_state = 0 end
        end
        local y = 1080 + 540 * (1.0 - cos(mob_out_counter * pi))
        mob_front_y, mob_back_y, mob_back2_y, mob_back3_y = y, y, y, y
    elseif mob_state == 3 then
        local c1 = fmod(mob_counter + bpm * dt * INV_60, 1)
        if c1 == c1 then mob_counter = c1 end
        local c2 = fmod(mob_action_counter + bpm * dt * INV_65, 1)
        if c2 == c2 then mob_action_counter = c2 end

        local lv = 1.0 - sin(mob_counter * pi)
        mob_front_y = 1080 + lv * 45
        mob_back_y  = 1080 + lv * 90
        mob_back2_y = 1080 + lv * 92
        mob_back3_y = 1080 + lv * 92
    end
end

function draw(state)
    if mob_state == 0 then return end
    if mob_action_counter > 0.25 and mob_action_counter < 0.5 then
        tx.back1:Draw(mob_x, mob_back_y - mob_height)
        tx.back21:Draw(mob_x, mob_back2_y - mob_height)
    else
        tx.back0:Draw(mob_x, mob_back_y - mob_height)
        tx.back20:Draw(mob_x, mob_back2_y - mob_height)
    end
    if (mob_counter > 0.5 and mob_counter < 0.6) or (mob_counter > 0.7 and mob_counter < 0.8) then
        tx.back31:Draw(mob_x, mob_back3_y - mob_height)
    else
        tx.back30:Draw(mob_x, mob_back3_y - mob_height)
    end
    tx.front:Draw(mob_x, mob_front_y - mob_height)
end

function onDestroy()
    for _, t in pairs(tx) do
        if t ~= nil then t:Dispose() end
    end
    tx = {}
end
