---@diagnostic disable: undefined-global
-- Paired Normal/Up dispatcher: reads SHARED "tats_bg_pair" set by song_loading
-- Preserves exact original logic & assets of ../0, ../1, ../Clouds, ../Dango, ../Miku, ../TaikoClassic

local min, max, sin, pi = math.min, math.max, math.sin, math.pi
local INV_255 = 1 / 255
local PAIRED_BG_KEY = "tats_bg_pair"

local factories = {}

-- Pair "0": Moshir Normal/Up/0
factories["0"] = function(pfx)
    local x, width = 0, 492
    local yPos = { 0, 804 }
    local animeCounter, animeCounter2, animeValue2, scroll_y = 0, 0, 0, 0
    local clearOpacity = { 0, 0 }
    local tx = {}
    local function loadTex(name) tx[name] = TEXTURE:CreateTextureSync(pfx .. name) end
    local function drawClear(name, px, py, op)
        local t = tx[name]; t:SetOpacity(op); t:Draw(px, py)
    end
    return {
        clearIn = function(player) end,
        clearOut = function(player) end,
        onStart = function()
            tx = {}
            x, animeCounter, animeCounter2, animeValue2, scroll_y = 0, 0, 0, 0, 0
            clearOpacity = { 0, 0 }
            for side = 1, 2 do
                loadTex("1st_" .. side .. "P.png")
                loadTex("2nd_" .. side .. "P.png")
                loadTex("3rd_0_" .. side .. "P.png")
                for i = 0, 2 do
                    loadTex("3rd_1_" .. i .. "_" .. side .. "P.png")
                    loadTex("3rd_2_" .. i .. "_" .. side .. "P.png")
                    loadTex("3rd_2_" .. i .. "_Alt_" .. side .. "P.png")
                    loadTex("3rd_3_" .. i .. "_" .. side .. "P.png")
                end
            end
            loadTex("1st_Clear.png")
            loadTex("2nd_Clear.png")
            loadTex("3rd_0_Clear.png")
            for i = 0, 2 do
                loadTex("3rd_1_" .. i .. "_Clear.png")
                loadTex("3rd_2_" .. i .. "_Clear.png")
                loadTex("3rd_2_" .. i .. "_Alt_Clear.png")
                loadTex("3rd_3_" .. i .. "_Clear.png")
            end
        end,
        update = function(timestamp, state)
            local dt = fps.deltaTime
            x = x - 90 * dt
            if x < -width * 3 then x = 0 end
            animeCounter = (animeCounter + 0.85 * dt) % 2
            scroll_y = (animeCounter < 1) and animeCounter or (2.0 - animeCounter)
            animeCounter2 = (animeCounter2 + 0.45 * dt) % 2
            animeValue2 = (animeCounter2 < 1) and animeCounter2 or max(1.5 - animeCounter2, 0)
            local n = min(state.playerCount, 2)
            for player = 1, n do
                if state.isClear[player - 1] then
                    clearOpacity[player] = min(clearOpacity[player] + 1000 * dt, 255)
                else
                    clearOpacity[player] = max(clearOpacity[player] - 1000 * dt, 0)
                end
            end
        end,
        draw = function(state)
            local move_3rd = min(animeValue2 * 10, 1) * 150
            local move_3rd_r = (1.0 - min(animeValue2 * ((animeCounter2 < 1) and 4 or 5), 1)) * 150
            local n = min(state.playerCount, 2)
            for player = 1, n do
                local side = (player == 1 and state.p1IsBlue) and 2 or player
                local y_1st = yPos[player]
                local y_2nd = y_1st - 26 + scroll_y * 20
                local y_3rd = y_1st - 26 + scroll_y * 15
                local op = clearOpacity[player] * INV_255
                for i = 0, 15 do
                    local bx = x + width * i
                    tx["1st_" .. side .. "P.png"]:Draw(bx, y_1st)
                    tx["2nd_" .. side .. "P.png"]:Draw(bx, y_2nd)
                    if move_3rd_r == 150 then
                        tx["3rd_0_" .. side .. "P.png"]:Draw(bx, y_3rd)
                    elseif i % 3 == 0 then
                        if move_3rd_r <= 120 then tx["3rd_1_2_" .. side .. "P.png"]:Draw(bx - move_3rd_r, y_3rd) end
                        if move_3rd <= 80 then tx["3rd_1_1_" .. side .. "P.png"]:Draw(bx - move_3rd, y_3rd) end
                        tx["3rd_1_0_" .. side .. "P.png"]:Draw(bx, y_3rd)
                    elseif i % 3 == 1 then
                        if move_3rd_r <= 80 then tx["3rd_2_2_" .. side .. "P.png"]:Draw(bx, y_3rd + move_3rd_r)
                        elseif move_3rd_r <= 120 then tx["3rd_2_2_Alt_" .. side .. "P.png"]:Draw(bx, y_3rd + move_3rd_r) end
                        if move_3rd <= 80 then tx["3rd_2_1_" .. side .. "P.png"]:Draw(bx, y_3rd + move_3rd) end
                        tx["3rd_2_0_" .. side .. "P.png"]:Draw(bx, y_3rd)
                    else
                        if move_3rd_r <= 120 then tx["3rd_3_2_" .. side .. "P.png"]:Draw(bx + move_3rd_r, y_3rd) end
                        if move_3rd <= 80 then tx["3rd_3_1_" .. side .. "P.png"]:Draw(bx + move_3rd, y_3rd) end
                        tx["3rd_3_0_" .. side .. "P.png"]:Draw(bx, y_3rd)
                    end
                    if op > 0 then
                        drawClear("1st_Clear.png", bx, y_1st, op)
                        drawClear("2nd_Clear.png", bx, y_2nd, op)
                        if move_3rd_r == 150 then
                            drawClear("3rd_0_Clear.png", bx, y_3rd, op)
                        elseif i % 3 == 0 then
                            if move_3rd_r <= 120 then drawClear("3rd_1_2_Clear.png", bx - move_3rd_r, y_3rd, op) end
                            if move_3rd <= 80 then drawClear("3rd_1_1_Clear.png", bx - move_3rd, y_3rd, op) end
                            drawClear("3rd_1_0_Clear.png", bx, y_3rd, op)
                        elseif i % 3 == 1 then
                            if move_3rd_r <= 80 then drawClear("3rd_2_2_Clear.png", bx, y_3rd + move_3rd_r, op)
                            elseif move_3rd_r <= 120 then drawClear("3rd_2_2_Alt_Clear.png", bx, y_3rd + move_3rd_r, op) end
                            if move_3rd <= 80 then drawClear("3rd_2_1_Clear.png", bx, y_3rd + move_3rd, op) end
                            drawClear("3rd_2_0_Clear.png", bx, y_3rd, op)
                        else
                            if move_3rd_r <= 120 then drawClear("3rd_3_2_Clear.png", bx + move_3rd_r, y_3rd, op) end
                            if move_3rd <= 80 then drawClear("3rd_3_1_Clear.png", bx + move_3rd, y_3rd, op) end
                            drawClear("3rd_3_0_Clear.png", bx, y_3rd, op)
                        end
                    end
                end
            end
        end,
        onDestroy = function()
            for _, t in pairs(tx) do if t ~= nil then t:Dispose() end end
            tx = {}
        end,
    }
