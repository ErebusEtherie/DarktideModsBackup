local Import = {}
local mod = get_mod and get_mod("what_loadout")
local Compatibility = mod and mod.what_loadout_load_module("what_loadout_talent_compatibility")
	or require("what_loadout_talent_compatibility")

Import.FORMAT = "what_loadout_build"
Import.VERSION = 1

local function player_of(record)
	return type(record) == "table" and type(record.player) == "table" and record.player or nil
end

local function copy_table(source, seen)
	if type(source) ~= "table" then return source end
	seen = seen or {}
	if seen[source] then return seen[source] end
	local result = {}
	seen[source] = result
	for key, value in pairs(source) do
		result[key] = type(value) == "table" and copy_table(value, seen) or value
	end
	return result
end

local function restore_table(target, source)
	if type(target) ~= "table" or type(source) ~= "table" then return source end
	for key in pairs(target) do target[key] = nil end
	for key, value in pairs(source) do target[key] = copy_table(value) end
	return target
end

local function capture_view(view, deps)
	local snapshot = {
		tiers = copy_table(view._node_widget_tiers or {}),
		original_tiers = view._node_widget_tiers,
		save_talent_changes = view._save_talent_changes,
		animations = {},
	}
	for i = 1, #(view._node_widgets or {}) do
		local widget = view._node_widgets[i]
		local content = widget and widget.content
		local animation = content and content.parent_line_anim_data
		if type(animation) == "table" then
			snapshot.animations[#snapshot.animations + 1] = {
				target = animation, value = copy_table(animation),
			}
		end
	end
	if deps and type(deps.capture_state) == "function" then
		local ok, external = pcall(deps.capture_state, view)
		if not ok then return nil, "could not capture the active talent preset: " .. tostring(external) end
		snapshot.external = external
	end
	return snapshot
end

local function rollback_view(view, snapshot, deps)
	local complete = true
	local function attempt(fn)
		local ok = pcall(fn)
		if not ok then complete = false end
	end
	if deps and type(deps.restore_state) == "function" then
		attempt(function() deps.restore_state(view, snapshot.external) end)
	end
	view._node_widget_tiers = restore_table(snapshot.original_tiers, snapshot.tiers)
	for i = 1, #snapshot.animations do
		local animation = snapshot.animations[i]
		attempt(function() restore_table(animation.target, animation.value) end)
	end
	if type(view._refresh_all_nodes) == "function" then
		attempt(function() view:_refresh_all_nodes() end)
	end
	if type(view._update_base_talent_loadout_presentation) == "function" then
		attempt(function() view:_update_base_talent_loadout_presentation() end)
	end
	if deps and type(deps.changed) == "function" then
		attempt(function() deps.changed(view._node_widget_tiers) end)
	end
	view._save_talent_changes = snapshot.save_talent_changes
	return complete
end

local function archetype_name(profile)
	local archetype = type(profile) == "table" and profile.archetype

	return type(archetype) == "table" and archetype.name or nil
end

local function layout_path(profile)
	local archetype = type(profile) == "table" and profile.archetype

	return type(archetype) == "table" and archetype.talent_layout_file_path or nil
end

local function same_map(a, b)
	for key, value in pairs(a) do
		if b[key] ~= value then
			return false
		end
	end

	for key, value in pairs(b) do
		if a[key] ~= value then
			return false
		end
	end

	return true
end

