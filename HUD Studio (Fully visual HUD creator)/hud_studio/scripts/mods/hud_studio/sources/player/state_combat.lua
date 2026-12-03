---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_state_combat then
	return mod.hud_studio_player_state_combat
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local StateCombatFields = mod:core(mod.hud_studio_state_combat_fields, "sources/player/fields/state/combat")
local write, write_defaults = StateCombatFields.write, StateCombatFields.write_defaults
local pcall = pcall

---@type PlayerField
local Field = {
	fields = {
		state = {
			attacking = DataTypes.boolean({ short = "Is Player mid-attack, melee or ranged?" }),
			blocking = DataTypes.boolean({ short = "Is Player blocking?" }),
			aiming = DataTypes.boolean({ short = "Is Player aiming?" }),
			invisible = DataTypes.boolean({
				short = "Is Player invisible to enemies?",
				long = "Works for teammates",
			}),
		},
	},

	field_meta = {
		["state.attacking"] = { section = "combat" },
		["state.blocking"] = { section = "combat" },
		["state.aiming"] = { section = "combat" },
		["state.invisible"] = { section = "combat" },
	},
	write = function(values, player, unit)
		local state = values.state or {}
		values.state = state

		if not unit or not pcall(write, state, unit) then
			write_defaults(state)
		end
	end,
}

mod.hud_studio_player_state_combat = Field
return Field
