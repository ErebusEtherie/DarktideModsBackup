---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_state_movement then
	return mod.hud_studio_player_state_movement
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local StateMovementFields = mod:core(mod.hud_studio_state_movement_fields, "sources/player/fields/state/movement")
local write = StateMovementFields.write

---@type PlayerField
local Field = {
	fields = {
		state = {
			moving = DataTypes.boolean({ short = "Is Player moving?" }),
			sprinting = DataTypes.boolean({ short = "Is Player sprinting?" }),
			sliding = DataTypes.boolean({ short = "Is Player sliding?" }),
			crouching = DataTypes.boolean({ short = "Is Player crouching?", local_only = true }),
			dodging = DataTypes.boolean({ short = "Is Player mid-dodge?" }),
			airborne = DataTypes.boolean({ short = "Is Player jumping or falling?" }),
			vaulting = DataTypes.boolean({ short = "Is Player vaulting an obstacle?" }),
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
	write = function(values, player, unit)
		local state = values.state or {}
		values.state = state

		write(state, unit)
	end,
}

mod.hud_studio_player_state_movement = Field
return Field
