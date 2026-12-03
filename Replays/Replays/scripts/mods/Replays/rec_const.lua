local C = {}

C.MAGIC = "REPLAY\1\0"
C.LEGACY_MAGIC = "RECOLL\1\0"
C.FORMAT_VERSION = 2
C.MIN_READABLE_VERSION = 1
C.CAPTURE_VERSION = 53
C.CLOUD_ENDLESS = 4294967295
C.HEADER_SIZE = 32

C.FALLBACK_SAMPLE_RATE = 52

C.POS_SCALE = 1000
C.POS_INV_SCALE = 0.001
C.ANGLE_SCALE = 10430.378350470453
C.ANGLE_INV_SCALE = 9.5873799242852573e-05

C.DELTA_LIMIT = 32000
C.RESTING_TURN_POLL = 4
C.GAUGE_POLL = 2
C.MAX_ENTITIES = 65000
C.INVALID_ID = 65535

C.FRAME_NORMAL = 241
C.FRAME_KEY = 242

C.OP = {
	END             = 0,
	DEFSTR          = 1,
	SPAWN           = 2,
	DESPAWN         = 3,
	MOVE            = 4,
	MOVE_ABS        = 5,
	ANIM_EVENT      = 6,
	ANIM_VARS       = 7,
	ANIM_STATE      = 8,
	POV             = 9,
	SOUND           = 10,
	SOUND_STOP      = 11,
	PARTICLE        = 12,
	PARTICLE_LINK   = 13,
	PARTICLE_STOP   = 14,
	PARTICLE_MOVE   = 15,
	PARTICLE_VAR    = 16,
	GAME_EVENT      = 17,
	WIELD           = 18,
	ANIM_EVENT_1P   = 19,
	HEALTH          = 20,
	PLAYER_STATE    = 21,
	VISIBILITY      = 22,
	MATERIAL        = 23,
	LEVEL_ANIM      = 24,
	PLAYER_HUD      = 25,
	PLAYER_CORRUPT  = 26,
	PLAYER_AMMO     = 27,
	MONSTER         = 28,
	ROSTER          = 29,
	MINION_DEATH    = 30,
	GIB             = 31,
	PLAYER_INFO     = 32,
	AIM             = 33,
	OBJECTIVE       = 34,
	RESPAWN         = 35,
	DOOR            = 36,
	ANIM_MACHINE    = 37,
	VO              = 38,
	INTERACT        = 39,
	LEVEL_FLOW      = 40,
	ANIM_RESTATE    = 41,
	PLAYER_PERIL    = 42,
	SIMPLE_ANIM     = 43,
	PLAYER_ACCOUNT  = 44,
	PLAYER_STAMINA  = 45,
	TAG             = 46,
	OUTLINE         = 47,
	SND_SWITCH      = 48,
	SND_PARAM       = 49,
	PLAYER_CARRIED  = 50,
	PLAYER_SLOT_AMMO = 51,
	CHAT            = 52,
	BUFF            = 53,
	PLAYER_DODGE    = 54,
	AILMENT         = 55,
	PARTICLE_SURFACE = 56,
	PLAYER_EXTRA    = 57,
	PLAYER_ACTION   = 58,
	PLAYER_CRIT     = 59,
	HAZARD          = 60,
	PARTICLE_PIECE  = 61,
	PIECE_VISIBILITY = 62,
	PIECE_MATERIAL  = 63,
	PIECE_MATERIALS = 64,
	PIECE_VECTOR2   = 65,
	DECAL           = 66,
	LEVEL_MSG       = 67,
	MUSIC           = 68,
	MOOD            = 69,
	MINION_SEED     = 70,
	ENTITY_FLOW     = 71,
	ENTITY_LIGHT    = 72,
	PIECE_VECTOR    = 73,
	MINIGAME        = 74,
	ANIM_SPEED      = 75,
	IMPACT          = 76,
	PLAYER_SLOT_MAX = 77,
	PARTICLE_LINK_POSE = 78,
	PARTICLE_MATERIAL = 79,
	LEVEL_ANIM_STATE = 80,
	PIECE_FLOW = 81,
	MINION_AIM = 82,
	VO_PLACED = 83,
	CLOUD = 84,
	SCAN_GLOW = 85,
	PIECE_VECTOR4 = 86,
	MATERIAL_TREE = 87,
	LEVEL_OBJECT = 88,
	PIECE_LIGHT = 89,
}

