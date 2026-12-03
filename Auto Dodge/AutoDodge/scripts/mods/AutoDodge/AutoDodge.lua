-- Auto Dodge: dodges trapper nets, mutant charges, hound pounces, the Beast of Nurgle's swallow, the
-- Chaos Spawn's grab and leap, and the heavy melee attacks of Crushers, Scab Maulers, Bulwarks, the Pack
-- Master and Daemonhosts.
--
-- How it works: enemy attacks are spotted by their animation events (on a client these arrive as
-- rpc_minion_anim_event, as an index). When an attack aimed at us starts, a dodge is scheduled for the
-- moment it should begin on the server. The dodge itself is a faked "dodge" press plus a movement
-- direction through InputService, so the game runs a normal dodge and the server, which replays the player's
-- inputs, sees the same dodge. Timings come from the 1.13.4 source.
--
-- Ideas from alex0357's unreleased settings: dodge the way the
-- player is moving, never dodge off a ledge, hold back walking back into the attack, and leave attacks in
-- view to the player. Second batch from the same list: the other heavy melee attacks (with an optional
-- filter that leaves quick hits to the player) and the Chaos Spawn leap.
local mod = get_mod("AutoDodge")
 
local Managers = Managers
local Unit = Unit
local Vector3 = Vector3
local Quaternion = Quaternion
local ScriptUnit = ScriptUnit
local GameSession = GameSession
local Network = Network
local PhysicsWorld = PhysicsWorld
local World = World
local math_abs = math.abs
local math_max = math.max
local math_min = math.min
local math_sqrt = math.sqrt
local math_acos = math.acos
local math_deg = math.deg
local math_floor = math.floor
local math_huge = math.huge
local table_remove = table.remove
local pairs = pairs
local pcall = pcall
local select = select
local type = type

-- mogistink add - TESTED OK
local archetype = "UNKNOWN"
 
-- server_delay: when the dodge should start on the server, counted from the moment the server plays the
-- animation event (0 = as soon as possible). style "side" dodges across the attack line, "away" dodges
-- straight away from the enemy. hold_move: keep moving in the dodge direction until this long after the
-- event, whatever the player presses. danger_end: when the attack is over on the server; until then
-- "Don't let me walk back in" holds back movement towards where the player dodged from. wind_up: time from the
-- event to the hit, for the "leave quick hits to me" setting (only heavy melee attacks have one). An event can
-- override its threat's setting and max_distance. hits: attacks that hit several times get one dodge each.
--
-- Melee attacks (bt_melee_attack_action) open a dodge window 0.5 s before the hit (plus ping for remote
-- players). The dodge must start inside it: one already running when the window opens counts as too
-- early. Starting 0.35 s before the hit leaves time to get clear.
local MELEE_DODGE_LEAD = 0.35
-- Sweeps (attack_type "sweep") have no window: every frame of the sweep checks whether the player is dodging right
-- then (or in the dodge linger), and dodging shrinks the reach. It still hits if the hand passes within
-- that reach (Plague Ogryn scythe 1.25 m): a dodge started 0.08 s before its second sweep had only got
-- about 0.7 m away and was hit (log 2026-10-29 17:08:16). 0.2 s ahead moves us about 1.7 m by the sweep,
-- and the dodge (0.4 s) plus linger still covers the longest sweep (0.35 s).
local SWEEP_DODGE_LEAD = 0.2

local function melee_attack(hit_time)
	return { server_delay = hit_time - MELEE_DODGE_LEAD, style = "side", danger_end = hit_time + 0.25, wind_up = hit_time, hit = hit_time }
end
 
local function sweep_attack(start_time, stop_time)
	return { server_delay = start_time - SWEEP_DODGE_LEAD, style = "side", danger_end = stop_time + 0.1, wind_up = start_time }
end
 
-- After each hit the attack turns towards the player again, so every hit needs its own dodge. All dodges of one
-- combo circle the same way around the enemy. A hit that comes too soon for a new dodge (dodge plus
-- cooldown take about 0.5 s; the Daemonhost hits every 0.33-0.47 s) gets the movement of the last dodge
-- held until it has landed: the last dodge stopped the enemy turning, so moving on keeps the player out of the swing.
local function combo(...)
	local hits = {}
 
	for i = 1, select("#", ...) do
		hits[i] = melee_attack(select(i, ...))
	end
 
	return { hits = hits }
end
 
local NET = {
	setting = "dodge_trapper",
	timing = "timing_nets",
	max_distance = 16,
	events = {
		-- The net flies straight at where the player was when it was fired (no homing), 20 m/s, max 14 m, so it
		-- has passed after 0.7 s.
		shoot_net = { server_delay = 0, style = "side", danger_end = 0.75 },
	},
}
local MUTANT = {
	setting = "dodge_mutant",
	timing = "timing_mutant",
	max_distance = 8,
	events = {
		-- Played when the mutant is within 5 m. A dodge inside 5 m locks its turning, so it charges past
		-- (8-12 m/s).
		charge_grab_prep = { server_delay = 0, style = "side", danger_end = 0.8 },
	},
}
local HOUND = {
	setting = "dodge_hound",
	timing = "timing_hounds",
	max_distance = 26,
	events = {
		-- The leap launches after the wind-up and is ballistic from then on. Dodging during the wind-up
		-- only makes it aim at the new spot, so dodge just after launch. It flies at 21 m/s, max ~10 m.
		attack_leap_start = { server_delay = 0.667 + 0.03, style = "side", danger_end = 0.667 + 0.55 },
		attack_leap_short = { server_delay = 0.8 + 0.03, style = "side", danger_end = 0.8 + 0.55 },
	},
}
local BEAST_OF_NURGLE = {
	setting = "dodge_beast_of_nurgle",
	timing = "timing_beast",
	max_distance = 7,
	events = {
		-- No dodge check: 0.433 s later it grabs if its hand is within 2.75 m of the player, and it turns to face the player
		-- until then. Only distance helps, so keep moving away until the check has passed.
		attack_grab_start = { server_delay = 0, style = "away", hold_move = 0.55, danger_end = 0.8 },
		-- Vomit (bt_shoot_liquid_beam_action): aims for 0.5 s, then sweeps a stream towards where the player was for
		-- 1.2 s without following the player (dont_follow_target). Sphere casts of 2.25 m, 0.5 m while the player dodges. So
		-- dodge across it once it has aimed and keep moving on until it has passed the player.
		attack_vomit_start = { setting = "dodge_beast_vomit", max_distance = 22, server_delay = 0.55, style = "side", hold_move = 1.3, danger_end = 1.75 },
	},
}
local CRUSHER = {
	setting = "dodge_crusher_overhead",
	timing = "timing_heavy_melee",
	max_distance = 7,
	-- smash_obstacle reuses attack_01/02 on doors and barricades, so only dodge when it faces the player.
	min_facing_dot = 0.5,
	events = {
		-- Overhead cleave (melee_attack_cleave, moving_melee_attack_cleave): a 4 x 2 m box, 2.75 x 1.1 m while
		-- the player dodges. Unblockable. Damage timings from chaos_ogryn_executor_actions.lua.
		attack_01 = melee_attack(1.471),
		attack_02 = melee_attack(1.310),
		attack_07 = melee_attack(1.655),
		attack_08 = melee_attack(1.586),
		attack_move_01 = melee_attack(1.531),
	},
}
-- Charges (bt_charge_action): a dodge only counts once the charger is within close_distance of where the player is
-- heading. Then it almost stops turning (dodge_rotation_speed 0.01) and runs straight on, and its 2 m
-- collision sphere misses us if the player keeps moving out of its path. So these wait for the charge itself (after
-- the buildup), dodge once it is close enough and keep us moving for a while. Captains' charges have
-- ignore_dodge and aren't here.
--
-- "Close" is measured to where the player will be: our position plus half a second of our velocity
-- (target_extrapolation_length_scale 0.5). A dodge starts at about 9.4 m/s (10.3 for a Zealot), so the
-- moment the player dodges that point jumps about 5 m sideways. Dodge only once even that point is inside
-- close_distance, or the charger isn't locked yet and turns after us (first in-game test: a Plague Ogryn
-- dodged at 6.5 m, about 8.1 m from that point, turned and hit every time). Only the Pack Master uses this
-- now: the Plague Ogryn kept turning even with the dodge registered (see PLAGUE_OGRYN).
local CHARGE_DODGE_EXTRAPOLATION = 5
local CHARGE_LOCK_MARGIN = 0.5
 
