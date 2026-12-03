local mod = get_mod("SoloWarrior")
local SoloWarrior = get_mod("SoloWarrior")
local State = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/chaos_wastes_outside/state")
local Launch = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/chaos_wastes_outside/launch")
local Campaign = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/chaos_wastes_outside/campaign")
local AssetLoader = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/chaos_wastes_outside/asset_loader")
local Boons = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/chaos_wastes_outside/boons")
local DormantHosts = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/chaos_wastes_outside/dormant_hosts")
local PortalRituals = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/chaos_wastes_outside/portal_rituals")
local UISoundEvents = require("scripts/settings/ui/ui_sound_events")

local SHOP_VIEW = "chaos_wastes_outside_boon_shop"
local SHOP_PATH = "SoloWarrior/scripts/mods/SoloWarrior/chaos_wastes_outside/shop_view"
mod:add_require_path(SHOP_PATH)
mod:register_view({
	view_name = SHOP_VIEW,
	view_settings = {
		init_view_function = function() return true end,
		class = "ChaosWastesOutsideBoonShopView",
		disable_game_world = false,
		display_name = "Chaos Wastes Outside",
		game_world_blur = 1.1,
		enter_sound_events = { UISoundEvents.system_menu_enter },
		exit_sound_events = { UISoundEvents.system_menu_exit },
		load_always = true,
		load_in_hub = false,
		path = SHOP_PATH,
		state_bound = true,
		use_transition_ui = false,
		allow_hud = true,
	},
	view_transitions = {},
	view_options = { close_all = false, close_previous = false },
})

local GameModeExpedition = require("scripts/managers/game_mode/game_modes/game_mode_expedition")
local GameModeManager = require("scripts/managers/game_mode/game_mode_manager")
local HordeMissionBuffsManager = require("scripts/managers/mission_buffs/horde_mission_buffs_manager")
local ExpeditionLogicServer = require("scripts/managers/game_mode/game_modes/expedition/expedition_logic_server")
local ExpeditionLogicBase = require("scripts/managers/game_mode/game_modes/expedition/expedition_logic_base")
local ExpeditionEventTemplates = require("scripts/utilities/expeditions/expedition_event_templates")
local ExpeditionLevelTemplates = require("scripts/settings/expeditions/expedition_level_templates")
local ExpeditionTimerHandler = require("scripts/utilities/expeditions/expedition_timer_handler")
local ExpeditionMinionLootHandler = require("scripts/utilities/expeditions/expedition_minion_loot_handler")
local ExpeditionLootHandler = require("scripts/utilities/expeditions/expedition_loot_handler")
local ExpeditionMinionLootSettings = require("scripts/settings/minion_loot/expedition_minion_loot_settings")
local InteracteeExtension = require("scripts/extension_systems/interaction/interactee_extension")
local InteractionSettings = require("scripts/settings/interaction/interaction_settings")
local MechanismExpedition = require("scripts/managers/mechanism/mechanisms/mechanism_expedition")
local MedicaeStations = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/chaos_wastes_outside/medicae_stations")

-- Realms can leave during Expedition preparation, before the backend template
-- callback creates _levels_spawner. Stock destroy() assumes it already exists.
if not MechanismExpedition._solo_warrior_partial_destroy_guard then
	MechanismExpedition._solo_warrior_partial_destroy_guard = true
	mod:hook(MechanismExpedition, "destroy", function(func, self, ...)
		if self._levels_spawner then return func(self, ...) end
		if self._solo_warrior_partial_destroyed then return end
		self._solo_warrior_partial_destroyed = true
		if self._is_syncing and self._network_event_delegate and self._context and self._context.server_channel then
			pcall(self._network_event_delegate.unregister_channel_events, self._network_event_delegate,
				self._context.server_channel, "rpc_sync_mechanism_data_expedition")
		end
		self._joining_party_game_session = nil
		if self._retry_popup_id then
			Managers.event:trigger("event_remove_ui_popup", self._retry_popup_id)
			self._retry_popup_id = nil
		end
		if self._promise_container then self._promise_container:delete() end
		return
	end)
end

-- A stimm field can outlive a player during Expedition teardown. Its stock
-- destroy method still tries to linger buffs on cached, destroyed extensions.
mod:hook_require("scripts/extension_systems/proximity/side_relation_gameplay_logic/proximity_broker_stimm_field", function(ProximityBrokerStimmField)
	if ProximityBrokerStimmField._solo_warrior_stimm_teardown_guarded then return end
	ProximityBrokerStimmField._solo_warrior_stimm_teardown_guarded = true
	mod:hook(ProximityBrokerStimmField, "destroy", function(func, self, ...)
		if mod._chaos_wastes_outside_active or mod._cwo_cleanup_pending
			or mod._solo_warrior_run_active == true or mod._solo_warrior_cleanup_pending then
			local units = self._units_in_proximity
			if units then
				for unit, data in pairs(units) do
					local valid, alive = pcall(Unit.alive, unit)
					local buff_ok, buff = false, nil
					if valid and alive then
						buff_ok, buff = pcall(ScriptUnit.has_extension, unit, "buff_system")
					end
					if not valid or not alive or not buff_ok or not buff or buff ~= data.buff_extension then
						units[unit] = nil
					end
				end
			end
		end
		return func(self, ...)
	end)
end)

local constructing_manager = false
local tracked_mode
local buff_snapshot_accum = 0
local spawned_level_units = {}
local early_extraction_interactees = {}
local disabled_extraction_units = {}
local early_extraction_unit_indices = {}

local function dispose_mortis_manager(preserve_run_boons)
	local mode = tracked_mode
	local manager = mode and mode._mission_buffs_manager or mod._cwo_mission_buffs_manager
	if not manager then return end
	if preserve_run_boons then
		local player = Managers.player and Managers.player:local_player_safe(1)
		local handler = manager._mission_buffs_handler
		local persistent = handler and handler._persistent_data
		if persistent and player then
			local ok_buffs, buffs = pcall(persistent.get_buffs_given_to_player, persistent, player)
			if ok_buffs and type(buffs) == "table" then
				local snapshot = {}
				for buff_name, data in pairs(buffs) do snapshot[buff_name] = data and data.stacks or 1 end
				State.get().boons = snapshot
			end
			local ok_family, family = pcall(handler.get_buff_family_selected_by_player, handler, player)
			if ok_family and family then State.get().archetype = family end
		end
		State.get().restore_pending = State.get().archetype ~= nil or next(State.get().boons) ~= nil
	end
	local ok, err = pcall(manager.destroy, manager)
	if not ok then mod:error("Could not destroy the Expedition Mortis buff manager: " .. tostring(err)) end
	if mode then mode._mission_buffs_manager = nil end
	mod._cwo_mission_buffs_manager = nil
	tracked_mode = nil
