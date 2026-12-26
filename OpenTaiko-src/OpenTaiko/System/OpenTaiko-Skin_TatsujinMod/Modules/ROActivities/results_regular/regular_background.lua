---@diagnostic disable: undefined-global, undefined-field
-- results_regular background, by player count and clear state.

local Bg = {}

local DIR = "Textures/Background/"
local AI_DIR = "Textures/AIBattle/"
local W, H = 1920, 1080
local NOKON_X, NOKON_Y = 1292, 532
local NOKON_TAIL_X, NOKON_TAIL_Y = 1840, 970
local NOKON_FPS = 14
local NOKON_LANGS = { ja = true, zh = true, fr = true }

local RED, YELLOW, GREEN, BLUE = { 255, 122, 162 }, { 255, 224, 122 }, { 179, 255, 202 }, { 122, 220, 255 }

-- { x, y, scale, rotation, speed, color }
local CONFETTI_1 = {
    { 190, 720, 1, 67, 1, RED }, { 380, 165, 0.9, 300, 1.23, YELLOW }, { 570, 989, 0.6, 40, -0.876, BLUE },
    { 760, 455, 0.9, 90, 1.25, GREEN }, { 950, 699, 0.5, 150, -1.06, YELLOW }, { 1140, 1, 0.8, 0, 1.43, GREEN },
    { 1330, 345, 0.4, 88, 1.123, RED }, { 1520, 960, 0.7, 888, -0.888, BLUE },
}
local CONFETTI_2 = {
    { 0, 280, 0.5, 256, 1.57, BLUE }, { 320, 500, 0.67, 0, -1.2, GREEN }, { 640, 1, 0.4, 150, 0.75, YELLOW },
    { 960, 120, 0.6, 80, 0.88, RED }, { 1280, 600, 0.5, 300, 1.1, YELLOW }, { 1600, 360, 0.66, 100, 0.81, GREEN },
    { 1920, 888, 0.888, 88, -0.888, BLUE },
}
-- { x, y, scale, rotation, speed }
local PARTICLE_1 = {
    { 150, 600, 0.8, 200, 1.1 }, { 573, 240, 0.88, 500, -1.6 }, { 888, 980, 0.6, 69, 1.2 },
    { 1000, 500, 0.9, 400, 0.8 }, { 1400, 100, 0.7, 800, 1.0 }, { 1700, 888, 0.888, 420, -0.888 },
}
local PARTICLE_2 = {
    { 400, 888, 0.75, 40, -1.1 }, { 700, 420, 0.81, 120, 0.9 }, { 1200, 700, 0.8, 200, -1.3 },
    { 1600, 246, 0.6, 88, -0.81 }, { 1850, 573, 0.7, 270, 1.2 },
}
-- { x, y, first ms }, every 10 s
local DROPS = { { 200, 300, 3000 }, { 1700, 400, 6000 }, { 1000, 900, 9000 } }

local CLOUD_W, CLOUD_H = 1200, 360
local MOSHIR_CLOUDS = {
    { 963, 303, 225 }, { 918, 636, 180 }, { 978, 954, 270 }, { 1722, 795, 90 },
    { 1770, 954, 135 }, { 168, 954, 225 }, { 12, 153, 180 }, { 1632, 78, 75 },
    { 1650, 162, 67 }, { 48, 489, 180 }, { 618, 966, 270 },
}
local WORK_POS = {
    [1] = { { 1200, 652 }, { 1350, 277 }, { 1740, 390 } }, -- open right side
    [2] = { { 720, 652 },  { 570, 277 },  { 180, 390 } },  -- open left side (1P right-slide)
}
local WORK_STAMPS = { 1000, 2000, 3000 }
local BG_SHINE_X = {
    [1] = { 1327, 1882, 1087, 1335, 1737, 1710 }, -- open right side
    [2] = { 592,  37,   832,  585,  183,  210  }, -- open left side (1P right-slide)
}
local BG_SHINE_Y = { 975, 607, 967, 630, 303, 877 }
local BG_SHINE_SCALE = { 0.44, 0.6, 0.4, 0.15, 0.35, 0.6 }

local tx = {}
local style = 0                 -- 0 1P, 1 1P on the 2P side, 2-5 player count
local cleared = {}
local players = 1
local ai, aiWin = false, false
local nokon = { style = 0, t = 0, result = 0 }
local c = {}                    -- the moving parts, in px or frames
local fade = 0                  -- 0 to 255, from the clear on
local clearAtMs = 10275

