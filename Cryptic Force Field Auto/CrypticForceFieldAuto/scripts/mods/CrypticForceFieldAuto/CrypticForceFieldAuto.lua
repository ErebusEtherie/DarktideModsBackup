-- CrypticForceFieldAuto v1.0.5 力场护盾自动开启
-- 作者：B站、抖音 josef0464
-- 反馈：Discord https://discord.gg/XQHduCapd  QQ 群 611624374
local mod = get_mod("CrypticForceFieldAuto")

local MOD_VERSION = "1.0.5"
local DEV_BUILD   = false

local ABILITY_TYPE = "grenade_ability"
local ABILITY_NAME = "cryptic_force_field"
local TALENT_RULE = "cryptic_force_field_increased_duration_and_extra_explosion"
local CHARGE_KEYWORD = "cryptic_grenade_ability_force_field"

local BASE_DURATION = 8
local LONG_DURATION = 12
local BURST_WINDOW = 1.5
local FULL_RATIO = 0.999
local PULSE_TIME = 0.06
local HOLD_LOG_GAP = 5

local CFG = {
	auto_cast = true,
	combined_threshold = 50,
	combined_drop_threshold = 15,
	keep_charges = 0,
}

local S = {
	unit = nil,
	health = nil,
	toughness = nil,
	ability = nil,
	talent = nil,
	buff = nil,
	is_force_field = false,
	logged_ff = false,
	duration = BASE_DURATION,
	shield_active = false,
	pulse_until = 0,
	armed = true,
	last_hold_log = -100,
	last_ranged_hit = -100,
	prev_ratio = nil,
	drops = {},
	n_cast = 0,
}

local _log_file = nil
local _log_failed = false

local function log_in_mission()
	local ok, name = pcall(function()
		local gm = Managers and Managers.state and Managers.state.game_mode
		return gm and gm:game_mode_name()
	end)
	return ok and type(name) == "string" and name ~= "hub" and name ~= "prologue_hub" and name ~= "shooting_range"
end

local function now()
	local mt = Managers and Managers.time
	if not mt then
		return 0
	end
	local ok, t = pcall(mt.time, mt, "main")
	if ok and type(t) == "number" then
		return t
	end
	return 0
end

local function log_line(fmt, ...)
	if not (DEV_BUILD or mod:get("debug_log")) then
		return
	end
	if _log_failed then
		return
	end

	if not _log_file then
		local _io = (Mods and Mods.lua and Mods.lua.io) or rawget(_G, "io")
		local _os = (Mods and Mods.lua and Mods.lua.os) or rawget(_G, "os")
		if not (_io and _os) then
			_log_failed = true
			return
		end
		local dir_rel = "./../mods/CrypticForceFieldAuto/logs"
		local dir_win = ".." .. "\\" .. "mods" .. "\\" .. "CrypticForceFieldAuto" .. "\\" .. "logs"
		local name = _os.date("%Y-%m-%d_%H-%M-%S")
		local path = dir_rel .. "/" .. name .. ".log"
		local ok, f = pcall(_io.open, path, "a")
		if not ok or not f then
			pcall(function() _os.execute('mkdir "' .. dir_win .. '" 2>nul') end)
			ok, f = pcall(_io.open, path, "a")
		end
		if not ok or not f then
			_log_failed = true
			return
		end
		_log_file = f
		pcall(function() _log_file:setvbuf("full", 1048576) end)
		_log_file:write("CrypticForceFieldAuto v" .. MOD_VERSION .. " 会话日志（方括号里第二个数字 = 主计时器秒数）" .. "\n")
		if not log_in_mission() then _log_file:flush() end
	end

	local _os = (Mods and Mods.lua and Mods.lua.os) or rawget(_G, "os")
	local stamp = (_os and _os.date and _os.date("%H:%M:%S")) or "?"
	local ok, msg = pcall(string.format, fmt, ...)
	_log_file:write("[" .. stamp .. string.format(" %.2f", now()) .. "] " .. (ok and msg or tostring(fmt)) .. "\n")
	if not log_in_mission() then _log_file:flush() end