end

local function section_number(self, section)
	for index, candidate in ipairs(self._expedition or {}) do
		if candidate == section then return index end
	end
	return nil
end

local function current_section_index(self)
	local current = self.current_section and self:current_section()
	local index = current and section_number(self, current)
	if index then return index end
	local raw_index = tonumber(self._current_section_index)
	if not raw_index then return nil end
	if raw_index == 0 then self._cwo_zero_based_section_index = true end
	if self._cwo_zero_based_section_index then return raw_index + 1 end
	return raw_index
end

local function current_section_is_final(self)
	local count = #(self._expedition or {})
	local index = current_section_index(self)
	return count > 0 and index ~= nil and index >= count
end

local function early_extraction_unit(self, unit)
	if not unit then return false end
	if early_extraction_unit_indices[unit] then return true, early_extraction_unit_indices[unit] end
	local expedition = self and self._expedition or {}
	for index, section in ipairs(expedition) do
		if index < #expedition and section.extraction_unit == unit then return true, index end
	end
	return false
end

local function disable_early_extraction_activators(self)
	if not self then return end
	local expedition = self and self._expedition or {}
	for index = 1, #expedition - 1 do
		local unit = expedition[index].extraction_unit
		if unit and Unit.alive(unit) then
			early_extraction_unit_indices[unit] = index
			if not State.get().early_extraction_suppressed then State.get().early_extraction_suppressed = {} end
			local registered = self._transition_activator_units and self._transition_activator_units[unit]
			if not State.get().early_extraction_suppressed[index] or registered then
				if self._transition_activator_units then self._transition_activator_units[unit] = nil end
				State.get().early_extraction_suppressed[index] = true
				Unit.flow_event(unit, "lua_disable_transition_activator")
				if not State.get().early_extraction_logged then State.get().early_extraction_logged = {} end
				if not State.get().early_extraction_logged[index] then
					State.get().early_extraction_logged[index] = true
					mod:info("Disabled the stock extraction activator in Expedition section " .. tostring(index))
				end
			end
		end
	end
end

local function active_expedition_logic()
	local game_mode = Managers.state and Managers.state.game_mode
	local active_mode = game_mode and game_mode.game_mode and game_mode:game_mode()
	return active_mode and active_mode._game_mode_logic
end

local function expedition_sections()
	local logic = active_expedition_logic()
	if logic and logic._expedition then return logic._expedition end
	local mechanism = Managers.mechanism and Managers.mechanism.current_mechanism and Managers.mechanism:current_mechanism()
	local spawner = mechanism and mechanism.levels_spawner and mechanism:levels_spawner()
	return spawner and spawner.expedition and spawner:expedition()
end

local function set_solo_warrior_mode_active(active)
	if not SoloWarrior then return end
	SoloWarrior._chaos_wastes_outside_active = active and true or nil
end

local function is_cwo_expedition()
	return State.ensure_active()
end

-- Heavy reliquaries are not spendable currency until converted into small
-- Tech Remnants. Keep stock pickup, drop and converter events intact, but do
-- not include a carried relic in the CWO team-loot balance on either peer.
mod:hook(ExpeditionLootHandler, "_add_player_loot_by_type", function(func, self, amount, loot_type, optional_peer_id)
	if is_cwo_expedition() and loot_type == "heavy" then return end
	return func(self, amount, loot_type, optional_peer_id)
end)
mod:hook(ExpeditionLootHandler, "_show_collected_materials_notification", function(func, self, peer_id, amount, loot_type)
	if is_cwo_expedition() and loot_type == "heavy" then return end
	return func(self, peer_id, amount, loot_type)
end)

-- In network CWO, small Tech Remnant pickups are credited to every human
-- player's existing Expedition telemetry balance. The stock RPC already
-- synchronizes that per-peer balance to clients and hot-join state. Keep the
-- ordinary shared team-loot path unchanged outside an active CWO session.
mod:hook(ExpeditionLootHandler, "event_expedition_loot_collected", function(func, self, interactor_unit, loot_type, tier, optional_amount, ...)
	local result = func(self, interactor_unit, loot_type, tier, optional_amount, ...)
	if not is_cwo_expedition() or not self._is_server or loot_type ~= "small"
		or type(SoloWarrior._is_multiplayer_session_active) ~= "function"
		or not SoloWarrior._is_multiplayer_session_active() then
		return result
	end
	local owner_system = Managers.state and Managers.state.player_unit_spawn
	local collector = owner_system and interactor_unit and owner_system:owner(interactor_unit)
	local collector_peer_id = collector and collector:peer_id()
	local amount = optional_amount
	if amount == nil then
		local settings = self.loot_type_settings and self:loot_type_settings(loot_type)
		amount = settings and settings.values_per_tier and settings.values_per_tier[tier]
	end
	if not collector_peer_id or type(amount) ~= "number" or amount <= 0
		or amount ~= math.floor(amount) or amount > 1000000 then
		return result
	end
	local player_manager = Managers.player
	local human_players = player_manager and player_manager.human_players and player_manager:human_players()
	local game_session = Managers.state and Managers.state.game_session
	if type(human_players) ~= "table" or not game_session
		or type(game_session.send_rpc_clients) ~= "function" then
		return result
	end
	local credited = {}
	local peer_count = 0
	for _, player in pairs(human_players) do
		local peer_id = player and player.peer_id and player:peer_id()
		if peer_id and not credited[peer_id] then
			credited[peer_id] = true
			peer_count = peer_count + 1
		end
	end
	if peer_count < 2 or peer_count > 4 then return result end
	for peer_id in pairs(credited) do
		if peer_id ~= collector_peer_id then
			self:_add_player_loot_by_type(amount, loot_type, peer_id)
			game_session:send_rpc_clients("rpc_client_expedition_loot_collected", peer_id, amount, loot_type, false)
		end
	end
	return result
end)

-- Each converted Tech Reliquary grants two Coherency allies. The stock
-- conversion callback runs once for each relic and awards its Tech Remnants;
-- keep the bonus scoped to the local player's explicit CWO run.
mod:hook(ExpeditionLootHandler, "event_expedition_convert_and_collect", function(func, self, interactor_unit, loot_type, tier, ...)
	local result = func(self, interactor_unit, loot_type, tier, ...)
	local player = Managers.player and Managers.player:local_player_safe(1)
	local player_unit = player and player.player_unit
	if is_cwo_expedition() and self._is_server and loot_type == "heavy"
		and interactor_unit and interactor_unit == player_unit
		and type(SoloWarrior._grant_cwo_relic_coherency) == "function" then
		if SoloWarrior._grant_cwo_relic_coherency(2) then
			local state = State.get()
			state.relic_capture_player_count = (state.relic_capture_player_count or 0) + 1
		end
	end
	return result
end)

