

---@class mod : DL_Mod
local mod = get_mod("hud_studio")

local UIWidget = require("scripts/managers/ui/ui_widget")
local UIRenderer = require("scripts/managers/ui/ui_renderer")
local UIWorkspaceSettings = require("scripts/settings/ui/ui_workspace_settings")

local Block = mod:core(mod.hud_studio_block, "blocks/block")
local Context = mod:core(mod.hud_studio_context, "engine/context")
local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local Sandbox = mod:core(mod.hud_studio_sandbox, "engine/sandbox")
local NodeTypes = mod:core(mod.hud_studio_node_registry, "blocks/registry")
local Session = mod:core(mod.hud_studio_session, "document/session")
local MaterialDeps = mod:core(mod.hud_studio_material_deps, "document/material_deps")
local CompositeMaterial = mod:core(mod.hud_studio_composite_material, "blocks/composite_material")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local Pacing = mod:core(mod.hud_studio_pacing, "blocks/pacing")
local Controls = mod:core(mod.hud_studio_controls, "sources/controls")
local Signals = mod:core(mod.hud_studio_signals, "sources/signals")
local Follow = mod:core(mod.hud_studio_follow, "blocks/follow")

local Profiler = mod:core(mod.hud_studio_profiler, "hud/editor/profiler")
local GuiDirect = mod:core(mod.hud_studio_gui_direct, "blocks/gui_direct")

local RESOLUTION_LOOKUP = rawget(_G, "RESOLUTION_LOOKUP")

local Player = mod.dl.player
local player_local_player, player_archetype_name = Player.local_player, Player.archetype_name
local archetypes_resolve = mod.dl.archetypes.resolve

local time = mod.dl.time
local math_clamp = math.clamp
local next = next
local pairs = pairs
local pcall = pcall

local ZERO = { 0, 0 }
local EMPTY = {}

local NODE_Z_STEP = 2

local merged_style = setmetatable({}, { __mode = "k" })

---@param node Node
---@param patch table|nil   this frame's evaluated style patch, nil when the node has no binding
---@return table|nil
local function effective_style(node, patch)
	local base = node.style
	if not patch or next(patch) == nil then
		return base
	end
	local out = merged_style[node]
	if not out then
		out = {}
		merged_style[node] = out
	else

		for k in pairs(out) do
			out[k] = nil
		end
	end
	if base then
		for k, v in pairs(base) do
			out[k] = v
		end
	end
	for k, v in pairs(patch) do
		out[k] = v
	end
	return out
end

local reported = setmetatable({}, { __mode = "k" })

---@param owner table  the block or node that failed
---@param block_name string
---@param what string  the step that failed
---@param err any
local function report(owner, block_name, what, err)
	local key = what .. "\0" .. tostring(err)
	local seen = reported[owner]
	if not seen then
		seen = {}
		reported[owner] = seen
	end
	if seen[key] then
		return
	end
	seen[key] = true
	mod.dl.log.error("[%s] %s failed: %s", tostring(block_name), what, tostring(err))
end

---@class HudCanvas : HudElementBase
local HudCanvas = class("HudCanvas", "HudElementBase")

HudCanvas.init = function(self, parent, draw_layer, start_scale)
	---@class HudCanvas
	self = self

	local z_lift = mod:get("canvas_z_lift")
	z_lift = type(z_lift) == "number" and math.floor(z_lift) or 0

	HudCanvas.super.init(self, parent, draw_layer + 100 + z_lift, start_scale, {

		scenegraph_definition = {
			screen = UIWorkspaceSettings.screen,
		},

		widget_definitions = {
			canvas = UIWidget.create_definition({
				{
					pass_type = "logic",
					style_id = "canvas",
					value = function(...)
						self:_draw(...)
					end,
					style = {
						horizontal_alignment = "left",
						vertical_alignment = "top",
						offset = { 0, 0, 1 },
					},
				},
			}, "screen"),
		},
	})

	---@type table<integer, table>
	self._evaluated = {}
	self._frame = 0

	self._anim_timer = Pacing.new()
	self._data_timer = Pacing.new()
	self._clock = 0
	---@type EvalPace
	self._pace = { block_tick = false, block_dt = 0, frame_dt = 0, animation_hz = 0, data_hz = 0, force = false }

	---@type table<integer, Block>
	self._evaluated_for = {}

	self._last_force_block = nil
	self._last_force_hover = nil
	---@type table<table, boolean>
	self._last_force_nodes = {}
	---@type table<table, boolean>
	self._last_force_peers = {}

	local local_player = player_local_player()
	Session.reload_for_archetype(local_player and archetypes_resolve(player_archetype_name(local_player)) or nil)
	---@type Block[]
	self._blocks = Session.blocks()
