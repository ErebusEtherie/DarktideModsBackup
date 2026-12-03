local mod = get_mod("SoloWarrior")
local SoloPlay = get_mod("SoloPlay")
local Plan = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/encounter_plan")
local Campaign = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/campaign")
local Director = {}

local PacingManager = require("scripts/managers/pacing/pacing_manager")
local MinionSpawnManager = require("scripts/managers/minion/minion_spawn_manager")
local HordePacing = require("scripts/managers/pacing/horde_pacing/horde_pacing")
local HordeTemplates = require("scripts/managers/horde/horde_templates")
local SpecialsPacing = require("scripts/managers/pacing/specials_pacing/specials_pacing")
local RoamerPacing = require("scripts/managers/pacing/roamer_pacing/roamer_pacing")
local MinionBehaviorExtension = require("scripts/extension_systems/behavior/minion_behavior_extension")
local PlayerUnitSpawnManager = require("scripts/managers/player/player_unit_spawn_manager")
local BotSpawning = require("scripts/managers/bot/bot_spawning")
local AutoEvent = require("scripts/managers/pacing/auto_event/auto_event")
local TerrorEventManager = require("scripts/managers/terror_event/terror_event_manager")
local GameModeSettings = require("scripts/settings/game_mode/game_mode_settings")
local MissionTemplates = require("scripts/settings/mission/mission_templates")
local temporarily_suspended_weapon_swap_mod

local function suspend_guarantee_weapon_swap()
	if temporarily_suspended_weapon_swap_mod then return end
	local weapon_swap_mod = get_mod("guarantee_weapon_swap")
	if not weapon_swap_mod or type(weapon_swap_mod.disable_all_hooks) ~= "function"
		or type(weapon_swap_mod.enable_all_hooks) ~= "function" then
		return
	end
	local ok, err = pcall(function()
		weapon_swap_mod:disable_all_hooks()
	end)
	if ok then
		temporarily_suspended_weapon_swap_mod = weapon_swap_mod
		mod:info("Temporarily suspended Guarantee Weapon Swap hooks for the Solo Warrior prologue")
	else
		mod:warning("Could not suspend Guarantee Weapon Swap for the Solo Warrior prologue: " .. tostring(err))
	end
end

local function restore_guarantee_weapon_swap()
	local weapon_swap_mod = temporarily_suspended_weapon_swap_mod
	if not weapon_swap_mod then return end
	temporarily_suspended_weapon_swap_mod = nil
	local ok, err = pcall(function()
		weapon_swap_mod:enable_all_hooks()
	end)
	if ok then
		mod:info("Restored Guarantee Weapon Swap hooks after the Solo Warrior prologue")
	else
		mod:warning("Could not restore Guarantee Weapon Swap after the Solo Warrior prologue: " .. tostring(err))
	end
end

-- The prologue template grants training-only modifiers and omits the stock
-- failure outro. Change both only for an explicit Solo Warrior launch.
local function remove_prologue_training_modifiers()
	local prologue = MissionTemplates.prologue
	local modifiers = prologue and prologue.gameplay_modifiers
	if not prologue then return end
	if not mod._prologue_gameplay_modifiers_backup and type(modifiers) == "table" then
		local backup, filtered, changed = {}, {}, false
		for _, name in ipairs(modifiers) do
			backup[#backup + 1] = name
			if name == "unkillable" or name == "infinite_ammo_reserve" then
				changed = true
			else
				filtered[#filtered + 1] = name
			end
		end
		if changed then
			mod._prologue_gameplay_modifiers_backup = { template = prologue, modifiers = backup }
			prologue.gameplay_modifiers = filtered
			mod:info("Removed prologue training modifiers: unkillable, infinite_ammo_reserve")
		end
	end
	if not mod._prologue_cinematics_backup and type(prologue.cinematics) == "table" then
		mod._prologue_cinematics_backup = { template = prologue, cinematics = prologue.cinematics }
		prologue.cinematics = table.clone(prologue.cinematics)
		prologue.cinematics.outro_fail = { "outro_fail" }
		mod:info("Enabled the stock failure outro for the Solo Warrior prologue")
	end
end

local function restore_prologue_training_modifiers()
	local backup = mod._prologue_gameplay_modifiers_backup
	if backup then
		backup.template.gameplay_modifiers = backup.modifiers
		mod._prologue_gameplay_modifiers_backup = nil
	end
	local cinematics_backup = mod._prologue_cinematics_backup
	if cinematics_backup then
		cinematics_backup.template.cinematics = cinematics_backup.cinematics
		mod._prologue_cinematics_backup = nil
	end
end

local function debug_mode_enabled()
	return mod:get("show_progress_debug") == true
end

-- Keep mod diagnostics out of ordinary runs; the option label is the user's
-- Debug Mode switch, and all gameplay warnings/errors route through these.
local function debug_warning(message)
	if debug_mode_enabled() then mod:warning(message) end
end

local function debug_error(message)
	if debug_mode_enabled() then mod:error(message) end
end

local function is_hunting_grounds_condition(condition_id)
	local name = string.lower(tostring(condition_id or ""))
	return string.find(name, "hunt", 1, true) ~= nil or string.find(name, "hound", 1, true) ~= nil
end

local function campaign_progress_allowed()
	local realms = mod._realms_integration
	if realms and type(realms.track_campaign_players) == "function" then realms.track_campaign_players() end
	if mod._solo_warrior_campaign_had_multiple_players == true then return false end
	local player_manager = Managers and Managers.player
	local players = player_manager and player_manager.human_players and player_manager:human_players()
	local count = 0
	for _, player in pairs(players or {}) do
		if player then
			count = count + 1
			if count > 1 then
				mod._solo_warrior_campaign_had_multiple_players = true
				return false
			end
		end
	end
	return true
end

Director.campaign_progress_allowed = campaign_progress_allowed

-- Persist campaign progress only on a completed win from a Solo Warrior
-- campaign launch. Normal Solo Play remains outside this state machine.
mod:hook_require("scripts/managers/game_mode/game_mode_manager", function(GameModeManager)
	if GameModeManager._solo_warrior_campaign_result_hooked then return end
	GameModeManager._solo_warrior_campaign_result_hooked = true
	if type(GameModeManager._set_end_conditions_met) ~= "function" then
		debug_warning("Campaign progress hook unavailable: GameModeManager end-condition method not found")
		return
	end
	mod:hook(GameModeManager, "_set_end_conditions_met", function(func, self, outcome, ...)
		local campaign_node = mod._solo_warrior_campaign_node_id and Campaign.node(mod._solo_warrior_campaign_node_id)
		local external_campaign_handler = campaign_node and campaign_node.launch_handler
			and mod._campaign_launch_result_handlers and mod._campaign_launch_result_handlers[campaign_node.launch_handler]
		local external_run = external_campaign_handler and mod._run_state
		local external_final_zone = external_run and external_run.campaign_node_id == campaign_node.id
			and type(external_run.zone_count) == "number" and external_run.zone_count > 0
			and type(external_run.zone_index) == "number"
			and external_run.zone_index >= external_run.zone_count
		local campaign_node_id = outcome == "won" and not (campaign_node and campaign_node.launch_handler)
			and mod._solo_warrior_run_active == true
			and mod._solo_warrior_campaign_active == true and mod._solo_warrior_campaign_node_id
			and mod._solo_warrior_debug_campaign_run ~= true and not debug_mode_enabled()
			and campaign_progress_allowed()
			and mod._solo_warrior_campaign_node_id or nil
		local result = func(self, outcome, ...)
		if campaign_node_id then Campaign.record_completion(campaign_node_id) end
		if type(external_campaign_handler) == "function" then
			local ok, err = pcall(external_campaign_handler, campaign_node.id, outcome,
				mod._solo_warrior_debug_campaign_run == true or debug_mode_enabled(), external_final_zone)
			if not ok then debug_warning("External campaign result handler failed: " .. tostring(err)) end
		end
		return result
	end)
end)

local ok_mission_objective_templates, MissionObjectiveTemplates = pcall(require, "scripts/settings/mission_objective/mission_objective_templates")
if not ok_mission_objective_templates then MissionObjectiveTemplates = nil end
local MutatorTemplates = require("scripts/settings/mutator/mutator_templates")
local CircumstanceTemplates = require("scripts/settings/circumstance/circumstance_templates")
local Breeds = require("scripts/settings/breed/breeds")
local MinionDifficultySettings = require("scripts/settings/difficulty/minion_difficulty_settings")
local DialogueBreedSettings = require("scripts/settings/dialogue/dialogue_breed_settings")
local NetworkLookup = require("scripts/network_lookup/network_lookup")
local MEGA_OGRYN_BREED = "solo_warrior_mega_ogryn"
local PACK_MASTER_PRIME_DISPLAY_NAME_KEY = "loc_breed_display_name_solo_warrior_pack_master_prime"
local PLAGUE_OGRYN_PRIME_BREED = "solo_warrior_plague_ogryn_prime"
local PLAGUE_OGRYN_PRIME_DISPLAY_NAME_KEY = "loc_breed_display_name_solo_warrior_plague_ogryn_prime"
local BEAST_OF_NURGLE_PRIME_BREED = "solo_warrior_beast_of_nurgle_prime"
local BEAST_OF_NURGLE_PRIME_DISPLAY_NAME_KEY = "loc_breed_display_name_solo_warrior_beast_of_nurgle_prime"
Director._prophet_of_decay_breed = "solo_warrior_prophet_of_decay"
Director._custom_boss_voice_parents = {
	solo_warrior_rising_champion = "renegade_captain",
	solo_warrior_blight_herald = "renegade_twin_captain",
	solo_warrior_pestilent_reaver = "renegade_twin_captain_two",
	solo_warrior_prophet_of_decay = "renegade_wizard",
}
mod:hook_require("scripts/utilities/vo", function(Vo)
	if Vo._solo_warrior_custom_breed_voice_hooked then return end
	Vo._solo_warrior_custom_breed_voice_hooked = true
	local function custom_voice_parent(unit)
		if not ALIVE[unit] then return nil end
		local unit_data = ScriptUnit.has_extension(unit, "unit_data_system")
		local breed = unit_data and unit_data:breed()
		return breed and Director._custom_boss_voice_parents[breed.name]
	end
	mod:hook(Vo, "enemy_generic_vo_event", function(func, unit, trigger_id, breed_name, target_distance, ...)
		return func(unit, trigger_id, custom_voice_parent(unit) or breed_name, target_distance, ...)
	end)
	mod:hook(Vo, "enemy_vo_event", function(func, unit, event_name, ...)
		local parent = custom_voice_parent(unit)
		local dialogue = parent and ScriptUnit.has_extension(unit, "dialogue_system")
		if dialogue then
			local ok, event_data = pcall(dialogue.get_event_data_payload, dialogue)
			if ok and event_data then
				event_data.enemy_tag = parent
				return dialogue:trigger_dialogue_event(event_name, event_data)
			end
		end
		return func(unit, event_name, ...)
	end)
	mod:hook(Vo, "enemy_spawn_vo_event", function(func, unit, event_name, ...)
		local parent = custom_voice_parent(unit)
		local dialogue = parent and ScriptUnit.has_extension(unit, "dialogue_system")
		if dialogue then
			local ok, event_data = pcall(dialogue.get_event_data_payload, dialogue)
			if ok and event_data then
				event_data.enemy_tag = parent
				return dialogue:trigger_dialogue_event(event_name, event_data)
			end
		end
		return func(unit, event_name, ...)
	end)
end)
Director._prophet_of_decay_display_name_key = "loc_breed_display_name_solo_warrior_prophet_of_decay"
local RISING_CAPTAIN = "solo_warrior_rising_champion"
local BLESSED_SPAWN = "solo_warrior_blessed_champion_spawn"
Director._captain_candidates = {
	RISING_CAPTAIN,
	"solo_warrior_blight_herald",
	"solo_warrior_pestilent_reaver",
}
function Director._choose_captain()
	local available = {}
	for _, name in ipairs(Director._captain_candidates) do
		if Breeds[name] then available[#available + 1] = name end
	end
	if #available == 0 then return "renegade_captain" end
	return available[math.random(#available)]
end
local rising_breeds = {
	{ name = RISING_CAPTAIN, parent = "renegade_captain", key = "loc_breed_display_name_rising_champion" },
	{ name = BLESSED_SPAWN, parent = "chaos_spawn", key = "loc_breed_display_name_blessed_champion" },
}
if not Breeds[MEGA_OGRYN_BREED] then
	local houndmaster_breed = Breeds.chaos_ogryn_houndmaster
	if houndmaster_breed then
		local mega_ogryn_breed = table.clone(houndmaster_breed)
		mega_ogryn_breed.name = MEGA_OGRYN_BREED
		mega_ogryn_breed.display_name = PACK_MASTER_PRIME_DISPLAY_NAME_KEY
		mega_ogryn_breed.tags = table.clone(houndmaster_breed.tags or {})
		Breeds[MEGA_OGRYN_BREED] = mega_ogryn_breed
	else
		debug_warning("Could not register Pack Master Prime: stock Houndmaster breed is unavailable")
	end
end
if Breeds[MEGA_OGRYN_BREED] then
	Breeds[MEGA_OGRYN_BREED].display_name = PACK_MASTER_PRIME_DISPLAY_NAME_KEY
end

if not Breeds[PLAGUE_OGRYN_PRIME_BREED] then
	local plague_ogryn_breed = Breeds.chaos_plague_ogryn
	if plague_ogryn_breed then
		local prime_breed = table.clone(plague_ogryn_breed)
		prime_breed.name = PLAGUE_OGRYN_PRIME_BREED
		prime_breed.display_name = PLAGUE_OGRYN_PRIME_DISPLAY_NAME_KEY
		prime_breed.tags = table.clone(plague_ogryn_breed.tags or {})
		Breeds[PLAGUE_OGRYN_PRIME_BREED] = prime_breed
	else
		debug_warning("Could not register Plague Ogryn Prime: stock Plague Ogryn breed is unavailable")
	end
end
if Breeds[PLAGUE_OGRYN_PRIME_BREED] then
	Breeds[PLAGUE_OGRYN_PRIME_BREED].display_name = PLAGUE_OGRYN_PRIME_DISPLAY_NAME_KEY
end

if not Breeds[BEAST_OF_NURGLE_PRIME_BREED] then
	local beast_breed = Breeds.chaos_beast_of_nurgle
	if beast_breed then
		local prime_breed = table.clone(beast_breed)
		prime_breed.name = BEAST_OF_NURGLE_PRIME_BREED
		prime_breed.display_name = BEAST_OF_NURGLE_PRIME_DISPLAY_NAME_KEY
		prime_breed.tags = table.clone(beast_breed.tags or {})
		if type(prime_breed.run_speed) == "number" then prime_breed.run_speed = prime_breed.run_speed * 2 end
		if type(prime_breed.walk_speed) == "number" then prime_breed.walk_speed = prime_breed.walk_speed * 2 end
		Breeds[BEAST_OF_NURGLE_PRIME_BREED] = prime_breed
	else
		debug_warning("Could not register Beast of Nurgle Prime: stock Beast of Nurgle breed is unavailable")
	end
end
if Breeds[BEAST_OF_NURGLE_PRIME_BREED] then
	Breeds[BEAST_OF_NURGLE_PRIME_BREED].display_name = BEAST_OF_NURGLE_PRIME_DISPLAY_NAME_KEY
end
do
	local parent = Breeds.renegade_wizard
	if parent and not Breeds[Director._prophet_of_decay_breed] then
		local prophet = table.clone(parent)
		prophet.name = Director._prophet_of_decay_breed
		-- Reuse the Spillway wizard's authored AI while giving the clone its own
		-- breed name for Creature Spawner and its health bar.
		prophet.behavior_tree_name = "renegade_wizard"
		prophet.display_name = Director._prophet_of_decay_display_name_key
		prophet.boss_display_name = Director._prophet_of_decay_display_name_key
		prophet.boss_health_bar_disabled = false
		prophet.has_scripted_death_sequence = false
		prophet.use_wounds = false
		prophet.can_have_invulnerable_toughness = false
		prophet.is_unkillable = false
		prophet.is_invulnerable = false
		prophet.toughness_armor_type = nil
		prophet.toughness_template = nil
		prophet.spawn_buffs = nil
		if type(prophet.walk_speed) == "number" then prophet.walk_speed = prophet.walk_speed * 0.5 end
		if type(prophet.run_speed) == "number" then prophet.run_speed = prophet.run_speed * 0.5 end
		prophet.tags = table.clone(parent.tags or {})
		-- Let stock boss encounter systems recognize the clone as a monstrosity.
		prophet.tags.monster = true
		prophet.is_boss = true
		if type(prophet.hit_zones) == "table" then
			local hit_zones = {}
			for _, zone in ipairs(prophet.hit_zones) do
				if zone.name ~= "captain_void_shield" then hit_zones[#hit_zones + 1] = zone end
			end
			prophet.hit_zones = hit_zones
		end
		if type(prophet.hit_zone_ragdoll_actors) == "table" then
			prophet.hit_zone_ragdoll_actors.captain_void_shield = nil
		end
		if type(prophet.hitzone_hit_effect_armor_override) == "table" then
			prophet.hitzone_hit_effect_armor_override.captain_void_shield = nil
		end
		Breeds[Director._prophet_of_decay_breed] = prophet
	elseif not parent then
		debug_warning("Could not register Prophet of Decay: stock wizard breed is unavailable")
	end
end
for _, definition in ipairs(rising_breeds) do
	local parent = Breeds[definition.parent]
	if parent and not Breeds[definition.name] then
		local clone = table.clone(parent)
		clone.name = definition.name
		clone.display_name = definition.key
		clone.boss_display_name = definition.name == RISING_CAPTAIN and parent.boss_display_name or definition.key
		clone.tags = table.clone(parent.tags or {})
		Breeds[definition.name] = clone
	end
end

local prime_boss_display_names = {
	[MEGA_OGRYN_BREED] = {
		localization_key = "wave_mega_ogryn",
		wave_profile = "mega_ogryn",
		base_breed = "chaos_ogryn_houndmaster",
		fallback_titles = { "Pack Master", "Houndmaster" },
	},
	[PLAGUE_OGRYN_PRIME_BREED] = {
		localization_key = "wave_plague_ogryn_prime",
		wave_profile = "plague_ogryn_prime",
		base_breed = "chaos_plague_ogryn",
		fallback_titles = { "Plague Ogryn" },
	},
	[BEAST_OF_NURGLE_PRIME_BREED] = {
		localization_key = "wave_beast_of_nurgle_prime",
		wave_profile = "beast_of_nurgle_prime",
		base_breed = "chaos_beast_of_nurgle",
		fallback_titles = { "Beast of Nurgle" },
	},
	[Director._prophet_of_decay_breed] = {
		localization_key = "wave_prophet_of_decay",
		wave_profile = "prophet_of_decay",
		base_breed = "renegade_wizard",
		fallback_titles = { "Renegade Wizard" },
	},
	[RISING_CAPTAIN] = { localization_key = "rising_champion", wave_profile = "captains", base_breed = "renegade_captain", override_title = true },
	[BLESSED_SPAWN] = { localization_key = "blessed_champion", wave_profile = "captains", base_breed = "chaos_spawn", override_title = true },
	solo_warrior_blight_herald = { localization_key = "blight_herald", wave_profile = "captains", base_breed = "renegade_twin_captain", override_title = true },
	solo_warrior_pestilent_reaver = { localization_key = "pestilent_reaver", wave_profile = "captains", base_breed = "renegade_twin_captain_two", override_title = true },
}
local prime_display_name_keys = {
	[PACK_MASTER_PRIME_DISPLAY_NAME_KEY] = "wave_mega_ogryn",
	[PLAGUE_OGRYN_PRIME_DISPLAY_NAME_KEY] = "wave_plague_ogryn_prime",
	[BEAST_OF_NURGLE_PRIME_DISPLAY_NAME_KEY] = "wave_beast_of_nurgle_prime",
	[Director._prophet_of_decay_display_name_key] = "prophet_of_decay",
	loc_breed_display_name_rising_champion = "rising_champion",
	loc_breed_display_name_blessed_champion = "blessed_champion",
	loc_breed_display_name_blight_herald = "blight_herald",
	loc_breed_display_name_pestilent_reaver = "pestilent_reaver",
	loc_breed_display_name_solo_warrior_scab_grenadier = "scab_grenadier",
	loc_breed_display_name_solo_warrior_dreg_grenadier = "dreg_grenadier",
	loc_breed_display_name_solo_warrior_rampart = "rampart",
	loc_breed_display_name_solo_warrior_destructor = "destructor",
	loc_breed_display_name_solo_warrior_elite_sniper = "elite_sniper",
	loc_breed_display_name_solo_warrior_incinerator = "incinerator",
	loc_breed_display_name_solo_warrior_elite_burster = "elite_burster",
}
local function refresh_blessed_champion_markers(unit, breed)
	local ui_manager = Managers.ui
	local hud = ui_manager and ui_manager.get_hud and ui_manager:get_hud()
	local world_markers = hud and hud.element and hud:element("HudElementWorldMarkers")
	if not world_markers then return end
	local function refresh(marker)
		if not marker or marker.unit ~= unit then return end
		local content = marker.widget and marker.widget.content
		if not content then return end
		content.breed = breed or content.breed
		content.enemy_name_text = mod:localize("blessed_champion")
		content.header_text = content.breed and content.breed.name or content.header_text
	end
	for _, markers in pairs(world_markers._markers_by_type or {}) do
		for _, marker in ipairs(markers) do refresh(marker) end
	end
	for _, marker in pairs(world_markers._markers_by_id or {}) do refresh(marker) end
end

mod:hook_safe("HudElementWorldMarkers", "update", function()
	for unit, breed in pairs(mod._blessed_breed_overrides or {}) do
		if ALIVE[unit] then refresh_blessed_champion_markers(unit, breed) end
	end
end)

function Director._mark_blessed_champion(unit, personal_name_key, display_name_key)
	if not unit then return end
	mod._blessed_champion_units = mod._blessed_champion_units or {}
	mod._blessed_champion_units[unit] = true
	mod._blessed_spawn_name_keys = mod._blessed_spawn_name_keys or {}
	if personal_name_key then mod._blessed_spawn_name_keys[unit] = personal_name_key end
	local boss = ScriptUnit.has_extension(unit, "boss_system")
	local blessed_breed
	if boss then
		boss._solo_warrior_blessed_champion = true
		if display_name_key or personal_name_key then boss._display_name = display_name_key or personal_name_key end
		if display_name_key and type(boss._breed) == "table" then
			boss._breed = table.clone(boss._breed)
			boss._breed.display_name = display_name_key
			boss._breed.boss_display_name = display_name_key
			blessed_breed = boss._breed
		end
	end
	local unit_data = ScriptUnit.has_extension(unit, "unit_data_system")
	if display_name_key and unit_data then
		local current_breed = type(unit_data.breed) == "function" and unit_data:breed() or unit_data._breed
		if type(current_breed) == "table" and current_breed.name == RISING_CAPTAIN then
			blessed_breed = blessed_breed or table.clone(current_breed)
			blessed_breed.name = RISING_CAPTAIN
			blessed_breed.display_name = display_name_key
			blessed_breed.boss_display_name = display_name_key
			unit_data._breed = blessed_breed
			mod._blessed_breed_overrides = mod._blessed_breed_overrides or {}
			mod._blessed_breed_overrides[unit] = blessed_breed
		end
	end
	refresh_blessed_champion_markers(unit, blessed_breed)
end
function Director._rising_personal_name(name_key)
	if not name_key then return nil end
	local name = Localize(name_key)
	if type(name) ~= "string" then return tostring(name_key) end
	name = string.gsub(name, "^[Cc][Aa][Pp][Tt][Aa][Ii][Nn]%s+", "")
	name = string.gsub(name, "^Капитан%s+", "")
	name = string.gsub(name, "^капитан%s+", "")
	name = string.gsub(name, "^КАПИТАН%s+", "")
	local blessed_title = mod:localize("blessed_champion")
	local rising_title = mod:localize("rising_champion")
	if name == blessed_title or name == rising_title then return nil end
	return name
end
function Director._twin_personal_name(name_key)
	local name = Director._rising_personal_name(name_key)
	if not name then return nil end
	name = string.gsub(name, "^[Ll][Tt]%.?%s+", "")
	name = string.gsub(name, "^[Ll][Ii][Ee][Uu][Tt][Ee][Nn][Aa][Nn][Tt]%s+", "")
	name = string.gsub(name, "^Лейтенант%s+", "")
	name = string.gsub(name, "^ЛЕЙТЕНАНТ%s+", "")
	return name
end
function Director._resolve_prime_display_name(key)
	local localization_key = prime_display_name_keys[key]
	if localization_key then return mod:localize(localization_key) end
	if type(key) ~= "string" then return nil end
	local lower_key = string.lower(key)
	for _, boss_name in pairs(prime_boss_display_names) do
		local title = mod:localize(boss_name.localization_key)
		if type(title) == "string" and title ~= ""
			and string.find(lower_key, string.lower(title), 1, true) then
			-- BossExtension composes personal names and localized titles before
			-- the HUD calls Localize again. Return that completed text verbatim.
			return key
		end
	end
	return nil
end
-- Breed display names are resolved by the game LocalizationManager, while
-- mod:localize strings live in a separate table. Bridge only this custom key
-- so vanilla and modded boss health bars can use the Pack Master Prime label.
mod:hook_require("scripts/managers/localization/localization_manager", function(LocalizationManager)
	if LocalizationManager._solo_warrior_pack_master_prime_name_hooks_v2 then return end
	LocalizationManager._solo_warrior_pack_master_prime_name_hooks_v2 = true
	local has_hook = false
	if type(LocalizationManager.localize) == "function" then
		mod:hook(LocalizationManager, "localize", function(func, self, key, ...)
			local resolved = Director._resolve_prime_display_name(key)
			if resolved then return resolved end
			return func(self, key, ...)
		end)
		has_hook = true
	end
	if type(LocalizationManager._lookup) == "function" then
		mod:hook(LocalizationManager, "_lookup", function(func, self, key, ...)
			local localization_key = prime_display_name_keys[key]
			if localization_key then return mod:localize(localization_key) end
			return func(self, key, ...)
		end)
		has_hook = true
	end
	if not has_hook then
		debug_warning("Pack Master Prime display-name localization hook is unavailable")
	end
end)
-- The boss bar caches its title when the unit first appears. Refresh that
-- cached title when the surviving Rising Champion becomes Blessed.
mod:hook_require("scripts/ui/hud/elements/boss_health/hud_element_boss_health", function(HudElementBossHealth)
	if HudElementBossHealth._solo_warrior_pack_master_prime_title_hooked then return end
	HudElementBossHealth._solo_warrior_pack_master_prime_title_hooked = true
	if type(HudElementBossHealth.event_boss_encounter_start) ~= "function" then
		debug_warning("Pack Master Prime boss-bar title hook is unavailable")
		return
	end
	mod:hook(HudElementBossHealth, "event_boss_encounter_start", function(func, self, unit, boss_extension, ...)
		local result = func(self, unit, boss_extension, ...)
		local unit_data = unit and ScriptUnit.has_extension(unit, "unit_data_system")
		local breed = unit_data and unit_data:breed()
		local prime_name = breed and prime_boss_display_names[breed.name]
		if prime_name then
			local target = self._active_targets_by_unit and self._active_targets_by_unit[unit]
			if target and prime_name.override_title then
				local champion_state = mod._rising_champions and mod._rising_champions[unit]
				local name_key = breed.name == BLESSED_SPAWN
					and mod._blessed_spawn_name_keys and mod._blessed_spawn_name_keys[unit]
					or champion_state and champion_state.name_key
					or boss_extension and boss_extension._display_name
				local is_twin = breed.name == "solo_warrior_blight_herald"
					or breed.name == "solo_warrior_pestilent_reaver"
				local personal_name = name_key and name_key ~= breed.boss_display_name
					and (is_twin and Director._twin_personal_name(name_key)
						or Director._rising_personal_name(name_key))
				local title = mod:localize(prime_name.localization_key)
				target.localized_display_name = " " .. (is_twin and personal_name
					and personal_name .. ", " .. title or title .. (personal_name and " — " .. personal_name or ""))
				target._solo_warrior_original_name_key = name_key
			elseif target then
				target.localized_display_name = " " .. mod:localize(prime_name.localization_key)
			end
		end
		return result
	end)
	if type(HudElementBossHealth.update) == "function" then
		mod:hook(HudElementBossHealth, "update", function(func, self, ...)
			local result = func(self, ...)
			for unit, target in pairs(self._active_targets_by_unit or {}) do
				local state = mod._rising_champions and mod._rising_champions[unit]
				local blessed = state and state.phase == "empowered"
					or mod._blessed_champion_units and mod._blessed_champion_units[unit]
					or target.breed and target.breed.name == BLESSED_SPAWN
				if blessed and not target._solo_warrior_blessed_name then
					local key = state.name_key or target._solo_warrior_original_name_key
					local personal_name = key and Director._rising_personal_name(key)
					target.localized_display_name = " " .. mod:localize("blessed_champion")
						.. (personal_name and " — " .. personal_name or "")
					target._solo_warrior_blessed_name = true
					self._force_update = true
				elseif target.breed and target.breed.name == BLESSED_SPAWN then
					local key = mod._blessed_spawn_name_keys and mod._blessed_spawn_name_keys[unit]
					if key and target._solo_warrior_original_name_key ~= key then
						local personal_name = Director._rising_personal_name(key)
						target.localized_display_name = " " .. mod:localize("blessed_champion")
							.. (personal_name and " — " .. personal_name or "")
						target._solo_warrior_original_name_key = key
						self._force_update = true
					end
				end
			end
			return result
		end)
	end
end)
mod:hook_require("scripts/extension_systems/boss/boss_extension", function(BossExtension)
	if BossExtension._solo_warrior_blessed_champion_name_hooked then return end
	BossExtension._solo_warrior_blessed_champion_name_hooked = true
	mod:hook(BossExtension, "display_name", function(func, self, ...)
		local breed = self._breed
		local custom_name = breed and prime_boss_display_names[breed.name]
		if not custom_name then return func(self, ...) end
		local unit = self._unit
		local state = mod._rising_champions and mod._rising_champions[unit]
		local title_key = custom_name.localization_key
		if state and state.phase == "empowered"
			or mod._blessed_champion_units and mod._blessed_champion_units[unit]
			or self._solo_warrior_blessed_champion then
			title_key = "blessed_champion"
		end
		local title = mod:localize(title_key)
		local name_key = state and state.name_key
			or mod._blessed_spawn_name_keys and mod._blessed_spawn_name_keys[unit]
			or self._display_name
		if name_key == breed.display_name or name_key == breed.boss_display_name then name_key = nil end
		local personal_name
		if name_key then
			personal_name = (breed.name == "solo_warrior_blight_herald"
				or breed.name == "solo_warrior_pestilent_reaver")
				and Director._twin_personal_name(name_key)
				or Director._rising_personal_name(name_key)
		end
		if breed.name == "solo_warrior_blight_herald"
			or breed.name == "solo_warrior_pestilent_reaver" then
			return personal_name and personal_name .. ", " .. title or title
		end
		if custom_name.override_title then
			return personal_name and title .. " — " .. personal_name or title
		end
		return title
	end)
end)
-- UnitDataExtension is the source used by world markers and other enemy-name
-- consumers. Give an empowered captain a per-unit breed view with the Blessed
-- display keys while keeping the Rising breed name and behavior intact.
mod:hook_require("scripts/extension_systems/unit_data/unit_data_extension", function(UnitDataExtension)
	if UnitDataExtension._solo_warrior_blessed_breed_hooked then return end
	UnitDataExtension._solo_warrior_blessed_breed_hooked = true
	mod:hook(UnitDataExtension, "breed", function(func, self, ...)
		local breed = func(self, ...)
		local unit = self._unit
		local blessed = unit and mod._blessed_champion_units and mod._blessed_champion_units[unit]
		if not blessed or not breed or breed.name ~= RISING_CAPTAIN then return breed end
		mod._blessed_breed_overrides = mod._blessed_breed_overrides or {}
		local override = mod._blessed_breed_overrides[unit]
		if not override then
			override = table.clone(breed)
			override.name = RISING_CAPTAIN
			override.display_name = "loc_breed_display_name_blessed_champion"
			override.boss_display_name = "loc_breed_display_name_blessed_champion"
			mod._blessed_breed_overrides[unit] = override
		end
		return override
	end)
end)
-- DifficultyManager indexes health by the exact breed name. A cloned breed
-- therefore needs its own health row or spawning it (including via Creature
-- Spawner) fails before the unit is created. Give the custom breed twice the
-- stock Houndmaster health at every challenge level; do not also pass a spawn
-- health modifier, which would apply the multiplier a second time.
local houndmaster_health = MinionDifficultySettings.health
	and MinionDifficultySettings.health.chaos_ogryn_houndmaster
if type(houndmaster_health) == "table" then
	local mega_ogryn_health = {}
	for challenge, health in ipairs(houndmaster_health) do
		mega_ogryn_health[challenge] = health * 2
	end
	MinionDifficultySettings.health[MEGA_OGRYN_BREED] = mega_ogryn_health
else
	debug_warning("Could not register Pack Master Prime health scaling: Houndmaster difficulty health is unavailable")
end
local plague_ogryn_health = MinionDifficultySettings.health
	and MinionDifficultySettings.health.chaos_plague_ogryn
if type(plague_ogryn_health) == "table" then
	local prime_health = {}
	for challenge, health in ipairs(plague_ogryn_health) do
		prime_health[challenge] = health * 2
	end
	MinionDifficultySettings.health[PLAGUE_OGRYN_PRIME_BREED] = prime_health
else
	debug_warning("Could not register Plague Ogryn Prime health scaling: stock Plague Ogryn difficulty health is unavailable")
end
local beast_of_nurgle_health = MinionDifficultySettings.health
	and MinionDifficultySettings.health.chaos_beast_of_nurgle
if type(beast_of_nurgle_health) == "table" then
	local prime_health = {}
	for challenge, health in ipairs(beast_of_nurgle_health) do
		prime_health[challenge] = health * 2
	end
	MinionDifficultySettings.health[BEAST_OF_NURGLE_PRIME_BREED] = prime_health
else
	debug_warning("Could not register Beast of Nurgle Prime health scaling: stock Beast of Nurgle difficulty health is unavailable")
end
do
	local source = MinionDifficultySettings.health and MinionDifficultySettings.health.renegade_wizard
	if type(source) == "table" then
		local health = {}
		for challenge, _ in ipairs(source) do
			health[challenge] = 50000
		end
		MinionDifficultySettings.health[Director._prophet_of_decay_breed] = health
	else
		debug_warning("Could not register Prophet of Decay health scaling: stock wizard health is unavailable")
	end
	local hit_mass = MinionDifficultySettings.hit_mass and MinionDifficultySettings.hit_mass.renegade_wizard
	if hit_mass then MinionDifficultySettings.hit_mass[Director._prophet_of_decay_breed] = hit_mass end
	local dialogue = DialogueBreedSettings.renegade_wizard
	if dialogue then DialogueBreedSettings[Director._prophet_of_decay_breed] = table.clone(dialogue) end
end
for _, definition in ipairs(rising_breeds) do
	local source = MinionDifficultySettings.health and MinionDifficultySettings.health[definition.parent]
	if type(source) == "table" then
		local health = {}
		for challenge, value in ipairs(source) do
			health[challenge] = value
		end
		MinionDifficultySettings.health[definition.name] = health
	else
		debug_warning("Could not register Rising Champion health for " .. definition.name)
	end
	local hit_mass = MinionDifficultySettings.hit_mass and MinionDifficultySettings.hit_mass[definition.parent]
	if hit_mass then MinionDifficultySettings.hit_mass[definition.name] = hit_mass end
	local dialogue = DialogueBreedSettings[definition.parent]
	if dialogue then DialogueBreedSettings[definition.name] = table.clone(dialogue) end
end
if MinionDifficultySettings.hit_mass and MinionDifficultySettings.hit_mass.chaos_ogryn_houndmaster then
	MinionDifficultySettings.hit_mass[MEGA_OGRYN_BREED] = MinionDifficultySettings.hit_mass.chaos_ogryn_houndmaster
end
if MinionDifficultySettings.hit_mass and MinionDifficultySettings.hit_mass.chaos_plague_ogryn then
	MinionDifficultySettings.hit_mass[PLAGUE_OGRYN_PRIME_BREED] = MinionDifficultySettings.hit_mass.chaos_plague_ogryn
end
if MinionDifficultySettings.hit_mass and MinionDifficultySettings.hit_mass.chaos_beast_of_nurgle then
	MinionDifficultySettings.hit_mass[BEAST_OF_NURGLE_PRIME_BREED] = MinionDifficultySettings.hit_mass.chaos_beast_of_nurgle
end
-- The minion unit template also indexes dialogue settings by exact breed name.
-- Reuse the Houndmaster voice configuration for this cloned breed.
local houndmaster_dialogue_settings = DialogueBreedSettings.chaos_ogryn_houndmaster
if type(houndmaster_dialogue_settings) == "table" then
	DialogueBreedSettings[MEGA_OGRYN_BREED] = table.clone(houndmaster_dialogue_settings)
else
	debug_warning("Could not register Pack Master Prime dialogue settings: Houndmaster settings are unavailable")
end
local plague_ogryn_dialogue_settings = DialogueBreedSettings.chaos_plague_ogryn
if type(plague_ogryn_dialogue_settings) == "table" then
	DialogueBreedSettings[PLAGUE_OGRYN_PRIME_BREED] = table.clone(plague_ogryn_dialogue_settings)
else
	debug_warning("Could not register Plague Ogryn Prime dialogue settings: Plague Ogryn settings are unavailable")
end
local beast_of_nurgle_dialogue_settings = DialogueBreedSettings.chaos_beast_of_nurgle
if type(beast_of_nurgle_dialogue_settings) == "table" then
	DialogueBreedSettings[BEAST_OF_NURGLE_PRIME_BREED] = table.clone(beast_of_nurgle_dialogue_settings)
else
	debug_warning("Could not register Beast of Nurgle Prime dialogue settings: Beast of Nurgle settings are unavailable")
end
-- Network lookups are built before mods add custom breeds. Extend both the
-- forward (name -> id) and reverse (id -> name) arrays before the minion
-- template serializes or reads this breed on a client.
local function register_network_lookup_key(lookup, key)
	if type(lookup) ~= "table" then return false end
	local existing_index = rawget(lookup, key)
	if existing_index then return rawget(lookup, existing_index) == key end
	local index = #lookup + 1
	rawset(lookup, index, key)
	rawset(lookup, key, index)
	return true
end
if not register_network_lookup_key(NetworkLookup.breed_names, MEGA_OGRYN_BREED) then
	debug_warning("Could not register Pack Master Prime in the network breed lookup")
end
if not register_network_lookup_key(NetworkLookup.dialogue_breed_names, MEGA_OGRYN_BREED) then
	debug_warning("Could not register Pack Master Prime in the network dialogue lookup")
end
if not register_network_lookup_key(NetworkLookup.breed_names, PLAGUE_OGRYN_PRIME_BREED) then
	debug_warning("Could not register Plague Ogryn Prime in the network breed lookup")
end
if not register_network_lookup_key(NetworkLookup.dialogue_breed_names, PLAGUE_OGRYN_PRIME_BREED) then
	debug_warning("Could not register Plague Ogryn Prime in the network dialogue lookup")
end
if not register_network_lookup_key(NetworkLookup.breed_names, BEAST_OF_NURGLE_PRIME_BREED) then
	debug_warning("Could not register Beast of Nurgle Prime in the network breed lookup")
end
if not register_network_lookup_key(NetworkLookup.dialogue_breed_names, BEAST_OF_NURGLE_PRIME_BREED) then
	debug_warning("Could not register Beast of Nurgle Prime in the network dialogue lookup")
end
if not register_network_lookup_key(NetworkLookup.breed_names, Director._prophet_of_decay_breed) then
	debug_warning("Could not register Prophet of Decay in the network breed lookup")
end
if DialogueBreedSettings[Director._prophet_of_decay_breed]
	and not register_network_lookup_key(NetworkLookup.dialogue_breed_names, Director._prophet_of_decay_breed) then
	debug_warning("Could not register Prophet of Decay in the network dialogue lookup")
end
for _, definition in ipairs(rising_breeds) do
	if not register_network_lookup_key(NetworkLookup.breed_names, definition.name) then
		debug_warning("Could not register Rising Champion breed " .. definition.name)
	end
	if DialogueBreedSettings[definition.name]
		and not register_network_lookup_key(NetworkLookup.dialogue_breed_names, definition.name) then
		debug_warning("Could not register Rising Champion dialogue breed " .. definition.name)
	end
end
local Explosion = require("scripts/utilities/attack/explosion")
local ExplosionTemplates = require("scripts/settings/damage/explosion_templates")
Director._damage_profile_templates = require("scripts/settings/damage/damage_profile_templates")
Director._minion_death = require("scripts/utilities/minion_death")
Director._effect_templates = require("scripts/settings/fx/effect_templates")
local AttackSettings = require("scripts/settings/damage/attack_settings")
local BreedUtils = require("scripts/utilities/breed")
local LiquidArea = require("scripts/extension_systems/liquid_area/utilities/liquid_area")
local LiquidAreaTemplates = require("scripts/settings/liquid_area/liquid_area_templates")
Director._material_query = require("scripts/utilities/material_query")
Director._minion_visual_loadout = require("scripts/utilities/minion_visual_loadout")
local NavQueries = require("scripts/utilities/nav_queries")
local PickupSystem = require("scripts/extension_systems/pickups/pickup_system")
local Pickups = require("scripts/settings/pickup/pickups")
local Stagger = require("scripts/utilities/attack/stagger")
local PlayerCharacterStateKnockedDown = require("scripts/extension_systems/character_state_machine/character_states/player_character_state_knocked_down")
local PlayerCharacterStateConsumed = require("scripts/extension_systems/character_state_machine/character_states/player_character_state_consumed")
local PlayerCharacterStateLedgeHanging = require("scripts/extension_systems/character_state_machine/character_states/player_character_state_ledge_hanging")
local PlayerCharacterStateNetted = require("scripts/extension_systems/character_state_machine/character_states/player_character_state_netted")
local PlayerCharacterStatePounced = require("scripts/extension_systems/character_state_machine/character_states/player_character_state_pounced")
local UnitCoherencyExtension = require("scripts/extension_systems/coherency/unit_coherency_extension")
local PlayerUnitVisualLoadout = require("scripts/extension_systems/visual_loadout/utilities/player_unit_visual_loadout")
local ShoutAbility = require("scripts/extension_systems/ability/utilities/shout_ability")
local TalentSettings = require("scripts/settings/talent/talent_settings")
local UIManager = require("scripts/managers/ui/ui_manager")
local ok_expedition_templates, ExpeditionEventTemplates = pcall(require, "scripts/utilities/expeditions/expedition_event_templates")
if not ok_expedition_templates then ExpeditionEventTemplates = nil end

local SELF_RESCUE_ICON = "content/ui/materials/icons/pocketables/hud/syringe_broker"
local SOLO_WARRIOR_HORDE_REPEAT_DELAY = 25
local SOLO_WARRIOR_HORDE_POST_EVENT_COOLDOWN = 20
local SOLO_WARRIOR_HORDE_WAVES_PER_EVENT = 1
-- Reuse a known-valid Darktide material; unverified icon paths crash the notification renderer.
local COHERENCY_ICON = "content/ui/materials/icons/pocketables/hud/syringe_broker"
local function set_solo_horde_spawn_distance(active, distances)
	local template = HordeTemplates and HordeTemplates.far_vector_horde
	if not template or not template.main_path_distance_from_targets then return end
	if active then
		if not mod._native_horde_distance_backup then
			local distances = template.main_path_distance_from_targets
			mod._native_horde_distance_backup = { distances[1], distances[2] }
		end
		-- Stock far-vector Hordes search 60-80 m from the tracked player and fail
		-- when that distant route segment has no hidden navmesh point. Keep the
		-- native Horde/composition but make its off-screen spawn search local.
		template.main_path_distance_from_targets = distances or { 16, 28 }
	elseif mod._native_horde_distance_backup then
		template.main_path_distance_from_targets = mod._native_horde_distance_backup
		mod._native_horde_distance_backup = nil
	end
end
local wave_breeds = {
	ogryns = { "chaos_ogryn_gunner", "chaos_ogryn_bulwark", "chaos_ogryn_executor" },
	mutants = { "cultist_berzerker", "cultist_mutant", "cultist_mutant_mutator" },
	plague = { "cultist_grenadier", "cultist_flamer" },
	fire = { "renegade_flamer_mutator", "renegade_grenadier", "chaos_poxwalker_bomber" },
	ragers = { "renegade_berzerker", "cultist_berzerker" },
	gunners = { "renegade_gunner", "cultist_gunner" },
	radio = { "renegade_radio_operator" },
	shields = { "cultist_vanguard", "renegade_vanguard", "chaos_ogryn_bulwark" },
	hounds = { "chaos_hound", "chaos_armored_hound" },
	rotten = { "chaos_ogryn_executor", "renegade_berzerker", "renegade_executor", "cultist_flamer" },
	demonhosts = { "chaos_daemonhost_torment" },
	monsters = { "chaos_plague_ogryn", "chaos_beast_of_nurgle", "chaos_spawn" },
	mega_ogryn = { MEGA_OGRYN_BREED },
	plague_ogryn_prime = { PLAGUE_OGRYN_PRIME_BREED },
	beast_of_nurgle_prime = { BEAST_OF_NURGLE_PRIME_BREED },
	prophet_of_decay = { Director._prophet_of_decay_breed },
}
local prime_boss_wave_profiles = {}
for _, prime_boss in pairs(prime_boss_display_names) do
	prime_boss_wave_profiles[prime_boss.wave_profile] = true
end
local function is_prime_boss_wave(profile)
	return prime_boss_wave_profiles[profile] == true
end
local mega_ogryn_summon_breeds = { "chaos_ogryn_gunner", "chaos_ogryn_bulwark", "chaos_ogryn_executor" }
local rotten_armor_breeds = {
	chaos_ogryn_executor = true,
	renegade_berzerker = true,
	renegade_executor = true,
}
local spawned_groups = {
	chaos = {
		elite = { "chaos_ogryn_bulwark", "chaos_ogryn_executor", "chaos_ogryn_gunner" },
		armored = { "chaos_ogryn_bulwark", "chaos_ogryn_executor" },
		shooter = { "chaos_ogryn_gunner" },
		specialist = { "chaos_hound", "chaos_armored_hound", "chaos_armored_infected", "chaos_poxwalker_bomber" },
		trapper = {},
		captain = {},
	},
	cultist = {
		elite = { "cultist_berzerker", "cultist_gunner", "cultist_shocktrooper", "cultist_vanguard" },
		armored = { "cultist_berzerker", "cultist_vanguard" },
		shooter = { "cultist_gunner", "cultist_shocktrooper" },
		specialist = { "cultist_flamer", "cultist_grenadier", "cultist_mutant" },
		trapper = { "cultist_netgunner" },
		captain = { "cultist_captain" },
	},
	renegade = {
		elite = { "renegade_berzerker", "renegade_executor", "renegade_gunner", "renegade_plasma_gunner", "renegade_radio_operator", "renegade_shocktrooper", "renegade_vanguard" },
		armored = { "renegade_berzerker", "renegade_executor", "renegade_vanguard" },
		shooter = { "renegade_gunner", "renegade_plasma_gunner", "renegade_rifleman", "renegade_shocktrooper" },
		specialist = { "renegade_flamer", "renegade_grenadier", "renegade_sniper", "solo_warrior_scab_grenadier" },
		trapper = { "renegade_netgunner" },
		captain = { "renegade_captain" },
	},
}

local function difficulty_tier()
	return math.max(0, math.min(3, math.floor(tonumber(mod._active_difficulty_tier or mod:get("difficulty_tier")) or 1)))
end

local function active_human_player_count()
	local player_manager = Managers.player
	local players = player_manager and player_manager.human_players and player_manager:human_players()
	local count = 0
	for _, player in pairs(players or {}) do
		if player then count = count + 1 end
	end
	return math.max(1, count)
end

local function current_mission_name()
	local mechanism = Managers.mechanism and Managers.mechanism._mechanism
	local data = mechanism and mechanism._mechanism_data
	return data and data.mission_name
end

local non_mission_game_modes = {
	hub = true,
	prologue_hub = true,
	shooting_range = true,
	training_grounds = true,
	character_select = true,
	character_selection = true,
	main_menu = true,
}

function Director.is_mission_active()
	local ui = Managers.ui
	if ui and (ui:view_active("main_menu_view") or ui:view_active("character_selection_view")
		or ui:view_active("character_select_view")) then
		return false
	end
	local game_mode = Managers.state and Managers.state.game_mode
	local game_mode_name = game_mode and game_mode.game_mode_name and game_mode:game_mode_name()
	if game_mode_name then return not non_mission_game_modes[game_mode_name] end
	local mission_name = current_mission_name()
	return mission_name ~= nil and MissionTemplates[mission_name] ~= nil
end

local function is_sniper_gauntlet_mission()
	return current_mission_name() == "hm_complex"
		and mod._active_special_condition_id == "ventilation_purge_with_snipers_01"
end

-- On Magistrati Oubliette, replace the prop-driven gas mutator with its stock
-- route-based counterpart. Spillway uses only the Maelstrom II component
-- (Monstrous Specialists), without the separate Waves of Specialists mutator.
mod:hook_require("scripts/managers/mutator/mutator_manager", function(MutatorManager)
	if MutatorManager._solo_warrior_circumstance_compat_hooked then return end
	MutatorManager._solo_warrior_circumstance_compat_hooked = true
	local CircumstanceTemplates = require("scripts/settings/circumstance/circumstance_templates")
	mod:hook(MutatorManager, "_load_mutators", function(func, self, circumstance_name)
		local power_matrix_skin = mod._solo_warrior_run_active == true
			and mod._solo_warrior_mission_id == "lm_cooling"
			and mod._active_special_condition_id == "mutator_havoc_tougher_skin"
		if power_matrix_skin then
			-- The campaign UI selects the Havoc circumstance, but Solo Play can
			-- enter MutatorManager before Director.active() can match mission data.
			-- Force the exact stock circumstance while this explicit run is loading.
			circumstance_name = "mutator_havoc_tougher_skin"
		elseif not Director.active() then
			return func(self, circumstance_name)
		end
		local mission = current_mission_name()
		local condition = mod._active_special_condition_id
		local source = circumstance_name and CircumstanceTemplates[circumstance_name]
		if power_matrix_skin then
			local result = func(self, circumstance_name)
			mod:info("Power Matrix campaign condition: loaded " .. tostring(circumstance_name)
				.. " with mutator_tough_skin_enemies")
			return result
		end
		if mission ~= "km_enforcer" or condition ~= "toxic_gas_cultist_grenadier"
			or circumstance_name ~= condition or not source or type(source.mutators) ~= "table" then
			if mission ~= "spillway" or condition ~= "flash_mission_01"
				or circumstance_name ~= condition or not source or type(source.mutators) ~= "table" then
				return func(self, circumstance_name)
			end
		end
		local old_mutators = source.mutators
		local mutators = {}
		local has_encroaching_garden = false
		for _, name in ipairs(old_mutators) do
			if mission == "km_enforcer" then
				mutators[#mutators + 1] = name == "mutator_toxic_gas_volumes" and "mutator_toxic_gas" or name
			elseif name ~= "mutator_waves_of_specials" then
				mutators[#mutators + 1] = name
				if name == "mutator_encroaching_garden" then has_encroaching_garden = true end
			end
		end
		if mission == "spillway" and not has_encroaching_garden then
			mutators[#mutators + 1] = "mutator_encroaching_garden"
		end
		source.mutators = mutators
		local ok, result = pcall(func, self, circumstance_name)
		source.mutators = old_mutators
		if not ok then error(result) end
		if mission == "km_enforcer" then
			mod:info("Magistrati Pox Gas: using the stock route-based damaging gas mutator")
		else
			mod:info("Spillway Maelstrom II + The Encroaching Garden: enabled both stock mutators without Waves of Specialists")
		end
		return result
	end)
end)

local function is_solo_warrior_prologue()
	return mod._solo_warrior_run_active == true
		and mod._solo_warrior_mission_id == "prologue"
		and current_mission_name() == "prologue"
end

-- The shared visual-loadout hook owns the engine method. Register the prologue
-- guard as a wrapper so custom enemy visuals do not rehook spawn_base_unit.
mod._solo_warrior_spawn_base_unit_wrapper = function(func, item_data, attach_settings, parent_unit, ...)
	if not is_solo_warrior_prologue() then
		return func(item_data, attach_settings, parent_unit, ...)
	end
	local results = { pcall(func, item_data, attach_settings, parent_unit, ...) }
	if results[1] then return unpack(results, 2) end
	local error_text = tostring(results[2])
	if not string.find(error_text, "Unit not found", 1, true) then error(results[2], 0) end
	if not mod._prologue_missing_visual_warning then
		mod._prologue_missing_visual_warning = true
		debug_warning("Skipped a missing cutscene visual unit in the Solo Warrior prologue: "
			.. tostring(item_data and item_data.name or "unknown item") .. " (" .. error_text .. ")")
	end
	return nil, nil
end

	-- Onboarding's GameModePrologue only ends for _completed; GameModeManager's
-- fail_game_mode sets _failed but the stock prologue evaluator ignores it.
-- Convert death into its normal lost outcome. Do not use event_show_ui_popup:
-- that API re-localizes its text fields and is not the mission failure screen.
mod:hook_require("scripts/managers/game_mode/game_modes/game_mode_prologue", function(GameModePrologue)
	if GameModePrologue._solo_warrior_failure_hooked then return end
	GameModePrologue._solo_warrior_failure_hooked = true
	mod:hook(GameModePrologue, "evaluate_end_conditions", function(func, self, ...)
		-- The prologue skips GameModeManager:_set_end_conditions_met entirely.
		-- This evaluator is the authoritative success state, including a skipped
		-- outro cinematic; _failed alone must never count as a campaign win.
		if self._completed == true and self._failed ~= true and mod._solo_warrior_run_active == true
				and mod._solo_warrior_mission_id == "prologue"
				and mod._solo_warrior_campaign_active == true
				and mod._solo_warrior_debug_campaign_run ~= true and not debug_mode_enabled()
				and campaign_progress_allowed()
				and mod._solo_warrior_campaign_node_id == "prologue" then
			Campaign.record_completion("prologue")
		end
		if is_solo_warrior_prologue() and self._failed then
			if not mod._solo_warrior_prologue_failure_cinematic_started then
				mod._solo_warrior_prologue_failure_cinematic_started = true
				local extension_manager = Managers.state.extension
				local cinematic_system = extension_manager and extension_manager:system("cinematic_scene_system")
				local ok = cinematic_system and pcall(cinematic_system.play_cutscene, cinematic_system, "outro_fail")
				if not ok then
					debug_warning("Could not start the stock prologue failure outro; ending with the native lost outcome")
				end
				return false
			end
			local cinematic_manager = Managers.state.cinematic
			local extension_manager = Managers.state.extension
			local cinematic_system = extension_manager and extension_manager:system("cinematic_scene_system")
			local active_cinematic = cinematic_system and cinematic_system.current_cinematic_name
				and cinematic_system:current_cinematic_name()
			if active_cinematic == "outro_fail"
				or cinematic_manager and cinematic_manager.cinematic_active and cinematic_manager:cinematic_active() then
				return false
			end
			return true, "lost"
		end
		return func(self, ...)
	end)
end)

-- The prologue's training modifier can already be cached by GameModeManager
-- before the mission template is edited. Clear its resulting health flag only
-- for this explicit Solo Warrior launch, after stock spawn setup has run.
mod:hook_require("scripts/managers/game_mode/game_mode_manager", function(GameModeManager)
	if GameModeManager._solo_warrior_prologue_health_hooked then return end
	GameModeManager._solo_warrior_prologue_health_hooked = true
	mod:hook(GameModeManager, "on_player_unit_spawn", function(func, self, player, player_unit, is_respawn)
		local result = func(self, player, player_unit, is_respawn)
		if is_solo_warrior_prologue() then
			local unit = player_unit or player and player.player_unit
			local health_extension = unit and ScriptUnit.has_extension(unit, "health_system")
			if health_extension and health_extension.set_unkillable then
				health_extension:set_unkillable(false)
				if not mod._prologue_unkillable_cleared then
					mod._prologue_unkillable_cleared = true
					mod:info("Cleared cached prologue unkillable state for Solo Warrior")
				end
			end
		end
		return result
	end)
end)

mod:hook_require("scripts/extension_systems/character_state_machine/character_states/player_character_state_dead", function(PlayerCharacterStateDead)
	if PlayerCharacterStateDead._solo_warrior_failure_hooked then return end
	PlayerCharacterStateDead._solo_warrior_failure_hooked = true
	mod:hook(PlayerCharacterStateDead, "on_enter", function(func, self, unit, dt, t, previous_state, params)
		local result = func(self, unit, dt, t, previous_state, params)
		if is_solo_warrior_prologue() and self._is_server and not mod._solo_warrior_prologue_failure_signaled then
			mod._solo_warrior_prologue_failure_signaled = true
			local game_mode = Managers.state.game_mode
			if game_mode and game_mode.game_mode_name and game_mode:game_mode_name() == "prologue"
					and game_mode.fail_game_mode then
				mod:info("Solo Warrior prologue player died; signaling a lost mission outcome")
				game_mode:fail_game_mode("solo_warrior_player_dead")
			end
		end
		return result
	end)
end)

local prologue_enemy_replacements = {
	chaos_poxwalker = { chance = 0.55, rare_crusher_chance = 0.03, breeds = {
		"renegade_melee", "cultist_melee", "chaos_armored_infected", "chaos_armored_infected",
		"renegade_berzerker", "cultist_berzerker", "renegade_executor", "renegade_shocktrooper",
		"chaos_poxwalker_bomber",
	} },
	chaos_newly_infected = { chance = 0.50, rare_crusher_chance = 0.03, breeds = {
		"renegade_melee", "cultist_melee", "chaos_armored_infected", "chaos_armored_infected",
		"renegade_berzerker", "cultist_berzerker", "renegade_executor", "renegade_shocktrooper",
		"chaos_poxwalker_bomber",
	} },
	cultist_melee = { chance = 0.55, rare_crusher_chance = 0.03, breeds = {
		"renegade_melee", "chaos_poxwalker", "chaos_armored_infected", "chaos_armored_infected",
		"cultist_berzerker", "renegade_berzerker", "renegade_executor", "renegade_shocktrooper",
		"chaos_poxwalker_bomber",
	} },
	renegade_rifleman = { chance = 0.50, breeds = {
		"renegade_gunner", "cultist_gunner", "renegade_plasma_gunner", "renegade_shocktrooper",
		"renegade_melee", "cultist_melee", "chaos_armored_infected", "chaos_armored_infected",
		"chaos_poxwalker_bomber",
	} },
}

local function prologue_replacement_breed(breed_name)
	if not is_solo_warrior_prologue() then return breed_name end
	local replacement_set = prologue_enemy_replacements[breed_name]
	if not replacement_set then return breed_name end
	if replacement_set.rare_crusher_chance and Breeds.chaos_ogryn_executor
		and math.random() <= replacement_set.rare_crusher_chance then
		return "chaos_ogryn_executor"
	end
	if math.random() > replacement_set.chance then return breed_name end
	local valid = {}
	for _, candidate in ipairs(replacement_set.breeds) do
		if Breeds[candidate] then valid[#valid + 1] = candidate end
	end
	if #valid == 0 then return breed_name end
	local replacement = valid[math.random(#valid)]
	mod._prologue_replacement_counts = mod._prologue_replacement_counts or {}
	if not mod._prologue_replacement_counts[breed_name] then
		mod._prologue_replacement_counts[breed_name] = true
		mod:info("Solo Warrior prologue enemy replacement: " .. breed_name .. " -> " .. replacement)
	end
	return replacement
end

local function is_excluded_mission(name)
	name = string.lower(tostring(name or ""))
	return Plan.excluded_missions[name] == true
end

local function is_orthus_offensive(name)
	return string.lower(tostring(name or current_mission_name() or "")) == "km_enforcer_twins"
end

local function set_rolling_steel_timer_disabled(disabled)
	local objectives = MissionObjectiveTemplates and MissionObjectiveTemplates.op_train
		and MissionObjectiveTemplates.op_train.objectives
	local objective = objectives and objectives.objective_flash_train_reach_locomotive

	if disabled then
		-- An already-untimed definition is valid too (for example, if another
		-- launch path has already applied the Solo Warrior conversion).
		if not objective then return false end
		mod._rolling_steel_timer_disabled = true
		mod._rolling_steel_objective_disabled_logged = nil
		mod._rolling_steel_objective_hook_warned = nil
	else
		mod._rolling_steel_timer_disabled = nil
		mod._rolling_steel_objective_disabled_logged = nil
	end

	return true
end

local TRAIN_DEADLINE_OBJECTIVE = "objective_flash_train_reach_locomotive"

local function remove_loaded_train_deadline(definitions, mission)
	if mission and mission.objectives == "op_train" and mod._solo_warrior_mission_id == "op_train" then
		-- Determine from the mission actually being loaded as well as the menu
		-- launch flag. Some Solo Play launch paths do not preserve that flag.
		mod._rolling_steel_timer_disabled = true
	end
	if not mod._rolling_steel_timer_disabled then return end
	local objective = definitions and definitions[TRAIN_DEADLINE_OBJECTIVE]
	if not objective then
		if not mod._rolling_steel_objective_hook_warned then
			mod._rolling_steel_objective_hook_warned = true
			debug_warning("Rolling Steel objective definition was not available when MissionObjectiveSystem loaded it")
		end
		return
	end
	-- table.merge can leave this live entry shared with the global template.
	-- Detach before editing so later Solo Play launches still see stock data.
	local source_objective = MissionObjectiveTemplates and MissionObjectiveTemplates.op_train
		and MissionObjectiveTemplates.op_train.objectives
		and MissionObjectiveTemplates.op_train.objectives[TRAIN_DEADLINE_OBJECTIVE]
	if objective == source_objective then
		local detached = {}
		for key, value in pairs(objective) do detached[key] = value end
		definitions[TRAIN_DEADLINE_OBJECTIVE] = detached
		objective = detached
	end
	-- Patch only MissionObjectiveSystem's active definition, never the shared
	-- MissionObjectiveTemplates table.
	objective.mission_objective_type = "goal"
	objective.duration = nil
	objective.duration_by_difficulty = nil
	objective.progress_bar = false
	objective.progress_timer = false
	objective.hide_widget = true
	objective.hidden = true
	if not mod._rolling_steel_objective_disabled_logged then
		mod._rolling_steel_objective_disabled_logged = true
		mod:info("Rolling Steel live deadline objective converted to a hidden untimed goal")
		mod:echo(mod:localize("rolling_steel_deadline_disabled"))
	end
end

mod:hook_require("scripts/extension_systems/mission_objective/mission_objective_system", function(system)
	if system._solo_warrior_train_deadline_hooked then return end
	system._solo_warrior_train_deadline_hooked = true
	mod:hook(system, "_load_definitions", function(func, self, mission, ...)
		local result = func(self, mission, ...)
		remove_loaded_train_deadline(self._objective_definitions, mission)
		return result
	end)
	mod:hook(system, "start_mission_objective", function(func, self, objective_name, ...)
		if objective_name == TRAIN_DEADLINE_OBJECTIVE and mod._rolling_steel_timer_disabled then
			remove_loaded_train_deadline(self._objective_definitions)
		end
		return func(self, objective_name, ...)
	end)
	mod:hook(system, "_setup_mission_objective", function(func, self, objective_name, ...)
		if objective_name == TRAIN_DEADLINE_OBJECTIVE and mod._rolling_steel_timer_disabled then
			remove_loaded_train_deadline(self._objective_definitions)
		end
		return func(self, objective_name, ...)
	end)
end)

local TRAIN_AUTHORED_EVENT_GAP = 60

local function clone_table(value, seen)
	if type(value) ~= "table" then return value end
	seen = seen or {}
	if seen[value] then return seen[value] end
	local copy = {}
	seen[value] = copy
	for key, item in pairs(value) do
		copy[clone_table(key, seen)] = clone_table(item, seen)
	end
	return copy
end

local function is_train_terror_template(mission)
	if not mission then return false end
	if mission.objectives == "op_train" then return true end
	for _, template_name in ipairs(mission.terror_event_templates or {}) do
		if string.find(tostring(template_name), "terror_events_op_train", 1, true) then return true end
	end
	return false
end

local function stagger_train_terror_events(events)
	-- These are Rolling Steel's own scripted batches and looping ship trickles;
	-- they bypass the ordinary AutoEvent/Terror trickle pacing hooks below.
	for _, event_name in ipairs({ "event_trickle", "trickle_ship_1_test", "trickle_ship_2_test", "trickle_end" }) do
		local source_nodes = events and events[event_name]
		if source_nodes then
			local nodes = clone_table(source_nodes)
			local spawn_indices = {}
			for index, node in ipairs(nodes) do
				local node_type = node[1]
				if node_type == "spawn_by_points" or node_type == "spawn_by_breed_name" or node_type == "try_inject_special_minion" then
					spawn_indices[#spawn_indices + 1] = index
				elseif node_type == "start_terror_trickle" then
					node.delay = math.max(tonumber(node.delay) or 0, TRAIN_AUTHORED_EVENT_GAP)
				end
			end
			for index = #spawn_indices, 2, -1 do
				table.insert(nodes, spawn_indices[index], { "delay", duration = TRAIN_AUTHORED_EVENT_GAP })
			end
			-- Ship 2 repeats itself after its kill-count gates and has only one
			-- spawn node, so add a fixed pause to the recursion as well.
			if event_name == "trickle_ship_2_test" then
				for index = #nodes, 1, -1 do
					local node = nodes[index]
					if node[1] == "start_terror_event" and node.start_event_name == event_name then
						table.insert(nodes, index, { "delay", duration = TRAIN_AUTHORED_EVENT_GAP })
						break
					end
				end
			end
			events[event_name] = nodes
		end
	end
end

mod:hook(TerrorEventManager, "_load_mission_event_templates", function(func, self, mission, ...)
	local events, random_events = func(self, mission, ...)
	if mod._rolling_steel_timer_disabled and is_train_terror_template(mission) then
		stagger_train_terror_events(events)
	end
	return events, random_events
end)

local function is_supported_operation(mission, mission_name)
	return mission ~= nil and (mission_name == "prologue"
		or mission.mission_type == "operations"
		or (mission.mechanism_name == "adventure"
			and mission.game_mode_name == "coop_complete_objective"
			and mission.mission_type ~= "operations"))
end

function Director.active()
	if not mod:is_enabled() or mod._solo_warrior_run_active ~= true then return false end
	local name = current_mission_name()
	local mission_template = name and MissionTemplates[name]
	return mod._solo_warrior_mission_id == name
		and is_supported_operation(mission_template, name)
		and not is_excluded_mission(name)
end

-- Chaos Wastes Outside uses the stock Expedition director. This narrow gate is
-- only for explicitly requested Solo Warrior encounter packets and their
-- native Horde bookkeeping; it must never enable the other Solo Warrior hooks.
function Director.wave_runtime_active()
	local mechanism = Managers.mechanism
	return mod:is_enabled() and mod._chaos_wastes_outside_active == true
		and mod._solo_warrior_run_active == true
		and mod._solo_warrior_mission_id == "exp_wastes"
		and current_mission_name() == "exp_wastes"
		and mechanism and mechanism.mechanism_name and mechanism:mechanism_name() == "expedition"
end

-- Player-facing Solo Warrior rules also apply to the explicitly launched CWO
-- Expedition. Keep this gate separate from Director.active(), which owns the
-- ordinary Solo Warrior pacing and spawn changes.
function Director.player_mechanics_active()
	return Director.active() or Director.wave_runtime_active()
end

function Director.solo_warrior_waves_enabled()
	return difficulty_tier() > 0
end

Director._authored_champion_events = {
	km_station_kill_target = { mission = "km_station", objective = "objective_km_station_eliminate_target" },
	km_enforcer_kill_target = { mission = "km_enforcer", objective = "objective_km_enforcer_eliminate_target" },
	event_spillway_midevent_kill_target = { mission = "spillway", objective = "objective_spillway_midevent_eliminate_target" },
	locomotive_kill_target = { mission = "op_train", objective = "objective_flash_train_eliminate_target" },
}
Director._authored_champion_objectives = {}
for _, definition in pairs(Director._authored_champion_events) do
	Director._authored_champion_objectives[definition.objective] = definition.mission
end

function Director._authored_champion_event(event, node)
	local definition = event and Director._authored_champion_events[event.name]
	return definition and Director.active() and current_mission_name() == definition.mission
		and node.mission_objective_id == definition.objective and definition or nil
end

mod:hook_require("scripts/managers/terror_event/terror_event_nodes", function(Nodes)
	if Nodes._solo_warrior_authored_champion_hooked then return end
	Nodes._solo_warrior_authored_champion_hooked = true
	local by_points = Nodes.spawn_by_points
	local by_name = Nodes.spawn_by_breed_name
	if not by_points or not by_name then return end
	mod:hook(by_points, "init", function(func, node, event, t)
		local definition = Director._authored_champion_event(event, node)
		if not definition or event.name == "event_spillway_midevent_kill_target" then
			return func(node, event, t)
		end
		local replacement = table.clone(node)
		event.scratchpad._solo_warrior_selected_champion = event.scratchpad._solo_warrior_selected_champion
			or Director._choose_captain()
		replacement.breed_name = event.scratchpad._solo_warrior_selected_champion
		replacement.breed_amount = 1
		event.scratchpad._solo_warrior_authored_champion = true
		return by_name.init(replacement, event, t)
	end)
	mod:hook(by_points, "update", function(func, node, scratchpad, t, dt)
		if scratchpad._solo_warrior_authored_champion then
			return by_name.update(node, scratchpad, t, dt)
		end
		return func(node, scratchpad, t, dt)
	end)
	mod:hook(by_name, "init", function(func, node, event, t)
		local definition = Director._authored_champion_event(event, node)
		if not definition or event.name ~= "event_spillway_midevent_kill_target"
			and event.name ~= "locomotive_kill_target" then
			return func(node, event, t)
		end
		local replacement = table.clone(node)
		event.scratchpad._solo_warrior_selected_champion = event.scratchpad._solo_warrior_selected_champion
			or Director._choose_captain()
		replacement.breed_name = event.scratchpad._solo_warrior_selected_champion
		return func(replacement, event, t)
	end)
	local continue_when = Nodes.continue_when
	if continue_when then
		mod:hook(continue_when, "init", function(func, node, event, t)
			local mission = current_mission_name()
			local wait_for_champion = event and (
				mission == "spillway" and event.name == "event_spillway_midevent_kill_target"
				or mission == "op_train" and event.name == "locomotive_kill_target")
			if Director.active() and wait_for_champion and node.duration == 150
				and event.scratchpad._solo_warrior_selected_champion == RISING_CAPTAIN then
				event.scratchpad._solo_warrior_wait_blessed_champion = true
				return
			end
			return func(node, event, t)
		end)
		mod:hook(continue_when, "update", function(func, node, scratchpad, t, dt)
			if scratchpad._solo_warrior_wait_blessed_champion and Director.active() then
				return node.condition()
			end
			return func(node, scratchpad, t, dt)
		end)
	end
end)

mod:hook_require("scripts/managers/terror_event/utilities/terror_event_queries", function(Queries)
	if Queries._solo_warrior_authored_champion_query_hooked then return end
	Queries._solo_warrior_authored_champion_query_hooked = true
	mod:hook(Queries, "num_alive_minions", function(func, optional_tag, optional_side, optional_event)
		local count = func(optional_tag, optional_side, optional_event)
		if count > 0 or optional_tag and optional_tag ~= "minion" or not Director.active() then return count end
		local event = optional_event or Managers.state.terror_event:current_event()
		local definition = event and Director._authored_champion_events[event.name]
		local replacement = definition and mod._scripted_blessed_spawns
			and mod._scripted_blessed_spawns[definition.objective]
		return replacement and HEALTH_ALIVE[replacement] and 1 or count
	end)
end)

-- Match Havoc's ammo_pickup_modifier by scaling the stock pickup calculation.
-- Keep the pickup data immutable and gate it on the active Solo Warrior run so
-- normal Solo Play continues to use the unmodified stock amount.
local SOLO_WARRIOR_AMMO_PICKUP_MULTIPLIER = 0.5
for _, pickup_data in pairs(Pickups.by_name or {}) do
	if pickup_data.group == "ammo" and type(pickup_data.ammo_amount_func) == "function"
		and not pickup_data._solo_warrior_ammo_modifier_wrapped then
		local base_pickup_data = pickup_data
		local stock_ammo_amount_func = pickup_data.ammo_amount_func
		pickup_data.ammo_amount_func = function(max_ammunition_reserve, max_ammo_clip, current_pickup_data, ...)
			if not Director.player_mechanics_active() then
				return stock_ammo_amount_func(max_ammunition_reserve, max_ammo_clip, current_pickup_data, ...)
			end

			local scaled_pickup_data = table.clone(current_pickup_data or base_pickup_data)
			scaled_pickup_data.modifier = (scaled_pickup_data.modifier or 1) * SOLO_WARRIOR_AMMO_PICKUP_MULTIPLIER
			return stock_ammo_amount_func(max_ammunition_reserve, max_ammo_clip, scaled_pickup_data, ...)
		end
		pickup_data._solo_warrior_ammo_modifier_wrapped = true
	end
end

local WORK_OBJECTIVE_TYPES = { collect = true, decode = true, demolition = true, luggable = true, zone = true }
local SURVIVAL_OBJECTIVE_TYPES = { kill = true, timed = true }
local WORK_OBJECTIVE_TOKENS = {
	"carry", "luggable", "interrog", "decode", "scan", "auspex", "collect", "deliver",
	"repair", "socket", "power_cell", "fuel", "hack", "upload", "activate", "restore",
}
local SURVIVAL_OBJECTIVE_TOKENS = { "surviv", "holdout", "hold_position", "defend", "kill_all", "purge", "eliminate" }

local function current_objective_pressure_mode()
	local state_extension = Managers.state and Managers.state.extension
	if not state_extension or not state_extension.system then return nil end
	local ok, system = pcall(state_extension.system, state_extension, "mission_objective_system")
	if not ok or not system then return nil end
	local has_work_objective, has_survival_objective = false, false
	for objective in pairs(system._active_objectives or {}) do
		local objective_name = tostring(objective and objective._name or "")
		local lookup_name = string.lower(objective_name)
		local definition = system._objective_definitions and (system._objective_definitions[objective_name]
			or system._objective_definitions[lookup_name])
		local is_side_mission = (objective and objective._is_side_mission)
			or (definition and definition.objective_category == "side_mission")
		if not is_side_mission then
			local objective_type = string.lower(tostring(
				(definition and definition.mission_objective_type) or (objective and objective._objective_type) or ""))
			local identity = lookup_name .. " " .. objective_type .. " "
				.. string.lower(tostring(definition and (definition.header or "") or "")) .. " "
				.. string.lower(tostring(definition and (definition.description or "") or ""))
			-- A `goal` objective means the player is traversing the route. Text such
			-- as the mission name may contain "cargo" or "scan" during that travel;
			-- only classify interaction/objective types as work.
			local is_travel = objective_type == "goal" or objective_type == "reach"
			local is_work = not is_travel and WORK_OBJECTIVE_TYPES[objective_type] == true
			if not is_travel then
				for _, token in ipairs(WORK_OBJECTIVE_TOKENS) do
					if string.find(identity, token, 1, true) then is_work = true; break end
				end
			end
			if is_work then
				has_work_objective = true
			else
				local is_survival = SURVIVAL_OBJECTIVE_TYPES[objective_type] == true
				for _, token in ipairs(SURVIVAL_OBJECTIVE_TOKENS) do
					if string.find(identity, token, 1, true) then is_survival = true; break end
				end
				if is_survival then has_survival_objective = true end
			end
		end
	end
	if has_work_objective then return "work" end
	if has_survival_objective then return "survival" end
	return nil
end

local function remove_coherency_buffs()
	local unit = mod._coherency_player_unit
	local buff_extension = unit and ALIVE[unit] and ScriptUnit.has_extension(unit, "buff_system")
	if buff_extension then
		for _, indices in ipairs(mod._coherency_buff_indexes or {}) do
			pcall(buff_extension.remove_externally_controlled_buff, buff_extension, indices.local_index, indices.component_index)
		end
	end
	mod._coherency_player_unit = nil
	mod._coherency_buff_indexes = {}
	mod._coherency_applied_idol_count = 0
end

local function destroy_expedition_events()
	local runner = mod._expedition_event_runner
	if not runner then return end
	for index = #runner.events, 1, -1 do
		local entry = runner.events[index]
		if entry and entry.template and entry.template.destroy then
			pcall(entry.template.destroy, entry.data, entry.template, entry.context)
		end
		runner.events[index] = nil
	end
	mod._expedition_event_runner = nil
end

local EXPEDITION_EVENT_RESOURCES = {
	lightning = {
		required_packages = { "packages/game_mode/expedition" },
		particles = { "content/fx/particles/environment/expeditions/wastes/lightning_strike_ground_indicator_charge" },
		units = {
			"content/fx/units/environment/expeditions/wastes/decal_lightning_strike_charge",
			"content/fx/units/environment/expeditions/wastes/vfx_lightning_strike_ground_large_01",
		},
	},
	sand_vortex = {
		required_packages = { "packages/game_mode/expedition" },
		particles = {
			"content/fx/particles/environment/expeditions/wastes/sand_tornado_01_startup",
			"content/fx/particles/environment/expeditions/wastes/sand_tornado_01",
		},
		units = { "content/characters/enemy/sand_vortex/third_person/sand_vortex" },
	},
}

local function release_expedition_event_assets()
	local state = mod._expedition_event_asset_state
	if not state then return end
	state.released = true
	-- Keep the shared Expedition package pinned for this game process. The engine
	-- can still hold unit/particle references after event cleanup; releasing here
	-- caused ResourceManager's unload assertion during mission teardown.
	mod._expedition_event_asset_state = nil
end

local function ensure_expedition_event_assets(event_id)
	local resources = EXPEDITION_EVENT_RESOURCES[event_id]
	if not resources then return true end
	local state = mod._expedition_event_asset_state
	if state and state.event_id ~= event_id then
		release_expedition_event_assets()
		state = nil
	end
	if not state then
		state = { event_id = event_id, loaded_packages = {}, requested_packages = {}, package_ids = {}, pending = 0 }
		mod._expedition_event_asset_state = state
	end
	if state.failed then return false, state.error end
	local package_manager = Managers.package
	if not package_manager or type(package_manager.load) ~= "function" then
		state.failed = true
		state.error = "package manager unavailable"
		return false, state.error
	end
	if not state.candidates then
		local candidates = resources.required_packages or {}
		if #candidates == 0 then
			state.failed = true
			state.error = "no verified package is configured for this Expedition Event"
			return false, state.error
		end
		state.candidates = candidates
		mod:info("Expedition Event " .. tostring(event_id) .. " required packages: " .. table.concat(candidates, ", "))
	end
	for _, package_name in ipairs(state.candidates) do
		if not state.loaded_packages[package_name] and not state.requested_packages[package_name] then
			local already_loaded = false
			if package_manager.has_loaded then
				local check_ok, result = pcall(package_manager.has_loaded, package_manager, package_name)
				already_loaded = check_ok and result == true
			end
			if already_loaded then
				state.loaded_packages[package_name] = true
			else
				state.requested_packages[package_name] = true
				state.pending = state.pending + 1
				local ok, package_id = pcall(package_manager.load, package_manager, package_name, "SoloWarrior_ExpeditionEvents", function(loaded_id)
					state.loaded_packages[package_name] = true
					state.pending = math.max(0, state.pending - 1)
					if loaded_id then state.package_ids[package_name] = loaded_id end
				end, true)
				if not ok or not package_id then
					state.pending = math.max(0, state.pending - 1)
					state.failed = true
					state.error = "could not load package " .. package_name .. ": " .. tostring(package_id)
					return false, state.error
				end
				state.package_ids[package_name] = package_id
			end
		end
	end
	if state.pending > 0 then return false, "loading" end
	state.loaded = true
	-- Vortex init creates its startup particle immediately. Check that all stock
	-- resources are present before the event can create a partially initialized
	-- minion or lightning strike.
	local world_manager = Managers.world
	local world = world_manager and world_manager.world and world_manager:world("level_world")
	if not world then
		state.failed = true
		state.error = "gameplay world unavailable for Expedition resource check"
		return false, state.error
	end
	for _, resource_name in ipairs(resources.units or {}) do
		local unit_ok, available = pcall(Application.can_get_resource, "unit", resource_name)
		if not unit_ok or not available then
			state.failed = true
			state.error = "unit resource is unavailable: " .. resource_name
			return false, state.error
		end
	end
	for _, resource_name in ipairs(resources.particles or {}) do
		local particle_ok, particle_id = pcall(World.create_particles, world, resource_name, Vector3.zero())
		if not particle_ok or not particle_id then
			local now = mod._mission_clock or 0
			state.particle_retry_deadline = state.particle_retry_deadline or (now + 5)
			if now < state.particle_retry_deadline then
				return false, "loading"
			end
			local loaded_packages = {}
			for package_name in pairs(state.loaded_packages) do
				loaded_packages[#loaded_packages + 1] = package_name
			end
			table.sort(loaded_packages)
			state.failed = true
			state.error = "particle resource is not ready after package load: " .. resource_name
				.. "; loaded packages: " .. table.concat(loaded_packages, ", ")
			return false, state.error
		end
		pcall(World.destroy_particles, world, particle_id)
	end
	return true
end

local function start_expedition_event(event_name)
	local template = ExpeditionEventTemplates and ExpeditionEventTemplates[event_name]
	if not template then
		debug_warning("Selected Expedition Event is unavailable: " .. tostring(event_name))
		return false
	end
	local world_manager = Managers.world
	local nav_manager = Managers.state and Managers.state.nav_mesh
	local world = world_manager and world_manager.world and world_manager:world("level_world")
	local nav_world = nav_manager and nav_manager.nav_world and nav_manager:nav_world()
	if not world or not nav_world then
		debug_warning("Could not start Expedition Event: gameplay world or nav mesh is unavailable")
		return false
	end
	local clone = table.clone_instance(template)
	if event_name == "spawn_sand_vortex" then
		-- Keep one active vortex, retry sooner, and replace it after the player
		-- has moved well beyond its local encounter area.
		clone.settings = table.clone(template.settings)
		clone.settings.spawn_delay = 15
		local stock_update = clone.update
		clone.update = function(data, event_template, context, dt, t)
			local current_vortex = data.minion_unit
			if current_vortex and not Unit.alive(current_vortex) then
				data.minion_unit = nil
				data.unit_alive = false
				data.spawn_delay = 5
				mod._vortex_spawn_logged = nil
				mod:info("Sand Vortex unit disappeared; scheduling a replacement")
			end
			stock_update(data, event_template, context, dt, t)
			local vortex = data.minion_unit
			local player = Managers.player and Managers.player:local_player_safe(1)
			local player_unit = player and player.player_unit
			if vortex and Unit.alive(vortex) and player_unit and Unit.alive(player_unit)
				and mod._solo_warrior_vortex_grabbed_unit ~= vortex then
				local offset = Vector3.flat(Unit.world_position(player_unit, 1) - Unit.world_position(vortex, 1))
				if Vector3.length_squared(offset) > 45 * 45 then
					local minion_manager = Managers.state and Managers.state.minion_spawn
					if minion_manager and minion_manager.despawn_minion then
						local ok = pcall(minion_manager.despawn_minion, minion_manager, vortex)
						if ok then
							data.minion_unit = nil
							data.unit_alive = false
							data.spawn_delay = 5
							mod:info("Sand Vortex moved out of range; scheduling a nearby replacement")
						end
					end
				end
			end
		end
	end
	local entry = {
		event_name = event_name,
		data = { seed = math.random_seed() },
		template = clone,
		context = {
			world = world,
			is_server = true,
			physics_world = World.physics_world(world),
			wwise_world = world_manager:wwise_world(world),
			nav_world = nav_world,
			level_grid_handler = nil,
		},
	}
	local ok, err = pcall(clone.init, entry.data, clone, entry.context, 0)
	if not ok then
		pcall(clone.destroy, entry.data, clone, entry.context)
		debug_warning("Could not initialize Expedition Event " .. event_name .. ": " .. tostring(err))
		return false
	end
	local runner = mod._expedition_event_runner
	runner.events[#runner.events + 1] = entry
	mod:info("Expedition Event instance started: " .. event_name)
	return true
end

local function update_expedition_events(dt)
	local selected = mod._active_expedition_event_id
	if not selected or selected == "none" then return end
	local runner = mod._expedition_event_runner
	if not runner then
		local assets_ready, asset_error = ensure_expedition_event_assets(selected)
		if not assets_ready then
			if asset_error ~= "loading" then
				if not mod._warned_expedition_asset_failure then
					mod._warned_expedition_asset_failure = true
					debug_warning("Could not load resources for Expedition Event " .. tostring(selected) .. ": " .. tostring(asset_error))
				end
				mod._active_expedition_event_id = nil
			end
			return
		end
		runner = { events = {}, next_lightning_at = 0 }
		mod._expedition_event_runner = runner
		local first_event = selected == "lightning" and "lightning_strikes_targeted_random_player" or (selected == "sand_vortex" and "spawn_sand_vortex" or "spawn_nurgle_flies")
		if start_expedition_event(first_event) and selected == "lightning" then
			runner.next_lightning_at = (mod._mission_clock or 0) + math.random(10, 18)
		end
		if #runner.events == 0 then mod._active_expedition_event_id = nil; return end
	end
	local t = Managers.time and Managers.time:time("gameplay") or 0
	for index = #runner.events, 1, -1 do
		local entry = runner.events[index]
		local route_sand_vortex_spawn = selected == "sand_vortex" and entry.event_name == "spawn_sand_vortex"
		local ok, err = pcall(function()
			if route_sand_vortex_spawn then mod._sand_vortex_route_spawn_active = true end
			entry.template.update(entry.data, entry.template, entry.context, dt, t)
			if entry.template.done(entry.data, entry.template, entry.context, dt, t) then
				entry.template.destroy(entry.data, entry.template, entry.context)
				table.remove(runner.events, index)
			end
		end)
		mod._sand_vortex_route_spawn_active = nil
		if not ok then
			pcall(entry.template.destroy, entry.data, entry.template, entry.context)
			table.remove(runner.events, index)
			debug_warning("Expedition Event update failed safely: " .. tostring(err))
			mod._active_expedition_event_id = nil
			selected = nil
		end
	end
	if selected == "lightning" and #runner.events == 0 and (mod._mission_clock or 0) >= runner.next_lightning_at then
		if start_expedition_event("lightning_strikes_targeted_random_player") then
			runner.next_lightning_at = (mod._mission_clock or 0) + math.random(10, 18)
		else
			mod._active_expedition_event_id = nil
		end
	end
end

function Director._stop_rising_visuals(state)
	if not state then return end
	local extensions = Managers.state and Managers.state.extension
	local ok, fx = extensions and pcall(extensions.system, extensions, "fx_system")
	fx = ok and fx or nil
	if fx and state.visual_effect_id then
		pcall(fx.stop_template_effect, fx, state.visual_effect_id)
	end
	if state.visual_world then
		for _, particle_id in ipairs(state.weapon_particle_ids or {}) do
			pcall(World.stop_spawning_particles, state.visual_world, particle_id)
		end
		if state.weapon_particle_id then
			pcall(World.stop_spawning_particles, state.visual_world, state.weapon_particle_id)
		end
	end
	state.visual_effect_id = nil
	state.weapon_particle_id = nil
	state.weapon_particle_ids = nil
	state.visual_world = nil
end

local function reset_state()
	mod._hound_escape_qte = nil
	destroy_expedition_events()
	release_expedition_event_assets()
	set_solo_horde_spawn_distance(false)
	remove_coherency_buffs()
	mod._coherency_idol_count = 0
	mod._coherency_destroyed_idols = {}
	mod._suppress_idol_notification = nil
	mod._route_stage = 0
	mod._route_wave_trigger_times = {}
	mod._route_distance = nil
	mod._next_route_mark = Plan.random_route_interval_metres()
	mod._objective_pressure_mode = nil
	mod._pending_breeds = {}
	mod._prepared_packets = {}
	mod._pending_native_hordes = {}
	mod._quiet_route_until = nil
	mod._hound_call_trickle = nil
	mod._hound_call_pending = false
	mod._hound_call_expires_at = nil
	mod._warned_hound_call_stage = nil
	mod._warned_hound_call_update = nil
	mod._pending_wave_music = {}
	mod._wave_cohorts = {}
	mod._mega_ogryn_units = {}
	mod._prophet_of_decay_units = {}
	mod._next_prophet_scan_at = nil
	if Director._twin_bosses then Director._twin_bosses.clear() end
	for unit, state in pairs(mod._rising_champions or {}) do
		Director._stop_rising_visuals(state)
		if HEALTH_ALIVE[unit] and state.phase == "charging" then
			local behavior = ScriptUnit.has_extension(unit, "behavior_system")
			local health = ScriptUnit.has_extension(unit, "health_system")
			if behavior and behavior.set_brain_enabled then pcall(behavior.set_brain_enabled, behavior, true) end
			if health and health.set_invulnerable then pcall(health.set_invulnerable, health, false) end
		end
	end
	mod._rising_champions = {}
	mod._blessed_spawn_name_keys = {}
	mod._blessed_champion_units = {}
	mod._blessed_breed_overrides = {}
	mod._scripted_blessed_spawns = {}
	for _, entry in ipairs(mod._rising_lightning_units or {}) do
		if Unit.alive(entry.unit) and Managers.state and Managers.state.unit_spawner then
			pcall(Managers.state.unit_spawner.mark_for_deletion, Managers.state.unit_spawner, entry.unit)
		end
	end
	mod._rising_lightning_units = {}
	mod._mega_ogryn_summon_counts = {}
	mod._solo_warrior_houndmasters = {}
	mod._speedrun_packmasters = {}
	mod._current_native_horde_job = nil
	mod._temporary_minions = {}
	mod._last_natural_boss_horde_at = nil
	mod._last_wave_profile = nil
	mod._used_wave_profiles = {}
	mod._wave_profile_tier = nil
	mod._wave_profile_mission = nil
	mod._pacing_manager = nil
	mod._warned_vortex_route_position = nil
	mod._vortex_spawn_logged = nil
	mod._vortex_spawn_failed_logged = nil
	mod._spawn_timer = 0
	mod._mission_clock = 0
	mod._invalid_spawn_queue_entry_warned = nil
	mod._wave_schedule_end = 0
	mod._native_horde_active = false
	mod._native_horde_waiting = false
	mod._native_horde_elapsed = 0
	mod._native_horde_seen_started = false
	mod._native_horde_cooldown_until = nil
	mod._wave_music_end = nil
	mod._mission_key = nil
	mod._warned_spawn_stage = nil
	mod._warned_progression_type = nil
	mod._prologue_pacing_diagnosed = nil
	mod._prologue_replacement_counts = nil
	mod._prologue_missing_visual_warning = nil
	mod._solo_warrior_prologue_failure_signaled = nil
	mod._solo_warrior_prologue_failure_cinematic_started = nil
	mod._prologue_unkillable_cleared = nil
	mod._spawn_disabled_for_mission = false
	mod._self_rescue_requested = nil
	mod._self_rescue_prompt_at = nil
	mod._self_rescue_medpack_shout = nil
	mod._self_rescue_warned = nil
	mod._self_rescue_input_logged = nil
end

local saved_bot_settings
local saved_solo_play_brief_setting

local function mark_solo_warrior_run(mission_name)
	mod._solo_warrior_run_active = true
	mod._solo_warrior_mission_id = mission_name
	mod._solo_warrior_gameplay_entered = nil
	local selected_condition = mod._menu_circumstance_id
	mod._active_special_condition_id = selected_condition and selected_condition ~= "default" and selected_condition or nil
end

local function disable_solo_bots(mission_name)
	mark_solo_warrior_run(mission_name)
	local mission = MissionTemplates[mission_name]
	local settings = mission and GameModeSettings[mission.game_mode_name]
	if settings then
		if not saved_bot_settings then
			saved_bot_settings = {
				settings = settings,
				bot_backfilling_allowed = settings.bot_backfilling_allowed,
				max_bots = settings.max_bots,
			}
		end
		settings.bot_backfilling_allowed = false
		settings.max_bots = 0
	end
	-- Solo Play's mission brief assigns fake player slots before the actual bot
	-- spawn manager runs. Disable that path for this run as well; restore it when
	-- leaving the mission so the user's Solo Play preference is preserved.
	if SoloPlay and SoloPlay.get and SoloPlay.set and not saved_solo_play_brief_setting then
		saved_solo_play_brief_setting = { value = SoloPlay:get("mission_brief_enabled") }
		SoloPlay:set("mission_brief_enabled", false)
	end
	mod._solo_warrior_no_bots = true
end

function Director.restore_prologue_training_modifiers()
	restore_prologue_training_modifiers()
end

function Director.on_solo_warrior_gameplay_enter(mission_name)
	if mission_name == "prologue" and is_solo_warrior_prologue() then
		suspend_guarantee_weapon_swap()
	else
		-- Some mission transitions do not emit the expected StateGameplay exit.
		-- Restore this external mod outside an active Solo Warrior prologue.
		restore_guarantee_weapon_swap()
	end
end

function Director.prepare_multiplayer_run(mission_name, tier, condition_id, expedition_event_id, _is_host)
	if type(mission_name) ~= "string" or not MissionTemplates[mission_name]
		or type(tier) ~= "number" or tier % 1 ~= 0 or tier < 0 or tier > 3
		or type(condition_id) ~= "string" or #condition_id == 0
		or type(expedition_event_id) ~= "string" then
		return false, "Invalid multiplayer run settings"
	end
	local mission_template = MissionTemplates[mission_name]
	local external_expedition = mission_name == "exp_wastes" and mission_template.mechanism_name == "expedition"
	if is_excluded_mission(mission_name)
		or not is_supported_operation(mission_template, mission_name) and not external_expedition then
		return false, "Unsupported Solo Warrior mission"
	end
	if mission_name == "op_train" or mission_name == "mission_op_train"
		or string.find(string.lower(mission_name), "rolling_steel", 1, true) then
		if not set_rolling_steel_timer_disabled(true) then
			return false, "Rolling Steel timer preparation failed"
		end
	else
		set_rolling_steel_timer_disabled(false)
	end
	Director.on_mission_launch_requested(mission_name)
	mod:set("difficulty_tier", tier)
	mod._active_difficulty_tier = tier
	mod._menu_circumstance_id = condition_id
	mod._menu_expedition_event_id = expedition_event_id
	mod._menu_mission_id = mission_name
	mod._menu_mode = "custom"
	mark_solo_warrior_run(mission_name)
	mod._solo_warrior_multiplayer_active = true
	mod._solo_warrior_multiplayer_run_active = true
	mod._active_expedition_event_id = expedition_event_id ~= "none" and expedition_event_id or nil
	-- Keep each local participant from backfilling bots, even if a non-host
	-- client path or another bot mod attempts to spawn them locally.
	if mission_name == "prologue" then
		remove_prologue_training_modifiers()
	else
		disable_solo_bots(mission_name)
	end
	return true
end

function Director.on_mission_launch_requested(mission_name)
	if mission_name ~= "prologue"
		or not mod._solo_warrior_launch_pending and not is_solo_warrior_prologue() then
		-- Also restore before Solo Play starts a different mission directly from
		-- the prologue, even if the game reuses its current gameplay state.
		restore_guarantee_weapon_swap()
	end
end

function Director.restore_bot_restrictions()
	restore_guarantee_weapon_swap()
	if saved_bot_settings then
		saved_bot_settings.settings.bot_backfilling_allowed = saved_bot_settings.bot_backfilling_allowed
		saved_bot_settings.settings.max_bots = saved_bot_settings.max_bots
		saved_bot_settings = nil
	end
	if saved_solo_play_brief_setting and SoloPlay and SoloPlay.set then
		SoloPlay:set("mission_brief_enabled", saved_solo_play_brief_setting.value)
		saved_solo_play_brief_setting = nil
	end
	mod._solo_warrior_no_bots = nil
	mod._solo_warrior_multiplayer_active = nil
	mod._solo_warrior_multiplayer_run_active = nil
	mod._solo_warrior_run_active = nil
	mod._solo_warrior_mission_id = nil
	mod._solo_warrior_gameplay_entered = nil
	mod._solo_warrior_launch_pending = nil
	restore_prologue_training_modifiers()
end

reset_state()

local function active_factions(pacing)
	local available = {}
	local override = pacing._mission_sub_faction_override
	if type(override) == "string" then available[override] = true end
	local sub_factions = pacing._sub_faction_types
	if type(sub_factions) == "table" then
		for key, value in pairs(sub_factions) do
			if type(key) == "string" and value then available[key] = true end
			if type(value) == "string" then available[value] = true end
		end
	end
	local faction_names = {}
	for name in pairs(spawned_groups) do
		if next(available) == nil or available[name] then faction_names[#faction_names + 1] = name end
	end
	if #faction_names == 0 then
		for name in pairs(spawned_groups) do faction_names[#faction_names + 1] = name end
	end
	return faction_names
end

local function add_random_breeds(queue, candidates, count)
	local usable = {}
	for _, name in ipairs(candidates) do
		local breed = Breeds[name]
		if breed and breed.base_unit and Application.can_get_resource("unit", breed.base_unit) then
			usable[#usable + 1] = name
		end
	end
	if #usable == 0 then return end
	for _ = 1, count do queue[#queue + 1] = usable[math.random(1, #usable)] end
end

local function set_wave_music(state)
	if not Wwise or not Wwise.set_state then return false end
	local ok, err = pcall(Wwise.set_state, "music_combat", state)
	if not ok then debug_warning("Solo Warrior could not set combat music state: " .. tostring(err)) end
	return ok
end

local function is_trapper_breed(name)
	return Plan.trapper_breeds[name] == true
		or (type(name) == "string" and string.find(name, "netgunner", 1, true) ~= nil)
end

local function is_trapper_unit(unit)
	if not HEALTH_ALIVE[unit] then return false end
	local unit_data_extension = ScriptUnit.has_extension(unit, "unit_data_system")
	local breed_name = unit_data_extension and unit_data_extension:breed_name()
	return is_trapper_breed(breed_name)
end

local function local_player_unit()
	local player = Managers.player and Managers.player:local_player_safe(1)
	return player and player.player_unit
end

local function apply_coherency_buffs()
	if not Director.solo_only_mechanics_active() then
		remove_coherency_buffs()
		return
	end
	local unit = local_player_unit()
	if not unit or not ALIVE[unit] then return end
	if mod._coherency_player_unit ~= unit then
		remove_coherency_buffs()
		mod._coherency_player_unit = unit
	end
	local buff_extension = ScriptUnit.has_extension(unit, "buff_system")
	if not buff_extension or type(buff_extension.add_externally_controlled_buff) ~= "function" then return end
	local indexes = mod._coherency_buff_indexes
	local applied_count = mod._coherency_applied_idol_count or 0
	for idol_index = applied_count + 1, mod._coherency_idol_count or 0 do
		local t = Managers.time:time("gameplay")
		local ok, _, local_index, component_index = pcall(
			buff_extension.add_externally_controlled_buff,
			buff_extension,
			"coherency_toughness_regen",
			t
		)
		if ok and local_index then
			indexes[#indexes + 1] = { local_index = local_index, component_index = component_index }
		elseif not ok then
			debug_warning("Could not add the Coherency idol buff: " .. tostring(_))
		else
			debug_warning("Coherency idol buff returned no local buff index")
		end
		-- Some valid external buffs have a local index but no component index.
		-- Count the attempt either way so PacingManager:update cannot add it again
		-- every frame and drive the HUD's ally count up to its stack cap.
		mod._coherency_applied_idol_count = idol_index
	end
end

-- Keep the root helper as the single source of truth for host and client
-- detection; attach this method to Director to avoid increasing its top-level
-- local count.
Director.multiplayer_session_active = function()
	return type(mod._is_multiplayer_session_active) == "function"
		and mod._is_multiplayer_session_active() == true
end

-- Solo-only bonuses remain active in a one-person Realms-hosted Solo Play
-- session. Suppress them only when this run actually has remote players.
Director.solo_only_mechanics_active = function()
	if not Director.player_mechanics_active() then return false end
	local realms = mod._realms_integration
	local realms_active = realms and type(realms.is_active) == "function" and realms.is_active() == true
	if (mod._solo_warrior_multiplayer_active == true or mod._solo_warrior_multiplayer_run_active == true)
		and not realms_active then
		mod._hound_escape_qte = nil
		mod._self_rescue_requested = nil
		mod._self_rescue_medpack_shout = nil
		return false
	end
	local has_remote_players = realms_active and type(realms.has_remote_players) == "function"
		and realms.has_remote_players() == true
	if has_remote_players then
		mod._hound_escape_qte = nil
		mod._self_rescue_requested = nil
		mod._self_rescue_medpack_shout = nil
		return false
	end
	return true
end

-- Keep the real proximity graph intact. Solo Warrior adds virtual teammates
-- only to this count for the local player after idols are destroyed.
mod:hook(UnitCoherencyExtension, "num_units_in_coherency", function(func, self)
	local count = func(self)
	if Director.solo_only_mechanics_active()
		and self._unit == local_player_unit() then
		return count + (mod._coherency_idol_count or 0)
	end
	return count
end)

local function show_coherency_idol_notification(count, localization_key)
	local notification = Managers and Managers.event
	if not notification then return end
	local line = mod:localize(localization_key or "coherency_idol_reward")
	pcall(notification.trigger, notification, "event_add_notification_message", "custom", {
		icon = COHERENCY_ICON,
		icon_size = "currency",
		color = { 255, 15, 17, 21 },
		line_color = { 255, 68, 177, 160 },
		icon_color = { 255, 242, 226, 194 },
		line_1 = line,
		show_shine = true,
	})
end

-- Chaos Wastes Outside relic conversion grants two virtual Coherency allies.
-- Keep this on the mod table so the Expedition module can call it without
-- replacing the root Solo Warrior lifecycle or adding more director locals.
mod._grant_cwo_relic_coherency = function(amount)
	if not Director.solo_only_mechanics_active() then return false end
	amount = tonumber(amount)
	if not amount or amount < 1 or amount ~= math.floor(amount) then return false end
	mod._coherency_idol_count = (mod._coherency_idol_count or 0) + amount
	apply_coherency_buffs()
	show_coherency_idol_notification(mod._coherency_idol_count, "coherency_relic_reward")
	return true
end

local CollectiblesManager = require("scripts/managers/collectibles/collectibles_manager")
mod:hook(CollectiblesManager, "collectible_destroyed", function(func, self, data, attacking_unit, ...)
	local is_local_idol = Director.solo_only_mechanics_active()
		and data and data.section_id and data.id
		and attacking_unit == local_player_unit()
	if not is_local_idol then return func(self, data, attacking_unit, ...) end
	local key = tostring(data.section_id) .. ":" .. tostring(data.id)
	local already_counted = mod._coherency_destroyed_idols and mod._coherency_destroyed_idols[key]
	mod._suppress_idol_notification = true
	local result = func(self, data, attacking_unit, ...)
	mod._suppress_idol_notification = nil
	if not already_counted then
		mod._coherency_destroyed_idols = mod._coherency_destroyed_idols or {}
		mod._coherency_destroyed_idols[key] = true
		mod._coherency_idol_count = (mod._coherency_idol_count or 0) + 1
		apply_coherency_buffs()
		show_coherency_idol_notification(mod._coherency_idol_count)
	end
	return result
end)

mod:hook(CollectiblesManager, "_show_destructible_notification", function(func, self, peer_id, local_player_id, section_id, id, ...)
	if mod._suppress_idol_notification and peer_id == Network.peer_id() and local_player_id == 1 then return end
	return func(self, peer_id, local_player_id, section_id, id, ...)
end)

local function rescue_item_slot(player_unit)
	local visual_loadout = ScriptUnit.has_extension(player_unit, "visual_loadout_system")
	if not visual_loadout then return nil end
	local medical = visual_loadout:item_from_slot("slot_pocketable")
	if medical and type(medical.name) == "string" and string.find(medical.name, "med_crate_pocketable", 1, true) then
		return "slot_pocketable", "medical", medical
	end
	local stim = visual_loadout:item_from_slot("slot_pocketable_small")
	-- Only the Med Stimm restores health/corruption. Other syringes (such as
	-- Concentration) share the slot but cannot be consumed for self-rescue.
	if stim and type(stim.name) == "string" and string.find(stim.name, "syringe_corruption_pocketable", 1, true) then
		return "slot_pocketable_small", "stim", stim
	end
	return nil
end

local function show_self_rescue_prompt(t)
	if not mod._self_rescue_prompt_at or t >= mod._self_rescue_prompt_at then
		mod._self_rescue_prompt_at = t + 3
		local line = mod:localize("self_rescue_prompt")
		local notification = Managers and Managers.event
		if notification then
			pcall(notification.trigger, notification, "event_add_notification_message", "custom", {
				icon = SELF_RESCUE_ICON,
				icon_size = "currency",
				color = { 255, 15, 17, 21 },
				line_color = { 255, 68, 177, 160 },
				icon_color = { 255, 242, 226, 194 },
				line_1 = line,
				show_shine = true,
			})
		end
	end
end

local function log_self_rescue_loadout(state_name, player_unit)
	local visual_loadout = ScriptUnit.has_extension(player_unit, "visual_loadout_system")
	local ability_extension = ScriptUnit.has_extension(player_unit, "ability_system")
	local large = visual_loadout and visual_loadout:item_from_slot("slot_pocketable")
	local small = visual_loadout and visual_loadout:item_from_slot("slot_pocketable_small")
	local ability_record = ability_extension and ability_extension.ability_is_equipped
		and ability_extension:ability_is_equipped("pocketable_ability")
	local _, kind, item = rescue_item_slot(player_unit)
	mod:info(string.format(
		"Self-rescue state %s; slot_pocketable=%s; slot_pocketable_small=%s; eligible=%s; ability_record=%s",
		tostring(state_name), tostring(large and large.name or "empty"),
		tostring(small and small.name or "empty"), tostring(kind or "none"),
		tostring(ability_record and ability_record.name or "missing")
	))
	return item ~= nil
end

local function use_self_rescue_item(player_unit, t)
	local slot, kind, item = rescue_item_slot(player_unit)
	if not slot then return nil end
	local ok, err
	if kind == "stim" then
		local ability_extension = ScriptUnit.has_extension(player_unit, "ability_system")
		local equipped_ability = ability_extension and ability_extension.ability_is_equipped
			and ability_extension:ability_is_equipped("pocketable_ability")
		if equipped_ability and ability_extension.unequip_ability then
			ok, err = pcall(ability_extension.unequip_ability, ability_extension, "pocketable_ability", t)
		elseif ability_extension and ability_extension._equipped_abilities_component then
			-- Some pickups leave a valid Med Stimm in the inventory without an
			-- ability record. Remove that exact verified item, then clear the stale
			-- ability sync value so teardown cannot try to unequip it a second time.
			ok, err = pcall(PlayerUnitVisualLoadout.unequip_item_from_slot, player_unit, slot, t)
			if ok then
				local visual_loadout = ScriptUnit.has_extension(player_unit, "visual_loadout_system")
				if visual_loadout and visual_loadout:item_from_slot(slot) then
					ok = false
					err = "Med Stimm remained equipped after visual-loadout removal"
				else
					ability_extension._equipped_abilities_component.pocketable_ability = "none"
					if ability_extension._is_server and ability_extension._game_session and ability_extension._game_object_id then
						local sync_ok, sync_err = pcall(GameSession.set_game_object_field,
							ability_extension._game_session, ability_extension._game_object_id,
							"pocketable_ability_equipped", NetworkLookup.player_abilities.not_equipped)
						if not sync_ok then debug_warning("Could not sync consumed Med Stimm ability slot: " .. tostring(sync_err)) end
					end
					mod:info("Self-rescue consumed Med Stimm from inventory; no pocketable ability record was active")
				end
			end
		else
			err = "ability extension is unavailable to synchronize the Med Stimm inventory slot"
		end
	else
		ok, err = pcall(PlayerUnitVisualLoadout.unequip_item_from_slot, player_unit, slot, t)
	end
	if not ok then
		if not mod._self_rescue_warned then
			mod._self_rescue_warned = true
			debug_warning("Could not consume the Solo Warrior self-rescue item from " .. slot .. ": " .. tostring(err))
		end
		return nil
	end
	local visual_loadout = ScriptUnit.has_extension(player_unit, "visual_loadout_system")
	if visual_loadout and visual_loadout:item_from_slot(slot) then
		if not mod._self_rescue_warned then
			mod._self_rescue_warned = true
			debug_warning("Solo Warrior self-rescue item remained equipped in " .. slot)
		end
		return nil
	end
	mod._self_rescue_requested = nil
	mod._self_rescue_prompt_at = nil
	mod._self_rescue_medpack_shout = kind == "medical"
	mod:info("Self-rescue item consumed from " .. slot)
	return kind
end

local function apply_medpack_shout(state, unit, t, next_state)
	local should_shout = mod._self_rescue_medpack_shout and next_state == "walking" and Director.solo_only_mechanics_active()
	mod._self_rescue_medpack_shout = nil
	mod._self_rescue_requested = nil
	mod._self_rescue_prompt_at = nil
	if not should_shout then return end
	local locomotion = state._locomotion_component
	local first_person = state._first_person_component
	local radius = TalentSettings.veteran_3 and TalentSettings.veteran_3.combat_ability
		radius = radius and tonumber(radius.radius) or 8
	local forward = first_person and Vector3.normalize(Vector3.flat(Quaternion.forward(first_person.rotation))) or Vector3.forward()
	local ok, err = pcall(ShoutAbility.execute, radius, "veteran_shout", unit, t, locomotion, forward)
	if not ok then
		debug_warning("Could not execute the medpack rescue shout: " .. tostring(err))
		return
	end
	if state._fx_extension then
		pcall(state._fx_extension.trigger_gear_wwise_event_with_source, state._fx_extension, "ability_shout", {}, "head", true, false)
	end
	if state._animation_extension then
		pcall(state._animation_extension.anim_event, state._animation_extension, "ability_shout")
	end
end

local function request_rescue_from_input(action_name, value)
	if action_name ~= "combat_ability_pressed" or not Director.solo_only_mechanics_active() or not value then return false end
	local player_unit = local_player_unit()
	if not player_unit then return false end
	local ok, component = pcall(function()
		return ScriptUnit.extension(player_unit, "unit_data_system"):read_component("character_state")
	end)
	if not ok or not component or component.state_name ~= "knocked_down" then return false end
	if not rescue_item_slot(player_unit) then return false end
	mod._self_rescue_requested = true
	if not mod._self_rescue_input_logged then
		mod._self_rescue_input_logged = true
		mod:info("Self-rescue ability input received while player state is " .. component.state_name)
	end
	return true
end

local function input_is_pressed(value)
	return value == true or type(value) == "number" and value > 0
end

local function handle_self_rescue_input(func, self, action_name, ...)
	local value = func(self, action_name, ...)
	if request_rescue_from_input(action_name, input_is_pressed(value)) then return false end
	return value
end

local function handle_self_rescue_simulated_input(func, self, action_name, ...)
	local value = func(self, action_name, ...)
	if request_rescue_from_input(action_name, input_is_pressed(value)) then return false end
	return value
end

mod:hook("InputService", "_get", handle_self_rescue_input)
mod:hook("InputService", "_get_simulate", handle_self_rescue_simulated_input)

local advance_escape_qte_marker

local function start_hound_escape_qte(state, t, state_kind, target_successes)
	if not Director.solo_only_mechanics_active() or not state._is_local_unit then return false end
	mod._hound_escape_qte = {
		active = true,
		state_kind = state_kind or "pounced",
		progress = 0,
		marker = math.random(),
		direction = 1,
		target_start = math.random(),
		target_successes = target_successes or 5,
		player_unit = state._unit,
	}
	mod:info("Escape QTE started for local player in " .. tostring(state_kind or "pounced"))
	return true
end

local function is_nurgle_beast(unit)
	if not HEALTH_ALIVE[unit] then return false end
	local unit_data_extension = ScriptUnit.has_extension(unit, "unit_data_system")
	local breed_name = unit_data_extension and unit_data_extension:breed_name()
	return breed_name == "chaos_beast_of_nurgle" or breed_name == BEAST_OF_NURGLE_PRIME_BREED
end

local function request_nurgle_beast_spit_out(state, qte)
	if qte.spit_requested then return true end
	local disabled_state_input = state._disabled_state_input
	local beast_unit = disabled_state_input and disabled_state_input.disabling_unit
	if not is_nurgle_beast(beast_unit) then return false end
	local blackboard = BLACKBOARDS[beast_unit]
	local behavior_component = blackboard and blackboard.behavior
	if not behavior_component then
		if not qte.spit_warning_logged then
			qte.spit_warning_logged = true
			mod:warning("Nurgle swallow QTE completed, but the Beast behavior blackboard is unavailable; retrying")
		end
		return false
	end
	behavior_component.force_spit_out = true
	qte.spit_requested = true
	qte.active = false
	mod:info("Nurgle swallow QTE completed; requested the stock spit-out action")
	return true
end

mod:hook(PlayerCharacterStateConsumed, "on_enter", function(func, self, unit, dt, t, previous_state, params)
	local result = func(self, unit, dt, t, previous_state, params)
	local disabled_state_input = self._disabled_state_input
	local beast_unit = disabled_state_input and disabled_state_input.disabling_unit
	if is_nurgle_beast(beast_unit) then
		start_hound_escape_qte(self, t, "consumed", 10)
	end
	return result
end)

mod:hook(PlayerCharacterStateConsumed, "fixed_update", function(func, self, unit, dt, t, next_state_params, fixed_frame)
	local qte = mod._hound_escape_qte
	if qte and qte.state_kind == "consumed" and Director.solo_only_mechanics_active() and self._is_local_unit then
		if qte.active then advance_escape_qte_marker(qte, dt) end
		if qte.completed then request_nurgle_beast_spit_out(self, qte) end
	end
	return func(self, unit, dt, t, next_state_params, fixed_frame)
end)

mod:hook(PlayerCharacterStateConsumed, "on_exit", function(func, self, unit, t, next_state)
	local result = func(self, unit, t, next_state)
	local qte = mod._hound_escape_qte
	if self._is_local_unit and qte and qte.state_kind == "consumed" then mod._hound_escape_qte = nil end
	return result
end)

mod:hook_require("scripts/extension_systems/character_state_machine/character_states/player_character_state_vortex_grabbed", function(PlayerCharacterStateVortexGrabbed)
	if PlayerCharacterStateVortexGrabbed._solo_warrior_vortex_safety_hooked then return end
	PlayerCharacterStateVortexGrabbed._solo_warrior_vortex_safety_hooked = true
	mod:hook(PlayerCharacterStateVortexGrabbed, "on_enter", function(func, self, unit, dt, t, previous_state, params)
		local result = func(self, unit, dt, t, previous_state, params)
		if Director.solo_only_mechanics_active() and self._is_local_unit then
			local disabled_state_input = self._disabled_state_input
			local vortex_unit = disabled_state_input and disabled_state_input.disabling_unit
			if vortex_unit then mod._solo_warrior_vortex_grabbed_unit = vortex_unit end
		end
		return result
	end)
	mod:hook(PlayerCharacterStateVortexGrabbed, "fixed_update", function(func, self, unit, dt, t, next_state_params, fixed_frame)
		if Director.solo_only_mechanics_active() and self._is_local_unit then
			local disabled_state_input = self._disabled_state_input
			local vortex_unit = disabled_state_input and disabled_state_input.disabling_unit
			local unit_data_extension = vortex_unit and HEALTH_ALIVE[vortex_unit]
				and ScriptUnit.has_extension(vortex_unit, "unit_data_system")
			local breed = unit_data_extension and unit_data_extension:breed()
			if vortex_unit and HEALTH_ALIVE[vortex_unit] and (not breed or not breed.vortex_template) then
				local unit_data = self._unit_data_extension
				if unit_data and unit_data.write_component then
					local ok, input_component = pcall(unit_data.write_component, unit_data, "disabled_state_input")
					if ok and input_component then
						input_component.wants_disable = false
						input_component.disabling_unit = nil
						input_component.disabling_type = "none"
					end
				end
				if disabled_state_input then
					pcall(function()
						disabled_state_input.wants_disable = false
						disabled_state_input.disabling_unit = nil
						disabled_state_input.disabling_type = "none"
					end)
				end
				mod._solo_warrior_vortex_grabbed_unit = nil
				if not mod._solo_warrior_invalid_vortex_grab_logged then
					mod._solo_warrior_invalid_vortex_grab_logged = true
					mod:warning("Released the player from a vortex grab whose disabling unit has no vortex template")
				end
			end
		end
		return func(self, unit, dt, t, next_state_params, fixed_frame)
	end)
	mod:hook(PlayerCharacterStateVortexGrabbed, "on_exit", function(func, self, unit, t, next_state)
		local result = func(self, unit, t, next_state)
		if self._is_local_unit then mod._solo_warrior_vortex_grabbed_unit = nil end
		return result
	end)
end)

mod:hook(PlayerCharacterStateNetted, "on_enter", function(func, self, unit, dt, t, previous_state, params)
	local result = func(self, unit, dt, t, previous_state, params)
	local disabled_state_input = self._disabled_state_input
	if is_trapper_unit(disabled_state_input and disabled_state_input.disabling_unit) then
		start_hound_escape_qte(self, t, "netted", 5)
	end
	return result
end)

mod:hook(PlayerCharacterStateNetted, "fixed_update", function(func, self, unit, dt, t, next_state_params, fixed_frame)
	local qte = mod._hound_escape_qte
	if qte and qte.state_kind == "netted" and qte.active and Director.solo_only_mechanics_active() and self._is_local_unit then
		advance_escape_qte_marker(qte, dt)
	end
	return func(self, unit, dt, t, next_state_params, fixed_frame)
end)

mod:hook(PlayerCharacterStateNetted, "_check_transition", function(func, self, unit, t, next_state_params, assist_done)
	local qte = mod._hound_escape_qte
	if qte and qte.state_kind == "netted" and Director.solo_only_mechanics_active() and self._is_local_unit then
		-- Use the stock walking exit only after five QTE hits; its on_exit calls
		-- Netted.try_exit to remove the net and restore the player correctly.
		assist_done = qte.completed == true
	end
	return func(self, unit, t, next_state_params, assist_done)
end)

mod:hook(PlayerCharacterStateNetted, "on_exit", function(func, self, unit, t, next_state)
	local result = func(self, unit, t, next_state)
	local qte = mod._hound_escape_qte
	if self._is_local_unit and qte and qte.state_kind == "netted" then mod._hound_escape_qte = nil end
	return result
end)

mod:hook_require("scripts/extension_systems/behavior/nodes/actions/bt_beast_of_nurgle_consume_action", function(ConsumeAction)
	if ConsumeAction._solo_warrior_qte_spit_hooked then return end
	ConsumeAction._solo_warrior_qte_spit_hooked = true
	mod:hook(ConsumeAction, "leave", function(func, self, unit, breed, blackboard, scratchpad, action_data, t, reason, destroy)
		local qte = mod._hound_escape_qte
		if qte and qte.state_kind == "consumed" and qte.spit_requested and scratchpad.consumed_unit == qte.player_unit
			and reason ~= "done" then
			-- Preserve the consumed-unit reference so the stock spit-out action can animate and catapult the player.
			reason = "done"
		end
		return func(self, unit, breed, blackboard, scratchpad, action_data, t, reason, destroy)
	end)
end)

advance_escape_qte_marker = function(qte, dt)
	local marker = qte.marker + dt * 1.35 * qte.direction
	if marker >= 1 then marker = 1; qte.direction = -1 end
	if marker <= 0 then marker = 0; qte.direction = 1 end
	qte.marker = marker
end

mod:hook(PlayerCharacterStateLedgeHanging, "on_enter", function(func, self, unit, dt, t, previous_state, params)
	local result = func(self, unit, dt, t, previous_state, params)
	start_hound_escape_qte(self, t, "ledge_hanging")
	return result
end)

mod:hook(PlayerCharacterStateLedgeHanging, "fixed_update", function(func, self, unit, dt, t, next_state_params, fixed_frame)
	local qte = mod._hound_escape_qte
	if qte and qte.state_kind == "ledge_hanging" and qte.active and Director.solo_only_mechanics_active() and self._is_local_unit then
		advance_escape_qte_marker(qte, dt)
		local ledge_state = self._ledge_hanging_character_state_component
		if ledge_state then ledge_state.time_to_fall_down = ledge_state.time_to_fall_down + dt end
	end
	return func(self, unit, dt, t, next_state_params, fixed_frame)
end)

mod:hook(PlayerCharacterStateLedgeHanging, "_check_transition", function(func, self, unit, t, next_state_params, assist_done)
	local qte = mod._hound_escape_qte
	if qte and qte.state_kind == "ledge_hanging" and qte.active and Director.solo_only_mechanics_active()
		and self._is_local_unit and self._current_state == "ledge_loop" then
		-- Do not allow a stock/bot assist to bypass the Solo Warrior QTE.
		assist_done = qte.completed == true
		if qte.completed then
			qte.active = false -- use the stock ledge_hanging_pull_up transition
		end
	end
	return func(self, unit, t, next_state_params, assist_done)
end)

mod:hook(PlayerCharacterStateLedgeHanging, "on_exit", function(func, self, unit, t, next_state)
	local result = func(self, unit, t, next_state)
	local qte = mod._hound_escape_qte
	if self._is_local_unit and qte and qte.state_kind == "ledge_hanging" then mod._hound_escape_qte = nil end
	return result
end)

mod:hook(PlayerCharacterStatePounced, "on_enter", function(func, self, unit, dt, t, previous_state, params)
	local result = func(self, unit, dt, t, previous_state, params)
	start_hound_escape_qte(self, t, "pounced", 10)
	return result
end)

local function stagger_hound_off_player(hound_unit, player_unit)
	local hound_blackboard = ALIVE[hound_unit] and BLACKBOARDS[hound_unit]
	local pounce_component = hound_blackboard and hound_blackboard.pounce
	if not pounce_component or pounce_component.pounce_target ~= player_unit then return end
	local player_position = POSITION_LOOKUP[player_unit]
	local hound_position = POSITION_LOOKUP[hound_unit]
	if not player_position or not hound_position then return end
	local direction = Vector3.flat(hound_position - player_position)
	if Vector3.length(direction) < 0.01 then direction = Quaternion.forward(Unit.local_rotation(player_unit, 1)) end
	direction = Vector3.normalize(direction)
	local ok, err = pcall(Stagger.force_stagger, hound_unit, "explosion", direction, 0.8, 1.8, 0.4, player_unit, true)
	if ok then
		local behavior_extension = ScriptUnit.has_extension(hound_unit, "behavior_system")
		if behavior_extension and behavior_extension.prioritize_staggered_update then
			pcall(behavior_extension.prioritize_staggered_update, behavior_extension)
		end
	end
	if not ok and not mod._hound_escape_stagger_warned then
		mod._hound_escape_stagger_warned = true
		mod:warning("Could not stagger a hound after the escape QTE: " .. tostring(err))
	end
end

mod:hook(PlayerCharacterStatePounced, "fixed_update", function(func, self, unit, dt, t, next_state_params, fixed_frame)
	local qte = mod._hound_escape_qte
	local prophet_launch = mod._prophet_tooth_player_launches and mod._prophet_tooth_player_launches[unit]
	if prophet_launch and t >= prophet_launch.expires_at then
		mod._prophet_tooth_player_launches[unit] = nil
		prophet_launch = nil
	end
	if prophet_launch then
		local disabled_state_input = self._disabled_state_input
		if not prophet_launch.released then
			local hound_unit = disabled_state_input and disabled_state_input.disabling_unit
			stagger_hound_off_player(hound_unit, unit)
			prophet_launch.released = true
		end
		local unit_data = self._unit_data_extension
		if unit_data and unit_data.write_component then
			local ok, input_component = pcall(unit_data.write_component, unit_data, "disabled_state_input")
			if ok and input_component then
				input_component.wants_disable = false
				input_component.disabling_unit = nil
				input_component.disabling_type = "none"
			end
		end
		if disabled_state_input then
			pcall(function()
				disabled_state_input.wants_disable = false
				disabled_state_input.disabling_unit = nil
				disabled_state_input.disabling_type = "none"
			end)
		end
		if qte then qte.active = false end
	end
	if not prophet_launch and (not qte or qte.state_kind ~= "pounced") and Director.solo_only_mechanics_active() and self._is_local_unit then
		start_hound_escape_qte(self, t, "pounced", 10)
		qte = mod._hound_escape_qte
	end
	if not prophet_launch and qte and qte.state_kind == "pounced" and qte.active
		and Director.solo_only_mechanics_active() and self._is_local_unit then
		advance_escape_qte_marker(qte, dt)
		if qte.completed then
			local disabled_state_input = self._disabled_state_input
			local hound_unit = disabled_state_input and disabled_state_input.disabling_unit
			stagger_hound_off_player(hound_unit, unit)
			local unit_data = self._unit_data_extension
			if unit_data and unit_data.write_component then
				local ok, input_component = pcall(unit_data.write_component, unit_data, "disabled_state_input")
				if ok and input_component then
					input_component.wants_disable = false
					input_component.disabling_unit = nil
					input_component.disabling_type = "none"
				end
			end
			if self._disabled_state_input then
				pcall(function()
					self._disabled_state_input.wants_disable = false
					self._disabled_state_input.disabling_unit = nil
					self._disabled_state_input.disabling_type = "none"
				end)
			end
			qte.active = false
		end
	end
	return func(self, unit, dt, t, next_state_params, fixed_frame)
end)

mod:hook(PlayerCharacterStatePounced, "on_exit", function(func, self, unit, t, next_state)
	local result = func(self, unit, t, next_state)
	local launches = mod._prophet_tooth_player_launches
	local launch = launches and launches[unit]
	if launch and launch.released then
		local velocity = Vector3(0, 0, 20)
		local locomotion = ScriptUnit.has_extension(unit, "locomotion_system")
		local launched = false
		if locomotion and type(locomotion.set_external_velocity) == "function" then
			launched = pcall(locomotion.set_external_velocity, locomotion, velocity)
		end
		if not launched and Unit.num_actors and Unit.actor and Actor and Actor.add_impulse then
			for index = 0, Unit.num_actors(unit) - 1 do
				local actor = Unit.actor(unit, index)
				if actor and Actor.is_physical and Actor.is_physical(actor) then
					launched = pcall(Actor.add_impulse, actor, velocity * 400)
					if launched then break end
				end
			end
		end
		launches[unit] = nil
	end
	if self._is_local_unit then mod._hound_escape_qte = nil end
	return result
end)

mod:hook(PlayerCharacterStateKnockedDown, "on_enter", function(func, self, unit, dt, t, previous_state, params)
	local result = func(self, unit, dt, t, previous_state, params)
	if Director.solo_only_mechanics_active() then
		local has_item = log_self_rescue_loadout("knocked_down", unit)
		if has_item then show_self_rescue_prompt(t) end
	end
	return result
end)

mod:hook(PlayerCharacterStateKnockedDown, "fixed_update", function(func, self, unit, dt, t, next_state_params, fixed_frame)
	if Director.solo_only_mechanics_active() and rescue_item_slot(unit) then show_self_rescue_prompt(t) end
	return func(self, unit, dt, t, next_state_params, fixed_frame)
end)

mod:hook(PlayerCharacterStateKnockedDown, "_check_transition", function(func, self, unit, dt, t, next_state_params, assist_done)
	if Director.solo_only_mechanics_active() and mod._self_rescue_requested then
		local natural_next_state = func(self, unit, dt, t, next_state_params, assist_done)
		if natural_next_state then
			mod._self_rescue_requested = nil
			return natural_next_state
		end
		local kind = use_self_rescue_item(unit, t)
		if kind then
			return func(self, unit, dt, t, next_state_params, true)
		end
		return natural_next_state
	end
	return func(self, unit, dt, t, next_state_params, assist_done)
end)

mod:hook(PlayerCharacterStateKnockedDown, "on_exit", function(func, self, unit, t, next_state)
	local result = func(self, unit, t, next_state)
	apply_medpack_shout(self, unit, t, next_state)
	return result
end)

-- Do not create collectible mission crafting materials during Solo Warrior.
mod:hook(PickupSystem, "spawn_pickup", function(func, self, pickup_name, ...)
	if Director.player_mechanics_active() and type(pickup_name) == "string"
		and (string.find(pickup_name, "metal", 1, true) or string.find(pickup_name, "platinum", 1, true)) then
		return nil
	end
	return func(self, pickup_name, ...)
end)

local function block_optional_cheats()
	function Director.optional_cheats_allowed()
		if not Director.multiplayer_session_active() then
			return mod._solo_warrior_run_active ~= true or debug_mode_enabled()
		end
		local connection_manager = Managers.connection
		if connection_manager and connection_manager._connection_client then
			return false
		end
		local host_connection = connection_manager and connection_manager._connection_host
		if not host_connection or host_connection.__class_name ~= "ConnectionHost" then
			return false
		end
		return mod._solo_warrior_run_active ~= true or debug_mode_enabled()
	end
	local spawner = get_mod("creature_spawner")
	if spawner and not mod._creature_spawner_guarded then
		mod._creature_spawner_guarded = true
		for _, name in ipairs({
			"spawn_breed_at_cursor", "spawn_selected_unit", "spawn_saved_unit_one", "spawn_saved_unit_two", "spawn_saved_unit_three",
			"despawn_units", "heal_player", "add_toughness", "assist_player", "reset_combat_ability_cooldown",
			"toggle_invisibility", "toggle_invulnerability", "previous_trial", "next_trial", "set_trial",
		}) do
			-- Each wrapper needs its own name for the debug-spawn exception below.
			local method_name = name
			if type(spawner[method_name]) == "function" then
				mod:hook(spawner, method_name, function(func, self, ...)
					if not Director.optional_cheats_allowed() then
						mod:echo(mod:localize("cheats_disabled"))
						return
					end
					local is_debug_spawn = method_name == "spawn_breed_at_cursor" or method_name == "spawn_selected_unit"
						or method_name == "spawn_saved_unit_one" or method_name == "spawn_saved_unit_two" or method_name == "spawn_saved_unit_three"
					if is_debug_spawn and mod._solo_warrior_run_active == true and debug_mode_enabled() then
						local previous = mod._solo_warrior_debug_spawner_spawn
						mod._solo_warrior_debug_spawner_spawn = true
						local ok, a, b, c = pcall(func, self, ...)
						mod._solo_warrior_debug_spawner_spawn = previous
						if not ok then error(a) end
						return a, b, c
					end
					return func(self, ...)
				end)
			end
		end
	end

	local camera_mod = get_mod("camera_freeflight")
	if camera_mod and not mod._freeflight_guarded then
		mod._freeflight_guarded = true
		local ok, freeflight_data = pcall(camera_mod.persistent_table, camera_mod, "freeflight_data")
		if ok then mod._freeflight_data = freeflight_data end
		if type(camera_mod.toggle_freeflight) == "function" then
			mod:hook(camera_mod, "toggle_freeflight", function(func, self, ...)
				if not Director.optional_cheats_allowed() then
					if mod._freeflight_data then mod._freeflight_data.enable_freeflight = false end
					mod:echo(mod:localize("cheats_disabled"))
					return
				end
				return func(self, ...)
			end)
		end
	end
end

function Director.apply_optional_cheat_restrictions()
	block_optional_cheats()
end

-- Solo Warrior deliberately starts with only the human player. Solo Play and
-- optional bot mods queue replacements through this spawn-manager entry point.
mod:hook(PlayerUnitSpawnManager, "_handle_initial_bot_spawning", function(func, self, ...)
	if mod._solo_warrior_no_bots then
		self._queued_bots_n = 0
		return
	end
	return func(self, ...)
end)

mod:hook(BotSpawning, "spawn_bot_character", function(func, ...)
	if mod._solo_warrior_no_bots then return end
	return func(...)
end)

-- HordePacing.update is intentionally suppressed during Solo Warrior, but the
-- stock manager's ramp-up helper assumes that update populated travel distance.
-- Skip that unrelated ambient-pacing calculation only while this mode is active.
mod:hook(PacingManager, "_update_ramp_up_frequency", function(func, self, dt, t, target_side_id)
	if not Director.active() then return func(self, dt, t, target_side_id) end
	for spawn_type in pairs(self._ramp_up_frequency_modifiers or {}) do
		self._ramp_up_frequency_modifiers[spawn_type] = 1
	end
	self._current_ramp_up_duration = nil
	self._max_ramp_up_duration = nil
end)

local function append_pool(queue, factions, kind, count)
	local candidates = {}
	for _, faction in ipairs(factions) do
		for _, breed_name in ipairs(spawned_groups[faction][kind] or {}) do
			candidates[#candidates + 1] = breed_name
		end
	end
	add_random_breeds(queue, candidates, count)
end

local function is_principal_encounter_breed(name)
	return string.find(name, "captain", 1, true) ~= nil
		or name == RISING_CAPTAIN or name == BLESSED_SPAWN
		or name == "solo_warrior_blight_herald" or name == "solo_warrior_pestilent_reaver"
		or name == MEGA_OGRYN_BREED or name == Director._prophet_of_decay_breed
		or string.find(name, "plague_ogryn", 1, true) ~= nil
		or string.find(name, "beast_of_nurgle", 1, true) ~= nil
		or string.find(name, "chaos_spawn", 1, true) ~= nil
		or string.find(name, "houndmaster", 1, true) ~= nil
end

local function shuffle(queue)
	for index = #queue, 2, -1 do
		local swap = math.random(index)
		queue[index], queue[swap] = queue[swap], queue[index]
	end
end

local function choose_wave_profile(candidates, tier)
	local total_weight = 0
	for _, profile_id in ipairs(candidates) do
		local weight = profile_id == "captains" and (Plan.captain_wave_weight[tier] or 1) or 1
		total_weight = total_weight + weight
	end
	local roll = math.random() * total_weight
	for _, profile_id in ipairs(candidates) do
		local weight = profile_id == "captains" and (Plan.captain_wave_weight[tier] or 1) or 1
		roll = roll - weight
		if roll < 0 then return profile_id end
	end
	return candidates[#candidates]
end

local function next_wave_profile(tier, mission_name)
	local profiles = Plan.eligible_wave_profiles(tier, mission_name)
	if mod._wave_profile_mission ~= mission_name then
		mod._used_wave_profiles = {}
		mod._last_wave_profile = nil
	end
	if mod._wave_profile_tier ~= tier or mod._wave_profile_mission ~= mission_name then
		mod._wave_profile_tier = tier
		mod._wave_profile_mission = mission_name
	end
	mod._used_wave_profiles = mod._used_wave_profiles or {}
	local candidates = {}
	local survival_profiles = {
		specialists = true, trappers = true, captains = true, ogryns = true, mutants = true, plague = true, fire = true,
		radio = true, ragers_gunners = true, shields = true, rotten = true, monsters = true, mega_ogryn = true,
		plague_ogryn_prime = true, beast_of_nurgle_prime = true, prophet_of_decay = true,
	}
	for _, profile in ipairs(profiles) do
		if (mod._objective_pressure_mode ~= "survival" or survival_profiles[profile.id])
			and not (mod._chaos_wastes_outside_active and profile.id == "demonic")
			and (mod._chaos_wastes_outside_active
				and (#profiles == 1 or profile.id ~= mod._last_wave_profile)
				or not mod._used_wave_profiles[profile.id]) then
			candidates[#candidates + 1] = profile.id
		end
	end
	if #candidates == 0 then return nil end
	local selected
	local prime_candidates, ordinary_candidates = {}, {}
	for _, candidate in ipairs(candidates) do
		local pool = is_prime_boss_wave(candidate) and prime_candidates or ordinary_candidates
		pool[#pool + 1] = candidate
	end
	if tier == 2 and #prime_candidates > 0 and #ordinary_candidates > 0 then
		-- Halve each Prime profile's baseline chance while redistributing the
		-- removed probability evenly across ordinary profiles. Use weighted pool
		-- totals so tier-specific Captain odds remain multiplied by their weight.
		local prime_weight, total_weight = 0, 0
		for _, profile_id in ipairs(candidates) do
			local weight = profile_id == "captains" and (Plan.captain_wave_weight[tier] or 1) or 1
			total_weight = total_weight + weight
			if is_prime_boss_wave(profile_id) then prime_weight = prime_weight + weight end
		end
		local prime_probability = 0.5 * prime_weight / total_weight
		local pool = math.random() < prime_probability and prime_candidates or ordinary_candidates
		selected = choose_wave_profile(pool, tier)
	else
		selected = choose_wave_profile(candidates, tier)
	end
	mod._last_wave_profile = selected
	mod._used_wave_profiles[selected] = true
	return selected
end

local function build_packet(pacing, stage)
	local tier = difficulty_tier()
	local mission_name = current_mission_name()
	local selected_profile = next_wave_profile(tier, mission_name)
	if not selected_profile then return nil, nil end
	-- External Expedition packet IDs are offset to avoid colliding with route
	-- stages. Scale their size by the encounter sequence, not by that ID.
	local plan_stage = mod._chaos_wastes_outside_active and stage > 100000 and stage - 100000 or stage
	local packet, wave_profile = Plan.packet(tier, plan_stage, selected_profile, mission_name)
	if mod._objective_pressure_mode == "survival" then
		for _, kind in ipairs({ "specialists", "ogryns", "mutants", "plague", "fire", "radio", "ragers", "gunners",
			"plasma_gunners", "shields", "rotten", "monsters" }) do
			packet[kind] = math.ceil((packet[kind] or 0) * 1.25)
		end
	end
	local factions = active_factions(pacing)
	local breeds = {}
	append_pool(breeds, factions, "shooter", packet.shooters)
	append_pool(breeds, factions, "armored", packet.armored)
	append_pool(breeds, factions, "specialist", packet.specialists)
	if (packet.captains or 0) > 0 then breeds[#breeds + 1] = Director._choose_captain() end
	local trapper_candidates = {}
	for _, faction in ipairs(factions) do
		for _, name in ipairs(spawned_groups[faction] and spawned_groups[faction].trapper or {}) do
			trapper_candidates[#trapper_candidates + 1] = name
		end
	end
	local trapper_count = 0
	if wave_profile == "trappers" then
		trapper_count = packet.trappers or 0
	elseif wave_profile == "specialists" then
		local other_specialist_types = 0
		for _, faction in ipairs(factions) do
			other_specialist_types = other_specialist_types + #(spawned_groups[faction] and spawned_groups[faction].specialist or {})
		end
		local per_type_average = (packet.specialists or 0) / math.max(1, other_specialist_types)
		local minimum = math.max(1, math.floor(per_type_average * 0.75))
		local maximum = math.max(minimum, math.ceil(per_type_average * 1.25))
		trapper_count = math.random(minimum, maximum)
	elseif math.random() < ({ 0.12, 0.18, 0.24 })[math.max(1, tier)] then
		trapper_count = 1
	end
	add_random_breeds(breeds, trapper_candidates, trapper_count)
	for kind, candidates in pairs(wave_breeds) do
		if (packet[kind] or 0) > 0 then
			if kind == "plague" then
				local count = packet.plague
				add_random_breeds(breeds, { candidates[1] }, math.max(1, math.floor(count * 0.4)))
				add_random_breeds(breeds, { candidates[2] }, math.max(1, count - math.floor(count * 0.4)))
			elseif kind == "rotten" then
				local count = packet.rotten
				local tox_flamers = math.max(1, math.floor(count * 0.2))
				local armor_elites = math.max(3, count - tox_flamers)
				local per_breed = math.floor(armor_elites / 3)
				local remainder = armor_elites - per_breed * 3
				for _, breed_name in ipairs({ "chaos_ogryn_executor", "renegade_berzerker", "renegade_executor" }) do
					local amount = per_breed + (remainder > 0 and 1 or 0)
					add_random_breeds(breeds, { breed_name }, amount)
					remainder = remainder - (remainder > 0 and 1 or 0)
				end
				add_random_breeds(breeds, { "cultist_flamer" }, tox_flamers)
			elseif kind == "shields" then
				local count = packet.shields
				local bulwarks = math.min(count, math.max(2, math.floor(count * 0.5)))
				add_random_breeds(breeds, { "chaos_ogryn_bulwark" }, bulwarks)
				local vanguards = { candidates[1], candidates[2] }
				if count - bulwarks >= 2 then
					add_random_breeds(breeds, { candidates[1] }, 1)
					add_random_breeds(breeds, { candidates[2] }, 1)
					add_random_breeds(breeds, vanguards, count - bulwarks - 2)
				else
					add_random_breeds(breeds, vanguards, count - bulwarks)
				end
			elseif kind == "monsters" then
				-- Prefer one of each available monstrosity before allowing repeats.
				local shuffled = {}
				for _, breed_name in ipairs(candidates) do shuffled[#shuffled + 1] = breed_name end
				shuffle(shuffled)
				local count = packet.monsters
				local unique_count = math.min(count, #shuffled)
				for index = 1, unique_count do
					add_random_breeds(breeds, { shuffled[index] }, 1)
				end
				add_random_breeds(breeds, candidates, count - unique_count)
			else
				local remaining = packet[kind]
				if #candidates > 1 then
					for _, candidate in ipairs(candidates) do
						add_random_breeds(breeds, { candidate }, 1)
						remaining = remaining - 1
					end
				end
				add_random_breeds(breeds, candidates, math.max(0, remaining))
			end
		end
	end
	add_random_breeds(breeds, { "renegade_plasma_gunner" }, packet.plasma_gunners or 0)
	if packet.bonus_monster then add_random_breeds(breeds, { packet.bonus_monster }, 1) end
	if tier == 0 and #breeds > 1 then
		local target_count = math.max(1, math.floor(#breeds / 3))
		local principal_index
		for index, breed_name in ipairs(breeds) do
			if is_principal_encounter_breed(breed_name) then principal_index = index; break end
		end
		local reduced = {}
		if principal_index then reduced[#reduced + 1] = breeds[principal_index] end
		for index, breed_name in ipairs(breeds) do
			if #reduced >= target_count then break end
			if index ~= principal_index then reduced[#reduced + 1] = breed_name end
		end
		breeds = reduced
	end
	return breeds, wave_profile, packet
end

local function retire_native_hound_call(horde_pacing, reason)
	local tracked = mod._hound_call_trickle
	if not tracked then return end
	local trickles = horde_pacing and horde_pacing._trickle_hordes or {}
	for index = #trickles, 1, -1 do
		if trickles[index] == tracked then table.remove(trickles, index) end
	end
	mod._hound_call_trickle = nil
	mod._hound_call_pending = false
	mod._hound_call_expires_at = nil
	if reason then mod:info("Retired a Solo Warrior native hound call: " .. reason) end
end

local function queue_native_hound_call(pacing)
	local horde_pacing = pacing and pacing._horde_pacing
	local hound_mutator = MutatorTemplates.mutator_chaos_hounds
	local stock_template = hound_mutator and hound_mutator.trickle_horde_templates
		and hound_mutator.trickle_horde_templates[1]
	if not horde_pacing or not horde_pacing.add_trickle_horde or not stock_template then
		return false, "Native Hunting Grounds hound pacing is unavailable"
	end
	if mod._hound_call_pending then retire_native_hound_call(horde_pacing, "superseded by a new route wave") end

	-- Reuse the game's warning, Horde composition, navigation spawn, and pack audio.
	-- The stock circumstance requires two living players, so this local one-shot
	-- copy lowers that gate and starts at this route mark instead.
	local template = table.clone(stock_template)
	template.min_players_alive = 1
	template.not_during_terror_events = false
	template.trickle_horde_travel_distance_range = { 1000000, 1000000 }
	local trickle_hordes = horde_pacing._trickle_hordes
	if not trickle_hordes then return false, "Native hound pacing has not initialized" end
	local previous_count = #trickle_hordes
	local ok, err = pcall(function() horde_pacing:add_trickle_horde(template) end)
	if not ok then return false, err end
	local trickle = trickle_hordes[previous_count + 1]
	if not trickle then return false, "Native hound call was not queued" end
	trickle.current_travel_distance = pacing:get_mission_progression()
	trickle.trickle_horde_travel_distance = 1
	trickle.next_trickle_horde_travel_distance_trigger = 1
	mod._hound_call_trickle = trickle
	mod._hound_call_pending = true
	mod._hound_call_expires_at = (mod._mission_clock or 0) + 30
	return true
end

local function choose_spawn_positions(pacing, route_reference_distance, max_forward_distance, min_forward_distance)
	local main_path = Managers.state and Managers.state.main_path
	local player = Managers.player and Managers.player:local_player_safe(1)
	local player_unit = player and player.player_unit
	if not main_path or not player_unit or not Unit.alive(player_unit) or not pacing._nav_world then
		return nil, "Player or route navigation is not ready"
	end
	if main_path.is_main_path_ready and not main_path:is_main_path_ready() then
		return nil, "Route spawn points are still loading"
	end

	local origin = Unit.world_position(player_unit, 1)
	max_forward_distance = tonumber(max_forward_distance) or 65
	min_forward_distance = tonumber(min_forward_distance) or 24
	local forward_positions, rear_positions = {}, {}
	local path = pacing._path
	local project_to_route = path and path.travel_distance_from_position
	local rotation = Unit.world_rotation(player_unit, 1)
	local player_forward = Quaternion.forward(rotation)
	for _, groups in ipairs(main_path:spawn_point_positions() or {}) do
		for _, points in ipairs(groups) do
			for _, point_box in ipairs(points) do
				local point = point_box:unbox()
				local distance = Vector3.distance(origin, point)
				if distance >= 12 and distance <= max_forward_distance then
					local altitude = GwNavQueries.triangle_from_position(pacing._nav_world, point, 1, 1)
					local point_route_distance
					if project_to_route then
						local ok, projected = pcall(project_to_route, path, point)
						if ok and type(projected) == "number" then point_route_distance = projected end
					end
					if type(altitude) == "number" then
						local position = { point.x, point.y, altitude }
						if point_route_distance then
							local route_delta = point_route_distance - route_reference_distance
							if route_delta >= min_forward_distance and route_delta <= max_forward_distance and distance >= min_forward_distance then
								forward_positions[#forward_positions + 1] = position
							elseif route_delta <= -10 and route_delta >= -28 and distance <= 30 then
								rear_positions[#rear_positions + 1] = position
							end
						elseif distance >= min_forward_distance and distance <= max_forward_distance then
							-- Stock Darktide paths do not expose route projection on every
							-- build. Keep using their authored/nav-tested spawn points and
							-- approximate ahead/behind from player facing instead of disabling waves.
							local dx, dy, dz = point.x - origin.x, point.y - origin.y, point.z - origin.z
							local facing_dot = dx * player_forward.x + dy * player_forward.y + dz * player_forward.z
							if facing_dot >= distance * 0.25 then
								forward_positions[#forward_positions + 1] = position
							elseif facing_dot <= -distance * 0.25 and distance <= 30 then
								rear_positions[#rear_positions + 1] = position
							end
						end
					end
				end
			end
		end
	end
	if #forward_positions == 0 then return nil, "No navigable spawn point " .. tostring(min_forward_distance) .. "-" .. tostring(max_forward_distance) .. " route metres ahead" end
	return { forward = forward_positions, rear = rear_positions }
end

local function choose_sand_vortex_route_position()
	local pacing = mod._pacing_manager
	if not pacing then return nil, "PacingManager is not ready" end
	local player = Managers.player and Managers.player:local_player_safe(1)
	local player_unit = player and player.player_unit
	local route_distance = mod._route_distance
	local path = pacing._path
	if player_unit and Unit.alive(player_unit) and path and path.travel_distance_from_position then
		local ok, projected = pcall(path.travel_distance_from_position, path, Unit.world_position(player_unit, 1))
		if ok and type(projected) == "number" then route_distance = projected end
	end
	if not route_distance and pacing.get_mission_progression then
		local ok, progression = pcall(pacing.get_mission_progression, pacing)
		if ok and type(progression) == "number" then route_distance = progression end
	end
	if not route_distance then return nil, "Main-path progression is not ready" end
	local groups, reason = choose_spawn_positions(pacing, route_distance, 40, 18)
	if not groups or not groups.forward or #groups.forward == 0 then
		return nil, reason or "No verified main-path spawn point ahead"
	end
	local origin = player_unit and Unit.world_position(player_unit, 1)
	local nearest, nearest_distance
	for _, candidate in ipairs(groups.forward) do
		local candidate_position = Vector3(candidate[1], candidate[2], candidate[3])
		local distance = origin and Vector3.distance_squared(origin, candidate_position) or math.huge
		if not nearest or distance < nearest_distance then
			nearest, nearest_distance = candidate_position, distance
		end
	end
	return nearest
end

-- Register after the component framework defines its global `component` helper;
-- requiring this module while Solo Warrior itself loads causes a startup failure.
mod:hook_require("scripts/components/airlock", function(Airlock)
	if Airlock._solo_warrior_airlock_hooked then return end
	Airlock._solo_warrior_airlock_hooked = true
	mod:hook(Airlock, "start_lockdown", function(func, self)
		if not Director.active() then return func(self) end
		if not self.is_server then return end
		local side = self._side
		local enemy_minions = side and side:alive_units_by_tag("enemy", "minion")
		local has_minion_without_perception = false
		if enemy_minions then
			for i = 1, enemy_minions.size do
				local blackboard = BLACKBOARDS[enemy_minions[i]]
				if not blackboard or not blackboard.perception then
					has_minion_without_perception = true
					break
				end
			end
		end
		-- Keep the exact stock implementation in the common case. Use the
		-- compatibility path only when the nil-perception unit would crash it.
		if not has_minion_without_perception then return func(self) end
		local perception_system = self._perception_system
		local unit_untargetable_id = self._unit_untargetable_id
		if not perception_system or not unit_untargetable_id or not side then return end
		local valid_player_units = side.valid_player_units
		for i = 1, #valid_player_units do
			local player_unit = valid_player_units[i]
			unit_untargetable_id[player_unit] = perception_system:set_untargetable(self, player_unit)
		end
		Managers.event:register(self, "player_unit_spawned", "_on_player_unit_spawned")
		local enemy_minions = side:alive_units_by_tag("enemy", "minion")
		local num_enemy_minions = enemy_minions.size
		local navigation_system = Managers.state.extension:system("navigation_system")
		local unit_to_navigation_extension_map = navigation_system and navigation_system:unit_to_extension_map() or {}
		local aggroed_minion_target_units = side.aggroed_minion_target_units
		for i = 1, num_enemy_minions do
			local minion_unit = enemy_minions[i]
			local blackboard = BLACKBOARDS[minion_unit]
			local perception = blackboard and blackboard.perception
			if perception and (aggroed_minion_target_units[minion_unit] or perception.aggro_state ~= "passive") then
				perception_system:register_prioritized_unit_update(minion_unit)
				local navigation_extension = unit_to_navigation_extension_map[minion_unit]
				if navigation_extension then navigation_extension:stop() end
			end
		end
	end)
end)

local function spread_demonhost_positions(groups, count)
	local player = Managers.player and Managers.player:local_player_safe(1)
	local player_unit = player and player.player_unit
	local origin = player_unit and Unit.world_position(player_unit, 1)
	local candidates = {}
	local function squared_position_distance(a, b)
		local dx, dy, dz = a[1] - b[1], a[2] - b[2], a[3] - b[3]
		return dx * dx + dy * dy + dz * dz
	end
	for _, position in ipairs(groups.forward) do
		local duplicate = false
		for _, existing in ipairs(candidates) do
			-- Collapse only effectively identical authored spawn points. Hosts can
			-- use nearby points; a wide spacing requirement must not reduce the wave.
			if squared_position_distance(position, existing) < 0.01 then duplicate = true; break end
		end
		if not duplicate then candidates[#candidates + 1] = position end
	end
	local selected = {}
	while #selected < count and #candidates > 0 do
		local best_index, best_spacing = nil, -1
		for index, candidate in ipairs(candidates) do
			local closest = math.huge
			if origin then
				local candidate_vector = Vector3(candidate[1], candidate[2], candidate[3])
				closest = Vector3.distance(origin, candidate_vector)
			end
			for _, chosen in ipairs(selected) do
				closest = math.min(closest, math.sqrt(squared_position_distance(candidate, chosen)))
			end
			if closest > best_spacing then best_index, best_spacing = index, closest end
		end
		selected[#selected + 1] = table.remove(candidates, best_index)
	end
	return selected
end

local function choose_wizard_spawn_position(position_groups, player_unit)
	local origin = Unit.world_position(player_unit, 1)
	local best_position, best_distance
	for _, position in ipairs(position_groups.forward) do
		local candidate = Vector3(position[1], position[2], position[3])
		local distance = Vector3.distance(origin, candidate)
		if distance <= 42 and (not best_distance or distance < best_distance) then
			best_position, best_distance = position, distance
		end
	end
	return best_position
end

local function queue_route_stage(pacing, stage, route_distance)
	if mod._spawn_disabled_for_mission then return true end
	mod._prepared_packets = mod._prepared_packets or {}
	local prepared = mod._prepared_packets[stage]
	local breeds, wave_profile
	if prepared then
		if prepared.exhausted then return true end
		breeds, wave_profile = prepared.breeds, prepared.profile
	else
		breeds, wave_profile = build_packet(pacing, stage)
		if not breeds then
			mod._prepared_packets[stage] = { exhausted = true }
			debug_warning("No unused wave profiles remain in this mission; skipping route mark " .. tostring(stage))
			return true
		end
		prepared = { breeds = breeds, profile = wave_profile }
		mod._prepared_packets[stage] = prepared
	end
	-- Fail closed for CWO even if a packet was prepared before its mode marker
	-- became active. Ordinary Solo Warrior retains the full profile pool.
	if mod._chaos_wastes_outside_active and wave_profile == "demonic" then
		mod._prepared_packets[stage] = nil
		return true
	end
	if not prepared.condition_breeds_added then
		local condition_id = string.lower(tostring(mod._active_special_condition_id or ""))
		if is_sniper_gauntlet_mission() and wave_profile ~= "captains" then
			-- Sniper Gauntlet's stock special pacing is unreliable in Solo Warrior.
			-- Add a small, predictable sniper contingent to each finite route packet;
			-- the spawn filter still suppresses every unrelated ambient specialist.
			for _ = 1, difficulty_tier() == 0 and 1 or 2 + difficulty_tier() do
				breeds[#breeds + 1] = "renegade_sniper"
			end
		end
		prepared.breeds = breeds
		prepared.condition_breeds_added = true
	end
	if not prepared.player_count_scaled then
		local player_count = active_human_player_count()
		local base_count = #breeds
		local support_only_scaling = wave_profile == "captains" or is_prime_boss_wave(wave_profile)
		for _ = 2, player_count do
			for index = 1, base_count do
				local breed_name = breeds[index]
				if not support_only_scaling or not is_principal_encounter_breed(breed_name) then
					breeds[#breeds + 1] = breed_name
				end
			end
		end
		prepared.breeds = breeds
		prepared.player_count_scaled = true
	end
	local position_groups
	if #breeds > 0 then
		local reason
		position_groups, reason = choose_spawn_positions(pacing, route_distance, wave_profile == "demonic" and 110 or nil)
		if reason == "Player or route navigation is not ready" or reason == "Route spawn points are still loading" then
			return false
		end
		if not position_groups then
			if mod._warned_spawn_stage ~= stage then
				debug_warning(mod:localize("no_route_spawn_points") .. ": " .. tostring(reason))
				mod._warned_spawn_stage = stage
			end
			return false
		end
		mod._warned_spawn_stage = nil
		if wave_profile == "demonic" then
			-- Let the player cross the sleeping-host field without Solo Warrior
			-- starting/repeating one of the prior combat profiles' native Hordes.
			mod._quiet_route_until = math.max(mod._quiet_route_until or 0, route_distance + 110)
			mod._pending_native_hordes = {}
			local positions = spread_demonhost_positions(position_groups, #breeds)
			if not positions or #positions == 0 then
				if mod._warned_spawn_stage ~= stage then
					debug_warning(mod:localize("no_route_spawn_points") .. ": not enough separated safe points")
					mod._warned_spawn_stage = stage
				end
				return false
			end
			if #positions < #breeds then
				if mod._warned_spawn_stage ~= stage then
					debug_warning(mod:localize("no_route_spawn_points") .. ": waiting for distinct forward points ("
						.. tostring(#positions) .. "/" .. tostring(#breeds) .. ")")
					mod._warned_spawn_stage = stage
				end
				return false
			end
			position_groups.demonhosts = positions
		end
	else
		mod._prepared_packets[stage] = nil
		debug_warning(mod:localize("no_encounter_breeds"))
		return true
	end
	local speedrun_packmaster_added = false
	-- Only ordinary Solo Warrior route marks count toward anti-speedrun.
	-- CWO event packets reuse this scheduler but must not add a Packmaster.
	if Director.active() then
		local now = mod._mission_clock or 0
		local wave_triggers = mod._route_wave_trigger_times or {}
		mod._route_wave_trigger_times = wave_triggers
		for index = #wave_triggers, 1, -1 do
			if now - wave_triggers[index] >= 100 then
				table.remove(wave_triggers, index)
			end
		end
		wave_triggers[#wave_triggers + 1] = now
		if difficulty_tier() > 0 and #wave_triggers >= 3 and Breeds.chaos_ogryn_houndmaster then
			breeds[#breeds + 1] = "chaos_ogryn_houndmaster"
			speedrun_packmaster_added = true
			prepared.breeds = breeds
		elseif #wave_triggers >= 3 and not mod._speedrun_packmaster_breed_warned then
			mod._speedrun_packmaster_breed_warned = true
			debug_warning("The stock Houndmaster breed is unavailable; anti-speedrun Packmaster could not be queued")
		end
	end
	mod._pending_breeds = mod._pending_breeds or {}
	mod._pending_native_hordes = mod._pending_native_hordes or {}
	mod._pending_wave_music = mod._pending_wave_music or {}
	local rear_eligible = {
		chaos_poxwalker = true, chaos_mutated_poxwalker = true, chaos_lesser_mutated_poxwalker = true,
		chaos_newly_infected = true, cultist_melee = true, cultist_assault = true,
		renegade_melee = true, renegade_assault = true, renegade_rifleman = true,
		cultist_gunner = true, renegade_gunner = true, renegade_plasma_gunner = true,
	}
	local rear_limit = math.min(2, math.floor(#breeds * 0.08))
	local rear_count = 0
	local principal_breeds, support_breeds = {}, {}
	for _, breed_name in ipairs(breeds) do
		local destination = is_principal_encounter_breed(breed_name) and principal_breeds or support_breeds
		destination[#destination + 1] = breed_name
	end
	shuffle(principal_breeds)
	shuffle(support_breeds)
	breeds = {}
	for _, breed_name in ipairs(principal_breeds) do breeds[#breeds + 1] = breed_name end
	for _, breed_name in ipairs(support_breeds) do breeds[#breeds + 1] = breed_name end
	local prime_boss_wave = is_prime_boss_wave(wave_profile)
	local captain_style_wave = wave_profile == "captains" or prime_boss_wave
	local phase_delay = captain_style_wave and 45 or 28
	local spawn_interval = captain_style_wave and 1.1 or 0.95
	local support_batch_size = 3
	-- Ordinary route marks start their encounter and Horde together. CWO uses
	-- the same encounter timing but leaves Expedition Horde pacing untouched.
	local start_at = mod._mission_clock or 0
	local cohort = {
		total = #breeds,
		spawned = 0,
		units = {},
		music_state = wave_profile ~= "demonic" and (wave_profile == "captains" and "boss" or "horde_high") or nil,
		prime_boss = prime_boss_wave,
	}
	if prime_boss_wave then cohort.music_state = "boss" end
	mod._wave_cohorts[stage] = cohort
	local player = Managers.player and Managers.player:local_player_safe(1)
	local wizard_position = player and player.player_unit and choose_wizard_spawn_position(position_groups, player.player_unit)
	local principal_index, support_index = 0, 0
	local latest_spawn_at = start_at
	for index, breed_name in ipairs(breeds) do
		local use_rear = rear_eligible[breed_name] and rear_count < rear_limit
			and #position_groups.rear > 0 and math.random() < 0.35
		local candidates = use_rear and position_groups.rear or position_groups.forward
		if use_rear then rear_count = rear_count + 1 end
		local position = wave_profile == "demonic" and position_groups.demonhosts[index]
			or (breed_name == "renegade_wizard" and wizard_position or nil)
		position = position or candidates[math.random(1, #candidates)]
		local spawn_at
		if wave_profile == "demonic" then
			spawn_at = start_at
		elseif is_principal_encounter_breed(breed_name) then
			principal_index = principal_index + 1
			spawn_at = start_at + (principal_index - 1) * spawn_interval
		else
			support_index = support_index + 1
			spawn_at = start_at + ((support_index - 1) % support_batch_size) * phase_delay
				+ math.floor((support_index - 1) / support_batch_size) * spawn_interval
		end
		latest_spawn_at = math.max(latest_spawn_at, spawn_at)
		mod._pending_breeds[#mod._pending_breeds + 1] = {
			breed = breed_name,
			position = { position[1], position[2], position[3] },
			spawn_at = spawn_at,
			stage = stage,
			speedrun_packmaster = speedrun_packmaster_added and breed_name == "chaos_ogryn_houndmaster" or false,
			temporary_lifetime = breed_name == "renegade_wizard" and Plan.temporary_wizard_lifetime or nil,
			rotten_armor = wave_profile == "rotten" and rotten_armor_breeds[breed_name] or false,
			weakened_monster = wave_profile == "monsters",
			mega_ogryn = wave_profile == "mega_ogryn" and breed_name == MEGA_OGRYN_BREED,
		}
	end
	-- CWO keeps the Expedition's own Horde pacing. Its explicitly requested
	-- Solo Warrior packet consists only of the breeds queued above.
	if wave_profile ~= "demonic" and not mod._chaos_wastes_outside_active then
		table.insert(mod._pending_native_hordes, 1, {
			spawn_at = start_at,
			stage = stage,
			repeats = 0,
			prime_boss = prime_boss_wave,
		max_hordes = mod._objective_pressure_mode == "work" and 1 or difficulty_tier() == 0 and 1 or nil,
		})
	end
	-- The Hunting Grounds trickle template cannot be assumed to contain the
	-- Expedition faction composition. CWO queues its hound packet directly.
	if not mod._chaos_wastes_outside_active and not prime_boss_wave
		and (wave_profile == "hounds" or is_hunting_grounds_condition(mod._active_special_condition_id)) then
		local queued, reason = queue_native_hound_call(pacing)
		if not queued and mod._warned_hound_call_stage ~= stage then
			mod._warned_hound_call_stage = stage
			debug_warning("Could not queue native Hunting Grounds hound call: " .. tostring(reason))
		end
	end
	local scheduled_duration
	if captain_style_wave then
		scheduled_duration = latest_spawn_at - start_at + 2
	elseif wave_profile == "demonic" then
		scheduled_duration = #breeds * 0.75 + 2
	else
		scheduled_duration = 2 * phase_delay + math.ceil(#support_breeds / support_batch_size) * spawn_interval + 12
	end
	if wave_profile ~= "demonic" then
		mod._pending_wave_music[#mod._pending_wave_music + 1] = {
			spawn_at = start_at,
			end_at = start_at + scheduled_duration,
			state = (wave_profile == "captains" or prime_boss_wave) and "boss" or "horde_high",
		}
	end
	mod._wave_schedule_end = math.max(mod._wave_schedule_end or 0, start_at + scheduled_duration)
	table.sort(mod._pending_breeds, function(a, b)
		if a.spawn_at == b.spawn_at then
			return is_principal_encounter_breed(a.breed) and not is_principal_encounter_breed(b.breed)
		end
		return a.spawn_at < b.spawn_at
	end)
	mod._prepared_packets[stage] = nil
	if mod:get("show_progress_debug") then
		if mod._chaos_wastes_outside_active then
			mod:echo(string.format("Chaos Wastes Outside: Solo Warrior wave %d — %s; %d enemies queued, no additional Horde",
				stage - 100000, mod:localize("wave_" .. wave_profile), #breeds))
		else
			local wave_detail = wave_profile == "demonic" and "dormant Torment Daemonhosts, no Horde"
				or (wave_profile == "captains" and "single captain + native Horde"
					or (prime_boss_wave and "Prime boss + limited native Horde"
						or (wave_profile == "monsters" and "weakened monstrosities + native Horde" or "native Horde")))
			local speedrun_detail = speedrun_packmaster_added and " + 1 Packmaster (speedrun)" or ""
			mod:echo(string.format("Solo Warrior: route mark %02d at %.0f m — %s wave + %s%s, %d queued (%d rear)", stage, route_distance, mod:localize("wave_" .. wave_profile), wave_detail, speedrun_detail, #breeds, rear_count))
		end
		if speedrun_packmaster_added then
			mod:echo(mod:localize("speedrun_packmaster_notice"))
		end
	end
	return true
end

-- Narrow additive API for Chaos Wastes Outside. It reuses Solo Warrior's
-- validated route spawn pipeline without requesting a Horde in Expedition.
-- Ordinary route scheduling never calls this entry.
function Director.request_finite_encounter(max_hordes)
	if not Director.wave_runtime_active() and not Director.active() then
		return false, "Chaos Wastes Outside is not the active Solo Warrior run"
	end
	if not Director.solo_warrior_waves_enabled() then
		return false, "Baby difficulty disables Solo Warrior waves"
	end
	local pacing = mod._pacing_manager
	if not pacing or type(pacing.get_mission_progression) ~= "function" then
		return false, "Expedition route pacing is not ready"
	end
	local ok, route_distance = pcall(pacing.get_mission_progression, pacing)
	if not ok or type(route_distance) ~= "number" then
		return false, "Expedition route position is unavailable"
	end
	mod._external_encounter_seq = (mod._external_encounter_seq or 0) + 1
	local stage = 100000 + mod._external_encounter_seq
	local queued, reason = queue_route_stage(pacing, stage, route_distance)
	if not queued then return false, reason or "Encounter is waiting for validated route spawn points" end
	if Director.wave_runtime_active() then
		if mod._wave_cohorts and mod._wave_cohorts[stage] then return true end
		return false, "The selected encounter profile did not create a wave"
	end
	for _, job in ipairs(mod._pending_native_hordes or {}) do
		if job.stage == stage then
			job.max_hordes = math.max(1, math.min(3, tonumber(max_hordes) or 3))
			job.repeats = 0
			return true
		end
	end
	return false, "The selected encounter profile did not create a Horde"
end

-- Route the selected breed through the stock monster-override setup. The
-- SpecialsPacing slot then carries the native weakened flag and health config,
-- and its own spawn routine creates the minion at a valid main-path position.
if not SpecialsPacing._solo_warrior_weakened_monster_hooks then
	SpecialsPacing._solo_warrior_weakened_monster_hooks = true
	mod:hook(SpecialsPacing, "_setup_specials_slot", function(func, self, slots, slot, template, timer_modifier, breed_name, spawn_timer, injected, ...)
		slot._solo_warrior_monster_stage = nil
		slot._solo_warrior_monster_counted = nil
		slot._solo_warrior_portal_spawn_position = nil
		slot._solo_warrior_portal_section = nil
		slot._solo_warrior_portal_daemonhost = nil
		local request = mod._weakened_monster_injection
		if request and request.pacing == self and injected and breed_name == request.breed then
			local result = func(self, slots, slot, template, timer_modifier, nil, spawn_timer, injected, ...)
			if slot.monster_breed_override == true and slot.breed_name == request.breed
				and math.abs((slot.optional_health_modifier or 1) - 0.4) < 0.001 then
				slot._solo_warrior_monster_stage = request.stage
				if request.portal_position then
					slot._solo_warrior_portal_spawn_position = request.portal_position
					slot._solo_warrior_portal_section = request.portal_section
					slot._solo_warrior_portal_daemonhost = request.portal_daemonhost == true
				end
				request.confirmed = true
			end
			return result
		end
		return func(self, slots, slot, template, timer_modifier, breed_name, spawn_timer, injected, ...)
	end)
	mod:hook(SpecialsPacing, "_on_special_spawned", function(func, self, slot, spawned_unit, ...)
		local stage = slot and slot._solo_warrior_monster_stage
		local result = func(self, slot, spawned_unit, ...)
		local cohort = stage and mod._wave_cohorts and mod._wave_cohorts[stage]
		if cohort and spawned_unit and not slot._solo_warrior_monster_counted then
			slot._solo_warrior_monster_counted = true
			cohort.spawned = cohort.spawned + 1
			cohort.units[#cohort.units + 1] = spawned_unit
		end
		return result
	end)
	mod:hook(SpecialsPacing, "_spawn_special", function(func, self, slot, side_id, target_side_id, ...)
		local previous = self._solo_warrior_portal_spawn_position
		local previous_daemonhost = mod._solo_warrior_portal_daemonhost_spawn
		self._solo_warrior_portal_spawn_position = slot and slot._solo_warrior_portal_spawn_position
		mod._solo_warrior_portal_daemonhost_spawn = slot and slot._solo_warrior_portal_daemonhost
		local ok, a, b, c, d = pcall(func, self, slot, side_id, target_side_id, ...)
		self._solo_warrior_portal_spawn_position = previous
		mod._solo_warrior_portal_daemonhost_spawn = previous_daemonhost
		if not ok then error(a) end
		return a, b, c, d
	end)
	mod:hook(SpecialsPacing, "_find_spawn_position", function(func, self, side_id, breed_name, target_side_id, ...)
		local position = self._solo_warrior_portal_spawn_position
		if position then
			local extension = Managers.state and Managers.state.extension
			local side_system = extension and extension:system("side_system")
			local side = side_system and side_system:get_side(target_side_id)
			for _, player_unit in ipairs(side and side.valid_player_units or {}) do
				if ALIVE[player_unit] then return Vector3(position[1], position[2], position[3]), player_unit end
			end
		end
		return func(self, side_id, breed_name, target_side_id, ...)
	end)
end

local function spawn_one(pacing)
	local queue = mod._pending_breeds
	if not queue or #queue == 0 then return end
	if (queue[1].spawn_at or 0) > (mod._mission_clock or 0) then return end
	local player = Managers.player and Managers.player:local_player_safe(1)
	if not player or not player.player_unit or not Unit.alive(player.player_unit) then return end
	local item = queue[1]
	local position = item.position
	local function finite_number(value)
		return type(value) == "number" and value == value and value > -math.huge and value < math.huge
	end
	if type(position) ~= "table" or not finite_number(position[1])
		or not finite_number(position[2]) or not finite_number(position[3]) then
		table.remove(queue, 1)
		local cohort = item.stage and mod._wave_cohorts and mod._wave_cohorts[item.stage]
		if cohort then cohort.spawned = cohort.spawned + 1 end
		debug_warning("Discarded a Solo Warrior route spawn with an invalid position: " .. tostring(item.breed))
		return
	end
	if item.weakened_monster then
		local specials = pacing and pacing._specials_pacing
		if not specials or type(specials.try_inject_special) ~= "function"
			or type(specials.set_monster_spawn_config) ~= "function" then
			item.spawn_at = (mod._mission_clock or 0) + 2
			if not mod._weakened_monster_unavailable_warned then
				mod._weakened_monster_unavailable_warned = true
				debug_warning("Stock SpecialsPacing is unavailable for the Solo Warrior weakened-monster wave")
			end
			return
		end
		for _, slot in ipairs(specials._specials_slots or {}) do
			if slot._solo_warrior_monster_stage == item.stage and not slot.spawned then
				item.spawn_at = (mod._mission_clock or 0) + 1
				return
			end
			if item.portal_section and slot._solo_warrior_portal_section == item.portal_section and not slot.spawned then
				item.spawn_at = (mod._mission_clock or 0) + 1
				return
			end
		end

		local previous_config = specials._monster_spawn_config
		local previous_cooldown = specials._max_monster_duration
		local spawn_config = {
			chance_to_spawn_monster = 1,
			max_monsters = 99,
			breeds = { item.breed },
			health_modifiers = { [item.breed] = 0.4 },
		}
		local request = { pacing = specials, breed = item.breed, stage = item.stage,
			portal_position = item.portal_position, portal_section = item.portal_section,
			portal_daemonhost = item.portal_daemonhost }
		local previous_request = mod._weakened_monster_injection
		local inject_ok, injected = pcall(function()
			specials:set_monster_spawn_config(spawn_config)
			specials._max_monster_duration = nil
			mod._weakened_monster_injection = request
			return pacing:try_inject_special(item.breed, "ahead", player.player_unit, nil, true)
		end)
		mod._weakened_monster_injection = previous_request
		local restored, restore_error = pcall(function()
			specials:set_monster_spawn_config(previous_config)
			specials._max_monster_duration = previous_cooldown
		end)
		if not restored then
			debug_error("Could not restore stock monster pacing after a Solo Warrior wave: " .. tostring(restore_error))
			mod._spawn_disabled_for_mission = true
			return
		end
		if not inject_ok or not injected or not request.confirmed then
			item.spawn_at = (mod._mission_clock or 0) + 1
			if not inject_ok and not mod._weakened_monster_injection_warned then
				mod._weakened_monster_injection_warned = true
				debug_warning("Could not inject a stock weakened monstrosity: " .. tostring(injected))
			elseif injected and not request.confirmed and not mod._weakened_monster_slot_warned then
				mod._weakened_monster_slot_warned = true
				debug_warning("Stock SpecialsPacing did not mark the injected monstrosity as a weakened override")
			end
			return
		end
		table.remove(queue, 1)
		return
	end

	local minion_spawn = Managers.state and Managers.state.minion_spawn
	if not minion_spawn then return end
	table.remove(queue, 1)
	local position = Vector3(unpack(item.position))
	local rotation = Quaternion.identity()
	local is_havoc_twin = item.breed == "renegade_twin_captain" or item.breed == "renegade_twin_captain_two"
		or item.breed == "solo_warrior_blight_herald" or item.breed == "solo_warrior_pestilent_reaver"
	if item.breed == "renegade_wizard" then
		local player_position = Unit.world_position(player.player_unit, 1)
		local direction = player_position - position
		direction.z = 0
		if Vector3.length_squared(direction) > 0.001 then rotation = Quaternion.look(Vector3.normalize(direction)) end
	end
	local passive_demonhost = item.breed == "chaos_daemonhost_torment"
	local parameters = {
		optional_aggro_state = passive_demonhost and "passive" or "aggroed",
		spawn_source = "Solo Warrior route packet",
	}
	-- Havoc twin breeds use a shield template that starts depleted. Havoc's
	-- encounter setup reactivates it; direct Solo Warrior spawns need the same
	-- supported minion-spawn initialization flag to enable their void shields.
	if is_havoc_twin then parameters.optional_init_toughness = true end
	if not passive_demonhost then parameters.optional_target_unit = player.player_unit end
	local ok, spawned_or_error = pcall(function()
		return minion_spawn:spawn_minion(item.breed, position, rotation, 2, parameters)
	end)
	if not ok then
		mod._pending_breeds = {}
		mod._spawn_disabled_for_mission = true
		debug_error("Solo Warrior stopped spawning for this mission after " .. tostring(item.breed) .. " failed: " .. tostring(spawned_or_error))
	elseif not spawned_or_error then
		mod._pending_breeds = {}
		mod._spawn_disabled_for_mission = true
		debug_warning("Solo Warrior stopped spawning for this mission: spawn returned no unit for " .. tostring(item.breed))
	else
		if item.speedrun_packmaster then
			mod._speedrun_packmasters = mod._speedrun_packmasters or {}
			mod._speedrun_packmasters[spawned_or_error] = player.player_unit
		end
		if item.mega_ogryn then
			mod._mega_ogryn_units = mod._mega_ogryn_units or {}
			mod._mega_ogryn_units[spawned_or_error] = item.stage
		end
		if item.rotten_armor then
			local buff_extension = ScriptUnit.has_extension(spawned_or_error, "buff_system")
			if buff_extension and buff_extension.add_externally_controlled_buff then
				local buff_ok, buff_error = pcall(function()
					if not buff_extension:has_buff_using_buff_template("mutator_rotten_armor") then
						buff_extension:add_externally_controlled_buff("mutator_rotten_armor", Managers.time:time("gameplay"))
					end
				end)
				if not buff_ok and not mod._rotten_armor_warned then
					mod._rotten_armor_warned = true
					debug_warning("Could not apply Rotten Armor to Solo Warrior wave enemies: " .. tostring(buff_error))
				end
			end
		end
		local cohort = item.stage and mod._wave_cohorts and mod._wave_cohorts[item.stage]
		if cohort then
			cohort.spawned = cohort.spawned + 1
			cohort.units[#cohort.units + 1] = spawned_or_error
		end
		if item.temporary_lifetime then
			mod._temporary_minions = mod._temporary_minions or {}
			mod._temporary_minions[#mod._temporary_minions + 1] = {
				unit = spawned_or_error,
				despawn_at = (mod._mission_clock or 0) + item.temporary_lifetime,
			}
		end
	end
end

mod._queue_cwo_portal_weakened_monster = function(breed, position, section)
	if not Director.wave_runtime_active() or type(position) ~= "table" or #position < 3
		or not Breeds[breed] or not Breeds[breed].tags or not Breeds[breed].tags.monster then return false end
	mod._pending_breeds = mod._pending_breeds or {}
	mod._cwo_portal_spawn_seq = (mod._cwo_portal_spawn_seq or 0) + 1
	local now = tonumber(mod._mission_clock) or 0
	mod._pending_breeds[#mod._pending_breeds + 1] = {
		breed = breed,
		spawn_at = now,
		position = { position[1], position[2], position[3] },
		portal_position = { position[1], position[2], position[3] },
		portal_section = section,
		portal_ritual_section = section,
		portal_daemonhost = breed == "chaos_daemonhost",
		weakened_monster = true,
		stage = "cwo_portal_" .. tostring(mod._cwo_portal_spawn_seq),
	}
	table.sort(mod._pending_breeds, function(a, b) return (a.spawn_at or 0) < (b.spawn_at or 0) end)
	return true
end

-- The portal finale queues exactly one existing Prime boss at its validated
-- center point through the same minion-spawn path as other Solo Warrior waves.
mod._queue_cwo_portal_prime_boss = function(position, section)
	if not Director.wave_runtime_active() or not mod._chaos_wastes_outside_active
		or type(position) ~= "table" or #position < 3 or type(section) ~= "number" then return false end
	for index = 1, 3 do
		local value = position[index]
		if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then return false end
	end
	mod._cwo_portal_prime_queued_sections = mod._cwo_portal_prime_queued_sections or {}
	if mod._cwo_portal_prime_queued_sections[section] then return true end
	mod._pending_breeds = mod._pending_breeds or {}
	for _, item in ipairs(mod._pending_breeds) do
		if item.portal_ritual_prime_section == section then
			mod._cwo_portal_prime_queued_sections[section] = true
			return true
		end
	end
	local choices = { MEGA_OGRYN_BREED, PLAGUE_OGRYN_PRIME_BREED,
		BEAST_OF_NURGLE_PRIME_BREED, Director._prophet_of_decay_breed }
	local available = {}
	for _, breed_name in ipairs(choices) do
		local breed = Breeds[breed_name]
		if prime_boss_display_names[breed_name] and breed and breed.base_unit
			and Application.can_get_resource("unit", breed.base_unit) then
			available[#available + 1] = breed_name
		end
	end
	if #available == 0 then return false end
	local breed_name = available[math.random(1, #available)]
	mod._cwo_portal_prime_seq = (mod._cwo_portal_prime_seq or 0) + 1
	local stage = "cwo_portal_prime_" .. tostring(section) .. "_" .. tostring(mod._cwo_portal_prime_seq)
	mod._pending_breeds[#mod._pending_breeds + 1] = {
		breed = breed_name,
		spawn_at = tonumber(mod._mission_clock) or 0,
		position = { position[1], position[2], position[3] },
		stage = stage,
		portal_ritual_prime_section = section,
		portal_ritual_prime_boss = true,
	}
	mod._cwo_portal_prime_queued_sections[section] = true
	table.sort(mod._pending_breeds, function(a, b) return (a.spawn_at or 0) < (b.spawn_at or 0) end)
	mod:info("Queued CWO portal Prime boss " .. breed_name .. " at ritual center in section " .. tostring(section))
	return true, breed_name
end

Director.update_custom_boss_voice = function(now)
	local voices = mod._custom_boss_voice_units
	if not voices then return end
	for unit, state in pairs(voices) do
		if not ALIVE[unit] then
			voices[unit] = nil
		elseif now >= (state.next_at or 0) then
			local dialogue = ScriptUnit.has_extension(unit, "dialogue_system")
			if dialogue then
				local ok, err = pcall(function()
					local vo = require("scripts/utilities/vo")
					if state.initial_kind == "spawn" then
						vo.enemy_spawn_vo_event(unit, state.initial_event)
					else
						vo.enemy_generic_vo_event(unit, state.initial_event or state.event, state.parent)
					end
				end)
				if not ok and not mod._custom_boss_voice_event_warned then
					mod._custom_boss_voice_event_warned = true
					debug_warning("Custom boss voice event failed: " .. tostring(err))
				end
			elseif not mod._custom_boss_dialogue_missing_warned then
				mod._custom_boss_dialogue_missing_warned = true
				debug_warning("A custom Solo Warrior boss has no dialogue extension; stock VO cannot play")
			end
			state.initial_event = nil
			state.initial_kind = nil
			state.next_at = now + math.random(25, 35)
		end
	end
end

local function cohort_alive_count(cohort)
	local alive = 0
	for _, unit in ipairs(cohort and cohort.units or {}) do
		if HEALTH_ALIVE[unit] then alive = alive + 1 end
	end
	return alive
end

local function spawn_plague_ogryn_prime_gas(unit)
	local blackboard = BLACKBOARDS[unit]
	local spawn_component = blackboard and blackboard.spawn
	local nav_manager = Managers.state and Managers.state.nav_mesh
	local nav_world = nav_manager and nav_manager.nav_world and nav_manager:nav_world()
	local position = POSITION_LOOKUP[unit] or Unit.world_position(unit, 1)
	if not spawn_component or not nav_world or not position then
		if not mod._plague_ogryn_prime_gas_warning then
			mod._plague_ogryn_prime_gas_warning = true
			debug_warning("Plague Ogryn Prime could not create its gas cloud: world or navigation data unavailable")
		end
		return
	end
	local ok, err = pcall(function()
		local ground_position = NavQueries.position_on_mesh_with_outside_position(nav_world, nil, position, 1, 1, 1)
			or position
		local gas_template = LiquidAreaTemplates.cultist_grenadier_gas
		LiquidArea.try_create(ground_position, Vector3.up(), nav_world, gas_template, unit, gas_template.max_liquid)
	end)
	if not ok and not mod._plague_ogryn_prime_gas_warning then
		mod._plague_ogryn_prime_gas_warning = true
		debug_warning("Plague Ogryn Prime could not create its Tox Bomber gas cloud: " .. tostring(err))
	end
end

local function spawn_beast_of_nurgle_prime_flies(unit, count)
	local minion_spawn = Managers.state and Managers.state.minion_spawn
	local nav_manager = Managers.state and Managers.state.nav_mesh
	local nav_world = nav_manager and nav_manager.nav_world and nav_manager:nav_world()
	local fly_breed = Breeds.nurgle_flies
	local player = Managers.player and Managers.player:local_player_safe(1)
	local player_unit = player and player.player_unit
	if not minion_spawn or not nav_world or not fly_breed or not fly_breed.base_unit
		or not Application.can_get_resource("unit", fly_breed.base_unit) then
		if not mod._beast_of_nurgle_prime_flies_warning then
			mod._beast_of_nurgle_prime_flies_warning = true
			debug_warning("Prophet of Decay could not release Nurgle Flies: spawn or navigation data unavailable")
		end
		return false
	end

	local mouth_position = POSITION_LOOKUP[unit] or Unit.world_position(unit, 1)
	local ok, node_position = pcall(function()
		local head_node = Unit.node(unit, "j_head")
		if head_node and head_node > 0 then
			return Unit.world_position(unit, head_node, 1)
		end
	end)
	if ok and node_position then mouth_position = node_position end
	if not mouth_position then return false end

	local forward = Quaternion.forward(Unit.world_rotation(unit, 1))
	local right = Vector3(-forward.y, forward.x, 0)
	local fly_offsets = {
		forward * 1.25 - Vector3(0, 0, 2),
		forward * 2 + right * 0.9 - Vector3(0, 0, 2),
		forward * 2 - right * 0.9 - Vector3(0, 0, 2),
	}
	local spawned_any = false
	for index, offset in ipairs(fly_offsets) do
		if index > (count or #fly_offsets) then break end
		local target_position = mouth_position + offset
		local query_ok, spawn_position = pcall(function()
			return NavQueries.position_on_mesh_with_outside_position(nav_world, nil, target_position, 2, 2, 3)
		end)
		if query_ok and spawn_position then
			local parameters = {
				optional_aggro_state = "aggroed",
				optional_target_unit = player_unit,
				spawn_source = "Solo Warrior Beast of Nurgle Prime vomit",
			}
			local spawn_ok, spawned = pcall(function()
				return minion_spawn:spawn_minion("nurgle_flies", spawn_position, Quaternion.identity(), 2, parameters)
			end)
			if spawn_ok and spawned then spawned_any = true end
		end
	end
	if not spawned_any and not mod._beast_of_nurgle_prime_flies_warning then
		mod._beast_of_nurgle_prime_flies_warning = true
		debug_warning("Prophet of Decay released no Nurgle Flies because no safe spawn point was found")
	end
	return spawned_any
end

local RISING_LIGHTNING_UNIT = "content/fx/units/environment/expeditions/wastes/vfx_lightning_strike_ground_large_01"
local function rising_manual_spawn_active()
	return mod:is_enabled() and SoloPlay and SoloPlay.is_enabled and SoloPlay:is_enabled()
		and not mod._solo_warrior_run_active and current_mission_name() ~= nil
end

local function rising_boss_active()
	return Director.active() or Director.wave_runtime_active() or rising_manual_spawn_active()
end

local function ensure_rising_lightning_assets()
	local state = mod._rising_lightning_package_state
	if not state then
		state = {}
		mod._rising_lightning_package_state = state
	end
	if state.failed then return false end
	local packages = Managers.package
	if not packages then return false end
	if not state.requested then
		local package_name = "packages/game_mode/expedition"
		local check_ok, already_loaded = false, false
		if packages.has_loaded then
			check_ok, already_loaded = pcall(packages.has_loaded, packages, package_name)
		end
		if check_ok and already_loaded then
			state.loaded = true
		else
			state.requested = true
			local ok, package_id = pcall(packages.load, packages, package_name,
				"SoloWarrior_RisingChampion", function() state.loaded = true end, true)
			if not ok or not package_id then
				state.failed = true
				debug_warning("Rising Champion lightning package could not load: " .. tostring(package_id))
				return false
			end
			state.package_id = package_id
		end
	end
	if not state.loaded then return false end
	local ok, available = pcall(Application.can_get_resource, "unit", RISING_LIGHTNING_UNIT)
	return ok and available == true and ExplosionTemplates.lightning_strike_impact ~= nil
end

local function rising_lightning_strike(unit, now)
	local blackboard = BLACKBOARDS[unit]
	local spawn = blackboard and blackboard.spawn
	local position = POSITION_LOOKUP[unit]
	if not spawn or not position then return false end
	local world, physics_world = spawn.world, spawn.physics_world
	local visual = World.spawn_unit_ex(world, RISING_LIGHTNING_UNIT, nil, position)
	mod._rising_lightning_units = mod._rising_lightning_units or {}
	mod._rising_lightning_units[#mod._rising_lightning_units + 1] = { unit = visual, delete_at = now + 2 }
	Explosion.create_explosion(world, physics_world, position, Quaternion.identity(), visual,
		ExplosionTemplates.lightning_strike_impact, 1000, 1,
		AttackSettings.attack_types.explosion,
		nil, nil, nil, nil, nil, nil, nil, nil, true)
	local fx = Managers.state.extension and Managers.state.extension:system("fx_system")
	if fx then fx:trigger_wwise_event("wwise/events/world/play_lightning_storm_strike", position) end
	return true
end

local function append_rising_replacement_to_cohort(old_unit, replacement)
	for _, cohort in pairs(mod._wave_cohorts or {}) do
		for _, tracked in ipairs(cohort.units or {}) do
			if tracked == old_unit then
				cohort.units[#cohort.units + 1] = replacement
				return
			end
		end
	end
end

function Director._start_maul_flame_particles(unit, slot_name, state, visual_override, world_override)
	local spawn = BLACKBOARDS[unit] and BLACKBOARDS[unit].spawn
	local visual = visual_override or ScriptUnit.has_extension(unit, "visual_loadout_system")
	local weapon_item = visual and visual:slot_item(slot_name)
	local world = world_override or spawn and spawn.world
	if not world then return false, "spawn world unavailable" end
	if not weapon_item then return false, "power-maul slot unavailable" end
	local attachment, node = Director._minion_visual_loadout.attachment_unit_and_node_from_node_name(
		weapon_item, "fx_impact_01", false)
	if not attachment or not node then return false, "power-maul impact node unavailable" end
	state.visual_world = world
	state.weapon_particle_ids = {}
	local flame = "content/fx/particles/enemies/cultist_flamer/cultist_flamer_fuse_loop"
	local candidates = { flame, "content/fx/particles/enemies/buff_stimmed" }
	local tilt = math.pi / 10
	local directions = {
		{ 0, 0 }, { tilt, 0 }, { 0, tilt }, { -tilt, 0 }, { 0, -tilt },
	}
	for _, direction in ipairs(directions) do
		local rotation = Quaternion.from_euler_angles_xyz(direction[1], direction[2], 0)
		local relative_pose = Matrix4x4.from_quaternion_position(rotation, Vector3.zero())
		for _, particle in ipairs(candidates) do
			local created, id = pcall(World.create_particles, world, particle, Unit.world_position(attachment, node))
			if created and id then
				local linked = pcall(World.link_particles, world, id, attachment, node, relative_pose, "stop")
				if linked then
					state.weapon_particle_ids[#state.weapon_particle_ids + 1] = id
					if particle == "content/fx/particles/enemies/buff_stimmed" then
						local green = Vector3(0, 0.75, 0.005)
						pcall(World.set_particles_material_vector3, world, id, "nurgle_smoke", "lerp_color_a", green)
						pcall(World.set_particles_material_vector3, world, id, "nurgle_smoke", "lerp_color_b", green)
					end
					break
				end
				pcall(World.stop_spawning_particles, world, id)
			end
		end
	end
	pcall(Unit.set_scalar_for_materials, attachment, "emissive_multiplier", 6, true)
	if #state.weapon_particle_ids == 0 then return false, "flamer particle resource unavailable" end
	return true
end

function Director._start_rising_visuals(unit, state)
	local spawn = BLACKBOARDS[unit] and BLACKBOARDS[unit].spawn
	local fx = Managers.state and Managers.state.extension
	fx = fx and fx:system("fx_system")
	local visual = ScriptUnit.has_extension(unit, "visual_loadout_system")
	if not spawn or not fx or not visual then return end
	local maul = visual:slot_item("slot_powermaul")
	local template = Director._effect_templates.green_stimmed
	if template then
		local ok, effect_id = pcall(fx.start_template_effect, fx, template, unit)
		if ok then
			state.visual_effect_id = effect_id
			local green = Vector3(0.025, 0.28, 0.015)
			pcall(Unit.set_vector3_for_materials, unit, "stimmed_color", green, true)
		end
	end
	if mod._rising_champions and mod._rising_champions[unit] and maul then
		Director._start_maul_flame_particles(unit, "slot_powermaul", state, visual, spawn.world)
	end
end

local function finish_rising_champion(unit, state)
	if not HEALTH_ALIVE[unit] then return end
	local health = ScriptUnit.has_extension(unit, "health_system")
	local behavior = ScriptUnit.has_extension(unit, "behavior_system")
	if state.outcome == "spawn" then
		local spawn_manager = Managers.state and Managers.state.minion_spawn
		local position = POSITION_LOOKUP[unit]
		local replacement_breed = BLESSED_SPAWN
		if spawn_manager and position then
			local pacing = mod._pacing_manager or Managers.state and Managers.state.pacing
			local nav_world = pacing and pacing._nav_world
			local nav_position = nav_world and NavQueries.position_on_mesh_with_outside_position(
				nav_world, nil, position, 1, 1, 1)
			local rotation = Unit.local_rotation(unit, 1)
			local player = Managers.player and Managers.player:local_player_safe(1)
			local target = player and player.player_unit
			local ok, replacement = false, nil
			if nav_position then
				ok, replacement = pcall(spawn_manager.spawn_minion, spawn_manager, replacement_breed,
					nav_position, rotation, 2, { optional_aggro_state = "aggroed", optional_target_unit = target,
						optional_mission_objective_id = state.scripted_objective_id,
						spawn_source = "Solo Warrior Rising Champion transformation" })
			end
			if ok and replacement then
				Director._mark_blessed_champion(replacement, state.name_key)
				if state.scripted_objective_id then
					mod._scripted_blessed_spawns = mod._scripted_blessed_spawns or {}
					mod._scripted_blessed_spawns[state.scripted_objective_id] = replacement
				end
				local removed = pcall(spawn_manager.despawn_minion, spawn_manager, unit)
				if removed then
					append_rising_replacement_to_cohort(unit, replacement)
					mod._rising_champions[unit] = nil
					return
				end
				pcall(spawn_manager.despawn_minion, spawn_manager, replacement)
				if mod._blessed_spawn_name_keys then mod._blessed_spawn_name_keys[replacement] = nil end
				if state.scripted_objective_id and mod._scripted_blessed_spawns then
					mod._scripted_blessed_spawns[state.scripted_objective_id] = nil
				end
			end
			debug_warning("Rising Champion Chaos Spawn replacement failed; retaining the captain")
		end
	end
	local scale_ok, scale_error = pcall(Unit.set_local_scale, unit, 1, Vector3(1.5, 1.5, 1.5))
	if not scale_ok then debug_warning("Rising Champion scale failed: " .. tostring(scale_error)) end
	if health and health.set_invulnerable then health:set_invulnerable(false) end
	if behavior and behavior.set_brain_enabled then behavior:set_brain_enabled(true) end
	if health and health.set_health_instant and health.max_health then
		health:set_health_instant(health:max_health())
	end
	state.phase = "empowered"
	Director._mark_blessed_champion(unit, state.name_key, "loc_breed_display_name_blessed_champion")
	local visuals_ok, visuals_err = pcall(Director._start_rising_visuals, unit, state)
	if not visuals_ok then debug_warning("Blessed Champion visual effect unavailable: " .. tostring(visuals_err)) end
end

local function update_rising_champions(now)
	for index = #(mod._rising_lightning_units or {}), 1, -1 do
		local entry = mod._rising_lightning_units[index]
		if now >= entry.delete_at then
			if Unit.alive(entry.unit) and Managers.state and Managers.state.unit_spawner then
				pcall(Managers.state.unit_spawner.mark_for_deletion, Managers.state.unit_spawner, entry.unit)
			end
			table.remove(mod._rising_lightning_units, index)
		end
	end
	for unit, state in pairs(mod._rising_champions or {}) do
		if not HEALTH_ALIVE[unit] then
			Director._stop_rising_visuals(state)
			mod._rising_champions[unit] = nil
		elseif state.phase == "normal" then
			if not state.name_key then
				local boss = ScriptUnit.has_extension(unit, "boss_system")
				state.name_key = boss and (boss._display_name or boss:display_name())
			end
			local health = ScriptUnit.has_extension(unit, "health_system")
			if health and health.current_health_percent and health:current_health_percent() <= 0.5 then
				state.phase = "charging"
				state.started_at = now
				state.outcome = math.random() < 0.5 and "empowered" or "spawn"
				local behavior = ScriptUnit.has_extension(unit, "behavior_system")
				local animation = ScriptUnit.has_extension(unit, "animation_system")
				if behavior and behavior.set_brain_enabled then
					pcall(behavior.set_brain_enabled, behavior, false)
				end
				if health.set_invulnerable then pcall(health.set_invulnerable, health, true) end
				if animation and animation.anim_event then
					local played, err = pcall(animation.anim_event, animation, "force_shield_knockback")
					if not played then debug_warning("Rising Champion shield animation unavailable: " .. tostring(err)) end
				end
			end
		elseif state.phase == "charging" then
			local finish_now = false
			if not state.strike_attempted and ensure_rising_lightning_assets() then
				local ok, result = pcall(rising_lightning_strike, unit, now)
				state.strike_attempted = true
				finish_now = ok and result == true
				if not finish_now then debug_warning("Rising Champion lightning failed: " .. tostring(result)) end
			elseif now - state.started_at >= 5 then
				debug_warning("Rising Champion lightning resource timed out")
				finish_now = true
			end
			if finish_now then
				local ok, err = pcall(finish_rising_champion, unit, state)
				if not ok then
					debug_warning("Rising Champion transformation failed: " .. tostring(err))
					local health = ScriptUnit.has_extension(unit, "health_system")
					local behavior = ScriptUnit.has_extension(unit, "behavior_system")
					if health and health.set_invulnerable then pcall(health.set_invulnerable, health, false) end
					if behavior and behavior.set_brain_enabled then pcall(behavior.set_brain_enabled, behavior, true) end
					state.phase = "empowered"
					Director._mark_blessed_champion(unit, state.name_key, "loc_breed_display_name_blessed_champion")
				end
			end
		end
	end
end

-- The behavior brain exposes the active BT action name. Spawn one small
-- Nurgle Fly group only when this cloned breed enters its vomit action; the
-- transition check and cooldown prevent repeated spawns during one animation.
if not MinionBehaviorExtension._solo_warrior_beast_of_nurgle_prime_vomit_hooked then
	MinionBehaviorExtension._solo_warrior_beast_of_nurgle_prime_vomit_hooked = true
	mod:hook(MinionBehaviorExtension, "staggered_update_brain", function(func, self, cumulative_dt, t, ...)
		local result = func(self, cumulative_dt, t, ...)
		if rising_boss_active()
			and self._breed and self._breed.name == BEAST_OF_NURGLE_PRIME_BREED then
			local action_name = self:running_action()
			local current_action = type(action_name) == "string" and string.lower(action_name) or nil
			local previous_action = self._solo_warrior_beast_prime_last_action
			self._solo_warrior_beast_prime_last_action = current_action
			local now = t or Managers.time:time("gameplay")
			if current_action and string.find(current_action, "vomit", 1, true)
				and previous_action ~= current_action
				and now - (self._solo_warrior_beast_prime_last_vomit_at or -math.huge) >= 2.5 then
				self._solo_warrior_beast_prime_last_vomit_at = now
				local ok, err = pcall(spawn_beast_of_nurgle_prime_flies, self._unit)
				if not ok and not mod._beast_of_nurgle_prime_flies_warning then
					mod._beast_of_nurgle_prime_flies_warning = true
					debug_warning("Beast of Nurgle Prime fly spawn hook failed safely: " .. tostring(err))
				end
			end
		end
		return result
	end)
end

function Director._rising_maul_impact_position(unit, physics_world, action_data, slot_name)
	local loadout = ScriptUnit.has_extension(unit, "visual_loadout_system")
	local item = loadout and loadout:slot_item(slot_name or "slot_powermaul")
	local template = action_data and action_data.ground_impact_fx_template
	if not item or not template then return POSITION_LOOKUP[unit] end
	local attachment, node = Director._minion_visual_loadout.attachment_unit_and_node_from_node_name(
		item, template.fx_source_name or "fx_impact_01", false)
	if not attachment or not node then return POSITION_LOOKUP[unit] end
	local source = Unit.world_position(attachment, node)
	local from = source + Vector3(0, 0, template.evaluation_height_offset or 0.25)
	local ok, hit, _, ground = pcall(Director._material_query.query_material, physics_world, from,
		from - Vector3(0, 0, 10), "ground_impact_fx")
	return ok and hit and ground or source
end

function Director._create_poxburster_maul_explosion(unit, scratchpad, action_data, slot_name)
	local position_action = action_data
	if slot_name and (not position_action or not position_action.ground_impact_fx_template) then
		position_action = Director._destructor_maul_impact_action or position_action
	end
	local position = Director._rising_maul_impact_position(unit, scratchpad.physics_world, position_action, slot_name)
	local spawn = BLACKBOARDS[unit] and BLACKBOARDS[unit].spawn
	local bomber = Breeds.chaos_poxwalker_bomber
	if not position then error("impact position unavailable") end
	if not spawn or not spawn.world or not spawn.physics_world then error("spawn world unavailable") end
	if not bomber then error("Poxburster breed unavailable") end
	if not ExplosionTemplates.poxwalker_bomber then error("Poxburster explosion template unavailable") end
	local power = Managers.state.difficulty:get_minion_attack_power_level(bomber, "melee")
	Explosion.create_explosion(spawn.world, spawn.physics_world, position, Quaternion.identity(),
		unit, ExplosionTemplates.poxwalker_bomber, power, 1, AttackSettings.attack_types.explosion)
end

function Director._rising_shock_player(target_unit)
	local target_data = target_unit and ALIVE[target_unit] and ScriptUnit.has_extension(target_unit, "unit_data_system")
	local target_breed = target_data and target_data:breed()
	if not target_breed or not BreedUtils.is_player(target_breed) then return end
	local buff = ScriptUnit.has_extension(target_unit, "buff_system")
	if buff and buff.add_internally_controlled_buff then
		local ok, err = pcall(buff.add_internally_controlled_buff, buff,
			"houndmaster_electrocution", Managers.time:time("gameplay"))
		if not ok then debug_warning("Rising Champion sword shock failed: " .. tostring(err)) end
	end
end

mod:hook_require("scripts/utilities/minion_attack", function(MinionAttack)
	if MinionAttack._solo_warrior_plague_ogryn_prime_gas_hooked then return end
	MinionAttack._solo_warrior_plague_ogryn_prime_gas_hooked = true
	if type(MinionAttack.melee) ~= "function" then
		debug_warning("Plague Ogryn Prime gas attack hook is unavailable")
		return
	end
	mod:hook(MinionAttack, "melee", function(func, unit, breed, scratchpad, blackboard, target_unit, action_data, physics_world, ...)
		local rising = mod._rising_champions and mod._rising_champions[unit]
		local empowered = rising and rising.phase == "empowered" and rising_boss_active()
		local twin_boss = Director._twin_bosses and Director._twin_bosses.is_active_boss(unit)
		local override_profile, override_type, attack_event = ...
		local sword_attack = action_data and (override_type or action_data.damage_type) == "minion_powered_sharp"
		local kick_profile = Director._damage_profile_templates.renegade_captain_kick
		local combo_kick = action_data and action_data.attack_override_damage_data
			and action_data.damage_profile == Director._damage_profile_templates.renegade_captain_melee_default
			and override_type == "minion_ogryn_kick"
		if (empowered or twin_boss == "solo_warrior_blight_herald"
			or twin_boss == "solo_warrior_pestilent_reaver") and kick_profile and action_data
			and (action_data.damage_profile == kick_profile or combo_kick) then
			local profile = table.clone(override_profile or action_data.damage_profile)
			if combo_kick then
				profile.push_template = kick_profile.push_template
				profile.ogryn_push_template = kick_profile.ogryn_push_template
				profile.catapulting_template = kick_profile.catapulting_template
			end
			for _, key in ipairs({ "push_template", "ogryn_push_template" }) do
				if profile[key] then
					profile[key] = table.clone(profile[key])
					if profile[key].speed then profile[key].speed = profile[key].speed * 4 end
					if profile[key].max_speed_override then
						profile[key].max_speed_override = profile[key].max_speed_override * 4
					end
				end
			end
			if profile.catapulting_template then
				profile.catapulting_template = table.clone(profile.catapulting_template)
				if profile.catapulting_template.force then
					profile.catapulting_template.force = profile.catapulting_template.force * 4
				end
			end
			override_profile = profile
		end
		local hit = func(unit, breed, scratchpad, blackboard, target_unit, action_data, physics_world,
			override_profile, override_type, attack_event)
		if hit and rising_boss_active()
			and breed and breed.name == PLAGUE_OGRYN_PRIME_BREED then
			local ok, err = pcall(spawn_plague_ogryn_prime_gas, unit)
			if not ok and not mod._plague_ogryn_prime_gas_warning then
				mod._plague_ogryn_prime_gas_warning = true
				debug_warning("Plague Ogryn Prime gas cloud hook failed safely: " .. tostring(err))
			end
		end
		if (empowered or twin_boss == "solo_warrior_pestilent_reaver") and sword_attack and hit then
			Director._rising_shock_player(target_unit)
		end
		return hit
	end)
	if type(MinionAttack.sweep) == "function" then
		mod:hook(MinionAttack, "sweep", function(func, unit, breed, sweep_node, scratchpad, blackboard,
			target_unit, action_data, physics_world, sweep_hit_units_cache, ...)
			local rising = mod._rising_champions and mod._rising_champions[unit]
			local empowered = rising and rising.phase == "empowered" and rising_boss_active()
			local twin_boss = Director._twin_bosses and Director._twin_bosses.is_active_boss(unit)
			local sword_attack = action_data and action_data.damage_type == "minion_powered_sharp"
			local target_was_hit = target_unit and sweep_hit_units_cache and sweep_hit_units_cache[target_unit]
			local hit = func(unit, breed, sweep_node, scratchpad, blackboard, target_unit,
				action_data, physics_world, sweep_hit_units_cache, ...)
			if (empowered or twin_boss == "solo_warrior_pestilent_reaver") and sword_attack and hit and not target_was_hit
				and not (scratchpad and scratchpad.successful_dodge)
				and target_unit and sweep_hit_units_cache and sweep_hit_units_cache[target_unit] then
				Director._rising_shock_player(target_unit)
			end
			return hit
		end)
	end
end)

-- Stock ground-impact maul actions schedule contact independently of their
-- melee hit result. Trigger once per action even if the attack misses.
mod:hook_require("scripts/extension_systems/behavior/nodes/actions/bt_melee_attack_action", function(MeleeAttack)
	if MeleeAttack._solo_warrior_rising_maul_impact_hooked then return end
	if type(MeleeAttack.enter) ~= "function" or type(MeleeAttack.run) ~= "function"
		or type(MeleeAttack.leave) ~= "function" then return end
	MeleeAttack._solo_warrior_rising_maul_impact_hooked = true
	local captain_actions = require("scripts/settings/breed/breed_actions/renegade/renegade_captain_actions")
	local stationary_maul_action = captain_actions and captain_actions.powermaul_ground_slam
	Director._destructor_maul_impact_action = stationary_maul_action
	local executor_actions = require("scripts/settings/breed/breed_actions/chaos/chaos_ogryn_executor_actions")
	local destructor_overhead_action = executor_actions and executor_actions.melee_attack
		and table.clone(executor_actions.melee_attack)
	if destructor_overhead_action then
		local cleave_action = executor_actions.moving_melee_attack_cleave
		destructor_overhead_action.damage_profile = cleave_action and cleave_action.damage_profile
		destructor_overhead_action.damage_type = cleave_action and cleave_action.damage_type
		destructor_overhead_action.attack_type = cleave_action and cleave_action.attack_type
		-- The stationary action supplies animation timings, while the selected
		-- moving cleave supplies the OOBB hitbox dimensions required by MinionAttack.
		if cleave_action then
			destructor_overhead_action.width = cleave_action.width
			destructor_overhead_action.range = cleave_action.range
			destructor_overhead_action.height = cleave_action.height
			destructor_overhead_action.dodge_width = cleave_action.dodge_width
			destructor_overhead_action.dodge_range = cleave_action.dodge_range
			destructor_overhead_action.dodge_height = cleave_action.dodge_height
			destructor_overhead_action.oobb_node = cleave_action.oobb_node
			destructor_overhead_action.oobb_use_unit_rotation = cleave_action.oobb_use_unit_rotation
			destructor_overhead_action.offset_bwd = cleave_action.offset_bwd
			destructor_overhead_action.collision_filter = cleave_action.collision_filter
		end
		destructor_overhead_action.ground_impact_fx_template = stationary_maul_action
			and stationary_maul_action.ground_impact_fx_template
		-- Keep the stationary Executor action's own animation events and matching
		-- durations. Forcing attack_01 here selected an event with no duration,
		-- crashing BtMeleeAttackAction._start_attack_anim on the next Destructor swing.
	end
	local function use_stationary_maul_action(unit, breed, action_data)
		local state = mod._rising_champions and mod._rising_champions[unit]
		return stationary_maul_action and state and state.phase == "empowered" and rising_boss_active()
			and breed and breed.name == RISING_CAPTAIN and action_data and action_data.moving_attack
			and action_data.damage_profile == Director._damage_profile_templates.renegade_captain_powermaul_melee_cleave
	end
	local function use_destructor_overhead_action(breed, action_data)
		return destructor_overhead_action and breed and breed.name == "solo_warrior_destructor"
			and action_data and action_data.moving_attack and action_data.attack_type == "oobb"
	end
	mod:hook(MeleeAttack, "enter", function(func, self, unit, breed, blackboard, scratchpad, action_data, t, ...)
		local replacement_action = use_stationary_maul_action(unit, breed, action_data) and stationary_maul_action
			or use_destructor_overhead_action(breed, action_data) and destructor_overhead_action
		if replacement_action then
			scratchpad._solo_warrior_stationary_maul_action_data = replacement_action
			local result = func(self, unit, breed, blackboard, scratchpad, replacement_action, t, ...)
			if breed and breed.name == "solo_warrior_destructor" and debug_mode_enabled()
				and not mod._destructor_overhead_logged then
				mod._destructor_overhead_logged = true
				mod:info("Destructor overhead selected: event=" .. tostring(scratchpad.attack_event)
					.. ", impact_t=" .. tostring(scratchpad.attack_timing))
			end
			return result
		end
		local result = func(self, unit, breed, blackboard, scratchpad, action_data, t, ...)
		return result
	end)
	mod:hook(MeleeAttack, "run", function(func, self, unit, breed, blackboard, scratchpad, action_data, dt, t)
		local state = mod._rising_champions and mod._rising_champions[unit]
		local effective_action_data = scratchpad and scratchpad._solo_warrior_stationary_maul_action_data or action_data
		local destructor_overhead = breed and breed.name == "solo_warrior_destructor"
			and scratchpad and scratchpad._solo_warrior_stationary_maul_action_data
		if destructor_overhead and debug_mode_enabled() and not scratchpad._solo_warrior_destructor_run_logged then
			scratchpad._solo_warrior_destructor_run_logged = true
			mod:info("Destructor overhead run: event=" .. tostring(scratchpad.attack_event)
				.. ", attack_type=" .. tostring(scratchpad.attack_type)
				.. ", impact_t=" .. tostring(scratchpad.attack_timing)
				.. ", duration_t=" .. tostring(scratchpad.attack_duration) .. ", t=" .. tostring(t))
		end
		local champion_maul = state and state.phase == "empowered" and rising_boss_active()
		local maul_impact_contact = champion_maul
			and scratchpad and effective_action_data
			and (effective_action_data.damage_profile == Director._damage_profile_templates.renegade_captain_powermaul_ground_slam
				or effective_action_data.damage_profile == Director._damage_profile_templates.renegade_captain_powermaul_melee_cleave)
			and not scratchpad._solo_warrior_maul_impact_done
			and scratchpad.attack_timing and scratchpad.attack_timing < t
			and effective_action_data.ground_impact_fx_template
		local result = func(self, unit, breed, blackboard, scratchpad, effective_action_data, dt, t)
		local destructor_maul_impact = breed and breed.name == "solo_warrior_destructor"
			and scratchpad and scratchpad.attack_type == "oobb"
			and scratchpad.attack_timing and scratchpad.attack_timing < t
			and not scratchpad._solo_warrior_destructor_impact_done
		if destructor_maul_impact then
			scratchpad._solo_warrior_destructor_impact_done = true
			local ok, err = pcall(Director._create_poxburster_maul_explosion,
				unit, scratchpad, effective_action_data, "slot_melee_weapon")
			if ok and debug_mode_enabled() then
				mod:info("Destructor Poxburster maul explosion created at oobb impact timing")
			elseif not ok and not mod._destructor_impact_warning then
				mod._destructor_impact_warning = true
				mod:warning("Destructor maul impact failed: " .. tostring(err))
			end
		end
		if maul_impact_contact then
			scratchpad._solo_warrior_maul_impact_done = true
			local ok, err = pcall(function()
				Director._create_poxburster_maul_explosion(unit, scratchpad, effective_action_data)
			end)
			if not ok then
				debug_warning("Blessed Champion maul impact failed: " .. tostring(err))
			end
		end
		if Director._twin_bosses then
			Director._twin_bosses.after_melee_attack(unit, scratchpad, action_data, t)
		end
		return result
	end)
	if type(MeleeAttack._attack) == "function" then
		mod:hook(MeleeAttack, "_attack", function(func, self, unit, breed, blackboard, scratchpad, action_data, ...)
			local is_destructor = breed and breed.name == "solo_warrior_destructor" and scratchpad
			local result = func(self, unit, breed, blackboard, scratchpad, action_data, ...)
			if is_destructor and debug_mode_enabled() and not scratchpad._solo_warrior_destructor_dispatch_logged then
				scratchpad._solo_warrior_destructor_dispatch_logged = true
				mod:info("Destructor attack dispatch: path=melee, selected="
					.. tostring(scratchpad._solo_warrior_stationary_maul_action_data ~= nil)
					.. ", event=" .. tostring(scratchpad.attack_event)
					.. ", attack_type=" .. tostring(scratchpad.attack_type))
			end
			if is_destructor and scratchpad.attack_type == "oobb"
				and not scratchpad._solo_warrior_destructor_impact_done then
				scratchpad._solo_warrior_destructor_impact_done = true
				local ok, err = pcall(Director._create_poxburster_maul_explosion,
					unit, scratchpad, action_data, "slot_melee_weapon")
				if ok and debug_mode_enabled() then
					mod:info("Destructor Poxburster maul explosion created on melee impact")
				elseif not ok and not mod._destructor_impact_warning then
					mod._destructor_impact_warning = true
					mod:warning("Destructor maul impact failed: " .. tostring(err))
				end
			end
			return result
		end)
	end
	if type(MeleeAttack._attack_sweep) == "function" then
		mod:hook(MeleeAttack, "_attack_sweep", function(func, self, unit, breed, blackboard, scratchpad, action_data, ...)
			local is_destructor = breed and breed.name == "solo_warrior_destructor" and scratchpad
			local result = func(self, unit, breed, blackboard, scratchpad, action_data, ...)
			if is_destructor and debug_mode_enabled() and not scratchpad._solo_warrior_destructor_dispatch_logged then
				scratchpad._solo_warrior_destructor_dispatch_logged = true
				mod:info("Destructor attack dispatch: path=sweep, selected="
					.. tostring(scratchpad._solo_warrior_stationary_maul_action_data ~= nil)
					.. ", event=" .. tostring(scratchpad.attack_event)
					.. ", attack_type=" .. tostring(scratchpad.attack_type))
			end
			if is_destructor and scratchpad.attack_type == "oobb"
				and not scratchpad._solo_warrior_destructor_impact_done then
				scratchpad._solo_warrior_destructor_impact_done = true
				local ok, err = pcall(Director._create_poxburster_maul_explosion,
					unit, scratchpad, action_data, "slot_melee_weapon")
				if ok and debug_mode_enabled() then
					mod:info("Destructor Poxburster maul explosion created on sweep impact")
				elseif not ok and not mod._destructor_impact_warning then
					mod._destructor_impact_warning = true
					mod:warning("Destructor maul impact failed: " .. tostring(err))
				end
			end
			return result
		end)
	end
	mod:hook(MeleeAttack, "leave", function(func, self, unit, breed, blackboard, scratchpad, action_data, t, reason, destroy, ...)
		local effective_action_data = scratchpad and scratchpad._solo_warrior_stationary_maul_action_data or action_data
		local result = func(self, unit, breed, blackboard, scratchpad, effective_action_data, t, reason, destroy, ...)
		if scratchpad then
			if breed and breed.name == "solo_warrior_destructor"
				and scratchpad._solo_warrior_stationary_maul_action_data
				and not scratchpad._solo_warrior_destructor_impact_done
				and debug_mode_enabled()
				and not scratchpad._solo_warrior_destructor_exit_logged then
				scratchpad._solo_warrior_destructor_exit_logged = true
				mod:warning("Destructor overhead left before impact: event=" .. tostring(scratchpad.attack_event)
					.. ", attack_type=" .. tostring(scratchpad.attack_type)
					.. ", impact_t=" .. tostring(scratchpad.attack_timing)
					.. ", duration_t=" .. tostring(scratchpad.attack_duration) .. ", reason=" .. tostring(reason))
			end
			scratchpad._solo_warrior_stationary_maul_action_data = nil
			scratchpad._solo_warrior_destructor_impact_done = nil
			scratchpad._solo_warrior_destructor_run_logged = nil
			scratchpad._solo_warrior_destructor_dispatch_logged = nil
			scratchpad._solo_warrior_destructor_exit_logged = nil
		end
		return result
	end)
end)

mod:hook_require("scripts/extension_systems/behavior/nodes/actions/bt_void_shield_explosion_action",
	function(ShieldExplosion)
		if ShieldExplosion._solo_warrior_blessed_gas_hooked then return end
		ShieldExplosion._solo_warrior_blessed_gas_hooked = true
		if type(ShieldExplosion._deal_damage) ~= "function" then return end
		mod:hook(ShieldExplosion, "_deal_damage", function(func, self, t, unit, action_data, ...)
			local result = func(self, t, unit, action_data, ...)
			local state = mod._rising_champions and mod._rising_champions[unit]
			if state and state.phase == "empowered" and rising_boss_active() then
				local ok, err = pcall(function()
					local nav_manager = Managers.state and Managers.state.nav_mesh
					local nav_world = nav_manager and nav_manager.nav_world and nav_manager:nav_world()
					local position = POSITION_LOOKUP[unit]
					local gas = LiquidAreaTemplates.cultist_grenadier_gas
					if not nav_world or not position or not gas then return end
					local ground = NavQueries.position_on_mesh_with_outside_position(
						nav_world, nil, position, 1, 1, 1) or position
					LiquidArea.try_create(ground, Vector3.up(), nav_world, gas, unit, gas.max_liquid)
				end)
				if not ok then debug_warning("Blessed Champion shield gas failed: " .. tostring(err)) end
			end
			return result
		end)
	end)

local function wave_music_is_active()
	for stage, cohort in pairs(mod._wave_cohorts or {}) do
		if cohort.music_state then
			local scheduled = cohort.spawned < cohort.total and not mod._spawn_disabled_for_mission
			local alive = cohort_alive_count(cohort)
			local horde_pending = false
			for _, job in ipairs(mod._pending_native_hordes or {}) do
				if job.stage == stage then horde_pending = true; break end
			end
			local current_job = mod._current_native_horde_job
			local horde_active = current_job and current_job.stage == stage and mod._native_horde_active
			if cohort.prime_boss and cohort.hordes_exhausted and not scheduled and alive == 0
				and not horde_pending and not horde_active then
				mod._wave_cohorts[stage] = nil
			elseif scheduled or alive > 0 or horde_pending or horde_active then
				return true
			end
		end
	end
	return false
end

local function spawn_wizard_disappearance_gas(pacing, unit)
	local blackboard = BLACKBOARDS[unit]
	local spawn_component = blackboard and blackboard.spawn
	local position = POSITION_LOOKUP[unit] or Unit.world_position(unit, 1)
	local nav_world = pacing and pacing._nav_world
	if not spawn_component or not position or not nav_world then
		debug_warning("Could not create Prophet of Decay exit gas: spawn or navigation data unavailable")
		return
	end

	local world, physics_world = spawn_component.world, spawn_component.physics_world
	-- The central burst uses the Tox Bomber's native gas impact and cloud.
	local ok, err = pcall(function()
		local ground_position = NavQueries.position_on_mesh_with_outside_position(nav_world, nil, position, 1, 1, 1)
			or position
		LiquidArea.try_create(ground_position, Vector3.up(), nav_world,
			LiquidAreaTemplates.cultist_grenadier_gas, nil, LiquidAreaTemplates.cultist_grenadier_gas.max_liquid)
		Explosion.create_explosion(world, physics_world, ground_position, Quaternion.look(Vector3.up()),
			unit, ExplosionTemplates.cultist_grenadier_gas_grenade_impact, 1, 1)
	end)
	if not ok then debug_warning("Could not create the Tox Bomber gas exit burst: " .. tostring(err)) end

	-- Use three native Nurgle Flies when the twin's physical gas-mine attack
	-- cannot be safely launched outside its authored AI action.
	local minion_spawn = Managers.state and Managers.state.minion_spawn
	local player = Managers.player and Managers.player:local_player_safe(1)
	local player_unit = player and player.player_unit
	local fly_breed = Breeds.nurgle_flies
	if not minion_spawn or not player_unit or not fly_breed or not fly_breed.base_unit
		or not Application.can_get_resource("unit", fly_breed.base_unit) then
		debug_warning("Could not spawn Nurgle Flies at wizard exit: required spawn data or breed resource unavailable")
		return
	end

	for index = 1, 3 do
		local angle = (index - 1) * math.pi * 2 / 3
		local target_position = position + Vector3(math.cos(angle) * 2.5, math.sin(angle) * 2.5, 0)
		local ok, spawn_position = pcall(function()
			return NavQueries.position_on_mesh_with_outside_position(nav_world, nil, target_position, 1, 1, 1)
		end)
		if ok and spawn_position then
			local parameters = {
				optional_aggro_state = "aggroed",
				optional_target_unit = player_unit,
				spawn_source = "Solo Warrior wizard exit",
			}
			local spawned, spawn_error = pcall(function()
				return minion_spawn:spawn_minion("nurgle_flies", spawn_position, Quaternion.identity(), 2, parameters)
			end)
			if not spawned then debug_warning("Could not spawn a Nurgle Fly at wizard exit: " .. tostring(spawn_error)) end
		else
			debug_warning("Could not find a safe navmesh point for a Nurgle Fly at wizard exit")
		end
	end
end

-- Prophet of Decay is spawned independently of a Solo Warrior route. Keep its
-- death and close-range attack working in every mission where Creature Spawner
-- can create the breed.
function Director._prophet_of_decay_blast(unit, include_push)
	local blackboard = BLACKBOARDS[unit]
	local spawn_component = blackboard and blackboard.spawn
	local position = POSITION_LOOKUP[unit] or (ALIVE[unit] and Unit.world_position(unit, 1))
	if not position then return false end
	local nav_manager = Managers.state and Managers.state.nav_mesh
	local nav_world = nav_manager and nav_manager.nav_world and nav_manager:nav_world()
	local world = spawn_component and spawn_component.world or Unit.world(unit)
	local physics_world = spawn_component and spawn_component.physics_world or World.physics_world(world)
	local ok, err = pcall(function()
		local ground_position = nav_world and NavQueries.position_on_mesh_with_outside_position(
			nav_world, nil, position, 2, 2, 3) or position
		local template = include_push and table.clone(ExplosionTemplates.renegade_captain_toughness_depleted)
			or table.clone(ExplosionTemplates.poxwalker_bomber_mild)
		template.override_friendly_fire = false
		if include_push then
			local source_profile = Director._damage_profile_templates.renegade_captain_toughness_depleted
			if source_profile then
				local profile = table.clone(source_profile)
				profile.ragdoll_push_force = (profile.ragdoll_push_force or 0) * 2
				for _, key in ipairs({ "push_template", "ogryn_push_template" }) do
					if profile[key] then
						profile[key] = table.clone(profile[key])
						if profile[key].speed then profile[key].speed = profile[key].speed * 2 end
						if profile[key].max_speed_override then
							profile[key].max_speed_override = profile[key].max_speed_override * 2
						end
					end
				end
				template.close_damage_profile = profile
				template.damage_profile = profile
			end
		end
		local power_level = include_push and 250 or 1
		local rotation = Quaternion.look(Vector3.up())
		Explosion.create_explosion(world, physics_world, ground_position, rotation,
			unit, template, power_level, 1)
		if include_push then
			local gas_template = LiquidAreaTemplates.cultist_grenadier_gas
			if nav_world and gas_template then
				local gas_position = NavQueries.position_on_mesh_with_outside_position(nav_world,
					nil, ground_position, 1, 1, 1) or ground_position
				LiquidArea.try_create(gas_position, Vector3.up(), nav_world, gas_template,
					unit, gas_template.max_liquid)
			end
		end
	end)
	if not ok and not mod._prophet_of_decay_blast_warned then
		mod._prophet_of_decay_blast_warned = true
		debug_warning("Could not create Prophet of Decay blast: " .. tostring(err))
	end
	return ok
end

function Director._ensure_prophet_no_stagger(unit)
	if not HEALTH_ALIVE[unit] then return false end
	local buff_extension = ScriptUnit.has_extension(unit, "buff_system")
	if not buff_extension or type(buff_extension.has_keyword) ~= "function"
		or type(buff_extension.add_internally_controlled_buff) ~= "function" then return false end
	if buff_extension:has_keyword("no_stagger") then return true end
	local ok = pcall(buff_extension.add_internally_controlled_buff, buff_extension,
		"havoc_no_stagger", Managers.time:time("gameplay"))
	return ok
end

function Director._ensure_prophet_tooth_package()
	local state = mod._prophet_tooth_package_state
	if not state then
		state = {}
		mod._prophet_tooth_package_state = state
	end
	local package_name = "content/levels/depths/missions/mission_spillway"
	if state.package_name and state.package_name ~= package_name then return false end
	state.package_name = package_name
	if state.loaded then return true end
	if state.failed then return false end
	state.release_at = nil
	local packages = Managers.package
	if not packages then return false end
	if not state.requested then
		local check_ok, already_loaded = false, false
		if packages.has_loaded then
			check_ok, already_loaded = pcall(packages.has_loaded, packages, package_name)
		end
		if check_ok and already_loaded then
			state.loaded = true
			state.borrowed = true
			mod:info("Spillway mission package was already loaded for Prophet of Decay tooth")
		else
			state.requested = true
			state.owned = true
			local ok, package_id = pcall(packages.load, packages, package_name,
				"SoloWarrior_ProphetTooth", function()
					state.loaded = true
					mod:info("Loaded Spillway mission package on demand for Prophet of Decay tooth")
				end, true)
			if not ok or not package_id then
				state.failed = true
				debug_warning("Prophet of Decay tooth package could not load: " .. tostring(package_id))
				return false
			end
			state.package_id = package_id
		end
	end
	return state.loaded == true
end

function Director._track_prophet_tooth_package_boss(unit)
	if not unit then return end
	local state = mod._prophet_tooth_package_state
	if not state then
		state = { package_name = "content/levels/depths/missions/mission_spillway" }
		mod._prophet_tooth_package_state = state
	end
	state.bosses = state.bosses or {}
	state.bosses[unit] = true
	state.release_at = nil
	Director._ensure_prophet_tooth_package()
end

function Director._release_prophet_tooth_package_if_unused(t)
	local state = mod._prophet_tooth_package_state
	if not state then return end
	local has_boss = false
	for unit in pairs(state.bosses or {}) do
		if HEALTH_ALIVE[unit] then
			has_boss = true
		else
			state.bosses[unit] = nil
		end
	end
	local has_tooth = false
	for unit in pairs(state.tooth_units or {}) do
		if ALIVE[unit] then has_tooth = true else state.tooth_units[unit] = nil end
	end
	if has_boss or has_tooth then
		state.release_at = nil
		return
	end
	if not state.release_at then state.release_at = t + 2 end
	if t < state.release_at or not state.loaded then return end
	if state.owned and state.package_id and Managers.package and Managers.package.release then
		local ok, err = pcall(Managers.package.release, Managers.package, state.package_id)
		if not ok then debug_warning("Could not release Prophet of Decay Spillway package: " .. tostring(err)) end
	end
	state.loaded = false
	state.requested = false
	state.failed = false
	state.owned = false
	state.borrowed = false
	state.package_id = nil
	state.release_at = nil
	mod:info("Released Prophet of Decay Spillway package after boss and tooth cleanup")
end

function Director._queue_prophet_tooth_attack(unit, target_unit, t)
	local state = mod._prophet_of_decay_units and mod._prophet_of_decay_units[unit]
	local target_position = ALIVE[target_unit] and POSITION_LOOKUP[target_unit]
	local nav_manager = Managers.state and Managers.state.nav_mesh
	local nav_world = nav_manager and nav_manager.nav_world and nav_manager:nav_world()
	if not state or not target_position or not nav_world then return false end
	local level_props = mod:original_require("scripts/settings/level_prop/level_props")
	local prop = level_props.spillway_boss_tooth
	if not prop or not prop.unit_name or not Director._ensure_prophet_tooth_package() then return false end
	local position = NavQueries.position_on_mesh_with_outside_position(nav_world, nil, target_position, 1, 1, 1)
	if not position then return false end
	-- A pounced player must be released before the tooth can launch them. Clear
	-- the stock disabled-state input on the player's next pounced-state update,
	-- stagger the hound through its normal behavior, and apply lift after exit.
	if ALIVE[target_unit] then
		mod._prophet_tooth_player_launches = mod._prophet_tooth_player_launches or {}
		mod._prophet_tooth_player_launches[target_unit] = { expires_at = t + 5 }
	end
	if not prop or not prop.unit_name or not Application.can_get_resource("unit", prop.unit_name) then return false end
	local component = mod:original_require("scripts/utilities/component")
	local ok, tooth = pcall(Managers.state.unit_spawner.spawn_network_unit,
		Managers.state.unit_spawner, prop.unit_name, "level_prop", position, Quaternion.identity(), nil, prop)
	if not ok or not tooth then return false end
	local components = component.get_components_by_name(tooth, "SpillwayBossTooth")
	if not components or not components[1] then
		Managers.state.unit_spawner:mark_for_deletion(tooth)
		return false
	end
	state.pending_pillars = state.pending_pillars or {}
	local pillar = {
		unit = tooth,
		despawn_at = t + 5,
		pending_launches = 0,
		next_launch_order = 1,
	}
	state.pending_pillars[#state.pending_pillars + 1] = pillar
	mod._prophet_tooth_units = mod._prophet_tooth_units or {}
	mod._prophet_tooth_units[tooth] = true
	local package_state = mod._prophet_tooth_package_state
	if package_state then
		package_state.tooth_units = package_state.tooth_units or {}
		package_state.tooth_units[tooth] = true
	end
	Director._spawn_prophet_tooth_mutators(unit, position, t, state, pillar)
	return true
end

mod:hook_require("scripts/utilities/attack/attack", function(Attack)
	if Attack._solo_warrior_prophet_tooth_launch_hooked then return end
	if type(Attack.execute) ~= "function" then return end
	Attack._solo_warrior_prophet_tooth_launch_hooked = true
	mod:hook(Attack, "execute", function(func, target_unit, damage_profile, ...)
		local args = { ... }
		local source_unit
		for index = 1, select("#", ...) - 1, 2 do
			if args[index] == "attacking_unit" then
				source_unit = args[index + 1]
				break
			end
		end
		local prophet = mod._prophet_of_decay_units and mod._prophet_of_decay_units[target_unit]
		local reflected_orb = prophet and source_unit == target_unit
		if prophet and source_unit and not reflected_orb then
			local projectile = ScriptUnit.has_extension(source_unit, "projectile_damage_system")
			local projectile_template = projectile and projectile._projectile_template
			local projectile_name = projectile_template and projectile_template.name
			local projectile_templates = mod:original_require("scripts/settings/projectile/minion_projectile_templates")
			reflected_orb = projectile and (projectile._solo_warrior_prophet_orb
				or projectile._owner_unit == target_unit
				or projectile_template == projectile_templates.renegade_wizard_force_ball_nurgle
				or projectile_template == projectile_templates.renegade_wizard_force_ball_warp
				or projectile_name == "renegade_wizard_force_ball_nurgle"
				or projectile_name == "renegade_wizard_force_ball_warp")
		end
		local previous_context = mod._prophet_reflected_orb_context
		if reflected_orb then
			mod._prophet_reflected_orb_context = ScriptUnit.has_extension(target_unit, "health_system")
		end
		if source_unit and mod._prophet_tooth_units and mod._prophet_tooth_units[source_unit]
			and damage_profile == Director._damage_profile_templates.spillway_wizard_dance_wall_knockback then
			local profile = table.clone(damage_profile)
			local catapult = profile.catapulting_template
			if catapult then
				catapult = table.clone(catapult)
				catapult.z_force = 12.6
				profile.catapulting_template = catapult
				damage_profile = profile
			end
		end
		local result = { func(target_unit, damage_profile, ...) }
		mod._prophet_reflected_orb_context = previous_context
		return unpack(result)
	end)
end)

function Director._set_prophet_void_shield_visual(unit, active)
	local game_session_manager = Managers.state and Managers.state.game_session
	if not game_session_manager or not game_session_manager:is_server() then return false end
	local unit_spawner = Managers.state and Managers.state.unit_spawner
	local game_object_id = unit_spawner and unit_spawner:game_object_id(unit)
	local session = game_session_manager:game_session()
	if not session or not game_object_id then return false end
	local ok, err = pcall(GameSession.set_game_object_field, session, game_object_id,
		"toughness_damage", active and 0 or 1)
	if not ok then
		if not mod._prophet_shield_visual_sync_warned then
			mod._prophet_shield_visual_sync_warned = true
			debug_warning("Prophet of Decay shield visual sync failed: " .. tostring(err))
		end
		return false
	end
	local state = mod._prophet_of_decay_units and mod._prophet_of_decay_units[unit]
	if state then state.shield_visual_synced = true end
	return true
end

mod:hook_require("scripts/settings/fx/effect_templates/renegade_wizard_warp_shield", function(ShieldEffect)
	if ShieldEffect._solo_warrior_prophet_visual_hooked then return end
	if type(ShieldEffect.update) ~= "function" then return end
	ShieldEffect._solo_warrior_prophet_visual_hooked = true
	mod:hook(ShieldEffect, "update", function(func, data, context, dt, t)
		local result = func(data, context, dt, t)
		local prophet_state = mod._prophet_of_decay_units and mod._prophet_of_decay_units[data.unit]
		if (data.breed and data.breed.name == Director._prophet_of_decay_breed) or prophet_state then
			local game_session, game_object_id = data.game_session, data.game_object_id
			local field_ok, toughness_damage = false, nil
			if game_session and game_object_id then
				field_ok, toughness_damage = pcall(GameSession.game_object_field,
					game_session, game_object_id, "toughness_damage")
			end
			if field_ok then
				local shield_on = toughness_damage == 0
				data.shield_on = shield_on
				local shield_unit = data.shield_unit
				if shield_unit and Unit.alive(shield_unit) then
					pcall(Unit.set_unit_visibility, shield_unit, shield_on)
					local shield_state = shield_on and QuaternionBox(0, 1, 0, 1) or QuaternionBox(0, 0, 0, 0)
					pcall(Unit.set_vector4_for_materials, shield_unit,
						"material_variable_dabd86fe", shield_state:unbox(), true)
					pcall(Unit.set_scalar_for_materials, shield_unit,
						"material_variable", shield_on and 0.2 or 1, true)
					pcall(Unit.set_vector3_for_materials_in_unit_and_childs, data.unit,
						"stimmed_color", shield_on and Vector3(0.04, 0.09, 0) or Vector3.zero())
				end
				local world, particle_id = context.world, data.fly_particle_id
				if world and particle_id then
					local opacity = shield_on and 1 or 0
					pcall(World.set_particles_material_scalar, world, particle_id, "flies_base_cw", "opacity", opacity)
					pcall(World.set_particles_material_scalar, world, particle_id, "flies_base_ccw", "opacity", opacity)
				end
			end
		end
		return result
	end)
end)

mod:hook_require("scripts/ui/hud/elements/boss_health/hud_element_boss_health", function(HudElementBossHealth)
	if HudElementBossHealth._solo_warrior_prophet_bar_color_hooked then return end
	HudElementBossHealth._solo_warrior_prophet_bar_color_hooked = true
	mod:hook(HudElementBossHealth, "update", function(func, self, ...)
		local result = func(self, ...)
		local targets = self._active_targets_array or {}
		local groups = self._widget_groups or {}
		local ui_settings = require("scripts/settings/ui/ui_hud_settings")
		for index, target in ipairs(targets) do
			local unit = target.unit
			local group_index = #targets > 1 and index + 1 or index
			local group = groups[group_index]
			local widget = group and group.health
			local is_prophet = ALIVE[unit] and target.breed
				and target.breed.name == Director._prophet_of_decay_breed
			if is_prophet then
				local game_session_manager = Managers.state and Managers.state.game_session
				local unit_spawner = Managers.state and Managers.state.unit_spawner
				local session = game_session_manager and game_session_manager:game_session()
				local game_object_id = unit_spawner and unit_spawner:game_object_id(unit)
				local field_ok, toughness_damage = false, nil
				if session and game_object_id then
					field_ok, toughness_damage = pcall(GameSession.game_object_field,
						session, game_object_id, "toughness_damage")
				end
				if field_ok and widget and widget.style and widget.style.bar then
					widget._solo_warrior_prophet_base_health_color = widget._solo_warrior_prophet_base_health_color
						or table.clone(widget.style.bar.color)
					widget.style.bar.color = toughness_damage == 0
						and ui_settings.color_tint_6
						or widget._solo_warrior_prophet_base_health_color
				end
			elseif widget and widget.style and widget.style.bar
				and widget._solo_warrior_prophet_base_health_color then
				-- Boss health widgets are reused when encounters change. Restore the
				-- cached stock color before this widget is used for another boss.
				widget.style.bar.color = widget._solo_warrior_prophet_base_health_color
				widget._solo_warrior_prophet_base_health_color = nil
			end
		end
		return result
	end)
end)

mod:hook_require("scripts/extension_systems/health/health_extension", function(HealthExtension)
	if HealthExtension._solo_warrior_prophet_shield_hooked then return end
	if type(HealthExtension.add_damage) ~= "function" then return end
	HealthExtension._solo_warrior_prophet_shield_hooked = true
	mod:hook(HealthExtension, "add_damage", function(func, self, damage, ...)
		local unit = self._unit
		local state = unit and mod._prophet_of_decay_units and mod._prophet_of_decay_units[unit]
		if state and not state.damage_hook_observed then
			state.damage_hook_observed = true
			mod:info("Prophet of Decay shield damage hook observed the first hit")
		end
		if mod._prophet_reflected_orb_no_damage == self then return 0 end
		local reflected_orb = mod._prophet_reflected_orb_context == self
		if state and not reflected_orb then
			local damage_args = { ... }
			local attacker = damage_args[6]
			local projectile = attacker and ScriptUnit.has_extension(attacker, "projectile_damage_system")
			local projectile_template = projectile and projectile._projectile_template
			local projectile_name = projectile_template and projectile_template.name
			local projectile_templates = mod:original_require("scripts/settings/projectile/minion_projectile_templates")
			reflected_orb = projectile and (projectile._solo_warrior_prophet_orb
				or projectile._owner_unit == unit
				or projectile_template == projectile_templates.renegade_wizard_force_ball_nurgle
				or projectile_template == projectile_templates.renegade_wizard_force_ball_warp
				or projectile_name == "renegade_wizard_force_ball_nurgle"
				or projectile_name == "renegade_wizard_force_ball_warp")
		end
		if state and state.shield_active then
			if not reflected_orb then return end
			state.shield_active = false
			if self.set_invulnerable then pcall(self.set_invulnerable, self, false) end
			Director._set_prophet_void_shield_visual(unit, false)
			mod:info("Prophet of Decay shield broken by reflected orb")
		elseif state and not reflected_orb and type(damage) == "number" and damage > 0
			and self.current_health and state.next_shield_health and state.next_shield_health > 0 then
			local current_health = self:current_health()
			if current_health > state.next_shield_health
				and current_health - damage <= state.next_shield_health then
				damage = current_health - state.next_shield_health
				state.shield_active = true
				state.next_shield_health = state.next_shield_health - 10000
				local result = func(self, damage, ...)
				if self.set_invulnerable then pcall(self.set_invulnerable, self, true) end
				Director._set_prophet_void_shield_visual(unit, true)
				local ok, err = pcall(Director._prophet_of_decay_blast, unit, true)
				if not ok then debug_warning("Prophet of Decay shield burst failed safely: " .. tostring(err)) end
				mod:info("Prophet of Decay shield activated at " .. tostring(state.next_shield_health + 10000) .. " HP")
				return result
		end
		end
		if reflected_orb and type(damage) == "number" then damage = damage * 10 end
		return func(self, damage, ...)
	end)
end)

function Director._spawn_prophet_tooth_mutators(boss_unit, position, t, state, pillar)
	local minion_spawn = Managers.state and Managers.state.minion_spawn
	local nav_manager = Managers.state and Managers.state.nav_mesh
	local nav_world = nav_manager and nav_manager.nav_world and nav_manager:nav_world()
	if not minion_spawn or not nav_world then return false end
	local available = { dog = false, mutant = false }
	for name, key in pairs({ chaos_hound_mutator = "dog", cultist_mutant_mutator = "mutant" }) do
		local breed = Breeds[name]
		available[key] = breed and breed.base_unit and Application.can_get_resource("unit", breed.base_unit) and name or false
	end
	if not available.dog and not available.mutant then
		if not mod._prophet_tooth_minion_warning then
			mod._prophet_tooth_minion_warning = true
			debug_warning("Prophet of Decay tooth mutators could not spawn: both mutant breeds are unavailable")
		end
		return false
	end
	local breed_name
	if available.dog and available.mutant then
		breed_name = math.random(1, 3) <= 2 and available.dog or available.mutant
	else
		breed_name = available.dog or available.mutant
	end
	local count = breed_name == available.mutant and math.random(1, 2) or math.random(1, 4)
	local forward = Quaternion.forward(Unit.world_rotation(boss_unit, 1))
	local right = Vector3(-forward.y, forward.x, 0)
	local player = Managers.player and Managers.player:local_player_safe(1)
	local player_unit = player and player.player_unit
	local tooth_position = ALIVE[pillar.unit] and Unit.world_position(pillar.unit, 1) or position
	state.pending_launches = state.pending_launches or {}
	for index = 1, count do
		local angle = (index - 1) * math.pi * 2 / count
		local offset = (forward * math.cos(angle) + right * math.sin(angle)) * 0.9
		local ground_position = NavQueries.position_on_mesh_with_outside_position(
			nav_world, nil, tooth_position + offset, 2, 2, 3) or position + offset
		pillar.pending_launches = pillar.pending_launches + 1
		pillar.despawn_at = nil
		state.pending_launches[#state.pending_launches + 1] = {
			pillar = pillar,
			order = index,
			breed_name = breed_name,
			spawn_position = Vector3Box(tooth_position + offset + Vector3.up() * 4),
			fallback_spawn_position = Vector3Box(ground_position + Vector3.up() * 3),
			target_unit = player_unit,
			launch_at = t + 0.5 + (index - 1),
			impulse = Vector3Box(Vector3(offset.x * 3, offset.y * 3, 14)),
			spawn_attempts = 0,
			impulse_attempts = 0,
		}
	end
	return true
end

function Director._launch_prophet_tooth_mutator(unit, launch_velocity_box)
	if not ALIVE[unit] then return false end
	if not launch_velocity_box or type(launch_velocity_box.unbox) ~= "function" then return false end
	local ok, components = pcall(launch_velocity_box.unbox, launch_velocity_box)
	if not ok or not components then return false end
	local launch_velocity = Vector3(components.x, components.y, components.z)
	local locomotion = ScriptUnit.has_extension(unit, "locomotion_system")
	if locomotion and type(locomotion.set_external_velocity) == "function" then
		if type(locomotion.set_anim_driven) == "function" then locomotion:set_anim_driven(false) end
		if type(locomotion.set_affected_by_gravity) == "function" then locomotion:set_affected_by_gravity(true) end
		local ok = pcall(locomotion.set_external_velocity, locomotion, launch_velocity)
		if ok then return true end
	end
	if Unit.num_actors and Unit.actor and Actor and Actor.add_impulse then
		for index = 0, Unit.num_actors(unit) - 1 do
			local actor = Unit.actor(unit, index)
			if actor and Actor.is_physical and Actor.is_physical(actor) then
				local ok = pcall(Actor.add_impulse, actor, launch_velocity * 400)
				if ok then return true end
			end
		end
	end
	return false
end

function Director._complete_prophet_tooth_launch(launches, index, pillar, t)
	table.remove(launches, index)
	pillar.pending_launches = math.max(0, pillar.pending_launches - 1)
	pillar.next_launch_order = pillar.next_launch_order + 1
	if pillar.pending_launches == 0 then
		pillar.despawn_at = t + 120
		return
	end
	for _, next_launch in ipairs(launches) do
		if next_launch.pillar == pillar and next_launch.order == pillar.next_launch_order then
			next_launch.launch_at = math.max(t, pillar.next_minion_spawn_at or t + 1)
			pillar.next_minion_spawn_at = nil
			break
		end
	end
end

function Director._wander_prophet(unit, state, t, navigation, nav_world)
	local position = POSITION_LOOKUP[unit]
	if not position then return end
	if not navigation then
		local extensions = Managers.state and Managers.state.extension
		local navigation_system = extensions and extensions:system("navigation_system")
		local navigation_map = navigation_system and navigation_system:unit_to_extension_map()
		navigation = navigation_map and navigation_map[unit]
	end
	if not nav_world then
		local nav_manager = Managers.state and Managers.state.nav_mesh
		nav_world = nav_manager and nav_manager.nav_world and nav_manager:nav_world()
	end
	local locomotion = ScriptUnit.has_extension(unit, "locomotion_system")
	if not locomotion or type(locomotion.set_wanted_velocity_flat) ~= "function"
		or not navigation or type(navigation.move_to) ~= "function" or not nav_world then return end
	if type(locomotion.set_anim_driven) == "function" then locomotion:set_anim_driven(false) end
	local destination = state.wander_destination and state.wander_destination:unbox()
	if not destination or t >= (state.wander_until or 0)
		or Vector3.length_squared(destination - position) <= 4 then
		destination = nil
		for _ = 1, 5 do
			local angle = math.random() * math.pi * 2
			local distance = 4 + math.random() * 5
			local candidate = position + Vector3(math.cos(angle) * distance, math.sin(angle) * distance, 0)
			destination = NavQueries.position_on_mesh_with_outside_position(
				nav_world, nil, candidate, 2, 2, 2)
			if destination then break end
		end
		if not destination then
			state.wander_destination = nil
			return
		end
		state.wander_destination = Vector3Box(destination)
		state.wander_until = t + 4 + math.random() * 4
	end
	navigation:move_to(destination)
	local direction = destination - position
	direction = Vector3(direction.x, direction.y, 0)
	if Vector3.length_squared(direction) > 0.04 then
		locomotion:set_wanted_velocity_flat(Vector3.normalize(direction) * 1.125)
	else
		locomotion:set_wanted_velocity_flat(Vector3.zero())
	end
end

function Director._clear_prophet_pillars(state)
	local pending = state and state.pending_pillars
	if not pending then return end
	local component = mod:original_require("scripts/utilities/component")
	for _, pillar in ipairs(pending) do
		if mod._prophet_tooth_units then mod._prophet_tooth_units[pillar.unit] = nil end
		if pillar.unit and ALIVE[pillar.unit] then
			local components = component.get_components_by_name(pillar.unit, "SpillwayBossTooth")
			if components and components[1] then components[1]:mark_for_deletion() end
		end
	end
	table.clear(pending)
end

function Director._update_prophet_pillars(unit, state, t)
	local airborne = state.airborne_minions
	if airborne then
		local nav_manager = Managers.state and Managers.state.nav_mesh
		local nav_world = nav_manager and nav_manager.nav_world and nav_manager:nav_world()
		for minion, launched_at in pairs(airborne) do
			if not ALIVE[minion] then
				airborne[minion] = nil
			elseif t - launched_at >= 0.8 then
				local position = POSITION_LOOKUP[minion]
				local ground = position and nav_world and NavQueries.position_on_mesh_with_outside_position(
					nav_world, nil, position, 2, 2, 4)
				if (ground and position.z <= ground.z + 1.4) or t - launched_at >= 6 then
					local locomotion = ScriptUnit.has_extension(minion, "locomotion_system")
					if locomotion then
						if type(locomotion.set_movement_type) == "function" then
							pcall(locomotion.set_movement_type, locomotion, "snap_to_navmesh")
						end
						if type(locomotion.set_anim_driven) == "function" then
							pcall(locomotion.set_anim_driven, locomotion, true)
						end
					end
					airborne[minion] = nil
				end
			end
		end
		if not next(airborne) then state.airborne_minions = nil end
	end
	local launches = state.pending_launches
	if launches then
		for index = #launches, 1, -1 do
			local launch = launches[index]
			local pillar = launch.pillar
			if t >= launch.launch_at and pillar and launch.order == pillar.next_launch_order then
				if not launch.unit then
					local minion_spawn = Managers.state and Managers.state.minion_spawn
					local parameters = {
						optional_aggro_state = "aggroed",
						optional_target_unit = launch.target_unit,
						spawn_source = "Solo Warrior Prophet of Decay tooth pillar",
					}
					local ok, spawned = false, nil
					if minion_spawn then
						local spawn_position = launch.spawn_position:unbox()
						local spawn_rotation = QuaternionBox(Quaternion.identity()):unbox()
						ok, spawned = pcall(minion_spawn.spawn_minion, minion_spawn,
							launch.breed_name, spawn_position, spawn_rotation, 2, parameters)
					end
					if ok and spawned then
						launch.unit = spawned
						pillar.next_minion_spawn_at = t + 1
						local locomotion = ScriptUnit.has_extension(spawned, "locomotion_system")
						if locomotion then
							if type(locomotion.set_anim_driven) == "function" then
								pcall(locomotion.set_anim_driven, locomotion, false)
							end
							if type(locomotion.set_movement_type) == "function" then
								pcall(locomotion.set_movement_type, locomotion, "script_driven", nil, true)
							end
							if type(locomotion.teleport_to) == "function" then
								pcall(locomotion.teleport_to, locomotion, launch.spawn_position:unbox(),
									Unit.world_rotation(spawned, 1))
							end
							if type(locomotion.set_affected_by_gravity) == "function" then
								pcall(locomotion.set_affected_by_gravity, locomotion, true)
							end
							state.airborne_minions = state.airborne_minions or {}
							state.airborne_minions[spawned] = t
						end
						launch.launch_at = t + 0.15
					else
						launch.spawn_attempts = (launch.spawn_attempts or 0) + 1
						launch.last_spawn_error = ok and "spawn returned no unit" or tostring(spawned)
						if launch.spawn_attempts == 1 and launch.fallback_spawn_position then
							launch.spawn_position = launch.fallback_spawn_position
						end
						if launch.spawn_attempts >= 4 then
							debug_warning("Prophet of Decay tooth could not spawn " .. tostring(launch.breed_name)
								.. " after four attempts: " .. tostring(launch.last_spawn_error)
								.. "; continuing the launch queue")
							Director._complete_prophet_tooth_launch(launches, index, pillar, t)
						else
							launch.launch_at = t + 0.25
						end
					end
				else
					local launched = Director._launch_prophet_tooth_mutator(launch.unit, launch.impulse)
					launch.impulse_attempts = (launch.impulse_attempts or 0) + 1
					if launched or not ALIVE[launch.unit] or launch.impulse_attempts >= 4 then
						if not launched and ALIVE[launch.unit] and not launch.impulse_warning then
							launch.impulse_warning = true
							mod:info("Prophet of Decay mutator emerged from the tooth; no physical impulse actor was available")
						end
						Director._complete_prophet_tooth_launch(launches, index, pillar, t)
					else
						launch.launch_at = t + 0.12
				end
				end
			end
		end
		if #launches == 0 then state.pending_launches = nil end
	end
	local pending = state.pending_pillars
	if not pending then return end
	local component = mod:original_require("scripts/utilities/component")
	for index = #pending, 1, -1 do
		local pillar = pending[index]
		if not ALIVE[pillar.unit] then
			if mod._prophet_tooth_units then mod._prophet_tooth_units[pillar.unit] = nil end
			table.remove(pending, index)
		elseif pillar.delete_at and t >= pillar.delete_at then
			if mod._prophet_tooth_units then mod._prophet_tooth_units[pillar.unit] = nil end
			local components = ALIVE[pillar.unit] and component.get_components_by_name(pillar.unit, "SpillwayBossTooth")
			if components and components[1] then components[1]:mark_for_deletion() end
			table.remove(pending, index)
		elseif pillar.despawn_at and t >= pillar.despawn_at then
			local components = ALIVE[pillar.unit] and component.get_components_by_name(pillar.unit, "SpillwayBossTooth")
			if components and components[1] then components[1]:despawn() end
			pillar.delete_at = t + 1
			pillar.despawn_at = nil
		end
	end
	if #pending == 0 then state.pending_pillars = nil end
end

function Director._update_prophet_of_decay(t)
	local units = mod._prophet_of_decay_units or {}
	for unit, state in pairs(units) do
		if not ALIVE[unit] then
			if mod._prophet_tooth_package_state and mod._prophet_tooth_package_state.bosses then
				mod._prophet_tooth_package_state.bosses[unit] = nil
			end
			Director._clear_prophet_pillars(state)
			units[unit] = nil
		elseif state.finishing then
			if not ScriptUnit.has_extension(unit, "health_system") then
				if mod._prophet_tooth_package_state and mod._prophet_tooth_package_state.bosses then
					mod._prophet_tooth_package_state.bosses[unit] = nil
				end
				units[unit] = nil
			end
		else
			if not state.shield_visual_synced and t >= (state.next_shield_visual_sync_at or 0) then
				state.next_shield_visual_sync_at = t + 1
				Director._set_prophet_void_shield_visual(unit, state.shield_active == true)
			end
			Director._ensure_prophet_no_stagger(unit)
			Director._wander_prophet(unit, state, t)
			Director._update_prophet_pillars(unit, state, t)
			local health_extension = ScriptUnit.has_extension(unit, "health_system")
			if not health_extension then
				units[unit] = nil
			elseif health_extension.set_unkillable
				and health_extension:is_unkillable() then
				health_extension:set_unkillable(false)
			end
			-- Recover a shield threshold if its damage hook missed the crossing
			-- (for example, while the spawned minion was being registered).
			if health_extension and not state.shield_active and state.next_shield_health
				and state.next_shield_health > 0 and health_extension.current_health then
				local current_health = health_extension:current_health()
				if current_health > 0 and current_health <= state.next_shield_health then
					local threshold = state.next_shield_health
					state.next_shield_health = threshold - 10000
					state.shield_active = true
					if health_extension.set_health_instant then
						health_extension:set_health_instant(threshold)
					end
					if health_extension.set_invulnerable then
						pcall(health_extension.set_invulnerable, health_extension, true)
					end
					Director._set_prophet_void_shield_visual(unit, true)
					local ok, err = pcall(Director._prophet_of_decay_blast, unit, true)
					if not ok then debug_warning("Prophet of Decay shield recovery burst failed safely: " .. tostring(err)) end
					mod:info("Prophet of Decay shield recovered at " .. tostring(threshold) .. " HP")
				end
			end
			local depleted = health_extension and health_extension.health_depleted
				and health_extension:health_depleted()
			if health_extension and health_extension.current_health
				and health_extension:current_health() <= 0 then depleted = true end
			if depleted then
				if mod._prophet_tooth_package_state and mod._prophet_tooth_package_state.bosses then
					mod._prophet_tooth_package_state.bosses[unit] = nil
				end
				Director._clear_prophet_pillars(state)
				if not state.death_blast_done then
					state.death_blast_done = true
					local ok, err = pcall(Director._prophet_of_decay_blast, unit, false)
					if not ok then debug_warning("Prophet of Decay death burst failed safely: " .. tostring(err)) end
				end
				local death_component = BLACKBOARDS[unit] and BLACKBOARDS[unit].death
				local unit_data = ScriptUnit.has_extension(unit, "unit_data_system")
				local profile = Director._damage_profile_templates.renegade_captain_melee_default
				if death_component and unit_data and profile then
					if not death_component.is_dead then
						local ok, err = pcall(Director._minion_death.die, unit, nil, Vector3.up(), nil, profile)
						if not ok then debug_warning("Prophet of Decay death start failed: " .. tostring(err)) end
					end
					if death_component.is_dead and not unit_data:is_owned_by_death_manager() then
						local ok, err = pcall(Director._minion_death.set_dead, unit, Vector3.up(), nil, profile.name, false)
						if ok then
							state.finishing = true
							mod:info("Prophet of Decay finalized through MinionDeath.set_dead")
						else
							debug_warning("Prophet of Decay death finalization failed: " .. tostring(err))
						end
					elseif unit_data:is_owned_by_death_manager() then
						state.finishing = true
					end
				end
			end
		end
	end
	Director._release_prophet_tooth_package_if_unused(t)
end

mod:hook_require("scripts/extension_systems/behavior/nodes/actions/bt_wizard_shoot_action", function(BtWizardShootAction)
	if BtWizardShootAction._solo_warrior_prophet_tooth_hooked then return end
	BtWizardShootAction._solo_warrior_prophet_tooth_hooked = true
	mod:hook(BtWizardShootAction, "run", function(func, self, unit, breed, blackboard, scratchpad, action_data, dt, t, ...)
		local result = func(self, unit, breed, blackboard, scratchpad, action_data, dt, t, ...)
		if breed and breed.name == Director._prophet_of_decay_breed and scratchpad then
			local state = mod._prophet_of_decay_units and mod._prophet_of_decay_units[unit]
			if state then
				local ok, err = pcall(Director._wander_prophet, unit, state, t,
					scratchpad.navigation_extension, scratchpad.nav_world)
				if not ok and not state.movement_warning then
					state.movement_warning = true
					debug_warning("Prophet of Decay roaming movement failed safely: " .. tostring(err))
				end
			end
		end
		return result
	end)
	mod:hook(BtWizardShootAction, "enter", function(func, self, unit, breed, blackboard, scratchpad, action_data, t, ...)
		if breed and breed.name == Director._prophet_of_decay_breed then
			scratchpad._solo_warrior_prophet_tooth_attack = math.random(1, 3) == 1
			scratchpad._solo_warrior_prophet_tooth_created = false
		end
		return func(self, unit, breed, blackboard, scratchpad, action_data, t, ...)
	end)
	mod:hook(BtWizardShootAction, "_start_aiming", function(func, self, unit, breed, blackboard, scratchpad,
		action_data, dt, t, ...)
		local tooth_attack = breed and breed.name == Director._prophet_of_decay_breed
			and scratchpad and scratchpad._solo_warrior_prophet_tooth_attack
		if tooth_attack then scratchpad.random_event = "tap_floor" end
		local result = func(self, unit, breed, blackboard, scratchpad, action_data, dt, t, ...)
		if tooth_attack then
			-- The stock floor-tap animation lands at 4.333s and lasts 7.5s.
			-- Spawn the tooth at impact instead of the force-ball release timing.
			scratchpad.damage_timings = { t + 4.333333333333333 }
			scratchpad.action_duration = t + 7.5
			if scratchpad.effect_template_id and scratchpad.fx_system then
				pcall(scratchpad.fx_system.stop_template_effect, scratchpad.fx_system, scratchpad.effect_template_id)
				scratchpad.effect_template_id = nil
			end
		end
		return result
	end)
	mod:hook(BtWizardShootAction, "_shoot", function(func, self, unit, breed, blackboard, scratchpad, action_data, dt, t, throw_data, ...)
		if breed and breed.name == Director._prophet_of_decay_breed
			and scratchpad._solo_warrior_prophet_tooth_attack then
			if scratchpad._solo_warrior_prophet_tooth_created then return end
			local target = throw_data and throw_data.target_unit or scratchpad.perception_component.target_unit
			local created = false
			if Director.multiplayer_session_active() then
				local players = Managers.player and Managers.player:human_players()
				for _, player in pairs(players or {}) do
					local player_unit = player.player_unit
					if HEALTH_ALIVE[player_unit] then
						local ok, queued = pcall(Director._queue_prophet_tooth_attack, unit, player_unit, t)
						if ok and queued then created = true end
					end
				end
			else
				local ok, queued = pcall(Director._queue_prophet_tooth_attack, unit, target, t)
				created = ok and queued
			end
			if created then
				scratchpad._solo_warrior_prophet_tooth_created = true
				return
			end
			scratchpad._solo_warrior_prophet_tooth_attack = false
		end
		return func(self, unit, breed, blackboard, scratchpad, action_data, dt, t, throw_data, ...)
	end)
end)

function Director.update_prophet_of_decay(spawn_manager)
	local game_session = Managers.state and Managers.state.game_session
	if not game_session or not game_session:is_server() then return end
	local t = Managers.time:time("gameplay")
	if spawn_manager and t >= (mod._next_prophet_scan_at or 0) then
		mod._next_prophet_scan_at = t + 1
		local tracked = mod._prophet_of_decay_units or {}
		mod._prophet_of_decay_units = tracked
		for _, unit in ipairs(spawn_manager:spawned_minions()) do
			if ALIVE[unit] and not tracked[unit] then
				local unit_data = ScriptUnit.has_extension(unit, "unit_data_system")
				local breed = unit_data and unit_data:breed()
				if breed and breed.name == Director._prophet_of_decay_breed then
					tracked[unit] = { next_shield_health = 40000 }
					Director._track_prophet_tooth_package_boss(unit)
					mod:info("Prophet of Decay found in stock minion registry")
				end
			end
		end
	end
	if not mod._prophet_of_decay_units or not next(mod._prophet_of_decay_units) then
		Director._release_prophet_tooth_package_if_unused(t)
		return
	end
	local ok, err = pcall(Director._update_prophet_of_decay, t)
	if not ok and not mod._prophet_of_decay_update_warned then
		mod._prophet_of_decay_update_warned = true
		debug_warning("Prophet of Decay behavior update failed safely: " .. tostring(err))
	end
end

mod:hook(MinionSpawnManager, "update", function(func, self, dt, t)
	local result = func(self, dt, t)
	local ok, err = pcall(Director.update_prophet_of_decay, self)
	if not ok and not mod._prophet_of_decay_manager_warned then
		mod._prophet_of_decay_manager_warned = true
		debug_warning("Prophet of Decay minion update failed safely: " .. tostring(err))
	end
	return result
end)

mod:hook_require("scripts/extension_systems/wounds/wounds_extension", function(WoundsExtension)
	if WoundsExtension._solo_warrior_prophet_wounds_hooked then return end
	WoundsExtension._solo_warrior_prophet_wounds_hooked = true
	mod:hook(WoundsExtension, "add_wounds", function(func, self, ...)
		if self._breed and self._breed.name == Director._prophet_of_decay_breed then return end
		return func(self, ...)
	end)
end)

mod:hook_require("scripts/managers/minion/minion_death_manager", function(MinionDeathManager)
	if MinionDeathManager._solo_warrior_prophet_death_hooked then return end
	MinionDeathManager._solo_warrior_prophet_death_hooked = true
	mod:hook(MinionDeathManager, "die", function(func, self, unit, ...)
		local unit_data = ALIVE[unit] and ScriptUnit.has_extension(unit, "unit_data_system")
		local breed = unit_data and unit_data:breed()
		if breed and (breed.name == "cultist_ritualist" or breed.name == "chaos_mutator_ritualist")
			and type(mod._cwo_portal_ritual_on_ritualist_death) == "function" then
			local ok, err = pcall(mod._cwo_portal_ritual_on_ritualist_death, unit)
			if not ok then debug_warning("CWO ritualist death cleanup failed safely: " .. tostring(err)) end
		end
		if breed and breed.name == Director._prophet_of_decay_breed then
			local state = mod._prophet_of_decay_units and mod._prophet_of_decay_units[unit]
			if state and not state.death_blast_done then
				state.death_blast_done = true
				local ok, err = pcall(Director._prophet_of_decay_blast, unit, false)
				if not ok then debug_warning("Prophet of Decay death burst failed safely: " .. tostring(err)) end
			end
		end
		return func(self, unit, ...)
	end)
end)

local function native_horde_is_busy(horde_pacing)
	return horde_pacing._horde_started or (horde_pacing._current_wave or 0) > 0
		or horde_pacing._triggered_pre_stinger or horde_pacing._coordinated_horde_strike_active
end

local function queue_wave_horde_repeat(job)
	local pending = mod._pending_native_hordes or {}
	mod._pending_native_hordes = pending
	local insert_at = 1
	while pending[insert_at]
		and (pending[insert_at].one_shot or (pending[insert_at].repeats or 0) == 0) do
		insert_at = insert_at + 1
	end
	table.insert(pending, insert_at, job)
end

local function start_native_horde(pacing, job)
	local horde_pacing = pacing._horde_pacing
	if not horde_pacing or not horde_pacing.force_next_horde then return false end
	if native_horde_is_busy(horde_pacing) then return nil end
	job.request_attempts = (job.request_attempts or 0) + 1
	local spawn_distances = job.request_attempts % 2 == 0 and { 28, 42 } or { 16, 28 }
	mod._current_native_horde_job = job
	mod._native_horde_active = true
	set_solo_horde_spawn_distance(true, spawn_distances)
	mod._native_horde_waiting = true
	mod._native_horde_elapsed = 0
	mod._native_horde_seen_started = false
	mod._native_horde_trigger_count = horde_pacing._triggered_hordes or 0
	local ok, err = pcall(function() pacing:force_horde_pacing_spawn() end)
	if not ok then
		mod._native_horde_active = false
		set_solo_horde_spawn_distance(false)
		mod._native_horde_waiting = false
		mod._current_native_horde_job = nil
		debug_error("Could not start native Horde pacing: " .. tostring(err))
		return false
	end
	return true
end

local function advance_native_hordes(pacing, route_distance)
	if mod._quiet_route_until and route_distance <= mod._quiet_route_until then
		mod._pending_native_hordes = {}
		if not mod._native_horde_active then mod._current_native_horde_job = nil end
		return
	end
	mod._quiet_route_until = nil
	local job = mod._current_native_horde_job
	if job and mod._native_horde_active and not mod._native_horde_seen_started
		and (mod._native_horde_elapsed or 0) > 45 then
		-- force_next_horde can silently reject a request while HordePacing still
		-- thinks the previous event is active. Retry the same job after refreshing
		-- its idle fields; do not lose this route wave's Horde.
		mod._native_horde_active = false
		set_solo_horde_spawn_distance(false)
		mod._native_horde_waiting = false
		mod._native_horde_elapsed = 0
		job.spawn_at = (mod._mission_clock or 0) + 3
		mod._current_native_horde_job = nil
		table.insert(mod._pending_native_hordes, 1, job)
		job = nil
	end
	if job and not mod._native_horde_active and not mod._native_horde_waiting then
		if job.one_shot then
			mod._current_native_horde_job = nil
		else
			local cohort = mod._wave_cohorts and mod._wave_cohorts[job.stage]
			if not cohort then
				mod._current_native_horde_job = nil
			else
				local alive = cohort_alive_count(cohort)
				local not_yet_defeated = math.max(0, cohort.total - cohort.spawned) + alive
				local max_hordes = job.max_hordes
				if mod._objective_pressure_mode == "work" then
					max_hordes = 1
				end
				local under_horde_limit = not max_hordes or (job.repeats or 0) + 1 < max_hordes
				if not mod._spawn_disabled_for_mission and under_horde_limit
					and not_yet_defeated > cohort.total * 0.5 then
					job.repeats = (job.repeats or 0) + 1
					local repeat_delay = job.objective_repeat_delay or SOLO_WARRIOR_HORDE_REPEAT_DELAY
					job.spawn_at = mod._mission_clock + repeat_delay
					mod._current_native_horde_job = nil
					-- Keep pressure while more than half the packet remains, but let a
					-- new route mark's first Horde run before this packet's next repeat.
					queue_wave_horde_repeat(job)
				else
					if job.prime_boss and alive > 0 then
						cohort.hordes_exhausted = true
					else
						mod._wave_cohorts[job.stage] = nil
					end
					mod._current_native_horde_job = nil
				end
			end
		end
	end

	if mod._current_native_horde_job then return end
	local pending = mod._pending_native_hordes
	local next_horde = pending and pending[1]
	local horde_cooldown_ready = (mod._mission_clock or 0) >= (mod._native_horde_cooldown_until or 0)
	if next_horde and next_horde.spawn_at <= mod._mission_clock and horde_cooldown_ready and not mod._native_horde_active
		and not native_horde_is_busy(pacing._horde_pacing or {}) then
		if start_native_horde(pacing, next_horde) == false then
			table.remove(pending, 1)
			debug_warning("Native Horde pacing is unavailable; this Horde was skipped safely")
			if next_horde.stage and mod._wave_cohorts then mod._wave_cohorts[next_horde.stage] = nil end
		elseif mod._current_native_horde_job == next_horde then
			table.remove(pending, 1)
		end
	end
end

-- A malformed queued spawn can crash the stock manager when it unboxes its
-- position. During Solo Warrior, discard only incomplete entries and report
-- their slot so the originating mod/system can be identified from the log.
mod:hook(MinionSpawnManager, "_update_spawn_queue", function(func, self)
	if not Director.active() then return func(self) end
	local queue = self._spawn_queue
	local read_index = self._spawn_queue_read_index
	local queue_size = self._spawn_queue_size or 0
	if not queue or not read_index or queue_size <= 0 then return func(self) end
	local entry = queue[read_index]
	if entry and entry.breed_name and entry.position and entry.rotation and entry.side_id ~= nil then
		return func(self)
	end
	if not mod._invalid_spawn_queue_entry_warned then
		mod._invalid_spawn_queue_entry_warned = true
		debug_warning("Discarded malformed minion spawn queue entry in Solo Warrior: slot=" .. tostring(read_index)
			.. ", size=" .. tostring(queue_size) .. ", breed=" .. tostring(entry and entry.breed_name)
			.. ", position=" .. tostring(entry and entry.position ~= nil)
			.. ", rotation=" .. tostring(entry and entry.rotation ~= nil)
			.. ", side_id=" .. tostring(entry and entry.side_id ~= nil))
	end
	if type(entry) == "table" then table.clear(entry) end
	self._spawn_queue_read_index = read_index % #queue + 1
	self._spawn_queue_size = math.max(0, queue_size - 1)
end)

-- Keep anti-speedrun Houndmasters focused on the player they were spawned
-- against, including while invisibility would otherwise lower target priority.
mod:hook_require("scripts/extension_systems/perception/minion_perception_extension", function(MinionPerceptionExtension)
	if MinionPerceptionExtension._solo_warrior_speedrun_target_hooked then return end
	MinionPerceptionExtension._solo_warrior_speedrun_target_hooked = true
	if type(MinionPerceptionExtension._update_target_selection) ~= "function" then
		debug_warning("Anti-speedrun Packmaster target hook is unavailable")
		return
	end
	mod:hook(MinionPerceptionExtension, "_update_target_selection", function(func, self, unit, side, target_units, ...)
		local forced_target = mod._speedrun_packmasters and mod._speedrun_packmasters[unit]
		if forced_target and HEALTH_ALIVE[unit] and HEALTH_ALIVE[forced_target] then
			return forced_target
		end
		if forced_target and (not HEALTH_ALIVE[unit] or not HEALTH_ALIVE[forced_target]) then
			mod._speedrun_packmasters[unit] = nil
		end
		return func(self, unit, side, target_units, ...)
	end)
end)

-- Pack Master Prime reuses the stock Houndmaster rig, but only its own summoned
-- units are converted. Register the stock hound first, then replace it on the
-- next PacingManager update: Ogryn breeds lack the summon_unit blackboard
-- component required by SummonedMinionsExtension:add_new_summoned_unit.
local function process_pack_master_prime_summons()
	local queue = mod._pack_master_prime_summon_queue
	if not queue or #queue == 0 then return end
	local manager = Managers.state and Managers.state.minion_spawn
	local pending = {}
	for _, job in ipairs(queue) do
		local owner_alive = job.owner_unit and HEALTH_ALIVE[job.owner_unit]
		local hound_alive = job.hound_unit and HEALTH_ALIVE[job.hound_unit]
		if owner_alive and hound_alive and manager and manager.spawn_minion then
			local position = Unit.world_position(job.hound_unit, 1)
			local rotation = Unit.world_rotation(job.hound_unit, 1)
			local ok, replacement = pcall(manager.spawn_minion, manager, job.breed_name, position, rotation, 2, {
				optional_aggro_state = "aggroed",
				optional_target_unit = job.target_unit,
				spawn_source = "Solo Warrior route packet",
			})
			if ok and replacement and replacement ~= job.owner_unit and replacement ~= job.hound_unit
				and HEALTH_ALIVE[replacement] then
				if manager.despawn_minion then pcall(manager.despawn_minion, manager, job.hound_unit) end
				local cohort = mod._wave_cohorts and mod._wave_cohorts[job.stage]
				if cohort then
					cohort.total = cohort.total + 1
					cohort.spawned = cohort.spawned + 1
					cohort.units[#cohort.units + 1] = replacement
				end
				mod:info("Pack Master Prime summoned " .. job.breed_name)
			elseif not mod._mega_ogryn_summon_warned then
				mod._mega_ogryn_summon_warned = true
				debug_warning("Pack Master Prime could not safely create " .. job.breed_name .. "; keeping the original hound")
			end
		elseif hound_alive and (job.attempts or 0) < 120 then
			job.attempts = (job.attempts or 0) + 1
			pending[#pending + 1] = job
		end
	end
	mod._pack_master_prime_summon_queue = pending
end

mod:hook_require("scripts/extension_systems/summoned_minions/summoned_minions_extension", function(SummonedMinionsExtension)
	if SummonedMinionsExtension._solo_warrior_mega_ogryn_hooked then return end
	SummonedMinionsExtension._solo_warrior_mega_ogryn_hooked = true
	if type(SummonedMinionsExtension.add_new_summoned_unit) ~= "function" then
		debug_warning("Pack Master Prime summon conversion unavailable: add_new_summoned_unit was not found")
		return
	end
	mod:hook(SummonedMinionsExtension, "add_new_summoned_unit", function(func, self, summoned_unit, ...)
		local owner_unit = self._unit or self._owner_unit
		local stage = owner_unit and mod._mega_ogryn_units and mod._mega_ogryn_units[owner_unit]
		if not rising_boss_active()
			or not stage or not summoned_unit or not HEALTH_ALIVE[summoned_unit] then
			return func(self, summoned_unit, ...)
		end
		local candidates = {}
		for _, breed_name in ipairs(mega_ogryn_summon_breeds) do
			local breed = Breeds[breed_name]
			if breed and breed.base_unit and Application.can_get_resource("unit", breed.base_unit) then
				candidates[#candidates + 1] = breed_name
			end
		end
		if #candidates == 0 then return func(self, summoned_unit, ...) end
		mod._mega_ogryn_summon_counts = mod._mega_ogryn_summon_counts or {}
		local count = (mod._mega_ogryn_summon_counts[owner_unit] or 0) + 1
		mod._mega_ogryn_summon_counts[owner_unit] = count
		local breed_name = candidates[(count - 1) % #candidates + 1]
		local manager = Managers.state and Managers.state.minion_spawn
		local player = Managers.player and Managers.player:local_player_safe(1)
		local player_unit = player and player.player_unit
		if not manager or not player_unit then return func(self, summoned_unit, ...) end
		local result = func(self, summoned_unit, ...)
		mod._pack_master_prime_summon_queue = mod._pack_master_prime_summon_queue or {}
		mod._pack_master_prime_summon_queue[#mod._pack_master_prime_summon_queue + 1] = {
			owner_unit = owner_unit,
			hound_unit = summoned_unit,
			target_unit = player_unit,
			breed_name = breed_name,
			stage = stage,
			attempts = 0,
		}
		return result
	end)
end)

-- During cleanup, the stock Houndmaster behavior may try one final summon
-- while its Pack Master Prime owner is being destroyed. The spawn-point query
-- can hit a native get_occluded_points argument-layout error in that path.
-- Radio Operators use the same summon-on-leave action. During teardown in
-- either Solo Warrior mode, a failed query interrupts extension removal and
-- leaves an orphaned minion.
-- Destroying the actor must not create new summons.
mod:hook_require("scripts/extension_systems/behavior/nodes/actions/bt_summon_minions_action", function(BtSummonMinionsAction)
	if BtSummonMinionsAction._solo_warrior_cwo_teardown_guarded then return end
	BtSummonMinionsAction._solo_warrior_cwo_teardown_guarded = true
	mod:hook(BtSummonMinionsAction, "leave", function(func, self, unit, breed, blackboard, scratchpad, action_data, t, reason, destroy, ...)
		if destroy and (Director.active() or mod._solo_warrior_cleanup_pending
			or mod._chaos_wastes_outside_active or mod._cwo_cleanup_pending
			or mod._prime_boss_units and mod._prime_boss_units[unit] == MEGA_OGRYN_BREED) then return end
		return func(self, unit, breed, blackboard, scratchpad, action_data, t, reason, destroy, ...)
	end)
end)

-- Expedition teardown may delete a door while a poxwalker's smart-object
-- blackboard still points at it. Stock door conditions then index a nil
-- door extension during the last behavior update.
mod:hook_require("scripts/extension_systems/behavior/utilities/conditions/bt_minion_conditions", function(BtConditions)
	if BtConditions._solo_warrior_cwo_deleted_door_guarded then return end
	BtConditions._solo_warrior_cwo_deleted_door_guarded = true
	local function missing_cwo_door(blackboard)
		if not (mod._chaos_wastes_outside_active or mod._cwo_cleanup_pending) then return false end
		local smart_object = blackboard and blackboard.nav_smart_object
		if not smart_object or smart_object.type ~= "doors" then return false end
		local door = smart_object.unit
		return not door or not ALIVE[door] or not ScriptUnit.has_extension(door, "door_system")
	end
	mod:hook(BtConditions, "at_smashable_obstacle_smart_object", function(func, unit, blackboard, scratchpad, condition_args, action_data, is_running, ...)
		if not is_running and missing_cwo_door(blackboard) then return false end
		return func(unit, blackboard, scratchpad, condition_args, action_data, is_running, ...)
	end)
	mod:hook(BtConditions, "at_door_smart_object", function(func, unit, blackboard, scratchpad, condition_args, action_data, is_running, ...)
		if missing_cwo_door(blackboard) then return false end
		return func(unit, blackboard, scratchpad, condition_args, action_data, is_running, ...)
	end)
end)

mod:hook_require("scripts/managers/main_path/utilities/spawn_point_queries", function(SpawnPointQueries)
	if SpawnPointQueries._solo_warrior_pack_master_cleanup_guarded then return end
	SpawnPointQueries._solo_warrior_pack_master_cleanup_guarded = true
	if type(SpawnPointQueries.occluded_positions_in_group) ~= "function" then
		debug_warning("Pack Master Prime cleanup spawn-query guard is unavailable")
		return
	end
	mod:hook(SpawnPointQueries, "occluded_positions_in_group", function(func, nav_world, nav_spawn_points, group_index, occluded_from_positions, ...)
		if not mod._pack_master_prime_teardown_active then
			return func(nav_world, nav_spawn_points, group_index, occluded_from_positions, ...)
		end
		local ok, positions = pcall(func, nav_world, nav_spawn_points, group_index, occluded_from_positions, ...)
		if ok then return positions end
		if not mod._pack_master_prime_cleanup_query_warned then
			mod._pack_master_prime_cleanup_query_warned = true
			debug_warning("Skipped a failed Houndmaster spawn-point query during Pack Master Prime cleanup: " .. tostring(positions))
		end
		return {}
	end)
end)

if type(MinionSpawnManager.despawn_minion) == "function"
	and not MinionSpawnManager._solo_warrior_pack_master_cleanup_hooked then
	MinionSpawnManager._solo_warrior_pack_master_cleanup_hooked = true
	mod:hook(MinionSpawnManager, "despawn_minion", function(func, self, unit, ...)
		local vortex_data
		local runner = mod._expedition_event_runner
		if unit and mod._active_expedition_event_id == "sand_vortex" and runner then
			for _, entry in ipairs(runner.events or {}) do
				if entry.event_name == "spawn_sand_vortex" and entry.data and entry.data.minion_unit == unit then
					vortex_data = entry.data
					break
				end
			end
		end
		if vortex_data and mod._solo_warrior_vortex_grabbed_unit == unit then
			if not mod._vortex_despawn_blocked_while_grabbed then
				mod._vortex_despawn_blocked_while_grabbed = true
				mod:info("Kept the active Sand Vortex alive while it is holding the player")
			end
			return
		end
		if unit and mod._stop_destructor_maul_flames then
			pcall(mod._stop_destructor_maul_flames, unit)
		end
		local is_mega_ogryn = unit and mod._mega_ogryn_units and mod._mega_ogryn_units[unit]
		if not is_mega_ogryn and not vortex_data then
			if Director._twin_bosses then Director._twin_bosses.on_despawn(unit) end
			if unit and mod._rising_champions then Director._stop_rising_visuals(mod._rising_champions[unit]) end
			local result = func(self, unit, ...)
			if unit and mod._prime_boss_units then mod._prime_boss_units[unit] = nil end
			if unit and mod._rising_champions then mod._rising_champions[unit] = nil end
			if unit and mod._blessed_spawn_name_keys then mod._blessed_spawn_name_keys[unit] = nil end
			if unit and mod._blessed_champion_units then mod._blessed_champion_units[unit] = nil end
			if unit and mod._blessed_breed_overrides then mod._blessed_breed_overrides[unit] = nil end
			for objective, replacement in pairs(mod._scripted_blessed_spawns or {}) do
				if replacement == unit then mod._scripted_blessed_spawns[objective] = nil end
			end
			return result
		end
		local previous = mod._pack_master_prime_teardown_active
		if is_mega_ogryn then mod._pack_master_prime_teardown_active = true end
		local ok, result = pcall(func, self, unit, ...)
		mod._pack_master_prime_teardown_active = previous
		if not ok then error(result) end
		if unit and mod._prime_boss_units then mod._prime_boss_units[unit] = nil end
		if unit and mod._mega_ogryn_units then mod._mega_ogryn_units[unit] = nil end
		if vortex_data and Director.active() then
			vortex_data.minion_unit = nil
			vortex_data.unit_alive = false
			vortex_data.spawn_delay = 5
			mod._vortex_spawn_logged = nil
			mod:info("Sand Vortex was despawned; scheduling a replacement")
		end
		return result
	end)
end

mod:hook(MinionSpawnManager, "spawn_minion", function(func, self, breed_name, position, rotation, side_id, optional_params)
	breed_name = prologue_replacement_breed(breed_name)
	if breed_name == "chaos_poxwalker_bomber" and (Director.active() or Director.wave_runtime_active()) then
		local elite_burster = mod._elite_burster_breed
		if elite_burster and Breeds[elite_burster] and math.random() < 0.20 then
			breed_name = elite_burster
		end
	end
	if breed_name == "renegade_grenadier" and (Director.active() or Director.wave_runtime_active()) then
		local scab_grenadier = mod._scab_grenadier_breed
		if scab_grenadier and Breeds[scab_grenadier] and math.random() < 0.20 then
			breed_name = scab_grenadier
		end
	end
	if breed_name == "cultist_grenadier" and (Director.active() or Director.wave_runtime_active()) then
		local dreg_grenadier = mod._dreg_grenadier_breed
		if dreg_grenadier and Breeds[dreg_grenadier] and math.random() < 0.20 then
			breed_name = dreg_grenadier
		end
	end
	if breed_name == "chaos_ogryn_bulwark" and (Director.active() or Director.wave_runtime_active()) then
		local rampart = mod._custom_enemy_variants and mod._custom_enemy_variants.rampart
		if rampart and Breeds[rampart] and math.random() < 0.30 then
			breed_name = rampart
		end
	end
	if breed_name == "chaos_ogryn_executor" and (Director.active() or Director.wave_runtime_active()) then
		local destructor = mod._destructor_breed
		if destructor and Breeds[destructor] and math.random() < 0.20 then
			breed_name = destructor
		end
	end
	if breed_name == "renegade_sniper" and (Director.active() or Director.wave_runtime_active()) then
		local elite_sniper = mod._elite_sniper_breed
		if elite_sniper and Breeds[elite_sniper] and math.random() < 0.20 then
			breed_name = elite_sniper
		end
	end
	if breed_name == "chaos_ogryn_gunner" and (Director.active() or Director.wave_runtime_active()) then
		local incinerator = mod._incinerator_breed
		if incinerator and Breeds[incinerator] and math.random() < 0.25 then
			breed_name = incinerator
		end
	end
	if mod._solo_warrior_portal_daemonhost_spawn and breed_name == "chaos_daemonhost" then
		optional_params = table.clone(optional_params or {})
		optional_params.optional_aggro_state = "aggroed"
		local player = Managers.player and Managers.player:local_player_safe(1)
		if player and player.player_unit and ALIVE[player.player_unit] then
			optional_params.optional_target_unit = player.player_unit
		end
	end
	local condition_id = mod._active_special_condition_id
	local name = string.lower(tostring(breed_name or ""))
	local condition = string.lower(tostring(condition_id or ""))
	local breed = Breeds[breed_name]
	local own_route_spawn = optional_params and optional_params.spawn_source == "Solo Warrior route packet"
	local prophet_tooth_spawn = optional_params
		and optional_params.spawn_source == "Solo Warrior Prophet of Decay tooth pillar"
	local houndmaster_summon = false
	if (name == "chaos_hound" or name == "chaos_armored_hound") and Director.active() and condition_id then
		for houndmaster_unit in pairs(mod._solo_warrior_houndmasters or {}) do
			if HEALTH_ALIVE[houndmaster_unit] then
				houndmaster_summon = true
			else
				mod._solo_warrior_houndmasters[houndmaster_unit] = nil
			end
		end
	end
	local modifier_spawn = is_sniper_gauntlet_mission() and string.find(name, "sniper", 1, true)
		or string.find(condition, "torment", 1, true)
			and (string.find(name, "daemonhost", 1, true) or string.find(name, "witch", 1, true))
		or condition == "flash_mission_01" and breed and breed.tags and breed.tags.monster
		-- Houndmasters summon through this API under any circumstance. Suppressing
		-- their hounds makes the stock behavior register nil and crash in
		-- SummonedMinionsExtension:add_new_summoned_unit. Allow only while an owner lives.
		or houndmaster_summon
		or (string.find(condition, "burster", 1, true) or string.find(condition, "pox", 1, true)
			or string.find(condition, "bubonic", 1, true) or string.find(condition, "mutated", 1, true))
			and (string.find(name, "poxwalker_bomber", 1, true) or string.find(name, "poxburster", 1, true)
				or string.find(name, "mutated_poxwalker", 1, true)
				or breed_name == mod._elite_burster_breed)
		or string.find(condition, "plasma", 1, true) and string.find(name, "plasma_gunner", 1, true)
		or (string.find(condition, "toxic", 1, true) or string.find(condition, "gas", 1, true))
			and (string.find(name, "tox", 1, true) or string.find(name, "grenadier", 1, true))
		or is_hunting_grounds_condition(condition) and (string.find(name, "hound", 1, true)
			or string.find(name, "armored_infected", 1, true))
	if Director.active() and condition_id and breed and breed.tags and breed.tags.special
		and not is_trapper_breed(breed_name)
		and not own_route_spawn and not prophet_tooth_spawn and not modifier_spawn
		and not mod._solo_warrior_debug_spawner_spawn then
		return nil
	end
	local is_route_vortex = mod._sand_vortex_route_spawn_active and breed_name == "sand_vortex"
	if is_route_vortex then
		local route_position, reason = choose_sand_vortex_route_position()
		if not route_position then
			if not mod._warned_vortex_route_position then
				mod._warned_vortex_route_position = true
				debug_warning("Sand Vortex waiting for a safe main-path spawn point: " .. tostring(reason))
			end
			return nil
		end
		mod._warned_vortex_route_position = nil
		position = route_position
	end
	local scripted_objective_id = optional_params and optional_params.optional_mission_objective_id
	if (Director.active() or Director.wave_runtime_active() or rising_manual_spawn_active())
		and (breed_name == "solo_warrior_blight_herald" or breed_name == "solo_warrior_pestilent_reaver") then
		optional_params = table.clone(optional_params or {})
		optional_params.optional_init_toughness = true
	end
	local unit = func(self, breed_name, position, rotation, side_id, optional_params)
	if unit and breed_name == mod._elite_sniper_breed then
		mod._elite_sniper_units = mod._elite_sniper_units or setmetatable({}, { __mode = "k" })
		mod._elite_sniper_units[unit] = true
	end
	local voice_parent = Director._custom_boss_voice_parents[breed_name]
	if unit and voice_parent then
		if not ScriptUnit.has_extension(unit, "dialogue_system") and not mod._custom_boss_dialogue_missing_warned then
			mod._custom_boss_dialogue_missing_warned = true
			debug_warning("A custom Solo Warrior boss has no dialogue extension; stock VO cannot play")
		end
		local voice_event = voice_parent == "renegade_wizard" and "psyker_boss_combat_taunt_a" or "taunt"
		mod._custom_boss_voice_units = mod._custom_boss_voice_units or {}
		mod._custom_boss_voice_units[unit] = {
			parent = voice_parent,
			initial_event = voice_event,
			initial_kind = voice_parent == "renegade_wizard" and "generic" or "spawn",
			event = voice_parent == "renegade_wizard" and "psyker_boss_combat_taunt_a" or "taunt_combat",
			next_at = Managers.time:time("gameplay") + math.random(2, 4),
		}
	end
	if unit and breed_name == Director._prophet_of_decay_breed then
		mod._prophet_of_decay_units = mod._prophet_of_decay_units or {}
		mod._prophet_of_decay_units[unit] = { next_shield_health = 40000 }
		Director._track_prophet_tooth_package_boss(unit)
		Director._ensure_prophet_no_stagger(unit)
		mod:info("Prophet of Decay tracked from Creature Spawner")
		local health_extension = ScriptUnit.has_extension(unit, "health_system")
		if health_extension then
			if health_extension.set_unkillable then health_extension:set_unkillable(false) end
			if health_extension.set_invulnerable then health_extension:set_invulnerable(false) end
		end
		local boss_extension = ScriptUnit.has_extension(unit, "boss_system")
		if boss_extension and type(boss_extension.start_boss_encounter) == "function"
			and not boss_extension._boss_encounter_started and not boss_extension._start_boss_encounter then
			local ok, err = pcall(boss_extension.start_boss_encounter, boss_extension)
			if not ok then
				debug_warning("Prophet of Decay stock boss encounter start failed: " .. tostring(err))
			else
				mod:info("Prophet of Decay started the stock boss encounter")
			end
		end
	end
	local prime_run_active = Director.active() or Director.wave_runtime_active()
	if unit and ((prime_run_active and breed_name == "chaos_ogryn_houndmaster")
		or ((prime_run_active or rising_manual_spawn_active()) and breed_name == MEGA_OGRYN_BREED)) then
		mod._solo_warrior_houndmasters = mod._solo_warrior_houndmasters or {}
		mod._solo_warrior_houndmasters[unit] = true
	end
	if (prime_run_active or rising_manual_spawn_active()) and breed_name == MEGA_OGRYN_BREED and unit then
		mod._mega_ogryn_units = mod._mega_ogryn_units or {}
		if mod._mega_ogryn_units[unit] == nil then mod._mega_ogryn_units[unit] = 0 end
	end
	if unit and (prime_run_active or rising_manual_spawn_active()) and prime_boss_display_names[breed_name] then
		mod._prime_boss_units = mod._prime_boss_units or {}
		mod._prime_boss_units[unit] = breed_name
		if breed_name == RISING_CAPTAIN then
			mod._rising_champions = mod._rising_champions or {}
			local boss = ScriptUnit.has_extension(unit, "boss_system")
			mod._rising_champions[unit] = {
				phase = "normal",
				name_key = boss and (boss._display_name or boss:display_name()),
				scripted_objective_id = Director.active()
					and Director._authored_champion_objectives[scripted_objective_id] == current_mission_name()
					and scripted_objective_id or nil,
			}
			ensure_rising_lightning_assets()
		elseif Director._twin_bosses and Director._twin_bosses.is_boss_breed(breed_name) then
			Director._twin_bosses.on_spawn(unit, breed_name)
		elseif breed_name ~= BLESSED_SPAWN then
			local scale = (breed_name == MEGA_OGRYN_BREED or breed_name == PLAGUE_OGRYN_PRIME_BREED
				or breed_name == BEAST_OF_NURGLE_PRIME_BREED) and 1.3 or 1.5
			local scale_ok, scale_error = pcall(Unit.set_local_scale, unit, 1, Vector3(scale, scale, scale))
			if not scale_ok and not mod._prime_boss_scale_warned then
				mod._prime_boss_scale_warned = true
				debug_warning("Could not enlarge a Prime boss: " .. tostring(scale_error))
			end
		end
	end
	if unit and mod._cwo_assign_prime_reward then
		-- CWO bosses can spawn outside the ordinary Solo Warrior route runtime.
		mod._cwo_assign_prime_reward(unit, breed_name)
	end
	if is_route_vortex and unit and not mod._vortex_spawn_logged then
		mod._vortex_spawn_logged = true
	mod:info("Sand Vortex spawned at the nearest validated main-path point within 40 m")
	elseif is_route_vortex and not unit and not mod._vortex_spawn_failed_logged then
		mod._vortex_spawn_failed_logged = true
		debug_warning("Sand Vortex route point was selected, but MinionSpawnManager returned no unit")
	end
	local tags = breed and breed.tags
	if Director.active() and mod._objective_pressure_mode ~= "work"
		and not is_orthus_offensive() and not own_route_spawn
		and breed_name ~= "chaos_daemonhost"
		and breed_name ~= Director._prophet_of_decay_breed and tags and tags.monster then
		local now = mod._mission_clock or 0
		if not mod._last_natural_boss_horde_at or now - mod._last_natural_boss_horde_at >= 90 then
			mod._last_natural_boss_horde_at = now
			mod._pending_native_hordes = mod._pending_native_hordes or {}
			mod._pending_native_hordes[#mod._pending_native_hordes + 1] = {
				spawn_at = now,
				one_shot = true,
			}
		end
	end
	return unit
end)

local function update_temporary_minions(pacing)
	local temporary_minions = mod._temporary_minions or {}
	for index = #temporary_minions, 1, -1 do
		local entry = temporary_minions[index]
		if not entry.disappearing and not entry.exit_effect and mod._mission_clock >= entry.despawn_at then
			if HEALTH_ALIVE[entry.unit] then
				entry.exit_effect = "gas_mines"
				entry.disappear_at = mod._mission_clock + 1.5
				if debug_mode_enabled() then
					mod:echo("Prophet of Decay is vanishing in a cloud of gas!")
				end
				spawn_wizard_disappearance_gas(pacing, entry.unit)
			else
				table.remove(temporary_minions, index)
			end
		elseif entry.exit_effect and not entry.disappearing and mod._mission_clock >= entry.disappear_at then
			pcall(Unit.set_unit_visibility, entry.unit, false)
			entry.disappearing = true
			entry.delete_at = mod._mission_clock + 1.5
		elseif entry.disappearing and mod._mission_clock >= entry.delete_at then
			local manager = Managers.state and Managers.state.minion_spawn
			if manager and manager.despawn_minion then manager:despawn_minion(entry.unit) end
			table.remove(temporary_minions, index)
		end
	end
end

-- Route progress is PacingManager's furthest_travel_distance on main-path
-- missions; enemy count and time-since-kill are never used as a trigger.
mod:hook(PacingManager, "update", function(func, self, dt, t)
	local result = func(self, dt, t)
	Director.update_custom_boss_voice(Managers.time:time("gameplay"))
	if rising_boss_active() then process_pack_master_prime_summons() end
	if mod._rising_champions and next(mod._rising_champions) then
		local ok, err = pcall(update_rising_champions, Managers.time:time("gameplay"))
		if not ok then debug_warning("Rising Champion update failed safely: " .. tostring(err)) end
	end
	if Director._twin_bosses then
		local ok, err = pcall(Director._twin_bosses.update, t)
		if not ok then debug_warning("Twin boss update failed safely: " .. tostring(err)) end
	end
	if Director.wave_runtime_active() then
		-- Keep Expedition's director update untouched. Advance only the explicitly
		-- queued Solo Warrior encounter packet alongside the stock update.
		mod._pacing_manager = self
		mod._mission_clock = (mod._mission_clock or 0) + (tonumber(dt) or 0)
		local route_distance = mod._route_distance or 0
		if self.progression_type and self:progression_type() == "main_path" and self.get_mission_progression then
			local ok, distance = pcall(self.get_mission_progression, self)
			if ok and type(distance) == "number" then route_distance = distance end
		end
		advance_native_hordes(self, route_distance)
		mod._spawn_timer = (mod._spawn_timer or 0) - (tonumber(dt) or 0)
		if mod._spawn_timer <= 0 and mod._pending_breeds and #mod._pending_breeds > 0
			and mod._pending_breeds[1].spawn_at <= mod._mission_clock then
			spawn_one(self)
			mod._spawn_timer = 0.75
		end
		update_temporary_minions(self)
		mod._route_distance = route_distance
		return result
	end
			if not Director.player_mechanics_active() then
		if mod._mission_key then
			reset_state()
			mod._active_difficulty_tier = nil
			mod._warned_operative_view_blocked = nil
		end
		mod._active_expedition_event_id = nil
		return result
	end
	if mod._freeflight_data and not debug_mode_enabled() then mod._freeflight_data.enable_freeflight = false end

	local mission = current_mission_name()
	if mod._mission_key ~= mission then
		reset_state()
		mod._mission_key = mission
	end
	local objective_pressure_mode = current_objective_pressure_mode()
	mod._objective_pressure_mode = objective_pressure_mode
	mod._pacing_manager = self
	apply_coherency_buffs()
	mod._mission_clock = (mod._mission_clock or 0) + dt
	if not mod._chaos_wastes_outside_active then update_expedition_events(dt) end
	local progression_type = self:progression_type()
	local route_distance = mod._route_distance or 0
	if mission == "prologue" and not mod._prologue_pacing_diagnosed then
		mod._prologue_pacing_diagnosed = true
		local progression_ok, progression = pcall(self.get_mission_progression, self)
		mod:info("Solo Warrior prologue pacing: progression_type=" .. tostring(progression_type)
			.. ", progression=" .. tostring(progression_ok and progression or "unavailable"))
	end
	if progression_type ~= "main_path" then
		if mod:get("show_progress_debug") and mod._warned_progression_type ~= progression_type then
			debug_warning(mod:localize("unsupported_route_notice") .. ": " .. tostring(progression_type))
			mod._warned_progression_type = progression_type
		end
	else
		mod._warned_progression_type = nil
		route_distance = self:get_mission_progression()
		-- Route distance starts encounters even during work objectives. Skipping
		-- marks here permanently lost packets when the player crossed an objective.
		while not mod._chaos_wastes_outside_active and mod._next_route_mark and route_distance >= mod._next_route_mark do
			local crossed_stage = mod._route_stage + 1
			local route_mark = mod._next_route_mark
			if not queue_route_stage(self, crossed_stage, route_mark) then break end
			mod._route_stage = crossed_stage
			mod._next_route_mark = route_mark + Plan.random_route_interval_metres()
		end
	end
	local pending_music = mod._pending_wave_music
	local next_music = pending_music and pending_music[1]
	if next_music and next_music.spawn_at <= mod._mission_clock then
		table.remove(pending_music, 1)
		if set_wave_music(next_music.state) then mod._wave_music_end = next_music.end_at end
	end
	if mod._wave_music_end and mod._mission_clock >= mod._wave_music_end then
		if wave_music_is_active() then
			-- Keep the combat state alive through every staggered packet arrival and
			-- native Horde repeat. The stock transition to normal supplies the outro.
			mod._wave_music_end = mod._mission_clock + 10
		else
			set_wave_music("normal")
			mod._wave_music_end = nil
		end
	end
	advance_native_hordes(self, route_distance)
	update_temporary_minions(self)

	mod._spawn_timer = (mod._spawn_timer or 0) - dt
	if mod._spawn_timer <= 0 and mod._pending_breeds and #mod._pending_breeds > 0
		and mod._pending_breeds[1].spawn_at <= mod._mission_clock then
		spawn_one(self)
		mod._spawn_timer = 0.75
	end
	mod._route_distance = route_distance
	return result
end)

mod:hook(HordePacing, "_update_horde_allowance", function(func, self, ...)
	local allowed = func(self, ...)
	if (Director.active() or Director.wave_runtime_active()) and mod._native_horde_active then
		return true
	end
	return allowed
end)

-- force_next_horde sets _next_horde_at to 5, but travel-distance pacing only
-- advances _horde_timer when the player moves. A queued Solo Warrior Horde is
-- time-driven, so push its timer to the stock threshold on the next update.
mod:hook(HordePacing, "_update_horde_pacing", function(func, self, t, dt, side_id, target_side_id)
	if (Director.active() or Director.wave_runtime_active()) and mod._native_horde_active and mod._native_horde_waiting
		and type(self._next_horde_at) == "number" then
		self._horde_timer = math.max(tonumber(self._horde_timer) or 0, self._next_horde_at)
	end
	if (Director.active() or Director.wave_runtime_active()) and mod._native_horde_active and mod._current_native_horde_job then
		-- A stock Horde event can contain several wave groups; Solo Warrior should
		-- dispatch one group per event and keep its existing packet-repeat cadence.
		self._override_num_waves = SOLO_WARRIOR_HORDE_WAVES_PER_EVENT
	end
	return func(self, t, dt, side_id, target_side_id)
end)

mod:hook(HordePacing, "_evaluate_coordinated_horde_strike", function(func, self, target_side_id)
	if (Director.active() or Director.wave_runtime_active()) and mod._native_horde_active and mod._current_native_horde_job then
		-- Coordinated strikes can start multiple Horde setups at once. Keep the
		-- normal selected Horde, but skip that multi-setup branch for our event.
		return nil
	end
	return func(self, target_side_id)
end)

-- Keep vanilla HordePacing idle except during a Solo Warrior native Horde.
mod:hook(HordePacing, "update", function(func, self, ...)
	if not Director.active() and not (Director.wave_runtime_active() and mod._native_horde_active) then return func(self, ...) end
	if Director.active() and mod._hound_call_pending and mod._hound_call_expires_at
		and (mod._mission_clock or 0) >= mod._hound_call_expires_at then
		retire_native_hound_call(self, "spawn timeout")
	end
	if not mod._native_horde_active then
		local queued_horde = mod._current_native_horde_job
		local pending = mod._pending_native_hordes
		if not queued_horde and pending and pending[1]
			and pending[1].spawn_at <= (mod._mission_clock or 0) then
			queued_horde = pending[1]
		end
		-- Do not freeze an already-running stock Horde while a route event's Horde
		-- waits for it to finish. Pausing HordePacing here kept its busy flags true
		-- and could postpone the queued event until a later route mark.
		if queued_horde and native_horde_is_busy(self) then
			return func(self, ...)
		end
		-- The normal Horde update is intentionally paused between Solo Warrior
		-- events, but its allowance update must still refresh _horde_started.
		-- Otherwise that flag stays true after a finished Horde and force_next_horde
		-- silently rejects every queued repeat.
		if self._update_horde_allowance then
			local ok, err = pcall(self._update_horde_allowance, self, ...)
			if not ok then debug_warning("Could not refresh idle Horde pacing state: " .. tostring(err)) end
		end
		-- Hunting Grounds trickles are normally advanced by HordePacing.update.
		-- Advance only Solo Warrior's queued hound call while regular Hordes are idle.
		local selected_condition = mod._active_special_condition_id
		local is_hunting_grounds = is_hunting_grounds_condition(selected_condition)
		if (mod._hound_call_pending or (mod._objective_pressure_mode ~= "work" and is_hunting_grounds))
			and self._update_trickle_horde_pacing then
			local dt, t, side_id, target_side_id = ...
			local ok, err = pcall(self._update_trickle_horde_pacing, self, t, dt, side_id, target_side_id)
			if not ok and not mod._warned_hound_call_update then
				mod._warned_hound_call_update = true
				debug_warning("Could not advance native Hunting Grounds hound call: " .. tostring(err))
			end
		end
		return
	end
	local dt = select(1, ...)
	local result = func(self, ...)
	mod._native_horde_elapsed = (mod._native_horde_elapsed or 0) + (tonumber(dt) or 0)
	local horde_started = self._triggered_pre_stinger or (self._current_wave or 0) > 0 or self._coordinated_horde_strike_active
	if horde_started then mod._native_horde_waiting = false end
	-- A forced Horde can begin and complete its one stock wave inside this
	-- update. In that case current_wave and triggered_pre_stinger are already
	-- clear again, so the transient "started" state is never observable here.
	-- HordePacing increments this counter only when the event has completed.
	local horde_finished = (self._triggered_hordes or 0) > (mod._native_horde_trigger_count or 0)
		and (self._current_wave or 0) == 0 and not self._triggered_pre_stinger and not self._coordinated_horde_strike_active
	if horde_started then mod._native_horde_seen_started = true end
	if horde_finished then
		mod._native_horde_active = false
		set_solo_horde_spawn_distance(false)
		mod._native_horde_waiting = false
		mod._native_horde_elapsed = 0
		mod._native_horde_seen_started = false
		-- A new route packet can be queued while the previous Horde is active.
		-- Keep those first-Horde requests from chaining immediately and repeating
		-- the Horde callout every few seconds.
		mod._native_horde_cooldown_until = (mod._mission_clock or 0) + SOLO_WARRIOR_HORDE_POST_EVENT_COOLDOWN
	end
	return result
end)

mod:hook(HordePacing, "_spawn_trickle_horde_wave", function(func, self, side_id, target_side_id, optional_main_path_offset, optional_num_tries, template, trickle_horde, t)
	local result = func(self, side_id, target_side_id, optional_main_path_offset, optional_num_tries, template, trickle_horde, t)
	if (Director.active() or Director.wave_runtime_active()) and trickle_horde == mod._hound_call_trickle then
		if result then
			mod._hound_call_pending = false
			mod._hound_call_trickle = nil
			mod._hound_call_expires_at = nil
		else
			-- The enclosing trickle update removes this entry after stock iteration.
			-- Mutating its temporary list here could invalidate the stock for-loop.
			mod._hound_call_pending = false
			mod._hound_call_trickle = nil
			mod._hound_call_expires_at = nil
			mod:info("Retired a Solo Warrior native hound call: spawn failed")
		end
	end
	return result
end)

-- Stock trickle templates can lack a composition for the live faction/density.
-- Keep the normal Solo Warrior ambient-trickle suppression, with a narrow
-- exception for Hunting Grounds' native hound-only templates.
local function contains_hound_name(value, seen, depth)
	if type(value) == "string" then return string.find(string.lower(value), "hound", 1, true) ~= nil end
	if type(value) ~= "table" or depth > 5 or seen[value] then return false end
	seen[value] = true
	for key, child in pairs(value) do
		if contains_hound_name(key, seen, depth + 1) or contains_hound_name(child, seen, depth + 1) then return true end
	end
	return false
end

local function is_hound_trickle(trickle)
	return contains_hound_name(trickle, {}, 0)
end

mod:hook(HordePacing, "_update_trickle_horde_pacing", function(func, self, t, dt, side_id, target_side_id)
	if not Director.active() then return func(self, t, dt, side_id, target_side_id) end
	local tracked = mod._hound_call_pending and mod._hound_call_trickle
	local trickles = self._trickle_hordes or {}
	local selected = {}
	local hunting_grounds = is_hunting_grounds_condition(mod._active_special_condition_id)
	if tracked then
		for _, trickle in ipairs(trickles) do
			if trickle == tracked then selected[1] = tracked; break end
		end
	end
	if hunting_grounds then
		for _, trickle in ipairs(trickles) do
			local already_selected = tracked and trickle == tracked
			if not already_selected and is_hound_trickle(trickle) then selected[#selected + 1] = trickle end
		end
	end
	if #selected == 0 then return end
	local originally_selected = {}
	for _, trickle in ipairs(selected) do originally_selected[trickle] = true end
	self._trickle_hordes = selected
	local ok, result = pcall(func, self, t, dt, side_id, target_side_id)
	self._trickle_hordes = trickles
	local still_active = {}
	for _, trickle in ipairs(selected) do still_active[trickle] = true end
	for index = #trickles, 1, -1 do
		local trickle = trickles[index]
		local completed_custom_call = tracked and trickle == tracked and not mod._hound_call_pending
		if completed_custom_call or originally_selected[trickle] and not still_active[trickle] then
			table.remove(trickles, index)
		end
	end
	if not ok then
		if not mod._warned_hound_call_update then
			mod._warned_hound_call_update = true
			debug_warning("Could not advance Solo Warrior's native hound call: " .. tostring(result))
		end
		return
	end
	return result
end)

-- Block operative equipment and build menus only while a Solo Warrior mission is active.
local blocked_operative_views = {
	player_character_options_view = true,
	inventory_view = true,
	inventory_weapons_view = true,
	inventory_weapon_details_view = true,
	inventory_weapon_marks_view = true,
	inventory_cosmetics_view = true,
	talent_builder_view = true,
	mastery_view = true,
	masteries_overview_view = true,
}

local function is_solo_warrior_mission()
	return mod._solo_warrior_run_active == true
		and mod._solo_warrior_mission_id == current_mission_name()
end

local function realms_allows_preparation_loadout_changes()
	local realms = type(get_mod) == "function" and get_mod("Realms")
	local preparation = realms and realms._preparation
	if not preparation or type(preparation.allows_profile_changes) ~= "function" then
		return false
	end

	local ok, allowed = pcall(preparation.allows_profile_changes)

	return ok and allowed == true
end

function Director.notify_mission_options_locked()
	if mod._mission_options_lock_notified then return end
	mod._mission_options_lock_notified = true
	mod:echo(mod:localize("mission_options_disabled"))
end

local function is_blocked_operative_view(view_name)
	if type(view_name) ~= "string" then return false end
	local normalized = string.lower(view_name)
	if blocked_operative_views[normalized] then return true end
	for _, token in ipairs({ "player_character", "operative", "inventory", "loadout", "talent", "mastery", "cosmetic" }) do
		if string.find(normalized, token, 1, true) then return true end
	end
	return false
end

mod:hook(UIManager, "open_view", function(func, self, view_name, ...)
	if Director.is_mission_active() and view_name == "solo_warrior_mission_menu"
		and not mod._is_multiplayer_session_active() then
		Director.notify_mission_options_locked()
		return false
	end
	if is_solo_warrior_mission() and not debug_mode_enabled() and is_blocked_operative_view(view_name)
		and not realms_allows_preparation_loadout_changes() then
		if not mod._warned_operative_view_blocked then
			mod._warned_operative_view_blocked = true
			mod:echo(mod:localize("operative_menu_disabled"))
		end
		return false
	end
	return func(self, view_name, ...)
end)

-- Keep the game's native Auric difficulty intact, but display the selected
-- Solo Warrior tier in the tactical overlay's difficulty caption.
mod:hook_require("scripts/ui/hud/elements/tactical_overlay/hud_element_tactical_overlay", function(instance)
	if instance._solo_warrior_difficulty_caption_hooked then return end
	instance._solo_warrior_difficulty_caption_hooked = true
	local function set_solo_warrior_difficulty_caption(self)
		if not Director.active() and not Director.wave_runtime_active()
			and mod._chaos_wastes_outside_active ~= true then return end
		local widget = self._widgets_by_name and self._widgets_by_name.danger_info
		local content = widget and widget.content
		if not content then return end
		local tier = difficulty_tier()
		local difficulty_name = Utf8.upper(mod:localize(string.format("hud_tier_%02d", tier)))
		if content.difficulty_name ~= difficulty_name then content.difficulty_name = difficulty_name end
	end
	mod:hook_safe(instance, "_set_difficulty_icons", set_solo_warrior_difficulty_caption)
	mod:hook_safe(instance, "_sync_mission_info", function(self)
		if mod._chaos_wastes_outside_active ~= true then return end
		local widget = self._widgets_by_name and self._widgets_by_name.mission_info
		local content = widget and widget.content
		if not content then return end
		local mode_name = mod:localize("chaos_wastes")
		content.mission_name = Utf8.upper(mode_name)
		content.mission_type = mode_name
	end)
	-- Tactical overlay content may be initialized in the hub before the selected
	-- Expedition starts. Refresh the caption while that explicit run is active.
	mod:hook_safe(instance, "update", set_solo_warrior_difficulty_caption)
end)

-- Suppress only ambient specials and roamers. Stock MonsterPacing keeps
-- triggering regular monsters, patrols, and resting Daemonhosts along the route.
local function has_solo_weakened_monster_slot(specials_pacing)
	for _, slot in ipairs(specials_pacing._specials_slots or {}) do
		if slot._solo_warrior_monster_stage then return true end
	end
	return false
end

local function update_solo_weakened_monster_slots(func, self, ...)
	local frozen_slots = {}
	for _, slot in ipairs(self._specials_slots or {}) do
		if not slot._solo_warrior_monster_stage and not slot.spawned and not slot.spawner_queue_id then
			frozen_slots[#frozen_slots + 1] = {
				slot = slot,
				spawn_timer = slot.spawn_timer,
				foreshadow_stinger_timer = slot.foreshadow_stinger_timer,
			}
			slot.spawn_timer = math.huge
			slot.foreshadow_stinger_timer = math.huge
		end
	end
	local previous_injected_only = self._only_update_injected_specials
	local previous_update_flag = mod._solo_warrior_weakened_monster_update
	self._only_update_injected_specials = true
	mod._solo_warrior_weakened_monster_update = true
	local ok, result = pcall(func, self, ...)
	mod._solo_warrior_weakened_monster_update = previous_update_flag
	self._only_update_injected_specials = previous_injected_only
	for _, frozen in ipairs(frozen_slots) do
		frozen.slot.spawn_timer = frozen.spawn_timer
		frozen.slot.foreshadow_stinger_timer = frozen.foreshadow_stinger_timer
	end
	if not ok then error(result) end
	return result
end

for _, method_name in ipairs({ "_update_rush_prevention", "_update_loner_prevention", "_update_speed_running_prevention" }) do
	if type(SpecialsPacing[method_name]) == "function" then
		mod:hook(SpecialsPacing, method_name, function(func, self, ...)
			if mod._solo_warrior_weakened_monster_update then return end
			return func(self, ...)
		end)
	end
end

for _, subsystem in ipairs({ SpecialsPacing, RoamerPacing }) do
	local is_specials_pacing = subsystem == SpecialsPacing
	mod:hook(subsystem, "update", function(func, self, ...)
		if not Director.active() then return func(self, ...) end
		if is_specials_pacing and has_solo_weakened_monster_slot(self) then
			return update_solo_weakened_monster_slots(func, self, ...)
		end
		local condition_id = mod._active_special_condition_id
		local permits_condition_specials = is_specials_pacing and type(condition_id) == "string"
			and (is_sniper_gauntlet_mission()
				or condition_id == "flash_mission_01"
				or string.find(condition_id, "burster", 1, true)
				or string.find(condition_id, "pox", 1, true)
				or string.find(condition_id, "bubonic", 1, true)
				or string.find(condition_id, "toxic", 1, true)
				or string.find(condition_id, "gas", 1, true)
				or string.find(condition_id, "plasma", 1, true))
		if permits_condition_specials then return func(self, ...) end
		return
	end)
end

-- Keep mission-authored work-objective attacks, but make their timer-driven
-- waves arrive in separated bursts. Survival/purge objectives keep stock pacing.
local TRAIN_OBJECTIVE_WAVE_GAP_MIN = 45
local TRAIN_OBJECTIVE_WAVE_GAP_MAX = 60
local OBJECTIVE_AUTO_EVENT_SIZE_MULTIPLIER = 1.2

local function cwo_site_group_for_auto_event(position, owning_level)
	if not mod._chaos_wastes_outside_active or not mod._cwo_find_site_group then return nil end
	return mod._cwo_find_site_group(position, owning_level)
end

local function cwo_site_event_active(event_data)
	local group_id = event_data and event_data._solo_warrior_cwo_site_group
	local entry = group_id and mod._cwo_site_work_groups and mod._cwo_site_work_groups[group_id]
	return mod._chaos_wastes_outside_active and entry and entry.committed
end

local function adjust_auto_event_size(event_data, multiplier)
	if not event_data._solo_warrior_size_adjusted then
		event_data.size_multiplier = (tonumber(event_data.size_multiplier) or 1) * multiplier
		event_data._solo_warrior_size_adjusted = true
	end
end

local function objective_wave_gap(event_data)
	if mod._chaos_wastes_outside_active then
		return cwo_site_event_active(event_data) and math.random(75, 100) or nil
	end
	if mod._objective_pressure_mode == "work" then
		if mod._rolling_steel_timer_disabled then
			return math.random(TRAIN_OBJECTIVE_WAVE_GAP_MIN, TRAIN_OBJECTIVE_WAVE_GAP_MAX)
		end
		return math.random(75, 100)
	end
	return nil
end

mod:hook(AutoEvent, "request_auto_event", function(func, self, params, debug_position)
	local uuid = func(self, params, debug_position)
	local event_data = uuid and self._active_events and self._active_events[uuid]
	if event_data then
		local safe_room = mod._chaos_wastes_outside_active and params
			and params.intial_cooldown_multiplier_value == "safe_room"
		if safe_room then event_data._solo_warrior_cwo_safe_room = true end
		local cwo_group = not safe_room and cwo_site_group_for_auto_event(params and params.worldposition, params and params.owning_level)
		if cwo_group then
			event_data._solo_warrior_cwo_site_group = cwo_group
			adjust_auto_event_size(event_data, 0.55)
		elseif Director.active() and not is_orthus_offensive() then
			local size_multiplier = OBJECTIVE_AUTO_EVENT_SIZE_MULTIPLIER
			if mod._objective_pressure_mode == "work" then
				size_multiplier = 0.55
			elseif mod._objective_pressure_mode == "survival" then
				size_multiplier = 1.45
			end
			adjust_auto_event_size(event_data, size_multiplier)
		end
	end
	return uuid
end)

mod:hook(AutoEvent, "execute", function(func, self, physics_world, nav_world, side, target_side, position, event_data)
	local prior_groups = type(event_data) == "table" and event_data.groups and #event_data.groups or 0
	local result = func(self, physics_world, nav_world, side, target_side, position, event_data)
	if mod._chaos_wastes_outside_active and type(event_data) == "table" and event_data.groups
		and #event_data.groups > prior_groups and mod._cwo_on_stock_auto_event_wave then
		mod._cwo_on_stock_auto_event_wave(event_data)
	end
	if type(event_data) == "table" and ((Director.active() and not is_orthus_offensive()) or cwo_site_event_active(event_data)) then
		local now = Managers.time:time("gameplay")
		local gap = objective_wave_gap(event_data)
		event_data._solo_warrior_next_wave_at = gap and (now + gap) or nil
	end
	return result
end)

mod:hook(AutoEvent, "update", function(func, self, dt, t)
	local ordinary_run = Director.active() and not is_orthus_offensive()
	local cwo_run = mod._chaos_wastes_outside_active == true
	if not ordinary_run and not cwo_run then return func(self, dt, t) end
	for _, event_data in pairs(self._active_events or {}) do
		if cwo_run and not event_data._solo_warrior_cwo_safe_room
			and not event_data._solo_warrior_cwo_site_group and event_data.position then
			local group_id = cwo_site_group_for_auto_event(event_data.position:unbox(), event_data.level_reference)
			if group_id then
				event_data._solo_warrior_cwo_site_group = group_id
				adjust_auto_event_size(event_data, 0.55)
			end
		end
		local next_wave_at = event_data._solo_warrior_next_wave_at
		local work_event = (ordinary_run and mod._objective_pressure_mode == "work") or (cwo_run and cwo_site_event_active(event_data))
		if not work_event then
			event_data._solo_warrior_next_wave_at = nil
		elseif next_wave_at then
			if t < next_wave_at then
				event_data.wave_cooldown = math.max(event_data.wave_cooldown or 0, next_wave_at)
			else
				event_data._solo_warrior_next_wave_at = nil
			end
		end
	end
	return func(self, dt, t)
end)

-- Terror trickles use their own repeating timer, independent from AutoEvent.
-- Stretch the stock interval after each authored group; keep its composition,
-- start/stop flow events, and objective completion logic unchanged.
mod:hook(TerrorEventManager, "_update_terror_trickle", function(func, self, dt, t)
	if not Director.active() or is_orthus_offensive() then return func(self, dt, t) end
	local data = self._terror_trickle_data
	local previous_wave = data and data.wave_counter
	local result = func(self, dt, t)
	local gap = objective_wave_gap()
	if gap and data and previous_wave ~= nil and data.wave_counter ~= previous_wave then
		local wave_timer = tonumber(data.wave_timer) or 0
		if wave_timer < gap then
			data.wave_timer = gap
			data._solo_warrior_work_gap = true
		end
	elseif not gap and data and data._solo_warrior_work_gap then
		-- Remove only the delay Solo Warrior added if the objective changes to
		-- travel/survival before that work gap has elapsed.
		data.wave_timer = 0
		data._solo_warrior_work_gap = nil
	end
	return result
end)

mod:hook(TerrorEventManager, "start_terror_trickle", function(func, self, template_name, spawner_group, delay, ...)
	if Director.active() and mod._rolling_steel_timer_disabled and mod._objective_pressure_mode == "work" then
		delay = math.max(tonumber(delay) or 0, TRAIN_AUTHORED_EVENT_GAP)
	end
	return func(self, template_name, spawner_group, delay, ...)
end)

if SoloPlay then
	local function clear_campaign_launch_marker()
		mod._solo_warrior_campaign_launch_pending = nil
		mod._solo_warrior_campaign_launch_node_id = nil
		mod._solo_warrior_campaign_debug_launch = nil
	end
	local function cancel_cwo_launch(reason)
		if mod._chaos_wastes_outside_launch_pending and mod._cwo_abort_launch then
			mod._cwo_abort_launch(reason)
		end
	end

	-- Solo Play owns mission selection. Prepare Rolling Steel's no-deadline
	-- objective before session boot; ordinary missions keep stock objectives.
	mod:hook(SoloPlay, "start_game", function(func, mode)
		local requested_mission = SoloPlay.parse_mission_params(SoloPlay:get("choose_mission"))
		Director.on_mission_launch_requested(requested_mission)
		-- Only a launch explicitly requested by Solo Warrior's own menu may
		-- change Solo Play behavior; ordinary Solo Play passes through untouched.
		if not mod._solo_warrior_launch_pending then
			local cwo_state = mod._run_state
			if cwo_state and (cwo_state.launch_pending or cwo_state.active)
				and mod._cwo_abort_launch then
				mod._cwo_abort_launch("another Solo Play launch")
			end
			clear_campaign_launch_marker()
			return func(mode)
		end
		if mode == "havoc" then
			cancel_cwo_launch("unsupported launch mode")
			mod._solo_warrior_launch_pending = nil
			clear_campaign_launch_marker()
			mod:echo(mod:localize("unsupported_mode_notice"))
			return
		end
		if mode ~= "normal" then
			cancel_cwo_launch("unsupported launch mode")
			Director.restore_bot_restrictions()
			mod._solo_warrior_launch_pending = nil
			clear_campaign_launch_marker()
			mod:echo(mod:localize("unsupported_mode_notice"))
			return
		end
		if not SoloPlay.can_start_game() then
			cancel_cwo_launch("Solo Play cannot start")
			Director.restore_bot_restrictions()
			mod._solo_warrior_launch_pending = nil
			clear_campaign_launch_marker()
			return func(mode)
		end
		local selected = requested_mission
		if is_excluded_mission(selected) then
			cancel_cwo_launch("excluded mission")
			mod._solo_warrior_launch_pending = nil
			clear_campaign_launch_marker()
			mod:echo(mod:localize("rolling_steel_notice"))
			return
		end
		local mission_template = MissionTemplates[selected]
		local external_expedition = mod._chaos_wastes_outside_launch_pending == true
			and mission_template and mission_template.mechanism_name == "expedition"
		if not is_supported_operation(mission_template, selected) and not external_expedition then
			cancel_cwo_launch("unsupported mission")
			mod._solo_warrior_launch_pending = nil
			clear_campaign_launch_marker()
			mod:echo(mod:localize("operations_only_notice"))
			return
		end
		if selected == "op_train" or selected == "mission_op_train"
			or string.find(string.lower(tostring(selected or "")), "rolling_steel", 1, true) then
			if not set_rolling_steel_timer_disabled(true) then
				cancel_cwo_launch("mission preparation failed")
				mod._solo_warrior_launch_pending = nil
				clear_campaign_launch_marker()
				mod:echo(mod:localize("rolling_steel_timer_disable_failed"))
				return
			end
		else
			set_rolling_steel_timer_disabled(false)
		end
		mark_solo_warrior_run(selected)
		if external_expedition then
			mod._chaos_wastes_outside_launch_pending = nil
			mod._active_expedition_event_id = nil
			mod._menu_expedition_event_id = "none"
		end
		mod._solo_warrior_campaign_active = mod._solo_warrior_campaign_launch_pending == true
		mod._solo_warrior_campaign_node_id = mod._solo_warrior_campaign_active
			and mod._solo_warrior_campaign_launch_node_id or nil
		mod._solo_warrior_campaign_had_multiple_players = false
		local realms = mod._realms_integration
		if mod._solo_warrior_campaign_active and realms
			and type(realms.reset_campaign_player_history) == "function" then
			realms.reset_campaign_player_history()
		end
		mod._solo_warrior_debug_campaign_run = mod._solo_warrior_campaign_active
			and mod._solo_warrior_campaign_debug_launch == true or nil
		mod._solo_warrior_campaign_launch_pending = nil
		mod._solo_warrior_campaign_launch_node_id = nil
		mod._solo_warrior_campaign_debug_launch = nil
		mod:info("Solo Warrior launch marker: campaign=" .. tostring(mod._solo_warrior_campaign_active)
			.. ", node=" .. tostring(mod._solo_warrior_campaign_node_id or "none"))
		if selected == "prologue" then
			-- Tancred Bastion's scripted companions are part of onboarding.
			-- Keep the Solo Warrior run marker for waves/rules, but leave all bot
			-- settings and Solo Play's mission brief untouched on this mission.
			remove_prologue_training_modifiers()
			mod:info("Solo Warrior prologue: keeping story bots enabled")
		else
			disable_solo_bots(selected)
		end
		return func(mode)
	end)

	-- All standard operations use the Auric Damnation baseline. The prologue
	-- keeps the stock onboarding context and uses the chosen tier only for our
	-- finite route encounters.
	mod:hook(SoloPlay, "gen_normal_mission_context", function(func)
		local context = func()
		if mod._solo_warrior_launch_pending and type(context) == "table" then
			-- Solo Play defines this override too, but enforce it here because the
			-- authored Orthus flow gates Karnak spawns and barriers on this flag.
			if context.mission_name == "km_enforcer_twins" then
				context.pacing_control = context.pacing_control or {}
				context.pacing_control.activate_twins = true
			end
			local tier = math.max(0, math.min(3, math.floor(tonumber(mod:get("difficulty_tier")) or 1)))
			mod._active_difficulty_tier = tier
			if context.mission_name == "prologue" then
				-- The game's dedicated prologue launcher sets these onboarding fields.
				-- Solo Play's generic mission context omits them, which can route the
				-- DLC-class Zola sequence through the wrong startup path.
				context.singleplay_type = "onboarding"
				context.challenge_level = 1
				context.circumstance_name = "default"
				mod:info("Solo Warrior prologue launch: preserving onboarding flow; tier=" .. tostring(tier))
			else
				context.challenge = 5
				context.resistance = 5
				local chosen = mod._menu_circumstance_id
				-- Keep mission-specific circumstances from Solo Play when the user
				-- selects Default. Orthus requires player_journey_010 for its authored
				-- Karnak encounter; replacing it with nil leaves the twins and gates off.
				if chosen and chosen ~= "default" then
					context.circumstance_name = chosen
				end
				if context.mission_name == "km_enforcer_twins" then
					mod:info("Orthus launch context: circumstance=" .. tostring(context.circumstance_name)
						.. ", activate_twins=" .. tostring(context.pacing_control and context.pacing_control.activate_twins))
				end
			end
			local selected_expedition = context.mission_name == "prologue" and "none"
				or mod._menu_expedition_event_id or "none"
			if selected_expedition ~= "none" and selected_expedition ~= "lightning"
				and selected_expedition ~= "sand_vortex" and selected_expedition ~= "nurgle_flies" then
				debug_warning("Ignoring unknown Solo Warrior Expedition Event: " .. tostring(selected_expedition))
				selected_expedition = "none"
			end
			mod._active_expedition_event_id = selected_expedition
			mod:info("Solo Warrior mission settings: mission=" .. tostring(context.mission_name)
				.. ", circumstance=" .. tostring(context.circumstance_name)
				.. ", expedition=" .. tostring(selected_expedition)
				.. ", tier=" .. tostring(tier))
			mod._solo_warrior_launch_pending = nil
		end
		return context
	end)
end

function Director.reset()
	restore_guarantee_weapon_swap()
	set_rolling_steel_timer_disabled(false)
	reset_state()
	mod._active_special_condition_id = nil
	mod._active_difficulty_tier = nil
	mod._solo_warrior_multiplayer_active = nil
	mod._solo_warrior_campaign_active = nil
	mod._solo_warrior_campaign_node_id = nil
	mod._solo_warrior_debug_campaign_run = nil
	mod._solo_warrior_campaign_launch_pending = nil
	mod._solo_warrior_campaign_launch_node_id = nil
	mod._solo_warrior_campaign_debug_launch = nil
	mod._warned_operative_view_blocked = nil
end

mod.request_finite_encounter = Director.request_finite_encounter

Director._twin_bosses = mod:io_dofile("SoloWarrior/scripts/mods/SoloWarrior/twin_bosses")(mod, Director)
return Director
