local mod = get_mod("BossThresholds")
local modules = mod:persistent_table("BossThresholds_modules")

-- What the server will roll for this mission, worked out on a client.
--
-- The pacing manager that owns this is server-only (gameplay_init_step_managers builds it inside
-- `if is_server`), so a client cannot ask it. It can reproduce the choice instead, because the inputs
-- are all replicated or static: PacingManager.init picks PacingTemplates[mission.pacing_template] or
-- the default, swaps in the havoc template when the difficulty manager carries havoc data, and
-- MonsterPacing takes the challenge entry with get_table_entry_by_challenge.
--
-- The challenge that picks the entry is the server's, after its modifiers ran. A modifier's
-- init_modify_pacing can set or shift it (mutator_set_max_challenge, mutator_add_challenge, the six_one
-- scale of the Hi-Intensity conditions), and only the server's difficulty manager takes the change. So the
-- entry is read at the mission's initial challenge with the active modifiers' steps applied (Mutators),
-- which gives the server's number on a client and on the server alike. With no step, the dummy challenge
-- a modifier gives clients is used when there is one (the corruptor arm reads it the same way).
--
-- The counts are what the server uses: a modifier's count override replaces the rolled monster, daemonhost
-- or patrol count, an injected twin raises the monster count to at least 1, and Havoc's extra monsters
-- come last (MonsterPacing._generate_spawns, in that order).
--
-- The breed lists classify the spawns: a breed in the monster or daemonhost list counts for that pool.
local Tier = {}

local function call(object, method, ...)
	if object and type(object[method]) == "function" then
		local ok, value = pcall(object[method], object, ...)
		if ok then
			return value
		end
	end
	return nil
end

-- num_spawns entries are either a fixed number or a { min, max } pair.
local function range(value)
	if type(value) == "number" then
		return { value, value }
	end
	if type(value) == "table" and type(value[1]) == "number" then
		return { value[1], value[2] or value[1] }
	end
	return nil
end

local function set_of(list)
	if type(list) ~= "table" then
		return nil
	end
	local set = {}
	for i = 1, #list do
		set[list[i]] = true
	end
	return set
end

-- The server's challenge: the initial one with each active modifier's step applied in order
-- (PacingManager.add_pacing_modifiers: set, then modify, then the scale table). Returns nil when the
-- challenge cannot be read.
local function effective_challenge(difficulty, steps)
	local challenge = call(difficulty, "get_initial_challenge") or call(difficulty, "get_challenge")
	if type(challenge) ~= "number" then
		return nil
	end
	if #steps == 0 then
		local dummy = call(difficulty, "get_dummy_challenge")
		return type(dummy) == "number" and dummy or challenge
	end
	for i = 1, #steps do
		local step = steps[i]
		if step.set then
			challenge = step.set
		end
		if step.modify then
			challenge = math.max(1, challenge + step.modify)
		end
		local row = step.scale and step.scale[challenge]
		if type(row) == "table" and type(row[1]) == "number" then
			challenge = row[1]
		end
	end
	return challenge
end

-- Never throws. Any piece that cannot be read is left nil, so a log line shows `-` for it rather than the
-- whole mission header going missing. Reads Mutators.pacing(), so Mutators.read runs first.
function Tier.resolve()
	local state = Managers.state or {}
	local difficulty = state.difficulty
	local Mutators = modules.Mutators
	local pacing_mods = Mutators and Mutators.pacing() or { challenge_steps = {}, fills = {} }
	local info = {
		challenge = call(difficulty, "get_challenge"),
		resistance = call(difficulty, "get_resistance"),
		mission_name = call(state.mission, "mission_name"),
		circumstance = call(state.circumstance, "circumstance_name"),
	}
	if difficulty then
		info.havoc = call(difficulty, "get_parsed_havoc_data") ~= nil
	end

	local ok, templates = pcall(require, "scripts/managers/pacing/pacing_templates")
	if not ok or type(templates) ~= "table" then
		return info
	end
	local mission = call(state.mission, "mission")
	local pacing = templates[mission and mission.pacing_template] or templates.default
	if info.havoc and templates.havoc then
		pacing = templates.havoc
	end
	local monster_template = pacing and pacing.monster_pacing_template
	info.template_name = monster_template and monster_template.name
	if not (monster_template and difficulty) then
		return info
	end

	local entries = monster_template.challenge_templates
	local challenge = effective_challenge(difficulty, pacing_mods.challenge_steps)
	if challenge ~= info.challenge then
		info.challenge_effective = challenge
	end
	local entry
	if type(challenge) == "number" and type(entries) == "table" and #entries > 0 then
		entry = entries[math.min(#entries, math.max(1, challenge))]
	else
		entry = call(difficulty, "get_table_entry_by_challenge", entries)
	end
	if type(entry) ~= "table" then
		return info
	end
	local num_spawns = entry.num_spawns or {}
	info.monsters_range = range(num_spawns.monsters)
	if info.monsters_range and pacing_mods.monsters_override then
		info.monsters_range = { pacing_mods.monsters_override, pacing_mods.monsters_override }
	end
	if info.monsters_range and pacing_mods.injection_floor then
		local floor = pacing_mods.injection_floor
		info.monsters_range = { math.max(info.monsters_range[1], floor), math.max(info.monsters_range[2], floor) }
	end
	-- Havoc adds monsters on top of the template (MonsterPacing._generate_spawns reads add_num_monsters
	-- from the game mode's havoc extension). Best effort: the extension may not exist on every client.
	if info.havoc and info.monsters_range then
		local game_mode = call(state.game_mode, "game_mode")
		local havoc = call(game_mode, "extension", "havoc")
		local add = call(havoc, "get_modifier_value", "add_num_monsters")
		if type(add) == "number" then
			info.havoc_add_monsters = add
			info.monsters_range = { info.monsters_range[1] + add, info.monsters_range[2] + add }
		end
	end
	info.witches_range = range(num_spawns.witches)
	if info.witches_range and pacing_mods.witches_override then
		info.witches_range = { pacing_mods.witches_override, pacing_mods.witches_override }
	end
	info.patrols_range = entry.boss_patrols and range(entry.boss_patrols.num_boss_patrols_range) or nil
	-- Replaces the patrol count after the section rule, so Odds takes it as the count itself.
	if info.patrols_range and pacing_mods.patrols_override then
		info.patrols_override = pacing_mods.patrols_override
	end
	info.fills = pacing_mods.fills
	-- Below challenge 4 monsters and witches use up the same sections; from 4 they draw separately.
	info.share_sections = not entry.allow_witches_spawned_with_monsters
	info.pacing_type = entry.pacing_type or "default"
	local breed_names = entry.breed_names or {}
	info.monster_breeds = set_of(breed_names.monsters)
	info.witch_breeds = set_of(breed_names.witches)
	return info
end

modules.Tier = Tier
return Tier
