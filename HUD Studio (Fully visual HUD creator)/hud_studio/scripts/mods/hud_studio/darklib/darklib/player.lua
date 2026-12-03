

---@class DarkLib
---@field player DL_Player

---@alias Unit userdata  Boxed engine unit handle.

---@class DL_PlayerProfileArchetype
---@field name string   Internal class name, e.g. "veteran", "ogryn".
---@field breed string  Breed name, e.g. "human", "ogryn".

---@class DL_PlayerProfile
---@field archetype DL_PlayerProfileArchetype|nil
---@field character_id string?

---@class DL_PlayerObject
---@field player_unit Unit|nil                 Controlled unit; may be absent/dead.
---@field profile fun(self:DL_PlayerObject):DL_PlayerProfile|nil
---@field name fun(self:DL_PlayerObject):string
---@field account_id fun(self: DL_PlayerObject) : string
---@field is_human_controlled fun(self: DL_PlayerObject) : boolean
---@field camera_handler { camera_follow_unit: fun(self: any): Unit|nil }|nil  Local player only, and only while a gameplay state is running.

---@alias DL_PlayerOrUnit DL_PlayerObject|Unit  A player object (table) or a unit (userdata).

---@class DL_CharacterStateComponent
---@field state_name string  e.g. "dead", "knocked_down", "sprinting".

---@class DL_HealthExtension
---@field current_health fun(self:DL_HealthExtension):number
---@field max_health fun(self:DL_HealthExtension):number
---@field current_health_percent fun(self:DL_HealthExtension):number
---@field permanent_damage_taken fun(self:DL_HealthExtension):number
---@field permanent_damage_taken_percent fun(self:DL_HealthExtension):number
---@field num_wounds fun(self:DL_HealthExtension):integer
---@field max_wounds fun(self:DL_HealthExtension):integer

---@class DL_ToughnessExtension
---@field remaining_toughness fun(self:DL_ToughnessExtension):number
---@field max_toughness_visual fun(self:DL_ToughnessExtension):number
---@field max_toughness fun(self:DL_ToughnessExtension):number
---@field current_toughness_percent fun(self:DL_ToughnessExtension):number

---@alias DL_NamedExtension "health_system" | "toughness_system" | "buff_system" | "unit_data_system" | "visual_loadout_system" | "weapon_system"

local PlayerUnitStatus = require("scripts/utilities/attack/player_unit_status")
---@type function, function, function, function, function, function, function, function, function, function, function, function, function
local is_disabled, is_knocked_down, is_hogtied, is_ledge_hanging, is_dead, is_pounced, is_netted, is_grabbed, is_mutant_charged, is_consumed, is_vortex_grabbed, is_warp_grabbed, is_in_critical_health =
	PlayerUnitStatus.is_disabled,
	PlayerUnitStatus.is_knocked_down,
	PlayerUnitStatus.is_hogtied,
	PlayerUnitStatus.is_ledge_hanging,
	PlayerUnitStatus.is_dead,
	PlayerUnitStatus.is_pounced,
	PlayerUnitStatus.is_netted,
	PlayerUnitStatus.is_grabbed,
	PlayerUnitStatus.is_mutant_charged,
	PlayerUnitStatus.is_consumed,
	PlayerUnitStatus.is_vortex_grabbed,
	PlayerUnitStatus.is_warp_grabbed,
	PlayerUnitStatus.is_in_critical_health
local unit_alive
local has_extension
local player_manager

