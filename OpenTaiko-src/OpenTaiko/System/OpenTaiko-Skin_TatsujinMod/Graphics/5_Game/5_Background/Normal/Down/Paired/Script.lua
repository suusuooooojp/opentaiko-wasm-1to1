---@diagnostic disable: undefined-global
-- Paired Normal/Down dispatcher: reads SHARED "tats_bg_pair" set by song_loading
-- Preserves exact original logic & assets of ../0, ../Nijiro, ../Clouds, ../Dango, ../Miku, ../TaikoMatsuri

local min, max, sin, pi = math.min, math.max, math.sin, math.pi
local INV_255 = 1 / 255
local INV_255_92 = 0.92 / 255.0
local PAIRED_BG_KEY = "tats_bg_pair"

local factories = {}

-- Pair "0": Moshir Normal/Down/0
factories["0"] = function(pfx)
    local light_counter, light_opacity = 0, 0
    local clear_back_opacity, clear_back_x = 0, 0
    local clear_header_y, clear_footer_y = 0, 0
    local clear_scroll_up_x, clear_scroll_down_x = 0, 0
    local clear_scroll_up_y, clear_scroll_down_y = 0, 0
    local clear_cloud_scroll_left_x, clear_cloud_scroll_right_x = 0, 0
    local clear_koma_red_y, clear_koma_left_y, clear_koma_right_y, clear_koma_counter = 0, 0, 0, 0
    local clearAnimeState, clearInCounter = 0, 0
    local tx = {}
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
    return {
        clearIn = function(player)
            clearAnimeState = 1; clearInCounter = 0; clear_koma_counter = 0
        end,
        clearOut = function(player)
            clearAnimeState = 2; clearInCounter = 0.45
        end,
        onStart = function()
            tx = {}
            light_counter, light_opacity = 0, 0
            clear_back_opacity, clear_back_x = 0, 0
            clear_header_y, clear_footer_y = 0, 0
            clear_scroll_up_x, clear_scroll_down_x = 0, 0
            clear_scroll_up_y, clear_scroll_down_y = 0, 0
            clear_cloud_scroll_left_x, clear_cloud_scroll_right_x = 0, 0
            clear_koma_red_y, clear_koma_left_y, clear_koma_right_y, clear_koma_counter = 0, 0, 0, 0
            clearAnimeState, clearInCounter = 0, 0
            for _, name in ipairs({
                "Base.png", "Light.png", "Clear_Back.png",
                "Clear_Cloud_Header.png", "Clear_Cloud_Footer.png",
                "Clear_Scroll_Up.png", "Clear_Scroll_Down.png",
                "Clear_Cloud_Scroll_Left.png", "Clear_Cloud_Scroll_Right.png",
                "Clear_Koma_Red.png", "Clear_Koma_Left.png", "Clear_Koma_Right.png"
            }) do
                tx[name] = TEXTURE:CreateTextureSync(pfx .. name)
            end
        end,
        update = function(timestamp, state)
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
        end,
        draw = function(state)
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
            for i = 0, loopCount do tx["Clear_Back.png"]:Draw(clear_back_x + 1920 * i, 540) end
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
            if clear_koma_red_y < 180 then tx["Clear_Koma_Right.png"]:Draw(0, 540 + clear_koma_right_y) end
        end,
        onDestroy = function()
            for _, t in pairs(tx) do if t ~= nil then t:Dispose() end end
            tx = {}
        end,
    }
end

-- Pair "Clouds": Moshir Normal/Down/Clouds
factories["Clouds"] = function(pfx)
    local loopWidth, bgClearFade, lastOp, bgScrollX = 1920, 0, -1, 0
    local tx, layers = {}, {}
    return {
        clearIn = function(player) end,
        clearOut = function(player) end,
        onStart = function()
            tx = {
                down  = TEXTURE:CreateTextureSync(pfx .. "Down.png"),
                clear = TEXTURE:CreateTextureSync(pfx .. "Down_Clear.png"),
                s1    = TEXTURE:CreateTextureSync(pfx .. "Down_Scroll_1.png"),
                s2    = TEXTURE:CreateTextureSync(pfx .. "Down_Scroll_2.png"),
                s3    = TEXTURE:CreateTextureSync(pfx .. "Down_Scroll_3.png"),
                s4    = TEXTURE:CreateTextureSync(pfx .. "Down_Scroll_4.png"),
                s5    = TEXTURE:CreateTextureSync(pfx .. "Down_Scroll_5.png"),
            }
            layers = { tx.s1, tx.s2, tx.s3, tx.s4, tx.s5 }
            loopWidth = tx.down.Width
            bgClearFade, lastOp, bgScrollX = 0, -1, 0
        end,
        update = function(timestamp, state)
            local dt = fps.deltaTime
            if state.isClear[0] then bgClearFade = min(bgClearFade + 2000 * dt, 255)
            else bgClearFade = max(bgClearFade - 2000 * dt, 0) end
            bgScrollX = (bgScrollX + 100 * dt) % loopWidth
        end,
        draw = function(state)
            tx.down:Draw(0, 540)
            if bgClearFade > 0 then
                local op = bgClearFade * INV_255
                if op ~= lastOp then
                    lastOp = op
                    tx.clear:SetOpacity(op)
                    for j = 1, 5 do layers[j]:SetOpacity(op) end
                end
                tx.clear:Draw(0, 540)
                for i = 0, 2 do
                    for j = 5, 1, -1 do
                        layers[j]:Draw(loopWidth * i - ((bgScrollX * (6 - j)) % loopWidth), 540)
                    end
                end
            end
        end,
        onDestroy = function()
            for _, t in pairs(tx) do if t ~= nil then t:Dispose() end end
            tx, layers = {}, {}
        end,
    }