-- Validate the complete source before the caller clears the current tree.
function Import.validate(record, profile, layout, validate_layout, is_valid, specialization_layout)
	if type(record) ~= "table" or record.format ~= Import.FORMAT or tonumber(record.version) ~= Import.VERSION then
		return nil, "unsupported export format or version"
	end

	local player = player_of(record)

	if not player then
		return nil, "export has no player build"
	end

	if player.archetype ~= archetype_name(profile) then
		return nil, string.format("archetype mismatch: source is %s, current character is %s", tostring(player.archetype), tostring(archetype_name(profile)))
	end

	if player.talent_layout and layout_path(profile) and player.talent_layout ~= layout_path(profile) then
		return nil, "talent-tree layout mismatch"
	end

	if type(layout) ~= "table" or type(layout.nodes) ~= "table" then
		return nil, "current talent layout unavailable"
	end
	local compatibility = Compatibility.status(player, profile.archetype, layout)
	if compatibility ~= "current" then
		if compatibility == "unknown" then
			return nil, "saved talent-tree version is unknown; preview it for reference and capture a new build before importing"
		end
		return nil, "saved talent tree does not match the current class tree; preview it for reference and capture a new build before importing"
	end
	local specialization_nodes = {}
	for _, node in ipairs(type(specialization_layout) == "table" and specialization_layout.nodes or {}) do
		specialization_nodes[node.widget_name] = true
	end

	local allowed = {}

	for i = 1, #layout.nodes do
		local node = layout.nodes[i]

		if node and node.widget_name then
			allowed[node.widget_name] = node
		end
	end

	local selected = {}
	local source_nodes = player.selected_nodes
	local points_spent = 0

	for i = 1, #(type(source_nodes) == "table" and source_nodes or {}) do
		local entry = source_nodes[i]
		local key = type(entry) == "table" and entry.key
		local tier = type(entry) == "table" and tonumber(entry.value)
		local node = key and allowed[key]

		-- Ignore only verified specialization nodes, never an unknown main node.
		if node then
			local cost = tonumber(node.cost) or 0
			local max_points = tonumber(node.max_points) or cost
			local max_tier = cost == 0 and 1 or max_points / cost

			if not tier or tier <= 0 or tier % 1 ~= 0 or tier > max_tier then
				return nil, "invalid tier for node " .. tostring(key)
			end

			selected[key] = tier
			points_spent = points_spent + tier * cost
		elseif not specialization_nodes[key] then
			return nil, "source contains an unknown talent node: " .. tostring(key)
		end
	end

	if next(selected) == nil then
		return nil, "source contains no nodes for this talent tree"
	end

	local point_budget = tonumber(profile.talent_points)

	if point_budget and points_spent > point_budget then
		return nil, string.format("source spends %d points but current character has %d", points_spent, point_budget)
	end

	local chosen_group = {}
	local chosen_talent = {}

	for key in pairs(selected) do
		local node = allowed[key]
		local requirements = type(node.requirements) == "table" and node.requirements or {}
		local group = requirements.exclusive_group

		if group and group ~= "" then
			if chosen_group[group] and chosen_group[group] ~= key then
				return nil, "source selects multiple talents from exclusive group " .. tostring(group)
			end

			chosen_group[group] = key
		end

		if node.talent then
			chosen_talent[node.talent] = true
		end
	end

	for key in pairs(selected) do
		local node = allowed[key]
		local requirements = type(node.requirements) == "table" and node.requirements or {}

		if requirements.incompatible_talent and chosen_talent[requirements.incompatible_talent] then
			return nil, "source selects incompatible talents"
		end
	end

	if type(validate_layout) == "function" then
		local checked = {}

		for key, value in pairs(selected) do
			checked[key] = value
		end

		local ok = pcall(validate_layout, checked, { layout }, true)

		if not ok or not same_map(selected, checked) then
			return nil, "source talent tree is disconnected or stale"
		end
	end

	if type(is_valid) == "function" then
		local ok, valid = pcall(is_valid, profile, "talent_layout_file_path", selected)

		if not ok or valid ~= true then
			return nil, "source talent tree is disconnected or stale"
		end
	end

	return selected
end

