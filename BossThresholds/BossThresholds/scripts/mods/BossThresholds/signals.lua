local mod = get_mod("BossThresholds")
local modules = mod:persistent_table("BossThresholds_modules")

-- What a client can see of paused monster spawning. Diagnostics for 0.1.0-test4, logged so a solo run can
-- put them next to the server's own gate (Truth's `BT pacing` line) before the board relies on either.
--
-- A crossed line only fires while PacingManager.spawn_type_enabled("monsters") is true; the server keeps
-- the monster queued and spawns it whenever that turns true again. In a normal mission it is false for:
--  - set-piece events: level scripts run the terror event `set_pacing_enabled` (enabled = false) on 28 of
--    the event files in 1.13. The server never tells clients, but an event objective (event_type
--    "mid_event" or "end_event") is replicated, and the game itself reads objective_event_type() on
--    clients to pick the music.
--  - the allocation cap: more than 145 minions spawned and not yet despawned (HARD_ALLOCATED_LIMIT). A
--    client holds every minion husk on the hero side's enemy relation list, so it can count them.
-- The rarer pauses (Twins boss fight, Spillway wizard, expeditions and live events) have no signal here.
local Signals = {}

local HERO_SIDE_ID = 1
-- Logged with a gap so a count wobbling around the threshold does not print a line every tick.
local CROWDED_AT, UNCROWDED_AT = 140, 130

local last_event_type = "none"
local crowded = false

local function system(name)
	local extension = Managers.state and Managers.state.extension
	if not (extension and extension.system) then
		return nil
	end
	local ok, found = pcall(extension.system, extension, name)
	return ok and found or nil
end

-- (event_type, enemies): the active event objective's type or "none", and the number of enemy minions this
-- machine holds, or nil when the system is not there to ask.
function Signals.read()
	local event_type = "none"
	local objectives = system("mission_objective_system")
	if objectives and objectives.objective_event_type then
		local ok, value = pcall(objectives.objective_event_type, objectives)
		if ok and value then
			event_type = tostring(value)
		end
	end
	local enemies = nil
	local sides = system("side_system")
	if sides and sides.get_side then
		local ok, units = pcall(function()
			return sides:get_side(HERO_SIDE_ID):relation_units("enemy")
		end)
		if ok and type(units) == "table" then
			enemies = #units
		end
	end
	return event_type, enemies
end

function Signals.update(_t)
	local event_type, enemies = Signals.read()
	if event_type ~= last_event_type then
		last_event_type = event_type
		modules.Log.line("signal", { { "event_type", event_type }, { "enemies", enemies } })
	end
	if enemies then
		local now_crowded = crowded
		if not crowded and enemies >= CROWDED_AT then
			now_crowded = true
		elseif crowded and enemies <= UNCROWDED_AT then
			now_crowded = false
		end
		if now_crowded ~= crowded then
			crowded = now_crowded
			modules.Log.line("signal", { { "crowded", crowded }, { "enemies", enemies }, { "event_type", event_type } })
		end
	end
end

-- True from the enemy count reaching CROWDED_AT until it falls to UNCROWDED_AT. In the 0.1.0-test6 solo
-- run the server's gate closed on Hard_allocated_limit_reached 0.4s after this turned on (143, then
-- 147); in 0.1.0-test5 a boss spawned on time at a count of 140, so this errs toward holding a line.
function Signals.crowded()
	return crowded
end

-- True while an event objective (mid_event or end_event, the only two types) is active. Level scripts
-- can switch pacing off during an event, which a client cannot see; no solo run has shown it yet.
function Signals.event_active()
	return last_event_type == "mid_event" or last_event_type == "end_event"
end

function Signals.reset()
	last_event_type = "none"
	crowded = false
end

modules.Signals = Signals
return Signals
