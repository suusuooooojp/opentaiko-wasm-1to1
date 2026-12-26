---@diagnostic disable: undefined-global  -- TEXTURE/fps injected by CLuaScript at runtime
-- end anime: Dan_Fail (cached speech texture lookup, zero per-frame string concat, skip zero-alpha draws)

local PlayStrings = require("PlayStrings")

local min, max = math.min, math.max
local INV_255 = 1 / 255

local speech_rect = {0,33,607,220,608,0,630,253}
local speech_pos = {329.5,812,1566,935.5}
local foxes_shown = true      -- false in a pagoda play

local tsubaki_body_rect = {692,0,884,1017}
local tsubaki_arm1_rect = {692,1018,253,334}
local tsubaki_arm2_rect = {946,1018,174,345}
local tsubaki_arm3_rect = {1122,1018,377,320}
local ume_body_rect = {0,0,691,819}
local ume_arm1_rect = {0,979,248,243}
local ume_arm2_rect = {77,820,105,158}
local ume_arm3_rect = {249,820,322,300}
local star_red_rect = {1759,0,50,98}
local star_blue_rect = {1761,98,48,93}
local light_red_rect = {1577,192,232,240}
local light_blue_rect = {1577,433,232,228}

local tsubaki_body_pos = {1461,63,1565,63,1730,63}
local tsubaki_arm_pos = {1574,717,1670,715,1569,646}
local ume_body_pos = {-178,297,-346,297,-473,297}
local ume_arm_pos = {93,750,77,750,-40,717}
local star_pos = {1430,427.5,489,571}
local light_pos = {1436,430,496,573}

local animeCounter = 0
local bg_width = 1920
local dan_in_width = 960
local dan_in_height = 1080
local dan_in_move = 0
local dan_in_slam = 0

local special_chance = 0
local speech_line = 0
local cachedSpeechLang = nil
local cachedSpeechTx = nil

local tx = {}
local danInTx, danInShadowTx, slamTx, msgTx, foxesTx, speechBgTx, specialSpeechTx
local speechLangTx = {}

local function getSpeechTx(lang)
    if special_chance == 1 then return specialSpeechTx end
    if lang ~= cachedSpeechLang or cachedSpeechTx == nil then
        cachedSpeechLang = lang
        local bucket = speechLangTx[lang] or speechLangTx.en
        cachedSpeechTx = bucket[speech_line]
    end
    return cachedSpeechTx
end

local function pagodaPlay()
    return PlayStrings.get("pagoda_play_level") ~= ""
end

function playEndAnime(player)
    animeCounter = 0
    foxes_shown = not pagodaPlay()
    dan_in_move = 0
    dan_in_slam = 0

    math.randomseed(os.time())
    special_chance = math.random(1, 100)
    speech_line = math.random(0, 4)
    cachedSpeechLang = nil
    cachedSpeechTx = nil
end

function clearIn(player)
end

function clearOut(player)
end

