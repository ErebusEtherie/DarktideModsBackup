local mod = get_mod("BossThresholds")
local modules = mod:persistent_table("BossThresholds_modules")

-- One bar decal laid across the route at each drawn trigger line.
--
-- The training grounds AoE indicator decal, coloured through its projector material as RitualDangerZones'
-- tripwires do (ring_renderer.lua, branch rdz-1.13-proximity-trigger). Up to 0.1.0 it was a 6m disc, which
-- read as one of the circles Danger Zone and RitualDangerZones draw. A trigger is a line you cross, so
-- since 0.2.0 the decal is stretched into a bar and turned so its long side lies across the route. The game
-- itself spawns decals turned and stretched per axis (World.spawn_unit_ex takes a rotation; the expedition
-- airstrike passes extents). Depth 0.6 rather than RDZ's 0.1 for site rings, for the reason RDZ gives: a
-- narrow decal on a corridor with grating or a step can miss the floor entirely with a shallow projector.
local Lines = {}

local DECAL_PATH = "content/levels/training_grounds/fx/decal_aoe_indicator"
local PACKAGE_PATH = "content/levels/training_grounds/missions/mission_tg_basic_combat_01"

-- Alpha by role (spec, "What is drawn"): the next line of the current section at the setting's alpha,
-- other lines ahead at half, pending lines at a third.
local ALPHA_EMPHASIS, ALPHA_AHEAD, ALPHA_PENDING = 1, 0.5, 1 / 3

-- The bar's thickness along the route, in metres. Its length across the route is a setting.
local BAR_THICKNESS = 0.6

local decals = {} -- row id -> { decal, line, style }
local package_requested = false

-- How the last sync went, for the BT draw line. 0.1.0-test2 drew nothing and the log could not say where
-- the draw stopped; RitualDangerZones' tripwire_state answers the same question for its wires.
local function idle_health()
	return { status = "idle", rows = 0, decals = 0, styled = 0, failed = nil }
end
local health = idle_health()

local MainPathQueries = nil
local function queries()
	if MainPathQueries == nil then
		local ok, m = pcall(require, "scripts/utilities/main_path_queries")
		MainPathQueries = ok and m or false
	end
	return MainPathQueries or nil
end

-- Only while a main path is registered: with none (an expedition between locations) the engine query
-- crashes the game outright, and pcall cannot catch it.
local function path_queries()
	local q = queries()
	if not (q and q.is_main_path_registered) then
		return nil
	end
	local ok, registered = pcall(q.is_main_path_registered)
	return (ok and registered) and q or nil
end

-- One async load per session, the RDZ pattern. The mod keeps its reference, so the package stays resident.
local function package_ready()
	local packages = Managers.package
	if not packages then
		return false
	end
	local ok, loaded = pcall(packages.has_loaded, packages, PACKAGE_PATH)
	if ok and loaded then
		return true
	end
	if not package_requested then
		package_requested = true
		pcall(packages.load, packages, PACKAGE_PATH, "BossThresholds", function() end)
	end
	return false
end

local function level_world()
	local ok, world = pcall(function()
		return Managers.world:world("level_world")
	end)
	return ok and world or nil
end

-- Built fresh every call: an unboxed Vector3 does not survive the frame, so only the line's distance is
-- kept between ticks.
local function position_at(distance)
	local q = path_queries()
	if not q then
		return nil
	end
	local ok, position = pcall(q.position_from_distance, distance)
	return ok and position or nil
end

-- Turned so the decal's forward (local y) runs along the route at the line and its local x lies across it.
-- Built fresh every call, like the position: a Quaternion does not survive the frame. Nil where the route
-- gives no direction, which leaves the decal as it was.
local function rotation_at(distance)
	local before = position_at(math.max(0, distance - 1))
	local after = position_at(distance + 1)
	if not (before and after) then
		return nil
	end
	local ok, rotation = pcall(function()
		local dx = Vector3.x(after) - Vector3.x(before)
		local dy = Vector3.y(after) - Vector3.y(before)
		if dx * dx + dy * dy < 1e-6 then
			return nil
		end
		return Quaternion.look(Vector3(dx, dy, 0), Vector3(0, 0, 1))
	end)
	return ok and rotation or nil