end

---@param ui_renderer table
HudCanvas.destroy = function(self, ui_renderer)
	CompositeMaterial.release_renderer(ui_renderer)
	GuiDirect.clear_retained()
	HudCanvas.super.destroy(self, ui_renderer)
end

HudCanvas.set_visible = function(self, visible, ui_renderer, use_retained_mode)
	if not visible then
		GuiDirect.clear_retained()
	end
	HudCanvas.super.set_visible(self, visible, ui_renderer, use_retained_mode)
end

---@param dt number
---@param animation_hz number
---@param data_hz number
---@return boolean due
---@return number elapsed
---@return boolean data_due
HudCanvas._canvas_tick = function(self, dt, animation_hz, data_hz)
	local due, elapsed = Pacing.due(self._anim_timer, dt, animation_hz)
	if not due then
		return false, 0, false
	end
	local data_due = Pacing.due(self._data_timer, elapsed, data_hz >= animation_hz and Pacing.EVERY_FRAME or data_hz)
	return true, elapsed, data_due
end

---@param block Block
---@param node_values table|nil  the block's evaluate result
HudCanvas._publish_node_shifts = function(self, block, node_values)
	if not node_values then
		return
	end
	local nodes = block.nodes
	for i = 1, #nodes do
		local values = node_values[i] and node_values[i].values

		if (values and values.shift) or Session.node_shifts[nodes[i]] then
			Session.set_node_shift(nodes[i], values and values.shift)
		end
	end
end

---@param blocks Block[]
---@return boolean any  a block was forced
HudCanvas._force_preview_changes = function(self, blocks)
	local any = false
	local function force(block)
		if block then
			block:force_visit()
			any = true
		end
	end
	local force_block, force_hover = Session.force_block, Session.force_hover_block
	if force_block ~= self._last_force_block then
		force(force_block)
		force(self._last_force_block)
		self._last_force_block = force_block
	end
	if force_hover ~= self._last_force_hover then
		force(force_hover)
		force(self._last_force_hover)
		self._last_force_hover = force_hover
	end

	local peers, last_peers = Session.force_peers, self._last_force_peers
	if peers then
		for block in pairs(peers) do
			if not last_peers[block] then
				force(block)
				last_peers[block] = true
			end
		end
	end
	for block in pairs(last_peers) do
		if not (peers and peers[block]) then
			force(block)
			last_peers[block] = nil
		end
	end
	local nodes, last = Session.force_nodes, self._last_force_nodes
	local changed = false
	if nodes then
		for node in pairs(nodes) do
			if not last[node] then
				changed = true
				break
			end
		end
	end
	if not changed then
		for node in pairs(last) do
			if not (nodes and nodes[node]) then
				changed = true
				break
			end
		end
	end
	if changed then
		for b = 1, #blocks do
			local block = blocks[b]
			local owns = false
			for node in pairs(last) do
				if block:has_node(node) then
					owns = true
					break
				end
			end
			if not owns and nodes then
				for node in pairs(nodes) do
					if block:has_node(node) then
						owns = true
						break
					end
				end
			end
			if owns then
				force(block)
			end
		end
		for node in pairs(last) do
			last[node] = nil
		end
		if nodes then
			for node in pairs(nodes) do
				last[node] = true
			end
		end
	end
	return any
end

---@param block_stats table<table, EvalBlockStats>
---@param block Block
---@return EvalBlockStats
local function block_entry(block_stats, block)
	local entry = block_stats[block]
	if not entry then
		entry = { visible = 0, nodes = 0, transform = 0, draw = 0 }
		block_stats[block] = entry
	end
	return entry
end