-- sky, clouds and frame sets by side: 1 the 1P side, 2 the 2P side, 3 three to five players
local SETS = {
    { "Sky_1P", "Clouds_1P", "Clouds_Small_1P", "Frame_1P" },
    { "Sky_2P", "Clouds_2P", "Clouds_Small_2P", "Frame_2P" },
    { "Sky_4P", "Clouds_4P", "Clouds_Small_4P" },
}

local function rect(t, x, y, rx, ry, rw, rh)
    if t ~= nil then t:DrawRect(x, y, rx, ry, rw, rh) end
end

local function loadSet(load, n)
    local s = {}
    for i, name in ipairs(SETS[n]) do s[i] = load(DIR .. name .. ".png") end
    tx["set" .. n] = s
end

function Bg.load(info, load)
    tx, c, fade = {}, {}, 0
    ai = info.IsAIBattle
    if ai then
        aiWin = info:IsCleared(0)
        tx.win = load(AI_DIR .. "Background_Win.png")
        tx.lose = load(AI_DIR .. "Background_Lose.png")
        tx.gradation = load(AI_DIR .. "Background_Gradation.png")
        return
    end
    players = math.max(1, info.PlayerCount)
    cleared = {}
    for p = 0, players - 1 do cleared[p] = info:IsCleared(p) end
    if players >= 3 then
        style = players
        loadSet(load, 3)
    elseif players == 2 then
        style = 2
        loadSet(load, 1)
        loadSet(load, 2)
    else
        style = (info.PlayerSide == 1) and 1 or 0
        loadSet(load, style + 1)
    end
    tx.confetti1 = load(DIR .. "Clear/Confetti_1.png")
    tx.confetti2 = load(DIR .. "Clear/Confetti_2.png")
    tx.skyFail = load(DIR .. "Sky_Fail.png")
    tx.fail = {}
    for i, name in ipairs({ "Rain_1", "Rain_2", "Storm_1", "Storm_2", "Storm_3", "Storm_4" }) do
        tx.fail[i] = load(DIR .. "Fail/" .. name .. ".png")
    end
    tx.particle1 = load(DIR .. "Particle_1.png")
    tx.particle2 = load(DIR .. "Particle_2.png")
    tx.drop = load(DIR .. "Drop.png")
    if players <= 2 then
        tx.skyClear = load(DIR .. "Background_1.png")
        tx.mountains = {
            [0] = load(DIR .. "Background_Mountain_0.png"),
            [1] = load(DIR .. "Background_Mountain_1.png"),
            [2] = load(DIR .. "Background_Mountain_2.png"),
            [3] = load(DIR .. "Background_Mountain_3.png"),
        }
        tx.cloudNijiro = load(DIR .. "Cloud.png")
        tx.work = {
            [0] = load(DIR .. "Work/0.png"),
            [1] = load(DIR .. "Work/1.png"),
            [2] = load(DIR .. "Work/2.png"),
        }
        tx.shine = load("Textures/Shine.png")
    end
    nokon = { style = 0, t = 0, result = 0 }
    if style == 3 or style == 5 then
        local lang = "en"
        pcall(function() lang = LANG:GetLanguageId() end)
        if not NOKON_LANGS[lang] then lang = "en" end
        local count = 0
        for p = 0, players - 1 do if cleared[p] then count = count + 1 end end
        -- 3 all cleared, 2 two or more, 1 fewer
        local folder, frames
        if count == players then nokon.style, folder, frames = 3, "Result_Great", 2
        elseif count >= 2 then nokon.style, folder, frames = 2, "Result_Good", 5
        else nokon.style, folder, frames = 1, "Result_Bad", 5 end
        nokon.idle, nokon.react = {}, {}
        for i = 0, 5 do nokon.idle[i] = load(DIR .. "Nokon/Idle/" .. lang .. "/" .. i .. ".png") end
        for i = 0, frames - 1 do nokon.react[i] = load(DIR .. "Nokon/" .. folder .. "/" .. lang .. "/" .. i .. ".png") end
        nokon.tail = load(DIR .. "Nokon/Tail.png")
    end
    clearAtMs = 10275
    for _, k in ipairs({ "confetti", "cloud", "rain1", "rain2", "storm", "mountainT", "workMs" }) do c[k] = 0 end
end

