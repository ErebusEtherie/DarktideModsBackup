---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_state_team then
	return mod.hud_studio_player_state_team
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local StateTeamFields = mod:core(mod.hud_studio_state_team_fields, "sources/player/fields/state/team")
local write = StateTeamFields.write

---@type PlayerField
local Field = {
	fields = {
		state = {
			in_coherency = DataTypes.boolean({ short = "Is Player in coherency with anyone?" }),
			coherency_count = DataTypes.number({
				short = "Game's own coherency count",
				long = "Player counts themselves; 1 when alone",
			}),
			coherency_others = DataTypes.number({ short = "Other Players in coherency with Player" }),
			in_your_coherency = DataTypes.boolean({
				short = "Is Player in coherency with (You)?",
				long = "Always false on your own slot",
			}),
			in_party = DataTypes.boolean({ short = "Is slot occupied and in your party?" }),

			bot = DataTypes.boolean({ short = "Is slot occupied by a bot?" }),
			local_player = DataTypes.boolean({ short = "Is slot occupied by (You)?" }),

			talking = DataTypes.boolean({ short = "Is Player speaking on voice chat?" }),

			spectating = DataTypes.boolean({ short = "Are you spectating?", local_only = true }),

			spectated = DataTypes.boolean({ short = "Is Player the one you are watching?" }),
		},
	},

	field_meta = {
		["state.bot"] = { section = "identity" },
		["state.local_player"] = { section = "identity" },
		["state.in_party"] = { section = "team" },
		["state.in_coherency"] = { section = "team" },
		["state.coherency_count"] = { section = "team" },
		["state.coherency_others"] = { section = "team" },
		["state.in_your_coherency"] = { section = "team" },
		["state.talking"] = { section = "team" },
		["state.spectating"] = { section = "team" },
		["state.spectated"] = { section = "team" },
	},
	write = function(values, player, unit)
		local state = values.state or {}
		values.state = state

		write(state, player, unit)
	end,
}

mod.hud_studio_player_state_team = Field
return Field
