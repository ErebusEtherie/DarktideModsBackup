

---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_keystone_read then
	return mod.hud_studio_player_keystone_read
end

local Registry = mod:core(nil, "sources/keystone_registry")
local AuraRegistry = mod:core(nil, "sources/aura_registry")
local Buff = mod:core(mod.hud_studio_player_buff_read, "sources/player/reads/buff_read")
local Talent = mod:core(mod.hud_studio_player_talent_read, "sources/player/reads/talent_read")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")

local BuffTemplates = mod:original_require("scripts/settings/buff/buff_templates")
local FixedFrame = mod:original_require("scripts/utilities/fixed_frame")

local Player = mod.dl.player
local math_floor = math.floor
local math_min = math.min
local math_max = math.max
local type = type
local rawget = rawget
local talent_equipped = Talent.equipped
local buff_index = Buff.index
local wielded_slot_read = WieldedSlot.read
local player_extensions = Player.extensions
local player_profile = Player.profile
local player_local_player = Player.local_player
local talent_name = Talent.name
local talent_icon = Talent.icon
local buff_template_data, buff_remaining, buff_proc_timing = Buff.template_data, Buff.remaining, Buff.proc_timing
local fixed_frame_get_latest_fixed_time = FixedFrame.get_latest_fixed_time
local time_now = mod.dl.time.now

local IDLE_GRACE = 0.1

local SWITCH_SETTLE = 0.25

---@class KeystoneEntry
---@field archetype string
---@field talent string
---@field kind string
---@field slot string|nil
---@field buffs string[]|nil
---@field active string[]|nil
---@field by_slot table<string, string>|nil
---@field icon_by_slot table<string, string>|nil
---@field cap string|nil

---@class KeystoneState
---@field id string|nil
---@field name string|nil
---@field icon table|nil
---@field equipped boolean
---@field is_active boolean
---@field active_seconds number
---@field active_progress_percent number
---@field active_stacks integer  the running effect's stacks (Inexorable Judgement: those spent)
---@field stacks integer
---@field max_stacks integer
---@field stacks_percent number
---@field at_max_stacks boolean
---@field stack_seconds number
---@field stack_progress_percent number
---@field buff_bar_progress_percent number
---@field adaptive_progress_percent number
---@field _idle_since number|nil
---@field _wielded string|nil  icon_by_slot keystones: the wielded slot at the last read
---@field _switched_at number|nil  when it last changed: write_adaptive skips the grace a while
---@field _timed_stacks boolean  the stack buff has a duration (set by write_stack_timer)
---@field _build_up boolean  stacks build toward an effect: Adaptive fills by stacks %
---@field zero_stacks_seconds number
---@field zero_stacks_percent number  zero_stacks_seconds out of a full cap's drain, 100 to 0
---@field is_on_cooldown boolean
---@field cooldown_seconds number
---@field cooldown_progress_percent number

---@class KeystoneRead
local Keystone = {
	---@type KeystoneEntry[]
	ENTRIES = Registry.ENTRIES,
	---@type KeystoneEntry[]
	AURAS = AuraRegistry.ENTRIES,
	SLOT_INNER = Registry.SLOT_INNER,
	SLOT_OUTER = Registry.SLOT_OUTER,
}

local BLITZ_ABILITY = "grenade_ability"

---@param state KeystoneState
---@return KeystoneState state
function Keystone.clear(state)
	state.equipped = false

	state.adaptive_progress_percent, state._idle_since = 0, nil
	return Keystone.clear_state(state)
end

---@param group KeystoneState
---@return number progress  0..1
---@return boolean|nil idle  the known-idle Empty, which write_adaptive holds off for IDLE_GRACE
local function adaptive_progress(group)
	if group.is_on_cooldown then
		local percent = group.cooldown_progress_percent
		return type(percent) == "number" and percent / 100 or 1
	end
	local seconds = group.active_seconds
	if group.is_active and type(seconds) == "number" and seconds > 0 then
		local percent = group.active_progress_percent
		return type(percent) == "number" and percent / 100 or 1
	end
	local stack_seconds = group.stack_seconds
	if (group.stacks or 0) > 0 and type(stack_seconds) == "number" and stack_seconds > 0 then
		local percent = group.stack_progress_percent
		return type(percent) == "number" and percent / 100 or 1
	end

	if (group.stacks or 0) > 0 and group._timed_stacks then
		return 0
	end

	if group._build_up and (group.stacks or 0) > 0 then
		local percent = group.stacks_percent
		return type(percent) == "number" and percent / 100 or 1
	end

	if group.cooldown_progress_percent == 100 then
		return 1
	end
	if group.is_active == false and (group.stacks or 0) == 0 then
		return 0, true
	end
	return 1
