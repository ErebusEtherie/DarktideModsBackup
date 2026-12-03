---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_profiler then
	return mod.hud_studio_profiler
end

local Block = mod:core(mod.hud_studio_block, "blocks/block")
local Store = mod:core(mod.hud_studio_store, "document/store")

local BlockRow = mod:core(mod.hud_studio_block_row_component, "hud/editor/elements/row/block_row")
local NodeRow = mod:core(mod.hud_studio_node_row_component, "hud/editor/elements/row/node_row")

---@class Profiler
local Profiler = {}

---@type { quads: integer }
local draw_stats = mod.hud_studio_draw_stats or { quads = 0 }
mod.hud_studio_draw_stats = draw_stats

local RUN = { "on", "off", "timed", "off", "timed", "off", "on" }
local RUN_WINDOWS = #RUN
local WINDOW_SECONDS = 4
local SETTLE_SECONDS = 0.5

local WARMUP_SECONDS = 3

local MISC_SHARE = 0.02

local SHOWN_ZERO = 0.0005

---@class ProfileRun
---@field waiting boolean          not started: warming up, or the guard is still armed
---@field warmup number            seconds of WARMUP_SECONDS still to run
---@field window integer           1..RUN_WINDOWS, an index into RUN
---@field settle number            seconds still to drop before this window counts
---@field frames integer           counted frames in this window
---@field dt number                their summed dt
---@field window_ms number[]       per finished window, the mean frame time in ms
---@field window_kind string[]     per finished window, its RUN kind
---@field off_frames integer       counted off-window frames
---@field off_runs integer         provider writes during counted off-window frames
---@field runs_mark integer        provider_runs at the last frame_begin
---@field off_counted boolean      the previous frame was a counted off-window frame
---@field done boolean             the last window closed; finishes on the next frame_begin

---@class ProfileRow
---@field key string               stable, so fold state survives
---@field label string
---@field ms number|nil            the bar's and the sort's value, in the category's unit (ms/frame

---@field text string|nil          the value as shown; nil = ms as "%.3f"
---@field group string|nil         the Overview's group column; shown on a group's first row
---@field tooltip string|nil       the row's tooltip, a loc family id
---@field children ProfileRow[]|nil

---@class ProfileResult
---@field frames integer           timed-window frames counted
---@field on_ms number             mean frame time, HUD on, untimed
---@field off_ms number            mean frame time, canvas off
---@field timed_ms number          mean frame time, HUD on, timed
---@field delta_ms number          HUD Studio's cost: the mean paired on - off delta
---@field spread_ms number         noise: the paired deltas' max - min
---@field cap string|nil           the frame limiter that pinned the frame time, as shown; nil = none
---@field pinned_ms number|nil     every window's frame time within PIN_SHARE of this mean: something

---@field off_provider_runs number  provider writes per frame during off-windows; should be ~0
---@field eval_ms number           canvas eval, mean per timed frame
---@field draw_ms number
---@field categories table<string, ProfileRow[]>
---@field name string|nil          the saved run this is; nil = not saved

---@type ProfileRun|nil
local run = nil
---@type ProfileResult|nil
local result = nil
---@type string|nil
local run_error = nil

local counting = false

local canvas_is_off = false

local query = Application and Application.query_performance_counter
local since = Application and Application.time_since_query
local use_counter = query ~= nil and since ~= nil
local epoch = nil

local function counter_clock()
	return since(epoch) * 0.001
end

local clock = use_counter and counter_clock or os.clock
Profiler.clock = clock

local function step_clock()
	if use_counter then
		epoch = query()
	end
end

local profile_frames = 0
local profile_total = 0
local profile_nodes = 0

local profile_evals = 0

local profile_seconds = 0

local profile_kb, profile_kb_passes = 0, 0
local profile_draw_kb, profile_draw_kb_passes = 0, 0

local profile_draw_total = 0

---@type table<string, number>
local profile_node_draw = {}
local profile_quads = 0
local draw_quads_start = 0

local profile_providers = 0
local provider_baseline = 0

local EMPTY_STATS = { provider_runs = 0 }

local eval_started, eval_heap = nil, nil
local draw_started, draw_heap = nil, nil

---@return boolean
function Profiler.timing()
	return counting
end

