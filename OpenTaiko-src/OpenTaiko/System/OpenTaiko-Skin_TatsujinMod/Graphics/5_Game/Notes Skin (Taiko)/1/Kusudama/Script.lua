---@diagnostic disable: undefined-global  -- TEXTURE/fps injected by CLuaScript at runtime
-- kusudama anime (group D — early-out when idle, hoisted petal math, zero per-frame string concat)

local min, max, floor, cos, pi = math.min, math.max, math.floor, math.cos, math.pi
local HALF_PI = pi * 0.5
local INV_255 = 1 / 255
local INV_1_5 = 1 / 1.5
local C1 = 1.70158
local C3 = C1 + 1

local kusuState = 0
local animeValue = 0
local effectValue = 0
local fadeValue = 0

local kusudamaX, kusudamaY = 663, -166
local starX, starY         = 964, 391.5
local flashX, flashY       = 975, 436.5
local flash2X, flash2Y     = 967, 370.5
local flareX, flareY       = 1014, 413

local petalCount = 21
local petals_center_pos_x = { 754, 1187.5, 1194.5, 1172, 758, 1171, 748.5, 753.5, 776.5, 1175, 1008, 913.5, 923, 1017.5, 780, 1152, 856, 1073, 848.5, 1085.5, 965.5 }
local petals_center_pos_y = { 518.5, 466, 369.5, 260.5, 260.5, 465.5, 469, 352, 429.5, 526, 626, 623, 158, 161, 370, 370, 231, 228, 551.5, 547.5, 397 }
local petals_x = { 1, 108, 242, 350, 463, 576, 1, 135, 267, 333, 434, 509, 601, 676, 1, 176, 351, 550, 1, 199, 397 }
local petals_y = { 1, 1, 1, 1, 1, 1, 111, 111, 111, 111, 111, 111, 111, 111, 237, 237, 237, 237, 440, 440, 440 }
local petals_rect_x = { 106, 133, 107, 112, 112, 108, 133, 131, 65, 100, 74, 91, 74, 91, 174, 174, 198, 198, 197, 197, 267 }
local petals_rect_y = { 109, 88, 65, 77, 77, 77, 88, 90, 101, 72, 114, 116, 114, 116, 196, 196, 202, 202, 199, 199, 288 }
local petals_direction = { -0.8, 1.1, 0.7, 0.6, -0.7, 0.5, -0.6, -0.8, -0.9, 1.1, 0.2, -0.15, -0.2, 0.15, -1.3, 1.2, -0.8, 0.7, -0.6, 0.55, 0.05 }
local petals_rotation = { -0.9, 0.8, 0.7, 0.9, -0.8, 0.6, -0.5, -0.7, -1.1, 1.2, 1.2, -1.1, -1.2, 1.1, -0.8, 0.7, -0.6, 0.55, -0.45, 0.5, 0.2 }
local petals_fall = { 1.1, 1.2, 0.9, 0.7, 0.7, 0.5, 0.6, 0.9, 0.5, 1.1, 1.5, 1.4, 1.5, 1.4, 0.7, 0.8, 0.5, 0.6, 1.2, 1.3, 0.6 }

local tx = {}
local kusuTx, kusuFailTx, backTx, petalsTx, starTx, starFailTx, flashTx, flash2Tx, flareTx, textTx
local effectTx = {}

function kusuIn()
    kusuState = 1
    animeValue = 0
end

function kusuBroke()
    kusuState = 3
    animeValue = 0
end

function kusuMiss()
    kusuState = 4
    animeValue = 0
end

function onStart()
    kusuTx     = TEXTURE:CreateTextureSync("Kusudama.png")
    kusuFailTx = TEXTURE:CreateTextureSync("Kusudama_Fail.png")
    backTx     = TEXTURE:CreateTextureSync("Kusudama_Back.png")
    petalsTx   = TEXTURE:CreateTextureSync("Petals.png")
    starTx     = TEXTURE:CreateTextureSync("Star.png")
    starFailTx = TEXTURE:CreateTextureSync("Star_Fail.png")
    flashTx    = TEXTURE:CreateTextureSync("Flash.png")
    flash2Tx   = TEXTURE:CreateTextureSync("Flash2.png")
    flareTx    = TEXTURE:CreateTextureSync("Flare.png")
    textTx     = TEXTURE:CreateTextureSync("Text.png")
    effectTx[0] = TEXTURE:CreateTextureSync("Effect_0.png"); effectTx[0]:SetBlendMode("add")
    effectTx[1] = TEXTURE:CreateTextureSync("Effect_1.png"); effectTx[1]:SetBlendMode("add")
    effectTx[2] = TEXTURE:CreateTextureSync("Effect_2.png"); effectTx[2]:SetBlendMode("add")

    tx = { kusuTx, kusuFailTx, backTx, petalsTx, starTx, starFailTx, flashTx, flash2Tx, flareTx, textTx, effectTx[0], effectTx[1], effectTx[2] }
    kusuState = 0
    fadeValue = 0
end

function activate(state)
    kusuState = 0
    animeValue = 0
    fadeValue = 0
