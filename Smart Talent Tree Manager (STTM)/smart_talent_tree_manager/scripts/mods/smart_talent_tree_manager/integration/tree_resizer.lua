local TreeResizer = {}
local mod = get_mod("smart_talent_tree_manager")

local STTM_ref = nil
local current_width_scale = 1.0
local is_applied = false
local _reapplying = false

local TREES = {
	veteran = { radial = false },
	zealot  = { radial = false },
	ogryn   = { radial = false },
	psyker  = { radial = false },
	adamant = { radial = false },
	broker  = { radial = false },
	cryptic = { radial = true },
}

local function cache_original_positions(layout)
	if not layout or not layout.nodes then return end
	for _, node in pairs(layout.nodes) do
		node.orig_x = node.orig_x or node.x
		node.orig_y = node.orig_y or node.y
	end
end

local function compute_scaled_positions(layout)
	if not layout or not layout.nodes then return nil end

	local settings = TREES[tostring(layout.archetype_name)]
	if not settings then return nil end

	local ws = current_width_scale
	if ws == 1.0 then return nil end

	cache_original_positions(layout)

	local nodes = layout.nodes
	local min_x, max_x = math.huge, -math.huge
	local min_y = math.huge

	for _, node in pairs(nodes) do
		min_x = math.min(min_x, node.orig_x)
		max_x = math.max(max_x, node.orig_x)
		min_y = math.min(min_y, node.orig_y)
	end

	local center_x = (min_x + max_x) * 0.5
	local scaled_min_y = math.huge
	local positions = {}

	for node_name, node in pairs(nodes) do
		local nx = center_x + (node.orig_x - center_x) * ws
		local ny = node.orig_y
		positions[node_name] = { x = nx, y = ny }
		scaled_min_y = math.min(scaled_min_y, ny)
	end

	local shift_y = 200 - scaled_min_y
	for _, pos in pairs(positions) do
		pos.y = pos.y + shift_y
	end

	return positions
end

local function apply_scale_to_layout(layout)
	if not layout then return end
	local positions = compute_scaled_positions(layout)
	if not positions then return end
	for node_name, pos in pairs(positions) do
		if layout.nodes[node_name] then
			layout.nodes[node_name].x = pos.x
			layout.nodes[node_name].y = pos.y
		end
	end
end

function TreeResizer.initialize(sttm)
	STTM_ref = sttm
	mod:info("[STTM] TreeResizer: Initializing...")
	current_width_scale = mod:get("tree_width_scale") or 1.0
	is_applied = current_width_scale ~= 1.0
end

for tree_name, _ in pairs(TREES) do
	mod:hook_require(
		"scripts/ui/views/talent_builder_view/layouts/" .. tree_name .. "_tree",
		function(instance)
			cache_original_positions(instance)
		end
	)
end

mod:hook_require("scripts/ui/views/node_builder_view_base/node_builder_view_base", function(NodeBuilderViewBase)
	mod:info("[STTM] TreeResizer: NodeBuilderViewBase loaded, hooking _activate_layout_by_name")
	mod:hook(NodeBuilderViewBase, "_activate_layout_by_name", function(func, self, name)
		self._sttm_active_layout_name = name
		for i = 1, #self._layouts do
			local layout = self._layouts[i]
			if layout.name == name then
				apply_scale_to_layout(layout)
				break
			end
		end
		return func(self, name)
	end)
end)

function TreeResizer._reposition_view_widgets(view)
	if not view then return end
	local name = view._sttm_active_layout_name
	if not name then return end

	local layout = nil
	for i = 1, #view._layouts do
		if view._layouts[i].name == name then
			layout = view._layouts[i]
			break
		end
	end
	if not layout or not layout.nodes then return end

	for node_name, node_data in pairs(layout.nodes) do
		local widget = view._widgets_by_name and view._widgets_by_name[node_name]
		if widget and widget.offset then
			widget.offset[1] = node_data.x
			widget.offset[2] = node_data.y
		end
	end
end

function TreeResizer.set_width_scale(scale)
	scale = math.max(0.4, math.min(1.2, scale or 1.0))
	current_width_scale = scale
	is_applied = scale ~= 1.0
	mod:set("tree_width_scale", current_width_scale)

	local view = nil
	pcall(function()
		if STTM_ref and STTM_ref.talent_tree_hooks then
			view = STTM_ref.talent_tree_hooks.get_view()
		end
	end)
	if not view then return end

	local name = view._sttm_active_layout_name
	if not name and view._active_layout then
		name = view._active_layout.name
		view._sttm_active_layout_name = name
	end
	if not name then return end

	for i = 1, #view._layouts do
		local layout = view._layouts[i]
		if layout.name == name then
			if scale == 1.0 then
				for node_name, node in pairs(layout.nodes) do
					if node.orig_x then
						node.x = node.orig_x
						node.y = node.orig_y
					end
				end
			else
				apply_scale_to_layout(layout)
			end
			break
		end
	end

	TreeResizer._reposition_view_widgets(view)
	mod:info("[STTM] TreeResizer: scale=" .. tostring(scale))
end

function TreeResizer.restore()
	TreeResizer.set_width_scale(1.0)
end

function TreeResizer.get_width_scale()
	return current_width_scale
end

function TreeResizer.is_active()
	return is_applied
end

-- Attached from the STTM bootstrap (which already holds the TalentBuilderView
-- class). This must NOT be a second mod:hook_require on the same file path the
-- main mod registers: DMF keeps one callback per (path, mod), so the second
-- registration would clobber the STTM init and, when another mod pre-loads the
-- view, leave the panel dead. Direct hook is idempotent by construction.
local talent_builder_attached = false
function TreeResizer.attach_talent_builder(TalentBuilderView)
	if not TalentBuilderView or talent_builder_attached then return end
	talent_builder_attached = true
	mod:hook(TalentBuilderView, "_get_node_definition_by_type", function(func, self, node_type)
		local node_definition, scenegraph_definition = func(self, node_type)
		local icon_scale = mod:get("icon_scale") or 1
		if icon_scale ~= 1 and scenegraph_definition and scenegraph_definition.size then
			scenegraph_definition.size[1] = scenegraph_definition.size[1] * icon_scale
			scenegraph_definition.size[2] = scenegraph_definition.size[2] * icon_scale
		end
		return node_definition, scenegraph_definition
	end)
end

return TreeResizer
