---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_talents then
	return mod.hud_studio_player_talents
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local Keystone = mod:core(mod.hud_studio_player_keystone_read, "sources/player/reads/keystone_read")

local Buff = mod:core(mod.hud_studio_player_buff_read, "sources/player/reads/buff_read")
local Talent = mod:core(mod.hud_studio_player_talent_read, "sources/player/reads/talent_read")
local Localize = mod:core(mod.hud_studio_source_localize, "sources/localize")
local KeystoneRegistry = mod:core(nil, "sources/keystone_registry")

local Player = mod.dl.player
local is_in_hub = mod.dl.gameplay.is_in_hub
local pcall = pcall
local player_profile = Player.profile
local player_local_player = Player.local_player
local buff_index = Buff.index
local talent_equipped = Talent.equipped
local localize_generation = Localize.generation
local keystone_identity = Keystone.identity
local keystone_wielded_icon_template = Keystone.wielded_icon_template
local talent_template_icon = Talent.template_icon
local keystone_read_state = Keystone.read_state
local keystone_read_aura_state = Keystone.read_aura_state
local keystone_aura_on = Keystone.aura_on
local keystone_clear_state = Keystone.clear_state
local keystone_clear_aura = Keystone.clear_aura
local keystone_write_adaptive = Keystone.write_adaptive
local keystone_equipped_in_slot = Keystone.equipped_in_slot
local keystone_equipped_aura = Keystone.equipped_aura
local KIND_AURA = KeystoneRegistry.KIND_AURA

local ICON_LONG = [[ Options:

Shapes: [Vanilla] ability square; rest are custom masks.

Fill Color: [Vanilla] matches keystone / aura colors; rest are custom ramps and gradients. 

Fill Behaviour: 

- Adaptive: highest priority state wins - cooldown recovering, else effect time, else the stack timer, else build-up stacks % (Inexorable Judgement, Blazing Piety, Weapons Specialist, Terminus Warrant, Power Overload), else empty while idle and full otherwise, 
- A field: Buff Bar Fill, the buff bar's own fill for the talent's buff; Cooldown Progress, Active Duration Left, Stack Time Left or Stacks; a teammate reads full, 
- Always Full, and Always Empty.
]]

---@param named boolean  every leaf local-only (the named entries), else identity reads anywhere
---@return table<string, FieldShape>
local function leaves(named)
	local identity_only = named or nil
	return {
		id = DataTypes.id("keystone", {
			short = "Internal talent ID; tells which keystone a slot holds",
			local_only = identity_only,
		}),
		name = DataTypes.string({ short = "Natively localized talent name", local_only = identity_only }),
		icon = DataTypes.material({
			short = "Talent icon",
			long = ICON_LONG,
			local_only = identity_only,
			options = Talent.KEYSTONE_ICON_OPTIONS,
			remote_options = Talent.TEAMMATE_KEYSTONE_ICON_OPTIONS,
			resolve = Talent.resolve_keystone_icon,
		}),
		equipped = DataTypes.boolean({ short = "In the build?", local_only = identity_only }),

		is_active = DataTypes.boolean({ short = "The keystone's effect is running now?", local_only = true }),
		active_seconds = DataTypes.number({ short = "Seconds left on the effect", local_only = true }),
		active_progress_percent = DataTypes.percent({ short = "Effect time left, 100 to 0", local_only = true }),
		active_stacks = DataTypes.integer({
			short = "The running effect's stacks (Inexorable Judgement: stacks spent); 0 when none",
			local_only = true,
		}),
		adaptive_progress_percent = DataTypes.percent({
			short = "The icon's Adaptive fill: cooldown, else effect time, else stack timer, else build-up stacks %; 0 idle, 100 passive",
			local_only = true,
		}),
		buff_bar_progress_percent = DataTypes.percent({
			short = "The vanilla buff bar's fill for this talent's buff, 0 to 100",
			local_only = true,
		}),

		stacks = DataTypes.integer({ short = "Current stacks", local_only = true }),
		max_stacks = DataTypes.integer({ short = "Stack cap, upgrades included", local_only = true }),
		stacks_percent = DataTypes.percent({ short = "Stacks as % of the cap", local_only = true }),
		at_max_stacks = DataTypes.boolean({ short = "At the stack cap?", local_only = true }),
		stack_seconds = DataTypes.number({
			short = "Seconds until the next stack drops, or all of them on a shared timer",
			local_only = true,
		}),
		stack_progress_percent = DataTypes.percent({
			short = "Time left until the next stack drops, 100 to 0",
			local_only = true,
		}),
		zero_stacks_seconds = DataTypes.number({
			short = "Seconds until every stack has dropped",
			local_only = true,
		}),
		zero_stacks_percent = DataTypes.percent({
			short = "Time left until every stack has dropped, 100 (full cap) to 0",
			local_only = true,
		}),

		is_on_cooldown = DataTypes.boolean({ short = "A proc or refill is cooling down?", local_only = true }),
		cooldown_seconds = DataTypes.number({
			short = "Seconds until ready, or until the next charge",
			local_only = true,
		}),
		cooldown_progress_percent = DataTypes.percent({
			short = "Cooldown progress, 0 to 100",
			local_only = true,
		}),
	}
