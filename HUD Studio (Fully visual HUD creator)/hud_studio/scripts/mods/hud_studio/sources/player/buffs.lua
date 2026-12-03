---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_buffs then
	return mod.hud_studio_player_buffs
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Keystone = mod:core(mod.hud_studio_player_keystone_read, "sources/player/reads/keystone_read")
local Buff = mod:core(mod.hud_studio_player_buff_read, "sources/player/reads/buff_read")
local Talent = mod:core(mod.hud_studio_player_talent_read, "sources/player/reads/talent_read")
local TraitInfo = mod:core(mod.hud_studio_trait_info, "sources/player/reads/trait_info")
local Localize = mod:core(mod.hud_studio_source_localize, "sources/localize")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")

mod:core(mod.hud_studio_recent_buffs, "sources/player/reads/recent_buffs")

local Player = mod.dl.player
local is_in_hub = mod.dl.gameplay.is_in_hub
local machine_to_human_text = mod.dl.str.machine_to_human_text
local pcall = pcall
local player_local_player = Player.local_player
local buff_index = Buff.index
local keystone_read_buff = Keystone.read_buff
local keystone_clear_state = Keystone.clear_state
local keystone_write_adaptive = Keystone.write_adaptive
local talent_template_icon = Talent.template_icon
local talent_resolve_buff_icon = Talent.resolve_buff_icon
local buff_resolve_id = Buff.resolve_id
local wielded_slot_read = WieldedSlot.read
local player_extensions = Player.extensions
local trait_info_icon = TraitInfo.icon
local string_find = string.find
local string_match = string.match
local talent_icon = Talent.icon

local function resolve_wildcard(index, buff_id, unit)
	return buff_resolve_id(index, buff_id, wielded_slot_read(player_extensions(unit, "unit_data_system")))
end

local GROUP = "buffs"

---@type LeafOption[]
local BUFF_ID_OPTIONS = { { id = "buff_id", text = true, default = "", picker = "buff" } }

---@class BuffsView
---@field unit Unit|nil
---@field frame number|nil
---@field serial integer  bumped per write; a Buff ID resamples when its stamp differs
---@field is_local boolean

local states_of = setmetatable({}, { __mode = "k" })

---@return number | nil started
local function timing_start()
	local stats = mod.hud_studio_source_stats
	return stats and stats.timing and stats.clock() or nil
end

---@param started number | nil
local function timing_stop(started)
	if started then
		local stats = mod.hud_studio_source_stats
		stats.ms.buffs = (stats.ms.buffs or 0) + (stats.clock() - started)
	end
end

---@param buff_id string
---@return string|nil
local function class_prefix(buff_id)
	return string_match(buff_id, "^([^_]+)_")
end

local template_ids = {}
---@param buff_id string
---@return string
local function template_id(buff_id)
	local id = template_ids[buff_id]
	if not id then
		id = (buff_id:gsub("%*$", ""))
		template_ids[buff_id] = id
	end
	return id
end

---@param talent_id string
---@return string|nil
local function talent_name(talent_id)
	local ok, name = pcall(Talent.name, class_prefix(talent_id), talent_id)
	return ok and name or nil
end

---@param buff_id string
---@return string
local function display_name(buff_id)
	local ok, item = pcall(TraitInfo.for_buff, buff_id)
	if ok and item and item.name then
		return item.name
	end
	local BuffTemplates = mod:original_require("scripts/settings/buff/buff_templates")
	local template = BuffTemplates and BuffTemplates[template_id(buff_id)]
	if type(template) == "table" then
		if template.display_title then
			return Localize.game(template.display_title)
		end
		local related = template.related_talents
		local related_name = related and related[1] and talent_name(related[1])
		if related_name then
			return related_name
		end
	end
	local own_name = talent_name(buff_id)
	if own_name then
		return own_name
	end
	local stimm = buff_id:match("^syringe_(.-)_buff%*?$")
	if stimm then
		return machine_to_human_text(stimm) .. " Stimm"
	end
	return (machine_to_human_text((buff_id:gsub("%*", ""))))
end

local talent_icons = {}
---@param buff_id string
---@return table|nil
local function own_talent_icon(buff_id)
	local descriptor = talent_icons[buff_id]
	if descriptor == nil then
		local ok, found = pcall(talent_icon, class_prefix(buff_id), buff_id)
		descriptor = ok and found or false
		talent_icons[buff_id] = descriptor
	end
	return descriptor or nil
end

---@param group table
---@param options table<string, string>
---@return KeystoneState | nil
local function state_for(group, options)
	local buff_id = options.buff_id
	if buff_id == "" then
		return nil
	end
	local view = group._view
	if not view then
		return nil
	end
	local states = states_of[view]
	if not states then
		states = {}
		states_of[view] = states
	end
	local entry = states[buff_id]
	if not entry then
		entry = { state = Keystone.clear({ id = buff_id, name = display_name(buff_id) }), at = nil }
		states[buff_id] = entry
	end
	if entry.at ~= view.serial then
		entry.at = view.serial
		local state = entry.state
		local started = timing_start()
		local index = nil
		if view.is_local and view.unit then
			local ok, built = pcall(buff_index, view.unit, view.frame)
			index = ok and built or nil
		end
		local read_id = buff_id
		if index and string_find(buff_id, "*", 1, true) then
			local ok, resolved = pcall(resolve_wildcard, index, buff_id, view.unit)
			read_id = ok and resolved or buff_id
		end
		if not pcall(keystone_read_buff, read_id, state, index, view.unit) then
			keystone_clear_state(state)
		end
		keystone_write_adaptive(state)

		if is_in_hub() then
			state.adaptive_progress_percent = 100
		end
		timing_stop(started)
	end
	return entry.state
