local mod = get_mod("BossThresholds")
local modules = mod:persistent_table("BossThresholds_modules")

-- The lines that frame a mission's log: what the server will roll, every candidate, and at the end what
-- happened in each section. The summary is the scorecard for the spec's pass condition: on challenge 4
-- and 5 every monster section should hold exactly one monster or one patrol. With the Twins or a captain
-- modifier on, a line of its own for each follows the sections.
local Report = {}

local function range_text(range)
	if not range then
		return nil
	end
	return range[1] .. "-" .. range[2]
end

local function set_text(set)
	if not set then
		return nil
	end
	local names = {}
	for name in pairs(set) do
		names[#names + 1] = name
	end
	table.sort(names)
	return table.concat(names, ",")
end

local function section_count(spawn_type)
	local seen, n = {}, 0
	local list = modules.Candidates.list(spawn_type)
	for i = 1, #list do
		local section = list[i].section
		if section ~= nil and not seen[section] then
			seen[section] = true
			n = n + 1
		end
	end
	return n
end

function Report.header(tier)
	tier = tier or {}
	local Log = modules.Log
	Log.line("mission", {
		{ "name", tier.mission_name },
		{ "challenge", tier.challenge },
		{ "resistance", tier.resistance },
		{ "havoc", tier.havoc },
		{ "circumstance", tier.circumstance },
		{ "template", tier.template_name },
		{ "pacing_type", tier.pacing_type },
		{ "challenge_used", tier.challenge_effective },
	})
	local share = tier.share_sections
	Log.line("tier", {
		{ "monsters", range_text(tier.monsters_range) },
		{ "witches", range_text(tier.witches_range) },
		{ "patrols", range_text(tier.patrols_range) },
		{ "share_sections", share },
		{ "monster_breeds", set_text(tier.monster_breeds) },
		{ "witch_breeds", set_text(tier.witch_breeds) },
		{ "sections_m", section_count("monsters") },
		{ "sections_w", section_count("witches") },
		{ "havoc_add_monsters", tier.havoc_add_monsters },
		{ "patrols_override", tier.patrols_override },
	})
end

function Report.candidates()
	local Candidates = modules.Candidates
	local types = Candidates.types()
	for t = 1, #types do
		local list = Candidates.list(types[t])
		for i = 1, #list do
			local cand = list[i]
			modules.Log.line("cand", {
				{ "id", cand.id },
				{ "type", cand.spawn_type },
				{ "section", cand.section },
				{ "D", cand.D },
				{ "line_m", cand.line_m },
				{ "line_p", cand.line_p },
				{ "on_mesh", cand.on_mesh },
			})
		end
	end
end

-- Which candidate type an event or pick belongs to: monsters, captains and patrols use monster points.
local function type_of(kind)
	if kind == "witch" then
		return "witches"
	end
	return "monsters"
end

local function joined(list)
	if #list == 0 then
		return nil
	end
	return table.concat(list, ",")
end

function Report.summary()
	local Candidates = modules.Candidates
	local events = modules.Observe.events()
	local picks = modules.Truth.picks()
	local types = Candidates.types()
	for t = 1, #types do
		local spawn_type = types[t]
		local sections, order = {}, {}
		local list = Candidates.list(spawn_type)
		for i = 1, #list do
			local cand = list[i]
			local key = cand.section
			local row = sections[key]
			if not row then
				row = { cands = 0, lines_m = 0, lines_p = 0, spawned = {}, picks = {}, other = {} }
				sections[key] = row
				order[#order + 1] = key
			end
			row.cands = row.cands + 1
			local kinds = cand.crossed
			if kinds.monster or kinds.witch then
				row.lines_m = row.lines_m + 1
			end
			if kinds.patrol then
				row.lines_p = row.lines_p + 1
			end
		end
		for i = 1, #events do
			local event = events[i]
			local row = event.section ~= nil and sections[event.section]
			if row and type_of(event.kind) == spawn_type then
				local label = event.kind == "patrol" and "patrol" or (event.kind .. ":" .. tostring(event.breed))
				-- Unlisted spawns (terror events, rituals) and spawns away from every point did not come
				-- from these spawn points, so they are kept out of the one-per-section count and shown
				-- separately.
				if event.listed == false or event.from_point == false then
					row.other[#row.other + 1] = label
				else
					row.spawned[#row.spawned + 1] = label
				end
			end
		end
		for i = 1, #picks do
			local pick = picks[i]
			local row = pick.section ~= nil and sections[pick.section]
			-- A captain is not one of the section's monsters: truth_captain logs it.
			if row and pick.kind ~= "captain" and type_of(pick.kind) == spawn_type then
				local label = pick.kind == "patrol" and "patrol" or (pick.kind .. ":" .. tostring(pick.breed))
				row.picks[#row.picks + 1] = label
			end
		end
		table.sort(order, function(a, b)
			if type(a) == "number" and type(b) == "number" then
				return a < b
			end
			return tostring(a) < tostring(b)
		end)
		for i = 1, #order do
			local row = sections[order[i]]
			modules.Log.line("summary", {
				{ "type", spawn_type },
				{ "section", order[i] },
				{ "cands", row.cands },
				{ "lines_m", row.lines_m },
				{ "lines_p", spawn_type == "monsters" and row.lines_p or nil },
				{ "spawned", joined(row.spawned) },
				{ "picks", joined(row.picks) },
				{ "other", joined(row.other) },
			})
		end
	end
	Report.modifiers()
end

-- The Twins line when the spots were built, and the captains line whenever the mission had captains
-- configured. Spawned is the spot the first matched twin was on; truth is the spot the server's own location
-- matches (solo only) and truth_dist how far apart they are, so a server spot the client dropped shows as a
-- large distance. model is active while the captain model gives chances, broken once it stopped or when it
-- never started.
function Report.modifiers()
	local extras = modules.Board.extras()
	local spots = modules.Twins.spots()
	if #spots > 0 then
		local truth, truth_dist = modules.Truth.twins_spot()
		modules.Log.line("summary", {
			{ "type", "twins" },
			{ "spots", #spots },
			{ "spawned", extras.twins_spawned },
			{ "truth", truth },
			{ "truth_dist", truth_dist },
		})
	end
	local Captains = modules.Captains
	local status = Captains.status()
	local gap = modules.Mutators.captains()
	if status.points > 0 or gap ~= nil then
		local lo = status.lo or (gap and gap.lo)
		local hi = status.hi or (gap and gap.hi)
		modules.Log.line("summary", {
			{ "type", "captains" },
			{ "points", status.points },
			{ "gap", tostring(lo) .. "-" .. tostring(hi) },
			{ "seen", joined(extras.captains_seen) },
			{ "out", extras.captains_out },
			{ "owed", extras.captains_owed },
			{ "model", Captains.active() and "active" or "broken" },
		})
	end
	-- One line per pool a modifier filled along the route: its chain, seen, ruled out and owed.
	local fills = extras.fills or {}
	for i = 1, #fills do
		local fill = fills[i]
		local fill_status = fill.status or {}
		modules.Log.line("summary", {
			{ "type", "fill" },
			{ "pool", fill.pool },
			{ "points", fill_status.points },
			{ "gap", tostring(fill_status.lo) .. "-" .. tostring(fill_status.hi) },
			{ "seen", joined(fill.seen) },
			{ "out", fill.out },
			{ "owed", fill.owed },
			{ "model", fill.active and "active" or "broken" },
		})
	end
end

modules.Report = Report
return Report