local function charge(buildup, close_distance)
	local lock_distance = close_distance - CHARGE_LOCK_MARGIN
 
	return {
		setting = "dodge_charges",
		ignore_facing = true, -- it may still be turning towards us at the start
		max_distance = 30,
		server_delay = buildup,
		trigger_distance = math_sqrt(lock_distance * lock_distance - CHARGE_DODGE_EXTRAPOLATION * CHARGE_DODGE_EXTRAPOLATION),
		watch_for = 4,
		style = "charge",
		hold_for = 0.8,
		danger_for = 1.5,
	}
end
 
-- The heavy melee enemies below all reuse attack_01/02/03(/04) for smash_obstacle, hence the facing check.
local MAULER = {
	setting = "dodge_mauler",
	timing = "timing_heavy_melee",
	max_distance = 9, -- attack_move_02 starts up to 7.7 m away
	min_facing_dot = 0.5,
	events = {
		-- Reach 3.25-3.5 m in a 41-degree cone; while the player dodges 2.4 m in a 20-degree cone, and it stops turning.
		-- Timings from renegade_executor_actions.lua. Overheads (melee_executor_cleave, unblockable):
		attack_01 = melee_attack(1.471),
		attack_02 = melee_attack(1.241),
		attack_move_01 = melee_attack(1.481),
		attack_down_01 = melee_attack(2.167),
		attack_reach_up = melee_attack(0.692),
		-- Normal swings (blockable):
		attack_03 = melee_attack(0.613),
		attack_04 = melee_attack(0.693),
		attack_move_02 = melee_attack(1.185),
	},
}
local BULWARK = {
	setting = "dodge_bulwark",
	timing = "timing_heavy_melee",
	max_distance = 6,
	min_facing_dot = 0.5,
	events = {
		-- Sweeps of its right hand: reach 1.1 m, 0.35 m while the player dodges. Its shield push ignores dodges.
		attack_01 = sweep_attack(0.909, 1.182),
		attack_02 = sweep_attack(0.846, 1.154),
		attack_03 = sweep_attack(1.467, 1.733),
		attack_down_01 = sweep_attack(1.133, 1.4),
		attack_move_01 = sweep_attack(1.061, 1.303),
		attack_reach_up = melee_attack(1.179),
	},
}
local PACK_MASTER = {
	setting = "dodge_pack_master",
	timing = "timing_heavy_melee",
	max_distance = 9,
	min_facing_dot = 0.5,
	events = {
		-- Like the Crusher: a 4 x 2 m box, 2.75 x 1.1 m while the player dodges, and it stops turning. Timings from
		-- chaos_ogryn_houndmaster_actions.lua.
		attack_03 = melee_attack(0.767),
		attack_04 = melee_attack(0.833),
		attack_05 = melee_attack(0.833),
		attack_06 = melee_attack(1.0),
		attack_down_01 = melee_attack(1.067),
		attack_reach_up = melee_attack(0.9),
		attack_standing_combo = combo(0.7, 1.7),
		move_attack_06 = combo(1.212, 2.121),
		move_attack_07 = combo(1.111, 1.944),
		move_attack_09 = combo(1.067, 1.867),
		move_attack_cleave = melee_attack(1.111),
		move_attack_cleave_02 = melee_attack(1.528),
		move_attack_cleave_03 = melee_attack(0.889),
		move_attack_cleave_04 = melee_attack(1.0),
		-- Charge: 0.367 s buildup, 8-11 m/s, dodges count within 12 m.
		charge_started = charge(0.367, 12),
	},
}
local function plague_ogryn_attack(spec, max_distance, ignore_facing, style)
	spec.setting = "dodge_plague_ogryn"
	spec.max_distance = max_distance
	spec.ignore_facing = ignore_facing
	spec.style = style or spec.style
 
	return spec
end
 
