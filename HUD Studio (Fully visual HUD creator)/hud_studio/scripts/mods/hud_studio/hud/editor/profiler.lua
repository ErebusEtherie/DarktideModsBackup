---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_profiler then
	return mod.hud_studio_profiler
end

local Block = mod:core(mod.hud_studio_block, "blocks/block")

---@class Profiler
local Profiler = {}

mod._profile_time = "profiler not active"
mod._profile_armed = "profiler not active"
mod._profile_providers = "profiler not active"
mod._profile_draw = "profiler not active"

---@type { quads: integer }
local draw_stats = mod.hud_studio_draw_stats or { quads = 0 }
mod.hud_studio_draw_stats = draw_stats

local PROFILE_WINDOW = 300

local clock = os.clock

local profiling = false
local profile_frames = 0
local profile_total = 0
local profile_nodes = 0
local profile_kb = 0
local profile_armed = 0

local profile_evals = 0

local profile_seconds = 0

local _echo_results = true

local profile_draw_total = 0
local profile_draw_kb = 0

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
function Profiler.enabled()
	return profiling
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
	profile_frames, profile_total, profile_nodes, profile_kb, profile_armed = 0, 0, 0, 0, 0
	profile_evals = 0
	profile_seconds = 0
	profile_draw_total, profile_draw_kb, profile_quads = 0, 0, 0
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
		for _, entry in pairs(eval_stats.bindings) do
			entry.seconds, entry.calls = 0, 0
		end
		for _, entry in pairs(eval_stats.blocks) do
			entry.visible, entry.nodes, entry.transform, entry.updates = 0, 0, 0, 0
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

