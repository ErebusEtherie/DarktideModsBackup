---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_state then
	return mod.hud_studio_player_state
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local UIHudSettings = mod:original_require("scripts/settings/ui/ui_hud_settings")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")
local gameplay_now = mod.dl.time.gameplay
local Player = mod.dl.player
local Gameplay = mod.dl.gameplay

local ASSIST_INTERACTIONS = {
	revive = true, 
	rescue = true, 
	pull_up = true, 
	remove_net = true, 
}

---@param unit Unit
---@return boolean reviving, boolean being_revived
local function read_assist(unit)
	local unit_data = ScriptUnit.has_extension(unit, "unit_data_system")
	if not unit_data then
		return false, false
	end

	local assisted_state = unit_data:read_component("assisted_state_input")
	local being_revived = assisted_state ~= nil and assisted_state.in_progress == true

	local interaction = unit_data:read_component("interaction")
	local reviving = interaction ~= nil
		and interaction.state == "is_interacting"
		and ASSIST_INTERACTIONS[interaction.type] == true

	return reviving, being_revived
end

---@param state table  the leaves already written this frame
---@return string|nil status_icon, table|nil status_color
local function read_status(state)
	local status = (state.dead and "dead")
		or (state.hogtied and "hogtied")
		or (state.pounced and "pounced")
		or (state.netted and "netted")
		or (state.warp_grabbed and "warp_grabbed")
		or (state.vortex_grabbed and "vortex_grabbed")
		or (state.mutant_charged and "mutant_charged")
		or (state.consumed and "consumed")
		or (state.grabbed and "grabbed")
		or (state.downed and "knocked_down")
		or (state.ledge_hanging and "ledge_hanging")
		or (state.carrying_luggable and "luggable")

	if not status then
		return nil, nil
	end

	return UIHudSettings.player_status_icons[status], UIHudSettings.player_status_colors[status]
end

---@param unit Unit
---@return boolean
local function read_carrying_luggable(unit)
	local unit_data = ScriptUnit.has_extension(unit, "unit_data_system")
	return unit_data ~= nil and WieldedSlot.read(unit_data) == WieldedSlot.LUGGABLE
end

---@param player DL_PlayerObject | nil
---@param hogtied boolean
---@return number
local function read_seconds_until_rescuable(player, hogtied)
	if not player or hogtied then
		return 0
	end

	local Managers = _G.Managers
	local game_mode = Managers and Managers.state and Managers.state.game_mode or nil

	local gameplay_time = gameplay_now()

	if not gameplay_time or not game_mode then
		return 0
	end

	local ok, ready_time = pcall(game_mode.player_time_until_spawn, game_mode, player)
	if not ok or not ready_time then
		return 0
	end

	return math.max(0, ready_time - gameplay_time)
end

