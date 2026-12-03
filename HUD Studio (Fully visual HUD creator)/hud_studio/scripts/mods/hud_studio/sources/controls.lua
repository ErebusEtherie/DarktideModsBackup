---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_controls then
	return mod.hud_studio_controls
end

local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")

local now = mod.dl.time.now

---@type table<string, {name: string, label: string, mouse: boolean?}>
local KEYS = {
	space = { name = "space", label = "Space" },
	tab = { name = "tab", label = "Tab" },
	enter = { name = "enter", label = "Enter" },
	esc = { name = "esc", label = "Esc" },
	backspace = { name = "backspace", label = "Backspace" },
	caps_lock = { name = "caps lock", label = "Caps Lock" },
	left_shift = { name = "left shift", label = "Left Shift" },
	right_shift = { name = "right shift", label = "Right Shift" },
	left_ctrl = { name = "left ctrl", label = "Left Ctrl" },
	right_ctrl = { name = "right ctrl", label = "Right Ctrl" },
	left_alt = { name = "left alt", label = "Left Alt" },
	right_alt = { name = "right alt", label = "Right Alt" },
	up = { name = "up", label = "Arrow Up" },
	down = { name = "down", label = "Arrow Down" },
	left = { name = "left", label = "Arrow Left" },
	right = { name = "right", label = "Arrow Right" },
	insert = { name = "insert", label = "Insert" },
	delete = { name = "delete", label = "Delete" },
	home = { name = "home", label = "Home" },
	["end"] = { name = "end", label = "End" },
	page_up = { name = "page up", label = "Page Up" },
	page_down = { name = "page down", label = "Page Down" },
	comma = { name = "oem_comma", label = "," },
	period = { name = "oem_period", label = "." },
	minus = { name = "oem_minus", label = "-" },
	numpad_plus = { name = "numpad plus", label = "Numpad +" },
	numpad_minus = { name = "num minus", label = "Numpad -" },
	numpad_enter = { name = "numpad enter", label = "Numpad Enter" },
	mouse_left = { name = "left", label = "Mouse Left", mouse = true },
	mouse_right = { name = "right", label = "Mouse Right", mouse = true },
	mouse_middle = { name = "middle", label = "Mouse Middle", mouse = true },
	mouse_extra_1 = { name = "extra_1", label = "Mouse 4", mouse = true },
	mouse_extra_2 = { name = "extra_2", label = "Mouse 5", mouse = true },
}
for byte = string.byte("a"), string.byte("z") do
	local letter = string.char(byte)
	KEYS[letter] = { name = letter, label = letter:upper() }
end
for digit = 0, 9 do
	KEYS["digit_" .. digit] = { name = tostring(digit), label = tostring(digit) }
	KEYS["numpad_" .. digit] = { name = "numpad " .. digit, label = "Numpad " .. digit }
end
for f = 1, 12 do
	KEYS["f" .. f] = { name = "f" .. f, label = "F" .. f }
end

---@type table<string, {held: string?, pressed: string?, alias: string}>
local ACTIONS = {
	primary = { held = "action_one_hold", alias = "action_one" },
	secondary = { held = "action_two_hold", alias = "action_two" },
	special = { held = "weapon_extra_hold", alias = "weapon_extra" },
	reload = { held = "weapon_reload_hold", alias = "weapon_reload" },
	inspect = { held = "weapon_inspect_hold", alias = "weapon_inspect" },
	ability = { held = "combat_ability_hold", alias = "combat_ability" },
	blitz = { held = "grenade_ability_hold", alias = "grenade_ability" },
	interact = { held = "interact_hold", alias = "interact" },
	jump = { held = "jump_held", alias = "jump" },
	crouch = { held = "crouching", alias = "crouch" },
	sprint = { held = "sprinting", alias = "sprint" },
	scoreboard = { held = "tactical_overlay_hold", alias = "tactical_overlay" },
	com_wheel = { held = "com_wheel", alias = "com_wheel" },
	push_to_talk = { held = "voip_push_to_talk", alias = "voip_push_to_talk" },
	dodge = { pressed = "dodge", alias = "dodge" },
	ping = { pressed = "smart_tag", alias = "smart_tag" },
	quick_wield = { pressed = "quick_wield", alias = "quick_wield" },
	wield_melee = { pressed = "wield_1", alias = "wield_1" },
	wield_ranged = { pressed = "wield_2", alias = "wield_2" },

	wield_pocketable = { pressed = "wield_3", alias = "wield_3" },
	wield_stimm = { pressed = "wield_4", alias = "wield_4" },
	wield_device = { pressed = "wield_5", alias = "wield_5" },
}

