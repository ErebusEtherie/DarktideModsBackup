local mod = get_mod("HavocListingFilter")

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

-- True if the listing should stay visible; otherwise false plus a short reason (for logging). Only Havoc listings (those carrying a
-- havoc_mission_template) are filtered; normal mission listings always pass.
local function _passes_filter(group)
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

	local listing_theme = _listing_theme(metadata)

	for _, theme in ipairs(catalog.themes) do
		local mode = mod:get(theme.setting_id)
		local has_theme = listing_theme == theme.key

		if mode == "hide" and has_theme or mode == "require" and not has_theme then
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

		if mode == "hide" and has_modifier or mode == "require" and not has_modifier then
			return false, mode .. " modifier " .. modifier.key
		end
	end

	return true
end

-- _update_group_grid rebuilds the listing grid from self._groups; dropping entries here hides
-- them from the grid, and the "no groups found" message is computed from the filtered list.
mod:hook("GroupFinderView", "_update_group_grid", function (func, self, ...)
	local groups = self._groups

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

	return func(self, ...)
end)
