local mod = get_mod("SoloWarrior")
local State = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/chaos_wastes_outside/state")
local ExpeditionLogicBase = require("scripts/managers/game_mode/game_modes/expedition/expedition_logic_base")
local NavQueries = require("scripts/utilities/nav_queries")
local ConstantElementNotificationFeed = require("scripts/ui/constant_elements/elements/notification_feed/constant_element_notification_feed")

local MedicaeStations = {}
local HEALTH_STATION_UNIT = "content/environment/gameplay/health_station/health_station"
local PRICE = 35
local HEALTH_STATION_MAX_CHARGES = 4
local STATION_FLOOR_OFFSET = 0
local LAST_MEDICAE_ZONE = 2
local MATCH_DISTANCE_SQ = 2.25
local BLOCK_TEXT_LOCALIZATION_KEY = "loc_solo_warrior_cwo_medicae_insufficient_salvage"
local stations = {}
local station_purchase_data_by_unit = {}
local pending_station_spawn

mod:add_global_localize_strings({
	[BLOCK_TEXT_LOCALIZATION_KEY] = {
		en = "Requires 35 Salvage.",
		ru = "Нужно 35 ед. Salvage.",
	},
})

local function active_logic()
	local manager = Managers.state and Managers.state.game_mode
	local mode = manager and manager.game_mode and manager:game_mode()
	return mode and mode._game_mode_logic
end

local function player_for_unit(unit)
	local manager = Managers.state and Managers.state.player_unit_spawn
	return manager and manager.owner and manager:owner(unit)
end

local function is_server()
	local session = Managers.state and Managers.state.game_session
	return session and session.is_server and session:is_server()
end

local function as_vector3(position)
	if not position then return nil end
	local ok, unboxed = pcall(function() return position:unbox() end)
	if ok and unboxed then position = unboxed end
	return Vector3(position.x or position[1], position.y or position[2], position.z or position[3])
end

local function station_transform(extraction, logic)
	if not extraction or not Unit.alive(extraction) then return nil end
	local rotation = Unit.world_rotation(extraction, 1)
	local forward = Quaternion.forward(rotation)
	local right = Vector3(-forward.y, forward.x, 0)
	local position = Unit.world_position(extraction, 1) + right * 3
	local nav_world = logic and logic._nav_world
	if not nav_world then
		local nav_mesh = Managers.state and Managers.state.nav_mesh
		nav_world = nav_mesh and nav_mesh:nav_world()
	end
	if not nav_world then return nil end
	local ok, nav_position = pcall(NavQueries.position_on_mesh, nav_world, position, 5, 5)
	if not ok or not nav_position then return nil end
	nav_position = as_vector3(nav_position)
	if not nav_position then return nil end
	local dx, dy = nav_position.x - position.x, nav_position.y - position.y
	if dx * dx + dy * dy > 4 then return nil end
	position = nav_position
	return position + Vector3(0, 0, STATION_FLOOR_OFFSET), rotation
end

local function station_zone(unit, logic)
	if stations[unit] then return stations[unit] end
	if not unit or not Unit.alive(unit) or not logic or not logic._expedition then return nil end
	local position = Unit.world_position(unit, 1)
	for index = 1, LAST_MEDICAE_ZONE do
		local section = logic._expedition[index]
		local expected = section and station_transform(section.extraction_unit, logic)
		if expected and Vector3.distance_squared(position, expected) <= MATCH_DISTANCE_SQ then return index end
	end
end

local function is_station(unit)
	if unit and Unit.alive(unit) and stations[unit] then return true end
	if pending_station_spawn and unit and Unit.alive(unit)
		and Vector3.distance_squared(Unit.world_position(unit, 1), pending_station_spawn.position) <= MATCH_DISTANCE_SQ then
		return true
	end
	return State.is_active() and station_zone(unit, active_logic()) ~= nil
end

local function register_in_active_safe_zone(logic, unit, data)
	if not logic or type(logic._get_active_safe_zone_section) ~= "function" then return end
	local section = logic:_get_active_safe_zone_section()
	if not section then return end
	local purchase_data_by_store_unit = section.purchase_data_by_store_unit or {}
	section.purchase_data_by_store_unit = purchase_data_by_store_unit
	purchase_data_by_store_unit[unit] = data