local HELD = DataTypes.boolean({ short = "Down right now?" })
local HELD_SECONDS = DataTypes.number({
	short = "Seconds held",
	long = "0 while up",
})
local SINCE_PRESSED = DataTypes.number({
	short = "Seconds since last press",
	long = "math.huge if never; `< 0.3` flashes on a tap at any update rate",
})
local PRESSES = DataTypes.integer({
	short = "Presses since load",
	long = "Diff against block.state for an exact edge",
})
local KEYBIND = DataTypes.string({
	short = "Bound key as display text",
	long = "e.g. 1|SPACE|a mouse or gamepad glyph; same text the vanilla weapon/ability slots draw; "
		.. "follows rebinds; gamepad glyphs while a pad is in use; refreshed about once a second",
	example = "return actions.ability.keybind",
})
local HELD_FIELDS = { held = HELD, held_seconds = HELD_SECONDS, since_pressed = SINCE_PRESSED, presses = PRESSES }
local PRESS_FIELDS = { since_pressed = SINCE_PRESSED, presses = PRESSES }
local HELD_BIND_FIELDS =
	{ held = HELD, held_seconds = HELD_SECONDS, since_pressed = SINCE_PRESSED, presses = PRESSES, keybind = KEYBIND }
local PRESS_BIND_FIELDS = { since_pressed = SINCE_PRESSED, presses = PRESSES, keybind = KEYBIND }

local KEYBIND_REFRESH = 1
---@param alias string
---@return string
local function keybind_text(alias)

	local InputUtils = require("scripts/managers/input/input_utils")
	local text = InputUtils.input_text_for_current_input_device("Ingame", alias, false) or ""

	return (text:gsub("%[(.-)%]", "%1"))
end

---@class ControlState
---@field device table?         Keyboard / Mouse for a key; nil for an action
---@field index number|false?   the device's button index; false if the engine doesn't know the name
---@field name string?          a key's engine button name, resolved to `index` on first poll
---@field held_action string?   an action's "held" setting
---@field pressed_action string?  an action's "pressed" setting (pressed-only actions)
---@field held boolean
---@field held_since number
---@field pressed_at number?
---@field presses integer

---@type ControlState[]
local watched = {}

---@class Controls
local Controls = {}

function Controls.poll()
	local count = #watched
	if count == 0 then
		return
	end
	local Managers = _G.Managers
	local service = Managers.input and Managers.input:get_input_service("Ingame")

	local blocked = Managers.ui and Managers.ui:using_input(true)
	local t = now()
	for i = 1, count do
		local state = watched[i]
		local down, edge = false, false
		if not blocked then
			local device = state.device
			if device then
				local index = state.index
				if index == nil then

					local ok, found = pcall(device.button_index, state.name)
					index = ok and found or false
					state.index = index
				end
				down = index and device.button(index) > 0.5 or false
			elseif service then

				local held_action = state.held_action
				if held_action then
					down = service:has(held_action) and service:get(held_action) == true
				else
					local pressed_action = state.pressed_action
					edge = service:has(pressed_action) and service:get(pressed_action) == true
				end
			end
		end
		if down and not state.held then
			state.held_since = t
			edge = true
		end
		state.held = down
		if edge then
			state.pressed_at = t
			state.presses = state.presses + 1
		end
	end
end

