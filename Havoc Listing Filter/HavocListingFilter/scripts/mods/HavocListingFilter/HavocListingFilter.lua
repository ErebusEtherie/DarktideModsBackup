local mod = get_mod("HavocListingFilter")

local MissionTemplates = require("scripts/settings/mission/mission_templates")

local catalog = mod.catalog

-- Returns the listing's theme key (e.g. "toxic_gas"), from the explicit havoc_theme field or,
-- failing that, from a theme circumstance in the listing's circumstance list.
local function _listing_theme(metadata)
	if metadata.havoc_theme then
		return metadata.havoc_theme
	end

	for _, circumstance in ipairs(metadata.havoc_circumstances or {}) do
		local theme = catalog.theme_by_circumstance[circumstance]

		if theme then
			return theme
		end
	end

	return nil
end

-- True if the account is on the player's Darktide block list or blocked on their platform (Steam / Xbox).
-- Reads the social service's cached block list; GroupFinderView.on_enter makes sure it's fetched.
local function _is_blocked(account_id)
	local social = Managers.data_service and Managers.data_service.social

	if not social or not account_id then
		return false
	end

	if social._blocked_accounts_list and social._blocked_accounts_list[account_id] then
		return true
	end

	local player_info = social._players_by_account_id and social._players_by_account_id[account_id]

	return player_info and player_info:is_blocked() or false
end

-- The account id of the first blocked player in the listing, if any. group.members is filled in
-- by party_update events after the listing arrives, so it can be empty at first.
local function _blocked_member(group)
	for _, member in ipairs(group.members or {}) do
		if _is_blocked(member.account_id) then
			return member.account_id
		end
	end

	return nil
end

-- True if the listing should stay visible; otherwise false plus a short reason (for logging). Listings
-- with a blocked player are hidden whatever their type; otherwise only Havoc listings (those carrying a
-- havoc_mission_template) are filtered, and normal mission listings always pass.
local function _passes_filter(group)
	if mod:get("hide_blocked") then
		local blocked_account_id = _blocked_member(group)

		if blocked_account_id then
			return false, "blocked player " .. tostring(blocked_account_id)
		end
	end

	local metadata = group.metadata

	if not metadata or not metadata.havoc_mission_template then
		return true
	end

	if mod:get("mission_" .. metadata.havoc_mission_template) then
		return false, "mission " .. metadata.havoc_mission_template
	end

	local rank = tonumber(metadata.havoc_order_rank)
	local min_rank = mod:get("min_rank") or 0
	local max_rank = mod:get("max_rank") or 0

	if rank and min_rank > 0 and rank < min_rank then
		return false, "rank " .. rank .. " < " .. min_rank
	end

	if rank and max_rank > 0 and rank > max_rank then
		return false, "rank " .. rank .. " > " .. max_rank
	end

	local apply_require = mod:get("apply_require")
	local listing_theme = _listing_theme(metadata)

	for _, theme in ipairs(catalog.themes) do
		local mode = mod:get(theme.setting_id)
		local has_theme = listing_theme == theme.key

		if mode == "hide" and has_theme or mode == "require" and apply_require and not has_theme then
			return false, mode .. " theme " .. theme.key
		end
	end

	local listing_modifiers = {}

	for _, circumstance in ipairs(metadata.havoc_circumstances or {}) do
		listing_modifiers[circumstance] = true
	end

	for _, modifier in ipairs(catalog.modifiers) do
		local mode = mod:get(modifier.setting_id)
		local has_modifier = listing_modifiers[modifier.key] == true

		if mode == "hide" and has_modifier or mode == "require" and apply_require and not has_modifier then
			return false, mode .. " modifier " .. modifier.key
		end
	end

	return true
end

-- Localized mission names (as shown in the listing tags), so sorting follows what the player
-- reads rather than internal keys. Seeded from the catalog; anything it lacks is localized on
-- first use the same way the game builds the listing's mission tag.
local mission_names = {}

for _, mission in ipairs(catalog.missions) do
	mission_names[mission.key] = mission.name
end

local function _mission_name(mission_key)
	local name = mission_names[mission_key]

	if not name then
		local template = MissionTemplates[mission_key]

		name = template and template.mission_name and Localize(template.mission_name) or mission_key
		mission_names[mission_key] = name
	end

	return name
end

