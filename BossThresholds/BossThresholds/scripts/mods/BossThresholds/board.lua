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
-- chain, which can put several in one section. That pool's lines get no weight (its share goes to the
-- section's "nothing here"), so they are not drawn, and its spawns resolve no section. The other pool's
-- picks are untouched by the fill, so its lines keep their odds.
local Board = {}

local RULE_OUT_METRES = 25
local RULE_OUT_SECONDS = 5
-- A drawn line stays drawn until it is this far beyond the draw distance, so a disc at the edge does not
-- blink in and out as the team's progress wobbles by a metre.
local DRAW_MARGIN = 10
-- A captain part below this reads 0%, so it shows nothing.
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
-- Captain point ids: K seen, R ruled out, O owed. dirty: K or R changed since Captains last ran. queued:
-- the lines whose captain point went out this tick, settled in sync_captains.
local K, R, O, dirty = {}, {}, {}, false
local queued = {}
local twins_spots, twins_spawned = 0, nil
-- Event kinds whose spawns resolve no section, because a fill modifier has that pool.
local filled_kinds = {}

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
		add_line(cand, "patrol", "monsters", cand.line_p, patrol_share / n, monster_empty)
	end
	local witch_share = fills.witches and 0 or priors.witch
	local witch_counts, witch_sections = count_by_section(witches)
	for i = 1, #witches do
		local cand = witches[i]
		add_line(cand, "witch", "witches", cand.line_m, witch_share / witch_counts[cand.section], 1 - witch_share)
	end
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
		modules.Captains.build(points, gap.lo, gap.hi)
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
		{ "no_odds", #filled > 0 and table.concat(filled, ",") or nil },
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
	if a.line ~= b.line then
		return a.line < b.line
	end
	return tostring(a.captain_id) < tostring(b.captain_id)
end

-- Settles the queued rule-outs, then reruns the captain calculation when K or R changed since it last ran.
-- In route order, each queued point goes in R when a path still fits, else in O. There is no path to
-- protect when K and R already fit none before the rule-outs (a captain sighting the model cannot explain),
-- or when the model is off (no captain modifier) or broken: the queued points then go in R, and the update
-- reports the break.
local function sync_captains()
	if not dirty and #queued == 0 then
		return
	end
	local Captains = modules.Captains
	local active = Captains.active()
	if #queued > 0 then
		local protect = active and Captains.fits(K, R)
		table.sort(queued, by_line)
		for i = 1, #queued do
			local line = queued[i]
			local id = line.captain_id
			if not K[id] and not R[id] and not O[id] then
				R[id] = true
				if protect and not Captains.fits(K, R) then
					R[id] = nil
					O[id] = true
					modules.Log.line("captain_owed", { { "cand", id }, { "line", line.line } })
				else
					dirty = true
				end
			end
		end
		queued = {}
	end
	if dirty then
		dirty = false
		if active then
			Captains.update(K, R)
		end
	end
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
			modules.Log.line("rule_out", {
				{ "id", line.id },
				{ "line", line.line },
				{ "ahead", ahead },
				{ "after", t - line.crossed_t },
			})
			-- R or O is settled in sync_captains, which sees every line that went out this tick.
			local id = line.captain_id
			if id ~= nil and not K[id] and not R[id] and not O[id] then
				queued[#queued + 1] = line
			end
		end
	end
	sync_captains()
end

-- Marks every line the team has passed and this client did not watch as unknown: lines already behind
-- ahead and still "ahead", every pending line (its spawn may have come unseen), and every owed captain
-- line (its captain may have come unseen; Captains treats an owed point as unknown already, so the model
-- does not change). reason goes in the log: "join" for a client that arrived mid-mission, "mod_off" for
-- the mod switched off. Returns the number of lines marked.
function Board.mark_unobserved(ahead, reason)
	if not built or type(ahead) ~= "number" then
		return 0
	end
	local n = 0
	for i = 1, #lines do
		local line = lines[i]
		local owed = line.state == "out" and line.captain_id ~= nil and O[line.captain_id]
		if line.state == "pending" or owed or (line.state == "ahead" and line.line <= ahead) then
			line.state = "unknown"
			line.held = nil
			line.crossed_t = nil
			n = n + 1
		end
	end
	O = {}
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

-- A captain at a point puts it in K, and takes it out of R and O: the server can spawn late after a pause
-- the client did not see, and Captains says whether that is still possible.
local function captain_seen(id)
	if not K[id] then
		K[id] = true
		dirty = true
	end
	if R[id] then
		R[id] = nil
		dirty = true
	end
	O[id] = nil
end

-- Reads only the events added since the last call. A spawn that did not come from a spawn point
-- (from_point false) or is not in the pacing pool (listed false) is something else and resolves nothing.
-- A captain resolves no section: it feeds K. A Twins spawn resolves only the Twins pool, and only when it
-- was matched to a spot. A spawn of a kind a fill modifier lays resolves nothing either: the chain can put
-- another in the same section.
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
			if event.from_point == true and event.cand_id ~= nil then
				captain_seen(event.cand_id)
			end
		elseif event.from_point ~= false and event.listed ~= false and event.section ~= nil
			and not filled_kinds[event.kind] then
			local pool = event.kind == "witch" and "witches" or "monsters"
			local section = sections[pool][event.section]
			if section and not section.resolved then
				section.resolved = true
				modules.Log.line("resolve", { { "pool", pool }, { "section", event.section }, { "by", event.kind } })
			end
		end
	end
	events_seen = #events
end

local function chance_of(line)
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

-- The live captain chance of a line, or nil when it has no captain part left: captains off or inactive,
-- no captain point on the line, the point already in K or R, the line unknown, or the line out and the
-- point not owed.
local function captain_chance_of(line, captains_live)
	local id = line.captain_id
	if not captains_live or id == nil or K[id] or R[id] or line.state == "unknown"
		or (line.state == "out" and not O[id]) then
		return nil
	end
	return modules.Captains.chance(id)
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
	sync_captains()
	ahead = type(ahead) == "number" and ahead or last_ahead or 0
	local captains_live = captains_on and modules.Captains.active() or false
	local nearest_by_section, nearest_by_pool = {}, {}
	for i = 1, #lines do
		local line = lines[i]
		local section = sections[line.pool][line.section]
		local reach = line.shown and draw_distance + DRAW_MARGIN or draw_distance
		local monster_alive = not section.resolved and line.state ~= "out" and line.state ~= "unknown"
			and line.weight > 0
		local captain_chance = captain_chance_of(line, captains_live)
		local captain_alive = captain_chance ~= nil and captain_chance >= CAPTAIN_SHOWN_AT
		local state = line.state
		local owed = state == "out" and line.captain_id ~= nil and O[line.captain_id] or false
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
				chance = monster_alive and chance_of(line) or 0,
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

-- For the summary: the number of Twins spots, the spot the Twins spawned at (or nil), the captain points
-- seen (sorted ids), the number ruled out and the number owed.
function Board.extras()
	local seen, out, owed = {}, 0, 0
	for id in pairs(K) do
		seen[#seen + 1] = id
	end
	table.sort(seen, function(a, b)
		return tostring(a) < tostring(b)
	end)
	for _ in pairs(R) do
		out = out + 1
	end
	for _ in pairs(O) do
		owed = owed + 1
	end
	return {
		twins_spots = twins_spots,
		twins_spawned = twins_spawned,
		captains_seen = seen,
		captains_out = out,
		captains_owed = owed,
	}
end

-- Also clears the captain model, so neither it nor K, R and O outlive the mission.
function Board.reset()
	lines = {}
	sections = { monsters = {}, witches = {}, captains = {}, twins = {} }
	built = false
	events_seen = 0
	last_ahead = nil
	was_paused = false
	was_source = nil
	K, R, O, dirty = {}, {}, {}, false
	queued = {}
	twins_spots, twins_spawned = 0, nil
	filled_kinds = {}
	local Captains = modules.Captains
	if Captains then
		Captains.reset()
	end
end

modules.Board = Board
return Board