local function selection_is_valid(selected, profile, layout, allowed, validate_layout, is_valid)
	local points_spent = 0
	local chosen_group = {}
	local chosen_talent = {}

	for key, tier in pairs(selected) do
		local node = allowed[key]

		if not node then return false end

		local cost = tonumber(node.cost) or 0
		points_spent = points_spent + tier * cost
		local requirements = type(node.requirements) == "table" and node.requirements or {}
		local group = requirements.exclusive_group

		if group and group ~= "" then
			if chosen_group[group] and chosen_group[group] ~= key then return false end
			chosen_group[group] = key
		end

		if node.talent then chosen_talent[node.talent] = true end
	end

	local point_budget = tonumber(profile.talent_points)
	if point_budget and points_spent > point_budget then return false end

	for key in pairs(selected) do
		local node = allowed[key]
		local requirements = type(node.requirements) == "table" and node.requirements or {}
		if requirements.incompatible_talent and chosen_talent[requirements.incompatible_talent] then
			return false
		end
	end

	if type(validate_layout) == "function" then
		local checked = copy_table(selected)
		local ok = pcall(validate_layout, checked, { layout }, true)
		if not ok or not same_map(selected, checked) then return false end
	end

	if type(is_valid) == "function" then
		local ok, valid = pcall(is_valid, profile, "talent_layout_file_path", selected)
		if not ok or valid ~= true then return false end
	end

	return true
end