end

local function purchase_data(unit, logic)
	local index = station_zone(unit, logic)
	local section = index and logic._expedition[index]
	local interactee = ScriptUnit.has_extension(unit, "interactee_system")
	local interaction_type = interactee and interactee:interaction_type()
	if not index or not section or not interactee or not interaction_type then return nil end

	local purchase_data_by_store_unit = section.purchase_data_by_store_unit
	local data = purchase_data_by_store_unit and purchase_data_by_store_unit[unit]
	if data then
		station_purchase_data_by_unit[unit] = data
		register_in_active_safe_zone(logic, unit, data)
		return data
	end
	local product_info = section.store_info and section.store_info.pickups
		and section.store_info.pickups[interaction_type]
	local info = { price = PRICE }
	if product_info then
		for key, value in pairs(product_info) do info[key] = value end
		info.price = PRICE
	end

	data = {
		is_pickup = false,
		name = interaction_type,
		pickup_name = interaction_type,
		spawner_unit = unit,
		original_description = interactee:description(),
		original_extra_description = nil,
		info = info,
	}
	-- The station mesh displays its remaining uses. Do not expose the separate
	-- Expedition store stock counter in the interaction HUD.
	data.info.charges = nil
	purchase_data_by_store_unit = purchase_data_by_store_unit or {}
	section.purchase_data_by_store_unit = purchase_data_by_store_unit
	purchase_data_by_store_unit[unit] = data
	station_purchase_data_by_unit[unit] = data
	register_in_active_safe_zone(logic, unit, data)
	if type(logic._refresh_safe_zone_unit_store_data_presentation) == "function" then
		pcall(logic._refresh_safe_zone_unit_store_data_presentation, logic, data)
	end
	interactee:set_extra_description(nil)
	return data
end

local function station_purchase_status(unit, interactor_unit)
	local logic = active_logic()
	if not logic or type(logic.expedition_currency) ~= "function" then
		return false
	end
	local player = player_for_unit(interactor_unit)
	if not player then return false end
	local peer_id = player.peer_id and player:peer_id()
	local currency = peer_id and logic:expedition_currency(peer_id)
	if type(currency) ~= "number" then return false end
	if currency < PRICE then return false end
	if not purchase_data(unit, logic) then return false end
	return true
end

mod:hook(ConstantElementNotificationFeed, "event_add_notification_message", function(func, self, message_type, data, ...)
	-- ExpeditionLogicServer emits this development toast for every Expedition
	-- store purchase, including Sanctuary. It is diagnostic noise, not player UI.
	if type(data) == "string" and data:sub(1, 16) == "[DEV] Purchased " then
		return
	end
	return func(self, message_type, data, ...)
end)

local function remove_station(unit)
	if not unit then return end
	local logic = active_logic()
	for _, section in ipairs(logic and logic._expedition or {}) do
		local purchase_data_by_store_unit = section.purchase_data_by_store_unit
		if purchase_data_by_store_unit then purchase_data_by_store_unit[unit] = nil end
	end
	station_purchase_data_by_unit[unit] = nil
	local spawner = Managers.state and Managers.state.unit_spawner
	if spawner and spawner.mark_for_deletion and Unit.alive(unit) then
		pcall(spawner.mark_for_deletion, spawner, unit)
	end
	stations[unit] = nil
end

local function spawn_station(section, section_index)
	local extraction = section.extraction_unit
	local position, rotation = station_transform(extraction, active_logic())
	local spawner = Managers.state and Managers.state.unit_spawner
	if not position or not spawner or not spawner.spawn_network_unit then return end
	if section.medicae_spawn_attempted then return end
	section.medicae_spawn_attempted = true

	pending_station_spawn = { position = position, section_index = section_index }
	local ok, unit = pcall(spawner.spawn_network_unit, spawner,
		HEALTH_STATION_UNIT, "health_station", position, rotation, nil)
	pending_station_spawn = nil
	if not ok or not unit then
		if not section.medicae_spawn_warning_logged then
			section.medicae_spawn_warning_logged = true
			mod:error("Could not spawn CWO Medicae Station at extraction zone " .. tostring(section_index) .. ": " .. tostring(unit))
		end
		return
	end

	section.medicae_station = unit
	stations[unit] = section_index
