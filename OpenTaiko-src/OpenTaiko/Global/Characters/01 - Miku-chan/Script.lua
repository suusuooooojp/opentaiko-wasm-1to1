local OFFSET_MODE_MENU = "menu"
local OFFSET_MODE_RESULT = "result"
local OFFSET_MODE_GAME = "game"
local OFFSET_MODE_GAME_AI = "game_ai"
local OFFSET_MODE_GAME_BALLOON = "game_balloon"
local OFFSET_MODE_GAME_KUSUDAMA = "game_kusudama"
local OFFSET_MODE_GAME_TOWER = "game_tower"

local voices = {}
local voice_files = {
	[CHARACTER.VOICE_END_FAILED] = "Sounds/Clear/Failed.ogg";
	[CHARACTER.VOICE_END_CLEAR] = "Sounds/Clear/Clear.ogg";
	[CHARACTER.VOICE_END_FULLCOMBO] = "Sounds/Clear/FullCombo.ogg";
	[CHARACTER.VOICE_END_ALLPERFECT] = "Sounds/Clear/AllPerfect.ogg";
	[CHARACTER.VOICE_END_AIBATTLE_WIN] = "Sounds/Clear/AIBattle_Win.ogg";
	[CHARACTER.VOICE_END_AIBATTLE_LOSE] = "Sounds/Clear/AIBattle_Lose.ogg";

	[CHARACTER.VOICE_MENU_SONGSELECT] = "Sounds/Menu/SongSelect.ogg";
	[CHARACTER.VOICE_MENU_SONGDECIDE] = "Sounds/Menu/SongDecide.ogg";
	[CHARACTER.VOICE_MENU_SONGDECIDE_AI] = "Sounds/Menu/SongDecide_AI.ogg";
	[CHARACTER.VOICE_MENU_DIFFSELECT] = "Sounds/Menu/DiffSelect.ogg";
	[CHARACTER.VOICE_MENU_DANSELECTSTART] = "Sounds/Menu/DanSelectStart.ogg";
	[CHARACTER.VOICE_MENU_DANSELECTPROMPT] = "Sounds/Menu/DanSelectPrompt.ogg";
	[CHARACTER.VOICE_MENU_DANSELECTCONFIRM] = "Sounds/Menu/DanSelectConfirm.ogg";

	[CHARACTER.VOICE_TITLE_SANKA] = "Sounds/Title/Sanka.ogg";

	[CHARACTER.VOICE_TOWER_MISS] = "Sounds/Tower/Miss.ogg";

	[CHARACTER.VOICE_RESULT_BESTSCORE] = "Sounds/Result/BestScore.ogg";
	[CHARACTER.VOICE_RESULT_CLEARFAILED] = "Sounds/Result/ClearFailed.ogg";
	[CHARACTER.VOICE_RESULT_CLEARSUCCESS] = "Sounds/Result/ClearSuccess.ogg";
	[CHARACTER.VOICE_RESULT_DANFAILED] = "Sounds/Result/DanFailed.ogg";
	[CHARACTER.VOICE_RESULT_DANREDPASS] = "Sounds/Result/DanRedPass.ogg";
	[CHARACTER.VOICE_RESULT_DANGOLDPASS] = "Sounds/Result/DanGoldPass.ogg";
}

