local mod = get_mod("BossThresholds")
local modules = mod:persistent_table("BossThresholds_modules")

-- The prior for each section, from the rules MonsterPacing._generate_spawns follows (game 1.13.1).
--
-- The server picks a section uniformly for every monster and every patrol, without putting two in one
-- section, so every section of a pool has the same marginal chance: the expected count over the number of
-- sections. The expected counts come from enumerating every count choice the same way the code makes
-- them, each choice equally likely (math.random over an inclusive range):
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
-- Verified against both Phase 0 runs: three sections at Heresy, Damnation and Havoc always fill every
-- section, so P(empty) is 0 there.
local Odds = {}

local function valid_range(range)
	return type(range) == "table" and type(range[1]) == "number" and type(range[2]) == "number"
		and range[1] <= range[2]
end

-- Returns { monster, patrol, empty, witch, witch_empty }, each a per-section probability. Every field is
-- nil when the tier is unknown or there are no sections, rather than a guess.
function Odds.priors(tier, sections)
	if not (tier and valid_range(tier.monsters_range) and type(sections) == "number" and sections > 0) then
		return {}
	end
	local monsters = tier.monsters_range
	local witches = valid_range(tier.witches_range) and tier.witches_range or { 0, 0 }
	local patrols = valid_range(tier.patrols_range) and tier.patrols_range or nil
	local shared = tier.share_sections == true

	local sum_monsters, sum_witches, sum_patrols, choices = 0, 0, 0, 0
	for v = monsters[1], monsters[2] do
		for w = witches[1], witches[2] do
			choices = choices + 1
			local counter, monster_sections = sections, sections
			local n_monsters = math.min(v, shared and counter or monster_sections)
			if shared then
				counter = counter - n_monsters
			else
				monster_sections = monster_sections - n_monsters
			end
			-- Separate pools: daemonhosts get their own full set of sections.
			local n_witches = math.min(w, shared and counter or sections)
			if shared then
				counter = counter - n_witches
			end
			local expected_patrols = 0
			if patrols and type(tier.patrols_override) == "number" then
				expected_patrols = math.max(0, math.min(tier.patrols_override, shared and counter or monster_sections))
			elseif patrols then
				local left = sections - n_monsters
				local cap = shared and counter or monster_sections
				local low = math.min(math.max(patrols[1], left), patrols[2])
				local draws = 0
				for p = low, patrols[2] do
					expected_patrols = expected_patrols + math.min(p, cap)
					draws = draws + 1
				end
				expected_patrols = expected_patrols / draws
			end
			sum_monsters = sum_monsters + n_monsters
			sum_witches = sum_witches + n_witches
			sum_patrols = sum_patrols + expected_patrols
		end
	end

	local e_monsters = sum_monsters / choices
	local e_witches = sum_witches / choices
	local e_patrols = sum_patrols / choices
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