C.PIECE_FLAG = {
	FIRST_PERSON = 1,
	TIME = 2,
}

C.PIECE_RIG = 255

C.PIECE_FLOW_GROUP = {
	special_enabled = "special",
	special_disabled = "special",
	lua_wield = "wield",
	lua_unwield = "wield",
	lua_visible = "shown",
	lua_hidden = "shown",
}

C.PIECE_FLOW_RESET = {
	special_enabled = "special_disabled",
}

C.PIECE_VECTOR_KIND = {
	SINGLE3 = 1,
	ALL3 = 2,
	ALL2 = 3,
}

C.ARG = {
	NIL = 0,
	FALSE = 1,
	TRUE = 2,
	INT = 3,
	FLOAT = 4,
	VECTOR3 = 5,
	STRING = 6,
	ARRAY = 7,
}

C.ARG_ARRAY_CAP = 64

C.MINION_UNWIELDED = "not_wielded"

C.ANIM_SPEED_VARIABLES = { "attack_speed", "assist_interaction_duration" }
C.FIRST_PERSON_SPEED_VARIABLES = { "sticky_time" }

C.IMPACT_FLAG = {
	NORMAL = 1,
}

C.MUSIC_KIND = {
	STATE = 1,
	PARAMETER = 2,
}

C.MUSIC_PARAMETERS = {
	player_health = true,
	player_attack_intensity = true,
	player_locked_in_melee = true,
	minion_counter_global = true,
}

C.LIGHT_KIND = {
	ENABLED = 1,
	INTENSITY = 2,
	COLOR_FILTER = 3,
	FALLOFF = 4,
}

C.MOOD_STATUS = {
	inactive = 0,
	active = 1,
	removing = 2,
}

