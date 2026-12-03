---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_visibility then
	return mod.hud_studio_visibility
end

local Conditions = mod:core(mod.hud_studio_conditions, "blocks/conditions")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")

---@class Visibility
local Visibility = {}

Visibility.FIELD = "visible"

Visibility.PLAYERS_FIELD = "players"

Visibility.BLOCK_SCOPE = { "sources", "my", "state", "block", "t", "dt", "became_visible", "gamemode" }

---@alias VisibilityMode "source"|"code"|"variable"|"conditions"
---@alias EyeState "auto"|"on"|"off"

Visibility.DEFAULT_MODE = "conditions"

Visibility.PLAYER_COUNT = 4

---@class PlayerCheck
---@field value string   the key stored under carrier.players[player_id]
---@field text string    the checkbox caption
---@field field string   the player_N source field path the runtime resolves
---@field slot integer?  restricts the check to one slot's checklist; nil offers it on all of them
---@field legacy boolean?  no longer offered: still evaluated, and its button shows only while ticked
Visibility.PLAYER_CHECKS = {

	{
		value = "spectating",
		text = mod:localize("visibility_option_spectating"),
		field = "state.spectating",
		slot = 1,
	},

	{ value = "alive", text = mod:localize("visibility_option_alive"), field = "state.alive", legacy = true },
	{ value = "in_play", text = mod:localize("visibility_option_in_play"), field = "state.in_play" },
	{ value = "hogtied", text = mod:localize("visibility_option_hogtied"), field = "state.hogtied" },
	{ value = "dead", text = mod:localize("visibility_option_dead"), field = "state.dead" },
	{ value = "in_party", text = mod:localize("visibility_option_in_party"), field = "state.in_party" },
}

local options_for_slot = {}

---@param slot integer
---@return table[] options  { { value, text, tooltip, legacy }, ... }
local function slot_options(slot)
	local options = options_for_slot[slot]
	if options then
		return options
	end
	options = {}
	local player_name = mod:localize("data_source_player_" .. slot)
	for i = 1, #Visibility.PLAYER_CHECKS do
		local check = Visibility.PLAYER_CHECKS[i]
		if check.slot == nil or check.slot == slot then
			options[#options + 1] = {
				value = check.value,
				text = check.text,
				legacy = check.legacy,
				tooltip = {
					text = mod:localize("visibility_option_" .. check.value .. "_tooltip", player_name),
					description = mod:localize("b_form_filter_tooltip"),
				},
			}
		end
	end
	options_for_slot[slot] = options
	return options
end

local PLAYER_IDS = {}
for slot = 1, Visibility.PLAYER_COUNT do
	PLAYER_IDS[slot] = "player_" .. slot
end

---@param slot integer
---@return string
function Visibility.player_id(slot)
	return PLAYER_IDS[slot] or ("player_" .. slot)
end

---@param carrier Block|BlockData|Node
---@param player_id string
---@param check_id string
---@return boolean
function Visibility.player_check(carrier, player_id, check_id)
	local players = carrier and carrier[Visibility.PLAYERS_FIELD]
	local row = players and players[player_id]
	return (row and row[check_id]) == true
end

local function prune_players(carrier)
	local players = carrier[Visibility.PLAYERS_FIELD]
	if not players then
		return
	end
	local any_row = false
	for player_id, row in pairs(players) do
		if next(row) == nil then
			players[player_id] = nil
		else
			any_row = true
		end
	end
	if not any_row then
		carrier[Visibility.PLAYERS_FIELD] = nil
	end
end

---@param carrier Block|BlockData|Node
---@param player_id string
---@param check_id string
function Visibility.toggle_player_check(carrier, player_id, check_id)
	local players = carrier[Visibility.PLAYERS_FIELD]
	if not players then
		players = {}
		carrier[Visibility.PLAYERS_FIELD] = players
	end
	local row = players[player_id]
	if not row then
		row = {}
		players[player_id] = row
	end
	row[check_id] = (not row[check_id]) or nil
	prune_players(carrier)
end

Visibility.FILTER_FIELDS = { "gamemodes", "classes" }

---@param block Block|BlockData|Node|nil
---@return boolean
function Visibility.filters_active(block)
	if not block then
		return false
	end
	local fields = Visibility.FILTER_FIELDS
	for i = 1, #fields do
		local set = block[fields[i]]
		if type(set) == "table" then
			return true
		end
	end
	return false
end