---@param seconds_by_name table<string, number>|nil
---@return string
local function breakdown(seconds_by_name)
	if not seconds_by_name then
		return "none"
	end
	local ranked = {}
	for name, seconds in pairs(seconds_by_name) do
		if seconds > 0 then
			ranked[#ranked + 1] = { name = name, ms = (seconds / profile_frames) * 1000 }
		end
	end
	if #ranked == 0 then
		return "none"
	end
	table.sort(ranked, function(a, b)
		return a.ms > b.ms
	end)
	local parts = {}
	for i = 1, #ranked do
		parts[i] = string.format("%s %.3f", ranked[i].name, ranked[i].ms)
	end
	return table.concat(parts, " | ")
end

---@param draw_ms number
---@return string
local function draw_breakdown(draw_ms)
	local types_seconds = 0
	for _, seconds in pairs(profile_node_draw) do
		types_seconds = types_seconds + seconds
	end
	local canvas_ms = draw_ms - (types_seconds / profile_frames) * 1000
	return string.format(
		"%s | canvas %.3f | %.1f quads/frame",
		breakdown(profile_node_draw),
		canvas_ms > 0 and canvas_ms or 0,
		profile_quads / profile_frames
	)
end

local TEXT_TOP_NODES = 6

---@return string phases, string nodes
local function text_breakdown()
	local s = mod.hud_studio_text_stats
	if not s or s.draws == 0 then
		return "none", "none"
	end
	local per_frame = 1 / profile_frames
	local phases = string.format(
		"prep %.3f | fit %.3f | engine %.3f | %.1f draws, %.0f chars, %.1f shadowed | %.2f formats, %.2f fit misses of %.1f fits /frame",
		s.prep * per_frame * 1000,
		s.fit * per_frame * 1000,
		s.engine * per_frame * 1000,
		s.draws * per_frame,
		s.chars * per_frame,
		s.shadowed * per_frame,
		s.formats * per_frame,
		s.fit_misses * per_frame,
		s.fits * per_frame
	)
	local ranked = {}
	for _, per in pairs(s.nodes) do
		if per.seconds > 0 then
			ranked[#ranked + 1] = per
		end
	end
	table.sort(ranked, function(a, b)
		return a.seconds > b.seconds
	end)
	local parts = {}
	for i = 1, math.min(#ranked, TEXT_TOP_NODES) do
		local per = ranked[i]
		parts[i] = string.format(
			"%s %.3f (%.0f%% changed, %d misses)",
			per.label,
			per.seconds * per_frame * 1000,
			per.changes * per_frame * 100,
			per.fit_misses
		)
	end
	return phases, (#parts > 0) and table.concat(parts, " | ") or "none"
end

local EVAL_TOP_BLOCKS = 8
local EVAL_TOP_BINDINGS = 10

---@param eval_ms number
---@return string blocks, string bindings
local function eval_breakdown(eval_ms)
	local s = mod.hud_studio_eval_stats
	if not s then
		return "none", "none"
	end
	local per_frame = 1 / profile_frames
	local to_ms = per_frame * 1000

	local blocks, blocks_seconds = {}, 0
	for _, entry in pairs(s.blocks) do
		local total = entry.visible + entry.nodes + entry.transform
		if total > 0 then
			blocks[#blocks + 1] = entry
			entry.total = total
			blocks_seconds = blocks_seconds + total
		end
	end
	table.sort(blocks, function(a, b)
		return a.total > b.total
	end)
	local parts = {}
	for i = 1, math.min(#blocks, EVAL_TOP_BLOCKS) do
		local entry = blocks[i]
		parts[i] = string.format(
			"%s %.3f (vis %.3f | nodes %.3f | xform %.3f | %.0f upd/s)",
			entry.label,
			entry.total * to_ms,
			entry.visible * to_ms,
			entry.nodes * to_ms,
			entry.transform * to_ms,
			profile_seconds > 0 and (entry.updates or 0) / profile_seconds or 0
		)
	end
	local canvas_ms = eval_ms - blocks_seconds * to_ms
	local blocks_line = string.format(
		"%d blocks, %.3f in blocks | canvas %.3f | %s",
		#blocks,
		blocks_seconds * to_ms,
		canvas_ms > 0 and canvas_ms or 0,
		(#parts > 0) and table.concat(parts, " | ") or "none"
	)

	local bindings, bindings_seconds = {}, 0
	for _, entry in pairs(s.bindings) do
		if entry.calls > 0 then
			bindings[#bindings + 1] = entry
			bindings_seconds = bindings_seconds + entry.seconds
		end
	end
	table.sort(bindings, function(a, b)
		return a.seconds > b.seconds
	end)
	parts = {}
	for i = 1, math.min(#bindings, EVAL_TOP_BINDINGS) do
		local entry = bindings[i]
		parts[i] = string.format("%s %.3f", entry.label, entry.seconds * to_ms)
	end
	local bindings_line = string.format(
		"%.1f calls/frame, %.3f total (%.2f us/call) | %s",
		s.calls * per_frame,
		bindings_seconds * to_ms,
		s.calls > 0 and (bindings_seconds / s.calls) * 1e6 or 0,
		(#parts > 0) and table.concat(parts, " | ") or "none"
	)
	return blocks_line, bindings_line
end

local TIERS = { "data", "animation", "frame" }

---@return string
local function tier_breakdown()
	local s = mod.hud_studio_eval_stats
	if not s or not s.updates then
		return "none"
	end
	local parts = {
		string.format(
			"canvas ticks %d%% of frames, block ticks %.1f animation / %.1f data per frame, %.1f between-tick visits per frame",
			(s.ticks / profile_frames) * 100,
			s.block_ticks.animation / profile_frames,
			s.block_ticks.data / profile_frames,
			(s.between or 0) / profile_frames
		),
	}
	for i = 1, #TIERS do
		local tier = TIERS[i]
		local present = s.ticks > 0 and s.present[tier] / s.ticks or 0
		local share = present > 0 and s.updates[tier] / (present * profile_frames) or 0
		parts[#parts + 1] = string.format(
			"%s %.1f upd/frame, %.0f nodes, %d%% of frames",
			tier,
			s.updates[tier] / profile_frames,
			present,
			share * 100
		)
	end
	return table.concat(parts, " | ")
end

local TOP_DRIVERS = 10

---@return string
local function driver_breakdown()
	local s = mod.hud_studio_eval_stats
	if not s or not s.drivers then
		return "none"
	end
	local ranked = {}
	for _, entry in pairs(s.drivers) do
		for reason, frames in pairs(entry) do
			if reason ~= "label" then
				ranked[#ranked + 1] = { label = entry.label, reason = reason, frames = frames }
			end
		end
	end
	if #ranked == 0 then
		return "none"
	end
	table.sort(ranked, function(a, b)
		return a.frames > b.frames
	end)
	local parts = {}
	for i = 1, math.min(#ranked, TOP_DRIVERS) do
		local driver = ranked[i]
		parts[i] = string.format("%s: %s %d%%", driver.label, driver.reason, (driver.frames / profile_frames) * 100)
	end
	return table.concat(parts, " | ")
end

local function report()
	local mean_ms = (profile_total / profile_frames) * 1000
	local mean_nodes = profile_evals > 0 and profile_nodes / profile_evals or 0
	local draw_ms = (profile_draw_total / profile_frames) * 1000
	mod._profile_time =
		string.format("eval %.3f ms + draw %.3f ms = %.3f ms/frame", mean_ms, draw_ms, mean_ms + draw_ms)
	mod._profile_armed =
		string.format("armed %d%% of %d frames", (profile_armed / profile_frames) * 100, profile_frames)
	local source_stats = mod.hud_studio_source_stats
	mod._profile_providers = breakdown(source_stats and source_stats.ms)
	mod._profile_draw = draw_breakdown(draw_ms)
	mod._profile_text, mod._profile_text_nodes = text_breakdown()
	mod._profile_eval_blocks, mod._profile_eval_bindings = eval_breakdown(mean_ms)
	mod._profile_tiers = tier_breakdown()
	mod._profile_drivers = driver_breakdown()
	if _echo_results then
		mod.dl.log.echo("[profile] update tiers: %s", mod._profile_tiers)
		mod.dl.log.echo("[profile] visits driven by: %s", mod._profile_drivers)
		mod.dl.log.echo("[profile] providers ms/frame: %s", mod._profile_providers)
		mod.dl.log.echo("[profile] eval blocks ms/frame: %s", mod._profile_eval_blocks)
		mod.dl.log.echo("[profile] eval bindings ms/frame: %s", mod._profile_eval_bindings)
		mod.dl.log.echo("[profile] draw ms/frame: %s", mod._profile_draw)
		mod.dl.log.echo("[profile] text ms/frame: %s", mod._profile_text)
		mod.dl.log.echo("[profile] text nodes ms/frame: %s", mod._profile_text_nodes)
		mod.dl.log.echo(
			"[profile] eval %.3f ms + draw %.3f ms = %.3f ms/frame | evaluated %d%% of frames | %.1f nodes (%.2f us/node) | %.1f providers/frame | %.1f + %.1f KB/frame | armed %d%% of %d frames",
			mean_ms,
			draw_ms,
			mean_ms + draw_ms,
			(profile_evals / profile_frames) * 100,
			mean_nodes,
			mean_nodes > 0 and ((mean_ms + draw_ms) * 1000 / mean_nodes) or 0,
			profile_providers / profile_frames,
			profile_kb / profile_frames,
			profile_draw_kb / profile_frames,
			(profile_armed / profile_frames) * 100,
			profile_frames
		)
	end

	reset()
end

function Profiler.eval_begin()
	if not profiling then
		mod._profile_time = "profiler not active"
		mod._profile_armed = "profiler not active"
		mod._profile_draw = "profiler not active"
		return
	end
	eval_started = clock()
	eval_heap = collectgarbage("count")
end

---@param evaluated table<integer, table|false|nil>
---@param count integer
---@param dt number  this frame's dt
function Profiler.eval_end(evaluated, count, dt)
	if not profiling or not eval_started then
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
	profile_kb = profile_kb + (kb > 0 and kb or 0)

	local source_stats = mod.hud_studio_source_stats
	if source_stats then
		profile_providers = profile_providers + (source_stats.provider_runs - provider_baseline)
		provider_baseline = source_stats.provider_runs
	end
	if Block.budget_armed() then
		profile_armed = profile_armed + 1
	end
	if profile_frames >= PROFILE_WINDOW then
		report()
	end
end

---@param dt number  this frame's dt
function Profiler.eval_skipped(dt)
	if not profiling then
		return
	end
	profile_frames = profile_frames + 1
	profile_seconds = profile_seconds + (dt or 0)
	if profile_frames >= PROFILE_WINDOW then
		report()
	end
end

function Profiler.draw_begin()
	if not profiling then
		return
	end
	draw_quads_start = draw_stats.quads
	draw_started = clock()
	draw_heap = collectgarbage("count")
end

---@param type_id string
---@param seconds number
function Profiler.node_draw(type_id, seconds)
	profile_node_draw[type_id] = (profile_node_draw[type_id] or 0) + seconds
end

function Profiler.draw_end()
	if not profiling or not draw_started then
		return
	end
	local kb = collectgarbage("count") - draw_heap
	profile_draw_total = profile_draw_total + (clock() - draw_started)
	profile_draw_kb = profile_draw_kb + (kb > 0 and kb or 0)
	profile_quads = profile_quads + (draw_stats.quads - draw_quads_start)
	draw_started = nil
end

local _active_reference = nil

mod:command("hud_studio_profile", "toggle HUD Studio block-evaluation profiling", function(reference, no_echo)
	profiling = not profiling
	reset()
	eval_started, draw_started = nil, nil

	if profiling then
		_active_reference = reference
	end

	_echo_results = not no_echo

	Block.audit_scratch(profiling)

	local stats = mod.hud_studio_source_stats
	if stats then
		stats.timing = profiling
	end
	local text_stats = mod.hud_studio_text_stats
	if text_stats then
		text_stats.timing = profiling
	end
	local eval_stats = mod.hud_studio_eval_stats
	if eval_stats then
		eval_stats.timing = profiling
	end
	mod.dl.log.echo(
		"[profile]%s evaluate + draw profiling, scratch audit %s",
		(_active_reference and string.format(" [%s]", _active_reference) or ""),
		(profiling and "ON" or "OFF")
	)
	if not profiling then
		_active_reference = nil
	end
end)

mod.hud_studio_profiler = Profiler

return Profiler