end

local EMPTY = Keystone.clear({})

---@param leaf string
---@return fun(group: table, options: table<string, string>): any
local function resolve_leaf(leaf)
	return function(group, options)
		local state = state_for(group, options)
		return (state or EMPTY)[leaf]
	end
end

---@param group table
---@param options table<string, string>
---@return table | nil
local function resolve_icon(group, options)
	local buff_id = options.buff_id
	local base = buff_id ~= "" and (talent_template_icon(template_id(buff_id)) or trait_info_icon(buff_id) or own_talent_icon(buff_id)) or nil
	if not base then
		return nil
	end
	return talent_resolve_buff_icon(state_for(group, options) or EMPTY, options, base)
end

local ICON_OPTIONS = { BUFF_ID_OPTIONS[1] }
for i = 1, #Talent.BUFF_ICON_OPTIONS do
	ICON_OPTIONS[#ICON_OPTIONS + 1] = Talent.BUFF_ICON_OPTIONS[i]
end

local LEAVES = {
	{ "id", DataTypes.string, "The Buff ID this reads", "identity" },
	{ "name", DataTypes.string, "A blessing's or talent's in-game name, else the Buff ID tidied for display", "identity" },
	{ "icon", DataTypes.material, "The buff's buff bar icon", "identity" },
	{ "is_active", DataTypes.boolean, "On you now? A proc: its effect is running", "status" },
	{ "active_seconds", DataTypes.number, "Seconds left on the buff", "status" },
	{ "active_progress_percent", DataTypes.percent, "Time left, 100 to 0", "status" },
	{ "buff_bar_progress_percent", DataTypes.percent, "The vanilla buff bar's fill for it, 0 to 100", "status" },
	{
		"adaptive_progress_percent",
		DataTypes.percent,
		"Cooldown, else time left, else stack timer, else a keystone's build-up stacks %; 0 idle, 100 passive",
		"status",
	},
	{ "stacks", DataTypes.integer, "Current stacks", "stacks" },
	{ "max_stacks", DataTypes.integer, "Stack cap", "stacks" },
	{ "stacks_percent", DataTypes.percent, "Stacks as % of the cap", "stacks" },
	{ "at_max_stacks", DataTypes.boolean, "At the stack cap?", "stacks" },
	{ "stack_seconds", DataTypes.number, "Seconds until the next stack drops", "stacks" },
	{ "stack_progress_percent", DataTypes.percent, "Time left until the next stack drops, 100 to 0", "stacks" },
	{ "zero_stacks_seconds", DataTypes.number, "Seconds until every stack has dropped", "stacks" },
	{ "zero_stacks_percent", DataTypes.percent, "Time left until every stack has dropped, 100 (full cap) to 0", "stacks" },
	{ "is_on_cooldown", DataTypes.boolean, "A proc is cooling down?", "cooldown" },
	{ "cooldown_seconds", DataTypes.number, "Seconds until the proc is ready", "cooldown" },
	{ "cooldown_progress_percent", DataTypes.percent, "Proc cooldown progress, 0 to 100", "cooldown" },
}

local ID_LONG = "Reads the buff named by **Buff ID**. Pick one with the Search button; a `*` matches "
	.. "any text, so one ID covers a blessing on any weapon. Reads empty while the buff isn't on you."
local ID_EXAMPLE = [[
	-- Code mode: name the buff with with_options
	return with_options(player_1.buffs, "stacks", { buff_id = "veteran_snipers_focus_stat_buff" })
]]

local group_fields = {}
local field_meta = { [GROUP] = { label = mod:localize("data_source_buffs") } }
for i = 1, #LEAVES do
	local id, constructor, short, section = LEAVES[i][1], LEAVES[i][2], LEAVES[i][3], LEAVES[i][4]
	group_fields[id] = constructor({
		short = short,
		long = id == "id" and ID_LONG or nil,
		example = id == "id" and ID_EXAMPLE or nil,
		local_only = true,
		options = id == "icon" and ICON_OPTIONS or BUFF_ID_OPTIONS,
		resolve = id == "icon" and resolve_icon or resolve_leaf(id),
	})
	field_meta[GROUP .. "." .. id] = { order = i, section = section }
end

---@type PlayerField
local Field = {
	fields = { [GROUP] = group_fields },
	sections = {
		{ id = "identity", label = mod:localize("identity") },
		{ id = "status", label = mod:localize("status") },
		{ id = "stacks", label = mod:localize("stacks") },
		{ id = "cooldown", label = mod:localize("cooldown") },
	},
	field_meta = field_meta,
	ingredients = { [GROUP] = { "_view" } },
	write = function(values, player, unit, _, frame)
		local buffs = values[GROUP]
		if not buffs then

			local view = { unit = nil, frame = nil, serial = 0, is_local = false }
			buffs = setmetatable({ _view = view }, { __index = EMPTY })
			values[GROUP] = buffs
		end
		local view = buffs._view
		view.unit, view.frame = unit, frame
		view.serial = view.serial + 1
		view.is_local = player ~= nil and player == player_local_player()
	end,
}

mod.hud_studio_player_buffs = Field
return Field