-- Sort order for the "sort_listings" setting: Havoc listings by rank (direction per setting),
-- then (if "sort_populated") member count, fullest first, then mission name, then party id so the order doesn't reshuffle on every refresh. Non-Havoc
-- listings go after the Havoc ones, by party id.
local function _sort_groups(groups)
	local order = mod:get("sort_listings")

	if order ~= "rank_desc" and order ~= "rank_asc" then
		return
	end

	local descending = order == "rank_desc"
	local populated_first = mod:get("sort_populated")

	table.sort(groups, function (a, b)
		local a_metadata, b_metadata = a.metadata or {}, b.metadata or {}
		local a_mission, b_mission = a_metadata.havoc_mission_template, b_metadata.havoc_mission_template

		if (a_mission ~= nil) ~= (b_mission ~= nil) then
			return a_mission ~= nil
		end

		if a_mission then
			local a_rank, b_rank = tonumber(a_metadata.havoc_order_rank) or 0, tonumber(b_metadata.havoc_order_rank) or 0

			if a_rank ~= b_rank then
				if descending then
					return a_rank > b_rank
				end

				return a_rank < b_rank
			end

			if populated_first then
				local a_count, b_count = a.members and #a.members or 0, b.members and #b.members or 0

				if a_count ~= b_count then
					return a_count > b_count
				end
			end

			local a_name, b_name = _mission_name(a_mission), _mission_name(b_mission)

			if a_name ~= b_name then
				return a_name < b_name
			end
		end

		return tostring(a.id) < tostring(b.id)
	end)
end

-- The listings that would currently be shown out of the given (unfiltered) list, in display order.
local function _visible_groups(groups)
	local filter = mod:get("enable_filter")
	local visible = {}

	for _, group in ipairs(groups) do
		if not filter or _passes_filter(group) then
			visible[#visible + 1] = group
		end
	end

	_sort_groups(visible)

	return visible
end

local function _same_groups(a, b)
	if #a ~= #b then
		return false
	end

	for i = 1, #a do
		if a[i] ~= b[i] then
			return false
		end
	end

	return true
end

-- _update_group_grid rebuilds the listing grid from self._groups; dropping entries here hides
-- them from the grid, and the "no groups found" message is computed from the filtered list.
-- The remaining entries are then sorted in place, which sets the grid order.
-- A self._groups table we haven't filtered yet is a fresh list from the backend, so it's kept
-- (unfiltered) in self._hlf_all_groups for the Require toggle to re-filter without a refresh.
mod:hook("GroupFinderView", "_update_group_grid", function (func, self, ...)
	local groups = self._groups

	if groups and groups ~= self._hlf_filtered_groups then
		self._hlf_all_groups = table.shallow_copy(groups)
		self._hlf_filtered_groups = groups
	end

	if mod:get("enable_filter") and groups and #groups > 0 then
		local total = #groups

		for i = total, 1, -1 do
			local passes, reason = _passes_filter(groups[i])

			if not passes then
				table.remove(groups, i)
			end
		end

		local hidden = total - #groups

		if hidden > 0 and mod:get("notify_hidden_count") then
			mod:notify(mod:localize("hidden_count", hidden, total))
		end
	end

	if groups then
		_sort_groups(groups)
	end

	return func(self, ...)
end)

local function _has_require_entries()
	for _, list in ipairs({ catalog.themes, catalog.modifiers }) do
		for _, entry in ipairs(list) do
			if mod:get(entry.setting_id) == "require" then
				return true
			end
		end
	end

	return false
end

-- When the filter emptied the list, say so under the game's "no groups found" message (and
-- whether Require filters are on), so an empty Party Finder doesn't look like a quiet backend.
mod:hook_safe("GroupFinderView", "_set_group_list_empty_info_visibility", function (self, visible)
	local all_groups = self._hlf_all_groups
	local hidden = visible and mod:get("enable_filter") and all_groups and #all_groups - #self._groups or 0
	local text = Localize("loc_group_finder_no_groups_found_desc")

	if hidden > 0 then
		text = text .. "\n\n" .. mod:localize("empty_hidden", hidden)

		if _has_require_entries() then
			text = text .. "\n" .. mod:localize(mod:get("apply_require") and "empty_require_on" or "empty_require_off")
		end
	end

	self._widgets_by_name.group_window_info.content.sub_header = text
end)