end

---@param state KeystoneState
function Keystone.write_adaptive(state)
	local progress, idle = adaptive_progress(state)
	local percent = math_max(0, math_min(1, progress)) * 100
	local shown = state.adaptive_progress_percent
	local switched_at = state._switched_at
	if not idle or switched_at and time_now() - switched_at < SWITCH_SETTLE then
		state._idle_since = nil
	elseif type(shown) == "number" and shown > 0 then
		local t = time_now()
		state._idle_since = state._idle_since or t
		if t - state._idle_since < IDLE_GRACE then
			percent = shown
		end
	end
	state.adaptive_progress_percent = percent
end

---@param state KeystoneState
---@return KeystoneState state
function Keystone.clear_state(state)
	state.is_active = false
	state.active_seconds = 0
	state.active_progress_percent = 0
	state.active_stacks = 0
	state.stacks = 0
	state.max_stacks = 0
	state.stacks_percent = 0
	state.at_max_stacks = false
	state.stack_seconds = 0
	state.stack_progress_percent = 0
	state.buff_bar_progress_percent = 0
	state.zero_stacks_seconds = 0
	state.zero_stacks_percent = 0
	state._timed_stacks = false
	state._build_up = false
	state.is_on_cooldown = false
	state.cooldown_seconds = 0
	state.cooldown_progress_percent = 0
	return state
end

---@param state KeystoneState
---@return KeystoneState state
function Keystone.clear_aura(state)
	state.is_active = false
	state.active_seconds = 0
	state.active_progress_percent = 0
	state.is_on_cooldown = false
	state.cooldown_seconds = 0
	state.cooldown_progress_percent = 0
	return state
end

---@param profile DL_PlayerProfile | nil
---@param slot string
---@return KeystoneEntry | nil
function Keystone.equipped_in_slot(profile, slot)
	local entries = Keystone.ENTRIES
	for i = 1, #entries do
		local entry = entries[i]
		if entry.slot == slot and talent_equipped(profile, entry.talent) then
			return entry
		end
	end
	return nil
end