-- Not dodged (tested 2026-10-29 with the charge probe below), both can be blocked and are cheap to parry:
-- - The charge. The dodge registers inside close_distance, but the charger still turned 35-41 degrees in the
--   next 0.4 s and hit head-on (heading 3 degrees off us at the hit): the turn lock doesn't hold for it.
-- - The uppercut (catapult_attack, the throw): ignore_dodge, and it keeps turning towards us (rotation speed 5)
--   until the hit at 0.825 s, so a late sidestep didn't get out of its 4 x 2 m box either.
local PLAGUE_OGRYN = {
	setting = "dodge_plague_ogryn",
	timing = "timing_heavy_melee",
	max_distance = 9,
	min_facing_dot = 0.5, -- smash_obstacle reuses attack_slam
	events = {
		-- Stomp ("broadphase" around its left foot): hits everyone within 4.25 m, 3.5 m if they are dodging
		-- (or in the dodge linger) at the hit. So dodge straight away and still be dodging at the hit.
		attack_stomp = plague_ogryn_attack(melee_attack(1.061), 8, true, "away"),
		-- Slam: a 3.5 x 1.25 m box that stops turning when we dodge.
		attack_slam = plague_ogryn_attack(melee_attack(0.652), 6),
		attack_reach_up = plague_ogryn_attack(melee_attack(0.967), 6),
		-- Scythe combo while walking at 4 m/s: three sweeps of its right hand, reach 2 m, 1.25 m while dodging.
		-- The third dodge in a row is often shorter (the weapon's effective dodges run out), so the last sweep
		-- still hits now and then.
		attack_sword_combo = plague_ogryn_attack({ hits = { sweep_attack(1.096, 1.215), sweep_attack(1.807, 1.926), sweep_attack(2.696, 2.844) } }, 9),
	},
}
local KARNAK_DASH = {
	setting = "dodge_karnak_dash",
	timing = "timing_karnak_dash",
	max_distance = 30,
	events = {
		-- bt_dash_action: heads for where the player stood when it started (0.5 m short of us) at 25-30 m/s after a
		-- 0.183 s buildup, and hits whoever is inside its 1.8 m sphere. No dodge check, so just get out of
		-- its path at once. Random dashes go 3-8 m off a random player.
		twin_dash_start = { server_delay = 0, style = "side", danger_end = 1.0 },
	},
}
local POXBURSTER = {
	setting = "dodge_poxburster",
	timing = "timing_poxburster",
	max_distance = 8,
	events = {
		-- Lunges from 6 m: follows us for 0.667 s, then explodes at 1.222 s (radius 6 m, heavy within 3 m).
		-- Explosions don't check dodges, only distance: back off once it has stopped following.
		attack_lunge = { server_delay = 0.667, style = "away", hold_move = 1.3, danger_end = 1.35 },
	},
}
-- Shots spotted by their tell instead of an animation event (see the hooks at the end).
local SNIPER_FLASH_SOUND = "wwise/events/weapon/play_special_sniper_flash"
local SNIPER_SHOT = {
	setting = "dodge_sniper",
	timing = "timing_shots",
	max_distance = 150,
	events = {
		-- bt_sniper_shoot_action: shoots 0.45 s (plus lag compensation) after the scope flash. A dodge seen
		-- before the shot freezes its aim where the player was, and the bullet (hit_scan) passes through anyone
		-- dodging when it fires. So dodge at once.
		scope_flash = { server_delay = 0, style = "side", danger_end = 0.7 },
	},
}
local PLASMA_CHARGE_UP = "renegade_captain_plasma_pistol_charge_up"
local CAPTAIN_PLASMA = {
	setting = "dodge_captain_plasma",
	timing = "timing_shots",
	max_distance = 50,
	events = {
		-- Captains' plasma pistol (bt_shoot_action): the charge-up glow starts before_shoot_effect_template_timing
		-- before each shot (1.25 s, the Karnak twin 0.75 s). A dodge in the last 0.5 s (plus ping) freezes its
		-- aim where the player was (_handle_shoot_dodge), so the shot misses. Same lead as melee.
		charge_up = { server_delay = 1.25 - MELEE_DODGE_LEAD, style = "side", danger_end = 1.25 + 0.3 },
		charge_up_fast = { server_delay = 0.75 - MELEE_DODGE_LEAD, style = "side", danger_end = 0.75 + 0.3 },
	},
}
local FAST_PLASMA_BREEDS = { renegade_twin_captain = true }
local DAEMONHOST = {
	setting = "dodge_daemonhost",
	timing = "timing_heavy_melee",
	max_distance = 8,
	min_facing_dot = 0.5,
	events = {
		-- Sweeps of its left hand while it moves at 5 m/s: reach 3 m, 2.4 m while the player dodges.
		attack_move_01 = sweep_attack(0.347, 0.64),
		attack_move_02 = sweep_attack(0.347, 0.693),
		attack_move_03 = sweep_attack(0.833, 1.0),
		attack_up = sweep_attack(0.667, 0.933),
		attack_down = sweep_attack(0.467, 0.633),
		-- Combos: a 4.5 x 2 m box, the same size while the player dodges, so only the turn lock helps.
		attack_combo = combo(1.095, 2.452),
		attack_combo_2 = combo(0.69, 1.5),
		attack_combo_3 = combo(0.4, 0.867, 1.267, 1.6, 2.333),
	},
}
local LEAP_DANGER = 1.15 -- flight (0.4-1 s at 15 m/s) plus the 0.167 s until the landing knocks players back
local CHAOS_SPAWN = {
	setting = "dodge_chaos_spawn",
	timing = "timing_chaos_spawn",
	max_distance = 7,
	events = {
		-- It turns towards us for 0.333 s, then tries to grab from 0.767 to 0.933 s. Dodging (plus the
		-- dodge linger) during the grab window shrinks its reach from 1.75 m to 0.75 m.
		attack_grab = { server_delay = 0.45, style = "side", danger_end = 1.0 },
		-- Leap from 11-25 m: it lands 3 m in front of where the player was when it aimed and knocks back everyone
		-- within 4 m. No dodge check, only distance, and a 2.5 m dodge sideways ends 3.9 m away: dodge straight
		-- away. It aims when the run-up ends (long leap, 0.556 s) or at once (short ones), and leaps at
		-- start_leap_timing. bt_leap_action.lua, chaos_spawn_settings.lua.
		attack_leap_start = { setting = "dodge_chaos_spawn_leap", max_distance = 30, server_delay = 0.556 + 0.05, style = "away", danger_end = 0.778 + LEAP_DANGER },
		attack_leap_short_start = { setting = "dodge_chaos_spawn_leap", max_distance = 30, server_delay = 0.05, style = "away", danger_end = 0.433 + LEAP_DANGER },
		attack_leap_shortest_start = { setting = "dodge_chaos_spawn_leap", max_distance = 30, server_delay = 0.05, style = "away", danger_end = 0.333 + LEAP_DANGER },
	},
}
 
 
 -- mogistink adds - TESTED OK
 
 local POXWALKER = {		
	setting = "dodge_mundane",	
	timing = "timing_heavy_melee",	
	max_distance = 9,
	min_facing_dot = 0.5,	
	events = {	
		attack_01 = melee_attack(1.703),
		attack_02 = melee_attack(1.407),
		attack_03 = melee_attack(1.259),
		attack_04 = melee_attack(1.234),
		attack_05 = melee_attack(0.987),
		attack_down_01 = melee_attack(1.333),
		attack_reach_up_01 = melee_attack(1.179),
		attack_move_01 = melee_attack(1.777),
		attack_move_02 = melee_attack(1.747),
		attack_move_03 = melee_attack(1.777),
		attack_run_01 = melee_attack(2.282),
		attack_run_02 = melee_attack(1.846)
	},
}

local INFECTED = {	
	setting = "dodge_mundane",
	timing = "timing_mundane",
	max_distance = 9,
	min_facing_dot = 0.5,
	events = {
		attack_01 = melee_attack(1.287),
		attack_02 = melee_attack(1.264),
		attack_04 = melee_attack(0.765),
		attack_05 = melee_attack(0.814),
		attack_06 = melee_attack(0.712),
		attack_07 = melee_attack(0.7),
		attack_down_01 = melee_attack(1.333),
		attack_reach_up = melee_attack(1.179),
		attack_move_01 = melee_attack(0.844),
		attack_move_02 = melee_attack(1),
		attack_move_03 = melee_attack(1),
		attack_move_04 = melee_attack(0.955),
		attack_run_02 = melee_attack(1.305),
		attack_run_03 = melee_attack(1.25),
	},	
}

local OGRYN_GUNNER = {	
	setting = "dodge_mundane",
	timing = "timing_mundane",
	max_distance = 6,
	min_facing_dot = 0.5,
	events = {
		attack_push_kick_01 = melee_attack(0.765),
		attack_push_punch_01 = melee_attack(0.567),
		attack_push_01 = melee_attack(0.691),	
	},
}

local ASSAULT = {	
	setting = "dodge_mundane",
	timing = "timing_mundane",
	max_distance = 8,
	min_facing_dot = 0.5,
	events = {
		attack_04 = melee_attack(0.765),
		attack_05 = melee_attack(0.814),
		attack_06 = melee_attack(0.712),
		attack_07 = melee_attack(0.7),
		attack_down_01 = melee_attack(1.333),
		attack_reach_up = melee_attack(1.179),
		attack_move_01 = melee_attack(0.938),
		attack_move_02 = melee_attack(1.111),
		attack_move_03 = melee_attack(1.111),
		attack_move_04 = melee_attack(1.061),
	},
}	

local BERZERKER = {	
	setting = "dodge_mundane",
	timing = "timing_mundane",
	max_distance = 10,
	min_facing_dot = 0.5,
	events = {
		attack_01 = melee_attack(0.433),
		attack_02 = melee_attack(0.466),
		attack_03 = melee_attack(0.466),
		attack_04 = melee_attack(0.566),
		attack_down_01 = melee_attack(0.7),
		attack_reach_up = melee_attack(0.766),
		lunge_attack = melee_attack(1.111),
		attack_move_01 = melee_attack(0.963),
		attack_move_combo_01_fast = combo(0.667, 1.357, 1.429, 2.119, 2.167, 2.881, 2.952),
		attack_move_combo_08_fast = combo(0.5, 1.194, 1.25, 2.167, 2.889),
		attack_move_combo_04_fast = combo(0.472, 0.806, 1.25, 1.278, 1.972, 2.583),	
	},
}	

local FLAMER = {	
	setting = "dodge_mundane",
	timing = "timing_mundane",
	max_distance = 6,
	min_facing_dot = 0.5,
	events = {
		attack_push_kick_01 = melee_attack(0.395),	
	},
}	

local GRENADIER = {	
	setting = "dodge_mundane",
	timing = "timing_mundane",
	max_distance = 6,
	min_facing_dot = 0.5,
	events = {
		attack_kick_01 = melee_attack(0.694),
		attack_kick_02 = melee_attack(0.444),	
	},
}	

local GUNNER_UNIT = {	
	setting = "dodge_mundane",
	timing = "timing_mundane",
	max_distance = 6,
	min_facing_dot = 0.5,
	events = {
		attack_pommel_01 = melee_attack(0.518),
		attack_push_kick_01 = melee_attack(0.765),
		attack_bayonet_01 = melee_attack(0.574),
		attack_bayonet_02 = melee_attack(0.758),
		attack_bayonet_04 = melee_attack(1.222),
		attack_bayonet_05 = melee_attack(1.333),
	},
}	

local MELEE_GOON = {	
	setting = "dodge_mundane",
	timing = "timing_mundane",
	max_distance = 9,
	min_facing_dot = 0.5,
	events = {
		attack_04 = melee_attack(0.765),
		attack_05 = melee_attack(0.814),
		attack_06 = melee_attack(0.712),
		attack_07 = melee_attack(0.7),
		attack_down_01 = melee_attack(1.333),
		attack_reach_up = melee_attack(1.179),
		attack_move_01 = melee_attack(0.938),
		attack_move_02 = melee_attack(1.111),
		attack_move_03 = melee_attack(1.111),
		attack_move_04 = melee_attack(1.061),
		attack_run_01 = melee_attack(0.733),
		attack_run_02 = melee_attack(1.566),
		attack_run_03 = melee_attack(1.5),
	},
}	
	
local VANGUARD = {	
	setting = "dodge_mundane",
	timing = "timing_mundane",
	max_distance = 9,
	min_facing_dot = 0.5,
	events = {
		attack_01 = melee_attack(1.594),
		attack_02 = melee_attack(1.594),
		attack_06 = melee_attack(0.898),
		attack_07 = melee_attack(0.7),
		attack_down_01 = melee_attack(1.333),
		attack_reach_up = melee_attack(1.333),
		attack_move_01 = melee_attack(1.101),
		attack_move_02 = melee_attack(1.304),
		attack_move_03 = melee_attack(1.304),
		attack_move_04 = melee_attack(1.246),
		attack_run_01 = melee_attack(0.733),
		attack_run_02 = melee_attack(1.566),
		attack_run_03 = melee_attack(1.5),
	
	},
}	

local PLASMA_GUNNER = {	
	setting = "dodge_mundane",
	timing = "timing_mundane",
	max_distance = 8,
	min_facing_dot = 0.5,
	events = {
		attack_04 = melee_attack(0.765),
		attack_05 = melee_attack(0.814),
		attack_06 = melee_attack(0.712),
		attack_07 = melee_attack(0.7),
		attack_down_01 = melee_attack(1.333),
		attack_reach_up = melee_attack(1.179),
		attack_move_01 = melee_attack(0.938),
		attack_move_02 = melee_attack(1.111),
		attack_move_03 = melee_attack(1.111),
		attack_move_04 = melee_attack(1.061),
	},
}	

local RADIO_OPERATOR = {	
	setting = "dodge_mundane",
	timing = "timing_mundane",
	max_distance = 6,
	min_facing_dot = 0.5,
	events = {
		attack_pommel_01 = melee_attack(0.518),
		attack_push_kick_01 = melee_attack(0.765),	
	},
}	

local RIFLEMAN = {	
	setting = "dodge_mundane",
	timing = "timing_mundane",
	max_distance = 6,
	min_facing_dot = 0.5,
	events = {
		bayonet_attack_stab = melee_attack(0.488),
		bayonet_attack_stab_02 = melee_attack(1.222),
		bayonet_attack_sweep = melee_attack(0.689),
		bayonet_attack_sweep_02 = melee_attack(1.4),
		bayonet_charge_hit = melee_attack(0.466),
		bayonet_charge_hit_02 = melee_attack(0.722),
		bayonet_charge_hit_03 = melee_attack(0.666),
		bayonet_charge_hit_04 = melee_attack(1.388),
		bayonet_charge_hit_05 = melee_attack(1.222),
	},
}	

local SNIPER_UNIT = {	
	setting = "dodge_mundane",
	timing = "timing_mundane",
	max_distance = 6,
	min_facing_dot = 0.5,
	events = {
		attack_kick_01 = melee_attack(0.666),
		attack_pommel_01 = melee_attack(0.518),	
	},
}	
--]]


