-- PsykerSmartQuell v1.0.14 灵能者智能散热
-- 原作者 Kevinna（Warp God，与 CrazyMonkey 合作）；整合与优化 josef0464
-- 反馈：Discord https://discord.gg/XQHduCapd  QQ 群 611624374
local mod = get_mod("PsykerSmartQuell")

local MOD_VERSION = "1.0.14"
local DEV_BUILD   = false

local STAFF    = "forcestaff_p2_m1"
local A_CHARGE = "action_charge_flame"
local A_STREAM = "action_shoot_charged_flame"
local A_VENT   = "action_vent"

local DEFAULT_COST  = 0.13
local COST_RING     = 5
local TOL           = 0.005
local INTENT_HOLD   = 0.6
local HIT_HOLD      = 1.0
local END_LEFT      = 0.02
local VENT_MOD0     = 0.70
local SHOT_COST0    = 0.01175
local STREAM_DRAIN  = 0.3
local WANT_TIMEOUT  = 1.0
local WANT_COOL     = 1.0
local RING_N        = 150
local MISSION_BUDGET = 800000
local UNBOUND_BUFF  = "psyker_overcharge_stance_infinite_casting"
local END_WINDOW0   = 1.0
local EMERGENCY_LOCK_MAX = 1.5
local EMERGENCY_RELEASE  = 1.0
local EMERGENCY_VENT_MAX = 1.2
local VENT_KEY_OFF       = 1.0
local BLOCK_DROP         = 0.15

local ATTACK_NAMES = {
	action_one_pressed = true, action_one_hold = true,
	action_two_pressed = true, action_two_hold = true,
}
local CHARGE_NAMES = { action_two_pressed = true, action_two_hold = true }
local EXTRA_NAMES  = { weapon_extra_pressed = true, weapon_extra_hold = true }

local function is_perilous(tmpl)
	if type(tmpl) ~= "string" then
		return false
	end
	return tmpl:find("^forcestaff_") ~= nil or tmpl:find("^forcesword_") ~= nil
		or tmpl == "psyker_smite" or tmpl == "psyker_throwing_knives" or tmpl == "psyker_chain_lightning"
end
local VENT_NAMES   = { weapon_reload_hold = true, weapon_reload = true }
local WIELD_NAMES = {
	quick_wield = true, wield_1 = true, wield_2 = true, wield_3 = true, wield_4 = true, wield_5 = true,
	wield_3_gamepad = true, wield_scroll_up = true, wield_scroll_down = true,
}

local string_format = string.format
local math_floor    = math.floor
local math_max      = math.max
local math_min      = math.min
local table_sort    = table.sort

local S = {
	now = 0, frame = 0,
	in_game = false,
	dec = nil, dec_frame = -1,
	prev_action = nil, prev_peril = nil, prev_charge = 0,
	cyc = nil,
	costs = {},
	vent_mod = VENT_MOD0,
	vent_p0 = nil,
	want_vent = false, want_reason = nil, want_t = 0, want_cool = -100, held_logged = false,
	hit_prev_p = nil, hit_prev_action = nil,
	keys = {}, ring = {}, ring_i = 0, last_sig = nil, mission_bytes = 0, budget_noted = false, dump_req = nil,
	t_intent = -100, t_hit = -100, t_sprint = -100,
	get_hooked = false,
	fort_on = false, end_on = false,
	emg_t = nil, emg_release_t = -100,
	vent_key_on = false, vent_key_t = -100,
	aq_t = -100,
	block_drop_t = -100,
	burster_t = -100, burster = false, yield_burster = false,
	n = { vents = 0, held_back = 0, end_block = 0, emergency = 0, suppressed = 0, wg_removed = 0, cycles = 0,
		fortress = 0, end_vents = 0 },
}

local _log_file   = nil
local _log_failed = false

local function log_in_mission()
	local ok, name = pcall(function()
		local gm = Managers and Managers.state and Managers.state.game_mode
		return gm and gm:game_mode_name()
	end)
	return ok and type(name) == "string" and name ~= "hub" and name ~= "prologue_hub" and name ~= "shooting_range"
end

local function log_line(fmt, ...)
	if not (DEV_BUILD or mod:get("debug_log")) then return end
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
		local dir_rel = "./../mods/PsykerSmartQuell/logs"
		local dir_win = ".." .. "\\" .. "mods" .. "\\" .. "PsykerSmartQuell" .. "\\" .. "logs"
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
		_log_file:write("PsykerSmartQuell v" .. MOD_VERSION .. " 会话日志（危机值写成百分数；时间后面的数字 = 自累计秒数）" .. "\n")
		if not log_in_mission() then _log_file:flush() end
	end

	local _os = (Mods and Mods.lua and Mods.lua.os) or rawget(_G, "os")
	local stamp = (_os and _os.date and _os.date("%H:%M:%S")) or "?"
	local ok, msg = pcall(string_format, fmt, ...)
	_log_file:write("[" .. stamp .. string_format(" %.3f", S.now) .. "] " .. (ok and msg or tostring(fmt)) .. "\n")
	if not log_in_mission() then _log_file:flush() end
end

local _seen = {}

local function first_call(name)
	if _seen[name] then
		return
	end
	_seen[name] = true
	log_line("[钩子] %s 首次被调用", name)
end

local function pct(x)
	return (x or 0) * 100
end

local function bool_setting(id, default)
	local v = mod:get(id)
	if v == nil then
		return default
	end
	return v == true
end

local function num_setting(id, default, lo, hi)
	local v = mod:get(id)
	if type(v) ~= "number" then
		v = default
	end
	return math_max(lo, math_min(hi, v))
end