local animations = {}
local animation_defs = {}
local function load_animation_defs(C --[[chara_config]], B --[[animation_builder]]) return {
	[CHARACTER.ANIM_PREVIEW] = { builder = B.preview };
	[CHARACTER.ANIM_RENDER] = { builder = B.render };

	[CHARACTER.ANIM_GAME_NORMAL] = { dir = "Normal", offset = C.game_offset, motion = C.game_motion_normal, beat = C.game_beat_normal, builder = B.animation };
	[CHARACTER.ANIM_GAME_CLEAR] = { dir = "Clear", offset = C.game_offset, motion = C.game_motion_clear, beat = C.game_beat_clear, builder = B.animation };
	[CHARACTER.ANIM_GAME_MAX] = { dir = "Clear_Max", offset = C.game_offset, motion = C.game_motion_clear_max, beat = C.game_beat_clear_max, builder = B.animation };
	[CHARACTER.ANIM_GAME_GOGO] = { dir = "GoGo", offset = C.game_offset, motion = C.game_motion_gogo, beat = C.game_beat_gogo, builder = B.animation };
	[CHARACTER.ANIM_GAME_GOGO_MAX] = { dir = "GoGo_Max", offset = C.game_offset, motion = C.game_motion_gogo_max, beat = C.game_beat_gogo_max, builder = B.animation };
	[CHARACTER.ANIM_GAME_MISS] = { dir = "Miss", offset = C.game_offset, motion = C.game_motion_miss, beat = C.game_beat_miss, builder = B.animation };
	[CHARACTER.ANIM_GAME_MISS_DOWN] = { dir = "MissDown", offset = C.game_offset, motion = C.game_motion_miss_down, beat = C.game_beat_miss_down, builder = B.animation };
	[CHARACTER.ANIM_GAME_10COMBO] = { dir = "10combo" --[[Title-cased in 0.6.0]], offset = C.game_offset, motion = C.game_motion_10combo, beat = C.game_beat_10combo, builder = B.animation };
	[CHARACTER.ANIM_GAME_10COMBO_MAX] = { dir = "10combo_Max" --[[Title-cased in 0.6.0]], offset = C.game_offset, motion = C.game_motion_10combo_max, beat = C.game_beat_10combo_max, builder = B.animation };
	[CHARACTER.ANIM_GAME_CLEARED] = { dir = "Cleared", offset = C.game_offset, motion = C.game_motion_cleared, beat = C.game_beat_cleared, builder = B.animation };
	[CHARACTER.ANIM_GAME_FAILED] = { dir = "Failed", offset = C.game_offset, motion = C.game_motion_failed, beat = C.game_beat_failed, builder = B.animation };
	[CHARACTER.ANIM_GAME_CLEAR_OUT] = { dir = "ClearOut", offset = C.game_offset, motion = C.game_motion_clearout, beat = C.game_beat_clearout, builder = B.animation };
	[CHARACTER.ANIM_GAME_CLEAR_IN] = { dir = "Clearin" --[[Title-cased in 0.6.0]], offset = C.game_offset, motion = C.game_motion_clearin, beat = C.game_beat_clearin, builder = B.animation };
	[CHARACTER.ANIM_GAME_MAX_OUT] = { dir = "SoulOut", offset = C.game_offset, motion = C.game_motion_soulout, beat = C.game_beat_soulout, builder = B.animation };
	[CHARACTER.ANIM_GAME_MAX_IN] = { dir = "Soulin" --[[Title-cased in 0.6.0]], offset = C.game_offset, motion = C.game_motion_soulin, beat = C.game_beat_soulin, builder = B.animation };
	[CHARACTER.ANIM_GAME_MISS_IN] = { dir = "MissIn", offset = C.game_offset, motion = C.game_motion_missin, beat = C.game_beat_missin, builder = B.animation };
	[CHARACTER.ANIM_GAME_MISS_DOWN_IN] = { dir = "MissDownIn", offset = C.game_offset, motion = C.game_motion_missdownin, beat = C.game_beat_missdownin, builder = B.animation };
	[CHARACTER.ANIM_GAME_RETURN] = { dir = "Return", offset = C.game_offset, motion = C.game_motion_return, beat = C.game_beat_return, builder = B.animation };
	[CHARACTER.ANIM_GAME_GOGOSTART] = { dir = "GoGoStart", offset = C.game_offset, motion = C.game_motion_gogostart, beat = C.game_beat_gogostart, builder = B.animation };
	[CHARACTER.ANIM_GAME_GOGOSTART_CLEAR] = { dir = "GoGoStart_Clear", offset = C.game_offset, motion = C.game_motion_gogostart_clear, beat = C.game_beat_gogostart_clear, builder = B.animation };
	[CHARACTER.ANIM_GAME_GOGOSTART_MAX] = { dir = "GoGoStart_Max", offset = C.game_offset, motion = C.game_motion_gogostart_max, beat = C.game_beat_gogostart_max, builder = B.animation };
	[CHARACTER.ANIM_GAME_BALLOON_BREAKING] = { dir = "Balloon_Breaking", offset = C.game_balloon_offset, motion = C.game_motion_balloon_breaking, beat = C.game_beat_balloon_breaking, builder = B.animation };
	[CHARACTER.ANIM_GAME_BALLOON_BROKE] = { dir = "Balloon_Broke", offset = C.game_balloon_offset, motion = C.game_motion_balloon_broke, beat = C.game_beat_balloon_broke, builder = B.animation };
	[CHARACTER.ANIM_GAME_BALLOON_MISS] = { dir = "Balloon_Miss", offset = C.game_balloon_offset, motion = C.game_motion_balloon_miss, beat = C.game_beat_balloon_miss, builder = B.animation };
	[CHARACTER.ANIM_GAME_KUSUDAMA_BREAKING] = { dir = "Kusudama_Breaking", offset = C.game_kusudama_offset, motion = C.game_motion_kusudama_breaking, beat = C.game_beat_kusudama_breaking, builder = B.animation };
	[CHARACTER.ANIM_GAME_KUSUDAMA_BROKE] = { dir = "Kusudama_Broke", offset = C.game_kusudama_offset, motion = C.game_motion_kusudama_broke, beat = C.game_beat_kusudama_broke, builder = B.animation };
	[CHARACTER.ANIM_GAME_KUSUDAMA_MISS] = { dir = "Kusudama_Miss", offset = C.game_kusudama_offset, motion = C.game_motion_kusudama_miss, beat = C.game_beat_kusudama_miss, builder = B.animation };
	[CHARACTER.ANIM_GAME_KUSUDAMA_IDLE] = { dir = "Kusudama_Idle", offset = C.game_kusudama_offset, motion = C.game_motion_kusudama_idle, beat = C.game_beat_kusudama_idle, builder = B.animation };

	[CHARACTER.ANIM_GAME_TOWER_STANDING] = { dir = "Tower_Char/Standing", offset = C.game_chara_tower_offset, motion = C.game_motion_tower_standing, beat = C.game_beat_tower_standing, builder = B.animation };
	[CHARACTER.ANIM_GAME_TOWER_STANDING_TIRED] = { dir = "Tower_Char/Standing_Tired", offset = C.game_chara_tower_offset, motion = C.game_motion_tower_standing_tired, beat = C.game_beat_tower_standing_tired, builder = B.animation };
	[CHARACTER.ANIM_GAME_TOWER_CLIMBING] = { dir = "Tower_Char/Climbing", offset = C.game_chara_tower_offset, motion = C.game_motion_tower_climbing, beat = C.game_beat_tower_climbing, builder = B.animation };
	[CHARACTER.ANIM_GAME_TOWER_CLIMBING_TIRED] = { dir = "Tower_Char/Climbing_Tired", offset = C.game_chara_tower_offset, motion = C.game_motion_tower_climbing_tired, beat = C.game_beat_tower_climbing_tired, builder = B.animation };
	[CHARACTER.ANIM_GAME_TOWER_RUNNING] = { dir = "Tower_Char/Running", offset = C.game_chara_tower_offset, motion = C.game_motion_tower_running, beat = C.game_beat_tower_running, builder = B.animation };
	[CHARACTER.ANIM_GAME_TOWER_RUNNING_TIRED] = { dir = "Tower_Char/Running_Tired", offset = C.game_chara_tower_offset, motion = C.game_motion_tower_running_tired, beat = C.game_beat_tower_running_tired, builder = B.animation };
	[CHARACTER.ANIM_GAME_TOWER_CLEAR] = { dir = "Tower_Char/Clear", offset = C.game_chara_tower_offset, motion = C.game_motion_tower_clear, beat = C.game_beat_tower_clear, builder = B.animation };
	[CHARACTER.ANIM_GAME_TOWER_CLEAR_TIRED] = { dir = "Tower_Char/Clear_Tired", offset = C.game_chara_tower_offset, motion = C.game_motion_tower_clear_tired, beat = C.game_beat_tower_clear_tired, builder = B.animation };
	[CHARACTER.ANIM_GAME_TOWER_FAIL] = { dir = "Tower_Char/Fail", offset = C.game_chara_tower_offset, motion = C.game_motion_tower_fail, beat = C.game_beat_tower_fail, builder = B.animation };

	[CHARACTER.ANIM_MENU_WAIT] = { dir = "Menu_Wait", offset = C.menu_offset, motion = C.menu_motion_normal, beat = C.menu_beat_normal, builder = B.animation };
	[CHARACTER.ANIM_MENU_START] = { dir = "Menu_Start", offset = C.menu_offset, motion = C.menu_motion_start, beat = C.menu_beat_start, builder = B.animation };
	[CHARACTER.ANIM_MENU_NORMAL] = { dir = "Menu_Loop", offset = C.menu_offset, motion = C.menu_motion_normal, beat = C.menu_beat_normal, builder = B.animation };
	[CHARACTER.ANIM_MENU_SELECT] = { dir = "Menu_Select", offset = C.menu_offset, motion = C.menu_motion_select, beat = C.menu_beat_select, builder = B.animation };
	[CHARACTER.ANIM_ENTRY_NORMAL] = { dir = "Title_Normal", offset = C.menu_offset, motion = C.title_motion_normal, beat = C.title_beat_normal, builder = B.animation };
	[CHARACTER.ANIM_ENTRY_JUMP] = { dir = "Title_Entry", offset = C.menu_offset, motion = C.title_motion_entry, beat = C.title_beat_entry, builder = B.animation };

	[CHARACTER.ANIM_RESULT_NORMAL] = { dir = "Result_Normal", offset = C.result_offset, motion = C.result_motion_normal, beat = C.result_beat_normal, builder = B.animation };
	[CHARACTER.ANIM_RESULT_CLEAR] = { dir = "Result_Clear", offset = C.result_offset, motion = C.result_motion_clear, beat = C.result_beat_clear, builder = B.animation };
	[CHARACTER.ANIM_RESULT_FAILED_IN] = { dir = "Result_Failed_In", offset = C.result_offset, motion = C.result_motion_failed_in, beat = C.result_beat_failed_in, builder = B.animation };
	[CHARACTER.ANIM_RESULT_FAILED] = { dir = "Result_Failed", offset = C.result_offset, motion = C.result_motion_failed, beat = C.result_beat_failed, builder = B.animation };
} end