local THREATS = {
	renegade_netgunner = NET,
	renegade_captain = NET,
	cultist_captain = NET,
	cultist_mutant = MUTANT,
	cultist_mutant_mutator = MUTANT,
	chaos_hound = HOUND,
	chaos_armored_hound = HOUND,
	chaos_hound_mutator = HOUND,
	chaos_beast_of_nurgle = BEAST_OF_NURGLE,
	chaos_spawn = CHAOS_SPAWN,
	chaos_ogryn_executor = CRUSHER,
	renegade_executor = MAULER,
	chaos_ogryn_bulwark = BULWARK,
	chaos_ogryn_houndmaster = PACK_MASTER,
	chaos_daemonhost = DAEMONHOST,
	chaos_mutator_daemonhost = DAEMONHOST,
	chaos_daemonhost_torment = DAEMONHOST,
	chaos_plague_ogryn = PLAGUE_OGRYN,
	renegade_twin_captain_two = KARNAK_DASH,
	chaos_poxwalker_bomber = POXBURSTER,
	
	-- mogistink adds - TESTED OK
	chaos_poxwalker = POXWALKER,
	chaos_lesser_mutated_poxwalker = POXWALKER,
	chaos_mutated_poxwalker = POXWALKER,
	chaos_armored_infected = INFECTED,
	chaos_newly_infected = INFECTED,
	chaos_ogryn_gunner = OGRYN_GUNNER,

	cultist_assault = ASSAULT,
	cultist_berzerker = BERZERKER,
	cultist_flamer = FLAMER,
	cultist_grenadier = GRENADIER,
	cultist_gunner = GUNNER_UNIT,
	cultist_melee = MELEE_GOON,
	cultist_shocktrooper = MELEE_GOON,
	cultist_vanguard = VANGUARD,	
	
	renegade_assault = ASSAULT,
	renegade_berzerker = BERZERKER,
	renegade_flamer = FLAMER,
	renegade_flamer_mutator = FLAMER,
	renegade_grenadier = GRENADIER,
	renegade_gunner = GUNNER_UNIT,
	renegade_melee = MELEE_GOON,
	renegade_shocktrooper = MELEE_GOON,
	renegade_vanguard = VANGUARD,
	renegade_plasma_gunner = PLASMA_GUNNER,	
	renegade_radio_operator = RADIO_OPERATOR,	
	renegade_rifleman = RIFLEMAN,	
	renegade_sniper = SNIPER_UNIT,	
	-- renegade_wizard NOT INCLUDED
	--]]
}

-- Every threat, for the settings (the shots aren't keyed by breed).
local ALL_THREATS = { SNIPER_SHOT, CAPTAIN_PLASMA }
 
for _, threat in pairs(THREATS) do
	ALL_THREATS[#ALL_THREATS + 1] = threat
end
 
local TIMING_SETTINGS = {
	"timing_nets",
	"timing_mutant",
	"timing_hounds",
	"timing_beast",
	"timing_chaos_spawn",
	"timing_heavy_melee",
	"timing_shots",
	"timing_karnak_dash",
	"timing_poxburster",
	
	-- mogistink add - TESTED OK
	"timing_mundane",
	
}
 
-- Character states that check for a dodge. From sprinting, stop the sprint first.
local DODGE_FROM_STATES = {
	walking = true,
	sprinting = true,
}
 
-- States a hit or a grab puts us in. With debug messages on they are logged with the last attack seen, so
-- the log shows what got through.
local HIT_STATES = {
	stunned = true,
	knocked_down = true,
	catapulted = true,
	pounced = true,
	netted = true,
	grabbed = true,
	consumed = true,
	mutant_charged = true,
	warp_grabbed = true,
}
local HIT_REPORT_WINDOW = 3
 
local REQUEST_TIMEOUT = 0.25 -- give up if the dodge hasn't started by then (cooldown, blocked, ...)
local PENDING_LIFETIME = 0.4 -- drop a scheduled dodge this long after its time
local DUPLICATE_WINDOW = 0.2
local WALL_CHECK_DISTANCE = 1.6
local WALK_BACK_MARGIN = 0.1 -- hold back walking back in a little longer than the attack lasts
local HOLD_MARGIN = 0.05 -- combo hits: keep moving this long past the hit
-- Ground checks along the dodge: a dodge covers 2-3 m (Ogryn 3, Psyker/Arbites/Skitarii 2), plus the slide
-- after it. Each ray starts this far above our feet and looks down.
local LEDGE_PROBES = { 1, 2, 3 }
local LEDGE_RAY_START = 1
local MOVE_ACTIONS = { move_forward = true, move_backward = true, move_left = true, move_right = true }


local settings = {}
local active = true
-- Scheduled dodges: { unit or source (x, y, z), fire_t, drop_t, style, label, needs_alive, hold_until,
-- danger_until, chain, hit_until, trigger_distance, hold_for, danger_for }
local pending = {}
local request = nil -- dodge input currently being faked: { right, left, back, expire_t, label, world_x, world_y, ... }
local no_return = nil -- after a dodge: { world_x, world_y, local_x, local_y, until_t }, the way back in
local last_event = {} -- unit -> { name, t }, ignores the same event reported twice
local event_names_by_breed = {} -- breed name -> { [event index] = event name }
local round_trip, next_round_trip_t = 0, 0
local last_state = nil -- our character state last frame
local last_attack = nil -- { label, t }: the last attack event in range, for the debug hit report
 
local function refresh_settings()
	for i = 1, #ALL_THREATS do
		local threat = ALL_THREATS[i]
 
		settings[threat.setting] = mod:get(threat.setting)
 
		for _, attack in pairs(threat.events) do
			if attack.setting then
				settings[attack.setting] = mod:get(attack.setting)
			end
		end
	end
	for i = 1, #TIMING_SETTINGS do
		local id = TIMING_SETTINGS[i]
 
		settings[id] = (mod:get(id) or 0) / 1000
	end
	settings.min_windup = mod:get("min_windup") or 0
	settings.save_dodges = mod:get("save_dodges") or 0
	settings.only_when_targeted = mod:get("only_when_targeted")
	settings.timing_offset = (mod:get("timing_offset_ms") or 0) / 1000
	settings.dodge_direction = mod:get("dodge_direction") or "movement"
	settings.no_walk_back = mod:get("no_walk_back")
	settings.ledge_check = mod:get("ledge_check")
	settings.ledge_max_drop = mod:get("ledge_max_drop") or 4
	settings.unseen_angle = mod:get("unseen_angle") or 0
	settings.debug = mod:get("debug_log")
	
	-- mogistink add - TESTED OK
	--[
	settings.dodge_mundane = mod:get("dodge_mundane")
	settings.save_mundane_dodges = mod:get("save_mundane_dodges") or 1
	settings.mundane_dodge_min_time = mod:get("mundane_dodge_min_time") or 0
	settings.mundane_active_Veteran = mod:get("mundane_active_Veteran")
	settings.mundane_active_Zealot = mod:get("mundane_active_Zealot")
	settings.mundane_active_Ogryn = mod:get("mundane_active_Ogryn")
	settings.mundane_active_Psyker = mod:get("mundane_active_Psyker")
	settings.mundane_active_HiveScum = mod:get("mundane_active_HiveScum")
	settings.mundane_active_Arbiter = mod:get("mundane_active_Arbiter")
	settings.mundane_active_Skitarius = mod:get("mundane_active_Skitarius")
	--]]
	
	
end

-- mogistink add
--[
local last_mundane_dodge = 0
--]]