end

local SLOT_LEAVES = leaves(false)
local NAMED_LEAVES = leaves(true)

---@param named boolean  every leaf local-only (the named auras), else identity reads anywhere
---@return table<string, FieldShape>
local function aura_leaves(named)
	local identity_only = named or nil
	return {
		id = DataTypes.id("aura", {
			short = "Internal talent ID; tells which aura a slot holds",
			local_only = identity_only,
		}),
		name = DataTypes.string({ short = "Natively localized talent name", local_only = identity_only }),
		icon = DataTypes.material({
			short = "Talent icon",
			long = ICON_LONG,
			local_only = identity_only,
			options = Talent.AURA_ICON_OPTIONS,
			remote_options = Talent.TEAMMATE_AURA_ICON_OPTIONS,
			resolve = Talent.resolve_aura_icon,
		}),
		equipped = DataTypes.boolean({ short = "In the build?", local_only = identity_only }),
		is_active = DataTypes.boolean({ short = "On you now, from you or a teammate in coherency?", local_only = true }),
		is_on_cooldown = DataTypes.boolean({ short = "Its proc is cooling down?", local_only = true }),
		cooldown_seconds = DataTypes.number({ short = "Seconds until its proc is ready", local_only = true }),
		cooldown_progress_percent = DataTypes.percent({
			short = "Proc cooldown progress, 0 to 100",
			local_only = true,
		}),
		adaptive_progress_percent = DataTypes.percent({
			short = "The icon's Adaptive fill: cooldown recovering, else full while on you, else 0",
			local_only = true,
		}),
	}
end

local AURA_LEAVES = aura_leaves(true)

local AURA_SLOT_LEAVES = aura_leaves(false)
AURA_SLOT_LEAVES.equipped = nil
local COHERENCY_AURA_LEAVES = aura_leaves(true)
COHERENCY_AURA_LEAVES.equipped = nil

local SECTION_OF_LEAF = {
	id = "identity",
	name = "identity",
	icon = "identity",
	equipped = "identity",
	is_active = "status",
	active_seconds = "status",
	active_progress_percent = "status",
	active_stacks = "status",
	buff_bar_progress_percent = "status",
	adaptive_progress_percent = "status",
	stacks = "stacks",
	max_stacks = "stacks",
	stacks_percent = "stacks",
	at_max_stacks = "stacks",
	stack_seconds = "stacks",
	stack_progress_percent = "stacks",
	zero_stacks_seconds = "stacks",
	zero_stacks_percent = "stacks",
	is_on_cooldown = "cooldown",
	cooldown_seconds = "cooldown",
	cooldown_progress_percent = "cooldown",
}

local GROUP = "talents"
local SLOT_OF_FIELD = { keystone = Keystone.SLOT_INNER, keystone_2 = Keystone.SLOT_OUTER }
local AURA_SLOT_OF_FIELD = { aura_1 = 1, aura_2 = 2, aura_3 = 3, aura_4 = 4 }
local AURA_SLOTS = 4