C.LEVEL_MSG = {
	{ "LightControllerSystem", "rpc_light_controller_set_enabled", "light_controller_system" },
	{ "LightControllerSystem", "rpc_light_controller_set_flicker_state", "light_controller_system" },
	{ "LightControllerSystem", "rpc_light_controller_hot_join", "light_controller_system" },
	{ "DestructibleSystem", "rpc_destructible_damage_taken", "destructible_system", level_flag = 2 },
	{ "DestructibleSystem", "rpc_destructible_last_destruction", "destructible_system", level_flag = 2 },
	{ "DestructibleSystem", "rpc_sync_destructible", "destructible_system", level_flag = 2 },
	{ "DestructibleSystem", "rpc_destructible_mark_for_deletion", "destructible_system" },
	{ "AnimationSystem", "rpc_prop_anim_set_variable", "animation_system", level_flag = 2 },
	{ "AnimationSystem", "rpc_prop_anim_event_variable_float", "animation_system", level_flag = 2, variable_only = true },
	{ "DecoderDeviceSystem", "rpc_decoder_device_hot_join", "decoder_device_system" },
	{ "DecoderDeviceSystem", "rpc_decoder_device_place_unit", "decoder_device_system" },
	{ "DecoderDeviceSystem", "rpc_decoder_device_enable_unit", "decoder_device_system" },
	{ "DecoderDeviceSystem", "rpc_decoder_device_decode_interrupt", "decoder_device_system" },
	{ "DecoderDeviceSystem", "rpc_decoder_device_start_decode", "decoder_device_system" },
	{ "DecoderDeviceSystem", "rpc_decoder_device_finished", "decoder_device_system" },
	{ "ScanningEventSystem", "rpc_scanning_device_hot_join", "scanning_event_system" },
	{ "ScanningEventSystem", "rpc_scanning_device_finished", "scanning_event_system" },
	{ "HealthStationSystem", "rpc_health_station_use", "health_station_system" },
	{ "HealthStationSystem", "rpc_health_station_sync_charges", "health_station_system" },
	{ "HealthStationSystem", "rpc_health_station_despawn", "health_station_system" },
	{ "ChestSystem", "rpc_chest_set_state", "chest_system" },
	{ "ChestSystem", "rpc_chest_hot_join", "chest_system" },
	{ "ChestSystem", "rpc_chest_despawn", "chest_system" },
	{ "NetworkedTimerSystem", "rpc_networked_timer_sync_state", "networked_timer_system" },
	{ "NetworkedTimerSystem", "rpc_networked_timer_start", "networked_timer_system" },
	{ "NetworkedTimerSystem", "rpc_networked_timer_pause", "networked_timer_system" },
	{ "NetworkedTimerSystem", "rpc_networked_timer_stop", "networked_timer_system" },
	{ "NetworkedTimerSystem", "rpc_networked_timer_fast_forward", "networked_timer_system" },
	{ "NetworkedTimerSystem", "rpc_networked_timer_set_duration", "networked_timer_system" },
	{ "NetworkedTimerSystem", "rpc_networked_timer_set_speed_modifier", "networked_timer_system" },
	{ "NetworkedTimerSystem", "rpc_networked_timer_rewind", "networked_timer_system" },
	{ "NetworkedTimerSystem", "rpc_networked_timer_finished", "networked_timer_system" },
	{ "MoveablePlatformSystem", "rpc_moveable_platform_set_direction", "moveable_platform_system" },
	{ "MoveablePlatformSystem", "rpc_moveable_platform_set_wall_collision", "moveable_platform_system" },
	{ "MoveablePlatformSystem", "rpc_moveable_platform_set_story", "moveable_platform_system" },
	{ "LuggableSocketSystem", "rpc_luggable_socket_unlock", "luggable_socket_system", level_flag = 2 },
	{ "LuggableSocketSystem", "rpc_luggable_socket_set_visibility", "luggable_socket_system", level_flag = 2 },
	{ "CorruptorSystem", "rpc_set_corruptor_eye_active", "corruptor_system" },
	{ "CorruptorSystem", "rpc_set_corruptor_eye_hidden", "corruptor_system" },
	{ "EventSynchronizerSystem", "rpc_event_synchronizer_set_mission_active", "event_synchronizer_system" },
	{ "EventSynchronizerSystem", "rpc_event_synchronizer_started", "event_synchronizer_system" },
	{ "EventSynchronizerSystem", "rpc_event_synchronizer_paused", "event_synchronizer_system" },
	{ "EventSynchronizerSystem", "rpc_event_synchronizer_finished", "event_synchronizer_system" },
	{ "EventSynchronizerSystem", "rpc_event_synchronizer_spline_travel_finished", "event_synchronizer_system" },
	{ "EventSynchronizerSystem", "rpc_event_synchronizer_scanning_finished", "event_synchronizer_system" },
	{ "EventSynchronizerSystem", "rpc_event_synchronizer_mission_objective_zone_follow_spline", "event_synchronizer_system" },
	{ "EventSynchronizerSystem", "rpc_event_synchronizer_mission_objective_zone_at_end_of_spline", "event_synchronizer_system" },
	{ "EventSynchronizerSystem", "rpc_event_synchronizer_distribute_seeds", "event_synchronizer_system" },
	{ "EventSynchronizerSystem", "rpc_event_synchronizer_demolition_target_override", "event_synchronizer_system" },
	{ "NetworkedFlowStateManager", "rpc_flow_state_bool_changed", "flow_state", game_flag = 5, switch = true },
	{ "NetworkedFlowStateManager", "rpc_flow_state_number_changed", "flow_state", game_flag = 5, switch = true },
	{ "NetworkedFlowStateManager", "rpc_flow_state_story_played", "flow_state", no_unit = true },
	{ "NetworkedFlowStateManager", "rpc_flow_state_story_stopped", "flow_state", no_unit = true },
	{ "Component", "receive_client_event", "component", level_flag = 1, unit_arg = 2 },
	{ "MinigameSystem", "rpc_minigame_extension_sync_active", "minigame_system", level_flag = 2, minigame = true },
	{ "MinigameSystem", "rpc_minigame_sync_start", "minigame_system", level_flag = 2, minigame = true },
	{ "MinigameSystem", "rpc_minigame_sync_stop", "minigame_system", level_flag = 2, minigame = true },
	{ "MinigameSystem", "rpc_minigame_sync_completed", "minigame_system", level_flag = 2, minigame = true },
	{ "MinigameSystem", "rpc_minigame_sync_game_state", "minigame_system", level_flag = 2, minigame = true },
	{ "MinigameSystem", "rpc_minigame_sync_set_stage", "minigame_system", level_flag = 2, minigame = true },
	{ "MinigameSystem", "rpc_minigame_sync_generate_board", "minigame_system", level_flag = 2, minigame = true },
	{ "MinigameSystem", "rpc_minigame_sync_balance_set_position", "minigame_system", level_flag = 2, minigame = true },
	{ "MinigameSystem", "rpc_minigame_sync_decode_search_set_cursor", "minigame_system", level_flag = 2, minigame = true },
	{ "MinigameSystem", "rpc_minigame_sync_decode_symbols_set_start_time", "minigame_system", level_flag = 2, minigame = true, frame_arg = 3 },
	{ "MinigameSystem", "rpc_minigame_sync_decode_symbols_set_symbols", "minigame_system", level_flag = 2, minigame = true },
	{ "MinigameSystem", "rpc_minigame_sync_decode_symbols_set_target", "minigame_system", level_flag = 2, minigame = true },
	{ "MinigameSystem", "rpc_minigame_sync_drill_generate_targets", "minigame_system", level_flag = 2, minigame = true },
	{ "MinigameSystem", "rpc_minigame_sync_drill_set_cursor", "minigame_system", level_flag = 2, minigame = true },
	{ "MinigameSystem", "rpc_minigame_sync_drill_set_search", "minigame_system", level_flag = 2, minigame = true },
	{ "MinigameSystem", "rpc_minigame_sync_frequency_set_target_frequency", "minigame_system", level_flag = 2, minigame = true },
	{ "CorruptorArmSystem", "rpc_set_animation_target", "corruptor_arm_system" },
}