refresh_settings()
 
mod.on_setting_changed = function()
	refresh_settings()
end
 
local function debug(fmt, ...)
	if settings.debug then
		-- DMF runs echo text through string.format again; pass it as an argument so a % in it can't break.
		mod:echo("%s", "[AutoDodge] " .. string.format(fmt, ...))
	end
end
 
mod.toggle_enabled = function()
	active = not active
	pending, request, no_return = {}, nil, nil
	mod:notify(mod:localize(active and "notify_on" or "notify_off"))
end

local function gameplay_time()
	local time_manager = Managers.time
 
	return time_manager and time_manager:has_timer("gameplay") and time_manager:time("gameplay")
end 
-- local_player() crashes the engine (null pointer in Network.peer_id) before the network is up, e.g.
-- at startup, so always use the safe variant.
local function local_player_unit()
	local player = Managers.player and Managers.player:local_player_safe(1)
	local unit = player and player.player_unit
 
	if unit and Unit.alive(unit) then
	
		-- mogistink add - TESTED OK
		--[
		local profile = player:profile()
		if profile and profile.archetype then
			local class_name = profile.archetype.name
			if class_name == "veteran" then
				archetype = "veteran"
			elseif class_name == "zealot" then
				archetype = "zealot"
			elseif class_name == "ogryn" then
				archetype = "ogryn"
			elseif class_name == "psyker" then
				archetype = "psyker"
			elseif class_name == "broker" then
				archetype = "hivescum"
			elseif class_name == "adamant" then
				archetype = "arbiter"
			elseif class_name == "cryptic" then
				archetype = "skitarius"
			else
				debug("class detected as: %s", class_name)
			end
		end
		--]]
			
		return unit
	end
end
 
local function breed_name_of(unit)
	local unit_data_extension = ScriptUnit.has_extension(unit, "unit_data_system")
	local breed = unit_data_extension and unit_data_extension:breed()
 
	return breed and breed.name
end
 
-- Round-trip time to the server in seconds, refreshed once a second. 0 when we are the server.
local function server_round_trip(t)
	if t >= next_round_trip_t then
		next_round_trip_t = t + 1
 
		local ok, value = pcall(function()
			local connection = Managers.connection
 
			if connection and connection:is_client() then
				return Network.ping(connection:host())
			end
 
			return 0
		end)
 
		round_trip = ok and value or 0
	end
 
	return round_trip
end
 
-- The server replicates each enemy's current target as the game object field "target_unit_id".
local function targets_me(enemy_unit, player_unit)
	local ok, target_unit = pcall(function()
		local unit_spawner = Managers.state.unit_spawner
		local game_object_id = unit_spawner:game_object_id(enemy_unit)
 
		if not game_object_id then
			return nil
		end
 
		local game_session = Managers.state.game_session:game_session()
		local target_unit_id = GameSession.game_object_field(game_session, game_object_id, "target_unit_id")
 
		if not target_unit_id or target_unit_id == NetworkConstants.invalid_game_object_id then
			return nil
		end
 
		return unit_spawner:unit(target_unit_id)
	end)
 
	return ok and target_unit == player_unit
end
 
-- On a client the event arrives as an index into the unit's animation state machine. Build an
-- index -> name table per breed for the events we care about.
local function event_name_from_index(unit, breed_name, threat, event_index)
	local names = event_names_by_breed[breed_name]
 
	if not names then
		names = {}
 
		for event_name in pairs(threat.events) do
			local ok, index = pcall(Unit.index_by_animation_event, unit, event_name)
 
			if ok and index then
				names[index] = event_name
			end
		end
 
		if next(names) == nil then
			return nil -- state machine not ready yet, try again next event
		end
 
		event_names_by_breed[breed_name] = names
	end
 
	return names[event_index]
end
 
local function flat_normalized(x, y)
	local length = math_sqrt(x * x + y * y)
 
	if length < 0.001 then
		return nil
	end
 
	return x / length, y / length
end
 
local function is_facing(unit, enemy_position, player_position, min_dot)
	local forward = Quaternion.forward(Unit.world_rotation(unit, 1))
	local forward_x, forward_y = flat_normalized(forward.x, forward.y)
	local to_x, to_y = flat_normalized(player_position.x - enemy_position.x, player_position.y - enemy_position.y)
 
	if not forward_x or not to_x then
		return true
	end
 
	return forward_x * to_x + forward_y * to_y >= min_dot
end

-- An attack started. unit is the enemy. A shot spotted only by its sound (a client hears the sniper's flash,
-- which the server sends to the targeted player alone) has no unit: source is its { x, y, z } instead, and
-- targeted is true.
local function on_attack_event(unit, breed_name, threat, event_name, source, targeted)
	local attack = threat.events[event_name]
 
	if not attack or not active or not settings[attack.setting or threat.setting] then
		return
	end
	
	local t = gameplay_time()
	local player_unit = t and local_player_unit()
 
	if not player_unit or unit and not Unit.alive(unit) then
		return
	end

	-- mogistink add
	--[
	local attack_mundane_check = threat.setting
	if attack_mundane_check == "dodge_mundane" then
		if not settings.dodge_mundane then
			debug("Mundane attack detected, mundane dodges being ignored due to feature being turned off")
			return
		end
		if (last_mundane_dodge + settings.mundane_dodge_min_time/1000 > t) then
			debug("Mundane attack detected, ignored due to timing setting/attack too soon since previous mundane dodge")
			return
		else debug("Mundane attack detected, responding due to timing setting")
		end
		if ((archetype == "veteran" and not settings.mundane_active_Veteran) or
			(archetype == "zealot" and not settings.mundane_active_Zealot) or
			(archetype == "ogryn" and not settings.mundane_active_Ogryn) or
			(archetype == "psyker" and not settings.mundane_active_Psyker) or
			(archetype == "hivescum" and not settings.mundane_active_HiveScum) or
			(archetype == "arbiter" and not settings.mundane_active_Arbiter) or
			(archetype == "skitarius" and not settings.mundane_active_Skitarius))
		then
			debug("Mundane attack detected, class detected as: %s and being ignored", archetype)
			return
		end
	end
	--]]
 
	
	local enemy_position = unit and Unit.world_position(unit, 1) or Vector3(source.x, source.y, source.z)
	local player_position = Unit.world_position(player_unit, 1)
	local key = unit or threat
	local previous = last_event[key]
 
	if previous and previous.name == event_name and t - previous.t < DUPLICATE_WINDOW then
		return
	end
 
	last_event[key] = { name = event_name, t = t }
 
	local distance = Vector3.distance(enemy_position, player_position)
 
	if distance > (attack.max_distance or threat.max_distance) then
		return
	end
 
	last_attack = { label = breed_name .. " " .. event_name, t = t }
 
	if unit and threat.min_facing_dot and not attack.ignore_facing and not is_facing(unit, enemy_position, player_position, threat.min_facing_dot) then
		debug("%s %s: not facing me", breed_name, event_name)
 
		return
	end
 
	if settings.only_when_targeted and not targeted and not targets_me(unit, player_unit) then
		debug("%s %s: not aimed at me", breed_name, event_name)
 
		return
	end

 
	local rtt = server_round_trip(t)
	-- Distance-triggered dodges (charges) don't use the timing sliders.
	local timing = attack.trigger_distance and 0 or settings.timing_offset + (settings[attack.timing or threat.timing] or 0)
	local hits = attack.hits or { attack }
	local chain = #hits > 1 and {} or nil -- shared by a combo's hits: { sense, world_x, world_y } of the last dodge
	local stored_source = not unit and { x = enemy_position.x, y = enemy_position.y, z = enemy_position.z } or nil
 
	for i = 1, #hits do
		local hit = hits[i]
		local label = #hits > 1 and string.format("%s %s hit %d", breed_name, event_name, i) or breed_name .. " " .. event_name
 
		if hit.wind_up and hit.wind_up + 0.001 < settings.min_windup then
			debug("%s: %.2f s wind-up, shorter than the setting", label, hit.wind_up)
		else
			local delay = math_max(0, hit.server_delay - rtt)
			local fire_t = math_max(t, t + delay + timing)
 
			pending[#pending + 1] = {
				unit = unit,
				source = stored_source,
				fire_t = fire_t,
				drop_t = fire_t + (hit.watch_for or PENDING_LIFETIME),
				style = hit.style,
				label = label,
				needs_alive = unit ~= nil and hit.server_delay > 0,
				hold_until = hit.hold_move and t + hit.hold_move,
				-- Our input reaches the server half a round trip late and the event reached us half a round
				-- trip late, so the attack is over for inputs the player sends after this.
				danger_until = hit.danger_end and t + math_max(0, hit.danger_end - rtt) + WALK_BACK_MARGIN,
				chain = chain,
				hit_until = hit.hit and t + math_max(0, hit.hit - rtt),
				-- Charges: dodge once the enemy is this close, then hold and guard from that moment.
				trigger_distance = hit.trigger_distance,
				hold_for = hit.hold_for,
				danger_for = hit.danger_for,
				
				-- mogistink add - TESTED OK
				setting = threat.setting,
			}
 
			if hit.trigger_distance then
				debug("%s at %.1f m, dodging once it is within %.1f m", label, distance, hit.trigger_distance)
			else
				debug("%s at %.1f m, dodging in %.0f ms", label, distance, (fire_t - t) * 1000)
			end
		end
	end
