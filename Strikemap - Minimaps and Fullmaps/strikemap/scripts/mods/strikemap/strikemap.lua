local mod = get_mod("strikemap")

local Shared = mod._strikemap_shared or mod:io_dofile("strikemap/scripts/mods/strikemap/strikemap_shared")

mod._strikemap_shared = Shared

-- Lightweight burst profiler shared by the sibling modules. It deliberately
-- measures only scheduled/burst work (never marker draw calls), so diagnostics
-- themselves do not become a per-frame cost.
local _perf_operations = {}

local function perf_now()
	local application = rawget(_G, "Application")

	if application and type(application.time_since_launch) == "function" then
		local ok, value = pcall(application.time_since_launch)

		if ok and type(value) == "number" then
			return value
		end
	end

	local os_lib = rawget(_G, "os")
	return os_lib and os_lib.clock and os_lib.clock() or 0
end

function mod.perf_begin()
	return perf_now()
end

function mod.perf_end(name, started)
	if type(name) ~= "string" or type(started) ~= "number" then
		return 0
	end

	local elapsed_ms = math.max(0, (perf_now() - started) * 1000)
	local stat = _perf_operations[name]

	if not stat then
		stat = { count = 0, total_ms = 0, last_ms = 0, max_ms = 0 }
		_perf_operations[name] = stat
	end

	stat.count = stat.count + 1
	stat.total_ms = stat.total_ms + elapsed_ms
	stat.last_ms = elapsed_ms
	stat.max_ms = math.max(stat.max_ms, elapsed_ms)

	return elapsed_ms
end