---@param carrier Block|BlockData|Node|nil
---@return boolean
function Visibility.players_active(carrier)
	local players = carrier and carrier[Visibility.PLAYERS_FIELD]
	if not players then
		return false
	end
	for _, row in pairs(players) do
		if next(row) ~= nil then
			return true
		end
	end
	return false
end

---@param rec table|nil
---@return VisibilityMode
local function mode_of(rec)
	local kind = rec and rec.kind
	if kind == "code" then
		return "code"
	elseif kind == "source" then
		return "source"
	elseif kind == "variable" then
		return "variable"
	end
	return Visibility.DEFAULT_MODE
end

---@param rec table|nil
---@return boolean
local function rec_is_dynamic(rec)
	if not rec then
		return false
	end
	local mode = mode_of(rec)
	if mode == "code" then
		return type(rec.body) == "string" and rec.body:find("%S") ~= nil
	elseif mode == "source" then
		return rec.source ~= nil and rec.field ~= nil
	elseif mode == "variable" then
		return rec.variable ~= nil
	end
	local spec = rec.conditions
	return type(spec) == "table" and type(spec.rows) == "table" and #spec.rows > 0
end

---@param rec table|nil
---@return boolean
local function rec_is_bound(rec)
	if mode_of(rec) ~= "conditions" then
		return true
	end
	local spec = rec and rec.conditions
	return type(spec) == "table" and type(spec.rows) == "table" and #spec.rows > 0
end

---@param node Node
---@return boolean
function Visibility.node_is_bound(node)
	local value = node.callbacks and node.callbacks.value
	return rec_is_bound(value and value.visible) or Visibility.players_active(node)
end

---@param block Block|BlockData
---@return boolean
function Visibility.block_is_bound(block)
	return rec_is_bound(block and block.visible) or Visibility.players_active(block)
end

---@param rec table|nil
---@return boolean
local function opacity_is_bound(rec)
	return (rec ~= nil and rec.kind == "thresholds") or Schema.is_resolved(rec)
end

---@param node Node
---@return boolean
function Visibility.node_has_timing(node)
	local value = node.callbacks and node.callbacks.value
	return Visibility.node_is_bound(node) or opacity_is_bound(value and value.opacity)
end

---@param block Block|BlockData
---@return boolean
function Visibility.block_has_timing(block)
	return Visibility.block_is_bound(block) or opacity_is_bound(block and block.opacity)
end

---@param on boolean|nil
---@param dynamic boolean
---@return EyeState
local function eye_state_of(on, dynamic)
	if on == false then
		return "off"
	elseif on == true then
		return "on"
	end
	return dynamic and "auto" or "on"
end

---@param state EyeState
---@param dynamic boolean
---@return EyeState
function Visibility.next_eye_state(state, dynamic)
	if not dynamic then
		return state == "off" and "on" or "off"
	end
	if state == "off" then
		return "on"
	elseif state == "on" then
		return "auto"
	end
	return "off"
end

---@param node Node
---@return VisibilityMode
function Visibility.node_mode(node)
	local value = node.callbacks and node.callbacks.value
	return mode_of(value and value.visible)
end

---@param node Node
---@return table|nil
local function node_rec(node)
	local value = node.callbacks and node.callbacks.value
	return value and value.visible
end

---@param node Node
---@return boolean
function Visibility.node_is_dynamic(node)
	return rec_is_dynamic(node_rec(node)) or Visibility.players_active(node) or Visibility.filters_active(node)
end

---@param node Node
---@return boolean
function Visibility.node_shown(node)
	return not (node.style and node.style.visible == false)
end

---@param node Node
---@param on boolean
function Visibility.set_node_shown(node, on)
	node.style = node.style or {}

	if on then
		node.style.visible = nil
	else
		node.style.visible = false
	end
end

---@param node Node
---@return EyeState
function Visibility.node_eye_state(node)
	local on = node.style and node.style.visible
	return eye_state_of(on, Visibility.node_is_dynamic(node))
end

---@param node Node
---@param state EyeState
function Visibility.set_node_eye_state(node, state)
	node.style = node.style or {}
	if state == "off" then
		node.style.visible = false
	elseif state == "on" and Visibility.node_is_dynamic(node) then
		node.style.visible = true
	else
		node.style.visible = nil
	end
end

---@param node Node
---@return table|nil
function Visibility.node_conditions(node)
	local rec = node_rec(node)
	if rec and mode_of(rec) == "conditions" then
		return rec.conditions
	end
	return nil