-- Relics add one virtual participant to active capture zones. Preserve the
-- stock eligibility check so the bonus never starts progress without a real
-- player present; cap at the game's supported player count for its speed table.
mod:hook_require("scripts/extension_systems/mission_objective_zone/mission_objective_zone_capture_extension", function(MissionObjectiveZoneCaptureExtension)
	if MissionObjectiveZoneCaptureExtension._solo_warrior_relic_capture_hooked then return end
	MissionObjectiveZoneCaptureExtension._solo_warrior_relic_capture_hooked = true
	mod:hook(MissionObjectiveZoneCaptureExtension, "players_inside_status", function(func, self, ...)
		local in_zone, players_in_zone, required_players = func(self, ...)
		if in_zone and self._is_server and is_cwo_expedition()
			and type(SoloWarrior._solo_only_mechanics_active) == "function"
			and SoloWarrior._solo_only_mechanics_active() then
			local extra_players = State.get().relic_capture_player_count or 0
			local max_players = GameParameters and GameParameters.max_players or 4
			players_in_zone = math.min(max_players, players_in_zone + extra_players)
		end
		return in_zone, players_in_zone, required_players
	end)
end)

local function shop_key_label()
	local binding = mod:get("boon_shop_keybind")
	if type(binding) ~= "table" or type(binding[1]) ~= "string" or binding[1] == "" then
		return nil
	end
	local keys = {}
	for _, key in ipairs(binding) do
		if type(key) == "string" and key ~= "" then
			keys[#keys + 1] = string.upper(key)
		end
	end
	return table.concat(keys, " + ")
end

local PRIME_BOSS_BASE_BREEDS = {
	solo_warrior_mega_ogryn = "chaos_ogryn_houndmaster",
	solo_warrior_plague_ogryn_prime = "chaos_plague_ogryn",
	solo_warrior_beast_of_nurgle_prime = "chaos_beast_of_nurgle",
	solo_warrior_prophet_of_decay = "renegade_wizard",
	solo_warrior_rising_champion = "renegade_captain",
	solo_warrior_blessed_champion_spawn = "chaos_spawn",
	solo_warrior_blight_herald = "renegade_twin_captain",
	solo_warrior_pestilent_reaver = "renegade_twin_captain_two",
}
local STOCK_MONSTER_LOOT_FALLBACK = { 404, 404, 404, 404, 404 }

-- Expedition asks the attacking minion for its loot-steal rule. Resolve Solo
-- Warrior breeds that lack their own loot entry through their stock parent.
mod:hook(ExpeditionMinionLootHandler, "_get_breed_loot_settings_by_name", function(func, self, breed_name)
	local base_breed = is_cwo_expedition()
		and (PRIME_BOSS_BASE_BREEDS[breed_name] or breed_name == "cultist_mutant_mutator" and "cultist_mutant")
	if not base_breed then return func(self, breed_name) end
	local settings = func(self, base_breed) or ExpeditionMinionLootSettings.chaos_spawn
	if settings then self._cached_breed_loot_settings[breed_name] = settings end
	return settings
end)

-- Other modded minions may also lack Expedition loot rules. Ignore their
-- unsupported loot events before the stock handler dereferences nil settings.
mod:hook(ExpeditionMinionLootHandler, "event_minion_loot", function(func, self, player_unit, unit)
	if is_cwo_expedition() then
		local unit_data = unit and ScriptUnit.has_extension(unit, "unit_data_system")
		local breed = unit_data and unit_data:breed()
		local breed_name = breed and breed.name
		if breed_name and not self:_get_breed_loot_settings_by_name(breed_name) then
			mod._cwo_unsupported_loot_breeds = mod._cwo_unsupported_loot_breeds or {}
			if not mod._cwo_unsupported_loot_breeds[breed_name] then
				mod._cwo_unsupported_loot_breeds[breed_name] = true
				mod:warning("Skipped unsupported Expedition loot event for " .. breed_name)
			end
			return
		end
	end
	return func(self, player_unit, unit)
end)

-- A forced despawn can make a netgunner's behavior-tree exit invoke loot
-- theft after its position lookup has become invalid. Skip that one theft
-- before stock steal constructs a Vector3Box; normal steals remain stock.
mod:hook(ExpeditionMinionLootHandler, "steal", function(func, self, player_unit, unit)
	if is_cwo_expedition() and not (self._loot_by_minion and self._loot_by_minion[unit]) then
		local position = POSITION_LOOKUP and POSITION_LOOKUP[unit]
		local position_valid = position and pcall(Vector3Box, position)
		if not position_valid then
			if not mod._cwo_invalid_loot_position_warned then
				mod._cwo_invalid_loot_position_warned = true
				mod:warning("Skipped Expedition loot theft from a despawning minion with an invalid position")
			end
			return
		end
	end
	return func(self, player_unit, unit)
end)

-- Stock timed bosses receive a heat-scaled Tech Remnants drop. Route bosses
-- and custom CWO bosses bypass that spawn lane, so the director calls this
-- helper for every spawned breed and it filters to Solo Warrior boss breeds.
mod._cwo_assign_prime_reward = function(unit, breed_name)
	if not unit or not PRIME_BOSS_BASE_BREEDS[breed_name] or not is_cwo_expedition() then return end
	local game_mode_manager = Managers.state and Managers.state.game_mode
	local game_mode = game_mode_manager and game_mode_manager.game_mode and game_mode_manager:game_mode()
	local pacing = Managers.state and Managers.state.pacing
	if not game_mode or game_mode:name() ~= "expedition" or not pacing or not pacing:heat_active() then return end
	local template = game_mode:get_expedition_template()
	local loot_settings = template and template.loot_settings
	local stock_amounts = loot_settings and loot_settings.monster_initial_loot_amount_indexed_by_heat
		or STOCK_MONSTER_LOOT_FALLBACK
	local stock_amount = pacing:get_table_entry_by_heat_stage(stock_amounts)
	if type(stock_amount) == "number" and stock_amount > 0 then
		game_mode:set_minion_spawn_loot_amount(unit, stock_amount * 2)
	end
end

local function is_early_extraction(level_data)
	if not is_cwo_expedition() then return false end
	local section = level_data and level_data.section
	local sections = expedition_sections()
	local index = section and tonumber(section.index)
	local total = sections and #sections or 0
	if index and total > 0 then return index < total end
	return false
end

local function disable_early_extraction_level_units()
	if not is_cwo_expedition() then return end
	local sections = expedition_sections() or {}
	local logic = active_expedition_logic()
	for _, section in ipairs(sections) do
		local index = tonumber(section.index)
		if index and index < #sections then
			for _, level_data in ipairs(section.levels_data or {}) do
				if level_data.template_type == "extraction_level" and level_data.level then
					local ok, level_units = pcall(Level.units, level_data.level)
					local units = ok and level_units or spawned_level_units[level_data.level] or {}
					for _, unit in ipairs(units) do
						if Unit.alive(unit) then
							early_extraction_unit_indices[unit] = index
							local registered = logic and logic._transition_activator_units
								and logic._transition_activator_units[unit]
							if logic and logic._transition_activator_units then
								logic._transition_activator_units[unit] = nil
							end
							local interactee = ScriptUnit.has_extension(unit, "interactee_system")
							if (registered or interactee) and not disabled_extraction_units[unit] then
								disabled_extraction_units[unit] = true
								Unit.flow_event(unit, "lua_disable_transition_activator")
							end
							if interactee and not early_extraction_interactees[unit]
								and (not interactee._is_server or interactee._unit_id) then
								local ok, err = pcall(interactee.set_active, interactee, false)
								if ok then
									early_extraction_interactees[unit] = true
									pcall(Unit.set_unit_visibility, unit, false)
									mod:info("Disabled an extraction interactable in Expedition section " .. tostring(index))
								elseif not State.get().early_extraction_interaction_error then
									State.get().early_extraction_interaction_error = true
									mod:warning("Could not disable an early extraction interactable: " .. tostring(err))
								end
							end
						end
					end
				end
			end
		end
	end
end

mod:hook(CLASS.UnitSpawnerManager, "register_static_level_spawned_units", function(func, self, level, units, ...)
	local result = func(self, level, units, ...)
	if is_cwo_expedition() then
		local collected = spawned_level_units[level] or {}
		for _, unit in ipairs(units or {}) do collected[#collected + 1] = unit end
		spawned_level_units[level] = collected
	end
	return result
end)

mod:hook(InteracteeExtension, "set_active", function(func, self, active, ...)
	if active and is_cwo_expedition() and early_extraction_interactees[self._unit] then
		return func(self, false, ...)
	end
	return func(self, active, ...)
end)

-- The extraction lever's local interaction must remain unavailable even when
-- a level flow event reactivates it after the section has spawned.
mod:hook(InteracteeExtension, "can_interact", function(func, self, ...)
	if is_cwo_expedition() and early_extraction_unit_indices[self._unit] then
		return false
	end
	return func(self, ...)
end)

mod:hook(InteracteeExtension, "show_marker", function(func, self, ...)
	if is_cwo_expedition() and early_extraction_unit_indices[self._unit] then
		return false
	end
	return func(self, ...)
end)

-- The expedition logic is the definitive signal that the selected run has
-- entered gameplay. Do not rely on the optional Mortis buff-manager path to
-- activate CWO, since some Expedition starts bypass that initializer.
mod:hook(ExpeditionLogicBase, "init", function(func, self, ...)
	local result = func(self, ...)
	if State.get().launch_pending and is_cwo_expedition() then
		State.ensure_active()
		set_solo_warrior_mode_active(true)
	end
	return result
end)

-- The DMF keybind opens the shop during the active Expedition only.
mod.open_boon_shop = function()
	if not is_cwo_expedition() or not Managers.ui then return false end
	local logic = active_expedition_logic()
	if not logic then return false end
	if not Managers.ui:view_active(SHOP_VIEW) then Managers.ui:open_view(SHOP_VIEW) end
	return true
end

mod.toggle_boon_shop = function(pressed)
	if pressed == false or not is_cwo_expedition() then return end
	if Managers.ui and Managers.ui:view_active(SHOP_VIEW) then
		Managers.ui:close_view(SHOP_VIEW)
	else
		mod.open_boon_shop()
	end
end

mod.close_boon_shop = function()
	local ui = Managers.ui
	if ui and ui:view_active(SHOP_VIEW) then ui:close_view(SHOP_VIEW) end
end

local function queue_solo_warrior_wave(state, trigger_id)
	local director = SoloWarrior and SoloWarrior._director
	if director and type(director.solo_warrior_waves_enabled) == "function"
		and not director.solo_warrior_waves_enabled() then
		state.wave_triggers[trigger_id] = true
		return
	end
	state.wave_triggers[trigger_id] = true
	local ok, reason = SoloWarrior.request_finite_encounter()
	if not ok then
		if reason == "Chaos Wastes Outside is not the active Solo Warrior run" then
			state.pending_encounters[trigger_id] = true
		else
			state.wave_triggers[trigger_id] = nil
			mod:warning("Expedition encounter could not be queued (" .. trigger_id .. "): " .. tostring(reason))
		end
	end
end

local function request_bunker_wave(self)
	local state = State.get()
	if not is_cwo_expedition() or not SoloWarrior or type(SoloWarrior.request_finite_encounter) ~= "function" then return end
	local section = current_section_index(self) or 0
	local trigger_id = "sanctuary_bunker_" .. tostring(section)
	if state.wave_triggers[trigger_id] then return end
	state.wave_triggers[trigger_id] = true
	for index = 1, 2 do
		queue_solo_warrior_wave(state, trigger_id .. "_wave_" .. tostring(index))
	end
end

local function request_wave_once(self, trigger_id)
	local state = State.get()
	if not is_cwo_expedition() or not SoloWarrior or type(SoloWarrior.request_finite_encounter) ~= "function" then return end
	if state.wave_triggers[trigger_id] then
		mod:info("Ignored duplicate Expedition encounter trigger: " .. trigger_id)
		return
	end
	state.wave_triggers[trigger_id] = true
	mod:info("Queueing one Solo Warrior packet for Expedition encounter trigger: " .. trigger_id)
	queue_solo_warrior_wave(state, trigger_id .. "_wave_1")
end

local function request_wave_burst(self, trigger_id, count)
	local state = State.get()
	if not is_cwo_expedition() or not SoloWarrior or type(SoloWarrior.request_finite_encounter) ~= "function" then return end
	if state.wave_triggers[trigger_id] then return end
	state.wave_triggers[trigger_id] = true
	for index = 1, count do
		queue_solo_warrior_wave(state, trigger_id .. "_wave_" .. tostring(index))
	end
end

-- The Valkyrie lever completes an ordinary interaction before its level flow
-- starts extraction. Generated extraction sublevels do not consistently call
-- either Expedition logic callback, so identify that successful interaction
-- by the active section's extraction-level units.
mod:hook(InteracteeExtension, "stopped", function(func, self, result, interactor_unit, ...)
	local logic = self._is_server and is_cwo_expedition() and active_expedition_logic()
	local section = logic and current_section_is_final(logic) and logic:current_section()
	local extraction_interaction = false
	if section and result == InteractionSettings.results.success then
		local unit = self._unit
		extraction_interaction = unit == section.extraction_unit
		if not extraction_interaction and section.extraction_level then
			local ok, units = pcall(Level.units, section.extraction_level)
			if ok and type(units) == "table" then
				for _, candidate in ipairs(units) do
					if candidate == unit then
						extraction_interaction = true
						break
					end
				end
			end
		end
	end
	local value = func(self, result, interactor_unit, ...)
	if extraction_interaction then
		mod:info("Final Expedition extraction interaction completed; queueing three Solo Warrior waves")
		request_wave_burst(logic, "valkyrie_extraction", 3)
	end
	return value
end)

-- Disable the stock deadline before its objective can start. This also prevents
-- its timeout corruption ticks while leaving the rest of Expedition pacing intact.
mod:hook(ExpeditionTimerHandler, "init", function(func, self, template, is_server)
	local result = func(self, template, is_server)
	if is_cwo_expedition() then
		self._enabled = false
		self._is_running = false
	end
	return result
end)

-- The server calls its inherited start_location_events method during these two
-- direct lifecycle methods. Start the separately selected stock event there;
-- start_event handles native event context and client replication.
local cwo_event_ids = {
	spawn_sand_vortex = true,
	spawn_nurgle_flies = true,
	lightning_strikes_targeted_random_player_looping = true,
}
local function start_cwo_location_event(self)
	if not is_cwo_expedition() then return end
	local event_id = State.get().expedition_event_id
	if not event_id or event_id == "none" then return end
	if not cwo_event_ids[event_id] or not ExpeditionEventTemplates[event_id] then
		mod:warning("Unknown native Expedition Event: " .. tostring(event_id))
		return
	end
	self:start_event(event_id)
	mod:info("Started native Expedition Event " .. event_id .. " in section " .. tostring(current_section_index(self)))
end

mod:hook(ExpeditionLogicServer, "on_gameplay_post_init", function(func, self, ...)
	local result = func(self, ...)
	start_cwo_location_event(self)
	return result
end)

mod:hook(ExpeditionLogicServer, "_on_gameplay_resume", function(func, self, ...)
	local result = func(self, ...)
	start_cwo_location_event(self)
	return result
end)

-- The stock airlock cleanup assumes every unit tagged as an enemy minion has
-- perception, navigation, and behavior extensions. A live unit can remain in
-- that side list without perception; skip only the missing component while
-- still scheduling it for the stock one-at-a-time despawn.
mod:hook(ExpeditionLogicServer, "_disable_enemies_outside", function(func, self, hostile_area_unit)
	if not is_cwo_expedition() then return func(self, hostile_area_unit) end
	local extensions = Managers.state.extension
	local perception_system = extensions:system("perception_system")
	local navigation_system = extensions:system("navigation_system")
	local behavior_system = extensions:system("behavior_system")
	local side_system = extensions:system("side_system")
	local side = side_system:get_side_from_name(side_system:get_default_player_side_name())
	local enemy_minions = side:alive_units_by_tag("enemy", "minion")
	local navigation = navigation_system:unit_to_extension_map()
	local behavior = behavior_system:unit_to_extension_map()
	local perception = perception_system:unit_to_extension_map()
	local despawn_queue = self._minion_despawn_queue
	for index = 1, enemy_minions.size do
		local enemy = enemy_minions[index]
		if ALIVE[enemy] then
			local position = Unit.world_position(enemy, 1)
			if not Unit.is_point_inside_volume(hostile_area_unit, "c_volume", position) then
				local brain = behavior[enemy]
				if brain then brain:set_brain_enabled(false) end
				if perception[enemy] then
					perception_system:disable_update_function(enemy, "update")
				else
					local unit_data = ScriptUnit.has_extension(enemy, "unit_data_system")
					local breed = unit_data and unit_data:breed()
					mod:warning("Expedition airlock cleanup found an enemy without perception: "
						.. tostring(breed and breed.name or "unknown"))
				end
				local navigator = navigation[enemy]
				if navigator then
					navigator:stop()
					navigator:set_enabled(false)
				end
				despawn_queue[#despawn_queue + 1] = enemy
			end
		end
	end
end)

-- Suppress only the extraction level marker/field for early sections. The
-- Auspex device and all exit/opportunity markers remain active.
local extraction_template = ExpeditionLevelTemplates.extraction_level
if extraction_template then
	-- Keep the authored level geometry intact (hiding the whole sublevel leaves
	-- holes), but suppress its extraction unit and map registration in early zones.
	mod:hook(extraction_template, "on_spawned_function", function(func, level_data, world, settings, ...)
		local result = func(level_data, world, settings, ...)
		if is_early_extraction(level_data) then
			disable_early_extraction_activators(active_expedition_logic())
			disable_early_extraction_level_units()
		end
		return result
	end)
	mod:hook(extraction_template, "on_registered_function", function(func, level_data, world, ...)
		if is_early_extraction(level_data) then
			mod:info("Suppressed Auspex extraction marker for Expedition section " .. tostring(level_data.section.index))
			return
		end
		return func(level_data, world, ...)
	end)
	mod:hook(extraction_template, "visibility_function", function(func, level_data, belongs_to_current_safe_zone_section, in_safe_zone, ...)
		return func(level_data, belongs_to_current_safe_zone_section, in_safe_zone, ...)
	end)
end

-- The extraction flow is started through this stock event. Blocking it here
-- prevents an early pad from summoning a Valkyrie even if a level flow graph
-- re-enables its interaction after registration.
mod:hook(ExpeditionLogicBase, "event_level_start_extraction", function(func, self, ...)
	local cwo_run = is_cwo_expedition()
	if cwo_run then
		local index = tonumber(self._current_section_index)
		local count = #(self._expedition or {})
		if count > 0 and index and index < count then
			mod:warning("Blocked extraction activation in Expedition section " .. tostring(index) .. "/" .. tostring(count))
			return
		end
	end
	local result = func(self, ...)
	if cwo_run and self._is_server and current_section_is_final(self) then
		mod:info("Final Expedition extraction started; queueing three Solo Warrior waves")
		request_wave_burst(self, "valkyrie_extraction", 3)
	end
	return result
end)

-- Do not enable extraction activators in sections 1 and 2; the normal route
-- exits used to continue the Expedition remain registered and usable.
mod:hook(ExpeditionLogicServer, "expedition_enable_active_transition_activators", function(func, self, ...)
	if is_cwo_expedition() then
		for unit in pairs(self._transition_activator_units or {}) do
			local early, index = early_extraction_unit(self, unit)
			if early then
				-- Stock enables every registered transition point at every section
				-- change. Remove earlier extraction points from that shared set.
				self._transition_activator_units[unit] = nil
				if Unit.alive(unit) then
					Unit.flow_event(unit, "lua_disable_transition_activator")
				end
				if not State.get().early_extraction_suppressed then
					State.get().early_extraction_suppressed = {}
				end
				if not State.get().early_extraction_suppressed[index] then
					State.get().early_extraction_suppressed[index] = true
					mod:info("Removed extraction activator from Expedition section " .. tostring(index))
				end
			elseif Unit.alive(unit) then
				Unit.flow_event(unit, "expedition_enable_active_transition_activators")
			end
		end
		return
	end
	return func(self, ...)
end)

-- Stock extraction interactables remain authored by the game, but cannot end a
-- CWO run until its final generated Expedition section.
mod:hook(ExpeditionLogicServer, "event_expedition_validate_game_mode_completion", function(func, self, volume_unit, ...)
	if is_cwo_expedition() then
		-- The game stores the active section as a 1-based index. Validate here
		-- as a final guard even if an old extraction activator remains alive.
		local index = tonumber(self._current_section_index) or current_section_index(self) or 0
		local section_count = self._expedition and #self._expedition or 0
		State.set_zone(index, section_count)
		if section_count == 0 or index < section_count then
			mod:warning("Blocked extraction from non-final Expedition section " .. tostring(index) .. "/" .. tostring(section_count))
			return
		end
	end
	return func(self, volume_unit, ...)
end)

-- Last-resort guard at the game-mode manager boundary. Expedition's validator
-- may already have started its extraction flow before this completion request.
mod:hook(GameModeManager, "complete_game_mode", function(func, self, reason, ...)
	if reason == "extracted" and is_cwo_expedition() then
		local logic = active_expedition_logic()
		local index = logic and (tonumber(logic._current_section_index) or current_section_index(logic)) or 0
		local section_count = logic and #(logic._expedition or {}) or 0
		State.set_zone(index, section_count)
		if section_count == 0 or index < section_count then
			if not State.get().early_extraction_completion_blocked then
				State.get().early_extraction_completion_blocked = true
				mod:warning("Blocked game-mode extraction completion in Expedition section " .. tostring(index) .. "/" .. tostring(section_count))
			end
			return
		end
	end
	return func(self, reason, ...)
end)

-- Early extraction points can be registered before the stock enable event.
-- Keep them out of the global activator list so later sections cannot revive them.
mod:hook(ExpeditionLogicServer, "expedition_register_transition_activator", function(func, self, unit, ...)
	if is_cwo_expedition() then
		local early, index = early_extraction_unit(self, unit)
		if early then
			if Unit.alive(unit) then Unit.flow_event(unit, "lua_disable_transition_activator") end
			mod:info("Skipped extraction activator registration for Expedition section " .. tostring(index))
			return
		end
	end
	return func(self, unit, ...)
end)

mod:hook(ExpeditionLogicServer, "event_start_location_safe_zone_door_defence_sequence", function(func, self, ...)
	-- The stock defence AutoEvent is registered here. Queue our packets when
	-- that event actually starts spawning enemies, not at registration time.
	return func(self, ...)
end)

-- A Site of Interest need not contain a progression objective. Match the
-- stock AutoEvent to the generated opportunity level itself.
mod._cwo_find_site_group = function(position, owning_level)
	if not is_cwo_expedition() then return nil end
	local logic = active_expedition_logic()
	local section_index = logic and current_section_index(logic)
	local section = section_index and logic._expedition and logic._expedition[section_index]
	if not section then return nil end
	local best_index, best_level_data, best_distance_sq
	for index, level_data in ipairs(section.levels_data or {}) do
		if level_data.template_type == "opportunity_level" and level_data.level then
			if owning_level and level_data.level == owning_level then
				best_index, best_level_data = index, level_data
				break
			end
			local boxed_center = level_data.position
			if position and boxed_center then
				local center = boxed_center:unbox()
				local width = tonumber(tostring(level_data.level_name or ""):match("_(%d+)m_")) or 48
				local radius = width * 0.5 + 12
				local dx, dy = position.x - center.x, position.y - center.y
				local distance_sq = dx * dx + dy * dy
				if distance_sq <= radius * radius and (not best_distance_sq or distance_sq < best_distance_sq) then
					best_index, best_level_data, best_distance_sq = index, level_data, distance_sq
				end
			end
		end
	end
	if not best_level_data then return nil end
	local group_id = tostring(section_index) .. ":" .. tostring(best_index)
	local groups = mod._cwo_site_work_groups
	if not groups[group_id] then
		groups[group_id] = { section_index = section_index, level_data = best_level_data }
	end
	return group_id
end

mod._cwo_on_stock_auto_event_wave = function(event_data)
	if not is_cwo_expedition() or not event_data then return end
	local logic = active_expedition_logic()
	if not logic then return end
	if event_data.uuid == logic._active_defence_auto_event_id then
		request_bunker_wave(logic)
		return
	end
	local group_id = event_data._solo_warrior_cwo_site_group
	local entry = group_id and mod._cwo_site_work_groups and mod._cwo_site_work_groups[group_id]
	if not entry or entry.committed then return end
	entry.committed = true
	entry.solo_wave_selected = math.random() < 0.5
	mod:info("Site of Interest stock objective wave started: " .. tostring(group_id)
		.. "; Solo Warrior wave " .. (entry.solo_wave_selected and "selected" or "skipped"))
	if entry.solo_wave_selected then
		request_wave_once(logic, "site_of_interest_" .. tostring(group_id))
	end
end

-- The extraction level template stores the exact call unit on its section.
-- Use that identity rather than guessing from unit names or metadata.
mod:hook(ExpeditionLogicServer, "expedition_transition_activator_started", function(func, self, started_unit, ...)
	local section = self.current_section and self:current_section()
	if not section then
		local section_index = current_section_index(self)
		section = section_index and self._expedition and self._expedition[section_index]
	end
	local final_extraction = false
	if is_cwo_expedition() and section and started_unit == section.extraction_unit then
		if not current_section_is_final(self) then
			if Unit.alive(started_unit) then Unit.flow_event(started_unit, "lua_disable_transition_activator") end
			mod:warning("Rejected an early Expedition extraction activation")
			return
		end
		final_extraction = true
	end
	local result = func(self, started_unit, ...)
	-- The lever fires this server callback; the base extraction-level event
	-- is not a reliable signal for this interaction in every generated level.
	if final_extraction then request_wave_burst(self, "valkyrie_extraction", 3) end
	return result
end)

Campaign.register()

if SoloWarrior and SoloWarrior.register_campaign_launch_handler then
	SoloWarrior.register_campaign_launch_handler("chaos_wastes_outside", function(node)
		return Launch.start(type(node) == "table" and node.id or node)
	end)
	SoloWarrior.register_campaign_launch_result_handler("chaos_wastes_outside", function(node_id, outcome, debug_run, final_zone)
		local director = mod._director
		local progress_allowed = not director or type(director.campaign_progress_allowed) ~= "function"
			or director.campaign_progress_allowed()
		if outcome == "won" and not debug_run and final_zone and progress_allowed then
			Campaign.record_completion(node_id)
		end
		dispose_mortis_manager(false)
		MedicaeStations.cleanup()
		PortalRituals.cleanup()
		mod._cwo_cleanup_pending = true
		State.reset(outcome == "won" and "run completed" or "run failed")
		spawned_level_units = {}
		early_extraction_interactees = {}
		disabled_extraction_units = {}
		early_extraction_unit_indices = {}
		set_solo_warrior_mode_active(false)
		AssetLoader.release()
	end)
	SoloWarrior.register_menu_mode_launch_handler("chaos_wastes_outside", function(time_of_day, event_id)
		return Launch.start(nil, time_of_day, event_id)
	end)
end

mod._cwo_prepare_multiplayer = function(selection)
	if type(selection) ~= "table" or selection.mission_id ~= "exp_wastes"
		or type(selection.time_of_day) ~= "string"
		or selection.campaign_node_id ~= nil and (type(selection.campaign_node_id) ~= "string"
			or not SoloWarrior._campaign_api or not SoloWarrior._campaign_api.node(selection.campaign_node_id)) then
		return false, "Invalid Chaos Wastes Outside multiplayer settings"
	end
	local circumstance_by_time = { day = "default", dawn = "exps_dawn", darkness = "exps_dark" }
	local circumstance = circumstance_by_time[selection.time_of_day]
	local event_aliases = {
		none = "none",
		lightning = "lightning_strikes_targeted_random_player_looping",
		lightning_strikes_targeted_random_player_looping = "lightning_strikes_targeted_random_player_looping",
		sand_vortex = "spawn_sand_vortex",
		spawn_sand_vortex = "spawn_sand_vortex",
		nurgle_flies = "spawn_nurgle_flies",
		spawn_nurgle_flies = "spawn_nurgle_flies",
	}
	local event_id = event_aliases[selection.expedition_event_id or "none"]
	if not circumstance or not event_id or (event_id ~= "none" and not ExpeditionEventTemplates[event_id]) then
		return false, "Unsupported Chaos Wastes Outside multiplayer settings"
	end
	State.begin(selection.campaign_node_id, selection.time_of_day, event_id)
	mod._chaos_wastes_outside_launch_pending = true
	mod._menu_custom_game_mode = "chaos_wastes_outside"
	mod._menu_circumstance_id = "default"
	mod._menu_expedition_event_id = "none"
	mod._menu_cwo_time_of_day = selection.time_of_day
	AssetLoader.request()
	return true, circumstance
end

-- Expedition inherits GameModeBase, so the co-op mission buff initializer never
-- runs here. Install Mortis after the stock Expedition mode has initialized.
mod:hook(GameModeExpedition, "init", function(func, self, game_mode_context, game_mode_name, network_event_delegate)
	local result = func(self, game_mode_context, game_mode_name, network_event_delegate)
	local state = State.get()
	if not (state.launch_pending or state.active)
		or not mod:is_enabled() or mod._solo_warrior_run_active ~= true
		or mod._solo_warrior_mission_id ~= "exp_wastes" then
		return result
	end
	mod._cwo_cleanup_pending = nil
	if state.launch_pending then
		if not State.activate() then return result end
		set_solo_warrior_mode_active(true)
	end
	AssetLoader.request()

	local shim = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/chaos_wastes_outside/game_mode_shim")
	shim.install(self)
	if #shim.missing_members(self) > 0 then
		mod:error("Expedition Mortis buff integration is missing required game-mode members")
		return result
	end

	constructing_manager = true
	local ok, manager = pcall(function()
		return HordeMissionBuffsManager:new(self._is_server, self, game_mode_name, network_event_delegate)
	end)
	constructing_manager = false
	if not ok then
		mod:error("Could not initialize the Mortis Trials buff manager: " .. tostring(manager))
		return result
	end

	self._mission_buffs_manager = manager
	mod._cwo_mission_buffs_manager = manager
	tracked_mode = self
	-- The family selector is enabled when a human player actually spawns, so
	-- late joiners get their own archetype choice instead of a mission-wide prompt.
	mod:info("Mortis Trials buff manager initialized for Chaos Wastes Outside")
	return result
end)

-- Mortis' stock spawn handler creates a family (archetype) choice for a human
-- without one, but only after the run has initiated family selection. Initiate
-- it here per CWO player spawn rather than during GameModeExpedition.init.
mod:hook(HordeMissionBuffsManager, "_manage_player_spawn", function(func, self, player, is_respawn, ...)
	if self == mod._cwo_mission_buffs_manager and State.is_active()
		and self._is_server and player and player.is_human_controlled
		and player:is_human_controlled() then
		local handler = self._mission_buffs_handler
		local local_player = Managers.player and Managers.player:local_player_safe(1)
		local restoring_local_player = State.get().restore_pending and local_player == player
		if handler and not restoring_local_player then
			local ok, family = pcall(handler.get_buff_family_selected_by_player, handler, player)
			if ok and not family then
				handler:buff_family_choice_initiated()
			end
		end
	end

	return func(self, player, is_respawn, ...)
end)

-- A late CWO joiner chooses an archetype only. Do not replay the Mortis Trials
-- wave/island catch-up rewards after that choice; CWO has its own boon economy.
mod:hook(HordeMissionBuffsManager, "check_catchup_for_new_player", function(func, self, player, ...)
	if self == mod._cwo_mission_buffs_manager and State.is_active() then return end
	return func(self, player, ...)
end)

-- Mortis Trials exposes the archetype selector and boon cards through its
-- native mission-buffs events. Keeping the manager alive across zone streaming
-- preserves the selected archetype and accumulated boons for this one run.
mod:hook(HordeMissionBuffsManager, "_fetch_backend_data_needed_before_player_data_initialization", function(func, self)
	if constructing_manager then
		self._backend_weighted_randomization = { buff_family_weights = {} }
		self._backend_buffs_to_exclude = {}
		return
	end
	return func(self)
end)

mod._cwo_update = function(dt)
	if not State.is_active() then return end
	local pending_encounters = State.get().pending_encounters
	for trigger_id in pairs(pending_encounters) do
		pending_encounters[trigger_id] = nil
		State.get().wave_triggers[trigger_id] = nil
		queue_solo_warrior_wave(State.get(), trigger_id)
	end
	Boons.update_pending_purchase()
	buff_snapshot_accum = buff_snapshot_accum + (tonumber(dt) or 0)
	if buff_snapshot_accum < 1 then return end
	buff_snapshot_accum = 0
	local player = Managers.player and Managers.player:local_player_safe(1)
	local manager = mod._cwo_mission_buffs_manager
	local handler = manager and manager._mission_buffs_handler
	local persistent = handler and handler._persistent_data
	if not manager or not player then return end
	if State.get().restore_pending and player.player_unit and Unit.alive(player.player_unit) then
		local selector = manager._mission_buffs_selector
		if State.get().archetype and selector then
			pcall(selector.set_buff_family_for_player, selector, player, State.get().archetype, false)
		end
		for buff_name, stacks in pairs(State.get().boons) do
			for _ = 1, stacks do
				Managers.event:trigger("mission_buffs_event_add_externally_controlled_to_player", player, buff_name)
			end
		end
		State.get().restore_pending = false
	end
	if persistent then
		local ok_buffs, buffs = pcall(persistent.get_buffs_given_to_player, persistent, player)
		if ok_buffs and type(buffs) == "table" then
			local snapshot = {}
			for buff_name, data in pairs(buffs) do snapshot[buff_name] = data and data.stacks or 1 end
			State.get().boons = snapshot
		end
		local ok_family, family = pcall(handler.get_buff_family_selected_by_player, handler, player)
		if ok_family and family then State.get().archetype = family end
	end
	local state = State.get()
	if state.archetype and not state.shop_hint_shown and player.player_unit and Unit.alive(player.player_unit) then
		local key = shop_key_label()
		if key then
			state.shop_hint_shown = true
			mod:echo(mod:localize("cwo_shop_hint", key))
		end
	end
end

-- The Expedition logic reports the currently active section. This state is
-- used to reject successful completion before the final zone.
mod:hook(ExpeditionLogicServer, "update", function(func, self, dt, ...)
	local result = func(self, dt, ...)
	if not State.is_active() then return result end
	disable_early_extraction_activators(self)
	disable_early_extraction_level_units()
	local section_index = current_section_index(self)
	if section_index then
		State.set_zone(section_index, #(self._expedition or {}))
		MedicaeStations.update(self, section_index)
		DormantHosts.update(dt, self, section_index)
		PortalRituals.update(self, section_index)
	end
	return result
end)

mod:hook(GameModeExpedition, "destroy", function(func, self)
	if tracked_mode == self then dispose_mortis_manager(State.is_active()) end
	return func(self)
end)

mod._cwo_on_disabled = function()
	MedicaeStations.cleanup()
	dispose_mortis_manager(false)
	PortalRituals.cleanup()
	State.reset("mod disabled")
	spawned_level_units = {}
	early_extraction_interactees = {}
	disabled_extraction_units = {}
	early_extraction_unit_indices = {}
	set_solo_warrior_mode_active(false)
	AssetLoader.release()
	mod._cwo_mission_buffs_manager = nil
	tracked_mode = nil
	State.get().restore_pending = false
	buff_snapshot_accum = 0
end

mod._cwo_on_launch_cancelled = function(reason)
	MedicaeStations.cleanup()
	local was_active = State.get().active
	dispose_mortis_manager(false)
	PortalRituals.cleanup()
	if was_active then mod._cwo_cleanup_pending = true end
	State.reset(reason or "launch cancelled")
	spawned_level_units = {}
	early_extraction_interactees = {}
	disabled_extraction_units = {}
	early_extraction_unit_indices = {}
	set_solo_warrior_mode_active(false)
	AssetLoader.release()
end

mod._cwo_on_game_state_changed = function(status, state_name)
	local state = State.get()
	if state_name == "StateGameplay" and status == "enter"
		and (state.launch_pending or state.active) then
		local mechanism = Managers.mechanism and Managers.mechanism._mechanism
		local data = mechanism and mechanism._mechanism_data
		if not mod._solo_warrior_launch_pending
			and (not data or data.mission_name ~= "exp_wastes") then
			if mod._cwo_abort_launch then mod._cwo_abort_launch("entered another mission") end
			state = State.get()
		end
	end
	if state_name == "StateGameplay" and status == "enter" and not state.active then
		mod._cwo_cleanup_pending = nil
	end
	if state_name == "StateGameplay" and status == "enter" and state.active then
		local mechanism = Managers.mechanism and Managers.mechanism._mechanism
		local data = mechanism and mechanism._mechanism_data
		if data and data.mission_name == "exp_wastes" then
			state.gameplay_entered = true
			mod:info("Chaos Wastes Outside entered its Expedition gameplay state")
		end
	elseif status == "exit" and state_name == "StateGameplay" and state.active then
		-- Solo Play exits the hub's StateGameplay while loading the selected
		-- mission. Preserve the CWO state until exp_wastes itself has entered.
		if not state.gameplay_entered then
			mod:info("Keeping Chaos Wastes Outside active through the hub-to-Expedition transition")
			return
		end
		dispose_mortis_manager(false)
		MedicaeStations.cleanup()
		PortalRituals.cleanup()
		mod._cwo_cleanup_pending = true
		State.reset("Expedition gameplay ended")
		spawned_level_units = {}
		early_extraction_interactees = {}
		disabled_extraction_units = {}
		early_extraction_unit_indices = {}
		set_solo_warrior_mode_active(false)
		AssetLoader.release()
		mod._cwo_mission_buffs_manager = nil
		tracked_mode = nil
		State.get().restore_pending = false
		buff_snapshot_accum = 0
	end
end