-- dt in seconds; from clearAt ms on, the clear's layer fades in and Nokon reacts
function Bg.update(dt, clock, clearAt)
    if ai then return end
    clearAtMs = clearAt or clearAtMs
    c.confetti = c.confetti + dt * 108
    c.cloud = c.cloud + dt * 50
    c.rain1 = c.rain1 + dt * 550
    c.rain2 = c.rain2 + dt * 405
    c.storm = c.storm + dt * 50
    nokon.t = nokon.t + dt * NOKON_FPS
    if clock >= clearAtMs then
        fade = math.min(255, fade + dt * 510)
        c.mountainT = math.min(515, (c.mountainT or 0) + dt * 333)
        c.workMs = ((c.workMs or 0) + dt * 1000) % 4000
        nokon.result = nokon.result + dt * NOKON_FPS
    else
        c.mountainT = 0
    end
end

local function drawSky(x, y, rx, rw, n)
    local s = tx["set" .. n]
    if s == nil then return end
    rect(s[1], x, y, rx, 0, rw, H)
    rect(s[2], x, y, rx + c.cloud, 0, rw, H)
    rect(s[3], x, y, rx + c.cloud * 1.6, 0, rw, H)
    rect(s[4], x, y, rx, 0, rw, H)
end

local function drawFail(x, rw)
    local f = tx.fail
    rect(tx.skyFail, x, 0, x, 0, rw, H)
    rect(f[1], x, 0, x + c.rain1, -c.rain1 * 1.5, rw, H)
    rect(f[2], x, 0, x + c.rain2, -c.rain2 * 1.5, rw, H)
    rect(f[6], x, 0, x + c.storm * 0.7, 0, rw, H)
    rect(f[5], x, 0, x + c.storm * 0.8, 0, rw, H)
    rect(f[4], x, 0, x + c.storm * 0.9, 0, rw, H)
    rect(f[3], x, 0, x + c.storm, 0, rw, H)
end

-- y loops over 1400 px, k: fall speed
local function drawConfetti(t, list, k)
    if t == nil then return end
    for _, e in ipairs(list) do
        local x, y0, s, rot, v, col = e[1], e[2], e[3], e[4], e[5], e[6]
        t:SetScale(s * math.abs(math.sin(c.confetti * v / 108)), s)
        t:SetRotation(c.confetti * v + rot)
        t:SetColor(col[1] / 255, col[2] / 255, col[3] / 255)
        t:DrawAtAnchor(x, ((c.confetti * k + y0) % 1400) - 200, "center")
    end
end

local function drawClear()
    drawConfetti(tx.confetti2, CONFETTI_2, 0.7)
    drawConfetti(tx.confetti1, CONFETTI_1, 1)
end

-- rising, k: speed
local function drawParticles(t, list, k)
    if t == nil then return end
    for _, e in ipairs(list) do
        t:SetScale(e[3], e[3])
        t:SetRotation(c.confetti * e[5] + e[4])
        t:DrawAtAnchor(e[1], ((-c.confetti * k + e[2]) % -1400) + 1200, "center")
    end
end

local function drawNokon()
    if nokon.result == 0 then
        local t = nokon.idle[math.floor(nokon.t) % 6]
        if t ~= nil then t:Draw(NOKON_X, NOKON_Y) end
        return
    end
    local t
    if nokon.style >= 2 then
        if nokon.tail ~= nil then
            nokon.tail:SetRotation(math.sin(nokon.result / (NOKON_FPS / 4)) * 10)
            nokon.tail:DrawAtAnchor(NOKON_TAIL_X, NOKON_TAIL_Y, "center")
        end
        t = nokon.react[(math.floor(nokon.result) % 28 == 0) and 0 or 1]
    else
        t = nokon.react[math.min(math.floor(nokon.result), 4)]
    end
    if t ~= nil then t:Draw(NOKON_X, NOKON_Y) end
end

local function allCleared()
    for p = 0, players - 1 do if not cleared[p] then return false end end
    return true
end

local function mountainScaleAt(isClr, clock)
    if not (isClr and clock >= clearAtMs) then return 1.0 end
    local t = c.mountainT or 0
    if t <= 90 then return 1.0 - math.sin(t * math.pi / 180) * 0.18
    elseif t <= 225 then return 0.82 + math.sin((t - 90) / 1.5 * math.pi / 180) * 0.58
    elseif t <= 245 then return 1.4
    elseif t <= 335 then return 0.9 + math.sin((t - 155) * math.pi / 180) * 0.5
    elseif t <= 515 then return 0.9 + math.sin((t - 335) * math.pi / 180) * 0.4
    end
    return 0.9
