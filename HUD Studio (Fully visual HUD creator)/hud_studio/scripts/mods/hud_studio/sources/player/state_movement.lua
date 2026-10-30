---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_state_movement then
	return mod.hud_studio_player_state_movement
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Player = mod.dl.player

---@type PlayerField
local Field = {
	fields = {
		state = {
			moving = DataTypes.field("boolean", "whether player is moving"),
			sprinting = DataTypes.field("boolean", "whether player is sprinting"),
			sliding = DataTypes.field("boolean", "whether player is sliding"),
			crouching = DataTypes.local_field("boolean", "whether player is crouching"),
			dodging = DataTypes.field("boolean", "whether player is mid-dodge"),
			airborne = DataTypes.field("boolean", "whether player is off the ground, jumping or falling"),
			vaulting = DataTypes.field("boolean", "whether player is vaulting over an obstacle"),
		},
	},

	field_meta = {
		["state.moving"] = { section = "movement" },
		["state.sprinting"] = { section = "movement" },
		["state.sliding"] = { section = "movement" },
		["state.crouching"] = { section = "movement" },
		["state.dodging"] = { section = "movement" },
		["state.airborne"] = { section = "movement" },
		["state.vaulting"] = { section = "movement" },
	},
}

---@param values table                    per-slot output table, rewritten in place
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
function Field.write(values, player, unit)
	local state = values.state or {}
	values.state = state

	local unit_data = unit and Player.extensions(unit, "unit_data_system")
	local component = unit_data and unit_data:read_component("movement_state")
	if not component then
		state.sprinting, state.moving, state.sliding, state.crouching = false, false, false, false
		state.dodging, state.airborne, state.vaulting = false, false, false
		return
	end

	local method = component.method
	state.moving = method == "move_fwd" or method == "move_bwd" or method == "sprint"
	state.sprinting = method == "sprint"
	state.sliding = method == "sliding"
	state.crouching = component.is_crouching == true

	state.dodging = component.is_dodging == true or method == "dodging"
	state.airborne = method == "jumping" or method == "falling"
	state.vaulting = method == "vaulting"
end

mod.hud_studio_player_state_movement = Field
return Field