local function limits()
	local emergency = num_setting("emergency", 0.97, 0.9, 0.99)
	local floor = num_setting("floor", 0.8, 0.5, 0.9)
	local ceiling = num_setting("ceiling", 0.95, 0.8, 0.97)
	local source = "本 mod 设置"
	ceiling = math_min(ceiling, emergency - 0.01)
	return ceiling, floor, emergency, source
end

local function raw_get(input_service, action_name)
	local ok, out = pcall(function()
		local rule = input_service._actions[action_name]
		if not rule or rule.filter then
			return nil
		end
		local default_func = rule.default_func
		local action_type  = CLASS.InputService.ACTION_TYPES[rule.type]
		local callbacks    = rule.callbacks
		if not (default_func and action_type and callbacks) then
			return nil
		end
		local combiner = action_type.combine_func
		if not combiner then
			return nil
		end
		local value = default_func()
		for _, cb in ipairs(callbacks) do
			value = combiner(value, cb())
		end
		return value
	end)
	if not ok then
		return nil
	end
	return out
end

local function median(list)
	local n = #list
	if n == 0 then
		return nil
	end
	local c = {}
	for i = 1, n do
		c[i] = list[i]
	end
	table_sort(c)
	return c[math_max(1, math_floor((n + 1) / 2))]
end

local function next_cost()
	return median(S.costs) or DEFAULT_COST
end

local function vent_step(p)
	local d = 2.9 * (0.2 + 0.8 * p) * S.vent_mod
	if d <= 0 then
		return 0.12
	end
	return p * 0.25 / d
end

local function local_unit()
	if not (Managers and Managers.state and Managers.state.extension and Managers.player) then
		return nil
	end
	local player = Managers.player:local_player_safe(1)
	local unit = player and player.player_unit
	if unit and Unit.alive(unit) then
		return unit
	end
	return nil
end

local BURSTER_RANGE    = 8.0
local BURSTER_MAX_DZ   = 1.6
local BURSTER_BREED    = "chaos_poxwalker_bomber"
local BURSTER_INTERVAL = 0.1
local QUERY_RESULTS    = {}

local function burster_near(unit)
	if not unit then
		return false
	end
	if (S.now - (S.burster_t or -100)) < BURSTER_INTERVAL then
		return S.burster == true
	end
	S.burster_t = S.now
	S.burster = false

	local em = Managers and Managers.state and Managers.state.extension
	if not (em and type(em.system) == "function") then
		return false
	end
	local bp_ok, bp_sys = pcall(em.system, em, "broadphase_system")
	local side_ok, side_sys = pcall(em.system, em, "side_system")
	local bp = bp_ok and bp_sys and bp_sys.broadphase
	local side = side_ok and side_sys and side_sys.side_by_unit and side_sys.side_by_unit[unit]
	if not (bp and side and side.relation_side_names) then
		return false
	end
	local names = side:relation_side_names("enemy")
	if not names then
		return false
	end

	local pos = Unit.world_position(unit, 1)
	local ok, count = pcall(bp.query, bp, pos, BURSTER_RANGE, QUERY_RESULTS, names)
	if not ok or not count then
		return false
	end
	local range_sq = BURSTER_RANGE * BURSTER_RANGE
	for i = 1, count do
		local u = QUERY_RESULTS[i]
		if u and u ~= unit and Unit.alive(u) then
			local delta = Unit.world_position(u, 1) - pos
			if math.abs(delta.z) <= BURSTER_MAX_DZ and Vector3.dot(delta, delta) <= range_sq then
				local ude = ScriptUnit.has_extension(u, "unit_data_system")
				local breed = ude and ude:breed()
				if breed and breed.name == BURSTER_BREED then
					S.burster = true
					return true
				end
			end
		end
	end
	return false
end

local function sample()
	local unit = local_unit()
	if not unit then
		return nil
	end
	local ude = ScriptUnit.has_extension(unit, "unit_data_system")
	if not ude then
		return nil
	end
	local wa = ude:read_component("weapon_action")
	local wc = ude:read_component("warp_charge")
	local cs = ude:read_component("character_state")
	S.cstate = cs and cs.state_name or nil
	local ch = ude:read_component("action_module_charge")
	if not (wa and wc) then
		return nil
	end
	return wa.template_name, wa.current_action_name, wc.current_percentage or 0, (ch and ch.charge_level) or 0, wc.state, unit
end

local function fortress_state(unit)
	local be = ScriptUnit.has_extension(unit, "buff_system")
	if not (be and be:has_keyword("psychic_fortress")) then
		return false, nil
	end
	local left = nil
	local buffs = be:buffs()
	if buffs then
		for _, buff in pairs(buffs) do
			local tp = buff:template()
			if tp and tp.name == UNBOUND_BUFF then
				local l = (buff:duration() or 0) * (buff:duration_progress() or 1)
				if not left or l > left then
					left = l
				end
			end
		end
	end
	return true, left
end

local function hazard_state(unit)
	local be = ScriptUnit.has_extension(unit, "buff_system")
	if not be then
		return false, false
	end
	local ok_f, fire = pcall(be.has_keyword, be, "burning")
	local ok_t, tox = pcall(be.has_keyword, be, "in_toxic_gas")
	return (ok_f and fire) == true, (ok_t and tox) == true
end

local function end_window()
	return num_setting("unbound_end_vent", END_WINDOW0, 0, 3)
end

local function damage_total(unit)
	local total = 0
	local te = ScriptUnit.has_extension(unit, "toughness_system")
	if te and te.toughness_damage then
		local ok, v = pcall(te.toughness_damage, te)
		if ok and type(v) == "number" then
			total = total + v
		end
	end
	local he = ScriptUnit.has_extension(unit, "health_system")
	if he and he.damage_taken then
		local ok, v = pcall(he.damage_taken, he)
		if ok and type(v) == "number" then
			total = total + v
		end
	end
	return total
end