local chara_config = {}
local function load_chara_config_defs(L --[[chara_config_loader]]) return { -- need to be an ordered array for fallback dependencies
	{ key = "chara_version", default = "", config = "Chara_Version", loader = L.string };
	{ key = "resolution", default = VECTOR2:CreateVector2(1280, 720), config = "Chara_Resolution", loader = L.int_xy };
	{ key = "legacy_mode", default = true, config = "Chara_LegacyMode", loader = L.bool };

	{ key = "menu_offset", default = { pos = VECTOR2:CreateVector2(0, 0); mode = OFFSET_MODE_MENU; v1_scale = 1.0; },
		config = "Menu_Offset", loader = L.offset, v1_scale = "Menu_Chara_Scale" };

	{ key = "menu_motion_normal", default = nil, config = "Menu_Chara_Motion_Loop", loader = L.motion };
	{ key = "menu_motion_wait", default = nil, config = "Menu_Chara_Motion_Wait", loader = L.motion };
	{ key = "menu_motion_start", default = nil, config = "Menu_Chara_Motion_Start", loader = L.motion };
	{ key = "menu_motion_select", default = nil, config = "Menu_Chara_Motion_Select", loader = L.motion };
	{ key = "menu_beat_normal", default = 2, config = "Menu_Chara_Beat_Normal", loader = L.beat, duration = "Chara_Menu_Loop_AnimationDuration", ms_per_beat = 500.0 };
	{ key = "menu_beat_wait", default = 1, config = "Menu_Chara_Beat_Wait", loader = L.beat, duration = "Chara_Menu_Wait_AnimationDuration", ms_per_beat = 500.0 };
	{ key = "menu_beat_start", default = 1, config = "Menu_Chara_Beat_Start", loader = L.beat, duration = "Chara_Menu_Start_AnimationDuration", ms_per_beat = 500.0 };
	{ key = "menu_beat_select", default = 2, config = "Menu_Chara_Beat_Select", loader = L.beat, duration = "Chara_Menu_Select_AnimationDuration", ms_per_beat = 500.0 };

	{ key = "title_motion_normal", default = nil, config = "Title_Chara_Motion_Normal", loader = L.motion };
	{ key = "title_motion_entry", default = nil, config = "Title_Chara_Motion_Entry", loader = L.motion };
	{ key = "title_beat_normal", default = 1, config = "Title_Chara_Beat_Normal", loader = L.beat, duration = "Chara_Normal_AnimationDuration" };
	{ key = "title_beat_entry", default = 1, config = "Title_Chara_Beat_Entry", loader = L.beat, duration = "Chara_Entry_AnimationDuration" };

	{ key = "game_offset", default = { pos = VECTOR2:CreateVector2(0, 0); mode = OFFSET_MODE_GAME; v1_scale = 1.25 --[[1 / Game_Chara_Scale]]; },
		config = "Game_Chara_Offset", loader = L.offset, x_P1 = "Game_Chara_X", y_P1 = "Game_Chara_Y" };
	{ key = "game_ai_offset", default = { pos = VECTOR2:CreateVector2(0, 0); mode = OFFSET_MODE_GAME_AI; v1_scale = 1.25 --[[0.58 / Game_Chara_Scale_AI]]; } };
	{ key = "ai_positions_x", default = nil, config = "Game_Chara_X_AI", loader = L.ints };
	{ key = "ai_positions_y", default = nil, config = "Game_Chara_Y_AI", loader = L.ints };
	{ key = "game_balloon_offset", default = { pos = VECTOR2:CreateVector2(0, 0); mode = OFFSET_MODE_GAME_BALLOON; v1_scale = 1; },
		config = "Game_Chara_Balloon_Offset", loader = L.offset, x_P1 = "Game_Chara_Balloon_X", y_P1 = "Game_Chara_Balloon_Y" };
	{ key = "game_kusudama_offset", default = { pos = VECTOR2:CreateVector2(0, 0); mode = OFFSET_MODE_GAME_KUSUDAMA; v1_scale = 1; },
		config = "Game_Chara_Kusudama_Offset", loader = L.offset, x_P1 = "Game_Chara_Kusudama_X", y_P1 = "Game_Chara_Kusudama_Y" };
	{ key = "game_chara_tower_offset", default = { pos = VECTOR2:CreateVector2(0, 0); mode = OFFSET_MODE_GAME_TOWER; v1_scale = 1; },
		config = "Game_Chara_Tower_Offset", loader = L.offset };

	{ key = "game_motion_normal", default = nil, config = "Game_Chara_Motion_Normal", loader = L.motion };
	{ key = "game_motion_clear", default = nil, config = "Game_Chara_Motion_Clear", loader = L.motion };
	{ key = "game_motion_clear_max", default = nil, config = "Game_Chara_Motion_Clear_Max", loader = L.motion, fallbacks = { "game_motion_clear" } };
	{ key = "game_motion_gogo", default = nil, config = "Game_Chara_Motion_GoGo", loader = L.motion };
	{ key = "game_motion_gogo_max", default = nil, config = "Game_Chara_Motion_GoGo_Max", loader = L.motion, fallbacks = { "game_motion_gogo" } };
	{ key = "game_motion_miss", default = nil, config = "Game_Chara_Motion_Miss", loader = L.motion };
	{ key = "game_motion_miss_down", default = nil, config = "Game_Chara_Motion_Miss_Down", loader = L.motion };
	{ key = "game_motion_10combo", default = nil, config = "Game_Chara_Motion_10Combo", loader = L.motion };
	{ key = "game_motion_10combo_max", default = nil, config = "Game_Chara_Motion_10Combo_Max", loader = L.motion };
	{ key = "game_motion_cleared", default = nil, config = "Game_Chara_Motion_Cleared", loader = L.motion };
	{ key = "game_motion_failed", default = nil, config = "Game_Chara_Motion_Failed", loader = L.motion };
	{ key = "game_motion_clearout", default = nil, config = "Game_Chara_Motion_ClearOut", loader = L.motion };
	{ key = "game_motion_clearin", default = nil, config = "Game_Chara_Motion_ClearIn", loader = L.motion };
	{ key = "game_motion_soulout", default = nil, config = "Game_Chara_Motion_SoulOut", loader = L.motion };
	{ key = "game_motion_soulin", default = nil, config = "Game_Chara_Motion_SoulIn", loader = L.motion };
	{ key = "game_motion_missin", default = nil, config = "Game_Chara_Motion_MissIn", loader = L.motion };
	{ key = "game_motion_missdownin", default = nil, config = "Game_Chara_Motion_MissDownIn", loader = L.motion };
	{ key = "game_motion_return", default = nil, config = "Game_Chara_Motion_Return" };
	{ key = "game_motion_gogostart", default = nil, config = "Game_Chara_Motion_GoGoStart", loader = L.motion };
	{ key = "game_motion_gogostart_clear", default = nil, config = "Game_Chara_Motion_GoGoStart_Clear", loader = L.motion, fallbacks = { "game_motion_gogostart" } };
	{ key = "game_motion_gogostart_max", default = nil, config = "Game_Chara_Motion_GoGoStart_Max", loader = L.motion, fallbacks = { "game_motion_gogostart" } };
	{ key = "game_motion_balloon_breaking", default = nil, config = "Game_Chara_Motion_Balloon_Breaking", loader = L.motion };
	{ key = "game_motion_balloon_broke", default = nil, config = "Game_Chara_Motion_Balloon_Broke", loader = L.motion };
	{ key = "game_motion_balloon_miss", default = nil, config = "Game_Chara_Motion_Balloon_Miss", loader = L.motion };
	{ key = "game_motion_kusudama_breaking", default = nil, config = "Game_Chara_Motion_Kusudama_Breaking", loader = L.motion };
	{ key = "game_motion_kusudama_idle", default = nil, config = "Game_Chara_Motion_Kusudama_Idle", loader = L.motion };
	{ key = "game_motion_kusudama_broke", default = nil, config = "Game_Chara_Motion_Kusudama_Broke", loader = L.motion };
	{ key = "game_motion_kusudama_miss", default = nil, config = "Game_Chara_Motion_Kusudama_Miss", loader = L.motion };

	{ key = "game_motion_tower_standing", default = nil, config = "Game_Chara_Motion_Tower_Standing", loader = L.motion };
	{ key = "game_motion_tower_standing_tired", default = nil, config = "Game_Chara_Motion_Tower_Standing_Tired", loader = L.motion, fallbacks = { "game_motion_tower_standing" } };
	{ key = "game_motion_tower_climbing", default = nil, config = "Game_Chara_Motion_Tower_Climbing", loader = L.motion };
	{ key = "game_motion_tower_climbing_tired", default = nil, config = "Game_Chara_Motion_Tower_Climbing_Tired", loader = L.motion, fallbacks = { "game_motion_tower_climbing" } };
	{ key = "game_motion_tower_running", default = nil, config = "Game_Chara_Motion_Tower_Running", loader = L.motion };
	{ key = "game_motion_tower_running_tired", default = nil, config = "Game_Chara_Motion_Tower_Running_Tired", loader = L.motion, fallbacks = { "game_motion_tower_running" } };
	{ key = "game_motion_tower_clear", default = nil, config = "Game_Chara_Motion_Tower_Clear", loader = L.motion };
	{ key = "game_motion_tower_clear_tired", default = nil, config = "Game_Chara_Motion_Tower_Clear_Tired", loader = L.motion, fallbacks = { "game_motion_tower_clear" } };
	{ key = "game_motion_tower_fail", default = nil, config = "Game_Chara_Motion_Tower_Fail", loader = L.motion };

	{ key = "game_beat_normal", default = 1, config = "Game_Chara_Beat_Normal", loader = L.beat };
	{ key = "game_beat_clear", default = 1, config = "Game_Chara_Beat_Clear", loader = L.beat };
	{ key = "game_beat_clear_max", default = 1, config = "Game_Chara_Beat_ClearMax", loader = L.beat, fallbacks = { "game_beat_clear" } };
	{ key = "game_beat_gogo", default = 1, config = "Game_Chara_Beat_GoGo", loader = L.beat };
	{ key = "game_beat_gogo_max", default = 1, config = "Game_Chara_Beat_GoGoMax", loader = L.beat, fallbacks = { "game_beat_gogo" } };
	{ key = "game_beat_miss", default = 1, config = "Game_Chara_Beat_Miss", loader = L.beat };
	{ key = "game_beat_miss_down", default = 1, config = "Game_Chara_Beat_MissDown", loader = L.beat };
	{ key = "game_beat_10combo", default = 1.5, config = "Game_Chara_Beat_10Combo", loader = L.beat };
	{ key = "game_beat_10combo_max", default = 1.5, config = "Game_Chara_Beat_10ComboMax", loader = L.beat };
	{ key = "game_beat_cleared", default = 1.5, config = "Game_Chara_Beat_Cleared", loader = L.beat };
	{ key = "game_beat_failed", default = 1.5, config = "Game_Chara_Beat_Failed", loader = L.beat };
	{ key = "game_beat_clearout", default = 1.5, config = "Game_Chara_Beat_ClearOut", loader = L.beat };
	{ key = "game_beat_clearin", default = 1.5, config = "Game_Chara_Beat_ClearIn", loader = L.beat };
	{ key = "game_beat_soulout", default = 1.5, config = "Game_Chara_Beat_SoulOut", loader = L.beat };
	{ key = "game_beat_soulin", default = 1.5, config = "Game_Chara_Beat_SoulIn", loader = L.beat };
	{ key = "game_beat_missin", default = 1, config = "Game_Chara_Beat_MissIn", loader = L.beat };
	{ key = "game_beat_missdownin", default = 1, config = "Game_Chara_Beat_MissDownIn", loader = L.beat };
	{ key = "game_beat_return", default = 1.5, config = "Game_Chara_Beat_Return", loader = L.beat };
	{ key = "game_beat_gogostart", default = 1.5, config = "Game_Chara_Beat_GoGoStart", loader = L.beat };
	{ key = "game_beat_gogostart_clear", default = 1.5, config = "Game_Chara_Beat_GoGoStartClear", loader = L.beat };
	{ key = "game_beat_gogostart_max", default = 1.5, config = "Game_Chara_Beat_GoGoStartMax", loader = L.beat };
	{ key = "game_beat_balloon_breaking", default = 0.25, config = "Game_Chara_Beat_Balloon_Breaking", loader = L.beat };
	{ key = "game_beat_balloon_broke", default = 2.0, config = "Game_Chara_Beat_Balloon_Broke", loader = L.beat };
	{ key = "game_beat_balloon_miss", default = 2.0, config = "Game_Chara_Beat_Balloon_Miss", loader = L.beat };
	{ key = "game_beat_kusudama_breaking", default = 0.25, config = "Game_Chara_Beat_Kusudama_Breaking", loader = L.beat };
	{ key = "game_beat_kusudama_idle", default = 1.0, config = "Game_Chara_Beat_Kusudama_Idle", loader = L.beat };
	{ key = "game_beat_kusudama_broke", default = 2.0, config = "Game_Chara_Beat_Kusudama_Broke", loader = L.beat };
	{ key = "game_beat_kusudama_miss", default = 2.0, config = "Game_Chara_Beat_Kusudama_Miss", loader = L.beat };

	{ key = "game_beat_tower_standing", default = 1.0, config = "Game_Chara_Beat_Tower_Standing", loader = L.beat };
	{ key = "game_beat_tower_standing_tired", default = 1.0, config = "Game_Chara_Beat_Tower_Standing_Tired", loader = L.beat };
	{ key = "game_beat_tower_climbing", default = 1.0, config = "Game_Chara_Beat_Tower_Climbing", loader = L.beat };
	{ key = "game_beat_tower_climbing_tired", default = 1.0, config = "Game_Chara_Beat_Tower_Climbing_Tired", loader = L.beat };
	{ key = "game_beat_tower_running", default = 1.0, config = "Game_Chara_Beat_Tower_Running", loader = L.beat };
	{ key = "game_beat_tower_running_tired", default = 1.0, config = "Game_Chara_Beat_Tower_Running_Tired", loader = L.beat };
	{ key = "game_beat_tower_clear", default = 1.0, config = "Game_Chara_Beat_Tower_Clear", loader = L.beat };
	{ key = "game_beat_tower_clear_tired", default = 1.0, config = "Game_Chara_Beat_Tower_Clear_Tired", loader = L.beat };
	{ key = "game_beat_tower_fail", default = 1.0, config = "Game_Chara_Beat_Tower_Fail", loader = L.beat };

	{ key = "result_offset", default = { pos = VECTOR2:CreateVector2(0, 0); mode = OFFSET_MODE_RESULT; v1_scale = 1; },
		config = "Result_Offset", loader = L.offset };

	{ key = "result_motion_normal", default = nil, config = "Result_Chara_Motion_Normal", loader = L.motion };
	{ key = "result_motion_clear", default = nil, config = "Result_Chara_Motion_Clear", loader = L.motion };
	{ key = "result_motion_failed_in", default = nil, config = "Result_Chara_Motion_Failed_In", loader = L.motion };
	{ key = "result_motion_failed", default = nil, config = "Result_Chara_Motion_Failed", loader = L.motion };
	{ key = "result_beat_normal", default = 1, config = "Result_Chara_Beat_Normal", loader = L.beat, duration = "Chara_Result_Normal_AnimationDuration" };
	{ key = "result_beat_clear", default = 1, config = "Result_Chara_Beat_Clear", loader = L.beat, duration = "Chara_Result_Clear_AnimationDuration" };
	{ key = "result_beat_failed_in", default = 1, config = "Result_Chara_Beat_Failed_In", loader = L.beat, duration = "Chara_Result_Failed_In_AnimationDuration" };
	{ key = "result_beat_failed", default = 1, config = "Result_Chara_Beat_Failed", loader = L.beat, duration = "Chara_Result_Failed_AnimationDuration" };
} end

