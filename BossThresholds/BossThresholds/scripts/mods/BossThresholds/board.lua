local mod = get_mod("BossThresholds")
local modules = mod:persistent_table("BossThresholds_modules")

-- The state of every trigger line, and its chance right now.
--
-- Each monster candidate carries two outcomes, a monster at its monster line and a patrol at its patrol
-- line; each daemonhost candidate one. A section's outcomes and its "nothing here" share sum to one.
-- As the team passes lines, an outcome is ruled out once nothing came for it, and the section's chances
-- renormalise over what is left. A matched spawn resolves the whole section.
--
-- The Twins are a pool of their own with a single odds section ("all"): each spot's line weighs its prior
-- and there is no "nothing here" share, since the modifier always spawns them once. A Twins spawn matched
-- to a spot resolves the pool.
--
-- With a captain modifier on, each monster line also carries a captain part, and each captain-only spawner
-- gets a line of its own (weight 0, so it shows through its captain part alone). Captain points sit on the
-- monster line, so the line's own state serves both parts. The board keeps two sets of point ids: K, a
-- captain spawned there, and R, the line was ruled out with no captain. Captains turns them into a chance
-- per point, rerun at most once per tick and only when a set changed. A captain part is spent once its
-- point is in K or R. A line stays drawn while either part is live, so a line in a resolved monster section
-- is kept for its captain part.
--
-- A third set, O, holds the points OWED a captain: ruled out, but R with them would leave Captains no path.
-- The server holds a crossed captain back while pacing is off, and some pauses send the client nothing (a
-- level script turning pacing off for an event). Captains treats an owed point as unknown, its line draws
-- as pending, and a captain spawning there moves it to K. No timeout: the server's hold has none.
--
-- A crossed line is only PENDING at first (spec, "When a crossed line counts"). It is ruled out once the
-- model is RULE_OUT_METRES past it AND spawning has been on for RULE_OUT_SECONDS since it was crossed.
--
-- While monster spawning is off the server keeps a crossed boss queued and spawns it the moment spawning
-- is back on, so a line crossed then has not come up empty yet. The caller says when spawning is off (the
-- server's own gate when this machine is the server, the enemy count near the server's cap otherwise),
-- and the clock on every pending line restarts while it is. Captain parts are held with them, so a held
-- line stays out of R. Nothing pauses the Twins, so a Twins line is never held.
--
-- A line the team passed while this client was not watching (a join or reconnect mid-mission, or the mod
-- switched off) is UNKNOWN: a spawn there was never seen, so it is neither empty nor resolved. It is not
-- drawn, never ruled out, and keeps its weight in its section, so the lines ahead keep their prior share
-- and never read certain on the strength of lines nobody watched. Its captain point stays out of K and R,
-- which Captains reads as unknown.
--
-- A modifier that fills a pool by travel distance (Mutators) deletes that pool's rolled picks and lays a
-- chain instead, which can put several in one section: the captain modifiers do it to captains, and others
-- to the monsters, the daemonhosts or the boss patrols. A filled pool's lines take their chance from a
-- chain model of their own (chain.lua), fed like the captains' (K, R and O below), and its spawns resolve
-- no section. Its label takes no part in the section odds (joint.lua), but its picks were rolled before
-- the fill deleted them, so the other pool's odds still count them.
local Board = {}