end

---@param node Node
---@return table spec
function Visibility.ensure_node_conditions(node)
	node.callbacks = node.callbacks or {}
	node.callbacks.value = node.callbacks.value or {}
	local rec = node.callbacks.value[Visibility.FIELD]
	if not rec then
		rec = {}
		node.callbacks.value[Visibility.FIELD] = rec
	end
	rec.kind = "conditions"
	return Visibility.ensure_conditions(rec)
end

---@param block Block|BlockData
---@return VisibilityMode
function Visibility.block_mode(block)
	return mode_of(block and block.visible)
end

---@param block Block|BlockData
---@return boolean
function Visibility.block_is_dynamic(block)
	return rec_is_dynamic(block and block.visible)
		or Visibility.players_active(block)
		or Visibility.filters_active(block)
end

---@param block Block|BlockData
---@return boolean
function Visibility.block_shown(block)
	local rec = block and block.visible
	return not (rec and rec.on == false)
end

local function rec_has_payload(rec)
	if not rec then
		return false
	end
	if type(rec.body) == "string" and rec.body ~= "" then
		return true
	end
	if rec.source ~= nil or rec.field ~= nil then
		return true
	end
	return rec.conditions ~= nil
end

---@param block Block|BlockData
---@param on boolean
function Visibility.set_block_shown(block, on)
	local rec = block.visible
	if on then
		if rec then
			rec.on = nil
			if not rec_has_payload(rec) then
				block.visible = nil
			end
		end
	else
		rec = rec or { kind = Visibility.DEFAULT_MODE }
		rec.on = false
		block.visible = rec
	end
end

---@param block Block|BlockData
---@return EyeState
function Visibility.block_eye_state(block)
	local rec = block and block.visible
	return eye_state_of(rec and rec.on, Visibility.block_is_dynamic(block))
end

---@param block Block|BlockData
---@param state EyeState
function Visibility.set_block_eye_state(block, state)
	if not Visibility.block_is_dynamic(block) then
		Visibility.set_block_shown(block, state ~= "off")
		return
	end
	local rec = block.visible or { kind = Visibility.DEFAULT_MODE }
	block.visible = rec
	if state == "off" then
		rec.on = false
	elseif state == "on" then
		rec.on = true
	else
		rec.on = nil
	end
end

---@param block Block|BlockData
---@return table|nil
function Visibility.block_conditions(block)
	local rec = block and block.visible
	if rec and mode_of(rec) == "conditions" then
		return rec.conditions
	end
	return nil
end

---@param block Block|BlockData
---@return table spec
function Visibility.ensure_block_conditions(block)
	local rec = block.visible or {}
	rec.kind = "conditions"
	block.visible = rec
	return Visibility.ensure_conditions(rec)
end

---@param rec table  a Binding record (block.visible, or node.callbacks.value.visible)
---@return table spec
function Visibility.ensure_conditions(rec)
	rec.conditions = Conditions.normalize(rec.conditions)
	return rec.conditions
end

local TOGGLE_ROW_GAP = 7

---@param carrier Block|BlockData|Node
---@return table[] rows
function Visibility.player_toggles(carrier)
	local rows = {}
	for slot = 1, Visibility.PLAYER_COUNT do
		local player_id = Visibility.player_id(slot)
		local label = mod:localize("data_source_player_" .. slot)
		rows[slot] = Control.toggles({
			gap = TOGGLE_ROW_GAP,
			left_label = label,

			quick = {
				key = player_id,
				label = label,
				active = function()
					local players = carrier[Visibility.PLAYERS_FIELD]
					local row = players and players[player_id]
					return row ~= nil and next(row) ~= nil
				end,
			},
			items = slot_options(slot),
			is_on = function(check_id)
				return Visibility.player_check(carrier, player_id, check_id)
			end,
			toggle = function(check_id)
				Visibility.toggle_player_check(carrier, player_id, check_id)
			end,
		})
	end
	return rows
end

local FILTER_PAD_TOP = 0
local FILTER_PAD_BOTTOM = 2

---@param tooltip_id string  "b_form_filter_gamemode_tooltip" | "b_form_filter_class_tooltip"
---@param name_id string     loc key of the option's short name; its full name is <name_id>_full
---@return TooltipSpec
local function filter_tooltip(tooltip_id, name_id)
	return {
		text = mod:localize(tooltip_id, mod:localize(name_id .. "_full")),
		description = mod:localize("b_form_filter_tooltip"),
	}