end

-- Pair "Clouds": Moshir Normal/Up/Clouds
factories["Clouds"] = function(pfx)
    local loopWidth, loopHeight = 648, 280
    local bgScrollX, bgScrollX2 = 0, 0
    local bgClearFade = { 0, 0, 0, 0, 0 }
    local animeCounter1, animeCounter2 = 0, 0
    local tx = {}
    local function drawUp3rdClear(x, y, op)
        if animeCounter2 >= 1 or op <= 0 then return end
        local move = (animeCounter2 - 0.5) * 800
        local t = tx["Clear_Up_3rd.png"]
        t:SetOpacity(op); t:SetRotation(45); t:Draw(x - move, y + move); t:SetRotation(0)
    end
    local function drawPlayerBand(sidePrefix, y, op)
        local bobY = sin(animeCounter1 * pi) * 10
        tx[sidePrefix .. "1st.png"]:DrawRect(0, y, bgScrollX, 0, 1920, loopHeight)
        tx[sidePrefix .. "3rd.png"]:DrawRect(0, y + bobY, bgScrollX, 0, 1920, 349)
        if op > 0 then
            local c1, c2 = tx["Clear_Up_1st.png"], tx["Clear_Up_2nd.png"]
            c1:SetOpacity(op); c2:SetOpacity(op)
            c1:DrawRect(0, y, bgScrollX, 0, 1920, loopHeight)
            c2:DrawRect(0, y + bobY, bgScrollX, 0, 1920, 349)
            for i = 0, 5 do
                drawUp3rdClear((loopWidth * 2 * i) - bgScrollX2, y, op)
            end
        end
    end
    return {
        clearIn = function(player) end,
        clearOut = function(player) end,
        onStart = function()
            tx = {}
            bgScrollX, bgScrollX2, animeCounter1, animeCounter2 = 0, 0, 0, 0
            bgClearFade = { 0, 0, 0, 0, 0 }
            for _, name in ipairs({
                "1P_Up_1st.png", "2P_Up_1st.png", "1P_Up_3rd.png", "2P_Up_3rd.png",
                "Clear_Up_1st.png", "Clear_Up_2nd.png", "Clear_Up_3rd.png"
            }) do
                tx[name] = TEXTURE:CreateTextureSync(pfx .. name)
            end
            loopWidth = tx["1P_Up_1st.png"].Width
            loopHeight = tx["1P_Up_1st.png"].Height
        end,
        update = function(timestamp, state)
            local dt = fps.deltaTime
            bgScrollX = (bgScrollX + 59 * dt) % loopWidth
            bgScrollX2 = (bgScrollX2 + 100 * dt) % (loopWidth * 2)
            animeCounter1 = animeCounter1 + 0.5 * dt
            animeCounter2 = (animeCounter2 + dt) % 2
            for player = 0, state.playerCount - 1 do
                local idx = player + 1
                if state.isClear[player] then
                    bgClearFade[idx] = min((bgClearFade[idx] or 0) + 2000 * dt, 255)
                else
                    bgClearFade[idx] = max((bgClearFade[idx] or 0) - 2000 * dt, 0)
                end
            end
        end,
        draw = function(state)
            local pc = state.playerCount
            if pc == 1 then
                drawPlayerBand(state.p1IsBlue and "2P_Up_" or "1P_Up_", 0, bgClearFade[1] * INV_255)
            elseif pc == 2 then
                drawPlayerBand("1P_Up_", 0, bgClearFade[1] * INV_255)
                drawPlayerBand("2P_Up_", 804, bgClearFade[2] * INV_255)
            elseif pc == 3 then
                local c1, c2 = tx["Clear_Up_1st.png"], tx["Clear_Up_2nd.png"]
                c1:SetOpacity(1); c2:SetOpacity(1)
                c1:DrawRect(0, 0, bgScrollX, 0, 1920, 288)
                c1:DrawRect(0, 804, bgScrollX, 0, 1920, 288)
                c2:DrawRect(0, 804 + sin(animeCounter1 * pi) * 10, bgScrollX, 0, 1920, 349)
                for i = 0, 5 do drawUp3rdClear((loopWidth * 2 * i) - bgScrollX2, 804, 1) end
            elseif pc == 4 then
                local c1 = tx["Clear_Up_1st.png"]
                c1:SetOpacity(1)
                c1:DrawRect(0, 0, bgScrollX, 0, 1920, 1080)
            end
        end,
        onDestroy = function()
            for _, t in pairs(tx) do if t ~= nil then t:Dispose() end end
            tx = {}
        end,
    }