function onStart()
    danInTx         = TEXTURE:CreateTexture("Dan_In.png")
    danInShadowTx   = TEXTURE:CreateTexture("Dan_In_Shadow.png")
    slamTx          = TEXTURE:CreateTexture("Slam.png")
    msgTx           = TEXTURE:CreateTexture("Message.png")
    foxesTx         = TEXTURE:CreateTexture("Foxes.png")
    speechBgTx      = TEXTURE:CreateTexture("Speech/Speech.png")
    specialSpeechTx = TEXTURE:CreateTexture("Speech/special/0.png")

    tx = { danInTx, danInShadowTx, slamTx, msgTx, foxesTx, speechBgTx, specialSpeechTx }
    speechLangTx = { en = {}, ja = {}, ru = {}, zh = {} }
    for i = 0, 4 do
        for _, lang in ipairs({ "en", "ja", "ru", "zh" }) do
            local t = TEXTURE:CreateTexture("Speech/" .. lang .. "/" .. i .. ".png")
            speechLangTx[lang][i] = t
            tx[#tx + 1] = t
        end
    end
end

function update(timestamp, state)
    local dt = fps.deltaTime
    animeCounter = animeCounter + dt

    local dan_first = min(960 * animeCounter, 140)
    local dan_second = min(max(2880 * (animeCounter - 1.14), 0), 820)
    dan_in_move = dan_first + dan_second

    if dan_in_move == dan_in_width then
        dan_in_slam = dan_in_slam + dt
    end
end

function draw(state)
    local ac = animeCounter

    -- foxes (back)
    if foxes_shown and ac >= 0.2 and ac <= 1.1 then
        if ac <= 0.275 or ac >= 1.025 then
            foxesTx:DrawRect(tsubaki_body_pos[5], tsubaki_body_pos[6], tsubaki_body_rect[1], tsubaki_body_rect[2], tsubaki_body_rect[3], tsubaki_body_rect[4])
            foxesTx:DrawRect(ume_body_pos[5], ume_body_pos[6], ume_body_rect[1], ume_body_rect[2], ume_body_rect[3], ume_body_rect[4])
            foxesTx:DrawRect(tsubaki_arm_pos[5], tsubaki_arm_pos[6], tsubaki_arm3_rect[1], tsubaki_arm3_rect[2], tsubaki_arm3_rect[3], tsubaki_arm3_rect[4])
            foxesTx:DrawRect(ume_arm_pos[5], ume_arm_pos[6], ume_arm3_rect[1], ume_arm3_rect[2], ume_arm3_rect[3], ume_arm3_rect[4])
        elseif ac <= 0.35 or ac >= 0.95 then
            foxesTx:DrawRect(tsubaki_body_pos[3], tsubaki_body_pos[4], tsubaki_body_rect[1], tsubaki_body_rect[2], tsubaki_body_rect[3], tsubaki_body_rect[4])
            foxesTx:DrawRect(ume_body_pos[3], ume_body_pos[4], ume_body_rect[1], ume_body_rect[2], ume_body_rect[3], ume_body_rect[4])
        else
            foxesTx:DrawRect(tsubaki_body_pos[1], tsubaki_body_pos[2], tsubaki_body_rect[1], tsubaki_body_rect[2], tsubaki_body_rect[3], tsubaki_body_rect[4])
            foxesTx:DrawRect(ume_body_pos[1], ume_body_pos[2], ume_body_rect[1], ume_body_rect[2], ume_body_rect[3], ume_body_rect[4])
        end
    end

    -- gates
    danInTx:DrawRect(dan_in_move - dan_in_width, 0, 0, 0, dan_in_width, dan_in_height)
    danInTx:DrawRect(bg_width - dan_in_move, 0, dan_in_width, 0, dan_in_width, dan_in_height)

    -- foxes (front)
    if foxes_shown and ac >= 0.275 and ac <= 1.025 then
        if ac <= 0.35 or ac >= 0.95 then
            foxesTx:DrawRect(tsubaki_arm_pos[3], tsubaki_arm_pos[4], tsubaki_arm2_rect[1], tsubaki_arm2_rect[2], tsubaki_arm2_rect[3], tsubaki_arm2_rect[4])
            foxesTx:DrawRect(ume_arm_pos[3], ume_arm_pos[4], ume_arm2_rect[1], ume_arm2_rect[2], ume_arm2_rect[3], ume_arm2_rect[4])
        else
            foxesTx:DrawRect(tsubaki_arm_pos[1], tsubaki_arm_pos[2], tsubaki_arm1_rect[1], tsubaki_arm1_rect[2], tsubaki_arm1_rect[3], tsubaki_arm1_rect[4])
            foxesTx:DrawRect(ume_arm_pos[1], ume_arm_pos[2], ume_arm1_rect[1], ume_arm1_rect[2], ume_arm1_rect[3], ume_arm1_rect[4])
        end
    end

    local slam = dan_in_slam
    if slam > 0 then
        local slamOp = (255 - min(slam * 1020, 255)) * INV_255
        if slamOp > 0 then
            local slamOff = slam * 400
            slamTx:SetOpacity(slamOp)
            slamTx:DrawRect(760 - slamOff, 0, 0, 0, 200, dan_in_height)
            slamTx:DrawRect(960 + slamOff, 0, 200, 0, 200, dan_in_height)
        end

        if foxes_shown then
            local shineOp = max(min((min(slam - 0.7, 0.25) - max(0, slam - 0.95)) * 1020, 255), 0) * INV_255
            if shineOp > 0 then
                foxesTx:SetOpacity(shineOp)
                foxesTx:DrawRectAtAnchor(light_pos[1], light_pos[2], light_blue_rect[1], light_blue_rect[2], light_blue_rect[3], light_blue_rect[4], "center")
                foxesTx:DrawRectAtAnchor(light_pos[3], light_pos[4], light_red_rect[1], light_red_rect[2], light_red_rect[3], light_red_rect[4], "center")
                foxesTx:SetRotation(slam * 720)
                foxesTx:DrawRectAtAnchor(star_pos[1], star_pos[2], star_blue_rect[1], star_blue_rect[2], star_blue_rect[3], star_blue_rect[4], "center")
                foxesTx:SetRotation(slam * -720)
                foxesTx:DrawRectAtAnchor(star_pos[3], star_pos[4], star_red_rect[1], star_red_rect[2], star_red_rect[3], star_red_rect[4], "center")
                foxesTx:SetRotation(0)
                foxesTx:SetOpacity(1)
            end

            local shadowOp = max(min((slam - 1.2) * 510, 255), 0) * INV_255
            if shadowOp > 0 then
                danInShadowTx:SetOpacity(shadowOp)
                danInShadowTx:Draw(0, 0)
            end
        end

        local msgOp = max(min((slam - 0.2) * 1020, 255), 0) * INV_255
        if msgOp > 0 then
            msgTx:SetOpacity(msgOp)
            msgTx:Draw(0, 0)
        end
    end

    if foxes_shown and slam > 1.2 then
        local speechOp = max(min((slam - 1.7) * 1020, 255), 0) * INV_255
        if speechOp > 0 then
            local stx = getSpeechTx(state.lang)
            speechBgTx:SetOpacity(speechOp)
            stx:SetOpacity(speechOp)
            speechBgTx:DrawRectAtAnchor(speech_pos[1], speech_pos[2], speech_rect[1], speech_rect[2], speech_rect[3], speech_rect[4], "center")
            speechBgTx:DrawRectAtAnchor(speech_pos[3], speech_pos[4], speech_rect[5], speech_rect[6], speech_rect[7], speech_rect[8], "center")
            stx:DrawRectAtAnchor(speech_pos[1], speech_pos[2], speech_rect[1], speech_rect[2], speech_rect[3], speech_rect[4], "center")
            stx:DrawRectAtAnchor(speech_pos[3], speech_pos[4], speech_rect[5], speech_rect[6], speech_rect[7], speech_rect[8], "center")
        end
    end
end

function onDestroy()
    for i = 1, #tx do
        if tx[i] ~= nil then tx[i]:Dispose() end
    end
    tx = {}
    speechLangTx = {}
    cachedSpeechTx = nil
    cachedSpeechLang = nil
end