end

---@param value string
---@param name_id string
local function gamemode_option(value, name_id)
	return {
		value = value,
		text = mod:localize(name_id),
		tooltip = filter_tooltip("b_form_filter_gamemode_tooltip", name_id),
	}
end

---@param value string
---@param emblem string
---@param name_id string
local function class_option(value, emblem, name_id)
	return {
		value = value,
		text = emblem .. " " .. mod:localize(name_id),
		tooltip = filter_tooltip("b_form_filter_class_tooltip", name_id),
	}
end

local gamemode_options, class_options

local function ensure_filter_options()
	if gamemode_options then
		return
	end

	gamemode_options = {
		gamemode_option("mission", "gamemode_mission"),
		gamemode_option("mourningstar", "gamemode_hub"),
		gamemode_option("meatgrinder", "gamemode_practice"),
	}

	local glyphs = mod.dl.icons.icons
	class_options = {
		class_option("veteran", glyphs.emblem_veteran, "class_veteran"),
		class_option("psyker", glyphs.emblem_psyker, "class_psyker"),
		class_option("zealot", glyphs.emblem_zealot, "class_zealot"),
		class_option("ogryn", glyphs.emblem_ogryn, "class_ogryn"),
		class_option("adamant", glyphs.emblem_arbitrator, "class_arbites"),
		class_option("broker", glyphs.emblem_hive_scum, "class_hive_scum"),
		class_option("cryptic", glyphs.emblem_skitarii, "class_skitarii"),
	}
end

---@return table[]
function Visibility.class_options()
	ensure_filter_options()
	return class_options
end

---@param carrier Block|Node
---@param field string             "gamemodes" | "classes"
---@param left_label string
---@param options table[]          { { value, text }, ... }
local function filter_toggles(carrier, field, left_label, options)
	local function is_on(value)
		local set = carrier[field]
		return set ~= nil and set[value] == true
	end

	local function toggle(value)
		local set = carrier[field] or {}
		set[value] = (not set[value]) or nil
		carrier[field] = next(set) ~= nil and set or nil
	end

	return Control.toggles({
		gap = TOGGLE_ROW_GAP,
		left_label = left_label,
		items = options,
		is_on = is_on,
		toggle = toggle,
	})
end

---@param carrier Block|Node
---@return FormSection
function Visibility.filter_section(carrier)
	ensure_filter_options()
	return {
		key = "filters",
		flat = true,
		pad_top = FILTER_PAD_TOP,
		pad_bottom = FILTER_PAD_BOTTOM,
		rows = {
			filter_toggles(carrier, "gamemodes", mod:localize("gamemodes"), gamemode_options),
			filter_toggles(carrier, "classes", mod:localize("classes"), class_options),
		},
	}
end

local revealed = setmetatable({}, { __mode = "k" })

local MENU_WIDTHS = { quick_conditions = 112 }

---@param carrier Block|BlockData|Node
---@param candidates table[]   checklist rows, mutated in place (gains `hidden`)
---@param menu_key string       "quick_conditions"
---@return FormControl action  the header-bar menu
function Visibility.quick_conditions(carrier, candidates, menu_key)
	local function is_shown(quick)
		if quick.active() then
			return true
		end
		local set = revealed[carrier]
		return set ~= nil and set[quick.key] == true
	end

	for i = 1, #candidates do
		local quick = candidates[i].quick
		candidates[i].hidden = function()
			return not is_shown(quick)
		end
	end

	return Control.button({

		action = "open_menu",
		width = MENU_WIDTHS[menu_key],
		text = mod:localize(menu_key),
		button_opts = {
			tooltip = { id = menu_key .. "_tooltip" },
		},

		no_undo = true,

		get = function()
			return nil
		end,
		set = function(key)
			local set = revealed[carrier]
			if not set then
				set = {}
				revealed[carrier] = set
			end
			set[key] = (not set[key]) or nil
		end,

		unfolds = function(key)
			for i = 1, #candidates do
				local quick = candidates[i].quick
				if quick.key == key then
					return is_shown(quick)
				end
			end
			return false
		end,

		options = function()
			local options = {}
			for i = 1, #candidates do
				local quick = candidates[i].quick
				options[i] = {
					value = quick.key,
					text = is_shown(quick) and mod:localize("quick_condition_shown", quick.label) or quick.label,
				}
			end
			return options
		end,
	})
end

mod.hud_studio_visibility = Visibility

return Visibility