local ICON_FRAME = "content/ui/materials/icons/buffs/hud/buff_frame_with_opacity"

local group_fields = {
	icon_frame = DataTypes.material({ short = "The vanilla buff bar's frame around a talent icon" }),
	keystone = SLOT_LEAVES,
	keystone_2 = SLOT_LEAVES,
}
local field_meta = {

	[GROUP] = { label = mod:localize("data_source_talents"), hand_written_docs = true },

	[GROUP .. ".icon_frame"] = { order = 0, label = mod:localize("talent_icon_frame") },
	[GROUP .. ".keystone"] = { order = 1 },
	[GROUP .. ".keystone_2"] = { order = 2 },
}

local AURA_IS_ACTIVE_LABEL = mod:localize("aura_on_you")

---@param field string
---@param leaf_set table<string, FieldShape>
---@param is_aura boolean|nil
local function add_leaf_meta(field, leaf_set, is_aura)
	for leaf in pairs(leaf_set) do
		field_meta[GROUP .. "." .. field .. "." .. leaf] = {
			section = SECTION_OF_LEAF[leaf],
			label = is_aura and leaf == "is_active" and AURA_IS_ACTIVE_LABEL or nil,
		}
	end
end
add_leaf_meta("keystone", SLOT_LEAVES)
add_leaf_meta("keystone_2", SLOT_LEAVES)

for field, index in pairs(AURA_SLOT_OF_FIELD) do
	local leaf_set = index == 1 and AURA_SLOT_LEAVES or COHERENCY_AURA_LEAVES
	group_fields[field] = leaf_set
	field_meta[GROUP .. "." .. field] = { order = 2 + index }
	add_leaf_meta(field, leaf_set, true)
end

local NAMED_ORDER = 2 + AURA_SLOTS
for i = 1, #Keystone.ENTRIES do
	local talent = Keystone.ENTRIES[i].talent
	group_fields[talent] = NAMED_LEAVES
	field_meta[GROUP .. "." .. talent] = { order = NAMED_ORDER + i, section = "keystones" }
	add_leaf_meta(talent, NAMED_LEAVES)
end