function mod.perf_diag_lines(add)
	add("performance bursts (last / max / avg ms):")

	local names = {}

	for name in pairs(_perf_operations) do
		names[#names + 1] = name
	end

	table.sort(names)

	if #names == 0 then
		add("  no samples yet")
		return
	end

	for i = 1, #names do
		local name = names[i]
		local stat = _perf_operations[name]
		local average = stat.count > 0 and stat.total_ms / stat.count or 0

		add(string.format("  %s: %.2f / %.2f / %.2f  (%d)",
			name, stat.last_ms, stat.max_ms, average, stat.count))
	end
end

-- ---------------------------------------------------------------------------
-- HUD element registration (same pattern as NumericUI / DMF docs).
-- ---------------------------------------------------------------------------
local ELEMENT_PATH = "strikemap/scripts/mods/strikemap/strikemap_element"
mod:add_require_path(ELEMENT_PATH)


-- Expedition support (live-scanned, tile-composed floor plans for the
-- procedurally assembled expedition game mode).
mod:io_dofile("strikemap/scripts/mods/strikemap/strikemap_expedition")

-- Mission reports (records + persists runs for post-game review).
mod:io_dofile("strikemap/scripts/mods/strikemap/strikemap_reports")

-- Report browser is a proper cursor-driven UIView (registered via DMF), so it
-- gets a real mouse cursor, blocks player movement, and closes on the hotkey.
-- Wrapped in pcall so a UI-load hiccup can never abort the whole mod script.
local REPORT_VIEW_PATH = "strikemap/scripts/mods/strikemap/strikemap_report_view"
mod:add_require_path(REPORT_VIEW_PATH)

pcall(function()
	mod:io_dofile(REPORT_VIEW_PATH)

	if type(mod.register_view) == "function" then
		mod:register_view({
			view_name = "strikemap_report_view",
			view_settings = {
				init_view_function = function(ingame_ui_context)
					return true
				end,
				class = "StrikemapReportView",
				disable_game_world = false,
				game_world_blur = 1.1,
				load_always = true,
				load_in_hub = true,
				package = "packages/ui/views/options_view/options_view",
				path = REPORT_VIEW_PATH,
				state_bound = true,
				display_name = "report_view_title",
			},
			view_transitions = {},
			view_options = { close_all = false, close_previous = false },
		})
	end
end)

local _element_registered = false

if type(mod.register_hud_element) == "function" then
	_element_registered = mod:register_hud_element({
		class_name = "StrikemapElement",
		filename = ELEMENT_PATH,
		use_hud_scale = true,
		visibility_groups = {
			"alive",
			"dead",
		},
	}) == true
end

-- ---------------------------------------------------------------------------
-- Shared state, read by the HUD element via mod.strikemap_state().
-- Everything here is collected from CLIENT-SAFE sources only (no server-only
-- pacing / spawn-point systems): pre-baked map geometry, player units, the
-- game's own live world markers, interactee extensions, and replicated enemy
-- side rosters (with the game's enemy broadphase as a compatibility fallback).
-- ---------------------------------------------------------------------------
local _state = {
	active = false, -- in mission gameplay (panel shows even without map data)
	visible = true,
	geometry_only = false, -- external renderer owns the live HUD; geometry/recording stay active
	mission = nil,
	map = nil, -- parsed map table or nil when this mission has no data
	zoom_mult = 1,
	fullmap = false, -- full-screen overview open?
	fullmap_zoom = 1,
	fullmap_pitch_idx = 1, -- 1 flat, 2 tilted, 3 low angle
	fullmap_floor = 0, -- floors stepped up (+) or down (-) from your own
	objectives = {}, -- array of {x, y, z}
	objective_lines = {}, -- array of {text, progress, side, order} for the panel strip
	objective_events = {}, -- transient area scans: {x,y,z,label,changed_at}
	gates = {}, -- live doors/path blockers: {x,y,z,dx,dy,half,blocked,locked,event,changed_at}
	mission_time = 0,
	pings = {}, -- active player smart tags: {x, y, z, unit, rgb, fade, kind}
	medicae = {}, -- array of {x, y, z, unit, charges}
	supplies = {}, -- openable loot containers: {x, y, z, unit}
	books = {}, -- grimoire/scripture pickups: {x, y, z, unit}
	ammo = {}, -- loose ammo tins/bags: {x, y, z, unit, kind}
	grenades = {}, -- loose grenade pickups: {x, y, z, unit, kind}
	ammo_crates = {}, -- pocketable/deployed ammo crates: {x, y, z, unit, kind}
	med_crates = {}, -- pocketable/deployed medical crates: {x, y, z, unit, kind}
	stimms = {}, -- stimms: {x, y, z, unit, kind}
	materials = {}, -- crafting/other small pickups (opt-in): {x, y, z, unit, kind}
	idols = {}, -- heretic idols still standing: {x, y, z, unit}
	companions = {}, -- allied companions: {x, y, z, unit, fx, fy, owner}
	hazards = {}, -- sleeping daemonhosts: {x, y, z, unit, radius, entry}
	-- Where dead teammates come back: the predicted beacon, who is waiting
	-- (with seconds left), and every beacon in the mission.
	respawn = { beacon = nil, waiting = {}, count = 0, beacons = nil, linear = false },
	sight_mode = "sensor",
	sight_observers = {}, -- {x, y, z, fx, fy} for the visible-area cones
	-- enemy positions by category, arrays of
	-- {x, y, z, unit, enemy_type, sight_alpha, first_seen}
	enemies = {
		horde = {},
		elite = {},
		special = {},
		monster = {},
	},
	-- Whose eyes the map uses this frame: the local player's unit, or the
	-- teammate the camera is watching while dead. Updated every tick.
	view = {
		unit = nil,
		x = nil,
		y = nil,
		z = nil,
		spectating = false,
		spectated_name = nil,
	},
}

local MAPS_DIR = "./../mods/strikemap/maps/"
local DIAG_PATH = "./../mods/strikemap/strikemap_diag.txt"
local MAP_LOAD_ATTEMPTS = 3
local ENEMY_TICK = 0.15
local ENEMY_QUERY_RANGE = 90
local PING_POSITION_TTL = 12
local PING_UNIT_TTL = 45
local PING_FADE_TIME = 0.45
local GATE_SCAN_TICK = 0.25
local GATE_EVENT_TTL = 4.5
local OBJECTIVE_EVENT_TTL = 5.5
-- Sight tuning (one table: the main chunk sits near LuaJIT's 200-local cap).
local SIGHT = {
	RANGE = ENEMY_QUERY_RANGE,
	RAY_BUDGET = 120, -- occlusion rays allowed per sight refresh
	CONE_COS = math.cos(62 * math.pi / 180),
	CLOSE_RANGE = 3.0, -- always "seen" this close, whatever the facing
	EYE_HEIGHT = 1.45,
	TARGET_HEIGHT = 1.1,
	HEAD_HEIGHT = 1.65,
	-- A wall hit within this distance of the target counts as reaching it:
	-- the target's own feet sit inside walkable geometry edges.
	RAY_TARGET_PADDING = 0.6,
	-- Walls only. Bodies (players, minions, companions) never block sight, so
	-- the result cannot depend on how the engine maps hit actors to units.
	RAY_FILTER = "filter_player_character_shooting_raycast_statics",
	-- Sensor preset: anything this close shows, whatever the walls (you would
	-- hear it anyway).
	AWARE_RANGE = 12,
}

local AUTO_DEBRIEF_DELAY = 1.6 -- seconds after the end screen before the debrief pops

local _load_attempts = 0
local _objective_timer = 0
local _gate_timer = 0
local _medicae_timer = 0
local _refresh_timer = 0
local _enemy_timer = 0
local _sight_refresh_due = false
local _markers_live = false -- was the marker pipeline running last update?
local _notified_no_map = false
local _diag_timer = 0
local _diag_written = false
local _mission_time = 0
local _end_screen_seen = false
local _auto_debrief_at = nil
local _auto_debrief_done = false
local _dialogue_restore = {}
local _pings_by_key = {}
local _ping_stats = { seen = 0, unit = 0, position = 0, missed = 0 }
-- Line-of-sight state. `disabled` latches when the raycast API errors;
-- `unreliable` latches when rays claim almost every close, in-view enemy is
-- behind a wall, which only happens when the engine's ray results changed.
-- Either way sight falls back to cones, never to an empty map.
local LOS = {
	disabled = false,
	unreliable = false,
	error = nil,
	rays = 0,
	clear_rays = 0,
	blocked_rays = 0,
	close_rays = 0,
	close_blocked = 0,
}
local _gate_history = { door = {}, blocker = {} }
local _objective_marker_history = {}
local _objective_name_history = {}
local _objective_marker_snapshot_ready = false
local _objective_name_snapshot_ready = false

local DIALOGUE_POPUP_NAMES = {
	hudelementmissionspeaker = true,
	hudelementmissionspeakerpopup = true,
	hudelementdialogue = true,
	hudelementdialoguepopup = true,
	hudelementdialoguespeaker = true,
	hudelementtransmission = true,
	hudelementtransmissionpopup = true,
	hudelementspeaker = true,
	mission_speaker = true,
	mission_speaker_popup = true,
	dialogue_popup = true,
	transmission_popup = true,
}

local DIALOGUE_POPUP_PATTERNS = {
	"mission_speaker",
	"speaker",
	"dialogue",
	"transmission",
}

local DIALOGUE_POPUP_EXCLUDE_PATTERNS = {
	"chat",
	"combat",
	"communication_wheel",
	"objective",
	"world_marker",
	"worldmarker",
}

local NIL_VALUE = {}
local _ui_settings = NIL_VALUE
local _pickup_settings = NIL_VALUE

local function safe(fn)
	local ok, result = pcall(fn)
	if ok then
		return result
	end
	return nil
end

local function pack_results(...)
	return select("#", ...), { ... }
end

local function get_setting(id, default)
	local ok, value = pcall(mod.get, mod, id)

	if ok and value ~= nil then
		return value
	end

	return default
end

-- ---------------------------------------------------------------------------
-- Settings snapshot: per-frame paths (panel_shown, popup suppression, the
-- enemy tick, the attack hook) read these plain fields instead of walking the
-- settings store. Refreshed on any setting change and at mission start.
-- On-by-default checkboxes use `~= false` so a nil (unset) value reads as ON.
-- ---------------------------------------------------------------------------
-- {field, setting id, default, kind}. "on" reads unset as true, "off" as
-- false, "num" coerces numbers and "raw" keeps the stored value.
local SETTINGS_SPEC = {
	{ "enable_minimap", "enable_minimap", true, "on" },
	{ "show_when_no_map", "show_when_no_map", true, "on" },
	{ "map_corner", "map_corner", "top_right", "raw" },
	{ "integrate_objectives", "integrate_objectives", true, "on" },
	{ "record_reports", "record_reports", true, "on" },
	{ "combat_tracking", "perf_combat_tracking", true, "on" },
	{ "enemy_tick_ms", "perf_enemy_tick", 150, "num" },
	{ "scan_range", "perf_enemy_scan_range", ENEMY_QUERY_RANGE, "num" },
	{ "horde_los", "perf_horde_los", "cone", "raw" },
	{ "record_geometry_dumps", "record_geometry_dumps", false, "off" },
	{ "visibility_mode", "marker_visibility_mode", "sensor", "raw" },
	{ "show_hazards", "show_hazards", true, "on" },
	{ "hazard_radius", "hazard_radius", 10, "num" },
	{ "fullmap_view", "fullmap_view", "flat", "raw" },
	{ "show_respawn", "show_respawn", true, "on" },
	{ "show_all_beacons", "show_all_beacons", false, "off" },
	{ "sight_memory", "sight_memory", 2, "num" },
	{ "follow_spectated", "follow_spectated", true, "on" },
	{ "show_horde", "show_horde", true, "on" },
	{ "show_elites", "show_elites", true, "on" },
	{ "show_specials", "show_specials", true, "on" },
	{ "show_monsters", "show_monsters", true, "on" },
	{ "show_companions", "show_companions", true, "on" },
	{ "show_idols", "show_idols", true, "on" },
	{ "show_objectives", "show_objectives", true, "on" },
	{ "show_tactical_updates", "show_tactical_updates", true, "on" },
	{ "show_live_gates", "show_live_gates", true, "on" },
	{ "pulse_new_threats", "pulse_new_threats", true, "on" },
}

local _settings_cache = {
	enemy_tick = ENEMY_TICK,
}
local _settings_generation = 0

local function read_setting_spec(spec)
	local value = get_setting(spec[2], spec[3])
	local kind = spec[4]

	if kind == "on" then
		return value ~= false
	elseif kind == "off" then
		return value == true
	elseif kind == "num" then
		return tonumber(value) or spec[3]
	end

	return value
end

local function refresh_settings_snapshot()
	local cache = _settings_cache
	local changed = false

	for i = 1, #SETTINGS_SPEC do
		local spec = SETTINGS_SPEC[i]
		local value = read_setting_spec(spec)

		if cache[spec[1]] ~= value then
			cache[spec[1]] = value
			changed = true
		end
	end

	local mode = cache.visibility_mode

	if mode ~= "self_los" and mode ~= "all" then
		cache.visibility_mode = "team_los"
	end

	cache.enemy_tick = math.max(0.05, (cache.enemy_tick_ms or 150) / 1000)
	cache.scan_range = math.max(10, math.min(200, cache.scan_range or ENEMY_QUERY_RANGE))
	cache.sight_memory = math.max(0, math.min(30, cache.sight_memory or 2))

	return changed
end

refresh_settings_snapshot()

-- DMF fires this on every widget change; chain any handler a sibling file may
-- have installed rather than clobbering it.
local _chained_on_setting_changed = mod.on_setting_changed

function mod.on_setting_changed(...)
	if _chained_on_setting_changed then
		pcall(_chained_on_setting_changed, ...)
	end

	refresh_settings_snapshot()
	_settings_generation = _settings_generation + 1
end

-- DMF 26.08.19 emits this once after a bulk reset. The individual callbacks
-- normally cover us, but the dedicated event makes renderer invalidation
-- deterministic even when every value was already at its default.
local _chained_on_settings_reset = mod.on_settings_reset

function mod.on_settings_reset(...)
	if _chained_on_settings_reset then
		pcall(_chained_on_settings_reset, ...)
	end

	refresh_settings_snapshot()
	_settings_generation = _settings_generation + 1
end

function mod.strikemap_settings_generation()
	return _settings_generation
end

function mod.geometry_dump_recording_enabled()
	return _settings_cache.record_geometry_dumps == true
end

-- Safety net: anything that writes a setting without going through DMF's
-- callback (keybind toggles, other mods, the offline harness) would otherwise
-- leave the snapshot stale forever. Two reads a second costs nothing.
local _snapshot_timer = 0

local function tick_settings_snapshot(dt)
	_snapshot_timer = _snapshot_timer - (dt or 0)

	if _snapshot_timer <= 0 then
		_snapshot_timer = 0.5

		if refresh_settings_snapshot() then
			_settings_generation = _settings_generation + 1
		end
	end
end

local function sight_range()
	return _settings_cache.scan_range or SIGHT.RANGE
end

local function ui_settings()
	if _ui_settings == NIL_VALUE then
		_ui_settings = safe(function()
			return require("scripts/settings/ui/ui_settings")
		end) or false
	end

	return _ui_settings ~= false and _ui_settings or nil
end

local function pickup_settings()
	if _pickup_settings == NIL_VALUE then
		_pickup_settings = safe(function()
			return require("scripts/settings/pickup/pickups")
		end) or false
	end

	return _pickup_settings ~= false and _pickup_settings or nil
end

local function read_unit_alive(unit)
	return Unit.alive(unit) == true
end

local function unit_alive(unit)
	if unit == nil then
		return false
	end

	local ok, alive = pcall(read_unit_alive, unit)

	return ok and alive == true
end

local function read_unit_position(unit)
	if not Unit.alive(unit) then
		return nil
	end

	return Unit.world_position(unit, 1)
end

local function unit_position(unit)
	if unit == nil then
		return nil
	end

	local ok, pos = pcall(read_unit_position, unit)

	if ok then
		return pos
	end

	return nil
end

local function read_unit_data(unit, key)
	if Unit.has_data and not Unit.has_data(unit, key) then
		return nil
	end

	return Unit.get_data and Unit.get_data(unit, key) or nil
end

local function unit_get_data(unit, key)
	if not unit then
		return nil
	end

	local ok, value = pcall(read_unit_data, unit, key)

	if ok then
		return value
	end

	return nil
end

-- Direct (unguarded) form for callers already running under a pcall.
local function extension_interaction_type_raw(ext)
	if not ext then
		return nil
	end

	local interaction_type = ext._active_interaction_type

	if not interaction_type or interaction_type == "none" then
		interaction_type = ext.interaction_type and ext:interaction_type() or nil
	end

	return interaction_type ~= "none" and interaction_type or nil
end

local function extension_interaction_type(ext)
	local ok, interaction_type = pcall(extension_interaction_type_raw, ext)

	if ok then
		return interaction_type
	end

	return nil
end

local function read_interactee_extension(unit)
	return ScriptUnit.has_extension(unit, "interactee_system")
		and ScriptUnit.extension(unit, "interactee_system")
end

local function unit_interaction_type(unit)
	local ok, ext = pcall(read_interactee_extension, unit)

	if not ok then
		return nil
	end

	return extension_interaction_type(ext)
end

local function classify_pickup_type(pickup_type)
	if type(pickup_type) ~= "string" then
		return nil
	end

	local settings = pickup_settings()
	local pickup = settings and settings.by_name and settings.by_name[pickup_type] or nil

	if pickup and pickup.is_side_mission_pickup then
		return "book"
	end

	if pickup_type == "small_clip" or pickup_type == "large_clip" then
		return "ammo"
	elseif pickup_type == "small_grenade" then
		return "grenade"
	elseif pickup_type == "ammo_cache_pocketable" or pickup_type == "ammo_cache_deployable" then
		return "ammo_crate"
	elseif pickup_type == "medical_crate_pocketable" or pickup_type == "medical_crate_deployable" then
		return "med_crate"
	elseif pickup_type == "syringe_ability_boost_pocketable" then
		return "stimm_ability"
	elseif pickup_type == "syringe_corruption_pocketable" then
		return "stimm_corruption"
	elseif pickup_type == "syringe_power_boost_pocketable" then
		return "stimm_power"
	elseif pickup_type == "syringe_speed_boost_pocketable" then
		return "stimm_speed"
	elseif pickup_type == "syringe_broker_pocketable" then
		return "stimm_broker"
	elseif pickup_type:find("luggable", 1, true) then
		return "luggable"
	elseif pickup_type:find("metal", 1, true) or pickup_type:find("platinum", 1, true) then
		return "material"
	end

	return nil
end

local function ping_kind_from_unit(unit)
	if not unit_alive(unit) then
		return nil
	end

	local has_health_station = safe(function()
		local ext = ScriptUnit.has_extension(unit, "health_station_system")

		return ext ~= nil and ext ~= false
	end)

	if has_health_station then
		return "medicae"
	end

	local interaction_type = unit_interaction_type(unit)

	if interaction_type == "health_station" then
		return "medicae"
	elseif interaction_type == "ammunition" then
		return "ammo"
	elseif interaction_type == "grenade" then
		return "grenade"
	elseif interaction_type == "side_mission" then
		return "book"
	end

	local pickup_kind = classify_pickup_type(unit_get_data(unit, "pickup_type"))

	if pickup_kind then
		return pickup_kind
	end

	local target_type = unit_get_data(unit, "smart_tag_target_type")

	if target_type == "pickup" then
		return "pickup"
	end

	return nil
end

local function read_position_xyz(pos)
	return pos.x, pos.y, pos.z
end

local function copy_position(pos)
	if pos == nil then
		return nil
	end

	-- Fast path: one pcall on a named reader covers engine Vector3s and plain
	-- {x, y, z} tables without allocating a single closure.
	local fast_ok, fx, fy, fz = pcall(read_position_xyz, pos)

	if fast_ok and type(fx) == "number" and type(fy) == "number" then
		return { x = fx, y = fy, z = tonumber(fz) or 0 }
	end

	local unbox_fn = safe(function()
		return pos.unbox
	end)

	if type(unbox_fn) == "function" then
		local unboxed = safe(function()
			return pos:unbox()
		end)

		if unboxed then
			pos = unboxed
		end
	end

	local x = safe(function()
		return pos.x
	end)
	local y = safe(function()
		return pos.y
	end)
	local z = safe(function()
		return pos.z
	end)

	if type(pos) == "table" then
		x = x or pos[1]
		y = y or pos[2]
		z = z or pos[3]
	end

	x, y, z = tonumber(x), tonumber(y), tonumber(z) or 0

	if x and y then
		return { x = x, y = y, z = z }
	end

	return nil
end

local function marker_visibility_mode()
	return _settings_cache.visibility_mode or "sensor"
end

local function read_world_forward(unit)
	local rot = Unit.world_rotation and Unit.world_rotation(unit, 1)
	return rot and Quaternion and Quaternion.forward and Quaternion.forward(rot) or nil
end

local function read_local_forward(unit)
	local rot = Unit.local_rotation and Unit.local_rotation(unit, 1)
	return rot and Quaternion and Quaternion.forward and Quaternion.forward(rot) or nil
end

local function unit_forward_xy(unit)
	local ok, fwd = pcall(read_world_forward, unit)

	if not ok or not fwd then
		ok, fwd = pcall(read_local_forward, unit)
	end

	local fx, fy

	if ok and fwd then
		local read_ok, x, y = pcall(read_position_xyz, fwd)

		if read_ok then
			fx, fy = tonumber(x), tonumber(y)
		end
	end

	if not fx or not fy then
		return 0, 1
	end

	local len_sq = fx * fx + fy * fy

	if len_sq <= 0.0001 then
		return 0, 1
	end

	local len = math.sqrt(len_sq)
	return fx / len, fy / len
end

-- ---------------------------------------------------------------------------
-- View: whose eyes the map uses. Alive -> your own unit. Dead -> the teammate
-- the camera follows (when Follow Spectated Teammate is on). Otherwise nil,
-- and the renderer falls back to the camera position.
-- ---------------------------------------------------------------------------
local View = {}

function View.read_follow_unit(player)
	local handler = player and player.camera_handler

	return handler and handler.camera_follow_unit and handler:camera_follow_unit() or nil
end

function View.read_player_name(player)
	return player and player.name and player:name() or nil
end

function View.player_of_unit(unit)
	local players = safe(function()
		return Managers.player:players()
	end)

	if type(players) == "table" and unit then
		for _, player in pairs(players) do
			if player and player.player_unit == unit then
				return player
			end
		end
	end

	return nil
end

function View.refresh()
	local view = _state.view
	local player_manager = Managers and Managers.player
	local player = player_manager and safe(function()
		return player_manager:local_player(1)
	end)
	local unit = player and player.player_unit
	local spectating = false

	if not unit_alive(unit) then
		unit = nil

		if _settings_cache.follow_spectated then
			local ok, follow = pcall(View.read_follow_unit, player)

			if ok and unit_alive(follow) then
				unit = follow
				spectating = true
			end
		end
	end

	local pos = unit and copy_position(unit_position(unit))

	if pos then
		view.unit = unit
		view.x, view.y, view.z = pos.x, pos.y, pos.z
	else
		view.unit = nil
		view.x, view.y, view.z = nil, nil, nil
		spectating = false
	end

	if spectating ~= view.spectating or (spectating and view.spectated_unit ~= unit) then
		view.spectated_unit = spectating and unit or nil

		local ok, name = pcall(View.read_player_name, spectating and View.player_of_unit(unit) or nil)

		view.spectated_name = ok and type(name) == "string" and name or nil
	end

	view.spectating = spectating

	return view
end

local function write_sight_observer(out, index, unit, is_local)
	local pos = copy_position(unit_position(unit))

	if not pos then
		return index
	end

	local fx, fy

	if is_local and type(mod._camera_forward_x) == "number" and type(mod._camera_forward_y) == "number" then
		fx, fy = mod._camera_forward_x, mod._camera_forward_y
	else
		fx, fy = unit_forward_xy(unit)
	end

	local entry = out[index + 1] or {}

	entry.x, entry.y, entry.z = pos.x, pos.y, pos.z
	entry.fx, entry.fy = fx, fy
	entry.is_local = is_local == true
	entry.unit = unit
	out[index + 1] = entry

	return index + 1
end

local function collect_sight_observers(mode)
	local observers = _state.sight_observers
	local count = 0

	if mode ~= "all" then
		local view_unit = _state.view.unit

		if view_unit then
			count = write_sight_observer(observers, count, view_unit, true)
		end

		local player_manager = Managers.player

		if (mode == "team_los" or mode == "sensor") and player_manager and player_manager.players then
			local players = safe(function()
				return player_manager:players()
			end)

			if type(players) == "table" then
				for _, other in pairs(players) do
					local unit = other and other.player_unit

					if unit and unit ~= view_unit and unit_alive(unit) then
						count = write_sight_observer(observers, count, unit, false)
					end
				end
			end
		end
	end

	for i = count + 1, #observers do
		observers[i] = nil
	end

	return observers, count
end

local function level_physics_world()
	local world = safe(function()
		return Managers.world and Managers.world:world("level_world")
	end)

	return safe(function()
		local physics = Managers.state and Managers.state.physics
		return physics and physics.physics_world and physics:physics_world() or nil
	end) or safe(function()
		return world and World.get_data and World.get_data(world, "physics_world") or nil
	end) or safe(function()
		return world and World.physics_world and World.physics_world(world) or nil
	end)
end

-- ---------------------------------------------------------------------------
-- Wall checks. One "closest" ray against level statics only, so bodies never
-- block sight and the answer never depends on actor -> unit lookups. A hit
-- that lands within SIGHT.RAY_TARGET_PADDING of the target counts as clear.
-- ---------------------------------------------------------------------------
function LOS.cast(physics_world, from, direction, distance)
	return PhysicsWorld.raycast(physics_world, from, direction, distance,
		"closest", "types", "statics", "collision_filter", SIGHT.RAY_FILTER)
end

-- Returns true (wall in the way), false (clear) or nil (cannot tell).
function LOS.blocked(physics_world, ox, oy, oz, tx, ty, tz)
	if LOS.disabled or LOS.unreliable or not physics_world then
		return nil
	end

	local vector3 = rawget(_G, "Vector3")
	local physics = rawget(_G, "PhysicsWorld")

	-- Existence checks only: in-game Vector3 is a table with __call, not a
	-- function, so a type() == "function" guard would skip every ray.
	if vector3 == nil or physics == nil or physics.raycast == nil then
		LOS.disabled = true
		LOS.error = "raycast API missing"

		return nil
	end

	local dx, dy, dz = tx - ox, ty - oy, tz - oz
	local distance = math.sqrt(dx * dx + dy * dy + dz * dz)

	if distance <= 0.05 then
		return false
	end

	local ok, hit, second, third = pcall(LOS.cast, physics_world, vector3(ox, oy, oz),
		vector3(dx / distance, dy / distance, dz / distance), distance)

	if not ok then
		LOS.disabled = true
		LOS.error = tostring(hit)

		return nil
	end

	LOS.rays = LOS.rays + 1

	if not hit then
		LOS.clear_rays = LOS.clear_rays + 1

		return false
	end

	-- Stingray returns (hit, position, distance, normal, actor); some bindings
	-- return the hit table {position, distance, normal, actor} or start with
	-- the position. Read the distance from whichever shape arrived.
	local hit_distance

	if hit == true then
		hit_distance = third
	elseif type(hit) == "table" then
		hit_distance = hit[2]
	else
		hit_distance = second
	end

	if type(hit_distance) == "number" and hit_distance >= distance - SIGHT.RAY_TARGET_PADDING then
		LOS.clear_rays = LOS.clear_rays + 1

		return false
	end

	LOS.blocked_rays = LOS.blocked_rays + 1

	return true
end

-- Same-floor enemies 3-6 m away in plain view are virtually never all behind
-- walls. If rays say they are, the engine's ray results changed under us:
-- stop trusting them for the rest of the mission and fall back to cones.
function LOS.note_close(blocked)
	LOS.close_rays = LOS.close_rays + 1

	if blocked then
		LOS.close_blocked = LOS.close_blocked + 1
	end

	if not LOS.unreliable and LOS.close_rays >= 30 and LOS.close_blocked >= LOS.close_rays * 0.95 then
		LOS.unreliable = true
		LOS.error = "rays blocked " .. LOS.close_blocked .. "/" .. LOS.close_rays .. " close targets"
	end
end

function LOS.reset()
	LOS.disabled = false
	LOS.unreliable = false
	LOS.error = nil
	LOS.rays, LOS.clear_rays, LOS.blocked_rays = 0, 0, 0
	LOS.close_rays, LOS.close_blocked = 0, 0
end

-- ---------------------------------------------------------------------------
-- Sight: per-unit "last seen" times. Enemies fade out over Remember Spotted
-- Enemies seconds after leaving sight; pickups, stations and idols stay
-- once anyone has seen them. Occlusion rays are the most expensive thing the
-- mod does, so each refresh has a budget and resumes where the last one ran
-- out (entries that miss out keep the result they had).
-- ---------------------------------------------------------------------------
local Sight = {
	seen = setmetatable({}, { __mode = "k" }),
	first = setmetatable({}, { __mode = "k" }),
	cursor = setmetatable({}, { __mode = "k" }),
	budget = 0,
	observers = nil,
	observer_count = 0,
	physics_world = nil,
	range_sq = 0,
}

function Sight.reset()
	Sight.seen = setmetatable({}, { __mode = "k" })
	Sight.first = setmetatable({}, { __mode = "k" })
	Sight.cursor = setmetatable({}, { __mode = "k" })
end

-- true / false / nil (out of rays: keep the previous answer).
function Sight.check(target, observer, skip_raycast, height, head, aware)
	local dx, dy = target.x - observer.x, target.y - observer.y
	local dz = (target.z or 0) - (observer.z or 0)
	local dist_sq = dx * dx + dy * dy

	if dist_sq + dz * dz <= SIGHT.CLOSE_RANGE * SIGHT.CLOSE_RANGE then
		return true
	end

	if aware and dist_sq + dz * dz <= aware * aware then
		return true
	end

	if dist_sq > Sight.range_sq then
		return false
	end

	if dist_sq > 0.0001 then
		local dist = math.sqrt(dist_sq)

		if (dx * observer.fx + dy * observer.fy) / dist < SIGHT.CONE_COS then
			return false
		end
	end

	if skip_raycast then
		return true
	end

	if Sight.budget <= 0 then
		return nil
	end

	Sight.budget = Sight.budget - 1

	local physics_world = Sight.physics_world
	local ox, oy, oz = observer.x, observer.y, (observer.z or 0) + SIGHT.EYE_HEIGHT
	local base_z = target.z or 0
	local blocked = LOS.blocked(physics_world, ox, oy, oz, target.x, target.y, base_z + height)

	if blocked == nil then
		return true -- rays unavailable: the cone decides
	end

	if blocked and head and Sight.budget > 0 then
		Sight.budget = Sight.budget - 1
		blocked = LOS.blocked(physics_world, ox, oy, oz, target.x, target.y, base_z + head)

		if blocked == nil then
			return true
		end
	end

	if dist_sq <= 36 and dz > -1.5 and dz < 1.5 then
		LOS.note_close(blocked)
	end

	return not blocked
end

function Sight.visible_to_any(target, skip_raycast, height, head, aware)
	local count = Sight.observer_count

	if count <= 0 then
		return true
	end

	local incomplete = false
	local observers = Sight.observers

	for i = 1, count do
		local result = Sight.check(target, observers[i], skip_raycast, height, head, aware)

		if result then
			return true
		elseif result == nil then
			incomplete = true
		end
	end

	if incomplete then
		return nil
	end

	return false
end

-- Fade value for a last-seen time: 1 while in sight, fading to 35% over the
-- memory window, then gone. Discovery-model entries stay at 1 once seen.
function Sight.fade(seen, now, memory, discovery)
	if not seen then
		return 0
	end

	if discovery then
		return 1
	end

	local age = now - seen

	if age <= 0.05 then
		return 1
	end

	if memory <= 0 or age >= memory then
		return 0
	end

	return 1 - (age / memory) * 0.65
end

-- Pooled pickup slots change owner on every sweep. Start each one from its
-- own unit's discovery state so a reused slot never shows a stranger's.
function Sight.prime(entry)
	local unit = entry.unit
	local discovered = _settings_cache.visibility_mode == "all" or (unit and Sight.seen[unit] ~= nil)

	entry.seen_at = nil
	entry.sight_alpha = discovered and 1 or 0
	entry.visible_by_sight = discovered and true or false
	entry.first_seen = unit and Sight.first[unit] or nil
end

function Sight.set(entry, alpha, now)
	local unit = entry.unit

	if alpha > 0 and unit and not Sight.first[unit] then
		Sight.first[unit] = now
	end

	entry.sight_alpha = alpha
	entry.visible_by_sight = alpha > 0
	entry.first_seen = unit and Sight.first[unit] or nil
end

-- opts: skip (cone only), height/head (ray target heights), discovery
-- (stay once seen), always (never hidden: objectives, pings, allies).
function Sight.apply(list, mode, now, opts)
	if type(list) ~= "table" then
		return
	end

	local count = #list

	if count == 0 then
		return
	end

	if mode == "all" or opts.always then
		for i = 1, count do
			local entry = list[i]

			if type(entry) == "table" then
				Sight.set(entry, 1, now)
			end
		end

		return
	end

	local memory = _settings_cache.sight_memory or 0
	local discovery = opts.discovery == true
	local start = Sight.cursor[list] or 0
	local stopped_at

	if start >= count then
		start = 0
	end

	for n = 1, count do
		local i = (start + n - 1) % count + 1
		local entry = list[i]

		if type(entry) == "table" and type(entry.x) == "number" and type(entry.y) == "number" then
			local unit = entry.unit
			local seen

			if unit then
				seen = Sight.seen[unit]
			else
				seen = entry.seen_at
			end

			if not (discovery and seen) and not stopped_at then
				local result = Sight.visible_to_any(entry, opts.skip, opts.height or SIGHT.TARGET_HEIGHT, opts.head,
					opts.aware)

				if result == true then
					seen = now

					if unit then
						Sight.seen[unit] = now
					else
						entry.seen_at = now
					end
				elseif result == nil and Sight.budget <= 0 then
					-- Out of rays: resume here next refresh. This entry and the
					-- rest of the list keep their previous answer.
					stopped_at = i
				end
			end

			Sight.set(entry, Sight.fade(seen, now, memory, discovery), now)
		end
	end

	Sight.cursor[list] = stopped_at or 0
end

SIGHT.ENEMY = { height = SIGHT.TARGET_HEIGHT, head = SIGHT.HEAD_HEIGHT }
SIGHT.HORDE = { height = SIGHT.TARGET_HEIGHT, head = SIGHT.HEAD_HEIGHT }
SIGHT.PICKUP = { height = 0.45, head = 1.0, discovery = true }
SIGHT.ALWAYS = { always = true }

local function refresh_sight_visibility()
	local mode = marker_visibility_mode()
	local now = _mission_time
	local range = sight_range()

	_state.sight_mode = mode
	Sight.budget = SIGHT.RAY_BUDGET
	Sight.range_sq = range * range
	Sight.observers, Sight.observer_count = collect_sight_observers(mode)
	Sight.physics_world = mode ~= "all" and level_physics_world() or nil

	-- Sensor (the default): specialists and monsters always show while in
	-- scan range - the game announces them with sound anyway - and anything
	-- within AWARE_RANGE shows whatever the walls. Elites and the horde still
	-- need a squad member's eyes beyond that.
	local sensor = mode == "sensor"

	SIGHT.ENEMY.aware = sensor and SIGHT.AWARE_RANGE or nil
	SIGHT.HORDE.aware = SIGHT.ENEMY.aware

	-- Spend the bounded ray budget on threats first; a room full of loot must
	-- never decide whether a specialist gets checked.
	Sight.apply(_state.enemies.monster, mode, now, sensor and SIGHT.ALWAYS or SIGHT.ENEMY)
	Sight.apply(_state.enemies.special, mode, now, sensor and SIGHT.ALWAYS or SIGHT.ENEMY)
	Sight.apply(_state.enemies.elite, mode, now, SIGHT.ENEMY)

	-- Horde dots are most of every wave; per-dot rays are precision nobody
	-- reads off a small panel, so the default checks the cone only.
	SIGHT.HORDE.skip = _settings_cache.horde_los ~= "raycast"
	Sight.apply(_state.enemies.horde, mode, now, SIGHT.HORDE)

	Sight.apply(_state.medicae, mode, now, SIGHT.PICKUP)
	Sight.apply(_state.idols, mode, now, SIGHT.PICKUP)
	Sight.apply(_state.books, mode, now, SIGHT.PICKUP)
	Sight.apply(_state.supplies, mode, now, SIGHT.PICKUP)
	Sight.apply(_state.ammo, mode, now, SIGHT.PICKUP)
	Sight.apply(_state.grenades, mode, now, SIGHT.PICKUP)
	Sight.apply(_state.ammo_crates, mode, now, SIGHT.PICKUP)
	Sight.apply(_state.med_crates, mode, now, SIGHT.PICKUP)
	Sight.apply(_state.stimms, mode, now, SIGHT.PICKUP)
	Sight.apply(_state.materials, mode, now, SIGHT.PICKUP)

	-- The game already shows these through walls; hiding them helps nobody.
	Sight.apply(_state.objectives, mode, now, SIGHT.ALWAYS)
	Sight.apply(_state.pings, mode, now, SIGHT.ALWAYS)
	Sight.apply(_state.companions, mode, now, SIGHT.ALWAYS)
end

local POSITION_FIELDS = {
	"_target_position",
	"target_position",
	"_world_position",
	"world_position",
	"_position",
	"position",
	"_location",
	"location",
	"_target_location",
	"target_location",
	"_hit_position",
	"hit_position",
}

local POSITION_METHODS = {
	"target_position",
	"world_position",
	"position",
}

local function position_from_fields(source)
	if source == nil then
		return nil
	end

	if type(source) == "table" then
		for i = 1, #POSITION_FIELDS do
			local pos = copy_position(rawget(source, POSITION_FIELDS[i]))

			if pos then
				return pos
			end
		end
	end

	for i = 1, #POSITION_METHODS do
		local method = safe(function()
			return source[POSITION_METHODS[i]]
		end)

		if type(method) == "function" then
			local pos = copy_position(safe(function()
				return method(source)
			end))

			if pos then
				return pos
			end
		end
	end

	return nil
end

local function position_from_args(...)
	local n = select("#", ...)

	for i = 1, n do
		local arg = select(i, ...)
		local pos = copy_position(arg) or position_from_fields(arg)

		if pos then
			return pos
		end
	end

	return nil
end

local function player_from_unit(unit)
	if not unit then
		return nil
	end

	local players = safe(function()
		return Managers.player and Managers.player:players()
	end)

	if type(players) == "table" then
		for _, player in pairs(players) do
			if player and player.player_unit == unit then
				return player
			end
		end
	end

	return nil
end

local function rgb_from_tagger_unit(tagger_unit)
	local player = player_from_unit(tagger_unit)
	local settings = ui_settings()
	local slot_colors = settings and settings.player_slot_colors
	local slot = player and player.slot and safe(function()
		return player:slot()
	end)
	local slot_color = slot_colors and slot and slot_colors[slot]

	if type(slot_color) == "table" and #slot_color >= 4 then
		return { slot_color[2], slot_color[3], slot_color[4] }
	end

	return { 110, 214, 235 }
end

local function clear_ping_keys(entry)
	if type(entry) ~= "table" or type(entry.keys) ~= "table" then
		return
	end

	for i = 1, #entry.keys do
		local key = entry.keys[i]

		if _pings_by_key[key] == entry then
			_pings_by_key[key] = nil
		end
	end

	entry.keys = {}
end

local function remember_ping_key(entry, key)
	if key == nil then
		return
	end

	_pings_by_key[key] = entry
	entry.keys = entry.keys or {}
	entry.keys[#entry.keys + 1] = key
end

local function release_ping_entry(entry)
	if entry and not entry.removed_at then
		entry.removed_at = _mission_time
		entry.fade = 1
	end
end

local function raw_field(source, field)
	if type(source) == "table" then
		return rawget(source, field)
	end

	return nil
end

local function track_smart_tag_ping(smart_tag, tag_id, template, tagger_unit, target_unit, ...)
	-- Geometry-only mode has no live Strikemap HUD to consume pings. Avoid
	-- accumulating unit references while an external renderer owns the map.
	if _state.geometry_only then
		return
	end

	tagger_unit = tagger_unit or raw_field(smart_tag, "_tagger_unit") or raw_field(smart_tag, "tagger_unit")
	target_unit = target_unit or raw_field(smart_tag, "_target_unit") or raw_field(smart_tag, "target_unit")

	local unit = unit_alive(target_unit) and target_unit or nil
	local pos = unit and unit_position(unit)
		or position_from_fields(smart_tag)
		or position_from_args(template, tagger_unit, target_unit, ...)

	if not pos then
		_ping_stats.missed = _ping_stats.missed + 1
		return
	end

	local key = tag_id or smart_tag or (#_state.pings + 1)
	local entry = _pings_by_key[key]
	local is_new = entry == nil

	entry = entry or {}

	clear_ping_keys(entry)

	entry.x, entry.y, entry.z = pos.x, pos.y, pos.z
	entry.unit = unit
	entry.kind = unit and ping_kind_from_unit(unit) or nil
	entry.rgb = rgb_from_tagger_unit(tagger_unit)
	entry.started_at = _mission_time
	entry.removed_at = nil
	entry.fade = 1
	entry.expires_at = _mission_time + (unit and PING_UNIT_TTL or PING_POSITION_TTL)
	entry.tag_id = tag_id

	if is_new then
		_state.pings[#_state.pings + 1] = entry
	end

	remember_ping_key(entry, key)
	remember_ping_key(entry, smart_tag)
	remember_ping_key(entry, tag_id)
	remember_ping_key(entry, raw_field(smart_tag, "_tag_id"))
	remember_ping_key(entry, raw_field(smart_tag, "tag_id"))

	_ping_stats.seen = _ping_stats.seen + 1

	if unit then
		_ping_stats.unit = _ping_stats.unit + 1
	else
		_ping_stats.position = _ping_stats.position + 1
	end
end

local function release_smart_tag_ping(smart_tag, tag_id)
	local entry = _pings_by_key[smart_tag]
		or _pings_by_key[tag_id]
		or _pings_by_key[raw_field(smart_tag, "_tag_id")]
		or _pings_by_key[raw_field(smart_tag, "tag_id")]

	release_ping_entry(entry)
end

local function refresh_pings()
	local now = _mission_time
	local kept = 0

	for i = 1, #_state.pings do
		local entry = _state.pings[i]

		if entry.unit then
			local pos = unit_position(entry.unit)

			if pos then
				entry.x, entry.y, entry.z = pos.x, pos.y, pos.z
				entry.kind = ping_kind_from_unit(entry.unit) or entry.kind
			else
				entry.unit = nil
				release_ping_entry(entry)
			end
		end

		if not entry.removed_at and entry.expires_at and now > entry.expires_at then
			release_ping_entry(entry)
		end

		if entry.removed_at then
			entry.fade = math.max(0, 1 - (now - entry.removed_at) / PING_FADE_TIME)
		else
			entry.fade = 1
		end

		if entry.fade > 0 then
			kept = kept + 1
			_state.pings[kept] = entry
		else
			clear_ping_keys(entry)
		end
	end

	for i = kept + 1, #_state.pings do
		_state.pings[i] = nil
	end
end

local function panel_shown()
	return _state.active and _state.visible ~= false
		and _state.geometry_only ~= true
		and _settings_cache.enable_minimap ~= false
		and (_state.map ~= nil or _settings_cache.show_when_no_map ~= false)
end

local function should_suppress_dialogue_popup()
	-- Popups live along the top of the screen; only a top-anchored map covers
	-- them, and never while the full-screen map has the screen.
	local corner = _settings_cache.map_corner

	return panel_shown() and _state.fullmap ~= true and (corner == "top_right" or corner == "top_center")
end

-- The vanilla objective feed is hidden while the panel draws its own themed
-- objective strip (integrate_objectives).
local function should_suppress_objective_feed()
	return panel_shown() and _settings_cache.integrate_objectives ~= false
end

-- Memoized: this runs against every HUD element name several times per frame,
-- and the name set is small and fixed - never pay the lower/gsub twice.
local _dialogue_name_matches = {}

local function dialogue_popup_name_matches(name)
	if type(name) ~= "string" then
		return false
	end

	local cached = _dialogue_name_matches[name]

	if cached ~= nil then
		return cached
	end

	local key = name:lower():gsub("[%s%-]+", "_")
	local matched = DIALOGUE_POPUP_NAMES[key] == true

	if not matched then
		matched = true

		for i = 1, #DIALOGUE_POPUP_EXCLUDE_PATTERNS do
			if key:find(DIALOGUE_POPUP_EXCLUDE_PATTERNS[i], 1, true) then
				matched = false
				break
			end
		end

		if matched then
			matched = false

			for i = 1, #DIALOGUE_POPUP_PATTERNS do
				if key:find(DIALOGUE_POPUP_PATTERNS[i], 1, true) then
					matched = true
					break
				end
			end
		end
	end

	_dialogue_name_matches[name] = matched

	return matched
end

local function remember_field(target, field)
	if type(target) ~= "table" then
		return nil
	end

	local rec = _dialogue_restore[target]

	if not rec then
		rec = {}
		_dialogue_restore[target] = rec
	end

	if rec[field] == nil then
		local value = target[field]
		rec[field] = value == nil and NIL_VALUE or value
	end

	return rec
end

local function hide_widget(widget)
	if type(widget) ~= "table" then
		return
	end

	if type(widget.style) ~= "table" and type(widget.content) ~= "table" and widget.visible == nil then
		return
	end

	remember_field(widget, "visible")
	widget.visible = false

	if widget.dirty ~= nil then
		widget.dirty = true
	end
end

local function hide_widget_table(widgets)
	if type(widgets) ~= "table" then
		return
	end

	for _, widget in pairs(widgets) do
		hide_widget(widget)
	end
end

local function hide_dialogue_element(element)
	if type(element) ~= "table" then
		return
	end

	hide_widget_table(rawget(element, "_widgets_by_name"))
	hide_widget_table(rawget(element, "_widgets"))
	hide_widget_table(rawget(element, "_widget_array"))

	mod._dialogue_popup_suppressed = true
end

local function restore_dialogue_popup()
	for target, rec in pairs(_dialogue_restore) do
		if type(target) == "table" and type(rec) == "table" then
			for field, value in pairs(rec) do
				target[field] = value == NIL_VALUE and nil or value
			end
		end
	end

	_dialogue_restore = {}
	mod._dialogue_popup_suppressed = false
end

-- Which gates were active last frame; when the combination changes, restore
-- everything once and re-hide the current set in the same pass (no flash,
-- and originals are re-captured from their restored values).
local _suppress_sig = 0

local function suppress_dialogue_popup(hud)
	local hide_popups = should_suppress_dialogue_popup()
	local sig = hide_popups and 1 or 0

	if sig ~= _suppress_sig then
		restore_dialogue_popup()
		_suppress_sig = sig
	end

	if not hide_popups then
		return
	end

	hud = hud or safe(function()
		return Managers.ui and Managers.ui:get_hud()
	end)

	if type(hud) ~= "table" then
		return
	end

	local elements = rawget(hud, "_elements")

	if type(elements) ~= "table" then
		return
	end

	-- _dialogue_restore must NOT be reset here: this runs every frame, and the
	-- widgets are already hidden by then - wiping the table would re-capture
	-- "hidden" as the original state. Only restore_dialogue_popup clears it.
	for element_name, element in pairs(elements) do
		if dialogue_popup_name_matches(element_name) then
			hide_dialogue_element(element)
		end
	end
end

-- HUD widgets are pooled and can become active long after mission start (the
-- expedition tracker is one example). Restore the state captured after the
-- previous update, let vanilla advance its widgets, then capture that fresh
-- state before hiding them for rendering. This prevents an initially-hidden
-- pooled widget from being restored to false forever when the panel closes.
local function update_hud_with_suppression(func, self, ...)
	restore_dialogue_popup()

	local num_results, results = pack_results(func(self, ...))

	suppress_dialogue_popup(self)

	return unpack(results, 1, num_results)
end

if type(mod.hook) == "function" then
	local class_lookup = rawget(_G, "CLASS")
	local ui_hud_class = class_lookup and class_lookup.UIHud or "UIHud"

	mod:hook(ui_hud_class, "update", update_hud_with_suppression)

	-- Never mutate objective-feed widgets. Expeditions reuse and reactivate
	-- these pooled widgets during a run, so saving their mission-start
	-- visibility can strand the expedition panel in a hidden state. Skipping
	-- only the draw leaves vanilla's lifecycle untouched and needs no restore.
	local function hook_objective_draw(class_name)
		mod:hook(class_name, "_draw_widgets", function(func, self, ...)
			if should_suppress_objective_feed() then
				return
			end

			return func(self, ...)
		end)
	end

	hook_objective_draw("HudElementMissionObjectiveFeed")
	hook_objective_draw("HudElementMissionObjectiveTracker")

	mod:hook("SmartTag", "init", function(func, self, tag_id, template, tagger_unit, target_unit, ...)
		local args = { ... }
		local args_n = select("#", ...)
		local num_results, results = pack_results(func(self, tag_id, template, tagger_unit, target_unit, unpack(args, 1, args_n)))

		safe(function()
			track_smart_tag_ping(self, tag_id, template, tagger_unit, target_unit, unpack(args, 1, args_n))
		end)

		return unpack(results, 1, num_results)
	end)

	mod:hook("SmartTag", "destroy", function(func, self, ...)
		safe(function()
			release_smart_tag_ping(self)
		end)

		local num_results, results = pack_results(func(self, ...))

		return unpack(results, 1, num_results)
	end)
end

-- ---------------------------------------------------------------------------
-- End-of-mission debrief: when the end screen appears, freeze the report
-- capture (the mission is decided) and, if enabled, pop the report browser
-- with an automatic replay - the scoreboard-mod pattern, but for the map.
-- ---------------------------------------------------------------------------
local function on_mission_end_screen()
	if _end_screen_seen or not _state.mission then
		return
	end

	_end_screen_seen = true

	if mod.report_freeze then
		safe(mod.report_freeze)
	end
end

-- EndView is the normal end screen; EndPlayerView is hooked as a fallback so
-- the debrief still fires if a flow ever skips straight to the player cards.
if type(mod.hook_safe) == "function" then
	pcall(function()
		mod:hook_safe("EndView", "on_enter", on_mission_end_screen)
	end)
	pcall(function()
		mod:hook_safe("EndPlayerView", "on_enter", on_mission_end_screen)
	end)
end

local function auto_debrief_tick()
	if not _end_screen_seen or _auto_debrief_done then
		return
	end

	_auto_debrief_at = _auto_debrief_at or (_mission_time + AUTO_DEBRIEF_DELAY)

	if _mission_time < _auto_debrief_at then
		return
	end

	_auto_debrief_done = true

	if get_setting("auto_open_report", true) == false then
		return
	end

	local already_open = safe(function()
		return mod.report_view and mod.report_view().open
	end)

	if already_open then
		return
	end

	mod._auto_replay_pending = true

	local opened = safe(function()
		Managers.ui:open_view("strikemap_report_view")

		return true
	end)

	if not opened then
		mod._auto_replay_pending = nil
	end
end

function mod.strikemap_state()
	return _state
end

-- ---------------------------------------------------------------------------
-- Keybind functions (referenced by name from strikemap_data.lua)
-- ---------------------------------------------------------------------------
local function report_open()
	return mod.report_view and mod.report_view().open
end

-- While the report browser is open, the shared strikemap keys drive it so the
-- whole feature needs only ONE extra keybind (open/close): toggle = cycle
-- overlay, zoom in/out = next/previous run. While the full map is open, the
-- same key cycles its pitch (top-down / tactical / low orbit) instead.
function mod.toggle_strikemap()
	if report_open() then
		if mod.report_cycle_layer then
			mod.report_cycle_layer()
		end
		return
	end

	if _state.geometry_only then
		return
	end

	if _state.fullmap then
		_state.fullmap_pitch_idx = (_state.fullmap_pitch_idx or 2) % 3 + 1
		return
	end

	_state.visible = not _state.visible
end

-- Full-screen map. Zoom keybinds retarget to it while it is open. It opens
-- in the perspective the option asks for, on your own floor.
local FULLMAP_VIEW_INDEX = { flat = 1, tilt = 2, low = 3 }

local function open_fullmap(peek)
	_state.fullmap = true
	_state.fullmap_peek = peek
	_state.fullmap_floor = 0
	_state.fullmap_pitch_idx = FULLMAP_VIEW_INDEX[_settings_cache.fullmap_view] or 1
end

function mod.toggle_fullmap()
	if _state.geometry_only or not _state.active then
		return
	end

	if _state.fullmap then
		_state.fullmap = false
		_state.fullmap_peek = false
	else
		open_fullmap(false)
	end
end

-- Hold-to-view variant ("held" keybind: called with true on press, false on
-- release). Releasing never closes a map that was opened with the toggle.
function mod.peek_fullmap(is_pressed)
	if _state.geometry_only or not _state.active then
		return
	end

	if is_pressed ~= false then
		if not _state.fullmap then
			open_fullmap(true)
		end
	elseif _state.fullmap_peek then
		_state.fullmap = false
		_state.fullmap_peek = false
	end
end

-- Step the floor the full-screen map lights up and down through the floors
-- around you (0 = the one you stand on).
function mod.fullmap_floor_up()
	if _state.fullmap then
		_state.fullmap_floor = math.min(8, (_state.fullmap_floor or 0) + 1)
	end
end

function mod.fullmap_floor_down()
	if _state.fullmap then
		_state.fullmap_floor = math.max(-8, (_state.fullmap_floor or 0) - 1)
	end
end

SIGHT.VISIBILITY_ORDER = { "sensor", "team_los", "self_los", "all" }

function mod.cycle_marker_visibility()
	local current = _settings_cache.visibility_mode or "team_los"
	local next_mode = SIGHT.VISIBILITY_ORDER[1]

	for i = 1, #SIGHT.VISIBILITY_ORDER do
		if SIGHT.VISIBILITY_ORDER[i] == current then
			next_mode = SIGHT.VISIBILITY_ORDER[i % #SIGHT.VISIBILITY_ORDER + 1]

			break
		end
	end

	-- Saved like any other option, so the menu and the next session agree.
	mod:set("marker_visibility_mode", next_mode, true)
	refresh_settings_snapshot()
	_settings_generation = _settings_generation + 1

	safe(function()
		local label = mod:localize("marker_visibility_" .. next_mode)

		mod:notify(mod:localize("visibility_now", label))
	end)
end

function mod.strikemap_zoom_in()
	if report_open() then
		if mod.report_browser_next then
			mod.report_browser_next()
		end
	elseif _state.geometry_only then
		return
	elseif _state.fullmap then
		_state.fullmap_zoom = math.min(4, (_state.fullmap_zoom or 1) * 1.15)
	else
		_state.zoom_mult = math.max(0.4, _state.zoom_mult / 1.25)
	end
end

function mod.strikemap_zoom_out()
	if report_open() then
		if mod.report_browser_prev then
			mod.report_browser_prev()
		end
	elseif _state.geometry_only then
		return
	elseif _state.fullmap then
		_state.fullmap_zoom = math.max(0.5, (_state.fullmap_zoom or 1) / 1.15)
	else
		_state.zoom_mult = math.min(2.5, _state.zoom_mult * 1.25)
	end
end

-- ---------------------------------------------------------------------------
-- Map data loading. Files are generated by tools/convert_maps.py; triangle
-- coords live in packed strings (LuaJIT constant-count limits) so we parse
-- them into one flat number array here, once per mission. Cell index strings
-- are parsed lazily by the element.
-- ---------------------------------------------------------------------------
-- File IO must go through Mods.lua.io: the DMF mod environment has no usable
-- global `io` (DMF itself and scoreboard-ii both deepcopy Mods.lua.io). This
-- was the reason v1 shipped with an invisible map: the loader silently got nil.
local function get_io()
	local mods = rawget(_G, "Mods")
	return (mods and mods.lua and mods.lua.io) or rawget(_G, "_io") or rawget(_G, "io")
end

local function load_lua_table_file(path)
	local io_lib = get_io()
	local load_fn = (rawget(_G, "Mods") and Mods.lua and Mods.lua.loadstring)
		or rawget(_G, "loadstring")
		or load

	if not io_lib or not load_fn or not path then
		return nil
	end

	local file = io_lib.open(path, "r")

	if not file then
		return nil
	end

	local content = file:read("*all")
	file:close()

	if type(content) ~= "string" or content == "" then
		return nil
	end

	local chunk = load_fn(content, path)

	if not chunk then
		return nil
	end

	local ok, result = pcall(chunk)

	if ok and type(result) == "table" then
		return result
	end

	return nil
end

-- `pause` (optional) is called every few thousand numbers; the mission
-- loader passes one that yields its coroutine once a frame's budget is used,
-- so a large floor plan parses across several frames instead of one hitch.
local function parse_map(raw, pause)
	if type(raw) ~= "table" or type(raw.tdata) ~= "table" or type(raw.cells) ~= "table" then
		return nil
	end

	local function parse_chunks(chunks)
		local values = {}
		local n = 0

		if type(chunks) ~= "table" then
			return values, 0
		end

		for i = 1, #chunks do
			local chunk = chunks[i]

			if type(chunk) == "string" then
				for num in chunk:gmatch("[^,;]+") do
					n = n + 1
					values[n] = tonumber(num) or 0

					if pause and n % 4096 == 0 then
						pause()
					end
				end
			end
		end

		return values, n
	end

	local t, n = parse_chunks(raw.tdata)

	if n < 7 then
		return nil
	end

	local contours, contour_n = parse_chunks(raw.cdata)
	local stairs, stair_n = parse_chunks(raw.sdata)
	local hatches, hatch_n = parse_chunks(raw.hdata)
	local transitions, transition_n = parse_chunks(raw.rdata)

	-- Format 4: every triangle and outline belongs to a level (one whole
	-- walkable surface that never stacks over itself; see rebake_maps.py).
	local tri_levels, contour_levels, level_data, companions
	local flights, flight_n = {}, 0

	if (raw.format_version or 1) >= 4 and type(raw.ldata) == "table" then
		local tl, tl_n = parse_chunks(raw.ldata)
		local cl, cl_n = parse_chunks(raw.cldata)
		local vd = parse_chunks(raw.vdata)

		-- Stair flights: cx, cy, dx, dy (uphill), zlo, zhi, level.
		flights, flight_n = parse_chunks(raw.fdata)

		-- cldata: level, kind (1 wall, 2 doorway), level outside it (0 none).
		if tl_n == math.floor(n / 7) and cl_n == math.floor(contour_n / 5) * 3 then
			tri_levels, contour_levels, level_data = tl, cl, vd
			companions = {}

			for i, entry in ipairs(type(raw.companions) == "table" and raw.companions or {}) do
				local list = {}

				for id in tostring(entry):gmatch("%d+") do
					list[#list + 1] = tonumber(id)
				end

				companions[i] = list
			end
		end
	end

	return {
		level_count = tri_levels and math.floor(#level_data / 3) or 0,
		tl = tri_levels,
		cl = contour_levels,
		levels = level_data,
		companions = companions,
		flight_count = math.floor(flight_n / 7),
		f = flights,
		flight_cells = type(raw.flight_cells) == "table" and raw.flight_cells or {},
		flight_cell_cache = {},
		mission = raw.mission,
		format_version = raw.format_version or 1,
		z_band = raw.z_band or 2.5,
		hatch_spacing = raw.hatch_spacing or 2,
		grid_cell = raw.grid_cell or 16,
		tri_count = math.floor(n / 7),
		t = t,
		cells = raw.cells,
		cell_cache = {},
		contour_count = math.floor(contour_n / 5),
		c = contours,
		contour_cells = type(raw.contour_cells) == "table" and raw.contour_cells or {},
		contour_cell_cache = {},
		stair_count = math.floor(stair_n / 6),
		s = stairs,
		stair_cells = type(raw.stair_cells) == "table" and raw.stair_cells or {},
		stair_cell_cache = {},
		hatch_count = math.floor(hatch_n / 5),
		h = hatches,
		hatch_cells = type(raw.hatch_cells) == "table" and raw.hatch_cells or {},
		hatch_cell_cache = {},
		transition_count = math.floor(transition_n / 4),
		r = transitions,
		transition_cells = type(raw.transition_cells) == "table" and raw.transition_cells or {},
		transition_cell_cache = {},
	}
end

local function try_load_map(mission_name)
	local raw = load_lua_table_file(MAPS_DIR .. mission_name .. ".lua")

	if not raw then
		return nil
	end

	return safe(function()
		return parse_map(raw)
	end)
end

-- Mission-start loader: the same work as try_load_map, run in a coroutine
-- that gives the frame back once MapLoad.slice seconds of work are done.
local MapLoad = { job = nil, slice = 0.004 }

function MapLoad.pause()
	if perf_now() - MapLoad.slice_started >= MapLoad.slice then
		coroutine.yield()
	end
end

function MapLoad.start(mission_name)
	MapLoad.job = {
		mission = mission_name,
		co = coroutine.create(function()
			local raw = load_lua_table_file(MAPS_DIR .. mission_name .. ".lua")

			if not raw then
				return nil
			end

			coroutine.yield()

			return parse_map(raw, MapLoad.pause)
		end),
	}
end

-- Returns done, map. A failed parse counts as "done, no map".
function MapLoad.step()
	local job = MapLoad.job

	if not job then
		return true, nil
	end

	MapLoad.slice_started = perf_now()

	local started = mod.perf_begin()
	local ok, result = coroutine.resume(job.co)

	mod.perf_end("map load slice", started)

	if not ok then
		MapLoad.job = nil
		MapLoad.error = tostring(result)

		return true, nil
	end

	if coroutine.status(job.co) == "dead" then
		MapLoad.job = nil

		return true, type(result) == "table" and result or nil
	end

	return false, nil
end

-- Load a parsed floor plan by mission id (used by the report browser to draw
-- the map of a run that is not the one currently being played).
function mod.load_map(mission_name)
	return try_load_map(mission_name)
end

-- World-space bounds of a parsed map, for standalone report rendering.
function mod.map_bounds(map)
	if not map or not map.t or not map.tri_count or map.tri_count <= 0 then
		return nil
	end

	local t = map.t
	local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
	local z0, z1 = math.huge, -math.huge

	for i = 0, map.tri_count - 1 do
		local o = i * 7

		for k = 0, 2 do
			local x = t[o + 1 + k * 2]
			local y = t[o + 2 + k * 2]

			if x < x0 then x0 = x end
			if x > x1 then x1 = x end
			if y < y0 then y0 = y end
			if y > y1 then y1 = y end
		end

		local z = t[o + 7]

		if z < z0 then z0 = z end
		if z > z1 then z1 = z end
	end

	return { x0 = x0, y0 = y0, x1 = x1, y1 = y1, z0 = z0, z1 = z1 }
end

-- ---------------------------------------------------------------------------
-- External minimap compatibility API. COMPATIBILITY_API.txt is the public
-- contract; keep this table session-stable and the map context mission-stable.
-- Geometry arrays and the packed spatial index are deliberately shared by
-- reference with Strikemap's renderer, making the API zero-copy and read-only.
-- ---------------------------------------------------------------------------
local COMPAT_API_VERSION = 1

local _compat_api = nil
local _compat_context = nil
local _compat_context_failed = false
local _compat_vectors = nil
local _compat_vectors_failed = false
local _compat_revision = 0
local _compat_source_map = nil
local _compat_source_revision = nil
local _compat_consumers = {}
local _compat_consumer_count = 0
local _compat_status = {}
local _compat_logged = {}

local function compat_log_once(key, message)
	if _compat_logged[key] then
		return
	end

	_compat_logged[key] = true
	safe(function()
		if type(mod.info) == "function" then
			mod:info(message)
		end
	end)
end

local function compat_api_enabled()
	return get_setting("compat_api_enabled", true) ~= false
end

-- Manual geometry-only mode remains useful even with API sharing disabled.
-- Automatic takeover, however, only applies while the API itself is enabled;
-- otherwise a stale registration could hide Strikemap while exposing nothing.
local function compat_geometry_only_enabled()
	if get_setting("compat_geometry_only", false) == true then
		return true
	end

	return compat_api_enabled()
		and _compat_consumer_count > 0
		and get_setting("compat_auto_geometry_only", false) == true
end

local function build_compat_context(mission_name, map)
	local bounds = mod.map_bounds(map)

	if not bounds then
		error("map bounds are unavailable")
	end

	local spatial_index = map.cells

	-- Live expedition maps build their renderer index directly as arrays so
	-- triangles can be appended cheaply. The public API promises packed index
	-- strings, so snapshot that index whenever the geometry revision changes.
	if map.live then
		spatial_index = {}

		for key, ids in pairs(map.cell_cache or {}) do
			if type(ids) == "table" and #ids > 0 then
				local packed = {}

				for i = 1, #ids do
					packed[i] = tostring(ids[i])
				end

				spatial_index[key] = table.concat(packed, ",")
			end
		end
	end

	return {
		api_version = COMPAT_API_VERSION,
		mission_name = mission_name,
		map_id = mission_name,
		revision = _compat_revision,
		triangles = map.t,
		tri_count = map.tri_count,
		triangle_stride = 7,
		grid_cell = map.grid_cell or 16,
		spatial_index = spatial_index,
		bounds = bounds,
		minimum_z = bounds.z0,
		maximum_z = bounds.z1,
	}
end

-- Vector layers (walls, stair ticks, deck hatching, incline ink, ramp
-- anchors + chain classification) for consumers rendering the tactical
-- style themselves. Contours/stairs/hatches/transitions come baked or from
-- the runtime fallback; slope ink and chain classification are derived by
-- the element's builders, which the exported trigger runs on demand so a
-- geometry-only consumer never depends on Strikemap drawing a frame.
local function build_vector_context(mission_name, map)
	if mod._ensure_map_vectors then
		mod._ensure_map_vectors(map)
	end

	local chains = {}
	local chain_of = {}
	local id_by_chain = {}
	local anchor_chain = map.anchor_chain

	if anchor_chain then
		for i = 1, map.transition_count or 0 do
			local chain = anchor_chain[i]

			if chain then
				local id = id_by_chain[chain]

				if not id then
					id = #chains + 1
					id_by_chain[chain] = id
					chains[id] = { zlo = chain.zlo, zhi = chain.zhi, steep = chain.steep == true }
				end

				chain_of[i] = id
			end
		end
	end

	return {
		api_version = COMPAT_API_VERSION,
		mission_name = mission_name,
		map_id = mission_name,
		revision = _compat_revision,
		contours = map.c or {},
		contour_count = map.contour_count or 0,
		contour_stride = 5,
		-- Optional (API v1 addition): on runtime-built layers, contour indices a
		-- later triangle closed off. Consumers may skip these; baked maps have none.
		dead_contours = map.contour_dead or {},
		stairs = map.s or {},
		stair_count = map.stair_count or 0,
		stair_stride = 6,
		hatches = map.h or {},
		hatch_count = map.hatch_count or 0,
		hatch_stride = 5,
		hatch_spacing = map.hatch_spacing or 2,
		slopes = map.slope_segs or {},
		slope_count = map.slope_seg_count or 0,
		slope_stride = 5,
		transitions = map.r or {},
		transition_count = map.transition_count or 0,
		transition_stride = 4,
		transition_chain = chain_of,
		chains = chains,
	}
end

-- Track the cheap map identity/revision eagerly, but defer bounds walking and
-- packed live-index creation until a consumer actually asks for the context.
local function compat_refresh_context(mission_name)
	local map = _state.map

	if not map or not compat_api_enabled() then
		return
	end

	-- A live expedition map exists before its first scan result. Keep the API
	-- in "loading" instead of publishing infinite bounds or latching an error.
	if (map.tri_count or 0) <= 0 then
		return
	end

	local source_revision = map.live and (map.revision or 0) or 0

	if _compat_source_map ~= map or _compat_source_revision ~= source_revision then
		_compat_source_map = map
		_compat_source_revision = source_revision
		_compat_revision = _compat_revision + 1
		_compat_context = nil
		_compat_context_failed = false
		_compat_vectors = nil
		_compat_vectors_failed = false
		_state.exp_revision = map.live and source_revision or nil
	end
end

local function compat_clear_context()
	if _compat_source_map or _compat_context then
		_compat_revision = _compat_revision + 1
	end

	_compat_source_map = nil
	_compat_source_revision = nil
	_compat_context = nil
	_compat_context_failed = false
	_compat_vectors = nil
	_compat_vectors_failed = false
end

local function compat_status_name()
	if not compat_api_enabled() then
		return "disabled"
	elseif not _state.active or not _state.mission then
		return "not_in_mission"
	elseif _compat_context_failed == _compat_revision then
		return "error"
	elseif _compat_source_map then
		return "map_loaded"
	elseif _state.map or _load_attempts < MAP_LOAD_ATTEMPTS then
		return "loading"
	end

	return "map_unavailable"
end

local function compat_get_status()
	local status = _compat_status
	local name = compat_status_name()

	status.api_version = COMPAT_API_VERSION
	status.available = name ~= "disabled"
	status.status = name
	status.map_loaded = name == "map_loaded"
	status.mission_name = _state.mission
	status.map_id = _state.mission
	status.geometry_revision = _compat_revision
	status.geometry_only = _state.geometry_only == true
	status.recording_active = get_setting("record_reports", true) ~= false

	return status
end

local function compat_get_map_context()
	if not compat_api_enabled() then
		return nil
	end

	compat_refresh_context(_state.mission)

	if _compat_context and _compat_context.revision == _compat_revision then
		return _compat_context
	end

	if not _compat_source_map or _compat_context_failed == _compat_revision then
		return nil
	end

	local started = mod.perf_begin()
	local ok, context = pcall(build_compat_context, _state.mission, _compat_source_map)
	mod.perf_end("compatibility map export", started)

	if ok and context then
		_compat_context = context
		compat_log_once("api_ready", "Compatibility API ready.")
	else
		_compat_context = nil
		_compat_context_failed = _compat_revision
		compat_log_once("context_failed", "Compatibility context build failed: " .. tostring(context))
	end

	return _compat_context
end

-- Lazily built on first request per geometry revision, then the exact same
-- table until the revision changes (same caching contract as the map
-- context). Never raises; a failed build latches nil until the next
-- revision/mission.
local function compat_get_vector_context()
	local map_context = compat_get_map_context()

	if not map_context or not _state.map then
		return nil
	end

	if _compat_vectors and _compat_vectors.revision == _compat_revision then
		return _compat_vectors
	end

	-- a failed build latches nil only for ITS revision; expedition growth
	-- bumps the revision without a mission change and gets a fresh attempt
	if _compat_vectors_failed == _compat_revision then
		return nil
	end

	local started = mod.perf_begin()
	local ok, context = pcall(build_vector_context, map_context.mission_name, _state.map)
	mod.perf_end("compatibility vector export", started)

	if ok and context then
		_compat_vectors = context
	else
		_compat_vectors = nil
		_compat_vectors_failed = _compat_revision
		compat_log_once("vector_context_failed",
			"Compatibility vector context build failed: " .. tostring(context))
	end

	return _compat_vectors
end

local function compat_register_consumer(consumer_id)
	if type(consumer_id) ~= "string" or consumer_id == "" then
		return false
	end

	if not _compat_consumers[consumer_id] then
		_compat_consumers[consumer_id] = true
		_compat_consumer_count = _compat_consumer_count + 1
		compat_log_once("consumer_on_" .. consumer_id,
			"External geometry consumer registered: " .. consumer_id .. ".")
	end

	return true
end

local function compat_unregister_consumer(consumer_id)
	if type(consumer_id) ~= "string" or not _compat_consumers[consumer_id] then
		return false
	end

	_compat_consumers[consumer_id] = nil
	_compat_consumer_count = math.max(0, _compat_consumer_count - 1)
	compat_log_once("consumer_off_" .. consumer_id,
		"External geometry consumer unregistered: " .. consumer_id .. ".")

	return true
end

-- Works with both strikemap:get_compatibility_api() and the dot form. Lua
-- ignores the extra self argument, and repeated calls return the same table.
function mod.get_compatibility_api()
	if not _compat_api then
		_compat_api = {
			api_version = COMPAT_API_VERSION,
			get_status = compat_get_status,
			get_map_context = compat_get_map_context,
			get_vector_context = compat_get_vector_context,
			register_consumer = compat_register_consumer,
			unregister_consumer = compat_unregister_consumer,
		}
	end

	return _compat_api
end

-- ---------------------------------------------------------------------------
-- Marker collection
-- ---------------------------------------------------------------------------
-- Objective TEXT entries (header + progress) for the on-panel objective strip.
-- Same client-safe source the vanilla tracker reads.
local function collect_objective_lines()
	local lines = _state.objective_lines
	local count = 0

	if get_setting("integrate_objectives", true) ~= false then
		local active = safe(function()
			local em = Managers.state and Managers.state.extension
			local system = em and em:system("mission_objective_system")

			return system and system:active_objectives()
		end)

		if type(active) == "table" then
			for objective in pairs(active) do
				safe(function()
					if objective:use_hud() ~= false and objective:hide_widget() ~= true then
						local header = objective:header()

						if type(header) == "string" and header ~= "" then
							if header:sub(1, 4) == "loc_" then
								header = safe(function()
									return Localize(header)
								end) or header
							end

							local has_second = safe(function()
								return objective:has_second_progression()
							end) == true
							local progress = safe(function()
								return has_second and objective:second_progression()
									or objective:progression()
							end)

							count = count + 1

							local entry = lines[count] or {}
							entry.text = header
							entry.name = safe(function()
								return objective:name()
							end) or header
							entry.progress = safe(function()
								return objective:progress_bar()
							end) == true and tonumber(progress) or nil
							entry.side = safe(function()
								return objective:is_side_mission()
							end) == true
							entry.order = tonumber(safe(function()
								return objective:order_of_activation()
							end)) or 0
							lines[count] = entry
						end
					end
				end)
			end
		end
	end

	for i = count + 1, #lines do
		lines[i] = nil
	end

	if count > 1 then
		table.sort(lines, function(a, b)
			if a.side ~= b.side then
				return not a.side -- main objectives first
			end

			return a.order < b.order
		end)
	end
end

local function objective_activation_label()
	local current = {}
	local label

	for i = 1, #_state.objective_lines do
		local line = _state.objective_lines[i]
		local name = tostring(line.name or line.text or i)

		current[name] = true

		if _objective_name_snapshot_ready and not _objective_name_history[name] then
			local lower = string.lower(name .. " " .. tostring(line.text or ""))

			if lower:find("extract", 1, true) or lower:find("evac", 1, true)
				or lower:find("escape", 1, true) or lower:find("end_zone", 1, true) then
				label = "EXTRACTION OPEN"
			else
				label = label or "NEW OBJECTIVE"
			end
		end
	end

	_objective_name_history = current
	_objective_name_snapshot_ready = true

	return label
end

local function push_objective_event(x, y, z, label)
	if type(x) ~= "number" or type(y) ~= "number" then
		return
	end

	local events = _state.objective_events

	if #events >= 8 then
		table.remove(events, 1)
	end

	events[#events + 1] = {
		x = x,
		y = y,
		z = z,
		label = label or "NEW OBJECTIVE",
		changed_at = _mission_time,
	}
end

local function clear_objective_tracking()
	_objective_marker_history = {}
	_objective_name_history = {}
	_objective_marker_snapshot_ready = false
	_objective_name_snapshot_ready = false
	_state.objective_events = {}
end

local function collect_objectives()
	local out = _state.objectives
	local count = 0
	local pending_label
	local event_emitted = false
	local seen_markers = {}
	local valid_marker_snapshot = false

	safe(collect_objective_lines)
	pending_label = objective_activation_label()

	if mod:get("show_objectives") ~= false then
		local by_type = safe(function()
			local hud = Managers.ui and Managers.ui:get_hud()
			local wm = hud and hud:element("HudElementWorldMarkers")
			return wm and rawget(wm, "_markers_by_type")
		end)

		if type(by_type) == "table" then
			valid_marker_snapshot = true

			for marker_type, markers in pairs(by_type) do
				if type(marker_type) == "string" and marker_type:find("objective") and type(markers) == "table" then
					for i = 1, #markers do
						local marker = markers[i]
						local pos
						local marker_key = tostring(marker_type) .. ":" .. tostring(marker.id or marker.unit or marker)

						if marker.world_position then
							pos = safe(function()
								return marker.world_position:unbox()
							end)
						elseif marker.unit then
							pos = safe(function()
								return Unit.alive(marker.unit) and Unit.world_position(marker.unit, 1) or nil
							end)
						end

						if pos then
							seen_markers[marker_key] = true
							count = count + 1
							local entry = out[count] or {}
							entry.x, entry.y, entry.z = pos.x, pos.y, pos.z
							entry.marker_type = marker_type
							out[count] = entry

							local history = _objective_marker_history[marker_key]

							if not history then
								_objective_marker_history[marker_key] = { x = pos.x, y = pos.y, z = pos.z }

								if _objective_marker_snapshot_ready and get_setting("show_tactical_updates", true) ~= false then
									local lower_type = string.lower(tostring(marker_type))
									local label = pending_label

									if lower_type:find("extract", 1, true) or lower_type:find("end_zone", 1, true) then
										label = "EXTRACTION OPEN"
									end

									push_objective_event(pos.x, pos.y, pos.z, label or "NEW OBJECTIVE")
									event_emitted = true
								end
							else
								history.x, history.y, history.z = pos.x, pos.y, pos.z
							end
						end
					end
				end
			end
		end
	end

	if valid_marker_snapshot then
		for key in pairs(_objective_marker_history) do
			if not seen_markers[key] then
				_objective_marker_history[key] = nil
			end
		end

		_objective_marker_snapshot_ready = true
	end

	if pending_label and not event_emitted and count > 0 and get_setting("show_tactical_updates", true) ~= false then
		push_objective_event(out[1].x, out[1].y, out[1].z, pending_label)
	end

	for i = #_state.objective_events, 1, -1 do
		if _mission_time - (_state.objective_events[i].changed_at or _mission_time) > OBJECTIVE_EVENT_TTL then
			table.remove(_state.objective_events, i)
		end
	end

	for i = count + 1, #out do
		out[i] = nil
	end
end

-- Replicated tactical topology. Darktide does not expose an authoritative
-- client-side "can I path there?" query: nav-layer blocking is maintained on
-- the server. Door animation state and MissionPathBlocker component state do
-- replicate, however, so these make a reliable cross-client live gate layer.
--
-- Every unit with a Door component gets an extension: route doors, side-room
-- doors, the closet doors the level flow opens to let a wave out, prop doors
-- set into walls, doors on other decks. Each bar is fitted to the baked plan
-- (the walkable line through the door volume, run out to the wall on either
-- hand) and kept only where the plan carries on past both sides of it, so
-- closets, props and doors onto nothing fall away. Callouts are reserved for
-- mission events on the main route; a teammate opening a side door changes
-- quietly.
local Gate = {
	STEP = 0.25, -- metres per probe along the door line
	MARGIN = 0.6, -- an opening may run this far past the unit's box
	Z_TOL = 2.0, -- plan floor within this of the box bottom counts
	STEP_DZ = 1.0, -- successive probes must stay within this height
	SIDE = { 0.7, 1.6 }, -- probes past the box on each side of the bar
	ROUTE_DIST = 1.5, -- the main path crossing within this of the bar
	SPAWNER_DIST = 2.0, -- a spawner exit this close marks a closet door
	GUESS_HALF = 4, -- reach to try when a unit has no box at all
	QUIET_TTL = 1.5, -- a quiet change keeps showing this long once open
	PLACE_PER_TICK = 8, -- fits per scan, so a door-heavy mission has no hitch
	queries = nil,
	queries_failed = false,
}

function Gate.inside(px, py, ax, ay, bx, by, cx, cy)
	local d1 = (px - bx) * (ay - by) - (ax - bx) * (py - by)
	local d2 = (px - cx) * (by - cy) - (bx - cx) * (py - cy)
	local d3 = (px - ax) * (cy - ay) - (cx - ax) * (py - ay)
	local negative = d1 < -0.0001 or d2 < -0.0001 or d3 < -0.0001
	local positive = d1 > 0.0001 or d2 > 0.0001 or d3 > 0.0001

	return not (negative and positive)
end

-- Triangle ids in the plan cell under (x, y). Packed "1,5,9" strings are
-- parsed on first use into the cell cache the renderer shares.
function Gate.cell_ids(map, x, y)
	local cell = map.grid_cell or 16
	local key = math.floor(x / cell) .. ":" .. math.floor(y / cell)
	local cache = map.cell_cache
	local cached = cache and cache[key]

	if cached ~= nil then
		return cached ~= false and cached or nil
	end

	local packed = map.cells and map.cells[key]
	local ids

	if type(packed) == "table" then
		ids = packed
	elseif type(packed) == "string" then
		ids = {}

		for num in packed:gmatch("[^,]+") do
			ids[#ids + 1] = tonumber(num)
		end
	end

	if cache then
		cache[key] = ids or false
	end

	return ids
end

-- Height and level of the plan floor at (x, y) nearest z (within tol).
function Gate.floor_at(map, x, y, z, tol)
	local ids = Gate.cell_ids(map, x, y)

	if not ids then
		return nil
	end

	local tris, tl = map.t, map.tl
	local best, best_dz, best_level = nil, tol, nil

	for i = 1, #ids do
		local idx = ids[i]
		local o = (idx - 1) * 7
		local dz = math.abs(tris[o + 7] - z)

		if dz < best_dz and Gate.inside(x, y, tris[o + 1], tris[o + 2], tris[o + 3], tris[o + 4],
			tris[o + 5], tris[o + 6]) then
			best, best_dz, best_level = tris[o + 7], dz, tl and tl[idx] or nil
		end
	end

	return best, best_level
end

-- The unit's oriented box as a flat footprint: centre, bottom height, the
-- longer horizontal axis (the door line) and half spans along and across
-- it. Falls back to the unit's position with a guessed axis.
function Gate.footprint(unit)
	if not safe(function()
		return Unit.alive(unit)
	end) then
		return nil
	end

	local f = safe(function()
		local tm, half_size = Unit.box(unit)

		if not tm or not half_size or not Matrix4x4 then
			return nil
		end

		local t = Matrix4x4.translation(tm)
		local right = Matrix4x4.right(tm)
		local forward = Matrix4x4.forward(tm)
		local rl = math.sqrt(right.x * right.x + right.y * right.y)
		local fl = math.sqrt(forward.x * forward.x + forward.y * forward.y)

		if rl <= 0.001 or fl <= 0.001 then
			return nil
		end

		local rs = math.abs(half_size.x or 0) * rl
		local fs = math.abs(half_size.y or 0) * fl
		local out = { x = t.x, y = t.y, z = t.z - math.abs(half_size.z or 0) }

		if rs >= fs then
			out.ux, out.uy, out.hu = right.x / rl, right.y / rl, rs
			out.nx, out.ny, out.hn = forward.x / fl, forward.y / fl, fs
		else
			out.ux, out.uy, out.hu = forward.x / fl, forward.y / fl, fs
			out.nx, out.ny, out.hn = right.x / rl, right.y / rl, rs
		end

		return out
	end)

	if f then
		return f
	end

	local pos = safe(function()
		return Unit.world_position(unit, 1)
	end)

	if not pos then
		return nil
	end

	return {
		x = pos.x, y = pos.y, z = pos.z,
		ux = 1, uy = 0, hu = Gate.GUESS_HALF,
		nx = 0, ny = 1, hn = 0.5,
		guess = true,
	}
end

-- Fit a bar to the plan: the walkable line through the footprint, run out
-- along the door axis to where the plan stops (the frame, the wall), and
-- the plan must carry on past both sides of it. Nil when it does not: the
-- door opens onto nothing the squad can walk.
function Gate.fit(map, f)
	local step = Gate.STEP
	local line_x, line_y, line_z, level

	-- The centre line first, then lines nearer either face of the box.
	for i = 0, math.floor((f.hn + 0.3) / 0.3) * 2 do
		local offset = math.ceil(i / 2) * 0.3 * (i % 2 == 0 and -1 or 1)
		local x, y = f.x + f.nx * offset, f.y + f.ny * offset
		local z, lid = Gate.floor_at(map, x, y, f.z, Gate.Z_TOL)

		if z then
			line_x, line_y, line_z, level = x, y, z, lid

			break
		end
	end

	if not line_z then
		return nil
	end

	local reach = f.hu + Gate.MARGIN
	local run = {}

	for side = -1, 1, 2 do
		local t, last_z = 0, line_z

		while t + step <= reach do
			local z = Gate.floor_at(map, line_x + f.ux * (t + step) * side, line_y + f.uy * (t + step) * side,
				last_z, Gate.STEP_DZ)

			if not z then
				break
			end

			t, last_z = t + step, z
		end

		-- The wall stands somewhere in the first unwalkable step.
		run[side] = t + step <= reach and t + step * 0.5 or reach
	end

	local shift = (run[1] - run[-1]) * 0.5
	local bar = {
		x = line_x + f.ux * shift,
		y = line_y + f.uy * shift,
		z = line_z,
		dx = f.ux,
		dy = f.uy,
		half = math.max(0.6, (run[1] + run[-1]) * 0.5),
		level = level,
	}

	for side = -1, 1, 2 do
		local open = false

		for j = 1, #Gate.SIDE do
			local d = (f.hn + Gate.SIDE[j]) * side

			if Gate.floor_at(map, bar.x + f.nx * d, bar.y + f.ny * d, line_z, Gate.Z_TOL) then
				open = true

				break
			end
		end

		if not open then
			return nil
		end
	end

	return bar
end

-- Where the bar goes: fitted to the plan when there is one, else straight
-- from the box. A unit without a box tries both axes; the shorter run is
-- the one across the corridor.
function Gate.place(map, f)
	if not map then
		return {
			x = f.x, y = f.y, z = f.z,
			dx = f.ux, dy = f.uy,
			half = math.max(1.2, math.min(6, f.hu)),
			fitted = false,
		}
	end

	local bar = Gate.fit(map, f)

	if f.guess then
		local other = Gate.fit(map, {
			x = f.x, y = f.y, z = f.z,
			ux = f.nx, uy = f.ny, hu = f.hu,
			nx = f.ux, ny = f.uy, hn = f.hn,
		})

		if other and (not bar or other.half < bar.half) then
			bar = other
		end
	end

	if bar then
		bar.fitted = true
	end

	return bar
end

function Gate.route_queries()
	if Gate.queries == nil and not Gate.queries_failed then
		local ok, module = pcall(require, "scripts/utilities/main_path_queries")

		if ok and type(module) == "table" and module.closest_position then
			Gate.queries = module
		else
			Gate.queries_failed = true
		end
	end

	return Gate.queries
end

-- Does the main route cross this bar? Nil while the engine cannot say.
function Gate.on_route(bar)
	local queries = Gate.route_queries()

	if not queries then
		return nil
	end

	local ok, p = pcall(queries.closest_position, Vector3(bar.x, bar.y, bar.z))

	if not ok or p == nil then
		return nil
	end

	local px, py, pz = p.x, p.y, p.z

	if type(px) ~= "number" or type(py) ~= "number" then
		return nil
	end

	if type(pz) == "number" and math.abs(pz - bar.z) > 3 then
		return false
	end

	local along = (px - bar.x) * bar.dx + (py - bar.y) * bar.dy

	along = math.max(-bar.half, math.min(bar.half, along))

	local qx, qy = bar.x + bar.dx * along - px, bar.y + bar.dy * along - py

	return qx * qx + qy * qy <= Gate.ROUTE_DIST * Gate.ROUTE_DIST
end

-- A minion spawner's exit right at the bar: the closet door of a wave
-- spawner. The host sees the spawner extensions; clients may not.
function Gate.near_spawner(bar)
	local extension_manager = Managers.state and Managers.state.extension
	local system = extension_manager and safe(function()
		return extension_manager:system("minion_spawner_system")
	end)
	local spawners = type(system) == "table" and rawget(system, "_unit_to_extension_map")

	if type(spawners) ~= "table" then
		return false
	end

	local limit = Gate.SPAWNER_DIST * Gate.SPAWNER_DIST

	for _, extension in pairs(spawners) do
		local p = safe(function()
			local boxed = extension.exit_position_boxed and extension:exit_position_boxed()
			local pos = boxed and boxed:unbox()

			return pos and { x = pos.x, y = pos.y, z = pos.z } or nil
		end)

		if p and math.abs(p.z - bar.z) < 2.5 then
			local dx, dy = p.x - bar.x, p.y - bar.y

			if dx * dx + dy * dy <= limit then
				return true
			end
		end
	end

	return false
end

-- Mission events on the route get a callout and rings; everything else
-- changes quietly. Blockers are always the mission's doing; a door opening
-- or sealing is, when no player could ever have worked it.
function Gate.announce(entry, event)
	if entry.kind == "blocker" then
		return true
	end

	if entry.route == false then
		return false
	end

	if event == "locked" or event == "unlocked" then
		return true
	end

	return not entry.player_door
end

local function clear_gate_tracking()
	_gate_history = { door = {}, blocker = {} }
	_state.gates = {}
end

local function collect_live_gates()
	local out = _state.gates
	local count = 0
	local seen = { door = {}, blocker = {} }
	local now = _mission_time
	local map = _state.map or false
	local placed = 0

	local function record(kind, unit, blocked, locked, interactable)
		if unit == nil then
			return
		end

		seen[kind][unit] = true

		local history = _gate_history[kind]
		local entry = history[unit]

		if not entry then
			entry = { unit = unit, kind = kind, blocked = blocked, locked = locked }
			history[unit] = entry
		end

		-- Placed once. A bar fitted to the plan is final; one the plan hid,
		-- or one placed with no plan yet, is tried again when the plan
		-- changes (expeditions grow theirs as the squad explores).
		if entry.geo_map ~= map and not entry.fitted then
			if placed >= Gate.PLACE_PER_TICK then
				return -- the rest fit on the next scans
			end

			placed = placed + 1

			local f = Gate.footprint(unit)

			if not f then
				return -- streamed out; try again next tick
			end

			local bar = Gate.place(map or nil, f)

			entry.geo_map, entry.hidden, entry.route, entry.route_at = map, bar == nil, nil, nil

			if bar then
				entry.x, entry.y, entry.z = bar.x, bar.y, bar.z
				entry.dx, entry.dy, entry.half = bar.dx, bar.dy, bar.half
				entry.level, entry.fitted = bar.level, bar.fitted
			end
		end

		-- A door a player can open stays a player's door even after the game
		-- switches its prompt off for good once it is open.
		if blocked and interactable then
			entry.player_door = true
		end

		if not entry.hidden and entry.route == nil and now - (entry.route_at or -100) > 2 then
			entry.route, entry.route_at = Gate.on_route(entry), now

			if kind == "door" and entry.route == false and not entry.player_door and Gate.near_spawner(entry) then
				entry.hidden = true
			end
		end

		if entry.hidden then
			entry.blocked, entry.locked, entry.last_seen = blocked, locked, now

			return
		end

		if entry.blocked ~= blocked then
			entry.event = blocked and (locked and "locked" or "sealed") or "opened"
			entry.changed_at = now
			entry.quiet = not Gate.announce(entry, entry.event)
		elseif blocked and entry.locked ~= locked then
			entry.event = locked and "locked" or "unlocked"
			entry.changed_at = now
			entry.quiet = not Gate.announce(entry, entry.event)
		end

		entry.blocked, entry.locked, entry.last_seen = blocked, locked, now

		local ttl = entry.quiet and Gate.QUIET_TTL or GATE_EVENT_TTL
		local event_live = entry.changed_at and now - entry.changed_at <= ttl

		if blocked or event_live then
			count = count + 1
			out[count] = entry
		end
	end

	if get_setting("show_live_gates", true) ~= false then
		local extension_manager = Managers.state and Managers.state.extension
		local door_system = extension_manager and safe(function()
			return extension_manager:system("door_system")
		end)
		local doors = door_system and door_system._unit_to_extension_map

		if type(doors) == "table" then
			for unit, extension in pairs(doors) do
				safe(function()
					local door_state = extension._current_state

					if door_state ~= nil and door_state ~= "none" then
						local blocked = door_state == "closed"
						local interactee = extension._interactee_extension
						local interactable = interactee ~= nil and safe(function()
							return interactee:active()
						end) == true
						local locked = blocked and (not interactable or extension._open_type == "close_only")

						record("door", unit, blocked, locked, interactable)
					end
				end)
			end
		end

		local component_system = extension_manager and safe(function()
			return extension_manager:system("component_system")
		end)
		local blocker_units = component_system and safe(function()
			return component_system:get_units_from_component_name("MissionPathBlocker")
		end)

		if type(blocker_units) == "table" then
			for i = 1, #blocker_units do
				local unit = blocker_units[i]
				local components = safe(function()
					return component_system:get_components(unit, "MissionPathBlocker")
				end)

				if type(components) == "table" then
					for j = 1, #components do
						local component = components[j]
						local blocked = component and component._enabled == true

						record("blocker", unit, blocked, blocked, false)
					end
				end
			end
		end
	end

	for i = count + 1, #out do
		out[i] = nil
	end

	-- Units can be streamed out between sections. Forget unseen records rather
	-- than turning disappearance into a fake "route opened" notification.
	for kind, history in pairs(_gate_history) do
		for unit, entry in pairs(history) do
			if not seen[kind][unit] and now - (entry.last_seen or now) > 2 then
				history[unit] = nil
			end
		end
	end
end

-- One pass over level units, bucketing everything the radar can mark:
-- medicae stations (+charges), ammo/grenade caches, grimoire/scripture
-- pickups, and (opt-in, they are numerous) small pickups.
local function medicae_charges(unit)
	return safe(function()
		local ext = ScriptUnit.has_extension(unit, "health_station_system")
			and ScriptUnit.extension(unit, "health_station_system")

		return ext and ext.charge_amount and ext:charge_amount() or nil
	end)
end

-- ---------------------------------------------------------------------------
-- Level pickup/station scan.
--
-- World.units("level_world") returns every unit in the level - thousands on a
-- big mission - and this used to classify all of them inside a single frame,
-- every 5 seconds, allocating a closure and a pcall per unit. That was a
-- measured ~39 ms hitch on a metronome. It now runs as a budgeted job spread
-- across frames, writing into staging lists that are published atomically when
-- the sweep completes, so the visible marker set never flickers mid-scan.
--
-- Everything lives on one table because this chunk is close to LuaJIT's
-- 200-local ceiling; a dozen file-locals here will not compile.
-- ---------------------------------------------------------------------------
local Scan = {
	job = nil,
	recycle = nil,
	budget = 250, -- level units classified per frame
	buckets = {
		"medicae", "supplies", "books", "ammo", "grenades",
		"ammo_crates", "med_crates", "stimms", "materials", "idols",
	},
}

-- Heretic idols are Destructible props whose collectible data the
-- destructible extension keeps; still standing while the current
-- destruction stage is above zero.
function Scan.idol_standing(ext)
	if type(ext) ~= "table" or rawget(ext, "_collectible_data") == nil then
		return false
	end

	local info = rawget(ext, "_destruction_info")
	local stage = type(info) == "table" and info.current_stage_index

	return stage == nil or stage > 0
end

function Scan.read_destructibles()
	local extension_manager = Managers.state and Managers.state.extension
	local system = extension_manager and extension_manager:system("destructible_system")

	return system and system._unit_to_extension_map or nil
end

function Scan.idol_position(unit, ext)
	local box = rawget(ext, "_broadphase_position")
	local pos = box and box.unbox and safe(function()
		return box:unbox()
	end)

	return copy_position(pos) or copy_position(unit_position(unit))
end

-- Returns bucket name + detected kind, or nil. Called under ONE pcall per unit
-- instead of building a closure for each.
function Scan.classify(unit, interactee_ext, pickup_type_hint, interaction_type_hint, want)
	if not Unit.alive(unit) then
		return nil
	end

	if ScriptUnit.has_extension(unit, "health_station_system") then
		return want.medicae and "medicae" or nil
	end

	local pickup_type = unit_get_data(unit, "pickup_type") or pickup_type_hint
	local pickup_kind = classify_pickup_type(pickup_type)

	if pickup_kind == "book" then
		return want.books and "books" or nil, pickup_kind
	elseif pickup_kind == "ammo" then
		return want.ammo and "ammo" or nil, pickup_kind
	elseif pickup_kind == "grenade" then
		return want.grenades and "grenades" or nil, pickup_kind
	elseif pickup_kind == "ammo_crate" then
		return want.ammo_crates and "ammo_crates" or nil, pickup_kind
	elseif pickup_kind == "med_crate" then
		return want.med_crates and "med_crates" or nil, pickup_kind
	elseif pickup_kind and pickup_kind:find("stimm_", 1, true) == 1 then
		return want.stimms and "stimms" or nil, pickup_kind
	elseif pickup_kind or type(pickup_type) == "string" then
		return want.materials and "materials" or nil, pickup_kind
	end

	local interaction_type = extension_interaction_type(interactee_ext)
		or unit_interaction_type(unit) or interaction_type_hint

	if interaction_type == "health_station" then
		return want.medicae and "medicae" or nil, pickup_kind
	elseif interaction_type == "side_mission" then
		return want.books and "books" or nil, "book"
	elseif interaction_type == "chest" then
		return want.supplies and "supplies" or nil, pickup_kind
	elseif interaction_type == "ammunition" then
		return want.ammo and "ammo" or nil, "ammo"
	elseif interaction_type == "grenade" then
		return want.grenades and "grenades" or nil, "grenade"
	elseif interaction_type == "pickup" or interaction_type == "forge_material" then
		return want.materials and "materials" or nil, pickup_kind
	end

	if unit_get_data(unit, "smart_tag_target_type") == "pickup" then
		return want.materials and "materials" or nil, pickup_kind
	end

	return nil
end

function Scan.visit(job, unit, interactee_ext, pickup_type_hint, interaction_type_hint)
	if not unit or job.seen[unit] then
		return
	end

	local ok, bucket, detected_kind =
		pcall(Scan.classify, unit, interactee_ext, pickup_type_hint, interaction_type_hint, job.want)

	if not ok or not bucket then
		return
	end

	job.seen[unit] = true

	local pos = unit_position(unit)

	if not pos then
		return
	end

	local list = job.staged[bucket]
	local count = job.counts[bucket] + 1
	job.counts[bucket] = count

	local entry = list[count] or {}
	entry.x, entry.y, entry.z = pos.x, pos.y, pos.z
	entry.unit = unit
	entry.kind = detected_kind
	entry.charges = bucket == "medicae" and medicae_charges(unit) or nil
	Sight.prime(entry)
	list[count] = entry
end

function Scan.read_level_units()
	local world = Managers.world:world("level_world")

	return world and World.units(world) or nil
end

function Scan.read_interactees()
	local extension_manager = Managers.state and Managers.state.extension
	local system = extension_manager and extension_manager:system("interactee_system")

	return system and system._unit_to_extension_map or nil
end

function Scan.read_marker_groups()
	local hud = Managers.ui and Managers.ui:get_hud()
	local world_markers = hud and hud:element("HudElementWorldMarkers")

	return world_markers and world_markers._markers_by_type or nil
end

function Scan.begin()
	local staged, counts = {}, {}
	local names = Scan.buckets

	for i = 1, #names do
		local name = names[i]
		-- Last scan's published list becomes this scan's staging array, so the
		-- pooled entry tables are reused instead of reallocated.
		staged[name] = Scan.recycle and Scan.recycle[name] or {}
		counts[name] = 0
	end

	local ok, units = pcall(Scan.read_level_units)

	Scan.recycle = nil
	Scan.job = {
		want = {
			medicae = mod:get("show_medicae") ~= false,
			supplies = mod:get("show_supplies") ~= false,
			books = mod:get("show_books") ~= false,
			ammo = mod:get("show_ammo_pickups") ~= false,
			grenades = mod:get("show_grenades") ~= false,
			ammo_crates = mod:get("show_ammo_crates") ~= false,
			med_crates = mod:get("show_med_crates") ~= false,
			stimms = mod:get("show_stimms") ~= false,
			materials = mod:get("show_materials") == true,
			idols = _settings_cache.show_idols ~= false,
		},
		units = ok and units or nil,
		i = 0,
		seen = {},
		staged = staged,
		counts = counts,
	}
end

-- Publishes the staged lists and returns how many markers were found.
function Scan.finish(job)
	-- Spawned pickups are owned by InteracteeSystem and are not guaranteed to
	-- appear in World.units("level_world") on clients. Its live registry is the
	-- same client-side source used by the game's interaction HUD. Both this and
	-- the marker sweep below are small, so they run in the closing frame.
	local ok, interactees = pcall(Scan.read_interactees)

	if ok and type(interactees) == "table" then
		for unit, ext in pairs(interactees) do
			Scan.visit(job, unit, ext)
		end
	end

	-- Networked/deployable pickups can be represented by a HUD interaction
	-- marker before either collection above exposes them. Fold those units in
	-- as a final client-safe fallback.
	local marker_ok, marker_groups = pcall(Scan.read_marker_groups)

	if marker_ok and type(marker_groups) == "table" then
		for _, markers in pairs(marker_groups) do
			if type(markers) == "table" then
				for i = 1, #markers do
					local marker = markers[i]
					local data = marker and marker.data
					local pickup_type_hint = data and (data.type or data.pickup_type)
					local interaction_type_hint = data and data._active_interaction_type

					Scan.visit(job, marker and marker.unit, nil, pickup_type_hint, interaction_type_hint)
				end
			end
		end
	end

	if job.want.idols then
		local idols_ok, destructibles = pcall(Scan.read_destructibles)

		if idols_ok and type(destructibles) == "table" then
			local list = job.staged.idols

			for unit, ext in pairs(destructibles) do
				if not job.seen[unit] and Scan.idol_standing(ext) then
					local pos = Scan.idol_position(unit, ext)

					if pos then
						job.seen[unit] = true

						local count = job.counts.idols + 1
						local entry = list[count] or {}

						job.counts.idols = count
						entry.x, entry.y, entry.z = pos.x, pos.y, pos.z
						entry.unit = unit
						entry.ext = ext
						entry.kind = "idol"
						Sight.prime(entry)
						list[count] = entry
					end
				end
			end
		end
	end

	local recycle, total = {}, 0
	local names = Scan.buckets

	for i = 1, #names do
		local name = names[i]
		local list = job.staged[name]
		local count = job.counts[name]

		for n = count + 1, #list do
			list[n] = nil
		end

		-- Swap in the freshly built list and keep the outgoing one for reuse.
		recycle[name] = _state[name]
		_state[name] = list
		total = total + count
	end

	Scan.recycle = recycle
	Scan.job = nil

	return total
end

-- Runs one frame's slice of the sweep. Returns the marker total when a sweep
-- completes, or nil while more slices remain. `full` forces a single-frame
-- sweep, which mission start and the offline harness both want.
function Scan.step(full)
	if not Scan.job then
		Scan.begin()
	end

	local job = Scan.job

	if not job then
		return 0
	end

	local units = job.units

	if units then
		local n = #units
		local budget = full and n or Scan.budget
		local stop = math.min(n, job.i + budget)

		for i = job.i + 1, stop do
			Scan.visit(job, units[i])
		end

		job.i = stop

		if job.i < n then
			return nil
		end
	end

	return Scan.finish(job)
end

-- Cheap between-scans tick: refresh medicae charges and drop entries whose
-- unit is gone (picked-up books/pickups vanish within ~2s, not ~30s).
local function refresh_level_units()
	local m = _state.medicae

	for i = 1, #m do
		m[i].charges = m[i].unit and medicae_charges(m[i].unit) or m[i].charges
	end

	for _, list in ipairs({ _state.supplies, _state.books, _state.ammo, _state.grenades,
		_state.ammo_crates, _state.med_crates, _state.stimms, _state.materials, _state.idols }) do
		local kept = 0

		for i = 1, #list do
			local entry = list[i]
			local alive = entry.unit and safe(function()
				return Unit.alive(entry.unit)
			end)

			-- A smashed idol keeps its unit around for the debris; drop it now.
			if alive and entry.ext and not Scan.idol_standing(entry.ext) then
				alive = false
			end

			if alive then
				kept = kept + 1
				list[kept] = entry
			end
		end

		for i = kept + 1, #list do
			list[i] = nil
		end
	end
end

-- ---------------------------------------------------------------------------
-- Enemy collection. Three independent sources, tried in order every scan:
--   1. the replicated Side roster (every enemy on host and clients),
--   2. the enemy broadphase around the view position,
--   3. the global alive-health registry (slow path, at most once a second).
-- A source that errors or finds nothing in range hands over to the next, so
-- no single engine change can blank the map on its own.
-- Categories come from breed tags: monster (captains, daemonhosts, bosses),
-- special (disablers, snipers, bombers...), elite, horde (everything else).
-- ---------------------------------------------------------------------------
local ENEMY_TYPE_ALIASES = Shared.ENEMY_TYPE_ALIASES

-- Memoized (false = "sanitizes to nothing"): runs per enemy per tick, and the
-- breed-name set is small and fixed; the lower/gsub chain allocates 4 strings
-- per call, which adds up exactly during hordes.
local _enemy_type_by_name = {}

local function sanitize_enemy_type(name)
	if type(name) ~= "string" or name == "" then
		return nil
	end

	local cached = _enemy_type_by_name[name]

	if cached ~= nil then
		return cached or nil
	end

	local key = name:lower():gsub("[^%w_]+", "_"):gsub("^_+", ""):gsub("_+$", "")
	local result = key ~= "" and (ENEMY_TYPE_ALIASES[key] or key) or false

	_enemy_type_by_name[name] = result

	return result or nil
end

local function enemy_type_from_breed(breed)
	if type(breed) ~= "table" then
		return nil
	end

	return sanitize_enemy_type(breed.name)
		or sanitize_enemy_type(breed.breed_name)
		or sanitize_enemy_type(breed.breed_type)
		or sanitize_enemy_type(breed.id)
end

local function classify_tags(tags, enemy_type)
	local override = enemy_type and Shared.CATEGORY_OVERRIDES[enemy_type]

	if override then
		return override
	end

	if not tags then
		return "horde"
	end

	if tags.monster or tags.captain or tags.cultist_captain or tags.witch or tags.lord then
		return "monster"
	elseif tags.special or tags.disabler or tags.sniper or tags.bomber or tags.scrambler then
		return "special"
	elseif tags.elite then
		return "elite"
	end

	return "horde"
end

local _enemy_counts = { horde = 0, elite = 0, special = 0, monster = 0 }
-- flat alive-enemy snapshot handed to the report capture each scan
local _report_units = {}
local _report_pos = {}
local EnemyScan = {
	status = "idle",
	source = "none",
	candidates = 0,
	accepted = 0,
	errors = 0,
	results = {},
	sweep_at = -math.huge,
	wanted = { horde = true, elite = true, special = true, monster = true },
	side_system = nil,
}

function EnemyScan.fail(err)
	EnemyScan.errors = EnemyScan.errors + 1
	EnemyScan.last_error = tostring(err)
end

-- The hero side, even with no living unit to look it up from (dead,
-- spectating, between respawns).
function EnemyScan.hero_side(side_system, unit)
	local by_unit = side_system.side_by_unit
	local side = unit and by_unit and by_unit[unit]

	if side then
		return side
	end

	-- Any living player's side (the spectated unit may not be registered yet).
	local players = by_unit and safe(function()
		return Managers.player:players()
	end)

	if type(players) == "table" then
		for _, player in pairs(players) do
			local player_unit = player and player.player_unit

			if player_unit and by_unit[player_unit] then
				return by_unit[player_unit]
			end
		end
	end

	local name = side_system.get_default_player_side_name and side_system:get_default_player_side_name()

	return name and side_system.get_side_from_name and side_system:get_side_from_name(name) or nil
end

function EnemyScan.from_roster(side)
	if type(side.relation_units) ~= "function" then
		return nil
	end

	-- Includes dormant enemies; a game-owned array, so read it, never write.
	local units = side:relation_units("enemy")

	if type(units) == "table" then
		return units, #units
	end

	return nil
end

function EnemyScan.from_broadphase(side, from)
	local extension_manager = Managers.state.extension
	local broadphase_system = extension_manager:system("broadphase_system")
	local broadphase = broadphase_system and broadphase_system.broadphase

	if not broadphase or type(side.relation_side_names) ~= "function" then
		return nil
	end

	local results = EnemyScan.results

	for i = #results, 1, -1 do
		results[i] = nil
	end

	-- Prefer the engine API: some native handles do not expose .query.
	local api = rawget(_G, "Broadphase")
	local query = api and api.query or broadphase.query
	local count = query(broadphase, Vector3(from.x, from.y, from.z), sight_range(), results,
		side:relation_side_names("enemy"))

	if type(count) ~= "number" then
		count = #results
	end

	return results, count
end

function EnemyScan.from_alive_registry()
	local alive = rawget(_G, "HEALTH_ALIVE")

	if type(alive) ~= "table" then
		return nil
	end

	local results = EnemyScan.results
	local n = 0

	for i = #results, 1, -1 do
		results[i] = nil
	end

	for unit in pairs(alive) do
		n = n + 1
		results[n] = unit
	end

	return results, n
end

-- The registry holds players and props too; keep only enemies of the view.
function EnemyScan.is_enemy(unit)
	local side_system = EnemyScan.side_system
	local view_unit = _state.view.unit

	if side_system and view_unit and side_system.is_enemy then
		return side_system:is_enemy(view_unit, unit) == true
	end

	return true
end

EnemyScan.SOURCES = {
	{ name = "side roster", read = EnemyScan.from_roster },
	{ name = "broadphase", read = EnemyScan.from_broadphase },
	{ name = "alive registry", read = EnemyScan.from_alive_registry, check = EnemyScan.is_enemy, interval = 1 },
}

function EnemyScan.read_unit(unit, from, range_sq, markers, check)
	if not unit or not Unit.alive(unit) then
		return
	end

	local alive_lookup = rawget(_G, "HEALTH_ALIVE")

	if not (alive_lookup and alive_lookup[unit]) then
		-- Unit.alive alone also accepts corpses. Use the replicated health
		-- extension if the global lookup is absent or has not registered a unit.
		local health = ScriptUnit.has_extension(unit, "health_system")

		if not health or not health.is_alive or not health:is_alive() then
			return
		end
	end

	local pos = Unit.world_position(unit, 1)
	local px, py, pz = pos.x, pos.y, pos.z
	local dx, dy, dz = px - from.x, py - from.y, pz - from.z

	if dx * dx + dy * dy + dz * dz > range_sq then
		return
	end

	local unit_data = ScriptUnit.has_extension(unit, "unit_data_system")
	local breed = unit_data and unit_data.breed and unit_data:breed()
	local tags = type(breed) == "table" and breed.tags

	if not tags or not tags.minion or tags.companion then
		return
	end

	if check and not check(unit) then
		return
	end

	if markers then
		local enemy_type = enemy_type_from_breed(breed)
		local category = classify_tags(tags, enemy_type)

		if EnemyScan.wanted[category] then
			local list = _state.enemies[category]
			local count = _enemy_counts[category] + 1
			local entry = list[count] or {}

			entry.x, entry.y, entry.z = px, py, pz
			entry.unit, entry.enemy_type, entry.category = unit, enemy_type, category

			-- Sight is per unit, so a reused slot shows this enemy's own fade
			-- until the sight refresh that follows every scan.
			local mode = _settings_cache.visibility_mode

			if mode == "all" or (mode == "sensor" and (category == "special" or category == "monster")) then
				entry.sight_alpha = 1
			else
				entry.sight_alpha = Sight.fade(Sight.seen[unit], _mission_time, _settings_cache.sight_memory or 0, false)
			end

			entry.visible_by_sight = entry.sight_alpha > 0
			entry.first_seen = Sight.first[unit]
			list[count], _enemy_counts[category] = entry, count
		end
	end

	local n = EnemyScan.accepted + 1
	local rp = _report_pos[n] or {}

	rp.x, rp.y, rp.z = px, py, pz
	_report_units[n], _report_pos[n] = unit, rp
	EnemyScan.accepted = n
end

-- Returns true when the scan is trustworthy enough to feed the Debrief.
function EnemyScan.run(markers)
	local view = _state.view

	if not view.x then
		EnemyScan.status = "waiting for player"

		return false
	end

	local extension_manager = Managers.state and Managers.state.extension
	local side_system = extension_manager and extension_manager:system("side_system")
	local side = side_system and EnemyScan.hero_side(side_system, view.unit)

	EnemyScan.side_system = side_system

	if not side then
		EnemyScan.status = "waiting for side"

		return false
	end

	local range = sight_range()
	local range_sq = range * range
	local sources = EnemyScan.SOURCES
	local any_source = false

	for s = 1, #sources do
		local source = sources[s]
		local due = not source.interval or _mission_time - EnemyScan.sweep_at >= source.interval

		if due then
			local ok, units, n = pcall(source.read, side, view)

			if source.interval then
				EnemyScan.sweep_at = _mission_time
			end

			if not ok then
				EnemyScan.fail(units)
			elseif units then
				any_source = true
				EnemyScan.source = source.name
				EnemyScan.candidates = n or 0

				local unit_errors = 0

				for i = 1, n or 0 do
					local read_ok, err = pcall(EnemyScan.read_unit, units[i], view, range_sq, markers, source.check)

					if not read_ok then
						unit_errors = unit_errors + 1
						EnemyScan.fail(err)
					end
				end

				if EnemyScan.accepted > 0 then
					EnemyScan.status = unit_errors == 0 and "ok" or "partial (unit errors)"

					return unit_errors == 0
				end
			end
		end
	end

	if not any_source then
		EnemyScan.status = "no enemy source"

		return false
	end

	EnemyScan.status = "ok (none in range)"

	return true
end

-- Allied companions (Arbites cyber-mastiffs and the like) ride on the hero
-- side; collected beside the enemy scan and coloured by owner when known.
function EnemyScan.collect_companions()
	local out = _state.companions
	local count = 0

	if _settings_cache.show_companions then
		local side_system = EnemyScan.side_system
		local side = side_system and EnemyScan.hero_side(side_system, _state.view.unit)
		local units = side and (rawget(side, "_units") or (side.relation_units and side:relation_units("ally")))
		local spawn = Managers.state and Managers.state.player_unit_spawn

		if type(units) == "table" then
			for i = 1, #units do
				local unit = units[i]
				local ok, breed = pcall(function()
					local unit_data = Unit.alive(unit) and ScriptUnit.has_extension(unit, "unit_data_system")

					return unit_data and unit_data:breed()
				end)
				local tags = ok and type(breed) == "table" and breed.tags

				if tags and tags.companion then
					local pos = copy_position(unit_position(unit))

					if pos then
						count = count + 1

						local entry = out[count] or {}

						entry.x, entry.y, entry.z = pos.x, pos.y, pos.z
						entry.unit = unit
						entry.fx, entry.fy = unit_forward_xy(unit)
						entry.owner = spawn and safe(function()
							return spawn:owner(unit)
						end) or nil
						out[count] = entry
					end
				end
			end
		end
	end

	for i = count + 1, #out do
		out[i] = nil
	end
end

-- Hazard rings. A daemonhost that has not woken yet shows the radius inside
-- which it starts to stir: the game's own anger distances when they can be
-- read, else the Hazards option.
EnemyScan.hazard = { probed = false, radius = nil }

function EnemyScan.wake_radius()
	local hazard = EnemyScan.hazard

	if not hazard.probed then
		hazard.probed = true
		hazard.radius = safe(function()
			local settings = require("scripts/settings/monster/chaos_daemonhost_settings")
			local distances = type(settings) == "table" and settings.anger_distances
			local best = 0

			local function walk(t, depth)
				for _, v in pairs(t) do
					if type(v) == "number" then
						if v > best and v <= 40 then
							best = v
						end
					elseif type(v) == "table" and depth < 4 then
						walk(v, depth + 1)
					end
				end
			end

			if type(distances) == "table" then
				walk(type(distances.passive) == "table" and distances.passive or distances, 0)
			end

			return best > 0 and best or nil
		end)
	end

	return hazard.radius or tonumber(_settings_cache.hazard_radius) or 10
end

-- True until the daemonhost's own perception says it has aggroed. With no
-- readable blackboard the warning stays up: a ring around an awake
-- daemonhost costs nothing, a missing ring around a sleeping one costs a run.
function EnemyScan.dormant(unit)
	local boards = rawget(_G, "BLACKBOARDS")
	local board = type(boards) == "table" and boards[unit]
	local perception = type(board) == "table" and board.perception

	if type(perception) == "table" and perception.aggro_state ~= nil then
		return perception.aggro_state ~= "aggroed"
	end

	return true
end

function EnemyScan.collect_hazards()
	local out = _state.hazards
	local count = 0

	if _settings_cache.show_hazards then
		local monsters = _state.enemies.monster

		for i = 1, #monsters do
			local entry = monsters[i]

			if entry.enemy_type == "chaos_daemonhost" and entry.unit then
				local ok, dormant = pcall(EnemyScan.dormant, entry.unit)

				if not ok or dormant then
					count = count + 1

					local hazard = out[count] or {}

					hazard.x, hazard.y, hazard.z, hazard.unit = entry.x, entry.y, entry.z, entry.unit
					hazard.radius = EnemyScan.wake_radius()
					hazard.entry = entry
					out[count] = hazard
				end
			end
		end
	end

	for i = #out, count + 1, -1 do
		out[i] = nil
	end
end

-- ---------------------------------------------------------------------------
-- Respawns. A dead teammate comes back hogtied at a respawn beacon: the first
-- beacon more than 25 m along the main path past the furthest-forward living
-- player at the moment the timer ends (the last beacon when none is ahead),
-- or, on open-path missions, the beacon nearest the living players' centre.
-- Guards spawn around them when that beacon is 40 m or more past the
-- furthest point the team has reached. This mirrors RespawnBeaconSystem on
-- every peer so the map can show where they will land and how long until
-- then. Level scripts can force a beacon during some events; that override
-- only exists on the host.
-- ---------------------------------------------------------------------------
local Respawn = {
	AHEAD = 25,     -- BEACON_AHEAD_DISTANCE
	GUARD_AT = 40,  -- RespawnBeaconGuardSettings.travel_distance_threshold (every difficulty)
	TICK = 0.25,
	RESCAN = 20,
	beacons = nil,
	linear = false,
	furthest = 0,
	scanned_at = -math.huge,
	timer = 0,
	dt = 0,
	queries = nil,
	queries_failed = false,
}

function Respawn.reset()
	Respawn.beacons, Respawn.linear, Respawn.furthest = nil, false, 0
	Respawn.scanned_at, Respawn.timer = -math.huge, 0

	local out = _state.respawn

	out.beacon, out.beacons, out.count, out.linear = nil, nil, 0, false
	out.back, out.back_beacon, out.forward, out.lead_name, out.lead_is_local = nil, nil, nil, nil, false

	for i = #out.waiting, 1, -1 do
		out.waiting[i] = nil
	end
end

-- The game's own main-path query module, once.
function Respawn.module()
	if Respawn.queries == nil and not Respawn.queries_failed then
		local ok, module = pcall(require, "scripts/utilities/main_path_queries")

		if ok and type(module) == "table" and module.closest_position then
			Respawn.queries = module
		else
			Respawn.queries_failed = true
		end
	end

	return Respawn.queries
end

-- Metres along the main path for a world position, or nil.
function Respawn.travel_distance(x, y, z)
	local queries = Respawn.module()

	if not queries then
		return nil
	end

	local ok, _, distance = pcall(queries.closest_position, Vector3(x, y, z))

	if ok and type(distance) == "number" then
		return distance
	end

	return nil
end

-- Every respawn beacon in the mission, sorted along the main path.
function Respawn.scan()
	local extension_manager = Managers.state and Managers.state.extension
	local system = extension_manager and extension_manager.system and extension_manager:system("respawn_beacon_system")
	local map = type(system) == "table" and rawget(system, "_unit_to_extension_map")

	if type(map) ~= "table" then
		return false
	end

	local main_path = Managers.state and Managers.state.main_path
	local linear = false

	if main_path and main_path.path_type then
		local ok, kind = pcall(main_path.path_type, main_path)

		linear = ok and kind == "linear"
	end

	local list = {}

	for unit, extension in pairs(map) do
		if unit_alive(unit) then
			local pos = copy_position(unit_position(unit))

			if pos then
				local safe_zone = false

				if type(extension) == "table" and extension.safe_zone then
					local ok, flag = pcall(extension.safe_zone, extension)

					safe_zone = ok and flag == true
				end

				list[#list + 1] = {
					unit = unit,
					x = pos.x,
					y = pos.y,
					z = pos.z,
					safe_zone = safe_zone,
					distance = linear and Respawn.travel_distance(pos.x, pos.y, pos.z) or nil,
				}
			end
		end
	end

	if #list == 0 then
		return false
	end

	table.sort(list, function(a, b)
		return (a.distance or math.huge) < (b.distance or math.huge)
	end)

	Respawn.beacons, Respawn.linear = list, linear

	return true
end

-- Teammates (and you) without a living unit, with the seconds until the
-- game lets them back in when it has told us.
function Respawn.collect_waiting(out)
	local n = 0
	local player_manager = Managers.player
	local players = player_manager and player_manager.players and safe(function()
		return player_manager:players()
	end)

	if type(players) ~= "table" then
		return 0
	end

	local local_player = safe(function()
		return player_manager:local_player(1)
	end)
	local game_mode = Managers.state and Managers.state.game_mode
	local now = safe(function()
		return Managers.time:time("gameplay")
	end)

	for _, player in pairs(players) do
		local unit = player and player.player_unit

		if player and not (unit and unit_alive(unit)) then
			local ready_at

			if game_mode and game_mode.player_time_until_spawn then
				local ok, value = pcall(game_mode.player_time_until_spawn, game_mode, player)

				ready_at = ok and tonumber(value) or nil
			end

			n = n + 1

			local entry = out[n] or {}

			entry.player = player
			entry.is_local = player == local_player
			entry.name = safe(function()
				return player:name()
			end) or "?"
			entry.seconds = (ready_at and now) and math.max(0, math.ceil(ready_at - now)) or nil
			out[n] = entry
		end
	end

	for i = #out, n + 1, -1 do
		out[i] = nil
	end

	return n
end

-- The beacon the next respawn lands on, by the game's own rule.
function Respawn.predict()
	local beacons = Respawn.beacons

	if not beacons then
		return nil
	end

	local players = safe(function()
		return Managers.player:players()
	end)

	if type(players) ~= "table" then
		return nil
	end

	if Respawn.linear then
		local lead, lead_player

		for _, player in pairs(players) do
			local unit = player and player.player_unit

			if unit and unit_alive(unit) then
				local pos = copy_position(unit_position(unit))
				local distance = pos and Respawn.travel_distance(pos.x, pos.y, pos.z)

				if distance and (not lead or distance > lead) then
					lead, lead_player = distance, player
				end
			end
		end

		if not lead then
			return nil
		end

		if lead > Respawn.furthest then
			Respawn.furthest = lead
		end

		local min_distance = lead + Respawn.AHEAD
		local pick, pick_index

		-- Normal beacons first (safe-zone beacons are for scripted events),
		-- the first one ahead, else the last one in the mission.
		for pass = 1, 2 do
			for i = 1, #beacons do
				local beacon = beacons[i]

				if (pass == 2 or not beacon.safe_zone) and beacon.distance and beacon.distance > min_distance then
					pick, pick_index = beacon, i

					break
				end
			end

			if not pick then
				for i = #beacons, 1, -1 do
					if pass == 2 or not beacons[i].safe_zone then
						pick, pick_index = beacons[i], i

						break
					end
				end
			end

			if pick then
				break
			end
		end

		if not pick then
			return nil
		end

		local guarded = pick.distance ~= nil and pick.distance - Respawn.furthest >= Respawn.GUARD_AT

		-- How far the lead would have to fall back for the previous normal
		-- beacon to be chosen instead (one metre of margin), and how much
		-- further forward they can go before the pick jumps to the next one.
		local back, back_beacon, forward

		for i = pick_index - 1, 1, -1 do
			local beacon = beacons[i]

			if not beacon.safe_zone and beacon.distance then
				back = math.max(1, math.ceil(lead - (beacon.distance - Respawn.AHEAD) + 1))
				back_beacon = beacon

				break
			end
		end

		for i = pick_index + 1, #beacons do
			local beacon = beacons[i]

			if not beacon.safe_zone and beacon.distance then
				forward = math.max(0, math.floor(beacon.distance - Respawn.AHEAD - lead))

				break
			end
		end

		return pick, guarded, lead_player, back, back_beacon, forward
	end

	-- Open paths: nearest beacon to the living players' centre.
	local sx, sy, sz, count = 0, 0, 0, 0

	for _, player in pairs(players) do
		local unit = player and player.player_unit

		if unit and unit_alive(unit) then
			local pos = copy_position(unit_position(unit))

			if pos then
				sx, sy, sz, count = sx + pos.x, sy + pos.y, sz + pos.z, count + 1
			end
		end
	end

	if count == 0 then
		return nil
	end

	sx, sy, sz = sx / count, sy / count, sz / count

	local pick, pick_d2, backup, backup_d2

	for i = 1, #beacons do
		local beacon = beacons[i]
		local dx, dy, dz = beacon.x - sx, beacon.y - sy, beacon.z - sz
		local d2 = dx * dx + dy * dy + dz * dz

		if not beacon.safe_zone then
			if not pick_d2 or d2 < pick_d2 then
				pick, pick_d2 = beacon, d2
			end
		elseif not backup_d2 or d2 < backup_d2 then
			backup, backup_d2 = beacon, d2
		end
	end

	return pick or backup, false
end

function Respawn.tick()
	local cache = _settings_cache
	local out = _state.respawn

	if not cache.show_respawn and not cache.show_all_beacons then
		if out.count > 0 or out.beacon or out.beacons then
			Respawn.reset()
		end

		return
	end

	Respawn.timer = Respawn.timer - Respawn.dt

	if Respawn.timer > 0 then
		return
	end

	Respawn.timer = Respawn.TICK

	local now = _mission_time

	if not Respawn.beacons or now - Respawn.scanned_at > Respawn.RESCAN then
		if Respawn.scan() then
			Respawn.scanned_at = now
		else
			-- Beacons register as the level finishes loading: look again soon.
			Respawn.beacons = nil
			Respawn.scanned_at = now - Respawn.RESCAN + 2
		end
	end

	out.beacons, out.linear = Respawn.beacons, Respawn.linear
	out.count = cache.show_respawn and Respawn.collect_waiting(out.waiting) or 0

	if out.count > 0 and Respawn.beacons then
		local pick, guarded, lead_player, back, back_beacon, forward = Respawn.predict()

		if pick then
			local beacon = out.beacon or {}

			beacon.x, beacon.y, beacon.z, beacon.unit = pick.x, pick.y, pick.z, pick.unit
			beacon.distance, beacon.guarded = pick.distance, guarded == true
			out.beacon = beacon
			out.back, out.back_beacon, out.forward = back, back_beacon, forward
			out.lead_is_local = lead_player ~= nil and lead_player == safe(function()
				return Managers.player:local_player(1)
			end)
			out.lead_name = lead_player and safe(function()
				return lead_player:name()
			end) or nil
		else
			out.beacon, out.back, out.back_beacon, out.forward = nil, nil, nil, nil
		end
	else
		out.beacon, out.back, out.back_beacon, out.forward = nil, nil, nil, nil
	end
end

local function collect_enemies(markers)
	local counts = _enemy_counts
	local cache = _settings_cache
	local wanted = EnemyScan.wanted

	counts.horde, counts.elite, counts.special, counts.monster = 0, 0, 0, 0
	EnemyScan.status, EnemyScan.source = "scanning", "none"
	EnemyScan.candidates, EnemyScan.accepted = 0, 0
	wanted.horde, wanted.elite = cache.show_horde ~= false, cache.show_elites ~= false
	wanted.special, wanted.monster = cache.show_specials ~= false, cache.show_monsters ~= false
	markers = markers ~= false and (wanted.horde or wanted.elite or wanted.special or wanted.monster)

	local complete = false

	if markers or cache.record_reports then
		local ok, result = pcall(EnemyScan.run, markers)

		if not ok then
			EnemyScan.status = "query failed"
			EnemyScan.fail(result)
		else
			complete = result == true
		end
	else
		EnemyScan.status = "disabled"
	end

	for category, list in pairs(_state.enemies) do
		for i = #list, counts[category] + 1, -1 do
			list[i] = nil
		end
	end

	for i = #_report_units, EnemyScan.accepted + 1, -1 do
		_report_units[i], _report_pos[i] = nil, nil
	end

	if markers ~= false then
		pcall(EnemyScan.collect_companions)
		pcall(EnemyScan.collect_hazards)
	end

	-- A failed scan is not an empty battlefield; feeding it to Debriefs would
	-- turn every missing enemy into a false disappearance/kill-location event.
	if complete and mod.report_capture_enemies then
		safe(function()
			mod.report_capture_enemies(_report_units, _report_pos, EnemyScan.accepted)
		end)
	end
end

local function collect_report_enemies()
	collect_enemies(false)
end

-- ---------------------------------------------------------------------------
-- Attributed combat capture: AttackReportManager fires on every peer for every
-- hit (the scoreboard mods are built on it), so kills, damage dealt/taken and
-- boss fights can be credited to players on clients too. All handlers are
-- hook_safe + pcall'd: a bad report can never touch gameplay.
-- ---------------------------------------------------------------------------
local KILL_CLASS = { horde = 1, elite = 2, special = 3, monster = 4 }

-- Breeds that count as a boss encounter (mirrors the scoreboard's list, plus
-- the Prophet of Decay). Keys are sanitized types, so variants map in.
local BOSS_BREEDS = {
	chaos_beast_of_nurgle = true,
	chaos_daemonhost = true,
	chaos_spawn = true,
	chaos_plague_ogryn = true,
	chaos_ogryn_houndmaster = true,
	renegade_captain = true,
	cultist_captain = true,
	renegade_twin_captain = true,
	cultist_twin_captain = true,
	renegade_wizard = true,
}

-- Display names for "downed by <enemy>" and boss labels: the game's own
-- localized name, then the shared English fallback, then a prettified key.
local _enemy_label_cache = {}

local function enemy_label(breed)
	local key = enemy_type_from_breed(breed)

	if not key then
		return nil
	end

	local cached = _enemy_label_cache[key]

	if cached then
		return cached
	end

	local entry = Shared.ENEMY_TYPE_BY_KEY[key]
	local loc_key = (type(breed) == "table" and type(breed.display_name) == "string" and breed.display_name)
		or (entry and entry.loc)
	local label = loc_key and safe(function()
		local text = Localize(loc_key)

		if type(text) == "string" and text ~= "" and text ~= loc_key and not text:find("^<") then
			return text
		end

		return nil
	end) or (entry and entry.label)

	if not label then
		-- prettify: strip faction prefix, underscores to spaces, title case
		label = key:gsub("^chaos_", ""):gsub("^renegade_", ""):gsub("^cultist_", ""):gsub("_", " ")
		label = label:gsub("(%a)([%w]*)", function(a, b)
			return a:upper() .. b
		end)
	end

	_enemy_label_cache[key] = label

	return label
end

mod.strikemap_enemy_label = enemy_label

-- The same label for a tracked marker entry, from its sanitized type (the
-- map's name tags for newly detected specialists).
local _entry_breed = { name = nil }

mod.strikemap_entry_label = function(entry)
	local key = type(entry) == "table" and entry.enemy_type

	if type(key) ~= "string" then
		return nil
	end

	_entry_breed.name = key

	return enemy_label(_entry_breed)
end

local function unit_breed(unit)
	return safe(function()
		local ud = unit and ScriptUnit.has_extension(unit, "unit_data_system")

		return ud and ud.breed and ud:breed() or nil
	end)
end

local function on_attack_report(attacked_unit, attacking_unit, hit_world_position, damage, attack_result, hit_weakspot)
	-- Fires for every hit by every peer, so the disabled check has to come
	-- before the breed/crit/position work, not after it inside the receiver.
	if not _settings_cache.record_reports or not _settings_cache.combat_tracking then
		return
	end

	local victim_breed = unit_breed(attacked_unit)
	local tags = victim_breed and victim_breed.tags

	if tags and tags.minion then
		-- a minion got hit: credit the attacker if it is a player
		if tags.companion then
			return
		end

		local victim_type = enemy_type_from_breed(victim_breed)
		local boss_label = victim_type and BOSS_BREEDS[victim_type] and enemy_label(victim_breed) or nil
		local class_code = boss_label and 4 or KILL_CLASS[classify_tags(tags, victim_type)] or 1
		local hx, hy, hz

		if hit_world_position then
			hx = tonumber(safe(function()
				return hit_world_position.x
			end))
			hy = tonumber(safe(function()
				return hit_world_position.y
			end))
			hz = tonumber(safe(function()
				return hit_world_position.z
			end))
		end

		-- crit state comes from the attacker's own component (scoreboard pattern)
		local crit = safe(function()
			local ud = attacking_unit and ScriptUnit.has_extension(attacking_unit, "unit_data_system")
			local component = ud and ud.read_component and ud:read_component("critical_strike")

			return component and component.is_active
		end) == true

		mod.report_damage_dealt(attacking_unit, damage, attack_result == "died",
			class_code, boss_label, attacked_unit, hx, hy, hz, hit_weakspot == true, crit)
	elseif victim_breed then
		-- a player (or other non-minion) got hit: log damage taken + attacker,
		-- so an immediate knockdown reads "downed by <enemy>"
		local attacker_breed = unit_breed(attacking_unit)
		local label = attacker_breed and attacker_breed.tags and attacker_breed.tags.minion
			and enemy_label(attacker_breed) or nil

		mod.report_player_damaged(attacked_unit, label, damage)
	end
end

-- Lazily resolved interaction "success" result (settings module; cached).
local _interaction_success = NIL_VALUE

local function interaction_success()
	if _interaction_success == NIL_VALUE then
		_interaction_success = safe(function()
			local settings = require("scripts/settings/interaction/interaction_settings")

			return settings and settings.results and settings.results.success or nil
		end) or false
	end

	return _interaction_success ~= false and _interaction_success or nil
end

local RESCUE_INTERACTIONS = {
	revive = true,
	rescue = true,
	pull_up = true,
	remove_net = true,
}

-- The engine's stopped() may clear _interactor_unit before our post-hook runs
-- (hook_safe fires AFTER the original), and on clients the field may never be
-- set for remote players' interactions. Prefer the interactor_unit argument
-- the engine passes to stopped(); fall back to the field, then to the
-- interactee component (better_downed_indicators' proven chain).
local function resolve_interactor(ext, interactor_unit)
	if interactor_unit then
		return interactor_unit
	end

	local from_field = rawget(ext, "_interactor_unit")

	if from_field then
		return from_field
	end

	return safe(function()
		local unit = rawget(ext, "_unit")
		local uds = unit and ScriptUnit.has_extension(unit, "unit_data_system")
			and ScriptUnit.extension(unit, "unit_data_system")
		local comp = uds and uds.read_component and uds:read_component("interactee")

		return comp and comp.interactor_unit
	end)
end

if type(mod.hook_safe) == "function" then
	pcall(function()
		mod:hook_safe("AttackReportManager", "add_attack_result",
			function(self, damage_profile, attacked_unit, attacking_unit, attack_direction, hit_world_position,
				hit_weakspot, damage, attack_result, attack_type, ...)
				safe(function()
					if mod.report_damage_dealt then
						on_attack_report(attacked_unit, attacking_unit, hit_world_position, damage,
							attack_result, hit_weakspot)
					end
				end)
			end)
	end)

	-- who finished the revive/rescue/untangle on whom
	pcall(function()
		mod:hook_safe("PlayerInteracteeExtension", "stopped", function(self, result, interactor_unit, ...)
			safe(function()
				local success = interaction_success()

				if success ~= nil and result == success then
					local kind = self.interaction_type and self:interaction_type()

					if kind and RESCUE_INTERACTIONS[kind] and mod.report_rescue then
						mod.report_rescue(resolve_interactor(self, interactor_unit), rawget(self, "_unit"))
					end
				end
			end)
		end)
	end)

	-- ammo pickups + medicae station uses
	pcall(function()
		mod:hook_safe("InteracteeExtension", "stopped", function(self, result, interactor_unit, ...)
			safe(function()
				local success = interaction_success()

				if success ~= nil and result ~= success then
					return
				end

				local kind = self.interaction_type and self:interaction_type()
				local interactor = resolve_interactor(self, interactor_unit)

				if not (kind and interactor and mod.report_pickup) then
					return
				end

				if kind == "ammunition" then
					mod.report_pickup(interactor, "ammo")
				elseif kind == "health_station" then
					mod.report_pickup(interactor, "med")
				elseif kind == "forge_material" then
					-- plasteel/diamantine still flow through this interaction
					-- type; description + amount live in the override contexts
					local ctx = rawget(self, "_override_contexts")

					ctx = ctx and (ctx.forge_material or ctx.pickup or ctx)

					local desc = ctx and (ctx.description or ctx.pickup_name or ctx.name
						or ctx.localized_string or ctx.item)

					if type(desc) == "string" then
						local d = desc:lower()
						local large = d:find("large", 1, true) ~= nil or d:find("big", 1, true) ~= nil
						local count = tonumber(ctx.amount or ctx.count or ctx.value)
							or (large and 25 or 10)

						if d:find("plasteel", 1, true) then
							mod.report_pickup(interactor, "plasteel", count)
						elseif d:find("diamantine", 1, true) then
							mod.report_pickup(interactor, "diamantine", count)
						end
					end
				end
			end)
		end)
	end)
end

-- ---------------------------------------------------------------------------
-- Diagnostics: /strikemap_diag chat command + one-shot file write in-mission.
-- ---------------------------------------------------------------------------
local function diag_lines()
	local lines = {}
	local function add(s)
		lines[#lines + 1] = s
	end

	add("=== strikemap diag ===")
	add("build: " .. tostring(Shared.VERSION) .. "  dmf widgets: "
		.. (mod._dmf_modern_widgets == false and "legacy" or "modern"))
	add("registered: " .. tostring(_element_registered))
	add("mission: " .. tostring(_state.mission))
	add("active: " .. tostring(_state.active) .. "  visible: " .. tostring(_state.visible)
		.. "  fullmap: " .. tostring(_state.fullmap))
	add("map: " .. (_state.map and ("loaded, " .. tostring(_state.map.tri_count) .. " tris") or "NOT LOADED")
		.. (MapLoad.job and "  (loading)" or "") .. (MapLoad.error and ("  load error: " .. MapLoad.error) or ""))
	add("load_attempts: " .. tostring(_load_attempts))
	add("view: " .. (_state.view.x and string.format("%.1f, %.1f, %.1f", _state.view.x, _state.view.y, _state.view.z)
		or "camera") .. "  spectating: " .. tostring(_state.view.spectating))
	add("element injected: " .. tostring(safe(function()
		local hud = Managers.ui and Managers.ui:get_hud()
		return hud and hud:element("StrikemapElement") ~= nil
	end)))
	add("element inited: " .. tostring(mod._element_inited))
	add("draw ticks: " .. tostring(mod._draw_ticks or 0))
	add("geometry drawn: " .. tostring(mod._last_geometry_drawn or 0))
	local floor_diag = mod._floor_diag
	if floor_diag then
		add(string.format("floor: player=%.2f target=%.2f display=%.2f tiers=%d/%d/%d/%d contours=%d stairs=%d hatches=%d ramps=%d",
			floor_diag.player_z or 0, floor_diag.target_z or 0, floor_diag.display_z or 0,
			floor_diag.current or 0, floor_diag.above or 0, floor_diag.below or 0, floor_diag.far_below or 0,
			floor_diag.contours or 0, floor_diag.stairs or 0, floor_diag.hatches or 0, floor_diag.transitions or 0))
	end
	add("element error: " .. tostring(mod._element_error))
	add("objectives: " .. tostring(#_state.objectives) .. "  live gates: " .. tostring(#_state.gates)
		.. "  medicae: " .. tostring(#_state.medicae)
		.. "  supplies: " .. tostring(#_state.supplies) .. "  books: " .. tostring(#_state.books)
		.. "  materials: " .. tostring(#_state.materials))
	add("pickups ammo/grenade/ammo-crate/med-crate/stimm: " .. tostring(#_state.ammo)
		.. "/" .. tostring(#_state.grenades) .. "/" .. tostring(#_state.ammo_crates)
		.. "/" .. tostring(#_state.med_crates) .. "/" .. tostring(#_state.stimms)
		.. "  idols: " .. tostring(#_state.idols) .. "  companions: " .. tostring(#_state.companions))
	add("marker visibility: " .. tostring(_state.sight_mode) .. "  observers: " .. tostring(#_state.sight_observers)
		.. "  memory: " .. tostring(_settings_cache.sight_memory) .. "s")
	add("LoS rays: " .. (LOS.disabled and "DISABLED" or LOS.unreliable and "UNRELIABLE (cones only)"
		or (LOS.rays > 0 and "active" or "untested"))
		.. "  rays=" .. LOS.rays .. " clear=" .. LOS.clear_rays .. " blocked=" .. LOS.blocked_rays
		.. " close=" .. LOS.close_blocked .. "/" .. LOS.close_rays
		.. (LOS.error and ("  error: " .. LOS.error) or ""))
	add("pings: " .. tostring(#_state.pings) .. "  seen/unit/pos/missed: "
		.. tostring(_ping_stats.seen) .. "/" .. tostring(_ping_stats.unit)
		.. "/" .. tostring(_ping_stats.position) .. "/" .. tostring(_ping_stats.missed))
	add("enemies h/e/s/m: " .. #_state.enemies.horde .. "/" .. #_state.enemies.elite
		.. "/" .. #_state.enemies.special .. "/" .. #_state.enemies.monster)
	add("enemy scan: " .. EnemyScan.status .. "  source=" .. EnemyScan.source
		.. "  candidates=" .. EnemyScan.candidates .. "  in_range=" .. EnemyScan.accepted
		.. "  errors=" .. EnemyScan.errors)
	add("enemy scan last error: " .. tostring(EnemyScan.last_error))
	add("end screen: " .. tostring(_end_screen_seen) .. "  auto-debrief done: " .. tostring(_auto_debrief_done))

	local respawn = _state.respawn

	add("respawn: beacons=" .. tostring(respawn.beacons and #respawn.beacons or 0)
		.. "  path=" .. (respawn.linear and "linear" or "open")
		.. "  waiting=" .. tostring(respawn.count)
		.. "  next=" .. (respawn.beacon and string.format("%.0f,%.0f%s", respawn.beacon.x, respawn.beacon.y,
			respawn.beacon.guarded and " guarded" or "") or "none")
		.. "  queries=" .. (Respawn.queries and "ok" or Respawn.queries_failed and "missing" or "untried"))
	add("compat: status=" .. compat_status_name() .. "  rev=" .. tostring(_compat_revision)
		.. "  consumers=" .. tostring(_compat_consumer_count)
		.. "  geometry_only=" .. tostring(_state.geometry_only))

	mod.perf_diag_lines(add)

	if mod.expedition_diag_lines then
		safe(function()
			mod.expedition_diag_lines(add)
		end)
	end

	if mod.report_diag_lines then
		safe(function()
			mod.report_diag_lines(add)
		end)
	end

	return lines
end

-- One short line for the optional on-map status readout (Advanced tab).
function mod.strikemap_scan_status()
	local rays = LOS.disabled and "rays off" or LOS.unreliable and "rays unreliable, cones"
		or (LOS.rays > 0 and "rays ok" or "rays idle")

	return string.format("%s | %s | %d near | %s | %s",
		EnemyScan.status, EnemyScan.source, EnemyScan.accepted, rays, _state.sight_mode or "?"):upper()
end

local function write_diag_file()
	local io_lib = get_io()
	local file = io_lib and io_lib.open(DIAG_PATH, "w")

	if not file then
		return false
	end

	local lines = diag_lines()

	for i = 1, #lines do
		file:write(lines[i] .. "\n")
	end

	file:close()
	return true
end

-- DMF 26.08.19 button widget target. This exposes the same useful diagnostic
-- snapshot as /strikemap_diag without flooding chat with every line.
function mod.write_performance_report()
	local ok, written = pcall(write_diag_file)
	local message = ok and written
		and mod:localize("performance_report_written")
		or mod:localize("performance_report_failed")

	mod:echo(message)
	pcall(mod.notify, mod, message)
end

mod:command("strikemap_diag", "print strikemap diagnostic state", function()
	local lines = diag_lines()

	for i = 1, #lines do
		mod:echo(lines[i])
	end

	safe(write_diag_file)
end)

-- ---------------------------------------------------------------------------
-- Lifecycle: detect entering/leaving mission gameplay by polling managers
-- (gameplay modules must not be required at mod top level or the whole
-- script dies in the menu).
-- ---------------------------------------------------------------------------
local function clear_live_markers()
	-- Drop any sweep in flight: it holds references to the outgoing lists and
	-- would publish a previous mission's markers over the cleared state.
	Scan.job = nil
	Scan.recycle = nil
	_medicae_timer = 0

	_state.objectives = {}
	_state.objective_lines = {}
	_state.objective_events = {}
	_state.gates = {}
	_state.pings = {}
	_state.medicae = {}
	_state.supplies = {}
	_state.books = {}
	_state.ammo = {}
	_state.grenades = {}
	_state.ammo_crates = {}
	_state.med_crates = {}
	_state.stimms = {}
	_state.materials = {}
	_state.idols = {}
	_state.companions = {}
	_state.sight_observers = {}
	_state.enemies = { horde = {}, elite = {}, special = {}, monster = {} }
	_pings_by_key = {}
	_sight_refresh_due = false
	Sight.cursor = setmetatable({}, { __mode = "k" })
end

local function reset_state()
	_state.active = false
	_state.mission = nil
	_state.map = nil
	_state.exp_revision = nil
	_state.fullmap = false
	_state.fullmap_peek = false
	_state.fullmap_zoom = 1
	_state.fullmap_pitch_idx = 1
	_state.fullmap_floor = 0
	_state.geometry_only = false
	Respawn.reset()
	_state.sight_mode = "team_los"
	_state.mission_time = 0
	_state.view.unit, _state.view.x, _state.view.y, _state.view.z = nil, nil, nil, nil
	_state.view.spectating, _state.view.spectated_unit, _state.view.spectated_name = false, nil, nil
	MapLoad.job = nil
	MapLoad.error = nil
	LOS.reset()
	Sight.reset()
	clear_live_markers()
	clear_gate_tracking()
	clear_objective_tracking()
	compat_clear_context()
	_ping_stats = { seen = 0, unit = 0, position = 0, missed = 0 }
	_load_attempts = 0
	_objective_timer = 0
	_gate_timer = 0
	_medicae_timer = 0
	_refresh_timer = 0
	_enemy_timer = 0
	_notified_no_map = false
	EnemyScan.status, EnemyScan.source = "idle", "none"
	EnemyScan.candidates, EnemyScan.accepted, EnemyScan.errors = 0, 0, 0
	EnemyScan.last_error = nil
	for i = #_report_units, 1, -1 do _report_units[i], _report_pos[i] = nil, nil end
	_diag_timer = 0
	_diag_written = false
	_mission_time = 0
	_end_screen_seen = false
	_auto_debrief_at = nil
	_auto_debrief_done = false
	mod._auto_replay_pending = nil

	-- Leaving the mission: let go of any popup widgets we were suppressing;
	-- they belong to the outgoing HUD, and holding them would keep it alive.
	restore_dialogue_popup()

	if mod.expedition_reset then
		safe(mod.expedition_reset)
	end

	restore_dialogue_popup()
end

local function current_mission_name()
	local mission = Managers and Managers.state and Managers.state.mission
	return mission and mission:mission_name()
end

function mod.update(dt)
	tick_settings_snapshot(dt)

	local mission_name = safe(current_mission_name)

	if not mission_name or mission_name == "hub_ship" then
		if _state.mission then
			if mod.report_finalize then
				safe(mod.report_finalize)
			end
			reset_state()
		end
		return
	end

	if mission_name ~= _state.mission then
		reset_state()
		_state.mission = mission_name
	end

	-- The panel is active in any mission; map geometry is optional (missions
	-- missing from the dataset fall back to a geometry-less radar).
	_state.active = true
	_mission_time = _mission_time + dt
	_state.mission_time = _mission_time

	-- Whose eyes the map uses this frame (you, or the teammate you watch).
	safe(View.refresh)

	-- Older DMF builds cannot show colour pickers; say so once, in a mission,
	-- where the chat is actually visible.
	if mod._dmf_modern_widgets == false and not mod._dmf_notice_shown and _mission_time > 8 then
		mod._dmf_notice_shown = true
		safe(function()
			mod:echo(mod:localize("dmf_outdated"))
		end)
	end

	-- An external renderer can take over the live HUD without affecting map
	-- loading, the compatibility API, report capture or navmesh recording.
	local geometry_only = compat_geometry_only_enabled()

	if geometry_only ~= _state.geometry_only then
		_state.geometry_only = geometry_only
		_objective_timer = 0
		_gate_timer = 0
		_medicae_timer = 0
		_refresh_timer = 0
		_enemy_timer = 0

		if geometry_only then
			compat_log_once("geometry_only", "Geometry-only mode active.")
			_state.fullmap = false
			clear_live_markers()
			clear_gate_tracking()
			clear_objective_tracking()
		end
	end

	-- Nothing on the marker pipeline (enemy scans, occlusion rays, gate and
	-- objective sweeps, ping refresh) is worth paying for while no map is on
	-- screen. Debrief capture keeps running through the cheap report path
	-- below, exactly as it does in geometry-only mode.
	local markers_wanted = panel_shown() or _state.fullmap == true
	local hud_active = not geometry_only and markers_wanted

	if hud_active ~= _markers_live then
		_markers_live = hud_active

		if hud_active then
			-- Repopulate on the next update rather than showing a stale frame.
			_enemy_timer = 0
			_gate_timer = 0
			_objective_timer = 0
		else
			clear_live_markers()
		end
	end

	-- Expeditions have no baked per-mission map: geometry is composed from
	-- known tiles and painted live by the nav scanner instead. The returned
	-- table grows in place; a fresh table appears after a section transition.
	local expedition_map = mod.expedition_update
		and safe(function()
			return mod.expedition_update(dt, mission_name)
		end)

	if expedition_map then
		if _state.map ~= expedition_map then
			-- new section (or first activation): retire any context built on
			-- the previous geometry
			compat_clear_context()
			_state.map = expedition_map
			_state.exp_revision = nil
		end
	elseif not _state.map and (MapLoad.job or _load_attempts < MAP_LOAD_ATTEMPTS) then
		if not MapLoad.job then
			_load_attempts = _load_attempts + 1
			MapLoad.start(mission_name)
		end

		local done, map = MapLoad.step()

		if done then
			_state.map = map

			if not map and _load_attempts >= MAP_LOAD_ATTEMPTS then
				compat_log_once("no_map_" .. mission_name,
					"No map geometry is available for the current mission.")

				if mission_name ~= "shooting_range" and mission_name ~= "tg_shooting_range" and not _notified_no_map
					and not (mod.expedition_active and mod.expedition_active()) then
					_notified_no_map = true
					safe(function()
						mod:notify(mod:localize("no_map_data"))
					end)
				end
			end
		end
	end

	compat_refresh_context(mission_name)

	if hud_active then
		_gate_timer = _gate_timer - dt
		if _gate_timer <= 0 then
			_gate_timer = GATE_SCAN_TICK
			safe(collect_live_gates)
		end

		_objective_timer = _objective_timer - dt
		if _objective_timer <= 0 then
			_objective_timer = 0.4
			safe(collect_objectives)
		end

		-- A sweep in progress keeps stepping every frame until it completes; the
		-- timer only decides when the NEXT one starts. Pickup distribution
		-- completes after medicae stations already exist and deployables can
		-- appear at any time, so keep a modest live rescan cadence.
		if Scan.job then
			local started = mod.perf_begin()
			pcall(Scan.step)
			mod.perf_end("pickup scan slice", started)
		else
			_medicae_timer = _medicae_timer - dt

			if _medicae_timer <= 0 then
				_medicae_timer = 5
				local started = mod.perf_begin()
				pcall(Scan.step)
				mod.perf_end("pickup scan slice", started)
			end
		end

		_refresh_timer = _refresh_timer - dt
		if _refresh_timer <= 0 then
			_refresh_timer = 2
			safe(refresh_level_units)
		end
	end

	_enemy_timer = _enemy_timer - dt
	if _enemy_timer <= 0 then
		_enemy_timer = _settings_cache.enemy_tick or ENEMY_TICK

		if hud_active then
			local started = mod.perf_begin()
			safe(collect_enemies)
			mod.perf_end("enemy collection", started)
			-- LoS raycasts are the most expensive calls the mod makes, and enemy
			-- positions only change on this tick; refreshing visibility any faster
			-- than ENEMY_TICK is pure waste (worst exactly during hordes).
			_sight_refresh_due = true
		elseif _settings_cache.record_reports ~= false then
			local started = mod.perf_begin()
			safe(collect_report_enemies)
			mod.perf_end("report enemy collection", started)
		end
	end

	if mod.report_tick then
		pcall(mod.report_tick, dt, mission_name, _state.map)
	end

	safe(auto_debrief_tick)

	if hud_active then
		safe(refresh_pings)

		Respawn.dt = dt
		safe(Respawn.tick)

		if _sight_refresh_due then
			_sight_refresh_due = false
			local started = mod.perf_begin()
			safe(refresh_sight_visibility)
			mod.perf_end("line-of-sight refresh", started)
		end
	end

	safe(suppress_dialogue_popup)

	-- One-shot diag file ~45 s into the mission (after the drop-in, once the
	-- player has spawned and met enemies) so a failed first run can be
	-- debugged from disk without the user typing anything.
	if not _diag_written and _mission_time > 45 then
		_diag_written = true
		safe(write_diag_file)
	end
end

function mod.on_game_state_changed(status, state_name)
	if state_name == "StateLoading" or state_name == "StateMainMenu" then
		reset_state()
	end
end

function mod.on_disabled()
	reset_state()
	restore_dialogue_popup()
end

-- Exposed for the offline LuaJIT test harness (tools/verify_mod.py); unused in game.
mod.__test = {
	state = _state,
	scan_running = function()
		return Scan.job ~= nil
	end,
	reset_scan = function()
		Scan.job = nil
		Scan.recycle = nil
		_medicae_timer = 0
	end,
	-- Single-frame sweep, bypassing the per-frame slice budget.
	full_scan = function()
		Scan.job = nil

		return Scan.step(true)
	end,
	parse_map = parse_map,
	load_lua_table_file = load_lua_table_file,
	classify_tags = classify_tags,
	collect_enemies = collect_enemies,
	collect_report_enemies = collect_report_enemies,
	refresh_sight_visibility = refresh_sight_visibility,
	enemy_type_from_breed = enemy_type_from_breed,
	diag_lines = diag_lines,
	should_suppress_dialogue_popup = should_suppress_dialogue_popup,
	should_suppress_objective_feed = should_suppress_objective_feed,
	collect_live_gates = collect_live_gates,
	gate = Gate,
	clear_gate_tracking = clear_gate_tracking,
	collect_objectives = collect_objectives,
	clear_objective_tracking = clear_objective_tracking,
	push_objective_event = push_objective_event,
	suppress_dialogue_popup = suppress_dialogue_popup,
	restore_dialogue_popup = restore_dialogue_popup,
	update_hud_with_suppression = update_hud_with_suppression,
	track_smart_tag_ping = track_smart_tag_ping,
	release_smart_tag_ping = release_smart_tag_ping,
	refresh_pings = refresh_pings,
	on_mission_end_screen = on_mission_end_screen,
	refresh_view = View.refresh,
	refresh_settings = refresh_settings_snapshot,
	settings = _settings_cache,
	sight = Sight,
	los = LOS,
	enemy_scan = EnemyScan,
	map_load = MapLoad,
	enemy_label = enemy_label,
	refresh_level_units = refresh_level_units,
	respawn = Respawn,
	respawn_update = function()
		Respawn.timer, Respawn.scanned_at, Respawn.dt = 0, -math.huge, 0
		Respawn.tick()
	end,
	set_mission_time = function(t)
		_mission_time = t
		_state.mission_time = t
	end,
}