end

-- Pair "Miku": Normal/Up/Miku
factories["Miku"] = function(pfx)
    local bgScrollX, clrScrollX = 0, 0
    local bgLoopW, clrLoopW = 2960, 1920
    local clearFade = { 0, 0 }
    local lastClearOp = -1
    local upTx, clrTx = nil, nil
    return {
        clearIn = function(player) end,
        clearOut = function(player) end,
        onStart = function()
            upTx = TEXTURE:CreateTextureSync(pfx .. "Up.png")
            clrTx = TEXTURE:CreateTextureSync(pfx .. "Up_Clear.png")
            upTx:SetOpacity(1.0)
            bgLoopW = upTx.Width
            clrLoopW = clrTx.Width
            bgScrollX, clrScrollX, lastClearOp = 0, 0, -1
            clearFade = { 0, 0 }
        end,
        update = function(timestamp, state)
            local dt = fps.deltaTime
            local step = dt * 55
            bgScrollX = (bgScrollX + step) % bgLoopW
            clrScrollX = (clrScrollX + step) % clrLoopW
            for player = 0, min(state.playerCount, 2) - 1 do
                local idx = player + 1
                if state.isClear[player] then
                    clearFade[idx] = min(clearFade[idx] + (1500 * dt), 255)
                else
                    clearFade[idx] = max(clearFade[idx] - (1500 * dt), 0)
                end
            end
        end,
        draw = function(state)
            local count = min(state.playerCount, 2)
            for player = 0, count - 1 do
                local y = (player == 1) and 804 or 0
                upTx:DrawRect(0, y, bgScrollX, 0, 1920, 288)
                local fade = clearFade[player + 1]
                if fade > 0 then
                    local op = fade * INV_255
                    if op ~= lastClearOp then
                        lastClearOp = op
                        clrTx:SetOpacity(op)
                    end
                    clrTx:DrawRect(0, y, clrScrollX, 0, 1920, 288)
                end
            end
        end,
        onDestroy = function()
            if upTx ~= nil then upTx:Dispose(); upTx = nil end
            if clrTx ~= nil then clrTx:Dispose(); clrTx = nil end
        end,
    }
end

