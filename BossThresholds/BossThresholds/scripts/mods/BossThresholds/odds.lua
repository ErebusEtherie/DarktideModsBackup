local mod = get_mod("BossThresholds")
local modules = mod:persistent_table("BossThresholds_modules")

-- The counts the server can roll for a mission, and the prior for each section, from the rules
-- MonsterPacing._generate_spawns follows (game 1.13.1).
--
-- The server draws each count once, then picks a section uniformly for every monster and every patrol
-- without putting two in one section. The counts come from enumerating every choice the same way the code
-- makes them, each choice equally likely (math.random over an inclusive range):
--
--   monsters   v from the tier range (Havoc's add_num_monsters already folded in by tier.lua),
--              clamped to the sections available
--   daemonhosts from their own pool on challenge 4 and up (share_sections false); below that they use
--              the same section counter the monsters just reduced
--   patrols    floor min(max(lo, sections the monsters left), hi), drawn uniformly up to hi, then capped
--              at the monster sections left (the shared counter when shared). A modifier's patrol
--              override (tier.patrols_override) replaces that count outright.
--
-- tier.lua has already applied the monster and daemonhost overrides and the injected-twin floor.
--
-- Odds.combos lists every (monsters, patrols, daemonhosts) count with its probability; joint.lua turns
-- them and what the client has seen into each section's chance. Odds.priors is the same list read with
-- nothing seen: every section of a pool has the same marginal chance, the expected count over the number
-- of sections.
--
-- Verified against both Phase 0 runs: three sections at Heresy, Damnation and Havoc always fill every
-- section, so P(empty) is 0 there.
local Odds = {}

local function valid_range(range)
	return type(range) == "table" and type(range[1]) == "number" and type(range[2]) == "number"
		and range[1] <= range[2]
end

-- { { p, m, q, w }, ... }: the probability of rolling m monsters, q patrols and w daemonhosts, with equal
-- counts merged and the list ordered by (m, q, w). Empty when the tier is unknown or there are no sections.
function Odds.combos(tier, sections)
	if not (tier and valid_range(tier.monsters_range) and type(sections) == "number" and sections > 0) then
		return {}
	end
	local monsters = tier.monsters_range
	local witches = valid_range(tier.witches_range) and tier.witches_range or { 0, 0 }
	local patrols = valid_range(tier.patrols_range) and tier.patrols_range or nil
	local override = type(tier.patrols_override) == "number" and tier.patrols_override or nil
	local shared = tier.share_sections == true

	local by_key, list = {}, {}
	local function add(p, m, q, w)
		local key = m .. ":" .. q .. ":" .. w
		local entry = by_key[key]
		if not entry then
			entry = { p = 0, m = m, q = q, w = w }
			by_key[key] = entry
			list[#list + 1] = entry
		end
		entry.p = entry.p + p
	end

	local choices = (monsters[2] - monsters[1] + 1) * (witches[2] - witches[1] + 1)
	for v = monsters[1], monsters[2] do
		for w = witches[1], witches[2] do
			local p_choice = 1 / choices
			local counter, monster_sections = sections, sections
			local n_monsters = math.max(0, math.min(v, shared and counter or monster_sections))
			if shared then
				counter = counter - n_monsters
			else
				monster_sections = monster_sections - n_monsters
			end
			-- Separate pools: daemonhosts get their own full set of sections.
			local n_witches = math.max(0, math.min(w, shared and counter or sections))
			if shared then
				counter = counter - n_witches
			end
			local cap = shared and counter or monster_sections
			if patrols and override then
				add(p_choice, n_monsters, math.max(0, math.min(override, cap)), n_witches)
			elseif patrols then
				local left = sections - n_monsters
				local low = math.min(math.max(patrols[1], left), patrols[2])
				local draws = patrols[2] - low + 1
				for draw = low, patrols[2] do
					add(p_choice / draws, n_monsters, math.max(0, math.min(draw, cap)), n_witches)
				end
			else
				add(p_choice, n_monsters, 0, n_witches)
			end
		end
	end
	table.sort(list, function(a, b)
		if a.m ~= b.m then
			return a.m < b.m
		end
		if a.q ~= b.q then
			return a.q < b.q
		end
		return a.w < b.w
	end)
	return list
end

-- Returns { monster, patrol, empty, witch, witch_empty }, each a per-section probability. Every field is
-- nil when the tier is unknown or there are no sections, rather than a guess.
function Odds.priors(tier, sections)
	local list = Odds.combos(tier, sections)
	if #list == 0 then
		return {}
	end
	local e_monsters, e_patrols, e_witches = 0, 0, 0
	for i = 1, #list do
		local c = list[i]
		e_monsters = e_monsters + c.p * c.m
		e_patrols = e_patrols + c.p * c.q
		e_witches = e_witches + c.p * c.w
	end
	return {
		monster = e_monsters / sections,
		patrol = e_patrols / sections,
		empty = 1 - (e_monsters + e_patrols) / sections,
		witch = e_witches / sections,
		witch_empty = 1 - e_witches / sections,
	}
end

modules.Odds = Odds
return Odds
