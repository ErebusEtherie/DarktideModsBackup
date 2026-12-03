local mod = get_mod("BossThresholds")
local modules = mod:persistent_table("BossThresholds_modules")

-- Each section's chance of holding a monster, a patrol, a daemonhost or nothing, given everything the
-- client has seen in EVERY section (0.4.0; up to 0.3.3 each section was read on its own).
--
-- MonsterPacing._generate_spawns draws the counts once (Odds.combos) and then spreads them over the
-- sections without replacement: the monsters take m sections uniformly, the patrols q of the sections the
-- monsters left, uniformly. So given (m, q) every way of labelling the S sections with m M's and q P's is
-- equally likely, and what one section shows changes the others: at Damnation with three sections the
-- roll is one monster and two patrols or the reverse, so a section that turns out to hold a monster makes
-- each of the other two twice as likely to hold a patrol. Daemonhosts draw their sections from a list of
-- their own (TEMP_SECTIONS_WITCHES), so they are tied to the monster pool only through the counts.
--
-- What a section shows is a factor per label, f(label) = P(what was seen | the section has that label):
--   resolved by a monster spawn      M 1, everything else 0 (a patrol resolves to P alike)
--   k of its n points' monster lines passed with nothing   M (n - k) / n
--   the same for its patrol lines    P (n - k) / n
--   nothing here                     E 1
-- A label the client cannot see (a fill modifier deleted those picks) takes E's factor, so it still
-- takes up its sections but tells nothing. A line not yet ruled out (ahead, pending, held, or passed
-- unseen before a late join) is still possible and changes no factor.
--
-- For each count the weight of the observations is a sum over labellings, computed section by section
-- (a small dynamic program over how many M's and P's so far), divided by the number of labellings. The
-- posterior of a count is its prior times that weight; a section's chance of a label sums, over the
-- counts, the share of that count's labellings that give it the label. Exact, pure Lua, a few thousand
-- multiplications for a map; run only when something seen changes.
local Joint = {}

local function binomial(n, k)
	if k < 0 or k > n then
		return 0
	end
	local r = 1
	for i = 1, k do
		r = r * (n - k + i) / i
	end
	return r
end

-- Number of ways to label `total` sections with a A's and b B's.
local function labellings(total, a, b)
	if a < 0 or b < 0 or a + b > total then
		return 0
	end
	return binomial(total, a) * binomial(total - a, b)
end

-- Sum over labellings of the sections (all but `skip`) of the product of their factors, split by how many
-- took label "a" and how many label "b". Returned as dp[i * (max_b + 1) + j + 1] for i a's and j b's.
-- With no "b" label, max_b is 0.
local function weights(sections, skip, a_label, b_label, max_a, max_b)
	local width = max_b + 1
	local dp = {}
	for k = 1, (max_a + 1) * width do
		dp[k] = 0
	end
	dp[1] = 1
	local next_dp = {}
	for s = 1, #sections do
		if s ~= skip then
			local f = sections[s].f
			local fa, fe = f[a_label] or 0, f.E or 0
			local fb = b_label and f[b_label] or 0
			for k = 1, #dp do
				next_dp[k] = 0
			end
			for i = 0, max_a do
				for j = 0, max_b do
					local w = dp[i * width + j + 1]
					if w ~= 0 then
						next_dp[i * width + j + 1] = next_dp[i * width + j + 1] + w * fe
						if i < max_a then
							next_dp[(i + 1) * width + j + 1] = next_dp[(i + 1) * width + j + 1] + w * fa
						end
						if b_label and j < max_b then
							next_dp[i * width + j + 2] = next_dp[i * width + j + 2] + w * fb
						end
					end
				end
			end
			dp, next_dp = next_dp, dp
		end
	end
	return dp
end

local function at(dp, max_b, i, j)
	if i < 0 or j < 0 then
		return 0
	end
	return dp[i * (max_b + 1) + j + 1] or 0
end

-- combos: Odds.combos. monster_sections: { { f = { M, P, E } }, ... }, one per section of the monster
-- pool. witch_sections: the same with { W, E }; pad it with sections of factor 1 for every label so it
-- has as many sections as the server's own count. Returns
--   { monster = { { M, P, E }, ... }, witch = { { W, E }, ... } } in the order given,
-- or nil when no count fits what was seen (a spawn the rules cannot explain); the caller then falls back.
function Joint.solve(combos, monster_sections, witch_sections)
	local S, SW = #monster_sections, #witch_sections
	local max_m, max_q, max_w = 0, 0, 0
	for i = 1, #combos do
		local c = combos[i]
		max_m = math.max(max_m, c.m)
		max_q = math.max(max_q, c.q)
		max_w = math.max(max_w, c.w)
	end
	max_m, max_q, max_w = math.min(max_m, S), math.min(max_q, S), math.min(max_w, SW)

	local all_m = weights(monster_sections, nil, "M", "P", max_m, max_q)
	local all_w = weights(witch_sections, nil, "W", nil, max_w, 0)

	-- Per count: its prior times the chance of what was seen in each pool.
	local post = {}
	local z = 0
	for i = 1, #combos do
		local c = combos[i]
		local nm, nw = labellings(S, c.m, c.q), labellings(SW, c.w, 0)
		local lm = nm > 0 and at(all_m, max_q, c.m, c.q) / nm or 0
		local lw = nw > 0 and at(all_w, 0, c.w, 0) / nw or 0
		local weight = c.p * lm * lw
		post[i] = { c = c, lm = lm, lw = lw, nm = nm, nw = nw, weight = weight }
		z = z + weight
	end
	if not (z > 0) then
		return nil
	end

	local monster = {}
	for s = 1, S do
		local rest = weights(monster_sections, s, "M", "P", max_m, max_q)
		local f = monster_sections[s].f
		local pm, pp, pe = 0, 0, 0
		for i = 1, #post do
			local e = post[i]
			if e.weight > 0 then
				local c = e.c
				local share = e.c.p * e.lw / e.nm / z
				pm = pm + share * (f.M or 0) * at(rest, max_q, c.m - 1, c.q)
				pp = pp + share * (f.P or 0) * at(rest, max_q, c.m, c.q - 1)
				pe = pe + share * (f.E or 0) * at(rest, max_q, c.m, c.q)
			end
		end
		monster[s] = { M = pm, P = pp, E = pe }
	end

	local witch = {}
	for s = 1, SW do
		local rest = weights(witch_sections, s, "W", nil, max_w, 0)
		local f = witch_sections[s].f
		local pw, pe = 0, 0
		for i = 1, #post do
			local e = post[i]
			if e.weight > 0 then
				local c = e.c
				local share = c.p * e.lm / e.nw / z
				pw = pw + share * (f.W or 0) * at(rest, 0, c.w - 1, 0)
				pe = pe + share * (f.E or 0) * at(rest, 0, c.w, 0)
			end
		end
		witch[s] = { W = pw, E = pe }
	end

	return { monster = monster, witch = witch }
end

modules.Joint = Joint
return Joint