local function csarray_to_motiontable(csarray)
	local luatable = {}
	for i = 1, csarray.Length, 1 do
		luatable[i] = csarray[i - 1] + 1
	end
	return luatable
end

local chara_config_loader = {} -- (Def, Ini, ValueDefault)
function chara_config_loader.bool(D, I, V) return I:GetBool(D.config, V) end
function chara_config_loader.double(D, I, V) return I:GetDouble(D.config, V) end
function chara_config_loader.string(D, I, V) return I:GetString(D.config, V) end
function chara_config_loader.motion(D, I, V)
	local array = I:GetIntArray(D.config)
	return (array.Length >= 1) and csarray_to_motiontable(array) or V
end
function chara_config_loader.beat(D, I, V)
	local R = V
	if D.duration ~= nil then
		ms_per_beat = D.ms_per_beat
		if ms_per_beat == nil then ms_per_beat = 1000.0 end
		R = I:GetDouble(D.duration, V * ms_per_beat) / ms_per_beat
	end
	return I:GetDouble(D.config, R)
end
function chara_config_loader.int_xy(D, I, V)
	local array = I:GetIntArray(D.config)
	return (array.Length == 2) and VECTOR2:CreateVector2(array[0], array[1]) or V
end
function chara_config_loader.ints(D, I, V)
	local array = I:GetIntArray(D.config)
	return (array.Length >= 1) and array or V