-- Pair "TaikoClassic": Normal/Up/TaikoClassic
factories["TaikoClassic"] = function(pfx)
    local bgLoopWidth, fgLoopWidth, padY = 320, 960, 32
    local bgScrollX, fgScrollX, bobTimer, bobClouds = 0, 0, 0, 0
    local clearOpacity = { 0, 0 }
    local tx, variants = {}, {}
    local function makeVariant(name)
        local bg = TEXTURE:CreateTextureSync(pfx .. "BG_" .. name .. ".png")
        local st = TEXTURE:CreateTextureSync(pfx .. "Star_" .. name .. ".png")
        local c1 = TEXTURE:CreateTextureSync(pfx .. "Cloud1_" .. name .. ".png")
        local c2 = TEXTURE:CreateTextureSync(pfx .. "Cloud2_" .. name .. ".png")
        tx[#tx + 1] = bg; tx[#tx + 1] = st; tx[#tx + 1] = c1; tx[#tx + 1] = c2
        return { bg = bg, st = st, c1 = c1, c2 = c2, lastOp = -1 }
    end
    local function drawVariant(v, yPos, h, opacity)
        if opacity ~= nil and v.lastOp ~= opacity then
            v.lastOp = opacity
            v.bg:SetOpacity(opacity); v.st:SetOpacity(opacity)
            v.c1:SetOpacity(opacity); v.c2:SetOpacity(opacity)
        end
        local cloudY = padY - bobClouds
        v.bg:DrawRect(0, yPos, bgScrollX, 0, 1920, h)
        v.st:DrawRect(0, yPos, fgScrollX, padY, 1920, h)
        v.c1:DrawRect(0, yPos, fgScrollX, cloudY, 1920, h)
        v.c2:DrawRect(0, yPos, fgScrollX, cloudY, 1920, h)
    end
    return {
        clearIn = function(player) end,
        clearOut = function(player) end,
        onStart = function()
            tx, variants = {}, {}
            variants.Red = makeVariant("Red")
            variants.Blue = makeVariant("Blue")
            variants.Clear = makeVariant("Clear")
            bgLoopWidth = variants.Red.bg.Width
            fgLoopWidth = variants.Red.st.Width
            bgScrollX, fgScrollX, bobTimer, bobClouds = 0, 0, 0, 0
            clearOpacity = { 0, 0 }
        end,
        update = function(timestamp, state)
            local dt = fps.deltaTime
            bgScrollX = (bgScrollX + (dt * 40)) % bgLoopWidth
            fgScrollX = (fgScrollX + (dt * 68)) % fgLoopWidth
            bobTimer = (bobTimer + dt) % 2.0
            bobClouds = sin(bobTimer * pi) * 14
            local fadeStep = 2000 * dt
            if state.isClear[0] then clearOpacity[1] = min(clearOpacity[1] + fadeStep, 255)
            else clearOpacity[1] = max(clearOpacity[1] - fadeStep, 0) end
            if state.playerCount == 2 then
                if state.isClear[1] then clearOpacity[2] = min(clearOpacity[2] + fadeStep, 255)
                else clearOpacity[2] = max(clearOpacity[2] - fadeStep, 0) end
            end
        end,
        draw = function(state)
            local pc = state.playerCount
            if pc == 1 then
                local c1 = clearOpacity[1]
                if c1 < 255 then drawVariant(state.p1IsBlue and variants.Blue or variants.Red, 0, 288, 1.0) end
                if c1 > 0 then drawVariant(variants.Clear, 0, 288, c1 * INV_255) end
            elseif pc == 2 then
                local c1, c2 = clearOpacity[1], clearOpacity[2]
                if c1 < 255 then drawVariant(variants.Red, 0, 288, 1.0) end
                if c1 > 0 then drawVariant(variants.Clear, 0, 288, c1 * INV_255) end
                if c2 < 255 then drawVariant(variants.Blue, 804, 288, 1.0) end
                if c2 > 0 then drawVariant(variants.Clear, 804, 288, c2 * INV_255) end
            elseif pc == 3 then
                drawVariant(variants.Clear, 804, 288, 1.0)
            elseif pc == 4 then
                local vc = variants.Clear
                if vc.lastOp ~= 1.0 then
                    vc.lastOp = 1.0
                    vc.bg:SetOpacity(1.0); vc.st:SetOpacity(1.0)
                    vc.c1:SetOpacity(1.0); vc.c2:SetOpacity(1.0)
                end
                vc.bg:DrawRect(0, 0, bgScrollX, 0, 1920, 1080)
            end
        end,
        onDestroy = function()
            for i = 1, #tx do if tx[i] ~= nil then tx[i]:Dispose() end end
            tx, variants = {}, {}
        end,
    }
end

local DIR_MAP = {
    ["0"] = "../0/",
    ["Clouds"] = "../Clouds/",
    ["Miku"] = "../Miku/",
    ["TaikoClassic"] = "../TaikoClassic/",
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