---@param evaluated table<integer, table|false|nil>
---@param count integer  number of blocks, i.e. the range to walk
---@return integer
local function node_count(evaluated, count)
	local n = 0
	for i = 1, count do
		local ev = evaluated[i]
		if type(ev) == "table" then
			n = n + #ev
		end
	end
	return n
end

local function reset()
	profile_frames, profile_total, profile_nodes = 0, 0, 0
	profile_evals = 0
	profile_seconds = 0
	profile_kb, profile_kb_passes, profile_draw_kb, profile_draw_kb_passes = 0, 0, 0, 0
	profile_draw_total, profile_quads = 0, 0
	for type_id in pairs(profile_node_draw) do
		profile_node_draw[type_id] = 0
	end
	local eval_stats = mod.hud_studio_eval_stats
	if eval_stats then
		eval_stats.calls = 0
		eval_stats.ticks = 0
		eval_stats.block_ticks.animation, eval_stats.block_ticks.data = 0, 0
		eval_stats.between = 0
		for block in pairs(eval_stats.drivers) do
			eval_stats.drivers[block] = nil
		end
		for tier in pairs(eval_stats.updates) do
			eval_stats.updates[tier] = 0
			eval_stats.present[tier] = 0
		end
		for fn in pairs(eval_stats.bindings) do
			eval_stats.bindings[fn] = nil
		end
		for _, entry in pairs(eval_stats.blocks) do
			entry.visible, entry.nodes, entry.transform, entry.updates, entry.draw = 0, 0, 0, 0, 0
		end
		for block in pairs(eval_stats.scripts) do
			eval_stats.scripts[block] = nil
		end
	end
	local text_stats = mod.hud_studio_text_stats
	if text_stats then
		text_stats.draws, text_stats.chars, text_stats.shadowed, text_stats.formats = 0, 0, 0, 0
		text_stats.fits, text_stats.fit_misses = 0, 0
		text_stats.prep, text_stats.fit, text_stats.engine = 0, 0, 0
		for _, per in pairs(text_stats.nodes) do
			per.seconds, per.changes, per.fit_misses = 0, 0, 0
		end
	end
	profile_providers = 0
	provider_baseline = (mod.hud_studio_source_stats or EMPTY_STATS).provider_runs
	local stats = mod.hud_studio_source_stats
	if stats and stats.ms then
		for name in pairs(stats.ms) do
			stats.ms[name] = 0
		end
	end
end

function Profiler.eval_begin()
	if not counting then
		return
	end
	eval_started = clock()
	eval_heap = collectgarbage("count")
end

---@param evaluated table<integer, table|false|nil>
---@param count integer
---@param dt number  this frame's dt
function Profiler.eval_end(evaluated, count, dt)
	if not eval_started then
		return
	end
	local kb = collectgarbage("count") - eval_heap
	local elapsed = clock() - eval_started
	eval_started = nil

	profile_frames = profile_frames + 1
	profile_seconds = profile_seconds + (dt or 0)
	profile_evals = profile_evals + 1
	profile_total = profile_total + elapsed
	profile_nodes = profile_nodes + node_count(evaluated, count)
	if kb >= 0 then
		profile_kb, profile_kb_passes = profile_kb + kb, profile_kb_passes + 1
	end

	local source_stats = mod.hud_studio_source_stats
	if source_stats then
		profile_providers = profile_providers + (source_stats.provider_runs - provider_baseline)
		provider_baseline = source_stats.provider_runs
	end
end

---@param dt number  this frame's dt
function Profiler.eval_skipped(dt)
	if not counting then
		return
	end
	profile_frames = profile_frames + 1
	profile_seconds = profile_seconds + (dt or 0)
end

function Profiler.draw_begin()
	if not counting then
		return
	end
	draw_quads_start = draw_stats.quads
	draw_started = clock()
	draw_heap = collectgarbage("count")
end

---@param type_id string
---@param block Block
---@param seconds number
function Profiler.node_draw(type_id, block, seconds)
	if not draw_started then
		return
	end
	profile_node_draw[type_id] = (profile_node_draw[type_id] or 0) + seconds
	local eval_stats = mod.hud_studio_eval_stats
	local entry = eval_stats and eval_stats.blocks[block]
	if entry then
		entry.draw = entry.draw + seconds
	end
