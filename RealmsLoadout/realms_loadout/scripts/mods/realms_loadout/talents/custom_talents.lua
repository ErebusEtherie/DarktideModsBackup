local ProfileMerge = get_mod("realms_loadout"):io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/profile_merge")
local mod = get_mod("realms_loadout")

local MatchmakingConstants = require("scripts/settings/network/matchmaking_constants")
local PlayerTalents = require("scripts/utilities/player_talents/player_talents")
local ProfileUtils = require("scripts/utilities/profile_utils")
local Storage = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/storage")
local WorkspacePresets = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/workspace_presets")
local PresetStore = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/talent_preset_store")
local Promise = require("scripts/foundation/utilities/promise")
local TalentLayoutParser = require("scripts/ui/views/talent_builder_view/utilities/talent_layout_parser")
local TalentBuilderView = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/workspace_talent_view")
local InventoryBackgroundView = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/workspace_talent_adapter")

local HOST_TYPES = MatchmakingConstants.HOST_TYPES
local TalentRules = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/talent_rules")
local TalentEffects = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/talent_effects")
TalentEffects.install(mod)
local AuraLoadout = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/aura_loadout")
local CharacterSheet = require("scripts/utilities/character_sheet")
local TalentSync = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/realms_talent_sync")
-- Realms keeps one peer-joined/left callback per mod, so both RL protocols
-- subscribe through one shared dispatcher instead of replacing each other.
local PeerEvents = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/realms_peer_events")
local TalentStatus = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/talent_status_ui")
local UIWidget = require("scripts/managers/ui/ui_widget")
local PROTOCOL_VERSION = TalentSync.VERSION
local BUILD_STORAGE_SETTING = "tamm_custom_talent_builds_v1"
local GUEST_BUILD_STORAGE_SETTING = "tamm_realms_talent_builds_v2"
local MIGRATION_SETTING = "tamm_wote_migration_v1"
local MAX_NETWORK_NODES = 160
local MIN_TALENT_POINTS = 30
local MAX_TALENT_POINTS = 99

local state = mod:persistent_table("tamm_custom_talents")
local talent_views = setmetatable({}, { __mode = "k" })
local inventory_views = setmetatable({}, { __mode = "k" })

state.connection = nil
state.host_reconcile_pending = true
state.host_reconcile_synchronizer = nil
state.host_rules_revision = state.host_rules_revision or 1
state.network_registered = false
state.official_bot_profiles = state.official_bot_profiles or {}
state.official_profiles = state.official_profiles or {}
state.official_profile_connections = state.official_profile_connections or {}
state.official_profile_players = state.official_profile_players or {}
state.remote_profile_takeovers = state.remote_profile_takeovers or {}
state.session_rules = nil
state.suspended = false
state.allow_suspended_profile_restore = false
state.editor = nil
state.rules_host = nil
state.host_player_rules = {}
state.rules_serial = state.host_rules_revision
state.host_own_rules_revision = state.host_rules_revision
mod._realms_profile_writes_suspended = false

local function clone_map(source)
	local result = {}

	if type(source) == "table" then
		for key, value in pairs(source) do
			result[key] = value
		end
	end

	return result
end

local function normalize_peer_id(peer_id)
	return peer_id and string.lower(tostring(peer_id)) or nil
end

local function local_peer_id()
	local player = Managers.player and Managers.player:local_player_safe(1)
	return player and normalize_peer_id(player:peer_id())
end

local function setting_enabled(setting_id)
	return mod:is_enabled() and mod._settings[setting_id] == true
end

local function talent_points_setting(setting_id)
	local value = tonumber(mod._settings[setting_id]) or MIN_TALENT_POINTS
	local minimum = setting_id == "local_talent_points" and 0 or MIN_TALENT_POINTS

	return math.clamp(math.floor(value + 0.5), minimum, MAX_TALENT_POINTS)
end

local function profile_archetype_name(profile)
	local archetype = profile and profile.archetype

	return type(archetype) == "table" and archetype.name or archetype
end

local function profile_layout(profile, field)
	local archetype = profile and profile.archetype
	local layout_key = field == "specialization_nodes" and "specialization_talent_layout_file_path" or "talent_layout_file_path"
	local layout_path = type(archetype) == "table" and archetype[layout_key]

	return layout_path and require(layout_path) or nil, layout_key
end

local function profile_key(peer_id, local_player_id)
	return string.format("%s|%s", normalize_peer_id(peer_id) or "local", tostring(local_player_id or 1))
end

local function current_connection()
	local connection_manager = Managers.connection

	return connection_manager and (connection_manager._connection_host or connection_manager._connection_client) or nil
end

local function is_realms_host()
	local context = mod.session_context()

	return context.is_realms and context.is_realms_host
end

local function is_realms_client()
	local context = mod.session_context()

	return context.is_realms and context.is_realms_client
end

local function is_custom_talent_host_session()
	local context = mod.session_context()

	return context.is_solo_play or context.is_realms_host
end

local function local_scope_enabled()
	return setting_enabled("enable_custom_talent_points")
		and setting_enabled("enable_local_custom_talents")
end

local function transaction_owns_realms_profiles()
	return mod._realms_loadout_transaction_v2 == true and (is_realms_host() or is_realms_client())
end

local function bot_scope_enabled()
	return setting_enabled("enable_custom_talent_points")
		and setting_enabled("enable_bot_custom_talents")
end

local function realms_scope_enabled()
	return setting_enabled("enable_custom_talent_points")
end

local function is_own_player(player)
	local player_manager = Managers.player
	local local_player = player_manager and player_manager:local_player_safe(1)

	return player ~= nil and player == local_player
end

local function received_host_rules()
	if state.network_role ~= "client" then return nil end
	local connection = Managers.connection
	local host = connection and normalize_peer_id(connection:host())
	if current_connection() == state.connection and host == state.rules_host then
		return state.session_rules
	end
	return nil
end

local function custom_talent_ui_enabled(player)
	if not is_own_player(player) or not local_scope_enabled() then
		return false
	end

	local context = mod.session_context()
	local game_mode_name = context.game_mode_name
	local is_safe_edit_location = game_mode_name == "hub"
		or context.is_main_menu
		or game_mode_name == "prologue_hub"
		or game_mode_name == "shooting_range"
		or context.is_solo_play
		or context.is_realms_host
		or context.is_realms_client

	return is_safe_edit_location
end

local configured_player_rules, native_talent_points

local function stimm_setting()
  return math.clamp(math.floor(tonumber(mod._settings.stimm_points) or 30), 0, 103)
end

local function custom_talent_ui_cap(player, captured, field, rules)
	local specialization = field == "specialization_nodes"
	if rules then
		local cap = rules.enabled and rules[specialization and "stimm_points" or "realms_player_points"]
		if cap and cap >= 0 then return cap end
	elseif custom_talent_ui_enabled(player) then
		return specialization and stimm_setting() or talent_points_setting("local_talent_points")
	end
	return select(specialization and 2 or 1, native_talent_points(player, captured)) or 0
end

local function local_selection_rules()
	return {
		stimm_points = stimm_setting(),
		unlock_all_auras = setting_enabled("unlock_all_auras"),
		unlock_all_keystones = setting_enabled("unlock_all_keystones"),
	}
end

configured_player_rules = function(peer)
	peer = normalize_peer_id(peer)
	local own = peer ~= nil and peer == local_peer_id()
	local override = is_realms_host() and state.host_player_rules[peer] or nil
	return {
		enabled = not state.network_closed and (own and local_scope_enabled() or not own and realms_scope_enabled()),
		stimm_points = override and override.stimm_points or stimm_setting(),
		realms_player_points = override and override.points or talent_points_setting("local_talent_points"),
		unlock_all_auras = override and override.auras or not override and setting_enabled("unlock_all_auras") or false,
		unlock_all_keystones = override and override.keystones or not override and setting_enabled("unlock_all_keystones") or false,
		revision = math.max(state.host_rules_revision, override and override.revision or 0,
			own and state.host_own_rules_revision or 0),
	}
end

local function selection_rules()
	if is_realms_client() then return received_host_rules() or {} end
	return is_realms_host() and configured_player_rules(local_peer_id()) or local_selection_rules()
end

local function talent_editor_limits(player, captured, field)
	local rules = is_realms_host() and configured_player_rules(local_peer_id())
	return custom_talent_ui_cap(player, captured, field, rules), custom_talent_ui_enabled(player) and (rules or local_selection_rules()) or {}
end

local function owns_custom_editor(player)
	-- This predicate belongs to RL's private editor, not the live profile.
	return is_own_player(player) and (is_realms_client() or custom_talent_ui_enabled(player))
end

mod:hook(CharacterSheet, "class_loadout", function(func, profile, destination, force_base, talents, mute_log)
	if mod:is_enabled() and not force_base and type(talents) == "table"
		and profile and profile.archetype and profile.archetype.talent_layout_file_path
		and ((profile._rl_talent_view and profile._rl_talent_view == TalentBuilderView)
			or TalentEffects.owns_talents(profile, talents)) then
		profile = TalentEffects.companion_profile(profile, talents, TalentRules)
		return AuraLoadout.build(func, profile, destination, force_base, talents, mute_log)
	end
	return func(profile, destination, force_base, talents, mute_log)
end)

local function layout_node_maps(layout)
	local by_name = {}
	local talent_to_name = {}
	local nodes = layout and layout.nodes or {}

	for i = 1, #nodes do
		local node = nodes[i]

		by_name[node.widget_name] = node

		if node.talent and node.talent ~= "not_selected" then
			talent_to_name[node.talent] = node.widget_name
		end
	end

	return by_name, talent_to_name
end