end
 
-- Dodge.check only accepts directions that aren't forward. Forward-ish directions become a pure
-- sideways dodge (what the game itself does for forward diagonals).
local function valid_local_direction(local_x, local_y)
	if local_y > 0.05 then
		if local_x > 0.01 then
			return 1, 0
		elseif local_x < -0.01 then
			return -1, 0
		end
 
		return nil
	end
 
	return flat_normalized(local_x, math_min(local_y, 0))
end
 
-- Returns whether a wall is within WALL_CHECK_DISTANCE, and how far.
local function wall_in_the_way(physics_world, origin, world_x, world_y)
	local hit, _, distance = PhysicsWorld.raycast(physics_world, origin, Vector3(world_x, world_y, 0), WALL_CHECK_DISTANCE, "closest", "types", "statics", "collision_filter", "filter_player_mover")
 
	return hit, distance
end
 
-- True if the ground somewhere along the dodge is further down than the biggest safe drop. Points behind
-- a wall are skipped: the dodge stops at the wall.
local function drop_in_the_way(physics_world, feet, world_x, world_y, wall_distance)
	local down = Vector3(0, 0, -1)
 
	for i = 1, #LEDGE_PROBES do
		local distance = LEDGE_PROBES[i]
 
		if wall_distance and distance > wall_distance - 0.3 then
			break
		end
 
		local from = Vector3(feet.x + world_x * distance, feet.y + world_y * distance, feet.z + LEDGE_RAY_START)
		local hit = PhysicsWorld.raycast(physics_world, from, down, LEDGE_RAY_START + settings.ledge_max_drop, "closest", "types", "statics", "collision_filter", "filter_player_mover")
 
		if not hit then
			return true
		end
	end
 
	return false
end
 
-- Flat forward and right of where the player looks.
local function player_axes(unit_data_extension)
	local rotation = unit_data_extension:read_component("first_person").rotation
	local forward, right = Quaternion.forward(rotation), Quaternion.right(rotation)
	local forward_x, forward_y = flat_normalized(forward.x, forward.y)
	local right_x, right_y = flat_normalized(right.x, right.y)
 
	if not forward_x or not right_x then
		return nil
	end
 
	return forward_x, forward_y, right_x, right_y
end
 
-- The movement keys the player is pressing (x = right, y = forward). Read through InputService._get, which
-- passes through our hook: no dodge input is being faked while a direction is chosen.
local function movement_input()
	local ok, x, y = pcall(function()
		local service = Managers.input:get_input_service("Ingame")
 
		return service:_get("move_right") - service:_get("move_left"), service:_get("move_forward") - service:_get("move_backward")
	end)
 
	if ok and type(x) == "number" and type(y) == "number" then
		return x, y
	end
 
	return 0, 0
end
 
-- Where a scheduled dodge's attacker is now, or nil if it's gone.
local function entry_position(entry)
	local unit = entry.unit
 
	if unit then
		return Unit.alive(unit) and Unit.world_position(unit, 1) or nil
	end
 
	local source = entry.source
 
	return Vector3(source.x, source.y, source.z)
end
 
-- True if the enemy is within the "leave attacks I can see to me" angle around where the player looks.
local function in_view(player_unit, enemy_position, angle)
	local unit_data_extension = ScriptUnit.has_extension(player_unit, "unit_data_system")
 
	if not unit_data_extension then
		return false
	end
 
	local forward_x, forward_y = player_axes(unit_data_extension)
 
	if not forward_x then
		return false
	end
 
	local player_position = Unit.world_position(player_unit, 1)
	local to_x, to_y = flat_normalized(enemy_position.x - player_position.x, enemy_position.y - player_position.y)
 
	if not to_x then
		return true
	end
 
	local dot = math_max(-1, math_min(1, forward_x * to_x + forward_y * to_y))
 
	return math_deg(math_acos(dot)) <= angle / 2
end
 
