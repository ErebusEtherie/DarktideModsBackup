---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_signals then
	return mod.hud_studio_signals
end

local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local Context = mod:core(mod.hud_studio_context, "engine/context")
local WeaponAction = mod:core(mod.hud_studio_signals_weapon_action, "signals/weapon_action")
local AttackReport = mod:core(mod.hud_studio_signals_attack_report, "signals/attack_report")
local Sound = mod:core(mod.hud_studio_signals_sound, "signals/sound")
local Derived = mod:core(mod.hud_studio_signals_derived, "signals/derived")

---@class SignalFeed
---@field fields table<string, table<string, table>>               group -> signal -> DataTypes.boolean
---@field field_meta table<string, {label: string}>                "group.signal" -> label
---@field watch fun(slot: SignalSlot, signal_id: string)           first read of one of its signals

---@class SignalSlot
---@field player_source string               the Data Source that derived signals sample
---@field unit Unit|nil                      as of the last resolve
---@field gamemode string|nil                as of the last derived sample
---@field fired_at table<string, number>     signal id -> the clock when it last fired
---@field pending table<string, boolean>     banked by a game hook since the last poll
---@field watched table<string, boolean>     signal id -> a binding has read it
---@field weapon_action_watched boolean
---@field last_shots number
---@field last_action_name string|nil
---@field last_action_start_t number|nil
---@field reloading boolean                 the running action is a reload
---@field reloading_per_shell boolean       ...of the kind that chains one action per shell
---@field reload_magazine number            rounds in the magazine as of the last sample of this reload
---@field reload_loaded boolean             a shell went in during this per-shell reload
---@field derived_watched DerivedSignal[]
---@field previous table<string, number>     derived signal id -> its last sampled value

local WINDOW_SLACK = 0.0005

---@type SignalFeed[]
local FEEDS = { WeaponAction, AttackReport, Sound, Derived }

local FIELDS = {}
local FIELD_META = {
	attack = { label = "Attack", order = 1 },
	hit = { label = "Hit", order = 2 },
	kill = { label = "Kill", order = 3 },
	damage_taken = { label = "Damage Taken", order = 4 },
	defence = { label = "Defence", order = 5 },
	ability = { label = "Ability", order = 6 },
	status = { label = "Status", order = 7 },
}
---@type table<string, SignalFeed>
local FEED_OF = {}

for i = 1, #FEEDS do
	local feed = FEEDS[i]
	for group_name, signals in pairs(feed.fields) do
		local group = FIELDS[group_name] or {}
		FIELDS[group_name] = group
		for signal_id, field in pairs(signals) do
			group[signal_id] = field
			FEED_OF[signal_id] = feed
		end
	end
	for key, meta in pairs(feed.field_meta) do
		FIELD_META[key] = meta
	end
end

local clock = 0

---@type SignalSlot
local slot = {
	player_source = "player_1",
	unit = nil,
	gamemode = nil,
	fired_at = {},
	pending = {},
	watched = {},
	weapon_action_watched = false,
	last_shots = 0,
	last_action_name = nil,
	last_action_start_t = nil,
	reloading = false,
	reloading_per_shell = false,
	reload_magazine = 0,
	reload_loaded = false,
	derived_watched = {},
	previous = {},
}

---@param list table
local function clear(list)
	for key in pairs(list) do
		list[key] = nil
	end
end

local function reset()
	clear(slot.fired_at)
	clear(slot.pending)
	clear(slot.watched)
	clear(slot.derived_watched)
	clear(slot.previous)
	slot.weapon_action_watched = false
end

---@class Signals
local Signals = {}

---@param canvas_clock number
function Signals.poll(canvas_clock)
	if canvas_clock < clock then
		reset()
	end
	clock = canvas_clock

	WeaponAction.sample(slot, clock)

	local fired_at, pending = slot.fired_at, slot.pending
	for signal_id in pairs(pending) do
		fired_at[signal_id] = clock
		pending[signal_id] = nil
	end
end

---@param ctx Context
function Signals.sample(ctx)
	if #slot.derived_watched == 0 then
		return
	end
	if ctx.gamemode ~= slot.gamemode then
		slot.gamemode = ctx.gamemode
		clear(slot.previous)
	end
	local values = Registry.resolve(slot.player_source)
	if values then
		pcall(Derived.sample, slot, clock, values)
	end
end

---@return number
local function window_start()
	local dt = Context.current().dt
	if dt <= 0 then
		return clock - WINDOW_SLACK
	end
	return clock - dt + WINDOW_SLACK
end

local group_proxies = {}
for group_name, signals in pairs(FIELDS) do
	group_proxies[group_name] = setmetatable({}, {
		__index = function(_, signal_id)
			if not signals[signal_id] then
				return nil
			end
			if not slot.watched[signal_id] then
				slot.watched[signal_id] = true
				FEED_OF[signal_id].watch(slot, signal_id)
			end
			local at = slot.fired_at[signal_id]
			return at ~= nil and at > window_start()
		end,
	})
end

Registry.register({
	id = "signals",
	kind = "pull",
	category = "signals",
	label = mod:localize("data_source_signals_player_1"),
	fields = FIELDS,
	field_meta = FIELD_META,
	example = "return signals.attack.ranged_attack",
	resolve = function(ctx)
		slot.unit = ctx.player_unit
		return group_proxies
	end,
})

Registry.alias("signals_player_1", "signals")

mod.hud_studio_signals = Signals
return Signals