local function points_spent(nodes_by_name, selected_nodes)
	local total = 0

	for widget_name, tier in pairs(selected_nodes) do
		local node = nodes_by_name[widget_name]

		if node then
			total = total + tier * (node.cost or 1)
		end
	end

	return total
end

local function points_spent_in_group(nodes_by_name, selected_nodes, group_name, excluded_widget_name)
	local total = 0

	for widget_name, tier in pairs(selected_nodes) do
		local node = nodes_by_name[widget_name]

		if node and node.group_name == group_name and widget_name ~= excluded_widget_name then
			total = total + tier * (node.cost or 1)
		end
	end

	return total
end

local function parent_unlocks_child(parent, selected_nodes)
	if not parent then
		return false
	end
	if parent.type == "start" then
		return true
	end

	local tier = selected_nodes[parent.widget_name]

	if not tier then
		return false
	end

	local requirements = parent.requirements or {}
	local unlock_points = requirements.children_unlock_points or 0

	return tier * (parent.cost or 1) >= unlock_points
end

local function reachable_nodes_from_start(selected_nodes, nodes_by_name)
	local reachable = {}
	local children_by_parent = {}
	local remaining_required_parents = {}
	local queue = {}

	for widget_name, node in pairs(nodes_by_name) do
		local parents = node.parents or {}

		remaining_required_parents[widget_name] = #parents

		for i = 1, #parents do
			local parent_name = parents[i]
			local children = children_by_parent[parent_name]

			if not children then
				children = {}
				children_by_parent[parent_name] = children
			end

			children[#children + 1] = widget_name
		end

		if node.type == "start" or #parents == 0 then
			reachable[widget_name] = true
			queue[#queue + 1] = widget_name
		end
	end

	-- Traverse every node and edge at most once. Talent layouts contain many
	-- converging paths, so recursively enumerating paths becomes exponential
	-- for large Bot autofill builds even when the graph itself is acyclic.
	local queue_index = 1

	while queue_index <= #queue do
		local parent_name = queue[queue_index]
		local parent = nodes_by_name[parent_name]

		queue_index = queue_index + 1

		if parent_unlocks_child(parent, selected_nodes) then
			local children = children_by_parent[parent_name] or {}

			for i = 1, #children do
				local child_name = children[i]

				if not reachable[child_name] then
					local child = nodes_by_name[child_name]
					local requirements = child and child.requirements or {}

					if requirements.all_parents_chosen == true then
						remaining_required_parents[child_name] = remaining_required_parents[child_name] - 1

						if remaining_required_parents[child_name] == 0 then
							reachable[child_name] = true
							queue[#queue + 1] = child_name
						end
					else
						reachable[child_name] = true
						queue[#queue + 1] = child_name
					end
				end
			end
		end
	end

	return reachable
end

local function validate_selected_nodes(profile, selected_nodes, cap, rules, field)
	local layout = profile_layout(profile, field)
	rules = rules or selection_rules()

	if not layout then
		if field == "specialization_nodes" and type(selected_nodes) == "table" and not next(selected_nodes) then return {}, nil, 0 end
		return nil, "The current archetype has no talent layout"
	end
	if type(selected_nodes) ~= "table" then
		return nil, "Selected talent nodes are not a table"
	end

	local nodes_by_name, talent_to_name = layout_node_maps(layout)
	local sanitized = {}
	local selected_count = 0

	for widget_name, tier in pairs(selected_nodes) do
		selected_count = selected_count + 1

		if selected_count > MAX_NETWORK_NODES then
			return nil, "Selected talent node count exceeds the safety limit"
		end
		if type(widget_name) ~= "string" or type(tier) ~= "number" or tier % 1 ~= 0 or tier < 1 then
			return nil, "Selected talent node data is malformed"
		end

		local node = nodes_by_name[widget_name]

		if not node then
			return nil, "Selected talent node is not present in the current layout"
		end
		if node.type == "start" then
			return nil, "Starting nodes cannot be selected"
		end

		local cost = node.cost or 1
		local max_points = node.max_points or 0
		local node_points = cost == 0 and tier or tier * cost

		if node_points > max_points then
			return nil, "Selected talent node exceeds its point limit"
		end

		sanitized[widget_name] = tier
	end

	cap = math.clamp(math.floor(tonumber(cap) or MIN_TALENT_POINTS), 0, field == "specialization_nodes" and 103 or MAX_TALENT_POINTS)

	local total_points = points_spent(nodes_by_name, sanitized)

	if total_points > cap then
		return nil, string.format("Talent build spends %d points but the host allows %d", total_points, cap)
	end

	if not TalentRules.valid_target_slots(profile.archetype, layout, sanitized) then
		return nil, "Talent build selects conflicting abilities for the same target slot"
	end

	local exclusive_groups = {}
	local reachable_nodes = reachable_nodes_from_start(sanitized, nodes_by_name)

	for widget_name in pairs(sanitized) do
		local node = nodes_by_name[widget_name]
		local requirements = node.requirements or {}
		local exclusive_group = TalentRules.exclusive_group(node, rules)

		if exclusive_group and exclusive_group ~= "" then
			if exclusive_groups[exclusive_group] then
				return nil, "Talent build selects more than one node in an exclusive group"
			end

			exclusive_groups[exclusive_group] = widget_name
		end

		local incompatible_talent = TalentRules.incompatible_talent(node, rules)

		if incompatible_talent and incompatible_talent ~= "" then
			local incompatible_widget = talent_to_name[incompatible_talent]

			if incompatible_widget and sanitized[incompatible_widget] then
				return nil, "Talent build contains incompatible talents"
			end
		end

		local min_points_spent = requirements.min_points_spent or 0
		local min_points_spent_in_group = requirements.min_points_spent_in_group

		if min_points_spent > 0 then
			local available_requirement_points

			if min_points_spent_in_group and min_points_spent_in_group ~= "" then
				available_requirement_points = points_spent_in_group(
					nodes_by_name,
					sanitized,
					min_points_spent_in_group,
					widget_name
				)
			else
				available_requirement_points = total_points - sanitized[widget_name] * (node.cost or 1)
			end

			if available_requirement_points < min_points_spent then
				return nil, "Talent build does not meet a minimum-points requirement"
			end
		end

		if not reachable_nodes[widget_name] then
			return nil, "Talent build contains a node that is not connected to a starting node"
		end
	end

	return sanitized, nil, total_points, layout
end

local function filtered_profile_nodes(profile, selected_nodes, field)
	local layout = profile_layout(profile, field)
	selected_nodes = selected_nodes or profile and profile.selected_nodes or {}
	local result = {}

	if not layout then
		return result
	end

	for i = 1, #layout.nodes do
		local widget_name = layout.nodes[i].widget_name
		local tier = selected_nodes[widget_name]

		if layout.nodes[i].type ~= "start" and type(tier) == "number" and tier > 0 then
			result[widget_name] = tier
		end
	end

	return result
end

local function sorted_layout_nodes(layout, salt)
	-- Sorting changes the array order, never the native node definitions.
	local result = clone_map(layout.nodes)

	local function salted_score(widget_name)
		local value = tostring(salt or "") .. tostring(widget_name or "")
		local score = 0

		for i = 1, #value do
			score = (score * 33 + string.byte(value, i)) % 2147483647
		end

		return score
	end

	table.sort(result, function(left, right)
		local left_y = left.y or 0
		local right_y = right.y or 0

		if left_y ~= right_y then
			return left_y < right_y
		end

		local left_score = salted_score(left.widget_name)
		local right_score = salted_score(right.widget_name)

		if left_score ~= right_score then
			return left_score < right_score
		end

		return tostring(left.widget_name) < tostring(right.widget_name)
	end)

	return result
end

local function project_nodes_to_cap(profile, desired_nodes, cap, salt, rules, field)
	local layout = profile_layout(profile, field)

	if not layout then
		return {}
	end

	local candidates = sorted_layout_nodes(layout, salt)
	local projected = {}
	local progress = true

	while progress do
		progress = false

		for i = 1, #candidates do
			local node = candidates[i]
			local widget_name = node.widget_name
			local desired_tier = desired_nodes[widget_name] or 0
			local current_tier = projected[widget_name] or 0

			if current_tier < desired_tier then
				local trial = clone_map(projected)

				trial[widget_name] = current_tier + 1

				if validate_selected_nodes(profile, trial, cap, rules, field) then
					projected = trial
					progress = true
				end
			end
		end
	end

	return projected
end

local function autofill_nodes(profile, starting_nodes, cap, salt)
	local layout = profile_layout(profile)

	if not layout then
		return starting_nodes
	end

	local selected = project_nodes_to_cap(profile, starting_nodes, cap, salt)
	local candidates = sorted_layout_nodes(layout, salt)
	local progress = true

	while progress do
		progress = false

		for i = 1, #candidates do
			local node = candidates[i]
			local widget_name = node.widget_name
			local cost = node.cost or 1
			local current_tier = selected[widget_name] or 0
			local max_tier = cost == 0 and (node.max_points or 0) or math.floor((node.max_points or 0) / cost)

			if current_tier < max_tier then
				local trial = clone_map(selected)

				trial[widget_name] = current_tier + 1

				if validate_selected_nodes(profile, trial, cap) then
					selected = trial
					progress = true
				end
			end
		end
	end

	return selected
end

local function builds_storage(storage_key)
	local builds = mod:get(storage_key or BUILD_STORAGE_SETTING)

	return type(builds) == "table" and builds or {}
end

local function migrate_wote_settings_once()
	if mod:get(MIGRATION_SETTING) == true then
		return
	end

	local success, old_mod = pcall(get_mod, "WillOfTheEmperor")

	if success and old_mod then
		local old_builds = old_mod:get("custom_talent_builds_v1")

		if type(old_builds) == "table" and next(builds_storage()) == nil then
			mod:set(BUILD_STORAGE_SETTING, table.clone_instance(old_builds))
		end

		local setting_migrations = {
			bot_talent_autofill = "bot_talent_autofill",
			bot_talent_points = "bot_talent_points",
			enable_bot_bestowments = "enable_bot_custom_talents",
			enable_custom_talent_points = "enable_custom_talent_points",
			enable_local_player_bestowments = "enable_local_custom_talents",
			enable_realms_player_bestowments = "enable_realms_custom_talents",
			local_talent_points = "local_talent_points",
			realms_talent_points = "realms_talent_points",
		}

		for old_setting, new_setting in pairs(setting_migrations) do
			local value = old_mod:get(old_setting)

			if value ~= nil then
				mod:set(new_setting, value)
				mod._settings[new_setting] = value
			end
		end
	end

	mod:set(MIGRATION_SETTING, true)
end

local function preset_record(profile, guest, snapshot, reconcile)
	local character = tostring(profile.character_id)
	local setting = guest and GUEST_BUILD_STORAGE_SETTING or BUILD_STORAGE_SETTING
	snapshot = snapshot or WorkspacePresets.snapshot(profile)
	if not snapshot.key and not (reconcile and snapshot.authoritative) then return nil end
	local function fallback(entry)
		local layout = profile_layout(profile)
		return layout and { archetype = profile_archetype_name(profile), layout_version = layout.version,
			selected_nodes = filtered_profile_nodes(profile, entry and entry.seed_nodes or {}),
			specialization_nodes = filtered_profile_nodes(profile, entry and entry.seed_nodes or {}, "specialization_nodes"),
			points_spent = 0, revision = 0 }
	end
	local inherited = guest and preset_record(profile, false, snapshot) or nil
	local legacy = builds_storage(setting)[character]
	return PresetStore.resolve(mod, setting, character, snapshot, legacy, fallback, inherited, reconcile)
end

mod.realms_loadout_talent_presets_changed = function(profile, data)
	local snapshot = WorkspacePresets.snapshot(profile, data)
	preset_record(profile, false, snapshot, true)
	preset_record(profile, true, snapshot, true)
end

local function stored_build(profile, preset_id, snapshot)
	local character_id = profile and profile.character_id

	if not character_id then
		return nil
	end

	local record = preset_record(profile, is_realms_client(), snapshot)
	if not record then return nil, "no_active_realms_preset" end
	local key = preset_id and ("local_equipment:" .. tostring(preset_id)) or record.active_key
	local build = PresetStore.read(record, key)
	local layout = profile_layout(profile)

	if build == nil then return nil, "no_active_realms_preset" end
	if type(build) ~= "table" or type(build.selected_nodes) ~= "table"
		or build.archetype ~= profile_archetype_name(profile) then return nil, "saved_build_invalid" end
	if not layout then return nil, "talent_layout_unavailable" end
	-- Keep saved choices for nodes that still exist in the current game layout.
	build.selected_nodes = filtered_profile_nodes(profile, build.selected_nodes)
	build.specialization_nodes = filtered_profile_nodes(profile, build.specialization_nodes or {}, "specialization_nodes")
	build.layout_version = layout.version

	return build, nil, key
end

local active_build_cache = {}

mod.realms_loadout_preset_seed = function(profile, preset_id, captured)
  if not captured then captured = mod.realms_loadout_capture_talent_intent(profile, preset_id) end
  local build = captured.build
  if not build then return nil end
  local nodes = clone_map(build.selected_nodes)
  for name, tier in pairs(build.specialization_nodes or {}) do nodes[name] = tier end
  return nodes
end

mod.realms_loadout_preview_talents = function(profile, preset_id, captured)
  profile.selected_nodes = mod.realms_loadout_preset_seed(profile, preset_id, captured) or {}
  for _, layout in ipairs(TalentLayoutParser.archetype_layouts(profile.archetype)) do
    TalentLayoutParser.selected_talents_from_selected_nodes(layout, profile.selected_nodes, profile.talents)
  end
  PlayerTalents.add_archetype_base_talents(profile.archetype, profile.talents)
end

local function cached_local_build_revision(profile)
	local character_id = profile.character_id
	local archetype = profile_archetype_name(profile)
	local layout_path = type(profile.archetype) == "table" and profile.archetype.talent_layout_file_path
	local guest = is_realms_client()
	local cache = active_build_cache

	if not cache.valid
		or cache.character_id ~= character_id or cache.archetype ~= archetype
		or cache.layout_path ~= layout_path or cache.guest ~= guest
	then
		local build = stored_build(profile)
		cache.character_id, cache.archetype, cache.layout_path = character_id, archetype, layout_path
		cache.guest = guest
		cache.revision, cache.valid = build and build.revision or nil, true
	end

	return cache.revision
end

local function refresh_saved_build()
	if state.suspended or not mod.realms_loadout_transaction_rules_changed or not transaction_owns_realms_profiles() then return end
	local player = Managers.player and Managers.player:local_player_safe(1)
	local profile = player and not player.__deleted and player:profile()
	if not profile or not profile.character_id or not profile.archetype then return end
	local signature = tostring(profile.character_id) .. ":" .. tostring(cached_local_build_revision(profile))
	if state.preset_signature ~= signature then
		state.preset_signature = signature
		mod.realms_loadout_transaction_rules_changed(local_peer_id())
	end
end

mod.invalidate_custom_talent_build = function()
	active_build_cache.valid = false
	refresh_saved_build()
end

local function save_build(profile, selected_nodes, preset_key, snapshot, field, finalize)
	local layout, layout_key = profile_layout(profile, field)
	if not layout then
		return nil, "The current archetype has no talent layout"
	end
	local connected = TalentLayoutParser.is_talent_selection_valid(profile, layout_key, selected_nodes)
	if not connected and not finalize then
		return
	end
	if finalize then
		selected_nodes = TalentLayoutParser.filter_layout_talents(profile, layout_key, selected_nodes)
		TalentLayoutParser.validate_talent_layouts(selected_nodes, { layout }, true)
	end

	local character_id = profile.character_id

	if not character_id then
		return nil, "The local character identity is unavailable"
	end

	local record, preset_data, preset_setting = preset_record(profile, is_realms_client(), snapshot)
	if not record then return nil, "no_active_realms_preset" end

	local build = PresetStore.read(record, preset_key)
	if not build then return nil, "The edited preset was deleted" end
	local total_points = TalentLayoutParser.node_points_spent(layout, selected_nodes)
	if finalize and table.equals(build[field or "selected_nodes"] or {}, selected_nodes) then
		return build, nil, total_points
	end
	build[field or "selected_nodes"] = clone_map(selected_nodes)
	if field ~= "specialization_nodes" then
		build.points_spent = total_points
		build.layout_version = layout.version
	end
	PresetStore.write(mod, preset_data, preset_setting, record, build, preset_key)
	return build, nil, total_points, not connected
end

local function build_for_profile(profile, cap, explicit_rules, captured)
	local layout = profile_layout(profile)

	if not layout then
		return nil, "The current archetype has no talent layout"
	end

	local build, read_error
	if captured then build, read_error = captured.build, captured.error
	else build, read_error = stored_build(profile) end
	if read_error then return nil, read_error end
	local desired_nodes = build and build.selected_nodes or {}
	local salt = profile.character_id or profile_archetype_name(profile)
	local selected_nodes = project_nodes_to_cap(profile, desired_nodes, cap, salt, explicit_rules)

	return {
		archetype = profile_archetype_name(profile),
		layout_version = layout.version,
		points_spent = select(3, validate_selected_nodes(profile, selected_nodes, cap, explicit_rules)) or 0,
		revision = build and build.revision or 0,
		selected_nodes = selected_nodes,
	}
end

local function remember_official_profile(peer_id, local_player_id, profile)
	if not profile or profile.tamm_custom_talents or profile.rl_stimm_native_points ~= nil then
		return
	end

	local key = profile_key(peer_id, local_player_id)
	state.official_profiles[key] = table.clone_instance(profile)
	state.official_profile_connections[key] = current_connection()
	if normalize_peer_id(peer_id) ~= local_peer_id() then
		state.official_profile_players[key] = Managers.player and Managers.player:player(peer_id, local_player_id)
	end
end

local function latest_player_profile(player)
	local current = player and player:profile()
	local manager = Managers.profile_synchronization
	local sync = manager and manager:synchronizer_host()
	local updates = sync and sync._profile_updates
	local peer = player and player:peer_id()
	local pending = updates and (updates[peer] or updates[normalize_peer_id(peer)])
	pending = pending and pending[player:local_player_id()]
	-- A new equipment profile can be queued while the player still exposes the
	-- previous one. Merge talent edits into the native queue's newest profile.
	if current and pending and current.character_id == pending.character_id then return pending end
	return current
end

local function official_profile(peer_id, local_player_id, current, baseline_only)
	local key = profile_key(peer_id, local_player_id)
	local profile = state.official_profiles[key]

	if not profile or state.official_profile_connections[key] ~= current_connection() then return nil end
	local manager = Managers.player
	local player = manager and manager:player(peer_id, local_player_id)
	if normalize_peer_id(peer_id) ~= local_peer_id() and state.official_profile_players[key] ~= player then return nil end
	if baseline_only then return profile end
	current = current or latest_player_profile(player)
	if current then return ProfileMerge.restore_main(current, profile) end
	return table.clone_instance(profile)
end

local function bot_profile_key(profile, identifier)
	local marker = profile and profile.tamm_custom_talents

	return tostring(marker and marker.bot_profile_key or profile and profile.character_id or identifier or "unknown")
end

local function remember_official_bot_profile(profile, identifier)
	if not profile or profile.tamm_custom_talents then
		return
	end

	state.official_bot_profiles[bot_profile_key(profile, identifier)] = table.clone_instance(profile)
end

local function official_bot_profile(profile)
	local saved = state.official_bot_profiles[bot_profile_key(profile)]

	return saved and table.clone_instance(saved) or nil
end

local function apply_nodes_to_profile(profile, selected_nodes, cap, source, revision, explicit_rules, specialization_nodes)
	local rules = explicit_rules or selection_rules()
	local sanitized, validation_error, total_points, layout = validate_selected_nodes(profile, selected_nodes, cap, rules)

	if not sanitized then
		return nil, validation_error
	end

	local new_profile = table.clone_instance(profile)
	local new_selected_nodes = source == "bot" and clone_map(new_profile.selected_nodes) or {}
	local new_talents = {}

	for i = 1, #layout.nodes do
		local node = layout.nodes[i]

		new_selected_nodes[node.widget_name] = nil
	end

	for widget_name, tier in pairs(sanitized) do
		new_selected_nodes[widget_name] = tier
	end

	if source ~= "bot" and profile_layout(new_profile, "specialization_nodes") then
		for name, tier in pairs(specialization_nodes or {}) do new_selected_nodes[name] = tier end
		new_profile.rl_stimm_native_points = rules.native_expertise_points
		new_profile.expertise_points = rules.stimm_points
	end

	-- Rebuild native 1.13 records from nodes, rather than retaining mutable
	-- talent records/base tiers from the previously applied profile.
	for _, active_layout in ipairs(TalentLayoutParser.archetype_layouts(new_profile.archetype)) do
		TalentLayoutParser.selected_talents_from_selected_nodes(active_layout, new_selected_nodes, new_talents)
	end

	new_profile.selected_nodes = new_selected_nodes
	new_profile.talents = new_talents
	new_profile.talent_points = cap
	new_profile.tamm_custom_talents = {
		owner = "realms_loadout",
		cap = cap,
		enabled = true,
		points_spent = total_points,
		protocol = PROTOCOL_VERSION,
		revision = revision or 0,
		source = source,
	}

	PlayerTalents.add_archetype_base_talents(new_profile.archetype, new_talents)
	return new_profile
end

local function player_for_peer(peer_id, local_player_id)
	local player_manager = Managers.player

	if not player_manager then
		return nil
	end

	return player_manager:player(peer_id, local_player_id)
		or player_manager:player(normalize_peer_id(peer_id), local_player_id)
end

local function remember_remote_official_profile(peer_id, local_player_id)
	if normalize_peer_id(peer_id) == local_peer_id() then return end
	local player = player_for_peer(peer_id, local_player_id)
	if not player or not player:is_human_controlled() then return end
	local key = profile_key(peer_id, local_player_id)
	local connection, character = current_connection(), player:character_id()
	local takeover = state.remote_profile_takeovers[key]
	if takeover and takeover.connection == connection and takeover.character_id == character and takeover.player == player then return end
	-- Capture only before the first RL write, from the host's native player,
	-- never from the submitted custom BD. Remember the boundary even when the
	-- native baseline is unavailable: a later stripped marker is not evidence
	-- that custom talents have become official.
	state.remote_profile_takeovers[key] = { connection = connection, character_id = character, player = player }
	local saved = state.official_profiles[key]
	if saved and saved.character_id == character and state.official_profile_connections[key] == connection
		and state.official_profile_players[key] == player then return end
	local profile = player:profile()
	if profile and profile.character_id == character then
		remember_official_profile(peer_id, local_player_id, profile)
	end
end

local function transformed_host_profile(peer_id, local_player_id, profile)
	if not profile then
		return profile
	end

	local marker = profile.tamm_custom_talents
	-- Older RL resume snapshots used this namespaced source before recording an owner.
	if type(marker) == "table" and marker.source == "realms_loadout_resume"
		and (marker.owner == nil or TalentEffects.owns_profile(profile)) then
		remember_remote_official_profile(peer_id, local_player_id)
		profile = table.clone_instance(profile)
		profile.tamm_custom_talents = nil
	end

	return profile
end

local ProfileHooks = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/realms_profile_hooks")

-- Weapons rebuild first (priority 10); this transform runs after them so the
-- talent build is cloned on top of the rebuilt profile.
ProfileHooks.set_transform("talents", function (peer_id, local_player_id, profile)
	return transformed_host_profile(peer_id, local_player_id, profile)
end, 20)

mod:hook(ProfileUtils, "get_bot_profile", function(func, identifier)
	local profile = func(identifier)

	remember_official_bot_profile(profile, identifier)

	if state.suspended or not is_custom_talent_host_session() or not bot_scope_enabled() then
		return profile
	end

	local cap = talent_points_setting("bot_talent_points")
	local selected_nodes = filtered_profile_nodes(profile)

	if setting_enabled("bot_talent_autofill") then
		selected_nodes = autofill_nodes(profile, selected_nodes, cap, identifier)
	end

	local transformed = apply_nodes_to_profile(profile, selected_nodes, cap, "bot", 0)

	if transformed then
		transformed.tamm_custom_talents.bot_profile_key = bot_profile_key(profile, identifier)
	end

	return transformed or profile
end)

local function active_profile_synchronizer_host()
	local manager = Managers.profile_synchronization

	return manager and manager:synchronizer_host() or nil
end

local function override_owned_profile(synchronizer, player, local_player_id, profile, source)
	local allow_while_suspended = state.allow_suspended_profile_restore == true

	if state.suspended and not allow_while_suspended then
		return false, "profile writes suspended"
	end

	if not synchronizer or not player or player.__deleted or type(profile) ~= "table" then
		return false, "profile update target unavailable"
	end
	local peer_id = player:peer_id()
	local player_manager = Managers.player
	local registered_player = player_manager and player_manager:player(peer_id, local_player_id)

	if registered_player ~= player then
		return false, "profile player is no longer registered"
	end

	local current = latest_player_profile(player)

	if not current or current.character_id ~= profile.character_id then
		return false, "profile character changed"
	end

	local previous_context = mod._realms_profile_apply_context
	mod._realms_profile_apply_context = {
		allow_while_suspended = allow_while_suspended,
		owner = "realms_loadout",
		source = source,
	}

	local ok, err = pcall(function ()
		synchronizer:override_singleplay_profile(peer_id, local_player_id, profile)
	end)

	mod._realms_profile_apply_context = previous_context

	if not ok then
		return false, tostring(err)
	end

	return true
end

mod.realms_loadout_override_owned_profile = override_owned_profile

local function set_profile_direct(player, profile)
	-- Only a detached local profile may be restored directly. Never fabricate
	-- updated_player_profile_synced: that event belongs to the native protocol.
	player:set_profile(profile)

	if Managers.event then
		Managers.event:trigger("event_player_profile_updated", player:peer_id(), player:local_player_id(), profile)
	end
end

local function restore_profile(player, restored, synchronizer)
	local current = latest_player_profile(player)
	if not current or not restored or current.character_id ~= restored.character_id or is_realms_client() then
		return false
	end

	restored = ProfileMerge.restore_main(current, restored)
	if not restored then return false end
	if synchronizer and is_custom_talent_host_session() then
		local applied = override_owned_profile(
			synchronizer,
			player,
			player:local_player_id(),
			restored,
			"official_profile_restore"
		)

		if not applied then
			return false
		end
	else
		-- A synchronizer can disappear before the player object during teardown.
		-- Leave live/connected units to their owning native session.
		local unit = player.player_unit
		if current_connection() or (unit and ALIVE and ALIVE[unit]) then return false end
		set_profile_direct(player, restored)
	end

	return true
end

local function reconcile_remote_player(player, profile, synchronizer, force_restore)
	profile = latest_player_profile(player) or profile
	local peer_id = normalize_peer_id(player:peer_id())
	local local_player_id = player:local_player_id()
	if force_restore and TalentEffects.owns_profile(profile, "realms") then
		restore_profile(player, official_profile(peer_id, local_player_id), synchronizer)
	end
end

local function reconcile_bot_player(player, profile, synchronizer, force_restore)
	local original = official_bot_profile(profile)

	if not force_restore and bot_scope_enabled() and original then
		local cap = talent_points_setting("bot_talent_points")
		local selected_nodes = filtered_profile_nodes(original)

		if setting_enabled("bot_talent_autofill") then
			selected_nodes = autofill_nodes(original, selected_nodes, cap, bot_profile_key(profile))
		end

		local transformed, transform_error = apply_nodes_to_profile(
			original,
			selected_nodes,
			cap,
			"bot",
			state.host_rules_revision
		)

		if transformed then
			transformed.tamm_custom_talents.bot_profile_key = bot_profile_key(profile)
			local applied, apply_error = override_owned_profile(
				synchronizer,
				player,
				player:local_player_id(),
				transformed,
				"bot_reconcile"
			)

			if not applied then
				mod:warning("Could not queue a Bot custom talent profile: %s", tostring(apply_error))
			end
		else
			mod:error("Could not reapply a Bot custom talent profile: %s", tostring(transform_error))
		end
	elseif TalentEffects.owns_profile(profile, "bot") then
		restore_profile(player, original, synchronizer)
	end
end

local function reconcile_host_profiles(force_restore)
	if not is_custom_talent_host_session() then
		return
	end

	local synchronizer = active_profile_synchronizer_host()

	if synchronizer ~= state.host_reconcile_synchronizer then
		state.host_reconcile_synchronizer = synchronizer
		state.host_reconcile_pending = true
	end
	if (not force_restore and not state.host_reconcile_pending) or not synchronizer then
		return
	end

	local player_manager = Managers.player
	local players = player_manager and player_manager:players()

	if not players then
		return
	end

	state.host_reconcile_pending = false
	local transaction_owned = transaction_owns_realms_profiles() and not force_restore

	for _, player in pairs(players) do
		local profile = player and player:profile()

		if profile and (not transaction_owned or not player:is_human_controlled()) then
			if player:is_human_controlled() and not is_own_player(player) then
				reconcile_remote_player(player, profile, synchronizer, force_restore)
			elseif not player:is_human_controlled() then
				reconcile_bot_player(player, profile, synchronizer, force_restore)
			end
		end
	end

end

local function realms_mod()
	local success, realms = pcall(get_mod, "Realms")

	if not success or not realms or not realms:is_enabled() then
		return nil
	end

	return realms
end

local function host_rules(peer)
	return configured_player_rules(peer)
end

local function clear_remote_peer(peer, restore_connected, preserve_connection)
	-- Actual departure and room replacement must only discard mod state. Native
	-- removal owns the player's pending profiles, package requests and unit.
	local players = restore_connected ~= false and not state.suspended
		and Managers.player and Managers.player:players() or {}
	local synchronizer = active_profile_synchronizer_host()
	for _, player in pairs(players) do
		if normalize_peer_id(player:peer_id()) == peer then
			local profile = latest_player_profile(player)
			if TalentEffects.owns_profile(profile, "realms") then
				restore_profile(player, official_profile(peer, player:local_player_id()), synchronizer)
			end
		end
	end
	local prefix = peer .. "|"
	-- A protocol leave/new hello can queue restoration while the native player
	-- still carries its custom tree. Keep its trusted baseline until the actual
	-- native departure; ordinary pending profiles are never used as baselines.
	if restore_connected ~= false then preserve_connection = current_connection() end
	local function retained(key, connection, character, owner)
		if not preserve_connection or connection ~= preserve_connection then return false end
		local player = player_for_peer(peer, tonumber(string.sub(key, #prefix + 1)))
		return owner ~= nil and player == owner and player:character_id() == character
	end
	for key, profile in pairs(state.official_profiles) do
		if string.sub(key, 1, #prefix) == prefix and not retained(key,
			state.official_profile_connections[key], profile.character_id, state.official_profile_players[key]) then
			state.official_profiles[key] = nil
			state.official_profile_connections[key] = nil
			state.official_profile_players[key] = nil
		end
	end
	for key, takeover in pairs(state.remote_profile_takeovers) do
		if string.sub(key, 1, #prefix) == prefix and not retained(key, takeover.connection, takeover.character_id, takeover.player) then
			state.remote_profile_takeovers[key] = nil
		end
	end

end

-- Transaction API. Networking is intentionally kept out of this module: it
-- only builds and validates the talent portion of one complete BD snapshot.
mod.realms_loadout_transaction_rules_revision = function (peer)
	return configured_player_rules(normalize_peer_id(peer)).revision
end

local function talent_intent(snapshot, build, read_error, preset_key)
	return { build = build, error = read_error, preset_key = preset_key,
		native_talent_points = snapshot.native_talent_points, native_expertise_points = snapshot.native_expertise_points }
end

mod.realms_loadout_capture_talent_intent = function (profile, preset_id, data)
	local snapshot = WorkspacePresets.snapshot(profile, data)
	return talent_intent(snapshot, stored_build(profile, preset_id, snapshot))
end

local function submit_saved_build(profile, data, snapshot, preset_key, build, source)
	if preset_key ~= snapshot.key or not Storage.realms_profile_changes_allowed() then return end
	local resolved = Storage.resolve_active_loadout(profile, data, talent_intent(snapshot, build, nil, preset_key))
	if resolved then mod.realms_loadout_submit_active({ source = source, select_workspace = "realms", resolved = resolved }) end
end

native_talent_points = function(player, captured)
	if not player then return nil end
	local character = player:character_id()
	if is_own_player(player) then
		if captured then return captured.native_talent_points, captured.native_expertise_points end
		return WorkspacePresets.native_points(character)
	end

	-- The host validates guests against its native player before the first RL
	-- transaction. Never take either budget from a submitted profile.
	local peer, id = player:peer_id(), player:local_player_id()
	local baseline = official_profile(peer, id, nil, true)
	if not baseline or baseline.character_id ~= character then
		local takeover = state.remote_profile_takeovers[profile_key(peer, id)]
		if takeover and takeover.player == player and takeover.connection == current_connection()
			and takeover.character_id == character then return nil end
		baseline = player:profile()
		if not baseline or baseline.character_id ~= character or baseline.tamm_custom_talents
			or baseline.rl_stimm_native_points ~= nil then return nil end
	end
	return baseline.talent_points, baseline.expertise_points
end

local function transaction_talent_rules(player, profile, rules, captured)
	local broker = profile_layout(profile, "specialization_nodes")
	if rules.enabled and not broker then return rules end
	local native_stimm = broker and (not rules.enabled or (rules.stimm_points or -1) < 0)
	local points, expertise = native_talent_points(player, captured)
	if not rules.enabled and type(points) ~= "number" then return nil, "native_talent_points_unavailable" end
	if native_stimm and type(expertise) ~= "number" then return nil, "native_expertise_points_unavailable" end
	if rules.enabled then
		local resolved = table.clone_instance(rules)
		resolved.native_expertise_points = expertise
		if native_stimm then resolved.stimm_points = expertise end
		return resolved
	end
	return { enabled = false, revision = rules.revision, realms_player_points = points,
		stimm_points = expertise or 0, native_expertise_points = expertise, unlock_all_auras = false, unlock_all_keystones = false }
end

local function apply_transaction_build(profile, captured, rules, source)
	local build, build_error = build_for_profile(profile, rules.realms_player_points, rules, captured)
	if not build then return nil, build_error or "invalid_build" end

	local saved = captured.build
	build.specialization_nodes = project_nodes_to_cap(profile, saved and saved.specialization_nodes or {},
		rules.stimm_points, profile.character_id, rules, "specialization_nodes")
	local transformed, transform_error = apply_nodes_to_profile(profile, build.selected_nodes,
		rules.realms_player_points, source, build.revision, rules, build.specialization_nodes)
	if transformed and not rules.enabled then transformed.tamm_custom_talents = nil end
	return transformed, transform_error, build
end

mod.realms_loadout_build_talent_transaction = function (profile, captured)
	local player = Managers.player and Managers.player:local_player_safe(1)

	if not player or type(profile) ~= "table" or profile.character_id ~= player:character_id() then
		return nil, nil, nil, "identity"
	end

	local rules

	if is_realms_client() then
		rules = received_host_rules()
	else
		rules = configured_player_rules(local_peer_id())
	end

	if not rules then
		return nil, nil, nil, "rules_loading"
	end
	captured = captured or mod.realms_loadout_capture_talent_intent(profile)
	local transaction_rules, rules_error = transaction_talent_rules(player, profile, rules, captured)
	if not transaction_rules then return nil, nil, rules.revision, rules_error end

	local source = is_realms_client() and "realms" or "local"
	local transformed, transform_error, build = apply_transaction_build(profile, captured, transaction_rules, source)
	if not transformed then
		return nil, nil, rules.revision, transform_error or "invalid_build"
	end

	return transformed, {
		archetype = profile_archetype_name(profile),
		character_id = player:character_id(),
		layout_version = build.layout_version,
		local_player_id = player:local_player_id(),
		revision = build.revision,
		selected_nodes = clone_map(build.selected_nodes),
		specialization_nodes = clone_map(build.specialization_nodes),
	}, rules.revision
end

local function valid_node_payload(nodes)
	if type(nodes) ~= "table" then return false end
	local count = 0
	for name, tier in pairs(nodes) do
		count = count + 1
		if count > MAX_NETWORK_NODES or type(name) ~= "string" or type(tier) ~= "number" or tier % 1 ~= 0 or tier < 1 then
			return false
		end
	end
	return true
end

mod.realms_loadout_apply_talent_transaction = function (peer, local_player_id, profile, payload, rules_revision, captured)
	peer = normalize_peer_id(peer)
	local player = player_for_peer(peer, local_player_id)
	local rules = configured_player_rules(peer)

	if not player or type(profile) ~= "table" or profile.character_id ~= player:character_id() then
		return nil, "identity"
	end
	if rules.revision ~= rules_revision then
		return nil, "rules_changed", true
	end
	if type(payload) ~= "table"
		or payload.local_player_id ~= local_player_id
		or payload.character_id ~= profile.character_id
		or type(payload.archetype) ~= "string"
		or type(payload.layout_version) ~= "number"
		or type(payload.revision) ~= "number"
		or payload.revision % 1 ~= 0
		or payload.revision < 0
		or type(payload.selected_nodes) ~= "table"
	then
		return nil, "malformed"
	end

	local layout = profile_layout(profile)

	if not player:is_human_controlled()
		or profile_archetype_name(profile) ~= payload.archetype
		or not layout
		or layout.version ~= payload.layout_version
	then
		return nil, "identity"
	end

	local transaction_rules, rules_error = transaction_talent_rules(player, profile, rules, captured)
	if not transaction_rules then return nil, rules_error, true end
	if peer ~= local_peer_id() then
		if not valid_node_payload(payload.selected_nodes)
			or (payload.specialization_nodes ~= nil and not valid_node_payload(payload.specialization_nodes)) then
			return nil, "malformed"
		end
		local transformed, reason = apply_transaction_build(profile, { build = payload }, transaction_rules, "realms")
		if transformed then remember_remote_official_profile(peer, local_player_id) end
		return transformed, reason
	end

	local selected = validate_selected_nodes(profile, payload.selected_nodes, transaction_rules.realms_player_points, transaction_rules)
	if not selected then return nil, "invalid_build" end
	local specialization = payload.specialization_nodes
	if specialization == nil then specialization = {} end
	if not validate_selected_nodes(profile, specialization, transaction_rules.stimm_points, transaction_rules, "specialization_nodes") then
		return nil, "invalid_stimm_build"
	end

	local transformed, transform_error = apply_nodes_to_profile(
		profile,
		selected,
		transaction_rules.realms_player_points,
		"local",
		payload.revision,
		transaction_rules,
		specialization
	)

	if transformed and not rules.enabled then
		transformed.tamm_custom_talents = nil
	end

	return transformed, transform_error
end

local refresh_editor_and_status
state.sync_generation = (state.sync_generation or 0) + 1
state.network_closed = false
state.sync = TalentSync.new({
	generation = state.sync_generation,
	local_ready = function()
		local player = Managers.player and Managers.player:local_player_safe(1)
		local profile = player and player:profile()
		return not state.suspended and profile ~= nil and profile.character_id ~= nil and profile_layout(profile) ~= nil
	end,
	warn_peer = function(peer, status)
		local player = player_for_peer(peer, 1)
		local profile = player and player:profile()
		mod:notify(mod:localize("tpm_peer_warning", profile and profile.name or peer, mod:localize("tpm_deploy_" .. status)))
	end,
	host_rules = host_rules,
	status_changed = function(peer) mod.realms_loadout_status_changed(peer) end,
	peer_left = clear_remote_peer,
	member_left = function(peer) state.host_player_rules[peer] = nil end,
	reset = function(old_peers, role)
		local preserve_connection = state.network_closed and role == "local" and current_connection() or nil
		for peer in pairs(old_peers) do clear_remote_peer(peer, false, preserve_connection) end
		state.host_player_rules = {}
		state.host_reconcile_pending = true
		state.editor_reload_pending = not (state.editor and state.editor._tamm_user_edited)
	end,
	rules_changed = function(rules)
		state.session_rules = rules
		mod.realms_loadout_status_changed()
		if transaction_owns_realms_profiles()
			and type(mod.realms_loadout_transaction_rules_changed) == "function"
		then
			mod.realms_loadout_transaction_rules_changed(local_peer_id())
		end
	end,
	send = function(peer, message)
		local realms = realms_mod()
		if not realms or not state.sync.ready then return false end
		return realms.network_send(mod, TalentSync.RPC, peer, message)
	end,
})

local function sync_network_context()
	local realms = realms_mod()
	local session = realms and realms._session
	local connection = current_connection()
	local role = "local"
	if connection and session and not state.network_closed then
		if session.is_active_host() then role = "host"
		elseif session.is_active_client() then role = "client" end
	end
	local host = role == "client" and normalize_peer_id(Managers.connection:host()) or nil
	-- Realms.send reads a native peer ID. Never call it (or transport availability)
	-- until Realms has a real connection. An empty hosted room is a valid session.
	local ready = role ~= "local" and type(realms.network_is_available) == "function"
		and realms.network_is_available() == true
	state.connection, state.rules_host, state.network_role = connection, host, role
	return state.sync:context({ connection = connection, role = role, host = host, ready = ready })
end

local function register_realms_network(replay)
	local realms = realms_mod()
	if not realms or type(realms.network_register) ~= "function"
		or type(realms.network_on_peer_joined) ~= "function" or type(realms.network_on_peer_left) ~= "function" then return end
	-- Realms keeps one peer callback per mod, so all RL protocols share one
	-- dispatcher (realms_peer_events) instead of overwriting each other.
	PeerEvents.install(realms)
	if state.network_registered ~= realms then
		local registered = realms.network_register(mod, TalentSync.RPC, function(peer, message)
			sync_network_context()
			state.sync:receive(normalize_peer_id(peer), message)
		end)
		if not registered then return end
		state.network_registered = realms
		replay = true
	end
	if replay then
		PeerEvents.set_left("talent_sync", function(peer)
			sync_network_context()
			state.sync:left(normalize_peer_id(peer))
		end)
		-- Subscribing replays currently known members when enabling mid-session.
		PeerEvents.set_joined("talent_sync", function(peer)
			sync_network_context()
			state.sync:joined(normalize_peer_id(peer))
		end)
	end
end

mod.realms_talent_controls_active = function()
	local realms = realms_mod()
	return mod:is_enabled() and realms and realms._session and realms._session.is_active_host()
		and is_realms_host() and current_connection() ~= nil and not state.network_closed or false
end

mod.realms_talent_player_rules = function(peer)
	if not mod.realms_talent_controls_active() then return nil end
	peer = normalize_peer_id(peer)
	if peer ~= local_peer_id() and not state.sync.peers[peer] then return nil end
	local rules = configured_player_rules(peer)
  local player = player_for_peer(peer, 1)
  local profile = player and player:profile()
  if not rules.enabled then rules.realms_player_points = native_talent_points(player) end
  rules.is_scum = profile_layout(profile, "specialization_nodes") ~= nil
  if rules.is_scum then
    local _, expertise = native_talent_points(player)
    rules.stimm_effective_points = rules.enabled and rules.stimm_points and rules.stimm_points >= 0
      and rules.stimm_points or expertise
  end
  return rules, current_connection()
end

mod.realms_talent_deployment = function(peer)
	if not mod.realms_talent_controls_active() then return nil end
	peer = normalize_peer_id(peer)
	if transaction_owns_realms_profiles() and type(mod.realms_loadout_transaction_status) == "function" then
		local transaction_status = mod.realms_loadout_transaction_status(peer)
		local status = transaction_status == "committed" and "accepted"
			or transaction_status == "rejected" and "rejected"
			or transaction_status == "unsupported" and "incompatible"
			or transaction_status == "idle" and "connecting"
			or "loading"

		local version = peer == local_peer_id() and TalentSync.DEPLOYMENT_VERSION or state.sync:deployment(peer).version
		return { status = status, version = version }
	end
	if peer == local_peer_id() then
		return { status = local_scope_enabled() and "accepted" or "disabled", version = TalentSync.DEPLOYMENT_VERSION }
	end
	return state.sync:deployment(peer)
end

mod.set_realms_talent_player_rules = function(peer, values, connection)
	if not mod.realms_talent_controls_active() or connection ~= current_connection()
		or type(values) ~= "table" then return false end
	peer = normalize_peer_id(peer)
	if peer ~= local_peer_id() and not state.sync.peers[peer] then return false end
	if type(values.points) ~= "number" or values.points % 1 ~= 0 or values.points < 0 or values.points > 99
		or type(values.auras) ~= "boolean" or type(values.keystones) ~= "boolean" then return false end
	local previous = configured_player_rules(peer)
	if not previous.enabled then return false end
	local stimm_points = values.stimm_points
  if stimm_points == nil then stimm_points = previous.stimm_points end
  if type(stimm_points) ~= "number" or stimm_points % 1 ~= 0 or stimm_points < -1 or stimm_points > 103 then return false end
  local target_player = player_for_peer(peer, 1)
  if values.stimm_points ~= nil and not profile_layout(target_player and target_player:profile(), "specialization_nodes") then return false end
  if previous.stimm_points == stimm_points and previous.realms_player_points == values.points and previous.unlock_all_auras == values.auras
		and previous.unlock_all_keystones == values.keystones then return true end
	state.rules_serial = math.max(state.rules_serial, state.host_rules_revision) + 1
	state.host_player_rules[peer] = { points = values.points, auras = values.auras,
		keystones = values.keystones, stimm_points = stimm_points, revision = state.rules_serial }
	if peer == local_peer_id() then
		refresh_editor_and_status()
	else
		state.sync:rules_updated(peer)
	end
	if type(mod.realms_loadout_transaction_rules_changed) == "function" then
		mod.realms_loadout_transaction_rules_changed(peer)
	end

	return true
end

local function refresh_talent_editor()
	local view = state.editor
	if not view or view.__deleted or not view._tamm_custom_talent_mode or not view._active_layout
		or view._preview_player.__deleted then
		return
	end
	local profile = view._preview_player:profile()
	if not profile or not profile.archetype then return end
	local enabled = custom_talent_ui_enabled(view._preview_player)
	local captured = state.editor_reload_pending and mod.realms_loadout_capture_talent_intent(profile)
	local field = view._rl_nodes_field
	local parent = view._context and view._context.parent
	local cap, rules = talent_editor_limits(view._preview_player, captured or (parent and parent._tamm_budget), field)
	view._rl_editor_cap = cap
	TalentRules.configure_layout(view._active_layout, profile_layout(profile, field), rules)
	table.clear(view._incompatible_talents)
	if captured then
		local nodes = captured.build and captured.build[field or "selected_nodes"] or {}
		if parent then
			parent._tamm_budget = captured
			parent._tamm_preset_key = captured.build and captured.preset_key
			parent._current_profile_equipped_talents = clone_map(nodes)
		end
		view:replace_selected_nodes(nodes)
		state.editor_reload_pending = false
	else
		view:_refresh_all_nodes()
	end
	view._rl_spent_points = view:_node_points_spent()
	view._is_readonly = view._tamm_base_readonly or not enabled or (parent and not parent._tamm_preset_key)
end

local function update_talent_status(view)
	talent_views[view] = true
	local widget = view._tpm_status_widget
	local in_realms = realms_mod() and (is_realms_host() or is_realms_client()) and not state.network_closed
	if not widget and in_realms and is_own_player(view._preview_player) and view._widgets and view._ui_overlay_scenegraph then
		widget = view:_create_widget("tpm_session_status", TalentStatus.definition(UIWidget))
		view._tpm_status_widget = widget
		view._widgets[#view._widgets + 1] = widget
	end
	if not widget then return end
	local own = is_own_player(view._preview_player)
		and (is_realms_host() or owns_custom_editor(view._preview_player))
	widget.content.visible = mod:is_enabled() and own and in_realms == true
	if not widget.content.visible then return end
	local sync = state.sync
	local confirmed, total, incompatible = 0, 0, 0
	for peer_id, peer in pairs(sync.peers) do
		total = total + 1
		if peer.ack_revision == host_rules(peer_id).revision then confirmed = confirmed + 1 end
		if peer.status == "incompatible" then incompatible = incompatible + 1 end
	end
	local rules = selection_rules()
	local enabled = custom_talent_ui_enabled(view._preview_player)
	local model = { role = sync.role, status = sync.status, cap = custom_talent_ui_cap(view._preview_player, view._context and view._context.parent and view._context.parent._tamm_budget, view._rl_nodes_field, rules),
		spent = view._rl_spent_points, auras = rules.enabled and rules.unlock_all_auras,
		keystones = rules.enabled and rules.unlock_all_keystones, confirmed = confirmed, total = total,
		incompatible = incompatible, guest_cap = realms_scope_enabled() and talent_points_setting("local_talent_points") or 30,
		has_rules = received_host_rules() ~= nil,
		draft = view._tamm_user_edited, enabled = enabled }
	local lines = TalentStatus.lines(model, function(key, ...) return mod:localize(key, ...) end)
	for i, line in ipairs(lines) do widget.content["line" .. i] = line end
end

local function install_editor_hooks(Editor)
	mod:hook(Editor, "_is_handling_popup_window", function(func, self, ...)
		local open = func(self, ...)
		if self._tpm_status_widget then self._tpm_status_widget.visible = not open end
		return open
	end)
	mod:hook(Editor, "replace_selected_nodes", function(func, self, nodes)
		local parent = self._context.parent
		if parent and is_own_player(self._preview_player) then
			self._rl_editor_cap = talent_editor_limits(self._preview_player, parent._tamm_budget, self._rl_nodes_field)
		end
		local result = func(self, nodes)
		if self._active_layout and not self._loading then
			self._rl_spent_points = self:_node_points_spent()
			if state.editor == self then update_talent_status(self) end
		end
		return result
	end)
	mod:hook(Editor, "_get_player_mode_layout", function(func, self, ...)
		if not is_own_player(self._preview_player) then
			return func(self, ...)
		end
		local original = profile_layout(self._preview_player:profile(), self._rl_nodes_field)
		if not original then return func(self, ...) end
		local _, rules = talent_editor_limits(self._preview_player, self._context.parent and self._context.parent._tamm_budget, self._rl_nodes_field)
		local layout = TalentRules.copy_layout(original, rules)
		for _, node in ipairs(layout.nodes) do self:_init_node(node) end
		return layout
	end)

	mod:hook(Editor, "_max_layout_points", function(func, self, ...)
		if self._rl_editor_cap ~= nil then return self._rl_editor_cap end
		if is_own_player(self._preview_player) then
			self._rl_editor_cap = talent_editor_limits(self._preview_player, self._context.parent and self._context.parent._tamm_budget, self._rl_nodes_field)
			return self._rl_editor_cap
		end

		return func(self, ...)
	end)

	mod:hook(Editor, "on_enter", function(func, self, ...)
		local result
		if is_own_player(self._preview_player) then
			self._rl_editor_cap = talent_editor_limits(self._preview_player, self._context.parent and self._context.parent._tamm_budget, self._rl_nodes_field)
			self._tamm_base_readonly = self._is_readonly
			mod._custom_talent_view_initializing = true

			local success

			success, result = pcall(func, self, ...)
			mod._custom_talent_view_initializing = false

			if not success then
				error(result)
			end

			self._tamm_custom_talent_mode = true
			state.editor = self
			refresh_talent_editor()
		else
			result = func(self, ...)
		end


		update_talent_status(self)
		return result
	end)

	mod:hook(Editor, "on_exit", function(func, self, ...)
		talent_views[self] = nil
		if state.editor == self then state.editor = nil end

		return func(self, ...)
	end)

	mod:hook(Editor, "event_on_profile_preset_changed", function(func, self, ...)
		if self._tamm_custom_talent_mode then
			return
		end

		return func(self, ...)
	end)

	for _, name in ipairs({ "_add_node_point_on_widget", "_remove_node_point_on_widget", "clear_node_points" }) do
		mod:hook(Editor, name, function(func, self, ...)
			local parent = self._context and self._context.parent
			if self._tamm_custom_talent_mode and (not parent or not parent._tamm_preset_key
				or self._is_readonly or parent._tamm_nodes_field ~= self._rl_nodes_field
				or not custom_talent_ui_enabled(self._preview_player)) then
				return false
			end
			-- Native child removals are part of the outer ability, aura or tactical edit.
			local child_removal = name == "_remove_node_point_on_widget" and select(2, ...) == true
			if child_removal or not self._tamm_custom_talent_mode or mod._custom_talent_view_initializing or self._tamm_loading_saved_build then
				return func(self, ...)
			end
			local snapshot, data = WorkspacePresets.snapshot(self._preview_player:profile())
			if snapshot.key ~= parent._tamm_preset_key then return false end
			local result = func(self, ...)
			if result ~= false then
				self._tamm_user_edited, parent._tamm_user_edited = true, true
				parent._current_profile_equipped_talents = clone_map(self._node_widget_tiers)
				mod.workspace_commit(parent, { apply = true, snapshot = snapshot, data = data })
				self._rl_spent_points = self:_node_points_spent()
				update_talent_status(self)
			end
			return result
		end)
	end

end

local function install_ui_hooks()
	local StimmView = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/workspace_stimm_view")
	install_editor_hooks(TalentBuilderView)
	install_editor_hooks(StimmView)
	mod:hook(InventoryBackgroundView, "_switch_active_view", function(func, self, view_name, resolved)
		if is_own_player(self._preview_player) then
			local field = view_name == "realms_loadout_stimm_view" and "specialization_nodes" or nil
			local profile = self._preview_player:profile()
			local captured = resolved and resolved.talents or mod.realms_loadout_capture_talent_intent(profile)
			local editable = custom_talent_ui_enabled(self._preview_player)
			local build, build_error = captured.build, captured.error
			self._tamm_nodes_field, self._tamm_budget = field, captured
			self._tamm_preset_key = build and captured.preset_key or nil
			state.editor_reload_pending = false

			if build then
				inventory_views[self] = true
				self._current_profile_equipped_talents = clone_map(build[field or "selected_nodes"])
				self._tamm_custom_talent_mode = true

				if editable and not self._tamm_custom_talent_notice_shown then
					self._tamm_custom_talent_notice_shown = true
					local cap = talent_editor_limits(self._preview_player, captured, field)
					mod:notify(mod:localize("custom_talent_edit_notice", cap))
				end
			else
				self._current_profile_equipped_talents = {}
				mod:error("Could not prepare the custom talent editor: %s", tostring(build_error))
			end
		end

		return func(self, view_name, resolved)
	end)
	mod:hook_safe(InventoryBackgroundView, "on_exit", function(self) inventory_views[self] = nil end)

	mod:hook(InventoryBackgroundView, "_save_current_talents_to_profile_preset", function(func, self, ...)
		if self._tamm_custom_talent_mode then
			return
		end

		return func(self, ...)
	end)

	mod:hook(InventoryBackgroundView, "_apply_current_talents_to_profile", function(func, self, context, ...)
		if not self._tamm_custom_talent_mode then
			return func(self, context, ...)
		end
		if not custom_talent_ui_enabled(self._preview_player) then
			mod:notify(mod:localize("custom_talent_session_disabled"))

			return Promise.resolved(false)
		end

		local player = self._preview_player
		if self._is_readonly or not self._tamm_preset_key or not is_own_player(player) then return Promise.resolved(false) end
		if not self._tamm_user_edited then return Promise.resolved(true) end
		local profile = player:profile()
		local snapshot, data = context and context.snapshot, context and context.data
		if not snapshot then snapshot, data = WorkspacePresets.snapshot(profile) end
		local field = self._tamm_nodes_field
		local editing = context and context.apply
		local build, save_error, spent, cleaned = save_build(profile, self._current_profile_equipped_talents, self._tamm_preset_key, snapshot, field, not editing)

		if not build then
			if save_error then
				mod:notify(string.format("%s: %s", mod:localize("custom_talent_build_rejected"), tostring(save_error)))
			end
		else
			if not editing then
				local cap = talent_editor_limits(player, snapshot, field)
				mod:notify(mod:localize("custom_talent_build_saved", spent, cap))
			end
			self._tamm_user_edited = false
			if state.editor then state.editor._tamm_user_edited = false end

			if editing or (cleaned and not context and Storage.realms_workspace_selected()) then
				submit_saved_build(profile, data, snapshot, self._tamm_preset_key, build, "talent_edit")
			end
		end

		return Promise.resolved(build ~= nil)
	end)

	local onboarding_templates = require("scripts/ui/constant_elements/elements/onboarding_handler/onboarding_templates")

	for i = 1, #onboarding_templates do
		local template = onboarding_templates[i]

		if template.name == "Unspent Talent points available" and type(template.validation_func) == "function" then
			mod:hook(template, "validation_func", function(func, self, ...)
				local player_manager = Managers.player
				local player = player_manager and player_manager:local_player_safe(1)
				local profile = player and player:profile()

				if TalentEffects.owns_profile(profile) then
					return false
				end

				return func(self, ...)
			end)

			break
		end
	end
end

install_ui_hooks()
mod.workspace_prepare = function(parent, resolved, view_name)
	parent._tamm_user_edited = false
	return InventoryBackgroundView._switch_active_view(parent, view_name or "realms_loadout_talent_view", resolved or parent._rl_entry_loadout)
end
mod.workspace_commit = function(parent, context)
	if not mod:is_enabled() or not parent or parent.__deleted or not parent._tamm_user_edited then return end
	local player = Managers.player and Managers.player:local_player_safe(1)
	local connection = Managers.connection and (Managers.connection._connection_host or Managers.connection._connection_client)
	if parent._workspace_invalid or not player or player.__deleted or parent._preview_player ~= player then return end
	if parent._context and parent._context.parent and parent._context.parent._workspace_invalid then return end
	if parent._workspace_session_owned and (connection ~= parent._connection or player:character_id() ~= parent._character) then return end
	return InventoryBackgroundView._apply_current_talents_to_profile(parent, context)
end
mod.talent_workspace_page = { view_name = "realms_loadout_talent_view",
	prepare = mod.workspace_prepare, commit = mod.workspace_commit, available = is_own_player }
mod.talent_workspace_pages = { { id = "talents", order = 40,
    label = function() return mod:localize("workspace_talents") end,
    page = mod.talent_workspace_page, applies = is_own_player } }
mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/workspace_inventory_talents")
mod:add_require_path("realms_loadout/scripts/mods/realms_loadout/talents/workspace_talent_view")
mod:register_view({ view_name = mod.talent_workspace_page.view_name,
	view_settings = { class = "RealmsLoadoutTalentView", path = "realms_loadout/scripts/mods/realms_loadout/talents/workspace_talent_view",
		package = "packages/ui/views/talent_builder_view/talent_builder_view", state_bound = true,
		init_view_function = function() return true end }, view_transitions = {} })
local RealmsControls = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/realms_player_controls")
RealmsControls.install()

mod.realms_loadout_status_changed = function(peer)
	if state.editor and not state.editor.__deleted then update_talent_status(state.editor) end
	RealmsControls.refresh(peer)
end

refresh_editor_and_status = function()
	refresh_talent_editor()
	mod.realms_loadout_status_changed()
end

mod.custom_talents_context_changed = function()
	local changed = sync_network_context()
	register_realms_network(changed)
	state.sync:refresh_local_ready()
	state.host_reconcile_pending = true
	mod.invalidate_custom_talent_build()
	if not state.suspended then reconcile_host_profiles() end
	refresh_editor_and_status()
end

mod.custom_talents_profile_changed = function(player)
	if state.suspended then return end
	if is_own_player(player) then
		state.sync:refresh_local_ready()
		refresh_saved_build()
	end
	reconcile_host_profiles()
	mod.realms_loadout_status_changed(player:peer_id())
end

local function restore_native_talent_ui()
	-- These are private RL views being closed when the mod is disabled.
	if state.editor then talent_views[state.editor] = true end
	for view in pairs(talent_views) do
		local preview_player = view and view._preview_player

		if not preview_player or preview_player.__deleted then
			talent_views[view] = nil
		else
			if view._tpm_status_widget then view._tpm_status_widget.content.visible = false end
			if view._tamm_custom_talent_mode then
				local parent = view._context and view._context.parent
				if parent then inventory_views[parent] = true end
				local nodes, layout = view._node_widget_tiers or {}, profile_layout(preview_player:profile())
				view._tamm_custom_talent_mode = nil
				view._tamm_user_edited = nil
				view._is_readonly = true
				view._tamm_base_readonly = nil
				view._node_widget_tiers = nodes
				if view._context then view._context.current_profile_equipped_talents = nodes end
				view._save_talent_changes = false
				view._draw_instant_lines = true
				if view._active_layout and layout then TalentRules.configure_layout(view._active_layout, layout, {}) end
				table.clear(view._incompatible_talents)
				for _, node in ipairs(layout and layout.nodes or {}) do
					local incompatible = node.requirements and node.requirements.incompatible_talent
					if incompatible then view._incompatible_talents[incompatible] = true end
				end
				for _, widget in ipairs(view._node_widgets or {}) do
					local selected = nodes[widget.name] ~= nil
					widget.content.has_points_spent = selected
					widget.content.highlighted = selected
					widget.content.alpha_anim_progress = selected and 1 or 0
				end
				view:_update_base_talent_loadout_presentation()
			end
		end
	end
	for parent in pairs(inventory_views) do
		local preview_player = parent and parent._preview_player

		if not preview_player or preview_player.__deleted then
			inventory_views[parent] = nil
		else
			parent._tamm_preset_key = nil
			parent._tamm_custom_talent_mode = nil
			parent._tamm_user_edited = nil
			parent._modified_talents = false
			parent._invalid_talents = false
		end
	end
	talent_views = setmetatable({}, { __mode = "k" })
	inventory_views = setmetatable({}, { __mode = "k" })
end

function mod.set_realms_compat_tag(enabled)
	local realms = get_mod("Realms")
	if realms and realms.set_compat_tag then
		local tag = enabled and (mod:get_name() .. " " .. TalentSync.DEPLOYMENT_VERSION) or nil
		realms.set_compat_tag(mod, tag)
	end
end

mod.custom_talents_on_all_mods_loaded = function()
	mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/preparation_loadout").install(mod)
	migrate_wote_settings_once()
	mod.custom_talents_context_changed()
end

mod.custom_talents_on_setting_changed = function(changed_setting)
	local affects_all = changed_setting == "enable_custom_talent_points"
		or changed_setting == "unlock_all_auras" or changed_setting == "unlock_all_keystones"
	local room_default = affects_all or changed_setting == "stimm_points" or changed_setting == "local_talent_points"
	local bot_only = changed_setting == "enable_bot_custom_talents" or changed_setting == "bot_talent_points"
		or changed_setting == "bot_talent_autofill"
	if (affects_all or bot_only) and is_custom_talent_host_session() then
		state.host_reconcile_pending = true
		if not state.suspended then reconcile_host_profiles() end
	end
	if not room_default and changed_setting ~= "enable_local_custom_talents" then return end

	active_build_cache.valid = false
	if is_realms_host() then
		state.rules_serial = math.max(state.rules_serial, state.host_rules_revision) + 1
		if room_default then
			state.host_rules_revision = state.rules_serial
		else
			state.host_own_rules_revision = state.rules_serial
		end
		if transaction_owns_realms_profiles() and mod.realms_loadout_transaction_rules_changed then
			mod.realms_loadout_transaction_rules_changed(local_peer_id())
			if room_default then
				for peer in pairs(state.sync.peers) do
					mod.realms_loadout_transaction_rules_changed(peer)
				end
			end
		end
		if room_default then state.sync:rules_updated() end
	end
	refresh_editor_and_status()
end

mod.cleanup_custom_talents = function(full_exit, reason)
	if full_exit then
		state.network_closed = true
		mod._custom_talent_view_initializing = false
		restore_native_talent_ui()
		RealmsControls.cleanup()
		state.rules_serial = math.max(state.rules_serial, state.host_rules_revision) + 1
		state.host_rules_revision = state.rules_serial
		state.sync:close()
	end
	state.suspended = true
	state.allow_suspended_profile_restore = full_exit == true
	mod._realms_profile_writes_suspended = true

	local profile_hooks = mod._realms_profile_hooks

	if profile_hooks and type(profile_hooks.cancel_owned_updates) == "function" then
		profile_hooks.cancel_owned_updates(active_profile_synchronizer_host(), reason or (full_exit and "full_exit" or "gameplay_exit"))
	end

	state.host_reconcile_pending = true
	-- Mission teardown destroys these player objects, so synchronizing an
	-- official profile here can leave an update queued after its player is gone.
	-- Only an explicit mod disable restores profiles that remain live.
	if full_exit then
		reconcile_host_profiles(true)
	end

	mod._custom_talent_view_initializing = false
	state.host_reconcile_pending = false
	state.host_reconcile_synchronizer = nil
	if state.editor and state.editor._tpm_status_widget then state.editor._tpm_status_widget.content.visible = false end
	state.editor = nil
	if full_exit then
		state.sync:context({ role = "local", ready = false })
		state.network_registered = false
		state.session_rules = nil
	end

	state.allow_suspended_profile_restore = false
end

-- Preparation hands its final profile to the mission's resource synchronizer.
-- Pause new submissions during loading without replacing that profile with
-- the official build (profile restoration is reserved for explicit disable).
mod.pause_custom_talents = function()
	state.suspended = true
	mod._realms_profile_writes_suspended = true
	state.sync:refresh_local_ready()
end

mod.resume_custom_talents = function()
	RealmsControls.refresh_hooks()
	state.network_closed = false
	state.suspended = false
	state.allow_suspended_profile_restore = false
	mod._realms_profile_writes_suspended = false
	local handler = Managers.ui and Managers.ui._view_handler
	local editor = handler and handler._transition_ui and
		(handler:view_instance("realms_loadout_talent_view") or handler:view_instance("realms_loadout_stimm_view"))
	if editor and not editor.__deleted and editor._active_layout and is_own_player(editor._preview_player) then
		if not editor._tamm_custom_talent_mode then
			editor._tamm_base_readonly = editor._context.is_readonly
			editor._tamm_custom_talent_mode = true
			state.editor_reload_pending = true
			local parent = editor._context.parent
			if parent then inventory_views[parent] = true; parent._tamm_custom_talent_mode = true end
		end
		state.editor = editor
	end
	mod.custom_talents_context_changed()
	if is_realms_host() then state.sync:rules_updated() end
end