end
function chara_config_loader.int_P1(D, I, V)
	local array = I:GetIntArray(D.config)
	if array.Length >= 1 then return array[0] end
	return V
end
function chara_config_loader.offset(D, I, V)
	-- make a copy to keep the def table intact
	local R = { pos = VECTOR2:CreateVector2(V.pos.X, V.pos.Y); mode = V.mode; v1_scale = V.v1_scale; }
	R.pos = chara_config_loader.int_xy({ config = D.config }, I, R.pos)
	if D.x_P1 ~= nil then R.pos.X = chara_config_loader.int_P1({ config = D.x_P1 }, I, R.pos.X) end
	if D.y_P1 ~= nil then R.pos.Y = chara_config_loader.int_P1({ config = D.y_P1 }, I, R.pos.Y) end
	if D.v1_scale ~= nil then R.v1_scale = I:GetDouble(D.v1_scale, R.v1_scale) end
	return R
end

local function load_config()
	local chara_config_defs = load_chara_config_defs(chara_config_loader)
	local chara_config_ini = INILOADER:LoadIni("CharaConfig.txt")
	for i, v in ipairs(chara_config_defs) do
		-- query all fallback configs from the most falled back config
		-- because there is no Lua API to detect whether the config is defined
		local value = v.default
		local fallbacks = v.fallbacks or {}
		for i = #fallbacks, 1, -1 do
			local fallback = chara_config[fallbacks[i]]
			if fallback ~= nil then
				value = fallback
			end
		end
		if v.loader ~= nil then
			value = v:loader(chara_config_ini, value)
		end
		chara_config[v.key] = value
	end
end
load_config()

local AnimationData = {
	new = function()
		local obj = {
			offset = VECTOR2:CreateVector2(0, 0);
			duration = 1000;
			beat = 1;
			value = 0.0;
			update = function(self, delta, looping)
				return false
			end;
			draw = function(self, x, y, scaleX, scaleY, opacity, color, overrideOffset, anchor, clip_w, clip_h, clip_x, clip_y, rotation, blendMode, wrapMode)
			end;
			dispose = function(self)
			end;
		}
		return obj
	end;
}

-- flip is negative scale and flipping anchor point
local function flip_anchor(anchor, flipX, flipY)
	anchor = anchor:lower()
	if flipX then
		if anchor:find("left") then
			anchor = anchor:gsub("left", "right")
		elseif anchor:find("right") then
			anchor = anchor:gsub("right", "left")
		end
	end
	if flipY then
		if anchor:find("top") then
			anchor = anchor:gsub("top", "bottom")
		elseif anchor:find("bottom") then
			anchor = anchor:gsub("bottom", "top")
		end
	end
	return anchor
end

local animation_builder = {}

-- ==== Miku 120fps+ Procedural Motion Engine (PA2) ====
-- Runs on OpenTaiko's uncapped draw/update loop using continuous float self.value (0..1)
-- Zero extra VRAM; all squash/stretch pivots strictly at Miku's grounded feet (no foot-slip).
local PROC_PROFILE = {
	["10combo"]                 = "jump",
	["Clearin"]                 = "jump",
	["Menu_Select"]             = "jump",
	["Menu_Start"]              = "jump",
	["Title_Entry"]             = "jump",
	["Tower_Char/Clear"]        = "jump",

	["GoGo"]                    = "gogo",
	["GoGo_Max"]                = "gogo",

	["Normal"]                  = "dance",
	["Clear"]                   = "dance",
	["Clear_Max"]               = "dance",
	["Menu_Loop"]               = "dance",
	["Menu_Wait"]               = "dance",
	["Title_Normal"]            = "dance",
	["Result_Normal"]           = "dance",
	["Result_Clear"]            = "dance",
	["Tower_Char/Standing"]     = "dance",
	["Tower_Char/Running"]      = "dance",
	["Tower_Char/Climbing"]     = "dance",

	["10combo_Max"]             = "spin",
	["Cleared"]                 = "spin",
	["GoGoStart"]               = "spin",
	["GoGoStart_Clear"]         = "spin",
	["GoGoStart_Max"]           = "spin",
	["Soulin"]                  = "spin",

	["Failed"]                  = "sad_loop",
	["Miss"]                    = "sad_loop",
	["MissDown"]                = "sad_loop",
	["Result_Failed"]           = "sad_loop",
	["Tower_Char/Climbing_Tired"] = "sad_loop",
	["Tower_Char/Fail"]         = "sad_loop",
	["Tower_Char/Running_Tired"]  = "sad_loop",
	["Tower_Char/Standing_Tired"] = "sad_loop",

	["ClearOut"]                = "sad_in",
	["SoulOut"]                 = "sad_in",
	["MissIn"]                  = "sad_in",
	["MissDownIn"]              = "sad_in",
	["Result_Failed_In"]        = "sad_in",

	["Return"]                  = "return",
	["Tower_Char/Clear_Tired"]  = "return",
}

local function proc_smoothstep(t)
	if t <= 0.0 then return 0.0 end
	if t >= 1.0 then return 1.0 end
	return t * t * (3.0 - 2.0 * t)
end

local function proc_beat_bounce(beat_pos, sq_amp, lift_amp, hop_px, sway_px)
	local ph = math.fmod(beat_pos, 1.0)
	if ph < 0.0 then ph = ph + 1.0 end
	local s = 0.0
	local u = 0.0
	if ph < 0.25 then
		s = math.sin((ph / 0.25) * math.pi)
	elseif ph < 0.85 then
		u = math.sin(((ph - 0.25) / 0.60) * math.pi)
	end
	local sy = 1.0 - sq_amp * s + lift_amp * u
	local sx = 1.0 / math.sqrt(sy)
	local dy = -hop_px * u
	local dx = sway_px * math.sin(beat_pos * math.pi)
	return dx, dy, sx, sy
end