---@type PlayerField
local Field = {
	fields = {
		state = {
			exists = DataTypes.boolean({
				short = "Part slot is occupied",
				long = [[
					In the hub, some slots may not be filled until a party is full. 

					In missions, slots are always filled either by Players or bots (who count as 'existing').

					Every state leaf will become `0` or `nil`, as they are statements about an existing Player.
				]],
				example = [[
					if not sources.player_2.state.exists then
						return false
					end
					return sources.player_2.state.alive
				]],
			}),
			dead = DataTypes.boolean({
				short = "Is this Player `dead`?",
			}),
			alive = DataTypes.boolean({
				short = "Is this Player `alive`?",
			}),
			in_play = DataTypes.boolean({
				short = "Is this Player `alive` and not `hogtied`?",
				long = "Alive and able to act: a hogtied player (_who IS considered alive_) has to be rescued, so is out of play.",
			}),
			seconds_until_rescuable = DataTypes.number({
				short = "Seconds until this Player is rescuable",
				long = "Counts down while dead and not in limbo. 0 once the Player can be rescued or while `in-play`.",
				example = [[
					local seconds = sources.player_2.state.seconds_until_rescuable
					if seconds > 0 then
						return string.format("Seconds until rescuable: %d", math.ceil(seconds))
					end
					return "Rescuable"
				]],
			}),
			being_revived = DataTypes.boolean({
				short = "Is Player currently being revived?",
				long = "True for the length of any assist: revive (downed), rescue (hogtied), pull up (ledge) or freeing from a net",
			}),
			reviving = DataTypes.boolean({
				short = "Is Player currently reviving/rescuing an Ally?",
				long = "The other side of `being_revived`. The game only sends this for (You).",
				local_only = true,
			}),
			disabled = DataTypes.boolean({
				short = "Is Player in _any_ `disabled` state?",
				long = "True for any of the disabled states, including ones that end on their own. Use `requires_help` for only the ones an Ally has to deal with.",
			}),
			requires_help = DataTypes.boolean({
				short = "Is Player in a `disabled` state requiring Ally intervention?",
				long = "A subset of `disabled` that does not end without an Ally: what vanilla's assistance marker shows for.",
			}),
			downed = DataTypes.boolean({ short = "Is Player knocked down, awaiting a `revive`?" }),
			hogtied = DataTypes.boolean({ short = "Is Player captured, awaiting a `rescue`?" }),
			ledge_hanging = DataTypes.boolean({ short = "Is Player hanging from a ledge?" }),
			pounced = DataTypes.boolean({ short = "Is a Hound pinning Player?" }),
			netted = DataTypes.boolean({ short = "Is a Trapper Net holding Player?" }),
			grabbed = DataTypes.boolean({ short = "Is a Chaos Spawn `disabling` (holding, eating) Player?" }),
			warp_grabbed = DataTypes.boolean({ short = "Is a Daemonhost `disabling` (holding) Player?" }),
			mutant_charged = DataTypes.boolean({
				short = "Is a Mutant `disabling` (pinning, slamming, throwing) Player?",
			}),
			consumed = DataTypes.boolean({
				short = "Is a Beast of Nurgle (BoN) `disabling` (eating, swallowing, spitting out) Player?",
			}),
			vortex_grabbed = DataTypes.boolean({ short = "Is a Sand Vortex (Expeditions) `disabling` Player?" }),
			carrying_luggable = DataTypes.boolean({
				short = "Is Player carrying a luggable objective (battery, canister, vacuum capsule)?",
			}),
			status_icon = DataTypes.material({
				short = "Vanilla status icon (for portraits), matching Player's current status",
				long = "The icon vanilla draws over a portrait, picked by priority (dead, hogtied, disabled)",
			}),
			status_color = DataTypes.rgba({
				short = "Vanilla status icon color, matching Player's current status",
				long = "The tint vanilla gives `status_icon`, as { a, r, g, b }. nil whenever `status_icon` is not applicable.",
			}),

		},
	},
	sections = {
		{ id = "identity", label = "Identity" },
		{ id = "vitals", label = "Vitals" },
		{ id = "danger", label = "Danger" },
		{ id = "combat", label = "Combat" },
		{ id = "movement", label = "Movement" },
		{ id = "team", label = "Team" },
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
	write = function(values, player, unit, time_now)
		local state = values.state or {}
		values.state = state

		local exists = player ~= nil
		state.exists = exists

		if not exists then
			state.warp_grabbed, state.disabled, state.requires_help = false, false, false
			state.dead, state.alive, state.in_play = false, false, false
			state.downed, state.hogtied, state.ledge_hanging = false, false, false
			state.pounced, state.netted, state.grabbed = false, false, false
			state.mutant_charged, state.consumed, state.vortex_grabbed = false, false, false
			state.carrying_luggable = false
			state.being_revived, state.reviving = false, false
			state.status_icon, state.status_color = nil, nil
			state.seconds_until_rescuable = 0
			return
		end

		state.disabled, state.requires_help = Player.is_disabled(unit)

		local dead = not Unit.alive(unit) and not Gameplay.is_in_hub()
		state.dead = dead
		state.alive = not dead
		state.downed = not dead and Player.is_knocked_down(unit) or false
		state.hogtied = not dead and Player.is_hogtied(unit) or false
		state.in_play = not dead and not state.hogtied
		state.ledge_hanging = not dead and Player.is_ledge_hanging(unit) or false

		state.pounced = not dead and Player.is_pounced(unit) or false
		state.netted = not dead and Player.is_netted(unit) or false
		state.grabbed = not dead and Player.is_grabbed(unit) or false
		state.warp_grabbed = not dead and Player.is_warp_grabbed(unit) or false
		state.mutant_charged = not dead and Player.is_mutant_charged(unit) or false
		state.consumed = not dead and Player.is_consumed(unit) or false
		state.vortex_grabbed = not dead and Player.is_vortex_grabbed(unit) or false

		state.carrying_luggable = not dead and not state.disabled and read_carrying_luggable(unit) or false

		if dead then
			state.reviving, state.being_revived = false, false
		else
			local assist_ok, reviving, being_revived = pcall(read_assist, unit)
			state.reviving = assist_ok and reviving or false
			state.being_revived = assist_ok and being_revived or false
		end

		if Gameplay.is_social_space() then
			state.status_icon, state.status_color = nil, nil
		else
			state.status_icon, state.status_color = read_status(state)
		end

		state.seconds_until_rescuable = dead and read_seconds_until_rescuable(player, state.hogtied) or 0
	end,
}

mod.hud_studio_player_state = Field
return Field