HudCanvas.update = function(self, dt, t, ui_renderer, render_settings, input_service)
	self._frame = self._frame + 1

	time.tick()

	if Profiler.frame_begin(dt) then
		HudCanvas.super.update(self, dt, t, ui_renderer, render_settings, input_service)
		return
	end

	Controls.poll()

	self._clock = self._clock + dt

	Signals.poll(self._clock)
	local blocks = self._blocks

	Follow.update(blocks, self._evaluated, dt)
	local animation_hz, data_hz = Pacing.global_rates()

	local tick, tick_dt, data_tick = self:_canvas_tick(dt, animation_hz, data_hz)

	local any = data_tick
	local evaluated_for = self._evaluated_for
	for b = 1, #blocks do
		local block = blocks[b]
		if evaluated_for[b] ~= block then
			block:force_visit()
			any = true
		elseif not any and (block:needs_frame(self._evaluated[b] ~= false, tick) or (tick and block:ticks_fast())) then
			any = true
		end
	end
	if self:_force_preview_changes(blocks) then
		any = true
	end
	local eval_stats = mod.hud_studio_eval_stats
	if eval_stats and eval_stats.timing then
		local drivers = eval_stats.drivers
		for b = 1, #blocks do
			local block = blocks[b]
			local reason = block:visit_reason(self._evaluated[b] ~= false, tick, data_tick)
			if reason then
				local entry = drivers[block]
				if not entry then
					entry = {}
					drivers[block] = entry
				end
				entry[reason] = (entry[reason] or 0) + 1
			end
		end
	end
	if not any then
		Profiler.eval_skipped(dt)
		HudCanvas.super.update(self, dt, t, ui_renderer, render_settings, input_service)
		return
	end

	local pace = self._pace
	pace.frame_dt = dt
	pace.anim_tick = tick
	pace.clock = self._clock
	pace.animation_hz = animation_hz
	pace.data_hz = data_hz

	local ctx = Context.build(tick and tick_dt or dt, t)

	local Gameplay = mod.dl.gameplay
	local game_mode_name = Gameplay and Gameplay.game_mode_name()
	if game_mode_name == "shooting_range" then
		ctx.gamemode = "meatgrinder"
	else
		ctx.gamemode = (Gameplay and Gameplay.is_in_gameplay()) and "mission" or "mourningstar"
	end
	local Player = mod.dl.player
	local local_player = Player and Player.local_player and Player.local_player()
	ctx.archetype = local_player and mod.dl.archetypes.resolve(Player.archetype_name(local_player)) or nil

	if ctx.gamemode ~= self._last_gamemode then
		self._last_gamemode = ctx.gamemode
		Sandbox.set_gamemode(ctx.gamemode)
		Block.arm_budget()
	end
	Block.tick_budget(mod.hud_studio_editor_active == true)

	Registry.begin_frame(self._frame, ctx)
	if tick then
		Signals.sample(ctx)
	end

	local force_block = Session.force_block
	local force_hover_block = Session.force_hover_block
	local force_peers = Session.force_peers
	ctx.force_nodes = Session.force_nodes

	local hide_hidden = Session.hides_hidden_blocks()
	local hidden = Session.hidden_blocks
	local block_scales = Session.block_scales
	local block_shifts = Session.block_shifts

	Profiler.eval_begin()

	local block_stats = eval_stats and eval_stats.timing and eval_stats.blocks or nil
	if block_stats and tick then
		eval_stats.ticks = eval_stats.ticks + 1
	end
	local clock = Profiler.clock
	local t_block

	for b = 1, #blocks do
		local block = blocks[b]
		if block_stats then
			t_block = clock()
		end
		local due, fast = block:tick_due(tick, data_tick)
		if not due then

			if self._evaluated[b] ~= false and block:needs_frame(true, tick) then
				if block_stats and tick then
					eval_stats.between = eval_stats.between + 1
				end
				ctx.dt = dt
				pace.block_tick = false
				pace.block_dt = 0
				local ok, evaluated = pcall(block.evaluate, block, ctx, pace)
				if not ok then
					report(block, block.name, "evaluate", evaluated)
				end
				self._evaluated[b] = ok and evaluated or nil
				self:_publish_node_shifts(block, self._evaluated[b])
				if block_stats then
					local entry = block_entry(block_stats, block)
					entry.nodes = entry.nodes + (clock() - t_block)
				end
			end
			goto continue
		end
		evaluated_for[b] = block
		if block_stats then
			local rate = fast and "animation" or "data"
			eval_stats.block_ticks[rate] = eval_stats.block_ticks[rate] + 1
		end
		local block_dt = block:begin_tick(self._clock, tick and tick_dt or dt)
		ctx.dt = block_dt
		pace.block_tick = true
		pace.block_dt = block_dt

		local folder_off = Session.folder_hidden(block)

		local blocked = block:missing_requires() ~= nil or Session.is_trashed(block)
		local visible = false

		ctx.force_shown = not hide_hidden
			and not blocked
			and (
				block == force_block
				or block == force_hover_block
				or (force_peers ~= nil and force_peers[block] == true)
			)
		if ctx.force_shown and folder_off then

			block:hold_shown()
		end
		if not blocked and not folder_off then
			local ok_vis, result = pcall(block.is_visible, block, ctx)
			if not ok_vis then
				report(block, block.name, "visibility", result)
			end

			visible = not (ok_vis and result == false)
		end
		local t_vis = block_stats and clock()
		local t_eval

		hidden[block] = (not visible) or nil
		if not visible and (blocked or hide_hidden or not ctx.force_shown) then
			self._evaluated[b] = false
			block:suspend_nodes()

			if folder_off or blocked then
				block:_release_events()
			end

			block_scales[block] = nil

			local stale_shift = block_shifts[block]
			if stale_shift then
				stale_shift[1], stale_shift[2] = 0, 0
			end

			local nodes = block.nodes
			for i = 1, #nodes do
				local stale_node_shift = Session.node_shifts[nodes[i]]
				if stale_node_shift then
					stale_node_shift[1], stale_node_shift[2] = 0, 0
				end
			end
		else

			if not visible then
				local ok_script, script_err = pcall(block.run_script, block, ctx)
				if not ok_script then
					report(block, block.name, "block script", script_err)
				end
			end
			local ok, evaluated = pcall(block.evaluate, block, ctx, pace)
			if not ok then
				report(block, block.name, "evaluate", evaluated)
			end
			self._evaluated[b] = ok and evaluated or nil
			t_eval = block_stats and clock()

			local ok_scale, block_scale = pcall(block.get_scale, block, ctx)
			if not ok_scale then
				report(block, block.name, "zoom", block_scale)
			end
			block_scales[block] = (ok_scale and block_scale) or 1

			local ok_shift, shift_x, shift_y = pcall(block.get_shift, block, ctx)
			local shift = block_shifts[block]
			if not shift then
				shift = { 0, 0 }
				block_shifts[block] = shift
			end
			if ok_shift then
				shift[1], shift[2] = shift_x, shift_y
			else
				report(block, block.name, "offset", shift_x)
				shift[1], shift[2] = 0, 0
			end
			self:_publish_node_shifts(block, self._evaluated[b])
		end

		if block_stats then
			local t_end = clock()
			local entry = block_entry(block_stats, block)
			entry.visible = entry.visible + (t_vis - t_block)
			if t_eval then
				entry.nodes = entry.nodes + (t_eval - t_vis)
				entry.transform = entry.transform + (t_end - t_eval)
			else

				entry.visible = entry.visible + (t_end - t_vis)
			end
		end
		::continue::
	end

	if block_stats and tick then
		local present = eval_stats.present
		for b = 1, #blocks do
			local counts = self._evaluated[b] ~= false and blocks[b]:present_counts()
			if counts then
				present.data = present.data + counts.data
				present.animation = present.animation + counts.animation
				present.frame = present.frame + counts.frame
			end
		end
	end

	Profiler.eval_end(self._evaluated, #blocks, dt)

	HudCanvas.super.update(self, dt, t, ui_renderer, render_settings, input_service)
end

HudCanvas._draw = function(self, pass, ui_renderer, ui_style, ui_content, position, size)
	local blocks = self._blocks
	if #blocks == 0 or Profiler.canvas_off() then

		GuiDirect.sweep_retained()
		return
	end

	Profiler.draw_begin()
	local profiling = Profiler.timing()

	local scale = HudScale.pct()
	local block_scales = Session.block_scales

	local inv_scale = ui_renderer.inverse_scale or 1
	local screen_w = ((RESOLUTION_LOOKUP and RESOLUTION_LOOKUP.width) and RESOLUTION_LOOKUP.width * inv_scale)
		or size[1]
	local screen_h = ((RESOLUTION_LOOKUP and RESOLUTION_LOOKUP.height) and RESOLUTION_LOOKUP.height * inv_scale)
		or size[2]
	local center_x = screen_w * 0.5
	local center_y = screen_h * 0.5

	local z_base = position[3] or 1

	local node_z = z_base

	local z_ceiling = z_base
	for b = 1, #blocks do
		z_ceiling = z_ceiling + #blocks[b].nodes * NODE_Z_STEP
	end

	z_ceiling = z_ceiling + (self._z_extra or 0)
	local z_extra = 0

	local backdrop = mod.hud_studio_capture_backdrop
	if backdrop then
		UIRenderer.draw_rect(ui_renderer, Vector3(0, 0, z_base - 1), Vector2(screen_w, screen_h), backdrop)
	end

	local evaluated_for = self._evaluated_for
	for b = 1, #blocks do
		local block = blocks[b]
		local evaluated = self._evaluated[b]

		if evaluated_for[b] ~= block then
			evaluated = false
			for j, owner in pairs(evaluated_for) do
				if owner == block then
					evaluated = self._evaluated[j]
					break
				end
			end
		end

		if evaluated ~= false then
			local nodes = block.nodes
			local block_off = block.offset or ZERO

			local shift_x, shift_y = Session.shift_of(block)

			local block_scale = block_scales[block] or 1

			local anchor_x, anchor_y = block:scale_anchor_offset(block_scale)
			local bx = center_x + ((block_off[1] or 0) + shift_x + anchor_x) * scale
			local by = center_y + ((block_off[2] or 0) + shift_y + anchor_y) * scale
			local node_scale = scale * block_scale

			local block_fade = block:get_fade_state()

			local prev_index = evaluated ~= nil and evaluated == block._prev_out and block._prev_node_index or nil

			for i = 1, #nodes do
				local node = nodes[i]
				local z = node_z
				node_z = node_z + NODE_Z_STEP
				local node_type = NodeTypes.get(node.type)
				local slot = i
				if prev_index then
					slot = prev_index[node]
				end
				local ev = evaluated and slot and evaluated[slot]

				local style = effective_style(node, ev and ev.style)
				if node_type and node_type.z_extra then
					local extra = node_type.z_extra(style)
					node_z = node_z + extra
					z_extra = z_extra + extra
				end

				local hidden = (ev and ev.hidden) or (style and style.visible == false)
				if node_type and node_type.draw and not hidden then
					local values = (ev and ev.values) or node.values or EMPTY

					local node_off = values.offset or (ev and ev.style and ev.style.offset) or node.offset or ZERO

					local node_shift_x, node_shift_y, node_z_boost = Session.node_shift_of(node)
					if node_z_boost ~= 0 then
						z = math_clamp(z + node_z_boost, z_base, z_ceiling)
					end
					local x = bx + ((node_off[1] or 0) + node_shift_x) * node_scale
					local y = by + ((node_off[2] or 0) + node_shift_y) * node_scale

					local draw_it = true

					local mat = CompositeMaterial.base(values.material or (style and style.material))

					if not mat and node_type.implicit_material then
						mat = node_type.implicit_material(values, style, node)
					end
					if mat and not MaterialDeps.ready_to_draw(mat) then
						draw_it = false
					end

					if draw_it then

						local rs = ui_renderer.render_settings
						local prev_alpha = rs.alpha_multiplier or 1
						local node_fade = ev and ev.node_fade or 1
						rs.alpha_multiplier = prev_alpha * block_fade * node_fade
						local ok_draw, draw_err
						if profiling then
							local started = Profiler.clock()
							ok_draw, draw_err =
								pcall(node_type.draw, ui_renderer, x, y, z, node_scale, values, style, block.name, node)
							Profiler.node_draw(node.type, block, Profiler.clock() - started)
						else
							ok_draw, draw_err =
								pcall(node_type.draw, ui_renderer, x, y, z, node_scale, values, style, block.name, node)
						end
						rs.alpha_multiplier = prev_alpha
						if not ok_draw then
							report(
								node,
								block.name,
								"draw of node '" .. tostring(node.id or node.type) .. "'",
								draw_err
							)
						end
					end
				end
			end
		end
	end

	self._z_extra = z_extra
	GuiDirect.sweep_retained()
	Profiler.draw_end()
end

return HudCanvas