end

local function drawMoshirClouds(clock, baseRow, isClr, xMin, xMax)
    local cl = tx.cloudNijiro
    if cl == nil then return end
    local clrPhase = (isClr and clock >= clearAtMs)
    local clearFade = clrPhase and math.min(1, math.max(0, (clock - clearAtMs) / 255)) or 0
    local clearVal = clrPhase and (((clock - clearAtMs) % 10000) / 10000) or 0
    local clearPulse = clrPhase and math.min(math.sin(clearVal * math.pi) * (1000 / 255), 1) or 0

    for i = 0, #MOSHIR_CLOUDS - 1 do
        local m = MOSHIR_CLOUDS[i + 1]
        if m[1] >= xMin and m[1] <= xMax then
            local move = m[3] * ((clock % 10000) / 10000)
            local baseOp = 1 - clearFade
            if baseOp > 0 then
                cl:SetOpacity(baseOp)
                cl:DrawRectAtAnchor(m[1] - move, m[2], CLOUD_W * i, CLOUD_H * baseRow, CLOUD_W, CLOUD_H, "center")
            end
            if clrPhase then
                local clrOp = math.max(0, math.min(1, clearFade + clearPulse - 1))
                if clrOp > 0 then
                    local clearMove = m[3] * clearVal
                    cl:SetOpacity(clrOp)
                    cl:DrawRectAtAnchor(m[1] - clearMove, m[2], CLOUD_W * i, CLOUD_H, CLOUD_W, CLOUD_H, "center")
                end
            end
        end
    end
    cl:SetOpacity(1)
end

local function drawFireworks(clock, sideIdx)
    if tx.work == nil or clock < clearAtMs then return end
    local posList = WORK_POS[sideIdx]
    local elapsed = clock - clearAtMs
    for i = 0, 2 do
        local wt = tx.work[i]
        if wt ~= nil then
            local op, sc = 0, 0.6
            if elapsed <= 1000 then
                if elapsed <= 255 then
                    op = elapsed / 255
                    sc = 0.6 * (elapsed / 225)
                else
                    op = math.max(0, (510 - (elapsed - 255)) / 255)
                end
            else
                local dt = (c.workMs or 0) - WORK_STAMPS[i + 1]
                if dt <= 255 then
                    op = math.max(0, dt / 255)
                    sc = 0.6 * math.max(0, dt / 225)
                else
                    op = math.max(0, (510 - (dt - 255)) / 510)
                end
            end
            if op > 0 and sc > 0 then
                wt:SetOpacity(math.min(1, op))
                wt:SetScale(sc, sc)
                wt:DrawAtAnchor(posList[i + 1][1], posList[i + 1][2], "center")
                wt:SetScale(1, 1)
                wt:SetOpacity(1)
            end
        end
    end
end