end

function MedicaeStations.update(logic, section_index)
	section_index = tonumber(section_index)
	if not section_index or not State.is_active() or not logic or not logic._is_server then return end
	for unit, zone in pairs(stations) do
		if zone ~= section_index then remove_station(unit) end
	end
	if section_index > LAST_MEDICAE_ZONE then return end

	local section = logic._expedition and logic._expedition[section_index]
	if not section then return end
	if section.medicae_station and Unit.alive(section.medicae_station) then return end
	section.medicae_station = nil
	spawn_station(section, section_index)
end

function MedicaeStations.cleanup()
	for unit in pairs(stations) do remove_station(unit) end
	stations = {}
	station_purchase_data_by_unit = {}
end

mod:hook(ExpeditionLogicBase, "_get_safe_zone_product_data_by_purchase_unit", function(func, self, unit, ...)
	local registered_data = unit and station_purchase_data_by_unit[unit]
	if registered_data then return registered_data end
	if is_station(unit) then
		local data = purchase_data(unit, self)
		if data then return data end
	end
	return func(self, unit, ...)
end)

mod:hook(ExpeditionLogicBase, "_refresh_safe_zone_unit_store_data_presentation", function(func, self, data, ...)
	local result = func(self, data, ...)
	local unit = data and (data.pickup_unit or data.spawner_unit)
	if is_station(unit) then
		local interactee = ScriptUnit.has_extension(unit, "interactee_system")
		if interactee then interactee:set_extra_description(nil) end
	end
	return result
end)

local HealthStationInteraction = require("scripts/extension_systems/interaction/interactions/health_station_interaction")
mod:hook(HealthStationInteraction, "interactor_condition_func", function(func, self, interactor_unit, interactee_unit, ...)
	local allowed = func(self, interactor_unit, interactee_unit, ...)
	if not allowed or not is_station(interactee_unit) then return allowed end
	local can_purchase = station_purchase_status(interactee_unit, interactor_unit)
	return can_purchase
end)

mod:hook(HealthStationInteraction, "hud_block_text", function(func, self, interactor_unit, interactee_unit, ...)
	if is_station(interactee_unit) then
		local can_purchase = station_purchase_status(interactee_unit, interactor_unit)
		if not can_purchase then
			local logic = active_logic()
			local player = player_for_unit(interactor_unit)
			local peer_id = player and player.peer_id and player:peer_id()
			local currency = logic and peer_id and logic.expedition_currency and logic:expedition_currency(peer_id)
			if type(currency) == "number" and currency < PRICE then
				return BLOCK_TEXT_LOCALIZATION_KEY
			end
		end
	end
	return func(self, interactor_unit, interactee_unit, ...)
end)

-- InteracteeExtension.stopped calls the stock ExpeditionLogicServer purchase
-- handler after a successful store interaction. Do not invoke it from stop:
-- doing so charges the player twice. purchase_data() above has already placed
-- this station's product data in the active safe-zone section.

local HealthStationExtension = require("scripts/extension_systems/health_station/health_station_extension")
mod:hook(HealthStationExtension, "setup_from_component", function(func, self, start_charge_amount,
	health_per_charge, use_distribution_pool, socket_prop, battery_spawning_mode, ...)
	if is_station(self._unit) then
		-- Match a ready Sanctuary Medicae Station: stock plugged battery,
		-- no random distribution pool, and the native four-charge maximum.
		return func(self, HEALTH_STATION_MAX_CHARGES, health_per_charge, false, socket_prop, "plugged", ...)
	end
	return func(self, start_charge_amount, health_per_charge, use_distribution_pool, socket_prop, battery_spawning_mode, ...)
end)

return MedicaeStations