-- Returns the dodge direction in the player's local frame (x = right, y = forward) and in the world, and
-- which way it circles the enemy (sense 1 or -1, 0 straight away), or nil and a reason. With sense given
-- (later hits of a combo), the side circling that way comes first.
-- Positions come from Unit.world_position, not POSITION_LOOKUP: the lookup holds temporary vectors that are
-- only valid inside the game's own update, and read from mod.update they are already invalid.
local function choose_dodge_direction(player_unit, enemy_position, style, sense)
	local unit_data_extension = ScriptUnit.has_extension(player_unit, "unit_data_system")
 
	if not unit_data_extension then
		return nil
	end
 
	local player_position = Unit.world_position(player_unit, 1)
 
	local forward_x, forward_y, right_x, right_y = player_axes(unit_data_extension)
 
	if not forward_x then
		return nil
	end
 
	local away_x, away_y = flat_normalized(player_position.x - enemy_position.x, player_position.y - enemy_position.y)
 
	if not away_x then
		away_x, away_y = -forward_x, -forward_y
	end
 
	local candidates
 
	if style == "away" then
		candidates = { { away_x, away_y, 0 }, { -away_y, away_x, 1 }, { away_y, -away_x, -1 } }
	else
		candidates = { { -away_y, away_x, 1 }, { away_y, -away_x, -1 } }
	end
 
	local options = {}
 
	for i = 1, #candidates do
		local world_x, world_y = candidates[i][1], candidates[i][2]
		local local_x, local_y = valid_local_direction(world_x * right_x + world_y * right_y, world_x * forward_x + world_y * forward_y)
 
		if local_x then
			options[#options + 1] = { x = local_x, y = local_y, sense = candidates[i][3] }
		end
	end
 
	if #options == 0 then
		return nil
	end
 
	-- Sideways: prefer the side that dodges backwards rather than straight sideways, or the side closest to
	-- the keys the player is pressing. "away" (Beast of Nurgle) always tries straight away first. "charge"
	-- takes the side against the keys: a charger aims half a second ahead of where the player is walking.
	if style ~= "away" and #options == 2 then
		local prefer_second = options[2].y < options[1].y
 
		if sense then
			prefer_second = options[2].sense == sense
		elseif style == "charge" or settings.dodge_direction == "movement" then
			local move_x, move_y = movement_input()
 
			if move_x * move_x + move_y * move_y > 0.04 then
				local first = options[1].x * move_x + options[1].y * move_y
				local second = options[2].x * move_x + options[2].y * move_y
 
				if math_abs(first - second) > 0.01 then
					prefer_second = (second > first) ~= (style == "charge")
				end
			end
		end
 
		if prefer_second then
			options[1], options[2] = options[2], options[1]
		end
	end
 
	for i = 1, #options do
		local option = options[i]
 
		option.world_x = option.x * right_x + option.y * forward_x
		option.world_y = option.x * right_y + option.y * forward_y
	end
 
	local world = Managers.world and Managers.world:world("level_world")
	local physics_world = world and World.physics_world(world)
 
	if not physics_world then
		return options[1].x, options[1].y, options[1].world_x, options[1].world_y, options[1].sense
	end
 
	-- First choice: no wall and no drop. Then a side with a wall (the dodge is just shorter). Never a drop.
	local origin = player_position + Vector3(0, 0, 0.6)
	local fallback
 
	for i = 1, #options do
		local option = options[i]
		local wall, wall_distance = wall_in_the_way(physics_world, origin, option.world_x, option.world_y)
		local drop = settings.ledge_check and drop_in_the_way(physics_world, player_position, option.world_x, option.world_y, wall and wall_distance)
 
		if not drop then
			if not wall then
				return option.x, option.y, option.world_x, option.world_y, option.sense
			end
 
			fallback = fallback or option
		end
	end
 
	if fallback then
		return fallback.x, fallback.y, fallback.world_x, fallback.world_y, fallback.sense
	end
 
	return nil, "ledge"
end
 
-- request.dodge_started: the dodge has begun, so stop pressing dodge. Movement stays faked until
-- hold_until (if set), then the request ends. Once the dodge runs, a hold keeps the world direction while
-- the player turns.
local function start_request(local_x, local_y, world_x, world_y, t, entry)
	request = {
		right = math_max(local_x, 0),
		left = math_max(-local_x, 0),
		back = math_max(-local_y, 0),
		world_x = world_x,
		world_y = world_y,
		expire_t = t + REQUEST_TIMEOUT,
		hold_until = entry.hold_until,
		hold_in_world = entry.hold_until ~= nil,
		danger_until = entry.danger_until,
		dodge_started = false,
		label = entry.label,
	}
	
	-- mogistink add
	last_mundane_dodge = t
	
end
 
-- How many full-length ("effective") dodges are left before they get shorter, like the HUD's dodge
-- counter (hud_element_dodge_counter.lua). nil if it can't be read.
local DodgeUtility = nil
 
local function effective_dodges_left(player_unit, unit_data_extension)
	local ok, left = pcall(function()
		DodgeUtility = DodgeUtility or require("scripts/extension_systems/character_state_machine/character_states/utilities/dodge")
 
		local num_effective = DodgeUtility.num_effective_dodges(player_unit)
		local used = DodgeUtility.effective_dodges_have_reset(unit_data_extension) and 0 or unit_data_extension:read_component("dodge_character_state").consecutive_dodges
 
		return math_floor(num_effective - used)
	end)
 
	return ok and type(left) == "number" and left or nil
end
 
-- A hold that keeps walking in a world direction: the keys follow as the player turns.
local function update_hold_move(unit_data_extension)
	local forward_x, forward_y, right_x, right_y = player_axes(unit_data_extension)
 
	if not forward_x then
		return
	end
 
	local x = request.world_x * right_x + request.world_y * right_y
	local y = request.world_x * forward_x + request.world_y * forward_y
 
	request.right, request.left = math_max(x, 0), math_max(-x, 0)
	request.forward, request.back = math_max(y, 0), math_max(-y, 0)
end
 
-- A combo hit that comes while the last dodge is still running: no new dodge, keep moving the same way.
local function start_hold(world_x, world_y, until_t, entry, unit_data_extension)
	request = {
		right = 0,
		left = 0,
		back = 0,
		forward = 0,
		world_x = world_x,
		world_y = world_y,
		hold_until = until_t,
		hold_in_world = true,
		dodge_started = true,
		label = entry.label,
	}
 
	update_hold_move(unit_data_extension)
	
end
 
-- The way back in, in the player's current local frame (the player keeps turning).
local function update_no_return(unit_data_extension)
	local forward_x, forward_y, right_x, right_y = player_axes(unit_data_extension)
 
	if not forward_x then
		return
	end
 
	no_return.local_x = no_return.world_x * right_x + no_return.world_y * right_y
	no_return.local_y = no_return.world_x * forward_x + no_return.world_y * forward_y
end
 
mod.update = function(dt)
	if not active then
		return
	end
 
	local t = gameplay_time()
	local player_unit = t and local_player_unit()
 
	if not player_unit then
		if request or no_return or #pending > 0 then
			pending, request, no_return = {}, nil, nil
		end
 
		return
	end
 
	local unit_data_extension = ScriptUnit.has_extension(player_unit, "unit_data_system")
	local state_name = unit_data_extension and unit_data_extension:read_component("character_state").state_name
 
	if state_name ~= last_state then
		if HIT_STATES[state_name] then
			if last_attack and t - last_attack.t < HIT_REPORT_WINDOW then
				debug("now %s, last attack nearby: %s (%.1f s ago)", state_name, last_attack.label, t - last_attack.t)
			else
				debug("now %s", state_name)
			end
		end
 
		last_state = state_name
	end
 
	if no_return then
		if t > no_return.until_t or not unit_data_extension then
			no_return = nil
		else
			update_no_return(unit_data_extension)
		end
	end
 
	if request then
		-- Not before the dodge has started: a turned direction could point forward, and the game refuses
		-- forward dodges.
		if request.hold_in_world and request.dodge_started and unit_data_extension then
			update_hold_move(unit_data_extension)
		end
 
		if not request.dodge_started then
			if state_name == "dodging" then
				request.dodge_started = true
 
				if settings.no_walk_back and request.danger_until and unit_data_extension then
					no_return = { world_x = -request.world_x, world_y = -request.world_y, until_t = request.danger_until }
 
					update_no_return(unit_data_extension)
				end
 
				debug("dodged (%s)", request.label)
			elseif t > request.expire_t then
				debug("couldn't dodge from state %s (%s)", tostring(state_name), request.label)
 
				request = nil
 
				return
			end
		end
 
		if request.dodge_started and not (request.hold_until and t < request.hold_until) then
			request = nil
		end
 
		return
	end
 
	local player_position = #pending > 0 and Unit.world_position(player_unit, 1)
 
	for i = #pending, 1, -1 do
		local entry = pending[i]
		local enemy_position = entry_position(entry)
		local too_far = entry.trigger_distance and enemy_position and Vector3.distance(enemy_position, player_position) > entry.trigger_distance
		
		if t > entry.drop_t or not enemy_position then
			table_remove(pending, i)
		elseif t >= entry.fire_t and not too_far then
			table_remove(pending, i)
 
			if entry.trigger_distance then
				entry.hold_until = entry.hold_for and t + entry.hold_for
				entry.danger_until = entry.danger_for and t + entry.danger_for
			end
 
			if entry.needs_alive and not HEALTH_ALIVE[entry.unit] then
				debug("%s died before attacking", entry.label)
			elseif state_name == "dodging" then
				local chain = entry.chain
 
				if chain and chain.world_x and entry.hit_until and t < entry.hit_until and unit_data_extension then
					start_hold(chain.world_x, chain.world_y, entry.hit_until + HOLD_MARGIN, entry, unit_data_extension)
					debug("still dodging, moving on until the hit (%s)", entry.label)
 
					break
				end
 
				debug("already dodging (%s)", entry.label)
			elseif settings.unseen_angle > 0 and in_view(player_unit, enemy_position, settings.unseen_angle) then
				debug("%s is in view, leaving it to you", entry.label)
			
			-- mogistink add - TESTED OK
			--[
			elseif settings.save_mundane_dodges > 0 and unit_data_extension and (effective_dodges_left(player_unit, unit_data_extension) or math_huge) <= settings.save_mundane_dodges and entry.setting == "dodge_mundane" then
				debug("mundane dodge; keeping your last %d dodge(s) (%s)", settings.save_mundane_dodges, entry.label)
			--]]
			
			elseif settings.save_dodges > 0 and unit_data_extension and (effective_dodges_left(player_unit, unit_data_extension) or math_huge) <= settings.save_dodges then
				debug("keeping your last %d dodge(s) (%s)", settings.save_dodges, entry.label)
			elseif DODGE_FROM_STATES[state_name] then
				local chain = entry.chain
				local local_x, local_y, world_x, world_y, sense = choose_dodge_direction(player_unit, enemy_position, entry.style, chain and chain.sense)
 
				if world_x then
					start_request(local_x, local_y, world_x, world_y, t, entry)
 
					if chain then
						chain.sense, chain.world_x, chain.world_y = sense, world_x, world_y
					end
 
					break
				elseif local_y == "ledge" then
					debug("drop on every side, not dodging (%s)", entry.label)
				end
			else
				debug("can't dodge from state %s (%s)", tostring(state_name), entry.label)
			end
		end
	end
end
 
local function axis(func, service, action_name)
	local value = func(service, action_name)
 
	if type(value) == "number" then
		return value
	end
 
	return value and 1 or 0
end
 