local RULE_OUT_METRES = 25
local RULE_OUT_SECONDS = 5
-- A drawn line stays drawn until it is this far beyond the draw distance, so a disc at the edge does not
-- blink in and out as the team's progress wobbles by a metre.
local DRAW_MARGIN = 10
-- A chain part (a captain, or a filled pool's line) below this reads 0%, so it shows nothing.
local CAPTAIN_SHOWN_AT = 0.005
-- A chance at or above this reads "certain" on the label (labels.lua).
local CERTAIN_AT = 0.995
local TWINS_SECTION = "all"
-- The event kinds a fill modifier takes over, by the pool Mutators names.
local FILL_KIND = { monsters = "monster", patrols = "patrol", witches = "witch" }

local lines = {} -- every line object, see build()
-- pool -> section -> { empty, resolved, lines }
local sections = { monsters = {}, witches = {}, captains = {}, twins = {} }
local built = false
local events_seen = 0
local last_ahead = nil
local was_paused = false
local was_source = nil
-- Every chain model this mission runs (chain.lua), by key: "captains" for a captain modifier, and
-- "monsters", "patrols" or "witches" for a modifier that fills that pool. Each keeps three sets of point
-- ids: K, a spawn seen there; R, its line ruled out with nothing; O, owed (see above). dirty: K or R
-- changed since its model last ran. queued: { line, id } whose point went out this tick, settled in
-- sync_chains.
local CHAIN_ORDER = { "captains", "monsters", "patrols", "witches" }
local FILL_POOL = { monster = "monsters", patrol = "patrols", witch = "witches" }
local chains = {}
local function chain_state(model)
	return { model = model, K = {}, R = {}, O = {}, dirty = false, queued = {} }
end
local twins_spots, twins_spawned = 0, nil
-- Event kinds whose spawns resolve no section, because a fill modifier has that pool.
local filled_kinds = {}

-- The joint odds (joint.lua). combos: Odds.combos for this mission. Per pool, the section keys in a fixed
-- order, each key's index in it and its placeable point count. pad: sections the server counts for the
-- daemonhosts that hold no daemonhost point here. hidden_label: a label a fill modifier deleted the picks
-- of. joint is the last solution; joint_dirty says something seen changed since; open[pool][key][kind] is
-- the number of that kind's lines in the section not ruled out, as of the last solution.
local LABEL = { monster = "M", patrol = "P", witch = "W" }
local combos = {}
local joint_order, joint_index, joint_points = {}, {}, {}
local joint_pad = 0
local hidden_label = {}
local joint, joint_dirty, joint_failed = nil, true, false
local open = {}

local function sorted_keys(counts)
	local keys = {}
	for key in pairs(counts) do
		keys[#keys + 1] = key
	end
	table.sort(keys, function(a, b)
		if type(a) == type(b) and type(a) == "number" then
			return a < b
		end
		return tostring(a) < tostring(b)
	end)
	return keys
end

local function section_of(pool, key)
	local by_key = sections[pool]
	local section = by_key[key]
	if not section then
		section = { empty = 0, resolved = false, lines = {} }
		by_key[key] = section
	end
	return section
end

local function count_by_section(list)
	local counts, distinct = {}, 0
	for i = 1, #list do
		local key = list[i].section
		if counts[key] == nil then
			counts[key] = 0
			distinct = distinct + 1
		end
		counts[key] = counts[key] + 1
	end
	return counts, distinct
end

local function add_line(cand, kind, pool, position, weight, empty)
	local section = section_of(pool, cand.section)
	section.empty = empty
	local line = {
		id = cand.id .. ":" .. kind,
		kind = kind,
		pool = pool,
		section = cand.section,
		line = position,
		weight = weight,
		state = "ahead",
		crossed_t = nil,
		captain_id = nil, -- the captain point on this line, when it has a captain part
	}
	lines[#lines + 1] = line
	section.lines[#section.lines + 1] = line
	return line
end

local function holds(line)
	return line.kind ~= "twins"
end

-- Returns false when there is nothing to draw: no candidates, or a tier the odds cannot read.
function Board.build(tier)
	Board.reset()
	local Candidates = modules.Candidates
	-- A spawn point the server could not place on the nav mesh is never registered (add_spawn_point returns
	-- false), so it can never fire. Giving it a share would dilute the real points and draw a dead line.
	local function placeable(list)
		local out = {}
		for i = 1, #list do
			if list[i].on_mesh ~= false then
				out[#out + 1] = list[i]
			end
		end
		return out
	end
	local all_monsters, all_witches = Candidates.list("monsters"), Candidates.list("witches")
	local monsters = placeable(all_monsters)
	local witches = placeable(all_witches)
	local monster_counts, monster_sections = count_by_section(monsters)
	local priors = modules.Odds.priors(tier, monster_sections)
	if priors.monster == nil then
		return false
	end
	-- nil unless exactly one captain modifier is on; Board.reset has already cleared the last model.
	local gap = modules.Mutators.captains()
	local fills = type(tier.fills) == "table" and tier.fills or {}
	for pool, kind in pairs(FILL_KIND) do
		if fills[pool] then
			filled_kinds[kind] = true
		end
	end
	local monster_share = fills.monsters and 0 or priors.monster
	local patrol_share = fills.patrols and 0 or priors.patrol
	local monster_empty = 1 - monster_share - patrol_share
	for i = 1, #monsters do
		local cand = monsters[i]
		local n = monster_counts[cand.section]
		local line = add_line(cand, "monster", "monsters", cand.line_m, monster_share / n, monster_empty)
		if gap then
			line.captain_id = cand.id
		end
		if fills.monsters then
			line.fill, line.fill_id = "monsters", cand.id
		end
		local patrol_line = add_line(cand, "patrol", "monsters", cand.line_p, patrol_share / n, monster_empty)
		if fills.patrols then
			patrol_line.fill, patrol_line.fill_id = "patrols", cand.id
		end
	end
	local witch_share = fills.witches and 0 or priors.witch
	local witch_counts, witch_sections = count_by_section(witches)
	for i = 1, #witches do
		local cand = witches[i]
		local line = add_line(cand, "witch", "witches", cand.line_m, witch_share / witch_counts[cand.section], 1 - witch_share)
		if fills.witches then
			line.fill, line.fill_id = "witches", cand.id
		end
	end
	-- The joint odds read every section of both pools together. The server draws the daemonhosts' sections
	-- from the same count as the monsters', so sections with no daemonhost point here still take a share.
	combos = modules.Odds.combos(tier, monster_sections)
	joint_points = { monsters = monster_counts, witches = witch_counts }
	joint_order = { monsters = sorted_keys(monster_counts), witches = sorted_keys(witch_counts) }
	joint_index = { monsters = {}, witches = {} }
	for pool, order in pairs(joint_order) do
		for i = 1, #order do
			joint_index[pool][order[i]] = i
		end
	end
	joint_pad = math.max(0, monster_sections - witch_sections)
	hidden_label = { M = fills.monsters and true or nil, P = fills.patrols and true or nil, W = fills.witches and true or nil }
	joint_dirty = true
	local spots = modules.Twins.spots()
	for i = 1, #spots do
		local spot = spots[i]
		add_line({ id = spot.id, section = TWINS_SECTION }, "twins", "twins", spot.line, spot.prior, 0)
	end
	twins_spots = #spots
	if gap then
		-- The server re-registers the monster points as captain points, and a captain spawner adds its own.
		local points = {}
		for i = 1, #monsters do
			local cand = monsters[i]
			points[#points + 1] = { id = cand.id, section = cand.section, line = cand.line_m }
		end
		local captains = placeable(Candidates.list("captains"))
		for i = 1, #captains do
			local cand = captains[i]
			points[#points + 1] = { id = cand.id, section = cand.section, line = cand.line_m }
			local line = add_line(cand, "captain", "captains", cand.line_m, 0, 0)
			line.captain_id = cand.id
		end
		chains.captains = chain_state(modules.Captains)
		modules.Captains.build(points, gap.lo, gap.hi)
	end
	-- A fill picks by the point's spawn line, D - 40, for every pool: a boss patrol too, which triggers 20 m
	-- before it (its own line, D - 60, is where it is drawn).
	for _, pool in ipairs({ "monsters", "patrols", "witches" }) do
		local fill = fills[pool]
		if fill then
			local list = pool == "witches" and witches or monsters
			local points = {}
			for i = 1, #list do
				local cand = list[i]
				points[#points + 1] = { id = cand.id, section = cand.section, line = cand.line_m }
			end
			local model = modules.Chain.new({
				built = "fill_chain",
				odds = "fill_odds",
				broken = "fill_model_broken",
				extra = { "pool", pool },
			})
			chains[pool] = chain_state(model)
			model.build(points, fill.lo, fill.hi)
		end
	end
	-- A section whose every point is off the mesh drops out of the odds (the server can never fire there),
	-- which changes every other section's share, so it is named.
	local _, all_monster_sections = count_by_section(all_monsters)
	local _, all_witch_sections = count_by_section(all_witches)
	local filled = {}
	for kind in pairs(filled_kinds) do
		filled[#filled + 1] = kind
	end
	table.sort(filled)
	modules.Log.line("board", {
		{ "lines", #lines },
		{ "sections_m", monster_sections },
		{ "sections_w", witch_sections },
		{ "off_mesh", (#all_monsters - #monsters) + (#all_witches - #witches) },
		{ "lost_sections", (all_monster_sections - monster_sections) + (all_witch_sections - witch_sections) },
		{ "filled", #filled > 0 and table.concat(filled, ",") or nil },
	})
	built = #lines > 0
	return built
end

-- The lines a pause holds: every pending line but the Twins.
local function count_pending()
	local n = 0
	for i = 1, #lines do
		if lines[i].state == "pending" and holds(lines[i]) then
			n = n + 1
		end
	end
	return n
end

local function by_line(a, b)
	if a.line.line ~= b.line.line then
		return a.line.line < b.line.line
	end
	return tostring(a.id) < tostring(b.id)
end

-- Settles one chain's queued rule-outs, then reruns its calculation when K or R changed since it last ran.
-- In route order, each queued point goes in R when a path still fits, else in O. There is no path to
-- protect when K and R already fit none before the rule-outs (a sighting the model cannot explain), or
-- when the model is broken: the queued points then go in R, and the update reports the break.
local function sync_chain(key, chain)
	if not chain.dirty and #chain.queued == 0 then
		return
	end
	local model = chain.model
	local active = model.active()
	local K, R, O = chain.K, chain.R, chain.O
	if #chain.queued > 0 then
		local protect = active and model.fits(K, R)
		table.sort(chain.queued, by_line)
		for i = 1, #chain.queued do
			local entry = chain.queued[i]
			local id = entry.id
			if not K[id] and not R[id] and not O[id] then
				R[id] = true
				if protect and not model.fits(K, R) then
					R[id] = nil
					O[id] = true
					if key == "captains" then
						modules.Log.line("captain_owed", { { "cand", id }, { "line", entry.line.line } })
					else
						modules.Log.line("fill_owed", { { "pool", key }, { "cand", id }, { "line", entry.line.line } })
					end
				else
					chain.dirty = true
				end
			end
		end
		chain.queued = {}
	end
	if chain.dirty then
		chain.dirty = false
		if active then
			model.update(K, R)
		end
	end
end

local function sync_chains()
	for i = 1, #CHAIN_ORDER do
		local chain = chains[CHAIN_ORDER[i]]
		if chain then
			sync_chain(CHAIN_ORDER[i], chain)
		end
	end
end

-- A line that went out queues its point in a chain, unless the point is already settled there.
local function queue_out(line, key, id)
	local chain = key and chains[key]
	if chain and id ~= nil and not chain.K[id] and not chain.R[id] and not chain.O[id] then
		chain.queued[#chain.queued + 1] = { line = line, id = id }
	end
end

-- True when a line's captain point or filled-pool point is owed a spawn.
local function owed_on(line)
	local captains = chains.captains
	if line.captain_id ~= nil and captains and captains.O[line.captain_id] then
		return true
	end
	local fill = line.fill and chains[line.fill]
	return line.fill_id ~= nil and fill ~= nil and fill.O[line.fill_id] == true
end

-- paused: monster spawning is off right now; source says how that is known ("gate" or "crowded").
function Board.update(ahead, t, paused, source)
	if not built or type(ahead) ~= "number" then
		return
	end
	last_ahead = ahead
	paused = paused and true or false
	for i = 1, #lines do
		local line = lines[i]
		if line.state == "ahead" and line.line <= ahead then
			line.state = "pending"
			line.crossed_t = t
		end
		-- The clock restarts on the first tick spawning is back on, not the last tick it was off.
		if line.state == "pending" and holds(line) then
			if paused then
				line.held = true
			elseif line.held then
				line.held = nil
				line.crossed_t = t
			end
		end
	end
	source = paused and source or nil
	if paused ~= was_paused or source ~= was_source then
		was_paused = paused
		was_source = source
		modules.Log.line("board_hold", {
			{ "paused", paused },
			{ "source", source },
			{ "pending", count_pending() },
		})
	end
	for i = 1, #lines do
		local line = lines[i]
		-- Never back to "ahead": a dead lead player drops `ahead`, and the line was still crossed.
		if line.state == "pending" and not line.held and ahead - line.line >= RULE_OUT_METRES
			and t - line.crossed_t >= RULE_OUT_SECONDS then
			line.state = "out"
			joint_dirty = true
			modules.Log.line("rule_out", {
				{ "id", line.id },
				{ "line", line.line },
				{ "ahead", ahead },
				{ "after", t - line.crossed_t },
			})
			-- R or O is settled in sync_chains, which sees every line that went out this tick.
			queue_out(line, "captains", line.captain_id)
			queue_out(line, line.fill, line.fill_id)
		end
	end
	sync_chains()
end

-- Marks every line the team has passed and this client did not watch as unknown: lines already behind
-- ahead and still "ahead", every pending line (its spawn may have come unseen), and every owed line (its
-- captain or filled-pool spawn may have come unseen; a chain treats an owed point as unknown already, so
-- no model changes). reason goes in the log: "join" for a client that arrived mid-mission, "mod_off" for
-- the mod switched off. Returns the number of lines marked.
function Board.mark_unobserved(ahead, reason)
	if not built or type(ahead) ~= "number" then
		return 0
	end
	local n = 0
	for i = 1, #lines do
		local line = lines[i]
		local owed = line.state == "out" and owed_on(line)
		if line.state == "pending" or owed or (line.state == "ahead" and line.line <= ahead) then
			line.state = "unknown"
			line.held = nil
			line.crossed_t = nil
			n = n + 1
		end
	end
	for _, chain in pairs(chains) do
		chain.O = {}
	end
	modules.Log.line("late_start", { { "reason", reason }, { "ahead", ahead }, { "lines", n } })
	return n
end

-- The first matched Twins spawn is the spawn, and resolves the pool when there is one.
local function resolve_twins(spot_id)
	if twins_spawned ~= nil then
		return
	end
	twins_spawned = spot_id
	local section = sections.twins[TWINS_SECTION]
	if section and not section.resolved then
		section.resolved = true
		modules.Log.line("resolve", {
			{ "pool", "twins" },
			{ "section", TWINS_SECTION },
			{ "by", "twins" },
			{ "spot", spot_id },
		})
	end
end

-- A spawn at a point puts it in its chain's K, and takes it out of R and O: the server can spawn late
-- after a pause the client did not see, and the chain says whether that is still possible.
local function chain_seen(chain, id)
	if not chain.K[id] then
		chain.K[id] = true
		chain.dirty = true
	end
	if chain.R[id] then
		chain.R[id] = nil
		chain.dirty = true
	end
	chain.O[id] = nil
end

-- Whether the chain could explain a spawn at this point on top of what it has seen.
local function fits_with(chain, id)
	local K, R = chain.K, chain.R
	local had_k, had_r = K[id], R[id]
	K[id], R[id] = true, nil
	local ok = chain.model.fits(K, R)
	K[id], R[id] = had_k, had_r
	return ok
end

-- The point a filled pool's spawn came from, or nil when it came from none. A patrol is matched by its
-- centroid's distance along the route, so every point within PATROL_MAX_DD comes with it (near_ids,
-- nearest first), and the first one the chain can explain is taken.
local function fill_point(chain, event)
	if event.from_point ~= true then
		return nil
	end
	local ids = event.near_ids
	if type(ids) == "table" and #ids > 1 and chain.model.active() then
		for i = 1, #ids do
			if fits_with(chain, ids[i]) then
				return ids[i]
			end
		end
	end
	return event.cand_id
end

-- Reads only the events added since the last call. A spawn that did not come from a spawn point
-- (from_point false) or is not in the pacing pool (listed false) is something else and resolves nothing.
-- A captain resolves no section: it feeds the captains' K. A Twins spawn resolves only the Twins pool, and
-- only when it was matched to a spot. A spawn of a kind a fill modifier lays feeds that chain's K and
-- resolves nothing: the chain can put another in the same section.
function Board.consume_events(events)
	if type(events) ~= "table" then
		return
	end
	for i = events_seen + 1, #events do
		local event = events[i]
		if event.kind == "twins" then
			if event.matched == true then
				resolve_twins(event.spot_id)
			end
		elseif event.kind == "captain" then
			if event.from_point == true and event.cand_id ~= nil and chains.captains then
				chain_seen(chains.captains, event.cand_id)
			end
		elseif filled_kinds[event.kind] then
			local chain = chains[FILL_POOL[event.kind]]
			local id = chain and fill_point(chain, event)
			if id ~= nil then
				chain_seen(chain, id)
			end
		elseif event.from_point ~= false and event.listed ~= false and event.section ~= nil then
			local pool = event.kind == "witch" and "witches" or "monsters"
			local section = sections[pool][event.section]
			if section and not section.resolved then
				section.resolved = true
				section.resolved_by = event.kind
				joint_dirty = true
				modules.Log.line("resolve", { { "pool", pool }, { "section", event.section }, { "by", event.kind } })
			end
		end
	end
	events_seen = #events
end

-- One pool's sections as joint.lua reads them: per section, the factor of each label (see joint.lua), and
-- open[pool][key][kind] set as a side effect.
local function pool_factors(pool)
	local list = {}
	local order = joint_order[pool] or {}
	open[pool] = {}
	for i = 1, #order do
		local key = order[i]
		local section = sections[pool][key]
		local n = joint_points[pool][key] or 0
		local out = { monster = 0, patrol = 0, witch = 0 }
		for j = 1, section and #section.lines or 0 do
			local line = section.lines[j]
			if line.state == "out" then
				out[line.kind] = (out[line.kind] or 0) + 1
			end
		end
		open[pool][key] = { monster = n - out.monster, patrol = n - out.patrol, witch = n - out.witch }
		local f
		if section and section.resolved then
			f = { M = 0, P = 0, W = 0, E = 0 }
			f[LABEL[section.resolved_by] or "M"] = 1
		elseif n > 0 then
			f = { M = (n - out.monster) / n, P = (n - out.patrol) / n, W = (n - out.witch) / n, E = 1 }
		else
			f = { M = 0, P = 0, W = 0, E = 1 }
		end
		for label in pairs(hidden_label) do
			f[label] = f.E
		end
		list[i] = { f = f }
	end
	return list
end

-- Solves the joint odds again when something seen has changed. A solution that fits nothing (a spawn the
-- rules cannot explain) leaves joint nil, and chance_of falls back to reading each section on its own.
local function refresh_joint()
	if not joint_dirty then
		return
	end
	joint_dirty = false
	local monster_list = pool_factors("monsters")
	local witch_list = pool_factors("witches")
	for _ = 1, joint_pad do
		witch_list[#witch_list + 1] = { f = { W = 1, E = 1 } }
	end
	local Joint = modules.Joint
	local solved = Joint and #combos > 0 and Joint.solve(combos, monster_list, witch_list) or nil
	joint = solved
	if not solved and not joint_failed and #combos > 0 then
		joint_failed = true
		modules.Log.line("joint_fallback", { { "reason", "no_count_fits" } })
	end
end

-- The joint chance of a monster, patrol or daemonhost line: its section's chance of that label, shared
-- among the section's lines of that kind not yet ruled out. nil when the joint odds do not apply.
local function joint_chance_of(line)
	local label = LABEL[line.kind]
	if not label or (line.pool ~= "monsters" and line.pool ~= "witches") then
		return nil
	end
	refresh_joint()
	local index = joint and joint_index[line.pool] and joint_index[line.pool][line.section]
	if not index then
		return nil
	end
	local post = line.pool == "monsters" and joint.monster[index] or joint.witch[index]
	local left = open[line.pool] and open[line.pool][line.section] and open[line.pool][line.section][line.kind]
	if not (post and left) then
		return nil
	end
	if left <= 0 then
		return 0
	end
	return (post[label] or 0) / left
end

local function chance_of(line)
	local joint_chance = joint_chance_of(line)
	if joint_chance then
		return joint_chance
	end
	local section = sections[line.pool][line.section]
	local total = section.empty
	for i = 1, #section.lines do
		local other = section.lines[i]
		if other.state ~= "out" then
			total = total + other.weight
		end
	end
	if total <= 0 then
		return 0
	end
	return line.weight / total
end

-- The live chance of one chain part of a line, or nil when it has none left: not live, no such chain or
-- its model inactive, no point on the line, the point already in K or R, the line unknown, or the line out
-- and the point not owed.
local function part_chance(key, id, line, live)
	local chain = key and chains[key]
	if not (live and chain and chain.model.active()) or id == nil or chain.K[id] or chain.R[id]
		or line.state == "unknown" or (line.state == "out" and not chain.O[id]) then
		return nil
	end
	return chain.model.chance(id)
end

-- Rows for every line worth drawing: pending or within draw_distance ahead, and with a live part. The
-- monster part is live in an unresolved section, not ruled out or unknown, with a chance above zero. The
-- captain part is live while captains_on, the model is active and the point is in neither K nor R, at
-- CAPTAIN_SHOWN_AT or more. An owed point's line is out but still waits for its captain, so its row is
-- pending and owed.
--
-- shown_kind(kind), when given, says whether a kind's layer is drawn. The next line of a section and the
-- emphasised line of a pool are picked among drawn kinds only: a patrol line sits 20m before its monster
-- line, so with patrols off a hidden patrol row would otherwise take the label from the monster line.
--
-- held: a pending line the game may be holding a boss on while spawning is off. When the only sign of the
-- pause is an event running (which may not pause anything), only a certain line is marked.
function Board.display(ahead, draw_distance, captains_on, shown_kind)
	local rows = {}
	if not built then
		return rows
	end
	-- Normally a no-op: update has already run this tick. A tick without progress skips update.
	sync_chains()
	ahead = type(ahead) == "number" and ahead or last_ahead or 0
	local nearest_by_section, nearest_by_pool = {}, {}
	for i = 1, #lines do
		local line = lines[i]
		local section = sections[line.pool][line.section]
		local reach = line.shown and draw_distance + DRAW_MARGIN or draw_distance
		-- A filled pool's line is live while its chain gives it a chance; any other while its section is
		-- open and the line is neither ruled out nor unknown.
		local fill_chance = line.fill and part_chance(line.fill, line.fill_id, line, true) or nil
		local monster_alive
		if line.fill then
			monster_alive = fill_chance ~= nil and fill_chance >= CAPTAIN_SHOWN_AT
		else
			monster_alive = not section.resolved and line.state ~= "out" and line.state ~= "unknown"
				and line.weight > 0
		end
		local captain_chance = part_chance("captains", line.captain_id, line, captains_on)
		local captain_alive = captain_chance ~= nil and captain_chance >= CAPTAIN_SHOWN_AT
		local state = line.state
		local owed = state == "out" and owed_on(line) or false
		if owed then
			state = "pending"
		end
		local visible = (monster_alive or captain_alive) and (state == "pending" or line.line - ahead <= reach)
		line.shown = visible
		if visible then
			local row = {
				id = line.id,
				kind = line.kind,
				pool = line.pool,
				section = line.section,
				line = line.line,
				chance = monster_alive and (fill_chance or chance_of(line)) or 0,
				captain_chance = captain_chance,
				state = state,
				next = false,
				emphasis = false,
			}
			if line.kind == "monster" then
				row.monster_alive = monster_alive
			end
			if owed then
				row.owed = true
			elseif line.held then
				local certain = row.chance >= CERTAIN_AT or (captain_alive and captain_chance >= CERTAIN_AT)
				row.held = was_source ~= "event" or certain
			end
			rows[#rows + 1] = row
			if row.state == "ahead" and (shown_kind == nil or shown_kind(row.kind)) then
				local key = row.pool .. "|" .. tostring(row.section)
				local best = nearest_by_section[key]
				if not best or row.line < best.line then
					nearest_by_section[key] = row
				end
				local pool_best = nearest_by_pool[row.pool]
				if not pool_best or row.line < pool_best.line then
					nearest_by_pool[row.pool] = row
				end
			end
		end
	end
	for _, row in pairs(nearest_by_section) do
		row.next = true
	end
	-- The current section is the one holding the nearest line ahead; its next line is that same row.
	for _, row in pairs(nearest_by_pool) do
		row.emphasis = true
	end
	return rows
end

-- A chain's points seen (sorted ids), and how many are ruled out and owed.
local function chain_counts(chain)
	local seen, out, owed = {}, 0, 0
	if chain then
		for id in pairs(chain.K) do
			seen[#seen + 1] = id
		end
		for _ in pairs(chain.R) do
			out = out + 1
		end
		for _ in pairs(chain.O) do
			owed = owed + 1
		end
	end
	table.sort(seen, function(a, b)
		return tostring(a) < tostring(b)
	end)
	return seen, out, owed
end

-- For the summary: the number of Twins spots, the spot the Twins spawned at (or nil), the captain points
-- seen (sorted ids), the number ruled out and the number owed, and the same for each filled pool's chain
-- in fills ({ pool, seen, out, owed, status }, in pool order).
function Board.extras()
	local seen, out, owed = chain_counts(chains.captains)
	local fills = {}
	for i = 2, #CHAIN_ORDER do
		local pool = CHAIN_ORDER[i]
		local chain = chains[pool]
		if chain then
			local fill_seen, fill_out, fill_owed = chain_counts(chain)
			fills[#fills + 1] = {
				pool = pool,
				seen = fill_seen,
				out = fill_out,
				owed = fill_owed,
				active = chain.model.active(),
				status = chain.model.status(),
			}
		end
	end
	return {
		twins_spots = twins_spots,
		twins_spawned = twins_spawned,
		captains_seen = seen,
		captains_out = out,
		captains_owed = owed,
		fills = fills,
	}
end

-- The filled pools whose chain is not giving chances (its range was unreadable, or the model broke), in
-- pool order. Their lines are not drawn.
function Board.fills_off()
	local off = {}
	for i = 2, #CHAIN_ORDER do
		local chain = chains[CHAIN_ORDER[i]]
		if chain and not chain.model.active() then
			off[#off + 1] = CHAIN_ORDER[i]
		end
	end
	return off
end

-- Also clears the captain model, so neither it nor any chain's K, R and O outlive the mission.
function Board.reset()
	lines = {}
	sections = { monsters = {}, witches = {}, captains = {}, twins = {} }
	built = false
	events_seen = 0
	last_ahead = nil
	was_paused = false
	was_source = nil
	chains = {}
	twins_spots, twins_spawned = 0, nil
	filled_kinds = {}
	combos = {}
	joint_order, joint_index, joint_points = {}, {}, {}
	joint_pad = 0
	hidden_label = {}
	joint, joint_dirty, joint_failed = nil, true, false
	open = {}
	local Captains = modules.Captains
	if Captains then
		Captains.reset()
	end
end

modules.Board = Board
return Board