end

function update(timestamp, state)
    if kusuState == 0 and fadeValue == 0 then return end
    local dt = fps.deltaTime

    if kusuState == 1 then
        animeValue = animeValue + (dt * 2)
    elseif kusuState == 2 then
        animeValue = animeValue + dt
    elseif kusuState == 3 then
        animeValue = animeValue + (dt * INV_1_5)
    elseif kusuState == 4 then
        animeValue = animeValue + (dt * 2)
    end

    if animeValue > 1 then
        if kusuState == 1 then
            kusuState = 2
            animeValue = 0
        elseif kusuState == 3 or kusuState == 4 then
            kusuState = 0
            animeValue = 0
        end
    end

    if kusuState == 0 or kusuState > 2 then
        fadeValue = fadeValue - (dt * 2)
        if fadeValue < 0 then fadeValue = 0 end
    else
        fadeValue = fadeValue + (dt * 2)
        if fadeValue > 1 then fadeValue = 1 end
    end

    effectValue = (effectValue + (dt * 6)) % 3
end

function draw(state)
    if kusuState == 0 and fadeValue == 0 then return end

    if fadeValue > 0 then
        backTx:SetOpacity(fadeValue)
        backTx:DrawRect(0, 0, 0, 0, 1920, 1080)
    end

    -- state 1: in
    if kusuState == 1 then
        local t = animeValue - 1
        local updateValue = 1 + C3 * t * t * t + C1 * t * t
        local dy = 500 * (1 - updateValue)

        kusuTx:Draw(kusudamaX, kusudamaY - dy)
        starTx:DrawAtAnchor(starX, starY - dy, "center")

    -- state 2: idle
    elseif kusuState == 2 then
        kusuTx:Draw(kusudamaX, kusudamaY)
        starTx:DrawAtAnchor(starX, starY, "center")

        flashTx:SetOpacity((128 - (64 * (cos(animeValue * 8) + 1))) * INV_255)
        flashTx:SetScale(0.5, 0.5)
        flashTx:DrawAtAnchor(flashX, flashY, "center")

    -- state 3: broken
    elseif kusuState == 3 then
        local flareOp = max(0, 255 - (384 * animeValue)) * INV_255
        if flareOp > 0 then
            local flScale = 0.9 + (0.45 * animeValue)
            flareTx:SetScale(flScale, flScale)
            flareTx:SetOpacity(flareOp)
            flareTx:DrawAtAnchor(flareX, flareY, "center")
        end

        local petalOp = min(512 - (512 * animeValue), 255) * INV_255
        if petalOp > 0 then
            local invA = 1 - animeValue
            local baseXCurve = (1 - invA * invA * invA) * 500
            local baseYCurve = (1 - cos(animeValue * HALF_PI) - (animeValue * 0.6)) * 600
            local rotMul = 270 * animeValue
            petalsTx:SetOpacity(petalOp)
            for i = 1, petalCount do
                petalsTx:SetRotation(rotMul * petals_rotation[i])
                petalsTx:DrawRectAtAnchor(
                    petals_center_pos_x[i] + baseXCurve * petals_direction[i],
                    petals_center_pos_y[i] + baseYCurve * petals_fall[i],
                    petals_x[i], petals_y[i], petals_rect_x[i], petals_rect_y[i], "center")
            end
        end

        local fopacity = max(0, 255 - (512 * animeValue)) * INV_255
        if fopacity > 0 then
            local fscale = min(1, 0.5 + (animeValue * 2))
            flash2Tx:SetRotation(480 * animeValue)
            flash2Tx:SetOpacity(fopacity)
            flash2Tx:SetScale(fscale, fscale)
            flashTx:SetOpacity(fopacity)
            flashTx:SetScale(fscale, fscale)
            flashTx:DrawAtAnchor(flashX, flashY, "center")
            flash2Tx:DrawAtAnchor(flash2X, flash2Y, "center")
        end

    -- state 4: failed
    elseif kusuState == 4 then
        local a2 = animeValue * animeValue
        local dy = 500 * (C3 * a2 * animeValue - C1 * a2)
        local failOp = min(512 * animeValue, 255) * INV_255

        kusuFailTx:SetOpacity(failOp)
        starFailTx:SetOpacity(failOp)

        kusuTx:Draw(kusudamaX, kusudamaY - dy)
        kusuFailTx:Draw(kusudamaX, kusudamaY - dy)
        starTx:DrawAtAnchor(starX, starY - dy, "center")
        starFailTx:DrawAtAnchor(starX, starY - dy, "center")
    end

    if kusuState == 1 or kusuState == 2 then
        textTx:DrawAtAnchor(960, 600, "center")
    end

    if kusuState ~= 0 and fadeValue > 0 then
        local efx = effectTx[floor(effectValue) % 3]
        efx:SetOpacity(fadeValue)
        efx:Draw(0, 0)
    end
end

function onDestroy()
    for i = 1, #tx do
        if tx[i] ~= nil then tx[i]:Dispose() end
    end
    tx = {}
    effectTx = {}
end
