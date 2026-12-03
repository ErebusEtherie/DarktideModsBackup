local mod = get_mod("BossThresholds")
local modules = mod:persistent_table("BossThresholds_modules")

-- The exact chance that one of the server's fills by travel distance picked each spawn point, given what
-- the client has seen. MonsterPacing.fill_spawns_by_travel_distance (monster_pacing.lua 323-395, game
-- 1.13.0) and fill_boss_patrols_by_travel_distance (397-466) run the same loop:
--
--   g = math.random_range(lo, hi), once per mission (uniform; the reroll inside the loop is dead code,
--   because g is already a number by then). c = g. For each section in index order, pick uniformly among
--   that section's points with line >= c, set c = picked line + g, and repeat until none qualify; then
--   move to the next section with c unchanged. A section is never revisited.
--
-- "line" is the point's spawn_travel_distance, D - 40, for every pool. A boss patrol is picked by that
-- line too and triggers 20 m earlier (its travel_distance is D - 60), which only the board's drawing
-- needs to know.
--
-- With the points sorted by section, then line, every pick has a higher index than the one before, so a
-- fill is a path 0 -> j1 -> j2 -> ... through the indexes. From state a (0 is the start), the next pick is
-- uniform over E(a): the qualifying points of the first section at or after a's section that has any.
-- The chain ends at a only when E(a) is empty.
--
-- The observations condition the paths: K (spawns seen) must all be on the path, R (points ruled out)
-- must not be. A move into R is weight 0, a move that jumps over a K point is weight 0, and ending before
-- the last K point is weight 0. For each gap value, a forward pass (reach j) and a backward pass (finish
-- from j) give alpha[j] * beta[j], the weight of the paths through j; beta[0] is the weight of every path
-- that fits. Summing over a grid of gap values and dividing gives P(j).
--
-- The gap grid is the midpoint of each 1 m step from lo to hi (2 m above 150 points), the last capped at
-- hi; lo == hi is the single value lo. K and R can pin g to an interval narrower than one step that holds
-- no midpoint, so when no path fits on that grid the run is repeated once on a 0.25 m grid. The model is
-- broken, and stops for the mission rather than show wrong numbers, when that also finds no path, or when
-- a spawn is seen at a point build was not given (the built set is then not the server's).
--
-- The moves for every gap value are computed once per grid (the fine grid only when first needed); update
-- only reruns the two passes. Pure Lua, no engine calls. Never per frame.
--
-- Chain.new makes one model. The captain modifier's fill is one (captains.lua); a modifier that fills the
-- monsters, the daemonhosts or the boss patrols the same way gets one each (board.lua).
local Chain = {}

local STEP_POINTS = 150
local FINE_STEP = 0.25

local function is_finite(value)
	return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function clock()
	local ok, t = pcall(function()
		return os.clock()
	end)
	return ok and type(t) == "number" and t or nil
end

local function elapsed_ms(started)
	local now = clock()
	if started and now then
		return (now - started) * 1000
	end
	return 0
end

-- A set of ids as a sorted, comma-joined string, or nil when empty (it prints as `-`).
local function id_list(set)
	local list = {}
	for id, on in pairs(set or {}) do
		if on then
			list[#list + 1] = tostring(id)
		end
	end
	if #list == 0 then
		return nil
	end
	table.sort(list)
	return table.concat(list, ",")
end
Chain.id_list = id_list

local function by_route_order(a, b)
	if a.section ~= b.section then
		return a.section < b.section
	end
	if a.line ~= b.line then
		return a.line < b.line
	end
	return tostring(a.id) < tostring(b.id)
end

local function gap_grid(lo, hi, step)
	local out = {}
	if lo == hi then
		out[1] = lo
		return out
	end
	local count = math.ceil((hi - lo) / step)
	for i = 0, count - 1 do
		out[i + 1] = math.min(lo + step * (i + 0.5), hi)
	end
	return out
end

-- logs: how this model's lines are written. { built, odds, broken } are the BT line kinds, and extra (a
-- { key, value } pair or nil) leads every line, so the fill models say which pool they are.
function Chain.new(logs)
	logs = logs or {}
	local log_built = logs.built or "chain"
	local log_odds = logs.odds or "chain_odds"
	local log_broken = logs.broken or "chain_model_broken"
	local lead = logs.extra

	local self = {}

	-- Built per mission.
	local n = 0
	local ids = {} -- index -> id
	local index_of = {} -- id -> index
	local lines, section_of = {}, {} -- index -> line, section ordinal
	local sec_first, sec_last = {}, {} -- section ordinal -> first and last index
	local sections = 0
	local gap_lo, gap_hi = nil, nil
	-- { values, first, last }: first[(gap index - 1) * (n + 1) + a + 1] is the first index of E(a), 0 when
	-- empty, and last the same for its last index.
	local coarse = nil
	local fine = nil

	-- Per run, sized n + 1 (index 0 is the start) and reused.
	local known = {}
	local ruled = {}
	local next_known = {}
	local alpha = {}
	local beta = {}
	local num = {}
	local chances = {}

	local is_active = false
	local info = { points = 0, lo = nil, hi = nil, step = nil, ms = nil, broken = false, fine = false }

	local function log(kind, fields)
		if lead then
			table.insert(fields, 1, lead)
		end
		modules.Log.line(kind, fields)
	end

	local function index_route(sorted)
		for i = 1, n do
			local p = sorted[i]
			ids[i] = p.id
			index_of[p.id] = i
			lines[i] = p.line
			if i == 1 or p.section ~= sorted[i - 1].section then
				sections = sections + 1
				sec_first[sections] = i
			end
			sec_last[sections] = i
			section_of[i] = sections
			known[i], ruled[i] = false, false
		end
		known[0], ruled[0] = false, false
	end

	-- E(a) for every state and every gap value, as index ranges. The points of a section are contiguous and
	-- sorted by line, so the qualifying ones are a suffix of the section.
	local function build_moves(values)
		local first_of, last_of = {}, {}
		local width = n + 1
		for gi = 1, #values do
			local g = values[gi]
			local base = (gi - 1) * width + 1
			for a = 0, n do
				local c, k
				if a == 0 then
					c, k = g, 1
				else
					c, k = lines[a] + g, section_of[a]
				end
				local first, last = 0, 0
				while k <= sections do
					local top = sec_last[k]
					if lines[top] >= c then
						local j = sec_first[k]
						while lines[j] < c do
							j = j + 1
						end
						first, last = j, top
						break
					end
					k = k + 1
				end
				first_of[base + a] = first
				last_of[base + a] = last
			end
		end
		return { values = values, first = first_of, last = last_of }
	end

	-- The forward and backward passes over every gap value of one grid, with known[] and ruled[] set. False
	-- when no path fits the observations on this grid.
	local function run(grid)
		local values, move_first, move_last = grid.values, grid.first, grid.last
		local last_known = 0
		local upcoming = n
		for a = n, 0, -1 do
			-- The smallest K index strictly after a: no move from a may pass it.
			next_known[a] = upcoming
			if a > 0 and known[a] then
				upcoming = a
				if last_known == 0 then
					last_known = a
				end
			end
		end

		for j = 1, n do
			num[j] = 0
		end
		local total = 0
		local width = n + 1
		for gi = 1, #values do
			local base = (gi - 1) * width + 1

			alpha[0] = 1
			for j = 1, n do
				alpha[j] = 0
			end
			for a = 0, n do
				local w = alpha[a]
				local first = move_first[base + a]
				if w > 0 and first > 0 then
					local last = move_last[base + a]
					w = w / (last - first + 1)
					local cap = next_known[a]
					if cap < last then
						last = cap
					end
					for j = first, last do
						if not ruled[j] then
							alpha[j] = alpha[j] + w
						end
					end
				end
			end

			for a = n, 0, -1 do
				local first = move_first[base + a]
				local b = 0
				if first > 0 then
					local last = move_last[base + a]
					local size = last - first + 1
					local cap = next_known[a]
					if cap < last then
						last = cap
					end
					local sum = 0
					for j = first, last do
						if not ruled[j] then
							sum = sum + beta[j]
						end
					end
					b = sum / size
				elseif a >= last_known then
					b = 1
				end
				beta[a] = b
			end

			total = total + beta[0]
			for j = 1, n do
				num[j] = num[j] + alpha[j] * beta[j]
			end
		end

		if not (total > 0) then
			return false
		end
		for j = 1, n do
			chances[j] = num[j] / total
		end
		return true
	end

	-- The normal grid, then the fine grid once if no path fits on it. With lo == hi both grids are the single
	-- value lo, so there is nothing to retry.
	local function solve()
		info.fine = false
		if run(coarse) then
			return true
		end
		if gap_lo == gap_hi then
			return false
		end
		fine = fine or build_moves(gap_grid(gap_lo, gap_hi, FINE_STEP))
		info.fine = true
		return run(fine)
	end

	local function clear()
		n = 0
		ids, index_of = {}, {}
		lines, section_of, sec_first, sec_last = {}, {}, {}, {}
		sections = 0
		gap_lo, gap_hi = nil, nil
		coarse, fine = nil, nil
		known, ruled, next_known = {}, {}, {}
		alpha, beta, num, chances = {}, {}, {}, {}
		is_active = false
		info = { points = 0, lo = nil, hi = nil, step = nil, ms = nil, broken = false, fine = false }
	end

	local function stop(reason, K, R)
		is_active = false
		info.broken = true
		log(log_broken, { { "reason", reason }, { "K", id_list(K) }, { "R", id_list(R) } })
		return false
	end

	-- points: { { id = string, section = number, line = number }, ... }; lo, hi: the gap range.
	-- Runs the calculation with nothing observed. False, and inactive, when the range gives no positive gap.
	function self.build(points, lo, hi)
		local started = clock()
		clear()

		local sorted = {}
		for _, p in ipairs(type(points) == "table" and points or {}) do
			if type(p) == "table" and p.id ~= nil and is_finite(p.section) and is_finite(p.line) then
				sorted[#sorted + 1] = p
			end
		end
		table.sort(sorted, by_route_order)
		n = #sorted
		info.points, info.lo, info.hi = n, lo, hi

		local ok = is_finite(lo) and is_finite(hi) and lo >= 0 and lo <= hi and hi > 0
		if ok then
			local step = n > STEP_POINTS and 2 or 1
			info.step = step
			gap_lo, gap_hi = lo, hi
			index_route(sorted)
			coarse = build_moves(gap_grid(lo, hi, step))
			ok = solve()
			info.ms = elapsed_ms(started)
		end
		is_active = ok

		log(log_built, {
			{ "points", n },
			{ "gap", tostring(lo) .. "-" .. tostring(hi) },
			{ "step", info.step },
			{ "ms", info.ms },
		})
		return ok
	end

	-- K, R: sets id -> true of the spawns seen and the points ruled out, each the full set so far. Reruns
	-- the calculation. False when the model is broken; it then stays off for the mission. An unknown R id
	-- is ignored.
	function self.update(K, R)
		if not is_active then
			return false
		end
		local started = clock()
		K, R = K or {}, R or {}
		for id, on in pairs(K) do
			if on and not index_of[id] then
				return stop("unknown_point", K, R)
			end
		end
		for i = 1, n do
			local id = ids[i]
			known[i] = K[id] and true or false
			ruled[i] = R[id] and true or false
		end

		local ok = solve()
		info.ms = elapsed_ms(started)
		if not ok then
			return stop("no_path", K, R)
		end
		log(log_odds, {
			{ "ms", info.ms },
			{ "K", id_list(K) },
			{ "R", id_list(R) },
			{ "fine", info.fine },
		})
		return true
	end

	-- A dry run of update: true when some path fits K and R, on the normal grid or the fine one. It changes
	-- nothing chance(), active() or status() return and logs nothing. False while inactive, and for a K id
	-- build was not given (the model keeps running).
	function self.fits(K, R)
		if not is_active then
			return false
		end
		K, R = K or {}, R or {}
		for id, on in pairs(K) do
			if on and not index_of[id] then
				return false
			end
		end
		local saved_known, saved_ruled, saved_chances, saved_fine = {}, {}, {}, info.fine
		for i = 1, n do
			saved_known[i], saved_ruled[i], saved_chances[i] = known[i], ruled[i], chances[i]
			local id = ids[i]
			known[i] = K[id] and true or false
			ruled[i] = R[id] and true or false
		end
		local ok = solve()
		for i = 1, n do
			known[i], ruled[i], chances[i] = saved_known[i], saved_ruled[i], saved_chances[i]
		end
		info.fine = saved_fine
		return ok
	end

	-- 1 for a spawn seen, 0 for a point ruled out, else the chance. nil when inactive or the id is unknown.
	function self.chance(id)
		if not is_active then
			return nil
		end
		local i = index_of[id]
		if not i then
			return nil
		end
		if known[i] then
			return 1
		end
		if ruled[i] then
			return 0
		end
		return chances[i]
	end

	function self.active()
		return is_active
	end

	-- { points, lo, hi, step, ms, broken, fine }. fine is true when the last run needed the 0.25 m grid.
	function self.status()
		return info
	end

	function self.reset()
		clear()
	end

	return self
end

modules.Chain = Chain
return Chain