C.LEVEL_MSG_INDEX = {}

for i = 1, #C.LEVEL_MSG do
	local spec = C.LEVEL_MSG[i]

	C.LEVEL_MSG_INDEX[spec[1] .. "." .. spec[2]] = i
end

C.HAZARD = {
	STATE = 1,
	CONTENT = 2,
}

C.BUFF_OP = {
	ADD             = 0,
	REMOVE          = 1,
	STATE           = 2,
	CLEAR           = 3,
}

C.BUFF_FLAG = {
	SHOW            = 1,
	ACTIVE          = 2,
	NEGATIVE        = 4,
	NEGATIVE_FRAME  = 8,
	STACK_COUNT     = 16,
}

C.AILMENT_MATERIAL_KEY = "offset_time_duration"

C.OBJ_FLAG = {
	SHOW_UI = 1,
	COUNTER = 2,
	BAR = 4,
	TIMER = 8,
	MARKERS = 16,
}

C.OBJ_MARK = {
	LEVEL = 1,
	ENTITY = 2,
}

C.OBJ_MARK_CAP = 32

C.ACTION_FLAG = {
	ALT_FIRE        = 1,
	CROUCHING       = 2,
}

C.DODGE_FLAG = {
	COOLDOWN        = 1,
	DODGING         = 2,
	SLIDING         = 4,
}

C.TAG_OP = {
	REMOVE          = 0,
	ADD             = 1,
}

C.STAMINA_FLAG = {
	BLOCKING        = 1,
	SPRINTING       = 2,
}

C.OP_NAME = {}
for k, v in pairs(C.OP) do
	C.OP_NAME[v] = k
end

C.ETYPE = {
	UNKNOWN         = 0,
	MINION          = 1,
	PLAYER          = 2,
	PLAYER_LOCAL    = 3,
	COMPANION       = 4,
	PROP            = 5,
	PICKUP          = 6,
	PROJECTILE      = 7,
	EXPLOSIVE       = 8,
	LIQUID          = 9,
}

C.ETYPE_NAME = {}
for k, v in pairs(C.ETYPE) do
	C.ETYPE_NAME[v] = k
end

C.STRK = {
	BREED           = 1,
	ANIM_EVENT      = 2,
	SOUND           = 3,
	PARTICLE        = 4,
	SLOT            = 5,
	ITEM            = 6,
	UNIT            = 7,
	MISC            = 8,
	NODE            = 9,
	PROFILE         = 10,
	MACHINE         = 11,
	FLOW            = 12,
	CHAT            = 13,
	BUFF            = 14,
	MATERIAL        = 15,
	AILMENT         = 16,
}