local function compute_procedural_motion(dir_name, value, beat)
	local prof = PROC_PROFILE[dir_name]
	if prof == nil then
		return 0.0, 0.0, 1.0, 1.0, 337.0, 329.0
	end
	local v = value or 0.0
	if v ~= v then v = 0.0 end
	if v < 0.0 then v = 0.0 elseif v > 1.0 then v = 1.0 end
	local b = (beat ~= nil and beat > 0) and beat or 1.0

	if prof == "jump" then
		-- Matches Video #1 F134-F146 continuously at 120fps+:
		-- 0..0.625 airborne arc (bottomY 282->peak 240->296, relative to neutral jump sprite at 296)
		-- 0.625..0.8125 bent-knee landing squash cushion (pivot at feet y=329)
		-- 0.8125..1.0 upright stand damped rebound settle
		if v < 0.625 then
			local u = v / 0.625
			local dy
			if u <= 0.45 then
				dy = -14.0 - 42.0 * math.sin((u / 0.45) * math.pi * 0.5)
			else
				dy = -56.0 * math.cos(((u - 0.45) / 0.55) * math.pi * 0.5)
			end
			local pop = math.sin(u * math.pi)
			local sx = 1.0 + 0.092 * pop
			local sy = 1.0 + 0.075 * pop
			return 0.0, dy, sx, sy, 337.0, 296.0
		elseif v < 0.8125 then
			local u = (v - 0.625) / 0.1875
			local imp = (1.0 - u) * (1.0 - u)
			local sy = 1.0 - 0.048 * imp
			local sx = 1.0 + 0.034 * imp
			return 0.0, 0.0, sx, sy, 337.0, 329.0
		else
			local u = (v - 0.8125) / 0.1875
			local ov = math.sin(u * math.pi) * (1.0 - u)
			local sy = 1.0 + 0.024 * ov
			local sx = 1.0 - 0.014 * ov
			return 0.0, 0.0, sx, sy, 337.0, 329.0
		end

	elseif prof == "gogo" then
		-- 120fps smooth +80px left<->right stage glide + energetic BPM beat bounce
		local glideX = 0.0
		local turnHop = 0.0
		if v < 0.4375 then
			glideX = 0.0
		elseif v < 0.5000 then
			local tu = (v - 0.4375) / 0.0625
			glideX = 80.0 * proc_smoothstep(tu)
			turnHop = -3.5 * math.sin(tu * math.pi)
		elseif v < 0.9375 then
			glideX = 80.0
		else
			local tu = (v - 0.9375) / 0.0625
			glideX = 80.0 * (1.0 - proc_smoothstep(tu))
			turnHop = -3.5 * math.sin(tu * math.pi)
		end
		local bdx, bdy, sx, sy = proc_beat_bounce(v * b, 0.038, 0.022, 3.5, 3.0)
		return glideX + bdx, bdy + turnHop, sx, sy, 323.0, 329.0

	elseif prof == "dance" then
		local dx, dy, sx, sy = proc_beat_bounce(v * b, 0.032, 0.018, 2.8, 3.2)
		return dx, dy, sx, sy, 323.0, 329.0

	elseif prof == "spin" then
		-- 24f 9-pose spin: 0..13/24 pirouette, 13/24..0.72 landing settle, 0.72..1.0 alive hold
		local spinEnd = 13.0 / 24.0
		if v < spinEnd then
			local u = v / spinEnd
			local arc = math.sin(u * math.pi)
			return 0.0, -4.5 * arc, 1.0 + 0.024 * arc, 1.0 + 0.014 * arc, 333.0, 329.0
		elseif v < 0.72 then
			local u = (v - spinEnd) / (0.72 - spinEnd)
			local sq = math.sin(u * math.pi * 1.5) * (1.0 - u)
			local sy = 1.0 - 0.034 * sq
			local sx = 1.0 / math.sqrt(sy)
			return 0.0, 0.0, sx, sy, 333.0, 329.0
		else
			local u = (v - 0.72) / 0.28
			local sy = 1.0 + 0.008 * math.sin(u * math.pi)
			local sx = 1.0 / math.sqrt(sy)
			return 0.0, 0.0, sx, sy, 333.0, 329.0
		end

	elseif prof == "sad_loop" then
		local br = 0.5 - 0.5 * math.cos(v * math.pi * 4.0)
		local sy = 1.0 - 0.018 * br
		local sx = 1.0 / math.sqrt(sy)
		return 0.0, 0.0, sx, sy, 335.0, 329.0

	elseif prof == "sad_in" then
		local imp = math.max(0.0, 1.0 - v * 2.2)
		local sy = 1.0 - 0.042 * imp * imp + 0.010 * math.sin(v * math.pi)
		local sx = 1.0 / math.sqrt(sy)
		return 0.0, 0.0, sx, sy, 335.0, 329.0

	elseif prof == "return" then
		if v >= 0.50 and v < 0.70 then
			local u = (v - 0.50) / 0.20
			local sy = 1.0 - 0.030 * math.sin(u * math.pi)
			local sx = 1.0 / math.sqrt(sy)
			return 0.0, 0.0, sx, sy, 335.0, 329.0
		end
		return 0.0, 0.0, 1.0, 1.0, 335.0, 329.0
	end

	return 0.0, 0.0, 1.0, 1.0, 337.0, 329.0
end

local function anchor_source_point(anchor_str, w, h)
	local ax = w * 0.5
	local ay = h * 0.5
	if anchor_str:find("left") then ax = 0.0
	elseif anchor_str:find("right") then ax = w end
	if anchor_str:find("top") then ay = 0.0
	elseif anchor_str:find("bottom") then ay = h end
	return ax, ay
end