---@param mod mod
return function(mod)
	unit_alive = Unit.alive
	player_manager = Managers.player
	has_extension = ScriptUnit.has_extension

	---@class DL_Player
	local Player = {}

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return Unit | nil | DL_PlayerObject
	local function resolve_unit(player_or_unit)
		if player_or_unit == nil then
			return Player.local_player_unit()
		end

		if type(player_or_unit) == "table" then
			return Player.unit(player_or_unit)
		end

		if unit_alive(player_or_unit) then
			return player_or_unit
		end

		return nil
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return DL_PlayerObject | nil
	local function resolve_player(player_or_unit)
		if player_or_unit == nil then
			return Player.local_player()
		end

		if type(player_or_unit) == "table" then
			return player_or_unit
		end

		return Player.from_unit(player_or_unit)
	end

	---@param unit Unit | nil
	---@param ... DL_NamedExtension
	---@return any | nil ...
	local function extensions(unit, ...)
		if not unit then
			return
		end

		local count = select("#", ...)

		if count == 1 then
			return has_extension(unit, ...)
		elseif count == 2 then
			local first, second = ...
			return has_extension(unit, first), has_extension(unit, second)
		elseif count == 3 then
			local first, second, third = ...
			return has_extension(unit, first), has_extension(unit, second), has_extension(unit, third)
		elseif count == 4 then
			local first, second, third, fourth = ...
			return has_extension(unit, first),
				has_extension(unit, second),
				has_extension(unit, third),
				has_extension(unit, fourth)
		end

		local results = {}

		for i = 1, count do
			local name = select(i, ...)
			results[i] = has_extension(unit, name)
		end

		return unpack(results)
	end

	---@param ... DL_NamedExtension
	---@return any | nil ...
	function Player.local_player_extensions(...)
		return extensions(Player.local_player_unit(), ...)
	end

	Player.extensions = extensions

	---@param unit Unit | nil
	---@param name string
	---@return any | nil
	local function read_component(unit, name)
		local unit_data = extensions(unit, "unit_data_system")
		return unit_data and unit_data:read_component(name) or nil
	end

	Player.component = read_component

	---@return DL_PlayerObject | nil
	function Player.local_player()
		return player_manager and player_manager:local_player_safe(1) or nil
	end

	---@param player DL_PlayerObject | nil
	---@return Unit | nil
	function Player.unit(player)
		player = player or Player.local_player()
		local unit = player and player.player_unit

		if unit and unit_alive(unit) then
			return unit
		end

		return nil
	end

	---@return Unit | nil
	function Player.local_player_unit()
		return Player.unit(Player.local_player())
	end

	---@param unit Unit | nil
	---@return DL_PlayerObject | nil
	function Player.from_unit(unit)
		return unit and player_manager and player_manager:player_by_unit(unit) or nil
	end

	---@param unit Unit | nil
	---@return DL_PlayerObject | nil
	function Player.local_from_unit(unit)
		if not unit then
			return nil
		end

		local local_player = Player.local_player()

		if local_player and local_player.player_unit == unit then
			return local_player
		end

		return nil
	end

	---@return table<string, DL_PlayerObject>
	function Player.players()
		return player_manager and player_manager:players() or {}
	end

	---@return table<string, DL_PlayerObject>
	function Player.human_players()
		return player_manager and player_manager:human_players() or {}
	end

	---@return table<string, DL_PlayerObject>
	function Player.bot_players()
		return player_manager and player_manager:bot_players() or {}
	end

	---@param include_self boolean | nil
	---@return DL_PlayerObject[]
	function Player.teammates(include_self)
		local local_player = Player.local_player()
		local out = {}

		for _, player in pairs(Player.human_players()) do
			if include_self or player ~= local_player then
				out[#out + 1] = player
			end
		end

		return out
	end

	---@param players DL_PlayerObject[] | table<string, DL_PlayerObject> | nil
	---@return Unit[]
	function Player.player_units(players)
		local out = {}

		for _, player in pairs(players or Player.players()) do
			local unit = Player.unit(player)
			if unit then
				out[#out + 1] = unit
			end
		end

		return out
	end

	---@param player DL_PlayerObject | nil
	---@return DL_PlayerProfile | nil
	function Player.profile(player)
		player = player or Player.local_player()
		if not player then
			return nil
		end

		local ok, profile = pcall(player.profile, player)
		if not ok then
			return nil
		end

		return profile or nil
	end

	---@param player DL_PlayerObject | nil
	---@return string | nil
	function Player.account_id(player)
		return player and player:account_id() or nil
	end

	---@param player DL_PlayerObject | nil
	---@return DL_PlayerProfileArchetype | nil
	function Player.archetype(player)
		local profile = Player.profile(player)
		return profile and profile.archetype or nil
	end

	---@param player DL_PlayerObject | nil
	---@return string | nil
	function Player.archetype_name(player)
		local archetype = Player.archetype(player)
		return archetype and archetype.name or nil
	end

	---@param player DL_PlayerObject | nil
	---@return string | nil
	function Player.breed_name(player)
		local archetype = Player.archetype(player)
		return archetype and archetype.breed or nil
	end

	---@param player DL_PlayerObject | nil
	---@return string | nil
	function Player.name(player)
		player = player or Player.local_player()
		if not player then
			return nil
		end

		local ok, name = pcall(player.name, player)
		return ok and name or nil
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return boolean
	function Player.is_alive(player_or_unit)
		return resolve_unit(player_or_unit) ~= nil
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return boolean
	function Player.is_in_game(player_or_unit)
		local player = resolve_player(player_or_unit)
		if not (player and player_manager) then
			return false
		end

		local ok, unique_id = pcall(player.unique_id, player)
		if not ok or unique_id == nil then
			return false
		end

		return player_manager:player_from_unique_id(unique_id) == player
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return string | nil
	function Player.character_state(player_or_unit)
		---@type DL_CharacterStateComponent | nil
		local component = read_component(resolve_unit(player_or_unit), "character_state")
		return component and component.state_name or nil
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return boolean disabled, boolean requires_help
	function Player.is_disabled(player_or_unit)
		local component = read_component(resolve_unit(player_or_unit), "character_state")
		if not component then
			return false, false
		end
		local disabled, requires_help = is_disabled(component)
		return disabled or false, requires_help or false
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return boolean
	function Player.is_knocked_down(player_or_unit)
		local component = read_component(resolve_unit(player_or_unit), "character_state")
		return component ~= nil and is_knocked_down(component)
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return boolean
	function Player.is_hogtied(player_or_unit)
		local component = read_component(resolve_unit(player_or_unit), "character_state")
		return component ~= nil and is_hogtied(component)
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return boolean
	function Player.is_ledge_hanging(player_or_unit)
		local component = read_component(resolve_unit(player_or_unit), "character_state")
		return component ~= nil and is_ledge_hanging(component)
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return boolean
	function Player.is_dead(player_or_unit)
		local component = read_component(resolve_unit(player_or_unit), "character_state")
		return component ~= nil and is_dead(component)
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return boolean pounced, Unit | nil disabling_unit
	function Player.is_pounced(player_or_unit)
		local component = read_component(resolve_unit(player_or_unit), "disabled_character_state")
		if not component then
			return false, nil
		end
		return is_pounced(component)
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return boolean netted, Unit | nil disabling_unit
	function Player.is_netted(player_or_unit)
		local component = read_component(resolve_unit(player_or_unit), "disabled_character_state")
		if not component then
			return false, nil
		end
		return is_netted(component)
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return boolean grabbed, Unit | nil disabling_unit
	function Player.is_grabbed(player_or_unit)
		local component = read_component(resolve_unit(player_or_unit), "disabled_character_state")
		if not component then
			return false, nil
		end
		return is_grabbed(component)
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return boolean mutant_charged, Unit | nil disabling_unit
	function Player.is_mutant_charged(player_or_unit)
		local component = read_component(resolve_unit(player_or_unit), "disabled_character_state")
		if not component then
			return false, nil
		end
		return is_mutant_charged(component)
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return boolean consumed, Unit | nil disabling_unit
	function Player.is_consumed(player_or_unit)
		local component = read_component(resolve_unit(player_or_unit), "disabled_character_state")
		if not component then
			return false, nil
		end
		return is_consumed(component)
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return boolean vortex_grabbed, Unit | nil disabling_unit
	function Player.is_vortex_grabbed(player_or_unit)
		local component = read_component(resolve_unit(player_or_unit), "disabled_character_state")
		if not component then
			return false, nil
		end
		return is_vortex_grabbed(component)
	end

	---@return DL_PlayerObject | nil
	function Player.spectated_player()
		local local_player = Player.local_player()
		local camera_handler = local_player and local_player.camera_handler
		if not camera_handler then
			return nil
		end
		local follow_unit = camera_handler:camera_follow_unit()
		return follow_unit and Player.from_unit(follow_unit) or nil
	end

	---@return boolean
	function Player.is_spectating()
		local spectated = Player.spectated_player()
		return spectated ~= nil and spectated ~= Player.local_player()
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return boolean grabbed, Unit | nil disabling_unit
	function Player.is_warp_grabbed(player_or_unit)
		local component = read_component(resolve_unit(player_or_unit), "disabled_character_state")
		if not component then
			return false, nil
		end
		return is_warp_grabbed(component)
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return DL_HealthExtension | nil
	local function health_extension(player_or_unit)
		return extensions(resolve_unit(player_or_unit), "health_system")
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return DL_ToughnessExtension | nil
	local function toughness_extension(player_or_unit)
		return extensions(resolve_unit(player_or_unit), "toughness_system")
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return number | nil
	function Player.health(player_or_unit)
		local ext = health_extension(player_or_unit)
		return ext and ext:current_health() or nil
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return number | nil
	function Player.max_health(player_or_unit)
		local ext = health_extension(player_or_unit)
		return ext and ext:max_health() or nil
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return number | nil
	function Player.health_percent(player_or_unit)
		local ext = health_extension(player_or_unit)
		return ext and ext:current_health_percent() or nil
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return number | nil
	function Player.corruption(player_or_unit)
		local ext = health_extension(player_or_unit)
		return ext and ext:permanent_damage_taken() or nil
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return number | nil
	function Player.corruption_percent(player_or_unit)
		local ext = health_extension(player_or_unit)
		return ext and ext:permanent_damage_taken_percent() or nil
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return integer | nil
	function Player.wounds(player_or_unit)
		local ext = health_extension(player_or_unit)
		return ext and ext:num_wounds() or nil
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return integer | nil
	function Player.max_wounds(player_or_unit)
		local ext = health_extension(player_or_unit)
		return ext and ext:max_wounds() or nil
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return number | nil
	function Player.toughness(player_or_unit)
		local ext = toughness_extension(player_or_unit)
		return ext and ext:remaining_toughness() or nil
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return number | nil
	function Player.max_toughness(player_or_unit)
		local ext = toughness_extension(player_or_unit)
		return ext and ext:max_toughness() or nil
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return number | nil
	function Player.max_toughness_visual(player_or_unit)
		local ext = toughness_extension(player_or_unit)
		return ext and ext.max_toughness_visual and ext:max_toughness_visual() or 0
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return boolean | nil
	function Player.has_golden_toughness(player_or_unit)
		local ext = toughness_extension(player_or_unit)

		if not ext then
			return nil
		end

		local toughness_percentage = ext and ext:current_toughness_percent() or 0
		local max_toughness = ext and ext.max_toughness and ext:max_toughness() or 0
		local max_toughness_visual = ext.max_toughness_visual and ext:max_toughness_visual() or 0

		local current_toughness = toughness_percentage * max_toughness
		local current_toughness_visual = toughness_percentage * max_toughness_visual
		local overshield_amount = current_toughness_visual < max_toughness
				and math.max(current_toughness - max_toughness_visual, 0)
			or 0
		local has_overshield = math.floor(overshield_amount) > 0

		return has_overshield
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return number | nil
	function Player.toughness_percent(player_or_unit)
		local ext = toughness_extension(player_or_unit)
		return ext and ext:current_toughness_percent() or nil
	end

	---@param player_or_unit DL_PlayerObject | Unit | nil
	---@return boolean critical, number status
	function Player.is_in_critical_health(player_or_unit)
		local unit = resolve_unit(player_or_unit)
		local health, toughness = extensions(unit, "health_system", "toughness_system")
		if not health or not toughness then
			return false, 0
		end
		return is_in_critical_health(health, toughness)
	end

	return Player
end