C.GEV = {
	KILL            = 1,
	PLAYER_DOWN     = 2,
	PLAYER_DEATH    = 3,
	PLAYER_REVIVE   = 4,
	DAMAGE          = 5,
	OBJECTIVE       = 6,
	MISSION_END     = 7,
	CHAT            = 8,
	VO              = 9,
	DISABLED        = 10,
	TOUGHNESS_BREAK = 11,
	BOSS_START      = 12,
	BOSS_END        = 13,
	VIEW            = 14,
	CAMERA          = 15,
	TOUGHNESS       = 16,
	PLAYER_LINK     = 17,
	WEAPON_SPECIAL  = 18,
	COMPANION_OWNER = 19,
	MINION_LOOK     = 20,
	WEAPON_CHARGE   = 21,
	MIN_FADE        = 22,
	PICKUP_TYPE     = 23,
	AIM_SPREAD      = 24,
	AIM_RECOIL      = 25,
	AIM_SWAY        = 26,
	SUPPRESSION     = 27,
	AIM_TEMPLATE    = 28,
	PLAYER_LOOK     = 29,
	POPUP           = 30,
	ABILITY_FULL    = 31,
}

C.LOOK_MUTATOR_CLASS = "scripts/managers/mutator/mutators/mutator_minion_visual_override"

C.LINK_NODE_NAMES = { "j_hips", "j_lefthand", "j_tongue_attach", "j_leftweaponattach", "root_point" }

C.OVERHEAT_STATES = { "idle", "increasing", "decreasing", "exploding", "soft_lockout", "lockout" }
C.OVERHEAT_STATE_INDEX = {}

for i = 1, #C.OVERHEAT_STATES do
	C.OVERHEAT_STATE_INDEX[C.OVERHEAT_STATES[i]] = i
end

C.OVERHEAT_STEPS = 1000
C.OVERHEAT_WRITE_STEP = 5

C.CHARGE_STEPS = 1000
C.CHARGE_WRITE_STEP = 5
C.CHARGE_RECORDED_SINCE = 46
C.COOLDOWN_EXACT_SINCE = 53

C.MIN_FADE_SCALE = 100

C.AIM_RECORDED_SINCE = 49
C.SPREAD_SCALE = 1000
C.SPREAD_WRITE_STEP = 10
C.AIM_OFFSET_SCALE = 10000
C.AIM_OFFSET_BIAS = 32768
C.AIM_OFFSET_WRITE_STEP = 2
C.SUPPRESSION_TIME_SCALE = 1000
C.AIM_TEMPLATE_KIND = { recoil = 1, sway = 2 }
C.AIM_TEMPLATE_KIND_NAME = { "recoil", "sway" }
C.LOOK_SCALE = 10000
C.LOOK_BIAS = 3.2

C.HIT_DETAIL_RECORDED_SINCE = 49
C.HIT_DETAIL_PRESENT = 512
C.HIT_DETAIL_DID_DAMAGE = 256
C.HIT_DETAIL_POSITION = 128
C.ATTACK_RESULTS = {
	"damaged", "died", "dodged", "blocked", "toughness_absorbed", "toughness_absorbed_melee", "toughness_broken",
	"shield_blocked", "shield_absorbed", "knock_down", "friendly_fire",
}
C.DAMAGE_EFFICIENCIES = { "full", "reduced", "negated", "push" }
C.ATTACK_RESULT_INDEX = {}
C.DAMAGE_EFFICIENCY_INDEX = {}

for i = 1, #C.ATTACK_RESULTS do
	C.ATTACK_RESULT_INDEX[C.ATTACK_RESULTS[i]] = i
end

for i = 1, #C.DAMAGE_EFFICIENCIES do
	C.DAMAGE_EFFICIENCY_INDEX[C.DAMAGE_EFFICIENCIES[i]] = i
end

C.TOUGHNESS_SCALE = 10

C.CAMERA_TREE = {
	first_person = 1,
	third_person = 2,
	third_person_hub = 3,
}

C.CAMERA_TREE_NAME = {
	[1] = "first_person",
	[2] = "third_person",
	[3] = "third_person_hub",
}

C.PSTATE = {
	ALIVE           = 0,
	DOWNED          = 1,
	DEAD            = 2,
	HOGTIED         = 3,
	NETTED          = 4,
	GRABBED         = 5,
	CONSUMED        = 6,
	LEDGE           = 7,
	CATAPULTED      = 8,
}