-- Re-filters the open Party Finder from the last received (unfiltered) listings, without a backend
-- refresh. Only redraws when that changes which listings are visible.
local function _refilter(view)
	local all_groups = view and view._group_list_initialized and view._hlf_all_groups

	if not all_groups or _same_groups(_visible_groups(all_groups), view._groups) then
		return
	end

	-- A table the hook hasn't seen, so it gets snapshotted and filtered like a backend update.
	view._groups = table.shallow_copy(all_groups)
	view:_update_group_grid()
	view:_set_group_list_empty_info_visibility(#view._groups <= 0)
end

-- Keybind: turns the Require filters on/off and re-filters the Party Finder if it's open.
mod.toggle_require = function ()
	local apply_require = not mod:get("apply_require")

	mod:set("apply_require", apply_require)
	mod:notify(mod:localize(apply_require and "require_on" or "require_off"))

	_refilter(Managers.ui:view_instance("group_finder_view"))
end

-- Make sure the block list is loaded (it's cached; this only hits the backend when it changed).
mod:hook_safe("GroupFinderView", "on_enter", function ()
	local social = Managers.data_service and Managers.data_service.social

	if mod:get("hide_blocked") and social then
		social:fetch_blocked_accounts():catch(function () end)
	end
end)

-- Members arrive through party_update events after the grid is built, filling group.members in
-- place. If a now-visible listing turns out to have a blocked player, re-filter so it disappears.
mod:hook_safe("GroupFinderView", "_handle_incoming_advertisement_events", function (self)
	local groups = self._groups

	if not groups or groups ~= self._hlf_filtered_groups or not self._group_list_initialized or not mod:get("enable_filter") or not mod:get("hide_blocked") then
		return
	end

	for _, group in ipairs(groups) do
		if _blocked_member(group) then
			_refilter(self)

			return
		end
	end
end)

-- Builds Party Finder style metadata from a raw advertisement config, the same way
-- GroupFinderView._handle_incoming_advertisement_events does (havoc_circ_N keys become a list).
local function _metadata_from_config(config)
	local circumstances = {}

	for key, value in pairs(config) do
		if type(key) == "string" and key:find("^havoc_circ") then
			circumstances[#circumstances + 1] = value
		end
	end

	return {
		havoc_order_rank = config.havoc_order_rank,
		havoc_mission_template = config.havoc_mission_template,
		havoc_theme = config.havoc_theme,
		havoc_circumstances = circumstances,
	}
end

-- HavocQuickplay asks mod.listing_avoided(listing) for every lobby before sending a join request,
-- where listing.config is the raw advertisement config. Hooking it there makes its queue skip
-- lobbies our filter would hide. Done once all mods are loaded, so load order doesn't matter.
mod.on_all_mods_loaded = function ()
	local quickplay = get_mod("HavocQuickplay")

	if not quickplay or type(quickplay.listing_avoided) ~= "function" then
		return
	end

	mod:hook(quickplay, "listing_avoided", function (func, listing, ...)
		if func(listing, ...) then
			return true
		end

		if not mod:get("enable_filter") or not mod:get("filter_quickplay") or type(listing) ~= "table" or type(listing.config) ~= "table" then
			return false
		end

		local passes, reason = _passes_filter({ metadata = _metadata_from_config(listing.config) })

		if not passes then
			return true
		end

		return false
	end)
end

-- Game bug fix: PartyImmateriumManager only accepts a join-request list update when its version is
-- >= the last one it stored, but only resets that version when *this* client starts or cancels an
-- advertisement. The version counts per party, so after leaving a party with a high count, every
-- update for a new party's listing (which starts low) is rejected and its join requests never show
-- for this member (confirmed 2026-11-25: stored=29, new party's updates version 0/1 -> rejected).
-- Reset the stored version and drop the old party's requests whenever the party changes. Updates
-- carry the full request list, so the next one restores everything that is still pending.
mod:hook("PartyImmateriumManager", "_handle_advertisement_request_to_join_list_update_event_trigger", function (func, self, event)
	local party_id = self:party_id()

	if party_id ~= self._hlf_join_requests_party_id then
		self._hlf_join_requests_party_id = party_id
		self._advertisement_join_requests_event_version = -1

		for account_id in pairs(self._advertisement_join_requests_by_account_id) do
			self:_remove_advertisement_request(account_id)
		end

	end

	return func(self, event)
end)
