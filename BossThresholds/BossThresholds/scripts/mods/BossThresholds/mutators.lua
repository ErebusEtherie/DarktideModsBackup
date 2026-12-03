local mod = get_mod("BossThresholds")
local modules = mod:persistent_table("BossThresholds_modules")

-- The captain and Twins modifiers a mission carries, and the pacing changes the others make, read on a
-- client.
--
-- MutatorManager:mutator(name) returns the live instance or nil on a client as well as the server
-- (mutator_manager.lua, 1.13.0), so "is this modifier on" is a plain lookup by template name. What each
-- one does comes from MutatorTemplates, which is static:
--
--   captains  every template with modify_pacing.monster_spawn_type == "captains" and a
--             monsters_per_travel_distance range (mutator_more_captains, havoc_mutator_more_captains_01
--             and _02 in 1.13.0). The range is the gap in metres between captain spawns. The templates
--             are walked rather than named, so a patch that adds one is picked up. More than one active
--             at once means the gap is not one distribution, so no chances are given.
--   twins     mutator_monster_havoc_twins: trigger_distance, num_to_spawn and a spawn_locations function.
--             Only num_to_spawn == 1 is supported; any other count is reported and left off.
--   pacing    the rest of the walk (Mutators.pacing):
--             overrides  init_modify_pacing.num_monsters_override, num_witches_override and
--                        num_boss_patrol_override replace the rolled counts (pacing_manager.lua
--                        add_pacing_modifiers, monster_pacing.lua _generate_spawns). mutator_no_monsters,
--                        mutator_no_witches and mutator_no_boss_patrols set them to 0.
--             challenge  init_modify_pacing.set_challenge, modify_challenge and
--                        modify_challenge_resistance_scale move the server's challenge before the monster
--                        entry is picked. A client's difficulty manager never sees the change (tier.lua).
--             fills      modify_pacing with monster_spawn_type "monsters" or "witches" and a
--                        monsters_per_travel_distance, or with boss_patrols_per_travel_distance, deletes that
--                        pool's rolled picks and lays a chain instead (fill_spawns_by_travel_distance,
--                        fill_boss_patrols_by_travel_distance). The per-section odds do not hold for it;
--                        the gap range (a number or { lo, hi }) is what chain.lua needs instead.
--             floor      mutator_single_twin injects a twin into the monster roll at any difficulty, which
--                        raises the monster count to at least 1 (monster_injection_templates.lua).
--   A template whose class is mutator_base applies none of its pacing (mutator_live_abhuman_monster names
--   mutator_modify_pacing and then mutator_base, and the second wins).
--
-- Never throws. A manager or template that is not there reads as "no modifier".
local Mutators = {}

local TWINS_MUTATOR = "mutator_monster_havoc_twins"
local SINGLE_TWIN_MUTATOR = "mutator_single_twin"
local BASE_CLASS = "scripts/managers/mutator/mutators/mutator_base"
local OVERRIDES = {
	monsters_override = "num_monsters_override",
	witches_override = "num_witches_override",
	patrols_override = "num_boss_patrol_override",
}
local FILL_POOLS = { "monsters", "witches", "patrols" }

local twins_info = nil
local captains_info = nil
local pacing_info = nil
local captain_modifiers = 0

local function empty_pacing()
	return { challenge_steps = {}, fills = {} }
end

local function is_number(value)
	return type(value) == "number"
end

-- A lookup that cannot throw into the HUD update: the manager can be mid-teardown.
local function is_active(manager, name)
	local ok, found = pcall(manager.mutator, manager, name)
	return ok and found ~= nil and found ~= false
end

local function applies_pacing(template)
	return type(template) == "table" and template.class ~= BASE_CLASS
end

local function captain_range(template)
	local pacing = applies_pacing(template) and template.modify_pacing
	if type(pacing) ~= "table" or pacing.monster_spawn_type ~= "captains" then
		return nil
	end
	local range = pacing.monsters_per_travel_distance
	if type(range) == "table" and is_number(range[1]) and is_number(range[2]) then
		return range[1], range[2]
	end
	return nil
end

-- A fill's gap: a number is a fixed gap (mutator_more_monsters' 120), a { lo, hi } pair a range.
local function fill_of(name, value)
	if is_number(value) then
		return { name = name, lo = value, hi = value }
	end
	if type(value) == "table" and is_number(value[1]) and is_number(value[2]) then
		return { name = name, lo = value[1], hi = value[2] }
	end
	return { name = name }
end