C.PARTICLE_MATERIAL_KIND = {
	SCALAR = 1,
	VECTOR2 = 2,
	VECTOR3 = 3,
	VECTOR4 = 4,
	EMIT_RATE = 5,
	CUSTOM_FOV = 6,
}

C.PARTICLE_MATERIAL_FLOATS = { 1, 2, 3, 4, 1, 1 }

C.PARTICLE_STOP_MODE = {
	DESTROY         = 0,
	STOP_SPAWNING   = 1,
}

C.SOUND_FLAG = {
	POSITIONAL      = 1,
	UNIT            = 2,
	TWO_D           = 4,
	STOPPABLE       = 8,
	SOURCE          = 16,
	EXCLUSIVE       = 32,
	FIRST_PERSON    = 64,
}

C.INTERACT_OP = {
	STARTED         = 1,
	STOPPED         = 2,
	SET_ACTIVE      = 3,
	SET_MISSING     = 4,
	HOT_JOIN        = 5,
	ELECTRIFIED     = 6,
}

C.INTERACT_TYPES = {
	"default", "ammunition", "chest", "decoding", "door_control_panel", "setup_decoding", "gamemode_expeditions",
	"gamemode_havoc", "grenade", "health", "deployable_marker", "health_station", "expedition_loot_converter", "luggable",
	"luggable_socket", "mission_board", "crafting", "penances", "body_shop", "vendor", "marks_vendor", "premium_vendor",
	"cosmetics_vendor", "training_ground", "contracts", "moveable_platform", "pocketable", "pull_up", "remove_net",
	"revive", "rescue", "scanning", "servo_skull", "servo_skull_activator", "setup_breach_charge", "pickup",
	"side_mission", "expeditions_loot", "expeditions_currency", "forge_material", "objective_pickup",
	"objective_pickup_hold", "objective_pickup_hidden_hold", "equip_auspex", "scripted_scenario", "player_hub_inspect",
	"companion_hub_interact", "penance_collectible", "tainted_skull", "stolen_rations", "saints_pickup",
	"leftover_pickup",
}
C.INTERACT_TYPE_INDEX = {}

for i = 1, #C.INTERACT_TYPES do
	C.INTERACT_TYPE_INDEX[C.INTERACT_TYPES[i]] = i
end

C.ROSTER_OP = {
	BIND            = 1,
	LEAVE           = 2,
}

C.ROSTER_FLAG = {
	LOCAL           = 1,
	HUMAN           = 2,
}

C.SIMPLE_ANIM_FLAG = {
	NO_TARGET       = 1,
	RESTATE         = 2,
}

C.CARRY_SLOTS = { "slot_pocketable", "slot_pocketable_small", "slot_device", "slot_net" }
C.AMMO_SLOTS = { "slot_primary", "slot_secondary" }

C.MAX_SIMPLE_ANIM_UNITS = 512
C.SIMPLE_ANIM_SNAP_SPEED = 1000

C.PROFILE_CHUNK = 200
C.DIR_SCALE = 30000
C.DIR_INV_SCALE = 1 / 30000
C.MAX_SOUND_SOURCES = 65000
C.AIM_CONSTRAINT_TARGET = "aim_constraint_target"
C.MINION_AIM_SCALE = 10000
C.MINION_AIM_STEP = 20
C.AIM_CONSTRAINT_DISTANCE = 5
C.PERMILLE = 1000

C.DEFAULT_TICK_RATE = 30
C.WRITE_SEAL_AT = 4096
C.WRITE_FLUSH_AT = 786432
C.WRITE_FLUSH_SECONDS = 10
C.FRAME_SCRATCH_BYTES = 262144
C.KEYFRAME_INTERVAL_S = 5
C.OUTRO_LEAD_S = 3
C.MAX_CATCHUP_FRAMES = 260
C.DIFFICULTY_LEVELS = 5
C.BASE_DIFFICULTY_MAX = 5
C.NO_VALUE = 65535

C.DEMO_EXT = "rec"
C.DEMO_DIR_NAME = "replays"

C.handoff = Mods.lua.loadstring("local function pass(...) return ... end return function(f, ...) return pass(f(...)) end", "=handoff")()

return C