-- After a dodge: the player's movement minus any part of it that leads back where the player dodged from. The game
-- builds the move vector as (right - left, forward - backward).
local function guarded_move(func, service, action_name, guard)
	local x = axis(func, service, "move_right") - axis(func, service, "move_left")
	local y = axis(func, service, "move_forward") - axis(func, service, "move_backward")
	local back_in = x * guard.local_x + y * guard.local_y
 
	if back_in > 0 then
		x, y = x - back_in * guard.local_x, y - back_in * guard.local_y
	end
 
	if action_name == "move_right" then
		return math_max(x, 0)
	elseif action_name == "move_left" then
		return math_max(-x, 0)
	elseif action_name == "move_forward" then
		return math_max(y, 0)
	end
 
	return math_max(-y, 0)
end
 
-- Faked input while a dodge is requested. Gameplay reads inputs through InputService._get.
mod:hook("InputService", "_get", function(func, self, action_name)
	local current = request
 
	if self.type ~= "Ingame" then
		return func(self, action_name)
	end
 
	if not current then
		local guard = no_return
 
		if guard and guard.local_x and MOVE_ACTIONS[action_name] then
			return guarded_move(func, self, action_name, guard)
		end
 
		return func(self, action_name)
	end
 
	if action_name == "dodge" then
		if current.dodge_started then
			return func(self, action_name)
		end
 
		return true
	elseif action_name == "move_forward" then
		return current.forward or 0
	elseif action_name == "move_backward" then
		return current.back
	elseif action_name == "move_left" then
		return current.left
	elseif action_name == "move_right" then
		return current.right
	elseif action_name == "sprint" or action_name == "sprinting" then
		return false
	end
 
	return func(self, action_name)
end)
 
-- Client: the server sends enemy animation events as an index.
mod:hook_safe("AnimationSystem", "rpc_minion_anim_event", function(self, channel_id, unit_id, event_index)
	local unit_spawner = Managers.state.unit_spawner
	local unit = unit_spawner and unit_spawner:unit(unit_id)
 
	if not unit then
		return
	end
 
	local breed_name = breed_name_of(unit)
	local threat = breed_name and THREATS[breed_name]
 
	if not threat then
		return
	end
 
	local event_name = event_name_from_index(unit, breed_name, threat, event_index)
 
	if event_name then
		on_attack_event(unit, breed_name, threat, event_name)
	end
end)
 
-- Solo and the Psykhanium: our own game is the server and plays events by name.
mod:hook_safe("MinionAnimationExtension", "anim_event", function(self, event_name)
	if not self._is_server then
		return
	end
 
	local unit = self._unit
	local breed_name = breed_name_of(unit)
	local threat = breed_name and THREATS[breed_name]
 
	if threat then
		on_attack_event(unit, breed_name, threat, event_name)
	end
end)
 
-- Sniper scope flash, client: the server sends its sound to the targeted player only, with the scope's
-- position (bt_sniper_shoot_action._update_aiming).
mod:hook_safe("FxSystem", "rpc_trigger_wwise_event", function(self, channel_id, event_id, optional_position)
	if optional_position and NetworkLookup.sound_events[event_id] == SNIPER_FLASH_SOUND then
		local source = { x = optional_position.x, y = optional_position.y, z = optional_position.z }
 
		on_attack_event(nil, "renegade_sniper", SNIPER_SHOT, "scope_flash", source, true)
	end
end)
 
-- Sniper scope flash, solo: our game runs the sniper and sets shoot_at_t when the scope flashes.
local seen_sniper_shots = setmetatable({}, { __mode = "k" })
 
mod:hook_safe("BtSniperShootAction", "_update_aiming", function(self, unit, t, dt, scratchpad)
	local shoot_at_t = scratchpad.shoot_at_t
 
	if shoot_at_t and seen_sniper_shots[scratchpad] ~= shoot_at_t then
		seen_sniper_shots[scratchpad] = shoot_at_t
 
		local player_unit = local_player_unit()
 
		if player_unit and scratchpad.perception_component.target_unit == player_unit then
			on_attack_event(unit, "renegade_sniper", SNIPER_SHOT, "scope_flash", nil, true)
		end
	end
end)
 
-- Captains' plasma pistol: the charge-up glow before each shot. Solo through start_template_effect, as a
-- client through the server's rpc.
local function on_plasma_charge_up(unit)
	local breed_name = unit and Unit.alive(unit) and breed_name_of(unit)
 
	if breed_name then
		on_attack_event(unit, breed_name, CAPTAIN_PLASMA, FAST_PLASMA_BREEDS[breed_name] and "charge_up_fast" or "charge_up")
	end
end
 
mod:hook_safe("FxSystem", "start_template_effect", function(self, template, optional_unit)
	if template and template.name == PLASMA_CHARGE_UP then
		on_plasma_charge_up(optional_unit)
	end
end)
 
mod:hook_safe("FxSystem", "rpc_start_template_effect", function(self, channel_id, buffer_index, template_id, optional_unit_id)
	if optional_unit_id and NetworkLookup.effect_templates[template_id] == PLASMA_CHARGE_UP then
		local unit_spawner = Managers.state.unit_spawner
 
		on_plasma_charge_up(unit_spawner and unit_spawner:unit(optional_unit_id))
	end
end)
 
-- Debug probe, solo only (game runs the charger): what a charge at the player does with the dodge. With debug
-- messages on, logs every change of its state, of "dodge registered" (target_dodged_during_attack) and of
-- "path clear" (navmesh_ray_can_go; without it the charger follows the nav path and forgets the dodge), with
-- its distance to the player and to where it thinks we'll be, and how far its heading is off us.
local probed_charges = setmetatable({}, { __mode = "k" })
 
local function charge_probe_numbers(unit, player_unit, action_data)
	local unit_data_extension = ScriptUnit.has_extension(player_unit, "unit_data_system")
	local velocity = unit_data_extension:read_component("locomotion").velocity_current
	local position = Unit.world_position(unit, 1)
	local player_position = Unit.world_position(player_unit, 1)
	local scale = action_data.target_extrapolation_length_scale or 0.5
	local ahead = Vector3(player_position.x + velocity.x * scale, player_position.y + velocity.y * scale, player_position.z)
	local forward = Quaternion.forward(Unit.local_rotation(unit, 1))
	local forward_x, forward_y = flat_normalized(forward.x, forward.y)
	local to_x, to_y = flat_normalized(player_position.x - position.x, player_position.y - position.y)
	local off_angle = 0
 
	if forward_x and to_x then
		off_angle = math_deg(math_acos(math_max(-1, math_min(1, forward_x * to_x + forward_y * to_y))))
	end
 
	return Vector3.distance(position, player_position), Vector3.distance(position, ahead), off_angle, forward_x, forward_y
end
 
mod:hook_safe("BtChargeAction", "run", function(self, unit, breed, blackboard, scratchpad, action_data)
	if not settings.debug then
		return
	end
 
	local player_unit = local_player_unit()
	local perception_component = scratchpad.perception_component
 
	if not player_unit or not perception_component or perception_component.target_unit ~= player_unit or not Unit.alive(unit) then
		return
	end
 
	local seen = probed_charges[scratchpad]
 
	if not seen then
		seen = {}
		probed_charges[scratchpad] = seen
	end
 
	local state = scratchpad.state
	local dodged = scratchpad.target_dodged_during_attack == true
	local path_clear = scratchpad.navmesh_ray_can_go == true
 
	if state == seen.state and dodged == seen.dodged and path_clear == seen.path_clear then
		return
	end
 
	local newly_dodged = dodged and not seen.dodged
 
	if state == "buildup" then
		seen.lock_x, seen.lock_y = nil, nil -- a new charge (the scratchpad is reused)
	end
 
	seen.state, seen.dodged, seen.path_clear = state, dodged, path_clear
 
	local ok, distance, measured, off_angle, forward_x, forward_y = pcall(charge_probe_numbers, unit, player_unit, action_data)
 
	if not ok then
		return
	end
 
	-- How far it has turned since it registered the dodge (it should hardly turn at all after that).
	local turned = ""
 
	if newly_dodged then
		seen.lock_x, seen.lock_y = forward_x, forward_y
	elseif seen.lock_x and forward_x then
		local dot = math_max(-1, math_min(1, seen.lock_x * forward_x + seen.lock_y * forward_y))
 
		turned = string.format(", turned %.0f deg since the dodge registered", math_deg(math_acos(dot)))
	end
 
	debug("charge probe: %s, dodge registered %s, path clear %s; %.1f m from me, %.1f m from where it thinks I'll be, heading %.0f deg off me%s", tostring(state), tostring(dodged), tostring(path_clear), distance, measured, off_angle, turned)
end)
 
mod.on_game_state_changed = function()
	pending, request, no_return, last_event = {}, nil, nil, {}
	last_state, last_attack = nil, nil
	next_round_trip_t = 0
end
 
mod.on_disabled = function()
	pending, request, no_return = {}, nil, nil
end