end

function Profiler.draw_end()
	if not draw_started then
		return
	end
	local kb = collectgarbage("count") - draw_heap
	profile_draw_total = profile_draw_total + (clock() - draw_started)
	if kb >= 0 then
		profile_draw_kb, profile_draw_kb_passes = profile_draw_kb + kb, profile_draw_kb_passes + 1
	end
	profile_quads = profile_quads + (draw_stats.quads - draw_quads_start)
	draw_started = nil
end

---@param on boolean
local function set_timing(on)
	local stats = mod.hud_studio_source_stats
	if stats then
		stats.timing, stats.clock = on, clock
	end
	local text_stats = mod.hud_studio_text_stats
	if text_stats then
		text_stats.timing, text_stats.clock = on, clock
	end
	local eval_stats = mod.hud_studio_eval_stats
	if eval_stats then
		eval_stats.timing, eval_stats.clock = on, clock
	end
	Block.audit_scratch(on)
end

---@return ProfileRun
local function new_run()
	return {
		waiting = true,
		warmup = WARMUP_SECONDS,
		window = 0,
		settle = 0,
		frames = 0,
		dt = 0,
		window_ms = {},
		window_kind = {},
		off_frames = 0,
		off_runs = 0,
		runs_mark = (mod.hud_studio_source_stats or EMPTY_STATS).provider_runs,
		off_counted = false,
		done = false,
	}
end

---@param index integer
local function open_window(index)
	run.window, run.settle, run.frames, run.dt = index, SETTLE_SECONDS, 0, 0
end

---@param kind string
---@return number
local function kind_mean(kind)
	local sum, count = 0, 0
	for i = 1, #run.window_ms do
		if run.window_kind[i] == kind then
			sum, count = sum + run.window_ms[i], count + 1
		end
	end
	return sum / count
end

---@param i integer
---@param step integer
---@return integer
local function nearest_on(i, step)
	local j = i + step
	while run.window_kind[j] ~= "on" do
		j = j + step
	end
	return j
end

---@return number delta_ms, number spread_ms
local function paired_delta()
	local ms = run.window_ms
	local sum, count, low, high = 0, 0, math.huge, -math.huge
	for i = 1, #ms do
		if run.window_kind[i] == "off" then
			local before, after = nearest_on(i, -1), nearest_on(i, 1)
			local on_ms = ms[before] + (ms[after] - ms[before]) * (i - before) / (after - before)
			local delta = on_ms - ms[i]
			sum, count = sum + delta, count + 1
			low, high = math.min(low, delta), math.max(high, delta)
		end
	end
	return sum / count, high - low
end