end

-- Pair "Miku": Normal/Down/Miku
factories["Miku"] = function(pfx)
    local loopWidth, bgClearFade, lastClearFade, bgScrollX = 1920, 0, -1, 0
    local downTx, scrollTx = nil, nil
    return {
        clearIn = function(player) end,
        clearOut = function(player) end,
        onStart = function()
            downTx = TEXTURE:CreateTextureSync(pfx .. "Down.png")
            scrollTx = TEXTURE:CreateTextureSync(pfx .. "Down_Scroll.png")
            bgClearFade, lastClearFade, bgScrollX = 0, -1, 0
        end,
        update = function(timestamp, state)
            local dt = fps.deltaTime
            if state.isClear[0] then bgClearFade = min(bgClearFade + (1200 * dt), 255)
            else bgClearFade = max(bgClearFade - (1200 * dt), 0) end
            bgScrollX = (bgScrollX + (95 * dt)) % loopWidth
        end,
        draw = function(state)
            downTx:Draw(0, 540)
            if bgClearFade > 0 then
                if bgClearFade ~= lastClearFade then
                    lastClearFade = bgClearFade
                    scrollTx:SetOpacity(bgClearFade * INV_255_92)
                end
                scrollTx:DrawRect(0, 540, bgScrollX, 0, 1920, 474)
            end
        end,
        onDestroy = function()
            if downTx ~= nil then downTx:Dispose(); downTx = nil end
            if scrollTx ~= nil then scrollTx:Dispose(); scrollTx = nil end
        end,
    }
end

-- Pair "TaikoClassic": Normal/Down/TaikoMatsuri
factories["TaikoClassic"] = function(pfx)
    local loopWidth, bgClearFade, lastClearFade, bgScrollX = 1920, 0, -1, 0
    local downTx, clearTx, scrollTx = nil, nil, nil
    return {
        clearIn = function(player) end,
        clearOut = function(player) end,
        onStart = function()
            downTx = TEXTURE:CreateTextureSync(pfx .. "Down.png")
            clearTx = TEXTURE:CreateTextureSync(pfx .. "Down_Clear.png")
            scrollTx = TEXTURE:CreateTextureSync(pfx .. "Down_Scroll.png")
            bgClearFade, lastClearFade, bgScrollX = 0, -1, 0
        end,
        update = function(timestamp, state)
            local dt = fps.deltaTime
            if state.isClear[0] then bgClearFade = min(bgClearFade + (1200 * dt), 255)
            else bgClearFade = max(bgClearFade - (1200 * dt), 0) end
            bgScrollX = (bgScrollX + (95 * dt)) % loopWidth
        end,
        draw = function(state)
            downTx:Draw(0, 540)
            if bgClearFade > 0 then
                if bgClearFade ~= lastClearFade then
                    lastClearFade = bgClearFade
                    local op = bgClearFade * INV_255
                    clearTx:SetOpacity(op)
                    scrollTx:SetOpacity(op * 0.9)
                end
                clearTx:Draw(0, 540)
                scrollTx:DrawRect(0, 540, bgScrollX, 0, 1920, 474)
            end
        end,
        onDestroy = function()
            if downTx ~= nil then downTx:Dispose(); downTx = nil end
            if clearTx ~= nil then clearTx:Dispose(); clearTx = nil end
            if scrollTx ~= nil then scrollTx:Dispose(); scrollTx = nil end
        end,
    }
end

local DIR_MAP = {
    ["0"] = "../0/",
    ["Clouds"] = "../Clouds/",
    ["Miku"] = "../Miku/",
    ["TaikoClassic"] = "../TaikoMatsuri/",
}

local activeKey = nil
local impl = nil

local function resolveKey()
    local ok, k = pcall(function() return SHARED:GetSharedString(PAIRED_BG_KEY) end)
    if ok and type(k) == "string" and factories[k] ~= nil then return k end
    return "0"
end

local function mount(key)
    if impl ~= nil then impl.onDestroy(); impl = nil end
    activeKey = key
    impl = factories[key](DIR_MAP[key])
    impl.onStart()
end

function clearIn(player)
    if impl ~= nil then impl.clearIn(player) end
end

function clearOut(player)
    if impl ~= nil then impl.clearOut(player) end
end

function onStart()
    mount(resolveKey())
end

function activate(state)
    local k = resolveKey()
    if k ~= activeKey or impl == nil then mount(k) end
end

function update(timestamp, state)
    if impl ~= nil then impl.update(timestamp, state) end
end

function draw(state)
    if impl ~= nil then impl.draw(state) end
end

function onDestroy()
    if impl ~= nil then impl.onDestroy(); impl = nil end
    activeKey = nil
end