-- One active template's pacing changes, added to pacing_info. Templates are walked in name order, which
-- is also the order their challenge steps apply in; no 1.13 mission carries two challenge modifiers.
local function read_pacing(name, template)
	if not applies_pacing(template) then
		return
	end
	local init = template.init_modify_pacing
	if type(init) == "table" then
		for field, key in pairs(OVERRIDES) do
			if is_number(init[key]) then
				pacing_info[field] = init[key]
			end
		end
		local step = {
			name = name,
			set = is_number(init.set_challenge) and init.set_challenge or nil,
			modify = is_number(init.modify_challenge) and init.modify_challenge or nil,
			scale = type(init.modify_challenge_resistance_scale) == "table" and init.modify_challenge_resistance_scale or nil,
		}
		if step.set or step.modify or step.scale then
			pacing_info.challenge_steps[#pacing_info.challenge_steps + 1] = step
		end
	end
	local pacing = template.modify_pacing
	if type(pacing) == "table" then
		local spawn_type = pacing.monster_spawn_type
		if (spawn_type == "monsters" or spawn_type == "witches") and pacing.monsters_per_travel_distance ~= nil
			and pacing.monster_breed_name ~= nil then
			pacing_info.fills[spawn_type] = fill_of(name, pacing.monsters_per_travel_distance)
		end
		if pacing.boss_patrols_per_travel_distance ~= nil then
			pacing_info.fills.patrols = fill_of(name, pacing.boss_patrols_per_travel_distance)
		end
	end
end

function Mutators.read()
	twins_info = nil
	captains_info = nil
	captain_modifiers = 0
	pacing_info = empty_pacing()

	local ok_templates, templates = pcall(require, "scripts/settings/mutator/mutator_templates")
	if not (ok_templates and type(templates) == "table") then
		templates = {}
	end
	local state = Managers and Managers.state
	local manager = state and state.mutator
	if not (type(manager) == "table" and type(manager.mutator) == "function") then
		manager = nil
	end

	if manager and is_active(manager, TWINS_MUTATOR) then
		local template = templates[TWINS_MUTATOR]
		template = type(template) == "table" and template or {}
		if template.num_to_spawn ~= 1 then
			modules.Log.line("twins_unsupported", { { "num_to_spawn", template.num_to_spawn } })
		elseif not (is_number(template.trigger_distance) and type(template.spawn_locations) == "function") then
			-- The count is right but the template has changed shape, so there is nothing to place.
			modules.Log.line("twins_unsupported", { { "num_to_spawn", template.num_to_spawn }, { "reason", "template" } })
		else
			twins_info = {
				trigger_distance = template.trigger_distance,
				num_to_spawn = template.num_to_spawn,
				spawn_locations = template.spawn_locations,
			}
		end
	end

	local active = {}
	if manager then
		local names = {}
		for name in pairs(templates) do
			if type(name) == "string" then
				names[#names + 1] = name
			end
		end
		table.sort(names)
		for i = 1, #names do
			local name = names[i]
			local template = templates[name]
			if type(template) == "table" and is_active(manager, name) then
				local lo, hi = captain_range(template)
				if lo then
					active[#active + 1] = { name = name, lo = lo, hi = hi }
				end
				read_pacing(name, template)
			end
		end
		if is_active(manager, SINGLE_TWIN_MUTATOR) then
			pacing_info.injection_floor = 1
		end
	end
	captain_modifiers = #active
	if #active == 1 then
		captains_info = active[1]
	elseif #active > 1 then
		local names = {}
		for i = 1, #active do
			names[i] = active[i].name
		end
		modules.Log.line("captains_ambiguous", { { "names", table.concat(names, ",") } })
	end

	local steps = {}
	for i = 1, #pacing_info.challenge_steps do
		steps[i] = pacing_info.challenge_steps[i].name
	end
	modules.Log.line("mutators", {
		{ "twins", twins_info ~= nil },
		{ "trigger", twins_info and twins_info.trigger_distance },
		{ "captains", captains_info and captains_info.name },
		{ "gap", captains_info and (tostring(captains_info.lo) .. "-" .. tostring(captains_info.hi)) },
		{ "monsters_override", pacing_info.monsters_override },
		{ "witches_override", pacing_info.witches_override },
		{ "patrols_override", pacing_info.patrols_override },
		{ "single_twin", pacing_info.injection_floor ~= nil or nil },
		{ "challenge_by", #steps > 0 and table.concat(steps, ",") or nil },
	})
	-- A filled pool's rolled picks are gone, and a chain replaces them (board.lua, chain.lua).
	for i = 1, #FILL_POOLS do
		local pool = FILL_POOLS[i]
		local fill = pacing_info.fills[pool]
		if fill then
			modules.Log.line("fill", {
				{ "pool", pool },
				{ "mutator", fill.name },
				{ "gap", fill.lo and (tostring(fill.lo) .. "-" .. tostring(fill.hi)) or nil },
			})
		end
	end
	return { twins = twins_info, captains = captains_info, pacing = pacing_info }
end

-- { trigger_distance, num_to_spawn, spawn_locations }, or nil when the Twins modifier is not on or not
-- supported.
function Mutators.twins()
	return twins_info
end

-- { name, lo, hi }, or nil when no captain modifier is on or more than one is.
function Mutators.captains()
	return captains_info
end

-- How many captain modifiers the mission carries, so a caller can tell "no captains" from "captains the
-- mod gives no chances for".
function Mutators.captain_modifiers()
	return captain_modifiers
end

-- { monsters_override, witches_override, patrols_override, injection_floor, challenge_steps, fills }.
-- Each override is a count or nil, injection_floor 1 or nil, challenge_steps a list of { name, set,
-- modify, scale } in the order they apply, and fills maps "monsters", "witches" and "patrols" to the
-- fill of that pool, { name, lo, hi } (lo and hi nil when the gap cannot be read). Empty before read()
-- and after reset().
function Mutators.pacing()
	return pacing_info or empty_pacing()
end

function Mutators.reset()
	twins_info = nil
	captains_info = nil
	captain_modifiers = 0
	pacing_info = nil
end

modules.Mutators = Mutators
return Mutators