---@param state ControlState
---@param leaf string
---@param holdable boolean
local function read_leaf(state, leaf, holdable)
	if leaf == "presses" then
		return state.presses
	elseif leaf == "since_pressed" then
		return state.pressed_at and (now() - state.pressed_at) or math.huge
	elseif holdable then
		if leaf == "held" then
			return state.held
		elseif leaf == "held_seconds" then
			return state.held and (now() - state.held_since) or 0
		end
	end
	return nil
end

---@param id string
---@param entries table<string, table>
---@param make_state fun(entry: table): ControlState
---@param holdable fun(entry: table): boolean
---@param field_meta table?
local function register_controls(id, entries, make_state, holdable, field_meta)
	local fields, group_proxies = {}, {}
	for entry_id, entry in pairs(entries) do
		local can_hold = holdable(entry)
		local alias = entry.alias
		if alias then
			fields[entry_id] = can_hold and HELD_BIND_FIELDS or PRESS_BIND_FIELDS
		else
			fields[entry_id] = can_hold and HELD_FIELDS or PRESS_FIELDS
		end
		local state, keybind, keybind_at
		group_proxies[entry_id] = setmetatable({}, {
			__index = function(_, leaf)
				if leaf == "keybind" then

					if not alias then
						return nil
					end
					local t = now()
					if not keybind_at or t - keybind_at >= KEYBIND_REFRESH then
						keybind, keybind_at = keybind_text(alias), t
					end
					return keybind
				end
				if not state then
					state = make_state(entry)
					state.held, state.held_since, state.presses = false, 0, 0
					watched[#watched + 1] = state
				end
				return read_leaf(state, leaf, can_hold)
			end,
		})
	end

	local values = setmetatable({}, {
		__index = function(_, key)
			return group_proxies[key]
		end,
	})

	Registry.register({
		id = id,
		kind = "pull",
		category = "controls",
		label = mod:localize("data_source_" .. id),
		fields = fields,
		field_meta = field_meta,

		hand_written_docs = true,
		example = "return " .. id .. "." .. (id == "keys" and "f" or "sprint") .. ".held",
		resolve = function()
			return values
		end,
	})
end

local KEY_ORDER = {}
for byte = string.byte("a"), string.byte("z") do
	KEY_ORDER[#KEY_ORDER + 1] = string.char(byte)
end
for digit = 0, 9 do
	KEY_ORDER[#KEY_ORDER + 1] = "digit_" .. digit
end
for _, key_id in ipairs({ "comma", "period", "minus" }) do
	KEY_ORDER[#KEY_ORDER + 1] = key_id
end
for f = 1, 12 do
	KEY_ORDER[#KEY_ORDER + 1] = "f" .. f
end
for _, key_id in ipairs({
	"space",
	"tab",
	"enter",
	"backspace",
	"esc",
	"caps_lock",
	"left_shift",
	"right_shift",
	"left_ctrl",
	"right_ctrl",
	"left_alt",
	"right_alt",
	"up",
	"down",
	"left",
	"right",
	"insert",
	"delete",
	"home",
	"end",
	"page_up",
	"page_down",
}) do
	KEY_ORDER[#KEY_ORDER + 1] = key_id
end
for digit = 0, 9 do
	KEY_ORDER[#KEY_ORDER + 1] = "numpad_" .. digit
end
for _, key_id in ipairs({
	"numpad_plus",
	"numpad_minus",
	"numpad_enter",
	"mouse_left",
	"mouse_right",
	"mouse_middle",
	"mouse_extra_1",
	"mouse_extra_2",
}) do
	KEY_ORDER[#KEY_ORDER + 1] = key_id
end

local key_meta = {}
for key_id, key in pairs(KEYS) do
	key_meta[key_id] = { label = key.label }
end
for position, key_id in ipairs(KEY_ORDER) do
	key_meta[key_id].order = position
end

register_controls("keys", KEYS, function(key)
	return { device = key.mouse and _G.Mouse or _G.Keyboard, name = key.name }
end, function()
	return true
end, key_meta)

register_controls("actions", ACTIONS, function(action)
	return { held_action = action.held, pressed_action = action.pressed }
end, function(action)
	return action.held ~= nil
end)

mod.hud_studio_controls = Controls
return Controls
