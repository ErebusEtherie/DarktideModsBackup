---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_state then
	return mod.hud_studio_player_state
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local StateFields = mod:core(mod.hud_studio_state_fields, "sources/player/fields/state/state")
local write = StateFields.write

---@type PlayerField
local Field = {
	fields = {
		state = {
			exists = DataTypes.boolean({
				short = "Party slot is occupied?",
				long = "Hub slots can be empty until the party is full; mission slots always hold a Player or bot; on an empty slot every state leaf reads false, 0 or nil",
				example = [[
					if not sources.player_2.state.exists then
						return false
					end
					return sources.player_2.state.alive
				]],
			}),
			dead = DataTypes.boolean({ short = "Is Player dead?" }),
			alive = DataTypes.boolean({ short = "Is Player alive?" }),
			in_play = DataTypes.boolean({
				short = "Is Player alive and not hogtied?",
				long = "A hogtied Player counts as alive but must be rescued",
			}),
			seconds_until_rescuable = DataTypes.number({
				short = "Seconds until Player is rescuable",
				long = "Counts down while dead and not in limbo; 0 once rescuable or while in play",
				example = [[
					local seconds = sources.player_2.state.seconds_until_rescuable
					if seconds > 0 then
						return string.format("Seconds until rescuable: %d", math.ceil(seconds))
					end
					return "Rescuable"
				]],
			}),
			being_revived = DataTypes.boolean({
				short = "Is an Ally reviving Player?",
				long = "Any assist: revive (downed), rescue (hogtied), pull up (ledge), freeing from a net",
			}),
			reviving = DataTypes.boolean({
				short = "Is Player reviving an Ally?",
				long = "The other side of `being_revived`; the game only sends this for (You)",
				local_only = true,
			}),
			disabled = DataTypes.boolean({
				short = "Is Player in any disabled state?",
				long = "Includes ones that end on their own; `requires_help` for only those needing an Ally",
			}),
			requires_help = DataTypes.boolean({
				short = "Does Player need an Ally to recover?",
				long = "Subset of `disabled` that never ends alone; what vanilla's assistance marker shows for",
			}),
			downed = DataTypes.boolean({ short = "Is Player knocked down, awaiting a revive?" }),
			hogtied = DataTypes.boolean({ short = "Is Player captured, awaiting a rescue?" }),
			ledge_hanging = DataTypes.boolean({ short = "Is Player hanging from a ledge?" }),
			pounced = DataTypes.boolean({ short = "Is a Hound pinning Player?" }),
			netted = DataTypes.boolean({ short = "Is a Trapper Net holding Player?" }),
			grabbed = DataTypes.boolean({
				short = "Is a Chaos Spawn disabling Player?",
				long = "Holding or eating",
			}),
			warp_grabbed = DataTypes.boolean({ short = "Is a Daemonhost holding Player?" }),
			mutant_charged = DataTypes.boolean({
				short = "Is a Mutant disabling Player?",
				long = "Pinning, slamming or throwing",
			}),
			consumed = DataTypes.boolean({
				short = "Is a Beast of Nurgle disabling Player?",
				long = "Eating, swallowing or spitting out",
			}),
			vortex_grabbed = DataTypes.boolean({
				short = "Is a Sand Vortex disabling Player?",
				long = "Expeditions only",
			}),
			carrying_luggable = DataTypes.boolean({
				short = "Is Player carrying a luggable objective?",
				long = "e.g. battery, canister, vacuum capsule",
			}),
			status_icon = DataTypes.material({
				short = "Vanilla portrait status icon",
				long = "Picked by priority: dead, hogtied, disabled",
			}),
			status_color = DataTypes.argb({
				short = "Vanilla portrait status icon color",
				long = "nil when `status_icon` is not applicable",
			}),

		},
	},
	sections = {
		{ id = "identity", label = "Identity", group = true },
		{ id = "vitals", label = "Vitals", group = true },
		{ id = "danger", label = "Danger", group = true },
		{ id = "combat", label = "Combat", group = true },
		{ id = "movement", label = "Movement", group = true },
		{ id = "team", label = "Team", group = true },
	},
	field_meta = {
		["state.exists"] = { section = "vitals" },
		["state.dead"] = { section = "vitals" },
		["state.alive"] = { section = "vitals" },
		["state.in_play"] = { section = "vitals" },
		["state.downed"] = { section = "vitals" },
		["state.seconds_until_rescuable"] = { section = "vitals" },
		["state.being_revived"] = { section = "vitals" },
		["state.reviving"] = { section = "vitals" },
		["state.warp_grabbed"] = { section = "danger" },
		["state.disabled"] = { section = "danger" },
		["state.requires_help"] = { section = "danger" },
		["state.hogtied"] = { section = "danger" },
		["state.ledge_hanging"] = { section = "danger" },
		["state.pounced"] = { section = "danger" },
		["state.netted"] = { section = "danger" },
		["state.grabbed"] = { section = "danger" },
		["state.mutant_charged"] = { section = "danger" },
		["state.consumed"] = { section = "danger" },
		["state.vortex_grabbed"] = { section = "danger" },
		["state.carrying_luggable"] = { section = "danger" },
		["state.status_icon"] = { section = "danger" },
		["state.status_color"] = { section = "danger" },
	},
	write = function(values, player, unit)
		local state = values.state or {}
		values.state = state

		write(state, player, unit)
	end,
}

mod.hud_studio_player_state = Field
return Field