local BASE_AURAS_HEADING = mod:localize("base_auras")
local TREE_AURAS_HEADING = mod:localize("tree_auras")
local AURAS_ORDER = NAMED_ORDER + #Keystone.ENTRIES
for i = 1, #Keystone.AURAS do
	local entry = Keystone.AURAS[i]
	group_fields[entry.talent] = AURA_LEAVES
	field_meta[GROUP .. "." .. entry.talent] = {
		order = AURAS_ORDER + (entry.base and 0 or #Keystone.AURAS) + i,
		section = "auras",
		heading = entry.base and BASE_AURAS_HEADING or TREE_AURAS_HEADING,
	}
	add_leaf_meta(entry.talent, AURA_LEAVES, true)
end

local EMPTY = Keystone.clear({})

---@class TalentsView
---@field player DL_PlayerObject|nil
---@field unit Unit|nil
---@field frame number|nil
---@field serial integer  bumped by every write; an entry part resamples when it differs
---@field profile DL_PlayerProfile|nil  nil for an empty seat (Player.profile(nil) is yours)
---@field is_local boolean
---@field index table<string, DL_BuffInstance>|nil  see view_index
---@field index_at integer|nil
---@field equipped_aura KeystoneEntry|nil  see view_equipped_aura
---@field equipped_aura_profile DL_PlayerProfile|nil  the profile it was found in
---@field equipped_aura_talents table|nil  that profile's talents table, then

---@type table<table, TalentsView>
local view_of = setmetatable({}, { __mode = "k" })

---@param view TalentsView
---@return table<string, DL_BuffInstance> | nil
local function view_index(view)
	if view.index_at ~= view.serial then
		view.index_at = view.serial
		local ok, index = false, nil
		if view.is_local and view.unit then
			ok, index = pcall(buff_index, view.unit, view.frame)
		end
		view.index = ok and index or nil
	end
	return view.index
end

---@param profile DL_PlayerProfile|nil
---@param cached_profile DL_PlayerProfile|nil
---@param cached_talents table|nil
---@return boolean
local function build_unchanged(profile, cached_profile, cached_talents)
	return profile == cached_profile and (profile and profile.talents) == cached_talents
end

---@param view TalentsView
---@return KeystoneEntry | nil
local function view_equipped_aura(view)
	local profile = view.profile
	if not build_unchanged(profile, view.equipped_aura_profile, view.equipped_aura_talents) then
		view.equipped_aura_profile = profile
		view.equipped_aura_talents = profile and profile.talents
		view.equipped_aura = profile and keystone_equipped_aura(profile) or nil
	end
	return view.equipped_aura
end

---@return number | nil started
local function timing_start()
	local stats = mod.hud_studio_source_stats
	return stats and stats.timing and stats.clock() or nil
end

---@param started number | nil
local function timing_stop(started)
	if started then
		local stats = mod.hud_studio_source_stats
		stats.ms.talents = (stats.ms.talents or 0) + (stats.clock() - started)
	end
end

local PART_IDENTITY = 1
local PART_EQUIPPED = 2

local PART_OF_LEAF = { id = PART_IDENTITY, name = PART_IDENTITY, icon = PART_IDENTITY, equipped = PART_EQUIPPED }

---@param entry KeystoneEntry
---@param state KeystoneState
---@param view TalentsView
---@param is_aura boolean
local function refresh_state(entry, state, view, is_aura)
	local index = view_index(view)
	if is_aura then
		if entry.kind == KIND_AURA then
			keystone_read_aura_state(entry, state, index, view.unit)
		elseif not pcall(keystone_read_aura_state, entry, state, index, view.unit) then
			keystone_clear_aura(state)
		end
	elseif not (state.equipped and view.is_local) then
		keystone_clear_state(state)
	elseif not pcall(keystone_read_state, entry, state, index, view.unit) then
		keystone_clear_state(state)
	end
	keystone_write_adaptive(state)

	if is_in_hub() then
		state.adaptive_progress_percent = 100
	end
end

---@param view TalentsView
---@param entry KeystoneEntry
---@param is_aura boolean
---@return table proxy
local function entry_proxy(view, entry, is_aura)
	local state = Keystone.clear({ id = entry.talent })
	local identity_generation = nil

	local wielded_icon, wielded_icon_at = nil, nil
	local equipped_at = nil
	local state_at = nil
	return setmetatable({}, {
		__index = function(_, leaf)

			if leaf == "_is_local" then
				return view.is_local
			end
			local part = PART_OF_LEAF[leaf]
			if leaf == "icon" and entry.icon_by_slot and view.is_local and view.unit then
				if wielded_icon_at ~= view.serial then
					wielded_icon_at = view.serial
					local ok, template = pcall(keystone_wielded_icon_template, entry, view.unit)
					wielded_icon = ok and template and talent_template_icon(template) or nil
				end
				if wielded_icon then
					return wielded_icon
				end
			end
			if part == PART_IDENTITY then
				local generation = localize_generation()
				if identity_generation ~= generation then
					identity_generation = generation
					keystone_identity(entry, state)
				end
				return state[leaf]
			end
			if equipped_at ~= view.serial then
				equipped_at = view.serial
				if not view.profile then
					state.equipped = false
				elseif is_aura then
					state.equipped = view_equipped_aura(view) == entry
				else
					state.equipped = talent_equipped(view.profile, entry.talent)
				end
			end
			if part == PART_EQUIPPED then
				return state.equipped
			end
			if state_at ~= view.serial then
				state_at = view.serial
				local started = timing_start()
				refresh_state(entry, state, view, is_aura)
				timing_stop(started)
			end
			return state[leaf]
		end,
	})
end

---@param order integer[]
---@param arrived_at table<integer, integer>
---@param view TalentsView
---@param own integer|nil  the registry index of the build's aura
local function fill_aura_order(order, arrived_at, view, own)
	local index = view_index(view)
	local count = 0

	if not index or is_in_hub() then
		if own then
			order[1] = own
			count = 1
		end
		for i = count + 1, #order do
			order[i] = nil
		end
		return
	end
	local auras = Keystone.AURAS
	for i = 1, #auras do
		if keystone_aura_on(index, auras[i]) then

			local arrived = i == own and 0 or arrived_at[i] or view.serial
			arrived_at[i] = arrived

			local slot = count
			while slot >= 1 and arrived_at[order[slot]] > arrived do
				order[slot + 1] = order[slot]
				slot = slot - 1
			end
			order[slot + 1] = i
			count = count + 1
		else
			arrived_at[i] = nil
		end
	end
	for i = count + 1, #order do
		order[i] = nil
	end
end

local AURA_INDEX_OF = {}
for i = 1, #Keystone.AURAS do
	AURA_INDEX_OF[Keystone.AURAS[i]] = i
end

---@return table talents
local function new_talents()
	local view = { player = nil, unit = nil, frame = nil, serial = 0, profile = nil, is_local = false }
	local by_talent = {}
	for i = 1, #Keystone.ENTRIES do
		local entry = Keystone.ENTRIES[i]
		by_talent[entry.talent] = entry_proxy(view, entry, false)

		Registry.describe_group(by_talent[entry.talent], NAMED_LEAVES)
	end

	local aura_proxies = {}
	for i = 1, #Keystone.AURAS do
		local entry = Keystone.AURAS[i]
		aura_proxies[i] = entry_proxy(view, entry, true)

		Registry.describe_group(aura_proxies[i], AURA_LEAVES)
		by_talent[entry.talent] = aura_proxies[i]
	end

	local slots = {}
	for field in pairs(SLOT_OF_FIELD) do
		slots[field] = { proxy = EMPTY, profile = nil, talents = nil }
	end

	local aura_order = {}
	local aura_arrived_at = {}
	local aura_order_at = nil

	local talents = setmetatable({ icon_frame = ICON_FRAME }, {
		__index = function(_, key)
			local aura_slot = AURA_SLOT_OF_FIELD[key]
			if aura_slot then
				if aura_order_at ~= view.serial then
					aura_order_at = view.serial
					local started = timing_start()
					local own = view_equipped_aura(view)
					fill_aura_order(aura_order, aura_arrived_at, view, own and AURA_INDEX_OF[own])
					timing_stop(started)
				end
				local index = aura_order[aura_slot]
				return index and aura_proxies[index] or EMPTY
			end
			local slot = slots[key]
			if not slot then
				return by_talent[key]
			end
			local profile = view.profile
			if not build_unchanged(profile, slot.profile, slot.talents) then
				slot.profile, slot.talents = profile, profile and profile.talents
				local entry = keystone_equipped_in_slot(profile, SLOT_OF_FIELD[key])
				slot.proxy = entry and by_talent[entry.talent] or EMPTY
			end
			return slot.proxy
		end,
	})
	view_of[talents] = view
	return talents
end

---@type PlayerField
local Field = {
	fields = { [GROUP] = group_fields },
	sections = {
		{ id = "identity", label = mod:localize("identity") },
		{ id = "status", label = mod:localize("status") },
		{ id = "stacks", label = mod:localize("stacks") },
		{ id = "cooldown", label = mod:localize("cooldown") },

		{ id = "keystones", label = mod:localize("keystones"), group = true },
		{ id = "auras", label = mod:localize("auras"), group = true },
	},
	field_meta = field_meta,
	write = function(values, player, unit, _, frame)
		local talents = values[GROUP]
		if not talents then
			talents = new_talents()
			values[GROUP] = talents
		end
		local view = view_of[talents]
		view.player, view.unit, view.frame = player, unit, frame
		view.serial = view.serial + 1

		view.profile = player and player_profile(player) or nil
		view.is_local = player ~= nil and player == player_local_player()
	end,
}

mod.hud_studio_player_talents = Field
return Field