---@param rows ProfileRow[]
---@param total_ms number
---@param parent_key string
---@return ProfileRow[]
local function sort_and_fold(rows, total_ms, parent_key)
	table.sort(rows, function(a, b)
		return a.ms > b.ms
	end)
	while #rows > 0 and rows[#rows].ms < SHOWN_ZERO do
		rows[#rows] = nil
	end
	local cut = total_ms * MISC_SHARE
	local kept = #rows
	while kept > 0 and rows[kept].ms < cut do
		kept = kept - 1
	end
	if kept < #rows - 1 then
		local misc = { key = parent_key .. "/misc", ms = 0, children = {} }
		for i = kept + 1, #rows do
			misc.ms = misc.ms + rows[i].ms
			misc.children[#misc.children + 1] = rows[i]
			rows[i] = nil
		end
		misc.label = mod:localize("profiler_misc", #misc.children)
		rows[kept + 1] = misc
	end
	return rows
end

---@param block Block
---@param entry EvalBlockStats
---@param to_ms number
---@return ProfileRow
local function block_row(block, entry, to_ms)
	local key = "block:" .. tostring(block)
	local children = {}

	local script = mod.hud_studio_eval_stats.scripts[block] or 0
	local seconds = {
		visible = entry.visible - script,
		script = script,
		nodes = entry.nodes,
		transform = entry.transform,
		draw = entry.draw,
	}
	for _, part in ipairs({ "visible", "script", "nodes", "transform", "draw" }) do
		children[#children + 1] = {
			key = key .. "/" .. part,
			label = mod:localize("profiler_block_" .. part),
			ms = seconds[part] * to_ms,
			tooltip = "profiler_block_" .. part .. "_tooltip",
		}
	end
	children[#children + 1] = {
		key = key .. "/updates",
		label = mod:localize("profiler_block_updates"),
		text = string.format("%.0f", profile_seconds > 0 and (entry.updates or 0) / profile_seconds or 0),
		tooltip = "profiler_block_updates_tooltip",
	}
	return {
		key = key,
		label = BlockRow.label(block),
		ms = (entry.visible + entry.nodes + entry.transform + entry.draw) * to_ms,
		children = children,
	}
end

---@param to_ms number  seconds over the run -> ms per timed frame
---@param total_ms number  eval + draw ms per timed frame
---@return ProfileRow[]
local function blocks_rows(to_ms, total_ms)
	local Session = mod:core(mod.hud_studio_session, "document/session")
	local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
	local groups, group_by_owner, blocks_ms = {}, {}, 0
	local eval_stats = mod.hud_studio_eval_stats
	for block, entry in pairs(eval_stats and eval_stats.blocks or {}) do
		local row = block_row(block, entry, to_ms)
		if row.ms > 0 then
			local owner = Session.is_mod_block(block) and block.origin.mod or BlockLibrary.workspace_of(block)
			local group = group_by_owner[owner or false]
			if not group then
				group = {
					key = "group:" .. tostring(owner),
					label = owner or mod:localize("lib_workspace_mine"),
					ms = 0,
					children = {},
				}
				group_by_owner[owner or false] = group
				groups[#groups + 1] = group
			end
			group.ms = group.ms + row.ms
			group.children[#group.children + 1] = row
			blocks_ms = blocks_ms + row.ms
		end
	end
	for i = 1, #groups do
		sort_and_fold(groups[i].children, groups[i].ms, groups[i].key)
	end
	local canvas_ms = total_ms - blocks_ms
	if canvas_ms > 0 then
		groups[#groups + 1] = {
			key = "canvas",
			label = mod:localize("profiler_canvas"),
			ms = canvas_ms,
			tooltip = "profiler_canvas_blocks_tooltip",
		}
	end
	return sort_and_fold(groups, total_ms, "blocks")
end

---@param seconds_by_name table<string, number>|nil
---@param prefix string  the rows' key prefix
---@param to_ms number
---@return ProfileRow[] rows, number total_ms
local function named_rows(seconds_by_name, prefix, to_ms)
	local rows, total_ms = {}, 0
	for name, seconds in pairs(seconds_by_name or {}) do
		if seconds > 0 then
			rows[#rows + 1] = { key = prefix .. name, label = name, ms = seconds * to_ms }
			total_ms = total_ms + seconds * to_ms
		end
	end
	return rows, total_ms
end

---@param eval_ms number
---@param draw_ms number
---@return ProfileRow[]
local function overview_rows(eval_ms, draw_ms)
	local frames = profile_frames
	local s = mod.hud_studio_eval_stats
	local t = mod.hud_studio_text_stats
	local mean_nodes = profile_evals > 0 and profile_nodes / profile_evals or 0
	local rows, group = {}, nil
	local function add(key, ms, text)
		rows[#rows + 1] = {
			key = key,
			label = mod:localize("profiler_overview_" .. key),
			ms = ms,
			text = text,
			group = group,
			tooltip = "profiler_overview_" .. key .. "_tooltip",
		}
	end
	local function info(key, format, value)
		add(key, nil, string.format(format, value))
	end

	group = mod:localize("profiler_group_eval")
	add("eval", eval_ms)
	info("evaluated", "%d%%", (profile_evals / frames) * 100)
	info("nodes", "%.1f", mean_nodes)
	info("us_per_node", "%.2f", mean_nodes > 0 and eval_ms * 1000 / mean_nodes or 0)
	info("providers", "%.1f", profile_providers / frames)
	if s then
		local bindings_seconds = 0
		for _, entry in pairs(s.bindings) do
			bindings_seconds = bindings_seconds + entry.seconds
		end
		info("binding_calls", "%.1f", s.calls / frames)
		info("us_per_call", "%.2f", s.calls > 0 and (bindings_seconds / s.calls) * 1e6 or 0)
	end

	group = mod:localize("profiler_group_draw")
	add("draw", draw_ms)
	info("quads", "%.1f", profile_quads / frames)
	if t and (t.draws or 0) > 0 then
		info("text_draws", "%.1f", t.draws / frames)
		info("text_chars", "%.0f", t.chars / frames)
		info("text_shadowed", "%.1f", t.shadowed / frames)
		info("text_formats", "%.2f", t.formats / frames)
		info("text_fits", "%.1f", t.fits / frames)
		info("text_fit_misses", "%.2f", t.fit_misses / frames)
	end

	group = mod:localize("profiler_group_memory")
	local eval_kb = profile_kb_passes > 0 and (profile_kb / profile_kb_passes) * (profile_evals / frames) or 0
	info("eval_kb", "%.1f", eval_kb)
	info("draw_kb", "%.1f", profile_draw_kb_passes > 0 and profile_draw_kb / profile_draw_kb_passes or 0)

	if s then
		group = mod:localize("profiler_group_ticks")
		info("canvas_ticks", "%d%%", (s.ticks / frames) * 100)
		info("animation_ticks", "%.1f", s.block_ticks.animation / frames)
		info("data_ticks", "%.1f", s.block_ticks.data / frames)
		info("between", "%.1f", (s.between or 0) / frames)
	end
	return rows
end

---@param to_ms number
---@return ProfileRow[]
local function bindings_rows(to_ms)
	local s = mod.hud_studio_eval_stats
	local rows, total_ms = {}, 0
	for fn, entry in pairs(s and s.bindings or {}) do
		if entry.calls > 0 then
			local ms = entry.seconds * to_ms
			local label = BlockRow.label(entry.block) .. "/" .. NodeRow.label(entry.node) .. "." .. entry.field
			rows[#rows + 1] = { key = "binding:" .. tostring(fn), label = label, ms = ms }
			total_ms = total_ms + ms
		end
	end
	return sort_and_fold(rows, total_ms, "bindings")
end

---@param to_ms number
---@param draw_ms number
---@return ProfileRow[]
local function draw_rows(to_ms, draw_ms)
	local rows, types_ms = named_rows(profile_node_draw, "type:", to_ms)
	if draw_ms - types_ms > 0 then
		rows[#rows + 1] = {
			key = "canvas",
			label = mod:localize("profiler_canvas"),
			ms = draw_ms - types_ms,
			tooltip = "profiler_canvas_draw_tooltip",
		}
	end
	return sort_and_fold(rows, draw_ms, "draw")
end

---@param to_ms number
---@return ProfileRow[]
local function text_rows(to_ms)
	local s = mod.hud_studio_text_stats
	if not s or (s.draws or 0) == 0 then
		return {}
	end
	local phases = { key = "phases", label = mod:localize("profiler_text_phases"), ms = 0, children = {} }
	for _, phase in ipairs({ "prep", "fit", "engine" }) do
		local ms = s[phase] * to_ms
		phases.children[#phases.children + 1] =
			{ key = "phase:" .. phase, label = mod:localize("profiler_text_" .. phase), ms = ms }
		phases.ms = phases.ms + ms
	end

	local label_by_name = {}
	local eval_stats = mod.hud_studio_eval_stats
	for block in pairs(eval_stats and eval_stats.blocks or {}) do
		label_by_name[block.name] = BlockRow.label(block)
	end
	local nodes = { key = "nodes", label = mod:localize("profiler_text_nodes"), ms = 0, children = {} }
	for node, per in pairs(s.nodes) do
		if per.seconds > 0 then
			local ms = per.seconds * to_ms
			local label = (label_by_name[per.block_name] or tostring(per.block_name)) .. "/" .. NodeRow.label(node)
			nodes.children[#nodes.children + 1] = {
				key = "node:" .. tostring(node),
				label = mod:localize("profiler_text_node", label, (per.changes / profile_frames) * 100, per.fit_misses),
				ms = ms,
			}
			nodes.ms = nodes.ms + ms
		end
	end
	sort_and_fold(phases.children, phases.ms, "phases")
	sort_and_fold(nodes.children, nodes.ms, "nodes")
	return { phases, nodes }
end

local TIERS = { "data", "animation", "frame" }

---@return ProfileRow[]
local function tiers_rows()
	local s = mod.hud_studio_eval_stats
	if not s or not s.updates then
		return {}
	end
	local frames = profile_frames
	local rows = {}
	for i = 1, #TIERS do
		local tier = TIERS[i]
		local present = s.ticks > 0 and s.present[tier] / s.ticks or 0
		local share = present > 0 and s.updates[tier] / (present * frames) or 0
		local per_frame = s.updates[tier] / frames
		rows[i] = {
			key = "tier:" .. tier,
			label = mod:localize("profiler_tier", tier, present, share * 100),
			ms = per_frame,
			text = string.format("%.1f", per_frame),
		}
	end
	return rows
end

---@return ProfileRow[]
local function drivers_rows()
	local s = mod.hud_studio_eval_stats
	local rows = {}
	for block, entry in pairs(s and s.drivers or {}) do
		local label = BlockRow.label(block)
		for reason, frames in pairs(entry) do
			local share = (frames / profile_frames) * 100
			rows[#rows + 1] = {
				key = "driver:" .. tostring(block) .. ":" .. reason,
				label = label .. ": " .. reason,
				ms = share,
				text = string.format("%d", share),
			}
		end
	end
	table.sort(rows, function(a, b)
		return a.ms > b.ms
	end)
	return rows
end

---@param eval_ms number
---@param draw_ms number
---@return table<string, ProfileRow[]>
local function category_rows(eval_ms, draw_ms)
	local to_ms = 1000 / profile_frames
	local source_stats = mod.hud_studio_source_stats
	local providers, providers_ms = named_rows(source_stats and source_stats.ms, "provider:", to_ms)
	return {
		overview = overview_rows(eval_ms, draw_ms),
		blocks = blocks_rows(to_ms, eval_ms + draw_ms),
		bindings = bindings_rows(to_ms),
		draw = draw_rows(to_ms, draw_ms),
		text = text_rows(to_ms),
		providers = sort_and_fold(providers, providers_ms, "providers"),
		tiers = tiers_rows(),
		drivers = drivers_rows(),
	}
end

Profiler.CATEGORIES = { "overview", "blocks", "bindings", "draw", "text", "providers", "tiers", "drivers" }

local CAP_SLACK = 1.05

---@param off_ms number
---@return string|nil
local function frame_cap(off_ms)
	if not Application then
		return nil
	end
	local ok_vsync, vsync = pcall(Application.user_setting, "vsync")
	if ok_vsync and vsync == true then
		return mod:localize("profiler_cap_vsync")
	end
	local ok_cap, cap = pcall(Application.render_config, "settings", "nv_framerate_cap")
	if ok_cap and type(cap) == "number" and cap > 0 and off_ms < (1000 / cap) * CAP_SLACK then
		return mod:localize("profiler_cap_fps", cap)
	end
	return nil
end

local PIN_SHARE = 0.005

---@return number|nil
local function pinned_ms()
	local ms = run.window_ms
	local sum, low, high = 0, math.huge, -math.huge
	for i = 1, #ms do
		sum, low, high = sum + ms[i], math.min(low, ms[i]), math.max(high, ms[i])
	end
	local mean = sum / #ms
	return (high - low) < mean * PIN_SHARE and mean or nil
end

---@return ProfileResult
local function build_result()
	local off_ms = kind_mean("off")
	local delta_ms, spread_ms = paired_delta()
	local frames = profile_frames
	local eval_ms = (profile_total / frames) * 1000
	local draw_ms = (profile_draw_total / frames) * 1000
	return {
		frames = frames,
		on_ms = kind_mean("on"),
		off_ms = off_ms,
		timed_ms = kind_mean("timed"),
		delta_ms = delta_ms,
		spread_ms = spread_ms,
		cap = frame_cap(off_ms),
		pinned_ms = pinned_ms(),
		off_provider_runs = run.off_runs / run.off_frames,
		eval_ms = eval_ms,
		draw_ms = draw_ms,
		categories = category_rows(eval_ms, draw_ms),
	}
end

local function restart()
	reset()
	run = new_run()
end

function Profiler.start()
	reset()
	eval_started, draw_started = nil, nil
	run = new_run()
	result, run_error = nil, nil
end

function Profiler.stop()
	if not run then
		return
	end

	local eval_stats = mod.hud_studio_eval_stats
	if eval_stats then
		for fn in pairs(eval_stats.bindings) do
			eval_stats.bindings[fn] = nil
		end
	end
	run = nil
	counting, canvas_is_off = false, false
	eval_started, draw_started = nil, nil
	set_timing(false)
end

function Profiler.clear()
	Profiler.stop()
	result = nil
end

---@return boolean
function Profiler.running()
	return run ~= nil
end

---@return number done, integer total, boolean waiting
function Profiler.progress()
	if not run then
		return 0, RUN_WINDOWS, false
	end
	local done = #run.window_ms
	if not run.waiting and not run.done then
		done = done + run.dt / WINDOW_SECONDS
	end
	return done, RUN_WINDOWS, run.waiting
end

---@return ProfileResult|nil
function Profiler.result()
	return result
end

---@return string|nil
function Profiler.run_error()
	return run_error
end

---@return boolean
function Profiler.canvas_off()
	return canvas_is_off
end

---@param key string  the reason's loc key
local function cancel(key)
	Profiler.stop()
	local text = mod:localize(key)
	run_error = mod.dl.loc_helpers.warning(text)
	mod:notify(text)
end

function Profiler.watch()

	if not run or run.done or mod.hud_studio_editor_active == true then
		return
	end
	if IS_WINDOWS and Window and Window.has_focus and not Window.has_focus() then
		cancel("profiler_focus_cancelled")

	elseif not run.waiting and Managers.input:cursor_active() then
		cancel("profiler_cursor_cancelled")
	end
end

---@param dt number  this frame's dt
---@return boolean off
function Profiler.frame_begin(dt)
	if not run then
		return false
	end

	local runs = (mod.hud_studio_source_stats or EMPTY_STATS).provider_runs
	if run.off_counted then
		run.off_runs = run.off_runs + (runs - run.runs_mark)
	end
	run.runs_mark = runs
	run.off_counted = false
	counting, canvas_is_off = false, false

	if run.done then
		result = build_result()
		Profiler.stop()
		mod:notify(mod:localize("profiler_finished"))
		return false
	end

	if mod.hud_studio_editor_active == true then
		cancel("profiler_editor_cancelled")
		return false
	end

	if run.waiting then
		run.warmup = run.warmup - dt
	end

	if Block.budget_armed() then
		if not run.waiting then
			restart()
		end
		set_timing(false)
		return false
	end
	if run.waiting then
		if run.warmup > 0 then
			set_timing(false)
			return false
		end
		run.waiting = false
		open_window(1)
	end
	step_clock()

	local kind = RUN[run.window]
	local off = kind == "off"
	canvas_is_off = off
	if run.settle > 0 then
		run.settle = run.settle - dt
	else
		run.frames = run.frames + 1
		run.dt = run.dt + dt
		if off then
			run.off_frames = run.off_frames + 1
			run.off_counted = true
		elseif kind == "timed" then
			counting = true
		end
		if run.dt >= WINDOW_SECONDS then
			local n = #run.window_ms + 1
			run.window_ms[n] = (run.dt / run.frames) * 1000
			run.window_kind[n] = kind
			if run.window >= RUN_WINDOWS then

				run.done = true
			else
				open_window(run.window + 1)
			end
		end
	end
	set_timing(counting)
	return off
end

---@param row ProfileRow
---@return string
function Profiler.value_text(row)
	return row.text or string.format("%.3f", row.ms)
end

---@param out string[]
---@param rows ProfileRow[]
---@param depth integer
local function rows_text(out, rows, depth)
	for i = 1, #rows do
		local row = rows[i]
		if row.group and row.group ~= (rows[i - 1] or {}).group then
			out[#out + 1] = string.rep("    ", depth) .. row.group
		end
		out[#out + 1] = string.format("%s%7s  %s", string.rep("    ", depth), Profiler.value_text(row), row.label)
		if row.children then
			rows_text(out, row.children, depth + 1)
		end
	end
end

---@param res ProfileResult
---@return string
function Profiler.headline(res)
	local delta = res.delta_ms
	if res.cap then
		return mod:localize("profiler_capped", res.cap)
	end
	if res.pinned_ms then
		return mod:localize("profiler_pinned", res.pinned_ms, 1000 / res.pinned_ms)
	end

	local fps = 1000 / res.off_ms - 1000 / (res.off_ms + delta)
	if math.abs(delta) < res.spread_ms then
		return mod:localize("profiler_within_noise", delta, fps, res.spread_ms)
	end
	return mod:localize("profiler_summary", delta, fps, res.spread_ms)
end

---@param res ProfileResult
---@return string
function Profiler.frame_line(res)
	return mod:localize("profiler_frame_line", res.on_ms, 1000 / res.on_ms, res.off_ms, 1000 / res.off_ms)
end

---@param res ProfileResult
---@return string
function Profiler.canvas_line(res)
	return mod:localize("profiler_canvas_line", res.eval_ms, res.draw_ms, res.frames)
end

---@param res ProfileResult
---@return string
function Profiler.overhead_line(res)
	return mod:localize("profiler_overhead_line", res.timed_ms - res.on_ms)
end

---@param res ProfileResult
---@return string|nil
function Profiler.providers_line(res)
	if res.off_provider_runs < 0.01 then
		return nil
	end
	return mod:localize("profiler_providers_leak", res.off_provider_runs)
end

---@return string
function Profiler.result_text()
	if not result then
		return ""
	end
	local out = {}
	out[#out + 1] = Profiler.headline(result)
	out[#out + 1] = Profiler.frame_line(result)
	out[#out + 1] = Profiler.canvas_line(result)
	out[#out + 1] = Profiler.overhead_line(result)
	out[#out + 1] = Profiler.providers_line(result)
	for _, key in ipairs(Profiler.CATEGORIES) do
		out[#out + 1] = ""
		out[#out + 1] =
			string.format("%s (%s)", mod:localize("profiler_category_" .. key), mod:localize("profiler_unit_" .. key))
		rows_text(out, result.categories[key] or {}, 0)
	end
	return table.concat(out, "\n")
end

local FILETIME_PER_SECOND = 1e7
local FILETIME_UNIX_EPOCH = 11644473600

---@param name string
---@return string
local function run_path(name)
	return mod.dl.file.appdata("profiles/" .. name .. ".lua")
end

---@param name string
---@return string
local function file_safe(name)
	return (name:gsub('[%c<>:"/\\|?*]', ""):match("^%s*(.-)[%s%.]*$"))
end

---@class ProfileSavedRun
---@field name string
---@field date string|nil   when it was saved, as shown; nil = unknown
---@field modified number   FILETIME ticks, 0 = unknown

---@return ProfileSavedRun[]
function Profiler.saved_runs()
	local File = mod.dl.file
	local files = File.list(File.appdata("profiles"), "lua")
	local runs = {}
	for i = 1, #files do
		local name = files[i]:gsub("%.lua$", "")
		local modified = File.modified(run_path(name)) or 0
		local seconds = modified > 0 and math.floor(modified / FILETIME_PER_SECOND) - FILETIME_UNIX_EPOCH
		runs[i] = { name = name, modified = modified, date = seconds and File.stamp("%Y-%m-%d %H:%M", seconds) or nil }
	end
	table.sort(runs, function(a, b)
		if a.modified ~= b.modified then
			return a.modified > b.modified
		end
		return a.name < b.name
	end)
	return runs
end

---@param name string
---@return string|nil saved_name  nil = not saved
---@return boolean|nil exists     refused: another run has the name
function Profiler.save(name)
	if not result then
		return nil
	end
	name = file_safe(name)
	if name == "" then
		name = mod.dl.file.stamp() or "latest"
	end
	local path = run_path(name)
	if name ~= result.name and mod.dl.file.file_exists(path) then
		return nil, true
	end
	local previous = result.name
	result.name = name
	if not Store.write_table(path, result) then
		result.name = previous
		return nil
	end
	return name
end

---@param name string
---@return boolean loaded
function Profiler.load(name)
	local saved = Store.read_untrusted(run_path(name))

	if not (saved and type(saved.categories) == "table" and type(saved.spread_ms) == "number") then
		return false
	end
	saved.name = name
	result = saved
	return true
end

---@param name string
---@return boolean removed
function Profiler.delete(name)
	local removed = mod.dl.file.remove(run_path(name))
	if removed and result and result.name == name then
		result = nil
	end
	return removed
end

mod.hud_studio_profiler = Profiler

return Profiler