function animation_builder.animation(animation_def)
	local dir = animation_def.dir
	if dir == nil then
		return nil
	end


	local motion = animation_def.motion
	local beat = animation_def.beat
	if beat == nil then
		beat = 1
	end
	local offset = animation_def.offset
	if offset == nil then
		offset = { pos = VECTOR2:CreateVector2(0, 0); mode = OFFSET_MODE_MENU; v1_scale = 1.0; }
	end

	local dir_name = animation_def.dir

	local animation_data = nil
	if STORAGE:DirectoryExists(dir_name) then
		animation_data = AnimationData.new()
		animation_data.offset = offset
		animation_data.beat = beat

		local files = STORAGE:GetFiles(dir_name, "*.png")
		local frames = {}
		for i = 1, files.Length, 1 do
			local file_path = dir_name.."/"..tostring(i - 1)..".png"
			if STORAGE:FileExists(file_path) then
				frames[i] = TEXTURE:CreateTexture(file_path)
			else
				break
			end
		end

		animation_data.motion = {}
		if motion ~= nil then
			animation_data.motion = motion
		else
			for i = 1, #frames, 1 do
				animation_data.motion[i] = i
			end
		end

		animation_data.frames = frames
		animation_data.frame_index = 0
		animation_data.dir_name = dir_name
		animation_data.update = function(self, delta, looping)
			local speed = 1000 / self.duration / self.beat
			local value = self.value + (speed * delta)
			if looping then
				value = math.fmod(value, 1)
			else
				value = math.min(value, 1)
			end
			if 0 * value == 0 * value then  -- finite
				self.value = value
			end

			local length = #self.motion
			local motion_index = math.min(math.floor(self.value * length), length - 1) + 1
			self.frame_index = self.motion[motion_index]

			if looping then
				return false
			else
				return self.value >= 1
			end
		end
		animation_data.draw = function(self, x, y, scaleX, scaleY, opacity, color, overrideOffset, anchor, clip_w, clip_h, clip_x, clip_y, rotation, blendMode, wrapMode, player_count, ai_battle_mode)
			local frame = self.frames[self.frame_index]

			local offset = overrideOffset or self.offset
			if offset.mode == OFFSET_MODE_GAME and ai_battle_mode then
				offset = chara_config.game_ai_offset -- replace game_offset
			end
			local offsetX = offset.pos.X
			local offsetY = offset.pos.Y

			local theme_resolution = THEME:GetResolution()
			local baseScale = theme_resolution.Y / chara_config.resolution.Y
			-- negative scale here represents flipping around center, not around anchor
			local flipX = scaleX < 0
			local flipY = scaleY < 0
			local orig_scaleY = math.abs(scaleY)
			scaleX = scaleX * baseScale
			scaleY = scaleY * baseScale

			if chara_config.legacy_mode then
				local eff_v1 = offset.v1_scale
				-- Stock CharaScript hardcodes v1_scale=1.25 assuming Game_Chara_Scale=0.8 (0.8*1.25=1.0).
				-- On skins with Game_Chara_Scale=0.9 (e.g. TatsujinMod), 0.9*1.25=1.125 stretches 276px -> 310.5px,
				-- sinking Miku's feet ~20px behind the Y=276 lane border. Normalize 1P/2P to exact 1.0 (540x276).
				if offset.mode == OFFSET_MODE_GAME and player_count <= 2 and orig_scaleY > 0.01 then
					eff_v1 = 1.0 / orig_scaleY
				end
				scaleX = scaleX * eff_v1
				scaleY = scaleY * eff_v1
			end

			offsetX = offsetX * (theme_resolution.X / chara_config.resolution.X)
			offsetY = offsetY * (theme_resolution.Y / chara_config.resolution.Y)

			if frame ~= nil then
				local finalAnchor = nil
				local isCropped = (anchor ~= nil and clip_w ~= nil and clip_w > 0)
				if anchor ~= nil then
					finalAnchor = flip_anchor(anchor, flipX, flipY)
				else
					local baseAnchor = "bottom"
					if chara_config.legacy_mode then
						if offset.mode == OFFSET_MODE_GAME then
							baseAnchor = "topleft"
							local size = (player_count > 2) and math.abs(scaleY) / baseScale or 1
							offsetX = offsetX - 250 / 1080.0 * theme_resolution.Y * size
							offsetY = offsetY - 276 / 1080.0 * theme_resolution.Y * size
						elseif offset.mode == OFFSET_MODE_GAME_AI then
							baseAnchor = "bottomleft"
						elseif offset.mode == OFFSET_MODE_GAME_BALLOON then
							baseAnchor = "topleft"
							offsetX = offsetX - 470 / 1080.0 * theme_resolution.Y
							offsetY = offsetY - 256 / 1080.0 * theme_resolution.Y
						elseif offset.mode == OFFSET_MODE_GAME_KUSUDAMA then
							baseAnchor = "topleft"
							offsetX = offsetX - 471 / 1080.0 * theme_resolution.Y
							offsetY = offsetY - 265 / 1080.0 * theme_resolution.Y
						elseif offset.mode == OFFSET_MODE_MENU then
						elseif offset.mode == OFFSET_MODE_RESULT then
						end
					end
					finalAnchor = flip_anchor(baseAnchor, flipX, flipY)
				end

				-- Apply 120fps+ procedural motion (only on uncropped 675x345 character frames)
				local drawScaleX = scaleX
				local drawScaleY = scaleY
				if not isCropped and frame.Width == 675 and frame.Height == 345 then
					local pDx, pDy, pSX, pSY, pivX, pivY = compute_procedural_motion(self.dir_name, self.value, self.beat)
					if pDx ~= 0.0 or pDy ~= 0.0 or pSX ~= 1.0 or pSY ~= 1.0 then
						local absSX = math.abs(scaleX)
						local absSY = math.abs(scaleY)
						local ancX, ancY = anchor_source_point(finalAnchor, frame.Width, frame.Height)
						local effPivX = flipX and (frame.Width - pivX) or pivX
						local effPivY = flipY and (frame.Height - pivY) or pivY
						offsetX = offsetX - (effPivX - ancX) * absSX * (pSX - 1.0) + (flipX and -pDx or pDx) * absSX
						offsetY = offsetY - (effPivY - ancY) * absSY * (pSY - 1.0) + (flipY and -pDy or pDy) * absSY
						drawScaleX = scaleX * pSX
						drawScaleY = scaleY * pSY
					end
				end

				frame:SetScale(drawScaleX, drawScaleY)
				frame:SetOpacity(opacity / 255.0)
				frame:SetColor(color)
				if rotation and rotation ~= 0 then frame:SetRotation(rotation) end
				if blendMode then frame:SetBlendMode(blendMode) end
				if wrapMode then frame:SetWrapMode(wrapMode) end
				if isCropped then
					local abs_sx = math.abs(drawScaleX)
					local abs_sy = math.abs(drawScaleY)
					local src_x = math.floor((clip_x or 0) / abs_sx)
					local src_y = math.floor((clip_y or 0) / abs_sy)
					local src_w = math.ceil(clip_w / abs_sx)
					local src_h = math.ceil((clip_h ~= nil and clip_h > 0) and clip_h / abs_sy or frame.Height)
					frame:DrawRectAtAnchor(x + offsetX, y + offsetY, src_x, src_y, src_w, src_h, finalAnchor)
				else
					frame:DrawAtAnchor(x + offsetX, y + offsetY, finalAnchor)
				end
				frame:SetOpacity(1.0)
				frame:SetRotation(0)
				frame:SetBlendMode("normal")
			end
		end
		animation_data.dispose = function(self)
			for i = 1, #self.frames, 1 do
				self.frames[i]:Dispose()
			end
			self.frames = nil
		end
	end

	return animation_data
end

function animation_builder.preview()
	animation_data = AnimationData.new()

	local preview = nil
	if STORAGE:FileExists("Preview.png") then
		preview = TEXTURE:CreateTexture("Preview.png")
	elseif STORAGE:FileExists("Normal/0.png") then
		preview = TEXTURE:CreateTexture("Normal/0.png")
	end
	animation_data.preview = preview

	animation_data.draw = function(self, x, y, scaleX, scaleY, opacity, color, overrideOffset, anchor, clip_w, clip_h, clip_x, clip_y, rotation, blendMode, wrapMode, player_count, ai_battle_mode)
		local theme_resolution = THEME:GetResolution()
		local baseScale = theme_resolution.Y / chara_config.resolution.Y
		scaleX = scaleX * baseScale
		scaleY = scaleY * baseScale

		local frame = self.preview
		if frame ~= nil then
			frame:SetScale(scaleX, scaleY)
			frame:SetOpacity(opacity / 255.0)
			frame:SetColor(color)
			if rotation and rotation ~= 0 then frame:SetRotation(rotation) end
			if blendMode then frame:SetBlendMode(blendMode) end
			if wrapMode then frame:SetWrapMode(wrapMode) end
			frame:DrawAtAnchor(x, y, "center")
			frame:SetOpacity(1.0)
			frame:SetRotation(0)
			frame:SetBlendMode("normal")
		end
	end
	animation_data.dispose = function(self)
		if self.preview ~= nil then
			self.preview:Dispose()
		end
	end

	return animation_data
end

