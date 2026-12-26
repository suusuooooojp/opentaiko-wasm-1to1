---@diagnostic disable: undefined-global
-- Moshir Normal/Down/0 (ported to OpenTaiko 0.7.0.20 Lua API)

local min, max = math.min, math.max
local INV_255 = 1 / 255

local light_counter = 0
local light_opacity = 0
local clear_back_opacity = 0
local clear_back_x = 0
local clear_header_y = 0
local clear_footer_y = 0
local clear_scroll_up_x = 0
local clear_scroll_down_x = 0
local clear_scroll_up_y = 0
local clear_scroll_down_y = 0
local clear_cloud_scroll_left_x = 0
local clear_cloud_scroll_right_x = 0
local clear_koma_red_y = 0
local clear_koma_left_y = 0
local clear_koma_right_y = 0
local clear_koma_counter = 0

local clearAnimeState = 0
local clearInCounter = 0
local tx = {}

function clearIn(player)
    clearAnimeState = 1
    clearInCounter = 0
    clear_koma_counter = 0
end

function clearOut(player)
    clearAnimeState = 2
    clearInCounter = 0.45
end

local function inAnime(value, in1)
    local in_base = min(value * 5, 1)
    return -in1 + in_base * in1
end

local function inAnimeBound(value, in1, in2)
    local res = inAnime(value, in1)
    if res == 0 then
        local b2 = min((value - 0.2) * 8, 1)
        b2 = (b2 < 0.75) and (b2 * 1.5) or (1 - (b2 - 0.75) * 4)
        res = res - b2 * in2
    end
    return res
end

function onStart()
    tx = {}
    for _, name in ipairs({
        "Base.png", "Light.png", "Clear_Back.png",
        "Clear_Cloud_Header.png", "Clear_Cloud_Footer.png",
        "Clear_Scroll_Up.png", "Clear_Scroll_Down.png",
        "Clear_Cloud_Scroll_Left.png", "Clear_Cloud_Scroll_Right.png",
        "Clear_Koma_Red.png", "Clear_Koma_Left.png", "Clear_Koma_Right.png"
    }) do
        tx[name] = TEXTURE:CreateTextureSync(name)
    end
end