-- clock: ms since the result started, for the drops
function Bg.draw(clock)
    if ai then
        local t = aiWin and tx.win or tx.lose
        if t ~= nil then t:Draw(0, 0) end
        if tx.gradation ~= nil then tx.gradation:Draw(0, 0) end
        return
    end
    local o = fade / 255
    for _, t in pairs({ tx.skyFail, tx.confetti1, tx.confetti2 }) do
        if t ~= nil then t:SetOpacity(o) end
    end
    for _, t in pairs(tx.fail) do
        if t ~= nil then t:SetOpacity(o) end
    end
    if style <= 1 then
        local s = tx["set" .. (style + 1)]
        local isClr = cleared[0]
        local clrAnim = (isClr and clock >= clearAtMs) and math.min(1, math.max(0, (clock - clearAtMs) * 3 / 255)) or 0
        if s ~= nil then rect(s[1], 0, 0, 0, 0, W, H) end
        if isClr and clrAnim > 0 and tx.skyClear ~= nil then
            tx.skyClear:SetOpacity(clrAnim)
            tx.skyClear:Draw(0, 0)
            tx.skyClear:SetOpacity(1)
        elseif not isClr then
            drawFail(0, W)
        end

        -- Use left mountain (2/3) when 1P slides right, right mountain (0/1) when 1P is on 2P side
        local mIdx = (style == 0) and 2 or 0
        local mBase = tx.mountains and tx.mountains[mIdx]
        local mClr = tx.mountains and tx.mountains[mIdx + 1]
        local mScale = mountainScaleAt(isClr, clock)
        local my = -((mScale - 1.0) * H)
        if mBase ~= nil and (1 - clrAnim) > 0 then
            mBase:SetOpacity(1 - clrAnim)
            mBase:SetScale(1.0, mScale)
            mBase:Draw(0, my)
            mBase:SetScale(1.0, 1.0)
            mBase:SetOpacity(1)
        end
        if mClr ~= nil and clrAnim > 0 then
            mClr:SetOpacity(clrAnim)
            mClr:SetScale(1.0, mScale)
            mClr:Draw(0, my)
            mClr:SetScale(1.0, 1.0)
            mClr:SetOpacity(1)
        end

        drawMoshirClouds(clock, (style == 1) and 2 or 0, isClr, 0, W)
        if isClr then
            if tx.shine ~= nil and clock >= clearAtMs then
                local st = (clock - clearAtMs) % 1000
                local q = st % 500
                local xs = BG_SHINE_X[(style == 0) and 2 or 1]
                for i = 1, 6 do
                    local op
                    if (i <= 2 and st >= 500) or (i > 2 and st < 500) then op = 0
                    elseif q >= 100 and q <= 400 then op = 1
                    else op = math.min(q, 500 - q) / 100 end
                    if op > 0 then
                        tx.shine:SetOpacity(op)
                        tx.shine:SetScale(BG_SHINE_SCALE[i], BG_SHINE_SCALE[i])
                        tx.shine:DrawAtAnchor(xs[i], BG_SHINE_Y[i], "center")
                    end
                end
                tx.shine:SetScale(1, 1)
                tx.shine:SetOpacity(1)
            end
            drawFireworks(clock, (style == 0) and 2 or 1)
            drawClear()
        end
        if s ~= nil then rect(s[4], 0, 0, 0, 0, W, H) end
    elseif style == 2 then
        local s1, s2 = tx.set1, tx.set2
        local c1 = (cleared[0] and clock >= clearAtMs) and math.min(1, math.max(0, (clock - clearAtMs) * 3 / 255)) or 0
        local c2 = (cleared[1] and clock >= clearAtMs) and math.min(1, math.max(0, (clock - clearAtMs) * 3 / 255)) or 0
        if s1 ~= nil then rect(s1[1], 0, 0, 0, 0, W / 2, H) end
        if s2 ~= nil then rect(s2[1], W / 2, 0, W / 2, 0, W / 2, H) end
        if tx.skyClear ~= nil then
            if c1 > 0 then tx.skyClear:SetOpacity(c1); rect(tx.skyClear, 0, 0, 0, 0, W / 2, H) end
            if c2 > 0 then tx.skyClear:SetOpacity(c2); rect(tx.skyClear, W / 2, 0, W / 2, 0, W / 2, H) end
            tx.skyClear:SetOpacity(1)
        end
        drawMoshirClouds(clock, 0, cleared[0], 0, W / 2)
        drawMoshirClouds(clock, 2, cleared[1], W / 2 + 1, W)
        drawClear()
        if not cleared[0] then drawFail(0, W / 2) end
        if not cleared[1] then drawFail(W / 2, W / 2) end
        if s1 ~= nil then rect(s1[4], 0, 0, 0, 0, W / 2, H) end
        if s2 ~= nil then rect(s2[4], W / 2, 0, W / 2, 0, W / 2, H) end
    else
        drawSky(0, 0, 0, W, 3)
        if allCleared() then drawClear() end
    end
    local d = tx.drop
    if d ~= nil then
        for _, e in ipairs(DROPS) do
            local phase = (clock - e[3]) % 10000
            local work = math.min(1000, math.abs(phase - 1000))
            local grow = math.min(2000, math.abs(phase - 2000))
            d:SetOpacity((255 - work * 0.255) / 255)
            d:SetScale(1 - grow / 4000, 1 - grow / 4000)
            d:DrawAtAnchor(e[1], e[2], "center")
        end
    end
    drawParticles(tx.particle1, PARTICLE_1, 0.7)
    drawParticles(tx.particle2, PARTICLE_2, 0.6)
    if style == 3 or style == 5 then drawNokon() end
end

local function dispose(t)
    for _, v in pairs(t) do
        if type(v) == "table" then dispose(v)
        elseif v ~= nil then pcall(function() v:Dispose() end) end
    end
end

function Bg.dispose()
    dispose(tx)
    dispose({ nokon.idle or {}, nokon.react or {}, nokon.tail })
    tx = {}
    nokon = { style = 0, t = 0, result = 0 }
end

return Bg