function animation_builder.render()
	animation_data = AnimationData.new()
	if STORAGE:FileExists("Render.png") then
		animation_data.render = TEXTURE:CreateTexture("Render.png")
	end

	animation_data.draw = function(self, x, y, scaleX, scaleY, opacity, color, overrideOffset, anchor, clip_w, clip_h, clip_x, clip_y, rotation, blendMode, wrapMode, player_count, ai_battle_mode)
		local theme_resolution = THEME:GetResolution()
		local baseScale = theme_resolution.Y / chara_config.resolution.Y
		scaleX = scaleX * baseScale
		scaleY = scaleY * baseScale

		local frame = self.render
		if frame ~= nil then
			frame:SetScale(scaleX, scaleY)
			frame:SetOpacity(opacity / 255.0)
			frame:SetColor(color)
			if rotation and rotation ~= 0 then frame:SetRotation(rotation) end
			if blendMode then frame:SetBlendMode(blendMode) end
			if wrapMode then frame:SetWrapMode(wrapMode) end
			if clip_w ~= nil and clip_w > 0 then
				-- The caller supplies all four crop values in theme-pixel units.
				-- Divide by the combined scale to obtain source-texture pixel coordinates.
				local abs_sx = math.abs(scaleX)
				local abs_sy = math.abs(scaleY)
				local src_x = math.floor((clip_x or 0) / abs_sx)
				local src_y = math.floor((clip_y or 0) / abs_sy)
				local src_w = math.ceil(clip_w / abs_sx)
				local src_h = math.ceil((clip_h ~= nil and clip_h > 0) and clip_h / abs_sy or frame.Height)
				frame:DrawRectAtAnchor(x, y, src_x, src_y, src_w, src_h, "topleft")
			else
				frame:Draw(x, y)
			end
			frame:SetOpacity(1.0)
			frame:SetRotation(0)
			frame:SetBlendMode("normal")
		end
	end
	animation_data.dispose = function(self)
		if self.render ~= nil then
			self.render:Dispose()
		end
	end

	return animation_data
end

animation_defs = load_animation_defs(chara_config, animation_builder)

function availableAnimation(animationType)
	return animations[animationType] ~= nil
end

-- Miku continuous BPM beat-phase tracker:
-- Keeps looping dance states (Normal/Clear/Clear_Max/GoGo/GoGo_Max) locked to cumulative song beats
-- so 10combo/ClearIn/GoGoStart/Balloon_Broke never reset Miku back to frame 0 (LEFT side)!
local LOOP_ANIMS = {
	[CHARACTER.ANIM_GAME_NORMAL] = true;
	[CHARACTER.ANIM_GAME_CLEAR] = true;
	[CHARACTER.ANIM_GAME_MAX] = true;
	[CHARACTER.ANIM_GAME_GOGO] = true;
	[CHARACTER.ANIM_GAME_GOGO_MAX] = true;
}
local shared_beat_phase = 0.0

local function sync_loop_phase(animation_data)
	if animation_data == nil or animation_data.beat == nil or animation_data.beat <= 0 then return end
	if animation_data.motion == nil or #animation_data.motion == 0 then return end
	local v = math.fmod(shared_beat_phase / animation_data.beat, 1.0)
	if v < 0 then v = v + 1.0 end
	if 0 * v == 0 * v then
		animation_data.value = v
	end
	local length = #animation_data.motion
	local motion_index = math.min(math.floor(animation_data.value * length), length - 1) + 1
	animation_data.frame_index = animation_data.motion[motion_index]
end

function loadAnimation(animationType)
	if animationType == CHARACTER.ANIM_GAME_NORMAL then
		shared_beat_phase = 0.0
	end
	animations[animationType] = animation_defs[animationType]:builder()
end

function disposeAnimation(animationType)
	local animation_data = animations[animationType]
	if animation_data ~= nil then
		animation_data:dispose()
	end
	animations[animationType] = nil
end

function setAnimationDuration(animationType, duration)
	local animation_data = animations[animationType]
	if animation_data ~= nil then
		animation_data.duration = duration
	end
end

function resetAnimationCounter(animationType)
	local animation_data = animations[animationType]
	if animation_data ~= nil then
		if LOOP_ANIMS[animationType] then
			sync_loop_phase(animation_data)
		else
			animation_data.value = 0
		end
	end
end

function loadVoice(voiceType)
	if voice_files[voiceType] ~= nil then
		voices[voiceType] = SOUND:CreateVoice(voice_files[voiceType])
	end
end

function disposeVoice(voiceType)
	local voice = voices[voiceType]
	if voice ~= nil then
		voice:Dispose()
	end
	voices[voiceType] = nil
end

function playVoice(voiceType)
	local voice = voices[voiceType]
	if voice ~= nil then
		voice:Play()
	end
end

function update(delta, animationType, looping)
	if not availableAnimation(animationType) then
		return false
	end

	local animation = animations[animationType]
	if animation ~= nil then
		-- Advance shared musical beat counter using live BPM duration every gameplay frame
		if delta ~= nil and delta > 0 and animation.duration ~= nil and animation.duration > 0 then
			local delta_beats = delta * (1000.0 / animation.duration)
			if 0 * delta_beats == 0 * delta_beats and delta_beats < 16.0 then
				shared_beat_phase = shared_beat_phase + delta_beats
			end
		end
		if looping and LOOP_ANIMS[animationType] then
			sync_loop_phase(animation)
			return false
		end
		return animation:update(delta, looping)
	else
		return false
	end
end

function draw(animationType, x, y, scaleX, scaleY, opacity, color, contextType, anchor, clip_w, clip_h, clip_x, clip_y, rotation, blendMode, wrapMode, gradientMap)
	-- 2 for 1/2 players, 4 for 3/4 players, 5 for 5 players
	local player_count = (CONFIG.PlayerCount <= 2) and 2 or (CONFIG.PlayerCount <= 4) and 4 or 5
	local ai_battle_mode = CONFIG.IsAIBattleMode
	if not availableAnimation(animationType) then
		return
	end

	local animation = animations[animationType]
	if animation ~= nil then
		local overrideOffset = nil
		if contextType ~= nil and contextType ~= animationType then
			overrideOffset = animation_defs[contextType].offset
		end
		if gradientMap ~= nil then GRADIENT:SetActive(gradientMap) end
		animation:draw(x, y, scaleX, scaleY, opacity, color, overrideOffset, anchor, clip_w, clip_h, clip_x, clip_y, rotation, blendMode, wrapMode, player_count, ai_battle_mode)
		if gradientMap ~= nil then GRADIENT:ClearActive() end
	end
end

-- Returns the drawn dimensions (W, H) of the current animation frame scaled to the theme resolution.
-- Handles both regular animations (.frames) and the render animation (.render).
function getDrawSize(animationType)
	if not availableAnimation(animationType) then
		return 0, 0
	end
	local animation = animations[animationType]
	if animation == nil then return 0, 0 end

	local theme_resolution = THEME:GetResolution()
	local baseScale = theme_resolution.Y / chara_config.resolution.Y

	local frame = nil
	if animation.render ~= nil then
		-- ANIM_RENDER stores the texture in .render instead of .frames
		frame = animation.render
	elseif animation.frames ~= nil then
		local fi = animation.frame_index
		if fi == nil or fi == 0 then fi = 1 end
		frame = animation.frames[fi]
	end

	if frame == nil then return 0, 0 end
	return frame.Width * baseScale, frame.Height * baseScale
end

-- Returns the AI battle base position (theme pixels) for the given 0-based player index
-- charaScale: the C#-side scale applied to the character (Game_Chara_Scale_AI).
-- Returns nil when Game_Chara_X_AI / Game_Chara_Y_AI are absent in CharaConfig.txt.
function getAIBattlePosition(player, charaScale)
	if chara_config.ai_positions_x == nil or chara_config.ai_positions_y == nil then
		return nil
	end
	if chara_config.ai_positions_x.Length <= player or chara_config.ai_positions_y.Length <= player then
		return nil
	end
	charaScale = charaScale or 1.0
	local theme_resolution = THEME:GetResolution()
	local rx = theme_resolution.X / chara_config.resolution.X
	local ry = theme_resolution.Y / chara_config.resolution.Y
	-- Desired final position in theme pixels.
	local final_x = chara_config.ai_positions_x[player] * rx
	local final_y = chara_config.ai_positions_y[player] * ry
	return final_x, final_y
end