local function track(action, p, charge)
	local prev = S.prev_action

	if prev ~= action then
		if action == A_CHARGE then
			S.cyc = { p0 = S.prev_peril or p, max = p }
		end
		if prev == A_STREAM and S.cyc then
			local cost = math_max(S.cyc.max, S.prev_peril or p) - S.cyc.p0
			local whole = (S.prev_charge or 0) <= END_LEFT
			S.n.cycles = S.n.cycles + 1
			if whole and cost > 0.05 and cost < 0.3 then
				S.costs[#S.costs + 1] = cost
				if #S.costs > COST_RING then
					table.remove(S.costs, 1)
				end
			end
			log_line("[一轮] %.1f→%.1f，涨 %.1f%s；下一轮按 +%.1f 算",
				pct(S.cyc.p0), pct(S.prev_peril or p), pct(cost), whole and "" or "（没喷完，不计入）", pct(next_cost()))
			S.cyc = nil
		end
		if action == A_VENT then
			S.vent_p0 = S.prev_peril or p
		end
		if prev == A_VENT then
			S.vent_p0 = nil
		end
	end

	if S.cyc and p > S.cyc.max then
		S.cyc.max = p
	end

	if action == A_VENT and S.prev_peril and p < S.prev_peril - 0.03 and S.vent_p0 then
		local drop = S.prev_peril - p
		local p0 = S.vent_p0
		local m = p0 * 0.25 / (2.9 * (0.2 + 0.8 * p0) * drop)
		if m > 0.2 and m < 2 then
			S.vent_mod = S.vent_mod * 0.5 + m * 0.5
		end
	end

	S.prev_action = action
	S.prev_peril = p
	S.prev_charge = charge
end

local EMPTY = { staff = false }

local function decide_fortress(tmpl, action, p, charge, wstate, staff, unbound_left)
	local d = { staff = staff, p = p, action = action, tmpl = tmpl, charge = charge, wstate = wstate,
		sword = type(tmpl) == "string" and tmpl:find("^forcesword_") ~= nil, fortress = true,
		firing = (S.now - S.t_intent) <= INTENT_HOLD, sprinting = false, no_auto_vent = false }
	S.prev_action = nil
	S.cyc = nil
	S.want_vent = false
	S.end_blocked = false
	S.emergency_on = false
	if not S.fort_on then
		S.fort_on = true
		S.end_on = false
		S.n.fortress = S.n.fortress + 1
		log_line("[凝视 #%d] 危机 %.1f：不会自爆 ⇒ 不替你散热、不拦攻击，别人的自动散热也拿掉", S.n.fortress, pct(p))
	end
	local win = end_window()
	if unbound_left and win > 0 and unbound_left <= win and is_perilous(tmpl) then
		local ceiling, floor = limits()
		local step = vent_step(p)
		local want = p + next_cost() > ceiling + TOL and (p >= ceiling or p - step >= floor - 0.005)
		if want then
			d.vent = true
			d.block_fire = true
			d.block_charge = not d.sword
		end
		if not S.end_on then
			S.end_on = true
			S.n.end_vents = S.n.end_vents + 1
			log_line("[亚空间解放·快结束] 还剩 %.1f 秒（提前 %.1f 秒）危机 %.1f：%s", unbound_left, win, pct(p),
				want and "替你散热，先不攻击" or "危机值不高，不用散")
		end
	end
	return d
end

local function decide_now()
	local tmpl, action, p, charge, wstate, unit = sample()
	if not tmpl then
		return EMPTY
	end
	local staff = tmpl == STAFF and bool_setting("smart_staff", true)

	local dmg = damage_total(unit)
	if S.dmg_prev and dmg > S.dmg_prev + 0.5 then
		S.t_hit = S.now
	end
	S.dmg_prev = dmg

	local okf, fort, unbound_left = pcall(fortress_state, unit)
	if not okf then
		fort, unbound_left = false, nil
	end
	if fort and bool_setting("fortress_no_vent", true) then
		return decide_fortress(tmpl, action, p, charge, wstate, staff, unbound_left)
	end
	if S.fort_on then
		S.fort_on = false
		S.end_on = false
		log_line("[凝视结束] 危机 %.1f：恢复照常散热", pct(p))
	end

	if staff then
		track(action, p, charge)
	else
		S.prev_action = nil
		S.cyc = nil
		S.want_vent = false
	end

	local ceiling, floor, emergency = limits()
	local firing = (S.now - S.t_intent) <= INTENT_HOLD
	local hit_recent = bool_setting("hit_no_vent", true) and (S.now - S.t_hit) <= HIT_HOLD
	local at_ceiling = p >= ceiling - TOL
	local sprinting = bool_setting("run_no_vent", true) and (S.now - S.t_sprint) <= 0.05 and S.cstate ~= "sliding"
	local fire_on, toxin_on = hazard_state(unit)
	local d = { staff = staff, p = p, action = action, firing = firing, sprinting = sprinting, wstate = wstate,
		tmpl = tmpl, charge = charge, sword = type(tmpl) == "string" and tmpl:find("^forcesword_") ~= nil,
		no_auto_vent = sprinting or (hit_recent and not at_ceiling),
		fire_on = fire_on, toxin_on = toxin_on }
	S.yield_burster = burster_near(unit)
	if S.yield_burster then
		d.burster = true
		S.want_vent = false
		return d
	end
	if wstate == "exploding" and not S.boom then
		S.boom = true
		S.dump_req = "自爆"
		log_line("[自爆] 危机 %.1f，动作 %s —— 下面倒出最近 2 秒的逐帧记录", pct(p), tostring(action))
	elseif wstate ~= "exploding" then
		S.boom = false
	end

	if p >= emergency and is_perilous(tmpl) then
		if not S.emergency_on then
			S.emergency_on = true
			S.emg_t = S.now
			S.dump_req = S.dump_req or "紧急"
			S.n.emergency = S.n.emergency + 1
			log_line("[紧急] 危机 %.1f 到了紧急停火线 %.0f（%s）：不让%s%s", pct(p), pct(emergency), tostring(tmpl),
				d.sword and "放特殊攻击" or "蓄力 / 开火",
				sprinting and "（你在冲刺，不替你散热）" or "，马上散热")
		end
		local since = S.emg_t and (S.now - S.emg_t) or 0
		local released = (S.now - S.emg_release_t) < EMERGENCY_RELEASE
		if not released and since >= EMERGENCY_LOCK_MAX then
			S.emg_release_t = S.now
			S.emg_t = S.now
			log_line("[紧急·放手] 危机 %.1f 拦了 %.1f 秒还没降下来 ⇒ 先放行一次，你自己处理", pct(p), EMERGENCY_LOCK_MAX)
		end
		d.vent = (not sprinting) and not fire_on
		if not released and bool_setting("prevent_explosion_enable", true) then
			d.block_charge = not d.sword
			d.block_fire = true
		end
		return d
	end
	if p < emergency then
		S.emergency_on = false
		S.emg_t = nil
	end

	if not staff then
		local aq_thr = num_setting("auto_quell_threshold", 0.96, 0.9, 0.99)
		local vent_hold = num_setting("vent_hold", 0.5, 0, 2.5)
		if not bool_setting("auto_quell", true) or d.sprinting or fire_on then
			S.aq_on = false
			return d
		end
		local keep_tox = toxin_on and S.aq_on and p > floor + 0.01
		if p < aq_thr and not keep_tox and (not S.aq_on or (S.now - (S.aq_t or 0)) >= vent_hold) then
			S.aq_on = false
			return d
		end
		if not S.aq_on then
			S.aq_on = true
			S.aq_t = S.now
			S.n.aq = (S.n.aq or 0) + 1
			log_line("[自动散热 #%d] 危机 %.1f 到了自动散热线 %.0f（%s）", S.n.aq, pct(p), pct(aq_thr), tostring(tmpl))
		end
		d.vent = true
		return d
	end

	local cost = next_cost()
	local need = p + cost > ceiling + TOL

	if action == A_VENT then
		if S.want_vent then
			local step = vent_step(p)
			local min_hold = (S.now - (S.want_t or 0)) < num_setting("vent_hold", 0.5, 0, 2.5)
			local hard_mode = bool_setting("vent_ignore_floor", false)
			local floor_safe = hard_mode and p > 0.05 or (p - step) >= floor - 0.005
			log_line("[探针] 动作=%s 危机=%.1f 火=%s 毒=%s 时长=%.1f 想散=%s 需=%s 最低格后=%.1f 下限=%.0f 极限=%s",
				tostring(action), pct(p), tostring(fire_on), tostring(toxin_on),
				num_setting("vent_hold", 0.5, 0, 2.5), tostring(S.want_vent), tostring(need),
				pct(p - step), pct(floor), tostring(hard_mode))
			if fire_on then
				S.want_vent = false
				log_line("[散热·停] 在火里，不散热（危机 %.1f）", pct(p))
			elseif toxin_on then
				if p <= floor + 0.01 then
					S.want_vent = false
					log_line("[散热·停] 毒气里散到下限（危机 %.1f，下限 %.0f）", pct(p), pct(floor))
				end
			elseif min_hold and floor_safe then
			elseif not need then
				S.want_vent = false
				log_line("[散热·停] 危机 %.1f，下一轮 +%.1f 装得下（上限 %.0f）", pct(p), pct(cost), pct(ceiling))
			elseif not floor_safe then
				S.want_vent = false
				log_line("[散热·停] 危机 %.1f，再散一格会到 %.1f，低于下限 %.0f ⇒ 不再散（下一发可能擦到上限）",
					pct(p), pct(p - step), pct(floor))
			end
		end
		d.vent = S.want_vent
		d.block_charge = S.want_vent
		return d
	end

	if not firing or d.no_auto_vent then
		if S.want_vent then
			S.want_vent = false
			log_line("[散热·取消] %s", d.sprinting and "你在冲刺" or (firing and "挨打中" or "你没在开火"))
		end
		local aq_thr = num_setting("auto_quell_threshold", 0.96, 0.9, 0.99)
		local vent_hold = num_setting("vent_hold", 0.5, 0, 2.5)
		local keep = S.aq_on and ((S.now - (S.aq_t or 0)) < vent_hold or (toxin_on and p > floor + 0.01))
		if bool_setting("auto_quell", true) and not d.sprinting and not fire_on and (p >= aq_thr or keep) then
			if not S.aq_on then
				S.aq_on = true
				S.aq_t = S.now
				S.n.aq = (S.n.aq or 0) + 1
				log_line("[自动散热 #%d] 危机 %.1f 到了自动散热线 %.0f（%s）", S.n.aq, pct(p), pct(aq_thr), tostring(tmpl))
			end
			d.vent = true
		else
			S.aq_on = false
		end
		return d
	end

	if action == A_STREAM then
		local left_t = (charge or 0) / STREAM_DRAIN
		local p_end = p + (left_t / 0.25) * SHOT_COST0
		if (charge or 0) <= END_LEFT and p_end + cost > ceiling + TOL then
			d.block_charge = true
			if not S.end_blocked then
				S.end_blocked = true
				S.n.end_block = S.n.end_block + 1
				log_line("[拦接着蓄] 快喷完了（%.1f），喷完要散热 ⇒ 先不让按住右键接着蓄", pct(p))
			end
		end
		return d
	end
	S.end_blocked = false

	if action == A_CHARGE then
		return d
	end

	local step = vent_step(p)
	local want = need and (p >= ceiling or p - step >= floor - 0.005) and not fire_on
	local vent_hold = num_setting("vent_hold", 0.5, 0, 2.5)
	local hard_mode = bool_setting("vent_ignore_floor", false)
	local keep_ok = hard_mode and p > 0.05 or (p - step) >= floor - 0.005
	if not want and S.want_vent and not fire_on and (S.now - S.want_cool) >= WANT_COOL
		and (toxin_on and p > floor + 0.01
			or ((S.now - (S.want_t or 0)) < vent_hold and keep_ok)) then
		want = true
	end
	if want and (S.now - S.want_cool) < WANT_COOL then
		want = false
	end
	if want and S.want_vent and (S.now - S.want_t) > WANT_TIMEOUT then
		want = false
		S.want_cool = S.now
		log_line("[散热·超时] 要散热已经 %.1f 秒还没进散热动作 ⇒ 这次放弃、放行蓄力", WANT_TIMEOUT)
	end
	if want and not S.want_vent then
		S.want_t = S.now
		S.n.vents = S.n.vents + 1
		log_line("[散热·开始 #%d] 危机 %.1f + 下一轮 %.1f > 上限 %.0f，散一格约 %.1f（火=%s 毒=%s 时长=%.1f 极限=%s）", S.n.vents,
			pct(p), pct(cost), pct(ceiling), pct(step), tostring(fire_on), tostring(toxin_on),
			num_setting("vent_hold", 0.5, 0, 2.5), tostring(bool_setting("vent_ignore_floor", false)))
	elseif not want and S.want_vent then
		log_line("[散热·不用了] 危机 %.1f", pct(p))
	end
	if need and not want and not S.held_logged and (S.now - S.want_cool) >= WANT_COOL then
		S.held_logged = true
		S.n.held_back = S.n.held_back + 1
		log_line("[不散] 危机 %.1f 装不下下一轮，但散一格会掉到 %.1f（下限 %.0f）⇒ 接着喷，让它擦一下上限",
			pct(p), pct(p - step), pct(floor))
	end
	if not need then
		S.held_logged = false
	end
	S.want_vent = want
	d.vent = S.want_vent
	d.block_charge = S.want_vent
	return d
end

local function decide()
	if S.dec_frame ~= S.frame or not S.dec then
		local ok, d = pcall(decide_now)
		if not ok then
			if not S.dec_err then
				S.dec_err = true
				log_line("[出错] 判断失败（只记第一次，这一帧照原样）：%s", tostring(d))
			end
			d = EMPTY
		end
		S.dec = d
		S.dec_frame = S.frame
		if d.vent then
			if not S.vent_key_on then
				S.vent_key_on = true
				S.vent_key_t = S.now
			end
		else
			S.vent_key_on = false
		end
	end
	return S.dec
end

local VENT_INPUT  = "weapon_reload_hold"
local BLITZ_SLOT  = "slot_grenade_ability"
local BLITZ_WIELD = "grenade_ability_pressed"
local SLOT_WIELD_INPUT = {
	slot_primary = "wield_1", slot_secondary = "wield_2",
	slot_pocketable = "wield_3", slot_pocketable_small = "wield_4", slot_device = "wield_5",
}
local BLITZ_PULSE    = 2
local FOLLOW_TIMEOUT = 1.5
local BORROW_COOL    = 1.0

local E = { active = false, stage = nil, stage_at = 0, pulse_left = 0, force = nil,
	borrowed = false, return_input = nil, return_slot = nil, armed_at = 0,
	weapon_name = nil, vent_input = nil, last_frame = -1, p_start = 0, ticked = false,
	borrow_cool = -100 }

local function template_vent_input(template)
	if type(template) ~= "table" then return nil end
	local action_inputs = template.action_inputs
	local vent = action_inputs and action_inputs.vent
	local seq = vent and vent.input_sequence
	if type(seq) ~= "table" then return nil end
	for i = 1, #seq do
		local el = seq[i]
		if type(el) == "table" and el.input and el.value == true then
			return el.input
		end
	end
	return nil
end

local function vent_input_of(unit)
	local we = ScriptUnit.has_extension(unit, "weapon_system")
	if not we then return nil, false end
	local ok, template = pcall(we.weapon_template, we)
	if not ok or type(template) ~= "table" then return nil, false end
	if template.name and template.name == E.weapon_name then
		return E.vent_input, true
	end
	E.weapon_name = template.name
	E.vent_input = template_vent_input(template)
	return E.vent_input, true
end

local function blitz_vent_input(unit)
	local lo = ScriptUnit.has_extension(unit, "visual_loadout_system")
	if not lo then return nil end
	local ok, template = pcall(lo.weapon_template_from_slot, lo, BLITZ_SLOT)
	if not ok then return nil end
	return template_vent_input(template)
end

local function wielded_slot_of(ude)
	local ok, inv = pcall(ude.read_component, ude, "inventory")
	if not ok then return nil end
	return inv and inv.wielded_slot or nil
end

local function return_input_of(ude)
	local ok, inv = pcall(ude.read_component, ude, "inventory")
	if not ok then return nil, nil end
	local slot = inv and inv.previously_wielded_weapon_slot
	if type(slot) ~= "string" or not SLOT_WIELD_INPUT[slot] then
		return nil, nil
	end
	return SLOT_WIELD_INPUT[slot], slot
end

local function executor_force(name)
	E.force = name and { [name] = true } or nil
end

local function executor_tick_pulse(name)
	if E.pulse_left > 0 then
		E.pulse_left = E.pulse_left - 1
		executor_force(name)
	else
		executor_force(nil)
	end
end

local function executor_end(reason, p)
	E.active = false
	E.stage = nil
	E.force = nil
	E.borrowed = false
	E.return_input = nil
	E.return_slot = nil
	log_line("[执行] 散热结束：%s（危机 %.1f）", reason, pct(p))
end

local function executor_stop()
	if bool_setting("vent_ignore_floor", false) then
		return 0.05
	end
	return num_setting("floor", 0.84, 0.5, 0.9)
end

local function executor_hold()
	return num_setting("vent_hold", 0.5, 0, 8)
end

local function executor_max()
	local v = executor_hold()
	if v <= 0 then v = 8 end
	return v
end

local function executor_begin(unit, ude, p, why)
	local vi, known = vent_input_of(unit)
	if vi == VENT_INPUT then
		E.active = true
		E.borrowed = false
		E.stage = "vent"
		E.stage_at = S.now
		E.armed_at = S.now
		E.p_start = p
		E.ticked = false
		executor_force(VENT_INPUT)
		log_line("[执行] 开始散热：%s（危机 %.1f）", why, pct(p))
		return true
	end
	if not known then
		return false
	end
	if (S.now - E.borrow_cool) < BORROW_COOL then
		return false
	end
	local slot_now = ude and wielded_slot_of(ude)
	if type(slot_now) ~= "string" or not SLOT_WIELD_INPUT[slot_now] then
		return false
	end
	if blitz_vent_input(unit) ~= VENT_INPUT then
		return false
	end
	E.active = true
	E.borrowed = true
	E.stage = "to_blitz"
	E.stage_at = S.now
	E.armed_at = S.now
	E.pulse_left = BLITZ_PULSE
	E.return_slot = slot_now
	E.return_input = SLOT_WIELD_INPUT[slot_now]
	executor_force(BLITZ_WIELD)
	log_line("[执行] 手上武器不能散热：切到闪击借散热（危机 %.1f，原槽 %s）", pct(p), slot_now)
	return false
end

local function executor_end_with_return(unit, ude, p, reason)
	if not E.active then return end
	if not E.borrowed then
		executor_end(reason, p)
		return
	end
	local input, slot = E.return_input, E.return_slot
	if not input then
		input, slot = return_input_of(ude)
	end
	if not input then
		E.borrow_cool = S.now
		executor_end(reason .. "（读不到原槽，留在闪击）", p)
		return
	end
	E.borrow_cool = S.now
	E.stage = "back"
	E.stage_at = S.now
	E.pulse_left = BLITZ_PULSE
	E.return_input = input
	E.return_slot = slot
	executor_force(input)
	log_line("[执行] 切回 %s（%s）", tostring(slot), reason)
end

local function executor_step(ude, p, fire_on, want, press)
	if E.last_frame == S.frame then
		return (E.force and E.force[VENT_INPUT]) == true
	end
	E.last_frame = S.frame
	if not E.active then
		if p <= executor_stop() then
			return false
		end
		if (want or press) and not fire_on then
			return executor_begin(S.unit, ude, p, want and "自动散热" or "你按了散热键")
		end
		return false
	end
	if fire_on then
		executor_end_with_return(S.unit, ude, p, "在火里")
		return false
	end
	if S.yield_burster then
		executor_end_with_return(S.unit, ude, p, "自爆怪在附近，让位给推击")
		return false
	end
	if E.stage == "vent" then
		if p <= (E.p_start or p) - 0.02 then
			E.ticked = true
		end
		local hold = executor_hold()
		if p <= 0.05 then
			executor_end_with_return(S.unit, ude, p, "已经散到 5%")
			return false
		end
		local _, _, emg = limits()
		if p >= emg then
			if p <= emg - 0.015 then
				executor_end_with_return(S.unit, ude, p, "紧急停火已散到安全线")
				return false
			end
			if (S.now - E.armed_at) >= EMERGENCY_VENT_MAX then
				executor_end_with_return(S.unit, ude, p, "紧急散热到了时限还没降下来")
				return false
			end
			executor_force(VENT_INPUT)
			return true
		end
		if hold > 0 then
			if (S.now - E.armed_at) >= hold then
				if not E.ticked and (S.now - E.armed_at) < EMERGENCY_VENT_MAX then
					executor_force(VENT_INPUT)
					return true
				end
				executor_end_with_return(S.unit, ude, p, string_format("到了散热时长 %.1f 秒", hold))
				return false
			end
		else
			local stop = executor_stop()
			local step_now = vent_step(p)
			if E.ticked and (p <= stop or (p - step_now) < stop - 0.005) then
				executor_end_with_return(S.unit, ude, p, "已散到停止值")
				return false
			end
		end
		if (S.now - E.armed_at) >= executor_max() then
			executor_end_with_return(S.unit, ude, p, "到了最长散热时间")
			return false
		end
		local vi, known = vent_input_of(S.unit)
		if known and vi ~= VENT_INPUT then
			executor_end_with_return(S.unit, ude, p, "换了武器")
			return false
		end
		executor_force(VENT_INPUT)
		return true
	end
	if E.stage == "to_blitz" then
		if wielded_slot_of(ude) == BLITZ_SLOT then
			E.stage = "vent"
			E.stage_at = S.now
			E.pulse_left = 0
			executor_force(VENT_INPUT)
			return true
		end
		if (S.now - E.stage_at) >= FOLLOW_TIMEOUT then
			E.borrow_cool = S.now
			executor_end("切不到闪击（超时）", p)
			return false
		end
		executor_tick_pulse(BLITZ_WIELD)
		return false
	end
	if E.stage == "back" then
		if wielded_slot_of(ude) ~= BLITZ_SLOT then
			executor_end("已切回手上的武器", p)
			return false
		end
		if (S.now - E.stage_at) >= FOLLOW_TIMEOUT then
			executor_end("切不回来（超时）", p)
			return false
		end
		executor_tick_pulse(E.return_input)
		return false
	end
	executor_end("阶段不明", p)
	return false
end

local function gate_core(out, self, action_name)
	if action_name == "sprinting" then
		if raw_get(self, "sprinting") == true then
			S.t_sprint = S.now
		end
		return out
	end

	if ATTACK_NAMES[action_name] or EXTRA_NAMES[action_name] then
		if out == true or raw_get(self, action_name) == true then
			S.t_intent = S.now
		end
	end

	local d = decide()

	if d.burster then
		return out
	end

	if (action_name == "action_one_pressed" or action_name == "action_one_hold")
		and d.tmpl == STAFF and raw_get(self, "action_two_hold") == true
		and raw_get(self, action_name) ~= true then
		local _, action_now = sample()
		if action_now ~= A_CHARGE then
			return false
		end
	end

	if VENT_NAMES[action_name] then
		if raw_get(self, action_name) == true then
			return true
		end
		if d.vent then
			return true
		end
		if out == true and d.fortress then
			S.n.wg_removed = S.n.wg_removed + 1
			if S.n.wg_removed == 1 or S.n.wg_removed % 200 == 0 then
				log_line("[拿掉别人的散热] 第 %d 次：凝视 / 亚空间解放里不会自爆", S.n.wg_removed)
			end
			return false
		end
		if out == true and ((d.staff and d.firing) or d.no_auto_vent) then
			S.n.wg_removed = S.n.wg_removed + 1
			if S.n.wg_removed == 1 or S.n.wg_removed % 200 == 0 then
				log_line("[拿掉别人的散热] 第 %d 次：%s", S.n.wg_removed,
					(d.staff and d.firing) and "在喷火，火杖的散热由本 mod 决定" or (d.sprinting and "你在冲刺" or "挨打中、先不散"))
			end
			return false
		end
		return out
	end

	if (d.vent and S.vent_key_on and (S.now - S.vent_key_t) <= VENT_KEY_OFF)
		or (E.active and (S.now - E.armed_at) <= VENT_KEY_OFF) then
		if d.sword then
			if EXTRA_NAMES[action_name] then
				return false
			end
		elseif ATTACK_NAMES[action_name] then
			return false
		end
	end

	if d.block_fire then
		if d.sword then
			if EXTRA_NAMES[action_name] then
				return false
			end
		elseif ATTACK_NAMES[action_name] then
			return false
		end
	end
	if d.block_charge and CHARGE_NAMES[action_name] then
		return false
	end
	return out
end

local function ability_talents()
	local p = Managers and Managers.player and Managers.player.local_player_safe
		and Managers.player:local_player_safe(1)
	if not p then
		return false, false
	end
	local ok, prof = pcall(function() return p:profile() end)
	if not ok or type(prof) ~= "table" then
		return false, false
	end
	local t = prof.talents or {}
	return (t["psyker_overcharge_stance_infinite_casting"] or 0) == 1,
		(t["psyker_shout_vent_warp_charge"] or 0) == 1
end

local function ability_gate(self, action_name, out)
	if action_name ~= "combat_ability_pressed" then
		return out
	end
	local gaze, shriek = ability_talents()
	if bool_setting("auto_gaze_enable", false) and gaze then
		local _, _, p, _, _, unit = sample()
		if p and unit then
			local ok, fort, left = pcall(fortress_state, unit)
			if ok and fort and type(left) == "number" and left < 0.4 then
				return true
			end
		end
	end
	if bool_setting("auto_vent_enable", false) and shriek then
		local _, _, p = sample()
		if p and p >= num_setting("ceiling", 0.95, 0.6, 0.99) then
			return true
		end
	end
	return out
end

local TRACE_NAMES = { action_two_hold = true, action_one_pressed = true, weapon_reload_hold = true, sprinting = true }

local function gate_apply(out, self, action_name)
	if not mod:is_enabled() or not S.in_game then
		return out
	end
	if not (ATTACK_NAMES[action_name] or EXTRA_NAMES[action_name] or VENT_NAMES[action_name] or action_name == "sprinting") then
		return out
	end
	first_call("InputService._get")
	local res = gate_core(out, self, action_name)
	if TRACE_NAMES[action_name] then
		local k = S.keys[action_name]
		if not k then
			k = {}
			S.keys[action_name] = k
		end
		k.raw = raw_get(self, action_name) == true
		k.inner = out == true
		k.out = res == true
	end
	return res
end

local function merged_get(func, self, action_name)
	local out = func(self, action_name)
	if not mod:is_enabled() then
		return out
	end
	if E.force and E.force[action_name] and action_name ~= VENT_INPUT and not S.yield_burster then
		return true
	end
	if WIELD_NAMES[action_name] and out == true then
		local _, action_now = sample()
		if type(action_now) == "string" and action_now:find("^action_block") and raw_get(self, "action_two_hold") == true then
			if (S.now - S.block_drop_t) > 0.5 then
				log_line("[格挡切枪] 你在格挡，先松一格右键让这次切枪过去")
			end
			S.block_drop_t = S.now
		end
	end
	if (S.now - S.block_drop_t) <= BLOCK_DROP
		and (action_name == "action_two_hold" or action_name == "action_two_pressed") then
		return false
	end
	local ok, res = pcall(ability_gate, self, action_name, out)
	if ok and res ~= nil then
		out = res
	end
	if action_name == VENT_INPUT and S.in_game then
		local okv, _, _, p, _, _, unit = pcall(sample)
		if okv and unit then
			S.unit = unit
			local ude = ScriptUnit.has_extension(unit, "unit_data_system")
			if ude then
				local d = decide()
				local fire_on = hazard_state(unit)
				local press = raw_get(self, VENT_INPUT) == true
				if executor_step(ude, p or 0, fire_on, (d and d.vent) == true, press) then
					return true
				end
			end
		end
	end
	return gate_apply(out, self, action_name)
end

local function log_trace(hard, fmt, ...)
	local inm = log_in_mission()
	if inm then
		local cap = hard and (MISSION_BUDGET + 150000) or MISSION_BUDGET
		if S.mission_bytes > cap then
			if not S.budget_noted then
				S.budget_noted = true
				log_line("[记录] 这一局逐帧记录攒到上限了，后面只记散热决定和小结（免得任务里写盘卡顿）")
			end
			return
		end
	end
	local ok, msg = pcall(string_format, fmt, ...)
	if not ok then
		return
	end
	if inm then
		S.mission_bytes = S.mission_bytes + #msg + 24
	end
	log_line("%s", msg)
end

local function b01(x)
	return x and "1" or "0"
end

local function key3(name)
	local k = S.keys[name]
	if not k then
		return "-", "-", "-"
	end
	return b01(k.raw), b01(k.inner), b01(k.out)
end

local function fmt_entry(e)
	return string_format("%-27s 危机 %5.1f 蓄 %3.0f%% 手[右左R跑]=%s 内层[右左R]=%s 给引擎[右左R]=%s 决定=%s",
		tostring(e.a), pct(e.p), pct(e.c), e.k, e.i, e.o, e.dec)
end

local function dump_ring(why)
	log_trace(true, "[黑匣子·%s] 最近 %d 帧（从早到晚）：", why, RING_N)
	for j = 1, RING_N do
		local e = S.ring[(S.ring_i + j - 1) % RING_N + 1]
		if e and e.t then
			log_trace(true, "  %.2f %s", e.t, fmt_entry(e))
		end
	end
end

local function trace_frame()
	local d = S.dec
	if not (d and d.p and is_perilous(d.tmpl)) then
		return
	end
	local rr, ri, ro = key3("action_two_hold")
	local lr, li, lo = key3("action_one_pressed")
	local Rr, Ri, Ro = key3("weapon_reload_hold")
	local sr = key3("sprinting")
	S.ring_i = S.ring_i % RING_N + 1
	local e = S.ring[S.ring_i]
	if not e then
		e = {}
		S.ring[S.ring_i] = e
	end
	e.t = S.now
	e.a = d.action
	e.p = d.p
	e.c = d.charge or 0
	e.k = rr .. lr .. Rr .. sr
	e.i = ri .. li .. Ri
	e.o = ro .. lo .. Ro
	e.dec = (d.vent and "散" or "-") .. (d.block_charge and "拦蓄" or "-") .. (d.block_fire and "拦火" or "-")
	local sig = tostring(e.a) .. e.k .. e.i .. e.o .. e.dec
	if sig ~= S.last_sig then
		S.last_sig = sig
		log_trace(false, "[变] %s", fmt_entry(e))
	end
	if S.dump_req then
		local why = S.dump_req
		S.dump_req = nil
		dump_ring(why)
	end
end

local function reset_tracking()
	S.prev_action = nil
	S.prev_peril = nil
	S.prev_charge = 0
	S.cyc = nil
	S.vent_p0 = nil
	S.want_vent = false
	S.end_blocked = false
	S.emergency_on = false
	S.fort_on = false
	S.end_on = false
	S.dec = nil
	S.yield_burster = false
	S.burster = false
	S.burster_t = -100
end

mod.update = function(dt)
	S.now = S.now + (dt or 0)
	S.frame = S.frame + 1
	if S.in_game and E.active then
		local _, _, p, _, _, unit = sample()
		if unit then
			S.unit = unit
			local ude = ScriptUnit.has_extension(unit, "unit_data_system")
			if ude then
				local fire_on = hazard_state(unit)
				executor_step(ude, p or 0, fire_on, false, false)
			end
		end
	end
	if E.active and (S.now - E.armed_at) > (executor_max() + 2) then
		executor_end("看门狗超时（执行器没推进）", 0)
	end
	if S.in_game and mod:is_enabled() then
		local ok, err = pcall(trace_frame)
		if not ok and not S.trace_err then
			S.trace_err = true
			log_line("[出错] 记录失败（只记第一次）：%s", tostring(err))
		end
	end
end

mod.on_game_state_changed = function(status, state_name)
	if state_name ~= "StateGameplay" then
		return
	end
	if status == "enter" then
		S.in_game = true
		E.active = false
		E.stage = nil
		E.force = nil
		E.borrowed = false
		reset_tracking()
		S.mission_bytes = 0
		S.budget_noted = false
		S.ring = {}
		S.ring_i = 0
		S.last_sig = nil
		S.keys = {}
		local ceiling, floor, emergency, source = limits()
		log_line("[进局] 上限 %.0f（%s）/ 下限 %.0f / 紧急停火线 %.0f；下一轮按 +%.1f、散热属性 %.2f",
			pct(ceiling), source, pct(floor), pct(emergency), pct(next_cost()), S.vent_mod)
	elseif status == "exit" then
		local n = S.n
		log_line("[小结] 喷火 %d 轮；替你散热 %d 次；装不下但不散（怕低于下限）%d 次；拦住接着蓄 %d 次；紧急停火 %d 次；拿掉别人的散热 %d 次；凝视 %d 次（亚空间解放快结束 %d 次）",
			n.cycles, n.vents, n.held_back, n.end_block, n.emergency, n.wg_removed, n.fortress, n.end_vents)
		S.in_game = false
		E.active = false
		E.stage = nil
		E.force = nil
		E.borrowed = false
		reset_tracking()
	end
end

mod.on_all_mods_loaded = function()
	if not S.get_hooked then
		S.get_hooked = true
		mod:hook(CLASS.InputService or "InputService", "_get", merged_get)
		log_line("输入钩子已挂在最外层")
	end
end

mod.on_setting_changed = function(setting_id)
	log_line("设置变化：%s = %s", tostring(setting_id), tostring(mod:get(setting_id)))
end

log_line("已加载 v%s（DEV_BUILD=%s）", MOD_VERSION, tostring(DEV_BUILD))