end

local function valid(decal)
	local ok, is_valid = pcall(Unit.is_valid, decal)
	return ok and is_valid
end

local function destroy(entry)
	if entry and entry.decal and valid(entry.decal) then
		local ok, world = pcall(Unit.world, entry.decal)
		if ok and world then
			pcall(World.destroy_unit, world, entry.decal)
		end
	end
end

local function alpha_factor(row)
	if row.state == "pending" then
		return ALPHA_PENDING
	end
	if row.emphasis then
		return ALPHA_EMPHASIS
	end
	return ALPHA_AHEAD
end

-- Returns the name of the first call that failed, or nil when the decal is fully styled.
--
-- Re-applied every tick, on purpose, as RitualDangerZones does. Its 1.1.0 latched the style once per change
-- and shipped colourless rings: the material calls can fail on the frame the decal spawns, the pcalls
-- swallow it, and a latch means nothing retries. Re-applying heals on the next tick, for a few cheap calls.
local function style(entry, row, rotation)
	local Settings = modules.Settings
	local r, g, b, a = Settings.rgba(row.kind)
	a = a * alpha_factor(row)
	local length, depth = Settings.bar_length(), Settings.depth()
	local decal = entry.decal
	-- The colour is a Quaternion used as a plain 4-vector, built the way RitualDangerZones builds it. The
	-- Quaternion() constructor does not take four numbers: called that way it throws "bad argument #2 to
	-- 'Quaternion' (Vector3 expected, got number)", which is what 0.1.0-test2 did every tick in game.
	local ok_colour, colour = pcall(function()
		local q = Quaternion.identity()
		Quaternion.set_xyzw(q, r, g, b, 0)
		return q
	end)
	local failed = nil
	if not ok_colour then
		failed = "colour"
	elseif not pcall(Unit.set_vector4_for_material, decal, "projector", "particle_color", colour, true) then
		failed = "particle_color"
	end
	if not pcall(Unit.set_scalar_for_material, decal, "projector", "color_multiplier", a) then
		failed = failed or "color_multiplier"
	end
	if not pcall(Unit.set_local_scale, decal, 1, Vector3(length, BAR_THICKNESS, depth)) then
		failed = failed or "scale"
	end
	if rotation and not pcall(Unit.set_local_rotation, decal, 1, rotation) then
		failed = failed or "rotation"
	end
	return failed
end

function Lines.sync(rows)
	local Settings = modules.Settings
	health = idle_health()
	for i = 1, #rows do
		if Settings.layer_enabled(rows[i].kind) then
			health.rows = health.rows + 1
		end
	end
	if not package_ready() then
		health.status = "no_package"
		return
	end
	local world = level_world()
	if not world then
		health.status = "no_world"
		return
	end
	health.status = "ok"
	local keep = {}
	for i = 1, #rows do
		local row = rows[i]
		if Settings.layer_enabled(row.kind) then
			local position = position_at(row.line)
			local rotation = rotation_at(row.line)
			local entry = decals[row.id]
			if entry and valid(entry.decal) then
				-- A position missing for one tick leaves the decal where it is, rather than destroying it
				-- and spawning a new one on the next tick.
				if position and entry.line ~= row.line then
					pcall(Unit.set_local_position, entry.decal, 1, position)
					entry.line = row.line
				end
			elseif position then
				local ok, decal = pcall(World.spawn_unit_ex, world, DECAL_PATH, nil, position, rotation)
				entry = (ok and decal) and { decal = decal, line = row.line } or nil
				decals[row.id] = entry
			else
				entry = nil
			end
			if entry then
				keep[row.id] = true
				health.decals = health.decals + 1
				local failed = style(entry, row, rotation)
				if failed then
					health.failed = health.failed or failed
				else
					health.styled = health.styled + 1
				end
			end
		end
	end
	for id, entry in pairs(decals) do
		if not keep[id] then
			destroy(entry)
			decals[id] = nil
		end
	end
end

function Lines.health()
	return health
end

function Lines.teardown()
	for _, entry in pairs(decals) do
		destroy(entry)
	end
	decals = {}
	health = idle_health()
end

modules.Lines = Lines
return Lines
