---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_peril then
	return mod.hud_studio_player_peril
end

local Player = mod.dl.player
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")

local player_extensions = mod.dl.player.extensions

---@param unit Unit | nil
---@return table|nil
local function warp_charge(unit)
	if not unit then
		return nil
	end
	local unit_data = player_extensions(unit, "unit_data_system")
	return unit_data and unit_data:read_component("warp_charge") or nil
end

---@type PlayerField
local Field = {
	fields = {
		status = {
			peril_percent = DataTypes.percent({ short = "% of current peril" }),
			peril_quell_lockout = DataTypes.boolean({
				short = "At peril lockout? (About to explode)",
				local_only = true,
			}),
		},
	},
	write = function(values, player, unit, time_now)
		local status = values.status or {}
		values.status = status

		local component = warp_charge(unit)

		local fraction = component and component.current_percentage or nil
		status.peril_percent = (fraction and fraction * 100) or 0

		status.peril_quell_lockout = component ~= nil and component.state == "exploding"
	end,
}

mod.hud_studio_player_peril = Field
return Field