function update(timestamp, state)
    local dt = fps.deltaTime
    light_counter = (light_counter + 5 * dt) % 1
    local lo = (light_counter < 0.5) and (light_counter * 2) or (1.0 - (light_counter - 0.5) * 2)
    light_opacity = 0.8 + lo / 5.0

    if clearAnimeState == 1 then
        clearInCounter = clearInCounter + dt
        clear_back_opacity = min(clearInCounter * 1800, 255)
        clear_back_x = 0
        clear_header_y = inAnime(clearInCounter, 120)
        clear_footer_y = inAnime(clearInCounter, -120)
        clear_scroll_up_x = 0
        clear_scroll_down_x = 0
        clear_scroll_up_y = inAnimeBound(clearInCounter, 240, 25)
        clear_scroll_down_y = inAnimeBound(clearInCounter, -240, -25)
        clear_cloud_scroll_left_x = -960 + min(clearInCounter * 3, 1) * 960
        clear_cloud_scroll_right_x = 960 - min(clearInCounter * 3, 1) * 960
        clear_koma_red_y = inAnimeBound(clearInCounter * 1.5 - 0.23, -380, -25)
        clear_koma_right_y = inAnimeBound(clearInCounter * 1.5 - 0.33, 380, 25)
        clear_koma_left_y = inAnimeBound(clearInCounter * 1.5 - 0.33, -380, -25)
        if clearInCounter > 0.45 then clearAnimeState = 3 end
    elseif clearAnimeState == 2 then
        clearInCounter = clearInCounter - dt
        clear_back_opacity = max(0, min(clearInCounter * 1800, 255))
        clear_header_y = inAnime(clearInCounter, 120)
        clear_footer_y = inAnime(clearInCounter, -120)
        clear_scroll_up_y = inAnimeBound(clearInCounter, 240, 25)
        clear_scroll_down_y = inAnimeBound(clearInCounter, -240, -25)
        clear_cloud_scroll_left_x = -960 + min(clearInCounter * 3, 1) * 960
        clear_cloud_scroll_right_x = 960 - min(clearInCounter * 3, 1) * 960
        clear_koma_red_y = inAnimeBound(clearInCounter * 1.5 - 0.23, -380, -25)
        clear_koma_right_y = inAnimeBound(clearInCounter * 1.5 - 0.33, 380, 25)
        clear_koma_left_y = inAnimeBound(clearInCounter * 1.5 - 0.33, -380, -25)
        if clearInCounter < 0 then clearAnimeState = 0 end
    elseif clearAnimeState == 3 then
        clear_back_opacity = 255
        clear_back_x = clear_back_x - 52 * dt; if clear_back_x < -1920 then clear_back_x = 0 end
        clear_scroll_up_x = clear_scroll_up_x - 90 * dt; if clear_scroll_up_x < -1920 then clear_scroll_up_x = 0 end
        clear_scroll_down_x = clear_scroll_down_x - 90 * dt; if clear_scroll_down_x < -1920 then clear_scroll_down_x = 0 end
        clear_cloud_scroll_left_x = clear_cloud_scroll_left_x - 55 * dt; if clear_cloud_scroll_left_x < -1920 then clear_cloud_scroll_left_x = 0 end
        clear_cloud_scroll_right_x = clear_cloud_scroll_right_x - 55 * dt; if clear_cloud_scroll_right_x < -1920 then clear_cloud_scroll_right_x = 0 end

        clear_koma_counter = (clear_koma_counter + dt * 0.9) % 1
        local kv = (clear_koma_counter < 0.75) and (clear_koma_counter / 0.75) or (1 - (clear_koma_counter - 0.75) * 4)
        clear_koma_red_y = kv * -45
        clear_koma_left_y = kv * -45
        clear_koma_right_y = kv * -45
    end
end

function draw(state)
    tx["Base.png"]:Draw(0, 540)

    local light = tx["Light.png"]
    light:SetBlendMode("add")
    light:SetOpacity(light_opacity)
    light:Draw(0, 540)
    light:SetBlendMode("normal")

    if clearAnimeState == 0 then return end

    local loopCount = (clearAnimeState == 1 or clearAnimeState == 2) and 0 or 1
    local op = clear_back_opacity * INV_255

    tx["Clear_Back.png"]:SetOpacity(op)
    for i = 0, loopCount do
        tx["Clear_Back.png"]:Draw(clear_back_x + 1920 * i, 540)
    end

    tx["Clear_Cloud_Header.png"]:SetOpacity(op)
    tx["Clear_Cloud_Header.png"]:Draw(0, 540 + clear_header_y)
    tx["Clear_Cloud_Footer.png"]:SetOpacity(op)
    tx["Clear_Cloud_Footer.png"]:Draw(0, 540 + clear_footer_y)

    for i = 0, loopCount do
        tx["Clear_Scroll_Up.png"]:Draw(clear_scroll_up_x + 1920 * i, 540 + clear_scroll_up_y)
        tx["Clear_Scroll_Down.png"]:Draw(clear_scroll_down_x + 1920 * i, 540 + clear_scroll_down_y)
        tx["Clear_Cloud_Scroll_Left.png"]:Draw(clear_cloud_scroll_left_x + 1920 * i, 540)
        tx["Clear_Cloud_Scroll_Right.png"]:Draw(clear_cloud_scroll_right_x + 1920 * i, 540)
    end

    tx["Clear_Koma_Red.png"]:Draw(0, 540 + clear_koma_red_y)
    tx["Clear_Koma_Left.png"]:Draw(0, 540 + clear_koma_left_y)
    if clear_koma_red_y < 180 then
        tx["Clear_Koma_Right.png"]:Draw(0, 540 + clear_koma_right_y)
    end
end

function onDestroy()
    for _, t in pairs(tx) do
        if t ~= nil then t:Dispose() end
    end
    tx = {}
end
