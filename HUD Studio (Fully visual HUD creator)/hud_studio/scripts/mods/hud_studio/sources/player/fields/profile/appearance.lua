---@class mod
local mod = get_mod("hud_studio")

if mod.hud_studio_appearance_fields then
	return mod.hud_studio_appearance_fields
end

local Appearance = mod:core(mod.hud_studio_player_appearance_read, "sources/player/reads/appearance_read")

local appearance_portrait, appearance_release, appearance_settle, read =
	Appearance.portrait, Appearance.release, Appearance.settle, Appearance.read

local pairs = pairs

---@type table<table, table>
local slot_state = setmetatable({}, { __mode = "k" })

local PROFILE_METATABLE = {
	__index = function(out, key)
		if key == "portrait" then
			return appearance_portrait(slot_state[out], false)
		end
		if key == "_portrait_unframed" then
			return appearance_portrait(slot_state[out], true)
		end
		if key == "_portrait_untinted" then
			return appearance_portrait(slot_state[out], false, true)
		end
		if key == "_portrait_unframed_untinted" then
			return appearance_portrait(slot_state[out], true, true)
		end
		return nil
	end,
}

---@class AppearanceFields : FieldWriter
local AppearanceFields = {}

local PART_KEY = { full = "portrait", head = "_portrait_unframed", frame = "_portrait_frame" }

local UNTINTED_PART_KEY = { full = "_portrait_untinted", head = "_portrait_unframed_untinted", frame = "_portrait_frame" }

---@param group table
---@param options table<string, string>
---@return table|nil
function AppearanceFields.resolve_portrait(group, options)
	local keys = options.tint_when_dead == "no" and UNTINTED_PART_KEY or PART_KEY
	return group[keys[options.part] or keys.full]
end

---@param out table
local function write_defaults_local(out)
	out.insignia, out._portrait_frame = nil, nil
end

AppearanceFields.write_defaults = write_defaults_local

---@param out table                       the slot's `profile` group, rewritten in place
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
function AppearanceFields.write(out, player, unit)
	local state = slot_state[out]
	if not state then
		state = {}
		slot_state[out] = state

		setmetatable(out, PROFILE_METATABLE)
	end

	out.insignia, out._portrait_frame = read(state, player, unit)
end

function AppearanceFields.clear_cached()
	appearance_settle()
	for out, state in pairs(slot_state) do
		appearance_release(state)
		write_defaults_local(out)
	end
end

mod.hud_studio_appearance_fields = AppearanceFields

return AppearanceFields