---@type table<KeystoneEntry, string[]>
local node_auras_of_base = {}
do
	local base_of_archetype = {}
	for i = 1, #AuraRegistry.ENTRIES do
		local entry = AuraRegistry.ENTRIES[i]
		if entry.base then
			base_of_archetype[entry.archetype] = entry
			node_auras_of_base[entry] = {}
		end
	end
	for i = 1, #AuraRegistry.ENTRIES do
		local entry = AuraRegistry.ENTRIES[i]
		local base = not entry.base and base_of_archetype[entry.archetype]
		if base then
			local nodes = node_auras_of_base[base]
			nodes[#nodes + 1] = entry.talent
		end
	end
end

---@param profile DL_PlayerProfile | nil
---@param entry KeystoneEntry
---@return boolean
local function aura_equipped(profile, entry)
	local node_auras = node_auras_of_base[entry]
	if not node_auras then
		return talent_equipped(profile, entry.talent)
	end
	local archetype = profile and profile.archetype
	if not (archetype and archetype.name == entry.archetype) then
		return false
	end
	for i = 1, #node_auras do
		if talent_equipped(profile, node_auras[i]) then
			return false
		end
	end
	return true
end

Keystone.aura_equipped = aura_equipped

---@param profile DL_PlayerProfile | nil
---@return KeystoneEntry | nil
function Keystone.equipped_aura(profile)
	local auras = Keystone.AURAS
	for i = 1, #auras do
		if aura_equipped(profile, auras[i]) then
			return auras[i]
		end
	end
	return nil
end

---@param index table<string, DL_BuffInstance>
---@param template_names string[] | nil
---@return DL_BuffInstance | nil
local function first_of(index, template_names)
	for i = 1, (template_names and #template_names or 0) do
		local buff = index[template_names[i]]
		if buff then
			return buff
		end
	end
	return nil
end

---@param entry KeystoneEntry
---@param index table<string, DL_BuffInstance>
---@param unit Unit
---@return DL_BuffInstance | nil
local function stack_buff(entry, index, unit)
	local by_slot = entry.by_slot
	if not by_slot then
		return first_of(index, entry.buffs)
	end
	local template_name = by_slot[wielded_slot_read(player_extensions(unit, "unit_data_system"))]
	return template_name and index[template_name] or nil
end

---@param entry KeystoneEntry
---@param unit Unit
---@return string | nil
function Keystone.wielded_icon_template(entry, unit)
	local icon_by_slot = entry.icon_by_slot
	return icon_by_slot and icon_by_slot[wielded_slot_read(player_extensions(unit, "unit_data_system"))] or nil
end

---@param buff DL_BuffInstance
---@param cap string|nil
---@param unit Unit
---@return number | nil
local function read_cap(buff, cap, unit)
	if cap == Registry.CAP_MAX_STACKS then

		local step_range = buff:template().min_max_step_func
		if step_range then
			local _, max = step_range(buff_template_data(buff), rawget(buff, "_template_context"))
			if max then
				return max
			end
		end
		return buff:max_stacks()
	elseif cap == Registry.CAP_MAX_STACKS_CAP then
		return buff:max_stacks_cap()
	elseif cap == Registry.CAP_TEMPLATE_DATA then
		local template_data = buff_template_data(buff)
		return template_data and template_data.max_stacks
	elseif cap == Registry.CAP_CHILD_TEMPLATE then
		local child = BuffTemplates[buff:template().child_buff_template]
		return child and child.max_stacks
	elseif cap == Registry.CAP_TALENT_RESOURCE then
		local component = player_extensions(unit, "unit_data_system"):read_component("talent_resource")
		return component and component.max_resource
	end
	return nil
end

---@param entry KeystoneEntry
---@param state KeystoneState
---@param buff DL_BuffInstance
---@param unit Unit
local function write_stacks(entry, state, buff, unit)
	local cap = math_floor((read_cap(buff, entry.cap, unit) or 0) + 0.5)

	local stacks = math_max(math_floor((buff:visual_stack_count() or 0) + 0.5), 0)
	if cap > 0 and stacks > cap then
		stacks = cap
	end
	state.stacks = stacks
	state.max_stacks = cap
	state.stacks_percent = cap > 0 and stacks / cap * 100 or 0
	state.at_max_stacks = cap > 0 and stacks >= cap
end

---@param state KeystoneState
---@param buff DL_BuffInstance
---@return number progress
---@return number seconds
local function write_stack_timer(state, buff)
	local progress, seconds = buff_remaining(buff)
	local later_stacks = state.stacks - 1
	local zero_stacks_seconds = seconds

	local zero_stacks_percent = progress * 100
	local duration = buff:duration() or 0
	if buff:refresh_duration_on_remove_stack() and duration > 0 then
		zero_stacks_seconds = seconds + math_max(later_stacks, 0) * duration

		local full_stacks = math_max(state.max_stacks, state.stacks, 1)
		zero_stacks_percent = math_min(zero_stacks_seconds / (full_stacks * duration), 1) * 100
	end
	state.stack_seconds = seconds
	state.stack_progress_percent = progress * 100
	state.zero_stacks_seconds = zero_stacks_seconds
	state.zero_stacks_percent = zero_stacks_percent
	state._timed_stacks = (buff:duration() or 0) > 0
	return progress, seconds
end

---@param state KeystoneState
---@param seconds number
---@param percent number
local function write_longest_active(state, seconds, percent)
	state.is_active = true
	if seconds >= state.active_seconds then
		state.active_seconds = seconds
		state.active_progress_percent = percent
	end
end

---@param state KeystoneState
---@param buff DL_BuffInstance
local function write_active_stacks(state, buff)
	state.active_stacks = math_max(math_floor((buff:visual_stack_count() or 0) + 0.5), 0)
end

---@param entry KeystoneEntry
---@param state KeystoneState
---@param index table<string, DL_BuffInstance>
local function write_active(entry, state, index)
	local template_names = entry.active
	for i = 1, (template_names and #template_names or 0) do
		local buff = index[template_names[i]]
		if buff then
			local progress, seconds = buff_remaining(buff)
			if seconds > 0 or not buff:duration() then

				if seconds >= state.active_seconds then
					write_active_stacks(state, buff)
				end
				write_longest_active(state, seconds, progress * 100)
			end
		end
	end
end

local function read_timed_stacks(entry, state, index, unit)
	local buff = stack_buff(entry, index, unit)
	if not buff then
		return
	end
	write_stacks(entry, state, buff, unit)
	state.is_active = state.stacks > 0
	local progress, seconds = write_stack_timer(state, buff)
	state.active_seconds = seconds
	state.active_progress_percent = progress * 100
end

local function read_discrete_stacks(entry, state, index, unit)
	local buff = stack_buff(entry, index, unit)
	if buff then
		write_stacks(entry, state, buff, unit)
		state.is_active = state.stacks > 0
	end
end

local function read_hybrid(entry, state, index, unit)
	write_active(entry, state, index)
	local buff = stack_buff(entry, index, unit)
	if buff then
		write_stacks(entry, state, buff, unit)
		write_stack_timer(state, buff)
		state._build_up = true
	end
end

local function read_duration(entry, state, index)
	write_active(entry, state, index)
end

local function read_proc_cooldown(entry, state, index)
	write_active(entry, state, index)
	local buff = first_of(index, entry.buffs)
	if not buff then
		return
	end
	local active_start_time, active_duration, cooldown = buff_proc_timing(buff)
	if not (active_start_time and active_duration) then
		return
	end
	local t = fixed_frame_get_latest_fixed_time()
	local active_end_time = active_start_time + active_duration
	if t < active_end_time then
		local seconds = math_min(active_end_time - t, active_duration)
		write_longest_active(state, seconds, seconds / active_duration * 100)
	elseif cooldown and t < active_end_time + cooldown then
		local seconds = math_min(active_end_time + cooldown - t, cooldown)
		state.is_on_cooldown = true
		state.cooldown_seconds = seconds
		state.cooldown_progress_percent = (1 - seconds / cooldown) * 100
	else
		state.cooldown_progress_percent = cooldown and 100 or 0
	end
end

local function read_replenishment(entry, state, index, unit)
	local buff = first_of(index, entry.buffs)
	if not buff then
		return
	end
	local ability_extension = player_extensions(unit, "ability_system")
	local missing = ability_extension and ability_extension:missing_ability_charges(BLITZ_ABILITY) or 0
	if missing <= 0 then
		state.cooldown_progress_percent = 100
		return
	end
	state.is_active = true
	state.is_on_cooldown = true
	local template_data = buff_template_data(buff)
	local next_grenade_t = template_data and template_data.next_grenade_t
	local interval = template_data and template_data.cooldown
	if next_grenade_t and interval and interval > 0 then
		local seconds = math_min(math_max(next_grenade_t - fixed_frame_get_latest_fixed_time(), 0), interval)
		state.cooldown_seconds = seconds
		state.cooldown_progress_percent = (1 - seconds / interval) * 100
	end
end

local function read_passive(_, state)
	state.is_active = true
end

local READERS = {
	[Registry.KIND_STACK_DECAY] = read_timed_stacks,
	[Registry.KIND_STACK_SHARED] = read_timed_stacks,
	[Registry.KIND_STACK_DISCRETE] = read_discrete_stacks,
	[Registry.KIND_HYBRID] = read_hybrid,
	[Registry.KIND_DURATION] = read_duration,
	[Registry.KIND_PROC_COOLDOWN] = read_proc_cooldown,
	[Registry.KIND_REPLENISHMENT] = read_replenishment,
	[Registry.KIND_NONE] = read_passive,
}

---@param entry KeystoneEntry
---@param state KeystoneState
function Keystone.identity(entry, state)
	state.id = entry.talent
	state.name = talent_name(entry.archetype, entry.talent)
	state.icon = talent_icon(entry.archetype, entry.talent, entry)
end

---@param entry KeystoneEntry
---@param state KeystoneState
---@param index table<string, DL_BuffInstance> | nil  nil when there is no unit
---@param unit Unit | nil
function Keystone.read_state(entry, state, index, unit)
	Keystone.clear_state(state)
	if entry.kind == Registry.KIND_NONE then
		read_passive(entry, state)
		state.buff_bar_progress_percent = 100
	elseif index then
		READERS[entry.kind](entry, state, index, unit)

		if entry.icon_by_slot and unit then
			local wielded = wielded_slot_read(player_extensions(unit, "unit_data_system"))
			if state._wielded ~= nil and state._wielded ~= wielded then
				state._switched_at = time_now()
			end
			state._wielded = wielded
		end

		local buff
		if entry.buffs or entry.by_slot then
			buff = stack_buff(entry, index, unit)
		else
			buff = first_of(index, entry.active)
		end
		if buff then
			local progress = buff:duration_progress() or 1
			state.buff_bar_progress_percent = math_max(0, math_min(1, progress)) * 100
		end
	end
end

---@param index table<string, DL_BuffInstance> | nil
---@param entry KeystoneEntry
---@return boolean
function Keystone.aura_on(index, entry)
	return index ~= nil and first_of(index, entry.buffs) ~= nil
end

---@param entry KeystoneEntry
---@param state KeystoneState
---@param index table<string, DL_BuffInstance> | nil
---@param unit Unit | nil
function Keystone.read_aura_state(entry, state, index, unit)
	Keystone.clear_aura(state)
	state.is_active = Keystone.aura_on(index, entry)
	if state.is_active and entry.kind ~= Registry.KIND_AURA then
		READERS[entry.kind](entry, state, index, unit)
	end
end

---@param entry KeystoneEntry
---@param state KeystoneState
---@param player DL_PlayerObject | nil
---@param unit Unit | nil
---@param frame_id number | nil
function Keystone.read(entry, state, player, unit, frame_id)
	Keystone.clear(state)
	Keystone.identity(entry, state)
	state.equipped = player ~= nil and talent_equipped(player_profile(player), entry.talent)
	if state.equipped and player == player_local_player() then
		Keystone.read_state(entry, state, unit and buff_index(unit, frame_id), unit)
	end
end

---@param entry KeystoneEntry
---@param state KeystoneState
---@param player DL_PlayerObject | nil
---@param unit Unit | nil
---@param frame_id number | nil
function Keystone.read_aura_any(entry, state, player, unit, frame_id)
	Keystone.clear(state)
	Keystone.identity(entry, state)
	state.equipped = player ~= nil and aura_equipped(player_profile(player), entry)
	if unit and player == player_local_player() then
		Keystone.read_aura_state(entry, state, buff_index(unit, frame_id), unit)
	end
end

local BUFF_ENTRY = { buffs = { "" }, active = nil, cap = Registry.CAP_MAX_STACKS }

local BUILD_UP_ENTRY = {}
for i = 1, #Registry.ENTRIES do
	local entry = Registry.ENTRIES[i]
	if entry.kind == Registry.KIND_HYBRID then
		for _, buff_id in ipairs(entry.buffs or {}) do
			BUILD_UP_ENTRY[buff_id] = entry
		end
		for _, buff_id in pairs(entry.by_slot or {}) do
			BUILD_UP_ENTRY[buff_id] = entry
		end
	end
end

---@param buff DL_BuffInstance
---@return string kind
function Keystone.buff_kind(buff)

	local _, active_duration, cooldown = buff_proc_timing(buff)
	if (active_duration or 0) > 0 or (cooldown or 0) > 0 then
		return Registry.KIND_PROC_COOLDOWN
	end
	local stacking = (buff:max_stacks() or 1) > 1
	local timed = (buff:duration() or 0) > 0
	if stacking then
		return timed and Registry.KIND_STACK_DECAY or Registry.KIND_STACK_DISCRETE
	end
	return timed and Registry.KIND_DURATION or Registry.KIND_NONE
end

---@param buff_id string
---@param state KeystoneState
---@param index table<string, DL_BuffInstance> | nil
---@param unit Unit | nil
function Keystone.read_buff(buff_id, state, index, unit)
	Keystone.clear_state(state)
	local buff = index and index[buff_id]
	if not buff then
		return
	end
	local kind = Keystone.buff_kind(buff)

	local build_up = BUILD_UP_ENTRY[buff_id]
	if build_up and kind ~= Registry.KIND_STACK_DECAY then
		kind = Registry.KIND_STACK_DISCRETE
	end
	BUFF_ENTRY.cap = build_up and build_up.cap or Registry.CAP_MAX_STACKS
	BUFF_ENTRY.buffs[1] = buff_id

	BUFF_ENTRY.active = kind ~= Registry.KIND_PROC_COOLDOWN and BUFF_ENTRY.buffs or nil
	READERS[kind](BUFF_ENTRY, state, index, unit)
	state._build_up = build_up ~= nil
	local progress = kind == Registry.KIND_NONE and 1 or buff:duration_progress() or 1
	state.buff_bar_progress_percent = math_max(0, math_min(1, progress)) * 100
end

mod.hud_studio_player_keystone_read = Keystone
return Keystone