end

local function load_settings()
	CFG.auto_cast = mod:get("auto_cast_enabled") ~= false
	CFG.combined_threshold = tonumber(mod:get("combined_threshold")) or 50
	CFG.combined_drop_threshold = tonumber(mod:get("combined_drop_threshold")) or 15
	CFG.keep_charges = tonumber(mod:get("keep_charges")) or 0
end

local function clear_accumulators()
	S.is_force_field = false
	S.logged_ff = false
	S.duration = BASE_DURATION
	S.shield_active = false
	S.pulse_until = 0
	S.armed = true
	S.last_hold_log = -100
	S.last_ranged_hit = -100
	S.prev_ratio = nil
	S.drops = {}
end

local function detach_unit()
	S.unit = nil
	S.health = nil
	S.toughness = nil
	S.ability = nil
	S.talent = nil
	S.buff = nil
	S.prev_ratio = nil
end

local function reset_player()
	detach_unit()
	clear_accumulators()
end

local function combined_ratio(health_ext, tough_ext)
	if not health_ext or not tough_ext then
		return nil
	end
	local ok, v = pcall(function()
		local hp_max = health_ext:max_health()
		local hp_pct = health_ext:current_health_percent()

		local tough_max_fn = tough_ext.max_toughness_visual or tough_ext.max_toughness
		local tough_pct_fn = tough_ext.current_toughness_percent_visual or tough_ext.current_toughness_percent
		if not (tough_max_fn and tough_pct_fn) then
			return nil
		end
		local t_max = tough_max_fn(tough_ext)
		local t_pct = tough_pct_fn(tough_ext)

		if type(hp_max) ~= "number" or type(hp_pct) ~= "number" or type(t_max) ~= "number" or type(t_pct) ~= "number" then
			return nil
		end

		local total = hp_max + t_max
		if total <= 0 then
			return nil
		end

		local ratio = (hp_max * hp_pct + t_max * t_pct) / total
		if ratio < 0 then
			return 0
		elseif ratio > 1 then
			return 1
		end
		return ratio
	end)
	if ok and type(v) == "number" then
		return v
	end
	return nil
end

mod:hook_safe("AttackReportManager", "add_attack_result", function(_self, damage_profile, attacked_unit, attacking_unit, _attack_direction, _hit_world_position, _hit_weakspot, _damage, attack_result, attack_type, _damage_efficiency, _is_critical_strike)
	if not mod:is_enabled() then
		return
	end
	if not S.unit or attacked_unit ~= S.unit then
		return
	end
	if attacking_unit == S.unit then
		return
	end
	if attack_result == "dodged" or attack_result == "blocked" then
		return
	end
	local is_ranged = attack_type == "ranged" or (damage_profile ~= nil and damage_profile.count_as_ranged_attack ~= nil)
	if not is_ranged then
		return
	end
	S.last_ranged_hit = now()
end)

mod:hook("InputService", "_get", function(func, self, action_name)
	if action_name == "grenade_ability_pressed" and S.pulse_until > 0 and mod:is_enabled() then
		local t = now()
		if t < S.pulse_until then
			return true
		end
		S.pulse_until = 0
	end
	return func(self, action_name)
end)