local function plan_force(record, profile, layout, validate_layout, is_valid, specialization_layout)
	if type(record) ~= "table" or record.format ~= Import.FORMAT or tonumber(record.version) ~= Import.VERSION then
		return nil, "unsupported export format or version"
	end

	local player = player_of(record)
	if not player then return nil, "export has no player build" end
	if player.archetype ~= archetype_name(profile) then
		return nil, string.format("archetype mismatch: source is %s, current character is %s",
			tostring(player.archetype), tostring(archetype_name(profile)))
	end
	if type(layout) ~= "table" or type(layout.nodes) ~= "table" then
		return nil, "current talent layout unavailable"
	end

	local specialization_nodes = {}
	for _, node in ipairs(type(specialization_layout) == "table" and specialization_layout.nodes or {}) do
		if node and node.widget_name then specialization_nodes[node.widget_name] = true end
	end

	local allowed = {}
	for i = 1, #layout.nodes do
		local node = layout.nodes[i]
		if node and node.widget_name then allowed[node.widget_name] = node end
	end

	local by_key = {}
	local skipped = 0
	local adjusted_nodes = {}
	local source_nodes = player.selected_nodes

	for i = 1, #(type(source_nodes) == "table" and source_nodes or {}) do
		local entry = source_nodes[i]
		local key = type(entry) == "table" and entry.key
		local tier = type(entry) == "table" and tonumber(entry.value)

		if not (key and specialization_nodes[key]) then
			local node = key and allowed[key]
			if not node then
				skipped = skipped + 1
			elseif by_key[key] then
				-- Malformed duplicate entries do not override the first saved value.
				skipped = skipped + 1
			elseif not tier or tier <= 0 or tier % 1 ~= 0 then
				skipped = skipped + 1
			else
				local cost = tonumber(node.cost) or 0
				local max_points = tonumber(node.max_points) or cost
				local max_tier = cost == 0 and 1 or math.floor(max_points / cost)
				if cost < 0 or max_tier < 1 then
					skipped = skipped + 1
				else
					local accepted_tier = math.min(tier, max_tier)
					by_key[key] = {
						key = key,
						tier = accepted_tier,
					node = node,
						cost = cost,
						adjusted = accepted_tier ~= tier,
					}
				end
			end
		end
	end

	local pending = {}
	for i = 1, #layout.nodes do
		local node = layout.nodes[i]
		local candidate = node and by_key[node.widget_name]
		if candidate then pending[#pending + 1] = candidate end
	end

	local selected = {}
	local point_budget = tonumber(profile.talent_points)
	local spent = 0

	while #pending > 0 do
		local deferred = {}
		local progress = false

		for i = 1, #pending do
			local candidate = pending[i]
			local tier = candidate.tier
			local adjusted = candidate.adjusted

			if point_budget and candidate.cost > 0 then
				local affordable_tier = math.floor((point_budget - spent) / candidate.cost)
				if affordable_tier < 1 then
					skipped = skipped + 1
					tier = nil
				elseif tier > affordable_tier then
					tier = affordable_tier
					adjusted = true
				end
			end

			if tier then
				local trial = copy_table(selected)
				trial[candidate.key] = tier

				if selection_is_valid(trial, profile, layout, allowed, validate_layout, is_valid) then
					selected[candidate.key] = tier
					spent = spent + tier * candidate.cost
					if adjusted then adjusted_nodes[candidate.key] = true end
					progress = true
				else
					deferred[#deferred + 1] = candidate
				end
			end
		end

		if not progress then
			skipped = skipped + #deferred
			break
		end
		pending = deferred
	end

	local applied = 0
	for _ in pairs(selected) do applied = applied + 1 end
	if applied == 0 then return nil, "no saved talents fit the current tree and point budget" end
	local adjusted = 0
	for _ in pairs(adjusted_nodes) do adjusted = adjusted + 1 end

	return {
		selected = selected,
		applied = applied,
		skipped = skipped,
		adjusted = adjusted,
		name = tostring(player.name or "Unknown"),
	}
end

local function active_context(view, deps)
	if type(view) ~= "table" then
		return nil, "open your own Talents screen first"
	end

	if view._is_readonly or view._is_own_player ~= true then
		return nil, "the open talent tree is readonly"
	end

	local player = view._preview_player
	local ok, profile = false, nil

	if player and type(player.profile) == "function" then
		ok, profile = pcall(player.profile, player)
	end

	if not ok or type(profile) ~= "table" then
		return nil, "current character profile unavailable"
	end

	local layout = type(view.get_active_layout) == "function" and view:get_active_layout() or view._active_layout
	local specialization_layout
	local specialization_path = profile.archetype and profile.archetype.specialization_talent_layout_file_path
	if specialization_path then
		local loaded, result = pcall(deps and deps.load_layout or require, specialization_path)
		if loaded then specialization_layout = result end
	end
	return {
		profile = profile,
		layout = layout,
		specialization_layout = specialization_layout,
	}
end

function Import.plan(view, record, deps)
	local context, err = active_context(view, deps)
	if not context then return nil, err end
	return Import.validate(record, context.profile, context.layout,
		deps and deps.validate_layout, deps and deps.is_valid, context.specialization_layout)
end

function Import.force_plan(view, record, deps)
	local context, err = active_context(view, deps)
	if not context then return nil, err end
	return plan_force(record, context.profile, context.layout,
		deps and deps.validate_layout, deps and deps.is_valid, context.specialization_layout)
end

function Import.apply(view, record, deps, force)
	local context, context_error = active_context(view, deps)
	if not context then return false, context_error end

	local profile = context.profile
	local layout = context.layout
	local selected, err, report

	if force then
		report, err = plan_force(record, profile, layout,
			deps and deps.validate_layout, deps and deps.is_valid, context.specialization_layout)
		selected = report and report.selected
	else
		selected, err = Import.validate(record, profile, layout, deps and deps.validate_layout,
			deps and deps.is_valid, context.specialization_layout)
	end

	if not selected then
		return false, err
	end

	if type(view.clear_node_points) ~= "function" or type(view._refresh_all_nodes) ~= "function" then
		return false, "talent builder is not ready"
	end

	local snapshot, snapshot_error = capture_view(view, deps)
	if not snapshot then return false, snapshot_error end
	local applied, apply_error = pcall(function()
		view:clear_node_points()
		view._node_widget_tiers = selected
		view:_refresh_all_nodes()

		if type(view._update_base_talent_loadout_presentation) == "function" then
			view:_update_base_talent_loadout_presentation()
		end

		view._save_talent_changes = true
		if deps and type(deps.changed) == "function" then deps.changed(selected) end
	end)
	if not applied then
		local rolled_back = rollback_view(view, snapshot, deps)
		return false, "talent import application failed: " .. tostring(apply_error)
			.. (rolled_back and "; previous selection restored" or "; rollback was incomplete")
	end

	return true, force and report.name or player_of(record).name, force and report or nil
end

return Import
