---@diagnostic disable: undefined-global  -- TEXTURE/fps injected by CLuaScript at runtime
-- TaikoClassic Mob (OpenTaiko 0.7.0.20 Lua API, rises at Gauge 100%, BPM-synced bounce)

local min, abs, sin, cos, fmod, pi = math.min, math.abs, math.sin, math.cos, math.fmod, math.pi
local HALF_PI = pi * 0.5
local INV_60 = 1 / 60.0

local mob_x = 0
local mob_y = 1080
local mob_height = 600
local mob_counter = 0
local mob_in_counter = 0
local mob_out_counter = 0
local mob_state = 0
local mobTx = nil

function mobIn()
    mob_state = 1
    mob_in_counter = 0
end

function mobOut()
    mob_state = 2
    mob_out_counter = 0
end

function onStart()
    mobTx = TEXTURE:CreateTextureSync("Mob.png")
    mob_height = mobTx.Height
    mob_y = 1080
    mob_counter = 0
    mob_in_counter = 0
    mob_out_counter = 0
    mob_state = 0
end

function update(timestamp, state)
    if mob_state == 3 and state.gauge[0] < 100 then
        mobOut()
    end

    if mob_state == 0 then
        if state.gauge[0] == 100 then
            mobIn()
        end
    elseif mob_state == 1 then
        local value = min(1, mob_in_counter + (2 * abs(state.bpm[0]) * fps.deltaTime * INV_60))
        if value == value then
            mob_in_counter = value
            if value >= 1 then
                mob_state = 3
                mob_counter = 0.5
            end
        end
        mob_y = 1080 + (540 * (1.0 - sin(mob_in_counter * HALF_PI)))
    elseif mob_state == 2 then
        local value = min(1, mob_out_counter + (2 * abs(state.bpm[0]) * fps.deltaTime * INV_60))
        if value == value then
            mob_out_counter = value
            if value >= 1 then
                mob_state = 0
            end
        end
        mob_y = 1080 + (540 * (1.0 - cos(mob_out_counter * pi)))
    elseif mob_state == 3 then
        local value = fmod(mob_counter + (abs(state.bpm[0]) * fps.deltaTime * INV_60), 1)
        if value == value then
            mob_counter = value
        end
        mob_y = 1080 + ((1.0 - sin(mob_counter * pi)) * 75)
    end
end

function draw(state)
    if mob_state ~= 0 then
        mobTx:Draw(mob_x, mob_y - mob_height)
    end
end

function onDestroy()
    if mobTx ~= nil then mobTx:Dispose(); mobTx = nil end
end