mod.update = function(_dt)
	if not mod:is_enabled() then
		return
	end

	local t = now()

	local player = Managers.player and Managers.player:local_player_safe(1)
	local unit = player and player.player_unit
	if unit ~= S.unit then
		if unit then
			local switched = S.unit ~= nil
			S.unit = unit
			S.health = ScriptUnit.has_extension(unit, "health_system")
			S.toughness = ScriptUnit.has_extension(unit, "toughness_system")
			S.ability = ScriptUnit.has_extension(unit, "ability_system")
			S.talent = ScriptUnit.has_extension(unit, "talent_system")
			S.buff = ScriptUnit.has_extension(unit, "buff_system")
			S.prev_ratio = nil
			if switched then
				clear_accumulators()
			end
		else
			detach_unit()
		end
	end

	if not unit then
		return
	end

	if S.ability then
		local ability = S.ability:ability_is_equipped(ABILITY_TYPE)
		local is_ff = ability ~= nil and ability.name == ABILITY_NAME
		if is_ff ~= S.is_force_field then
			S.is_force_field = is_ff
			if is_ff and not S.logged_ff then
				S.logged_ff = true
				local long_form = S.talent ~= nil and S.talent:has_special_rule(TALENT_RULE)
				S.duration = long_form and LONG_DURATION or BASE_DURATION
				log_line("上场：力场护盾，时长 %d 秒（持续时间天赋%s），充能上限 %s 层",
					S.duration, long_form and "已点" or "未点", tostring(S.ability:max_ability_charges(ABILITY_TYPE)))
			end
		end
	end

	if S.buff then
		local active = S.buff:has_keyword(CHARGE_KEYWORD) and true or false
		if active ~= S.shield_active then
			S.shield_active = active
			log_line(active and "护盾开了（%d 秒）" or "护盾结束", S.duration)
		end
	end

	local pct = combined_ratio(S.health, S.toughness)
	if pct then
		local prev = S.prev_ratio
		if prev and prev > pct then
			local drops = S.drops
			drops[#drops + 1] = { t = t, d = prev - pct }
		end
		S.prev_ratio = pct
	else
		S.prev_ratio = nil
	end

	if pct and pct >= FULL_RATIO and not S.armed then
		S.armed = true
		log_line("韧性与生命回满，可以再次自动开盾")
	end

	local drops = S.drops
	local kept = 0
	for i = 1, #drops do
		local e = drops[i]
		if t - e.t <= BURST_WINDOW then
			kept = kept + 1
			drops[kept] = e
		end
	end
	for i = #drops, kept + 1, -1 do
		drops[i] = nil
	end

	local recent_drop = 0
	for i = 1, kept do
		recent_drop = recent_drop + drops[i].d
	end

	if not CFG.auto_cast or not S.is_force_field then
		return
	end
	if not (pct and S.ability) then
		return
	end
	if S.shield_active or (S.health and S.health:is_alive() == false) then
		return
	end
	if not S.armed then
		return
	end
	if pct > CFG.combined_threshold / 100 then
		return
	end
	if t - S.last_ranged_hit > BURST_WINDOW then
		return
	end
	if recent_drop < CFG.combined_drop_threshold / 100 then
		return
	end

	local charges = S.ability:remaining_ability_charges(ABILITY_TYPE)
	local need = CFG.keep_charges + 1
	if type(charges) ~= "number" or charges < need then
		if t - S.last_hold_log >= HOLD_LOG_GAP then
			S.last_hold_log = t
			log_line("够条件了但充能不够：现有 %s 层，设置要留 %d 层（至少要 %d 层才开）",
				tostring(charges), CFG.keep_charges, need)
		end
		return
	end

	S.armed = false
	S.pulse_until = t + PULSE_TIME
	S.drops = {}
	S.n_cast = S.n_cast + 1

	log_line("自动开盾 #%d：韧性+生命合计剩 %d，最近 1.5 秒掉了 %d（门槛 %d），充能 %s 层，护盾 %d 秒；之后要等合计回满才能再开",
		S.n_cast, math.floor(pct * 100 + 0.5), math.floor(recent_drop * 100 + 0.5),
		CFG.combined_drop_threshold, tostring(charges), S.duration)
end

mod.on_setting_changed = function(_id)
	load_settings()
end

mod.on_all_mods_loaded = function()
	load_settings()
end

mod.on_game_state_changed = function(_status)
	reset_player()
end
