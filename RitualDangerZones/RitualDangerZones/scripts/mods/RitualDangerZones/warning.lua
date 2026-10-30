local mod = get_mod("RitualDangerZones")
local modules = mod:persistent_table("RitualDangerZones_modules")
local Detection = modules.Detection

local Warning = {}

local WARNING_TEMPLATE = mod:io_dofile("RitualDangerZones/scripts/mods/RitualDangerZones/RitualDangerZones_warning")
local WARNING_TYPE = WARNING_TEMPLATE.name -- "ritual_danger_warning"

local warnings_by_unit = mod:persistent_table("rdz_warnings")

-- stage_latch[unit] = the highest stage this ritual has reached. Kept apart from the banner entry, which a
-- HUD rebuild forgets (see Warning.forget_all), so a re-added banner comes back at its latched stage.
local stage_latch = setmetatable({}, { __mode = "k" })

-- full_known[unit] = true once full speed is known from ground truth: a wounded ritualist, or the
-- measured fill. Never from the predicted stage. The site rings read it (Warning.at_full_speed).
local full_known = setmetatable({}, { __mode = "k" })

-- Stage colours, { alpha, r, g, b }. approach and ticking share amber; speedup is red.
local STAGE_COLOR = {
	approach = { 255, 255, 180, 40 }, -- amber
	ticking  = { 255, 255, 180, 40 }, -- amber
	speedup  = { 255, 255, 50, 40 },  -- red
}
-- Near-complete turns the banner red whatever the stage: it is the one thing on screen for a running
-- ritual, and the marker that used to show this colour stands down while the banner is up.
local NEAR_COMPLETE_COLOR = STAGE_COLOR.speedup

-- Stage ranking, so a stage can only ever escalate. The game latches both of its states (nothing
-- clears scratchpad.speed, and activated stops the check once full speed is reached), so backing
-- off never un-triggers a ritual and the warning must not pretend otherwise.
local STAGE_RANK = { approach = 1, ticking = 2, speedup = 3 }

-- _check_damage: a living ritualist at or below 95% health sends the ritual to full speed.
local DAMAGE_TRIGGER_PCT = 95

-- How far before the first tripwire the approach warning appears, in path metres. Hardcoded on
-- purpose, same policy as the refresh interval: it is a tuning constant, not a user knob.
local APPROACH_LEAD = 10

-- The check's two offsets, used when the daemonhost action settings cannot be read. They are the
-- game's own values (far 30, close 15) and apply to both halves of the 1.13.0 check.
local FALLBACK_START = 30
local FALLBACK_SPEEDUP = 15

local function setting(id, default)
	local v = mod:get(id)
	if v == nil then return default end
	return v
end

local function warning_size()
	local s = mod:get("warning_size")
	return (type(s) == "number") and s or 128
end

-- Banner text colour from the warning_text_color RGBA settings (0-100 each), returned as the
-- template's { alpha, r, g, b } in 0-255. Defaults to white when a channel is unset.
local function warning_text_color()
	local function channel(suffix)
		local v = mod:get("warning_text_color_" .. suffix)
		v = (type(v) == "number") and v or 100
		return math.floor(v * 2.55 + 0.5)
	end
	return { channel("a"), channel("r"), channel("g"), channel("b") }
end

-- The size a new banner's widget is built at. Everything that can change mid-mission (size, the
-- off-screen arrow) also travels in marker data and is applied per marker by the template, so this only
-- needs to run when the template is injected, not every frame.
local function apply_template_settings()
	local size = mod:get("warning_size")
	if type(size) == "number" then
		WARNING_TEMPLATE.size = { size, size }
	end
	WARNING_TEMPLATE.screen_clamp = setting("warning_directional", true)
end

local function ensure_templates(world_markers)
	local templates = world_markers and world_markers._marker_templates
	if templates and templates[WARNING_TYPE] ~= WARNING_TEMPLATE then
		templates[WARNING_TYPE] = WARNING_TEMPLATE
	end
end

-- Do NOT hook HudElementWorldMarkers here. marker.lua already hooks it, and DMF rejects a second hook of
-- the same method from the same mod ("Attempting to rehook active hook"), which would silently drop this
-- template injection. marker.lua's single hook calls Warning.inject to register this template alongside
-- its own.
function Warning.inject(world_markers)
	apply_template_settings()
	ensure_templates(world_markers)
end

-- A HUD rebuild (death, hogtie, rescue) destroys every banner with the old HUD, and the new marker element
-- starts its ids at 1. Forget every entry WITHOUT sending a remove: an old id sent to the new HUD removes
-- whatever unrelated marker now holds it. The next refresh adds the banners again, at their latched stage.
function Warning.forget_all()
	for unit in pairs(warnings_by_unit) do
		warnings_by_unit[unit] = nil
	end
end

-- Ground truth that this ritual is at full speed, for the site rings.
function Warning.at_full_speed(unit)
	return full_known[unit] == true
end

Warning.marker_type = WARNING_TYPE
modules.Warning = Warning

local function player_position()
	local players = Managers.player
	local player = players and players.local_player and players:local_player(1)
	local unit = player and player.player_unit
	if unit and Unit.alive(unit) then
		return Detection.get_unit_position(unit)
	end
	return nil
end

local function player_distance(unit)
	local pp = player_position()
	local rp = Detection.get_unit_position(unit)
	if not (pp and rp) then
		return nil
	end
	local ok, d = pcall(Vector3.distance, pp, rp)
	if ok and type(d) == "number" then
		return d
	end
	return nil
end

local function offsets(path_model)
	local far, close = nil, nil
	if path_model and path_model.offsets then
		far, close = path_model.offsets()
	end
	return far or FALLBACK_START, close or FALLBACK_SPEEDUP
end

-- The stage from the proximity half of the check alone: the nearest eligible player's flat distance
-- to the ritual, on its floor. Also what the no-main-path fallback uses, since it needs no path.
local function proximity_stage(unit, path_model)
	local near = path_model and path_model.proximity and path_model.proximity(unit)
	if not near then
		return nil
	end
	local far, close = offsets(path_model)
	if near <= close then
		return "speedup"
	end
	if near <= far then
		return "ticking"
	end
	if near <= far + APPROACH_LEAD then
		return "approach"
	end
	return nil
end

-- The game's real check, reproduced client-side. Returns (stage, path_usable).
--
-- As of game 1.13.0 the check has two halves and EITHER is enough:
--   path:      the team's FURTHEST-AHEAD player has passed a tripwire on the route, and
--   proximity: any player is within 30m (ticking) or 15m (speedup) of the daemonhost, flat, on its
--              floor. New in 1.13.0; before it the game measured route distance only.
-- The path half is why this can fire while you are nowhere near the daemonhost: a teammate ahead of
-- you trips the wire and the ritual ticks for everyone. The proximity half is why walking up to a
-- ritual from an odd angle, without passing the wires, now sets it off too.
--
-- The two return values answer different questions and must NOT be collapsed into one:
--   stage       = the stage this tick's query produced, or nil for "no new information".
--   path_usable = whether the main path itself is usable at all.
-- Only path_usable false (no path model, or nothing registered) may send the caller to the
-- euclidean fallback. A per-unit query that came back nil on this tick returns path_usable TRUE
-- with a nil stage, meaning "hold whatever the stage latch already has".
--
-- Conflating those two is the trap. The fallback measures straight-line distance, which the game
-- never uses, and the latch never downgrades. One transient nil while you stand next to an
-- untriggered daemonhost whose path projection is far ahead of the team would pin a red
-- RITUAL SPEEDING UP banner for the rest of the mission.
local function path_stage(unit, path_model)
	if not path_model or not path_model.available() then
		return nil, false
	end
	-- The game tests this FIRST and returns before any distance math, so no ritual ticks while the
	-- team is still in the spawn area. Returning (nil, true) means "no stage, and the path is fine",
	-- so this does not fall through to the euclidean model. The flag clears as soon as the team
	-- aggros anything, so it only covers the opening window.
	if path_model.in_safe_zone and path_model.in_safe_zone() then
		return nil, true
	end
	-- The game also bails before any distance math when the daemonhost's perception is disabled or
	-- the furthest-ahead player is untargetable. Those two reads (Detection.perception_disabled and
	-- Detection.is_untargetable) exist and rdz_path reports them, but they are deliberately NOT
	-- applied here. Neither has been confirmed to read correctly on a client, and they fail in the
	-- dangerous direction: a gate that wrongly reads true silences a real warning, whereas leaving it
	-- out can only produce a warning the game would not have. Revisit once rdz_path has shown them
	-- reading true at a moment the game really bails.
	local far, close = offsets(path_model)
	local wires = path_model.wires(unit)
	local ahead = path_model.ahead_distance()
	local path_known = wires and ahead
	local near = path_model.proximity and path_model.proximity(unit)

	if (path_known and ahead > wires.close) or (near and near <= close) then
		return "speedup", true
	end
	if (path_known and ahead > wires.far) or (near and near <= far) then
		return "ticking", true
	end
	if (path_known and wires.far - ahead <= APPROACH_LEAD) or (near and near <= far + APPROACH_LEAD) then
		return "approach", true
	end
	return nil, true
end

-- For missions with no registered main path. Before 1.13.0 this was a known-wrong guess (the game
-- measured route distance only, never straight-line distance), kept because a wrong warning beats none.
-- 1.13.0 made straight-line distance part of the real rule, so this is now just the proximity half of
-- the check, which needs no path: flat distance, on the ritual's floor, from every eligible player.
-- The safe-zone test still applies, since it does not depend on the path either.
local function euclidean_stage(unit, path_model)
	if path_model and path_model.in_safe_zone and path_model.in_safe_zone() then
		return nil
	end
	return proximity_stage(unit, path_model)
end

local function eta_text(eta)
	if not eta then return "" end
	if eta < 1 then return "0s" end
	if eta > 60 then return ">60s" end
	return string.format("%ds", math.floor(eta + 0.5))
end

-- The banner's heading per stage, in the game's language (RitualDangerZones_localization.lua). Looked up
-- on first use rather than at load, so DMF's localization table is certainly in place by then.
local STAGE_HEAD = nil

local function stage_head(stage)
	if not STAGE_HEAD then
		STAGE_HEAD = {
			approach = mod:localize("banner_approach"),
			ticking  = mod:localize("banner_ticking"),
			speedup  = mod:localize("banner_speedup"),
		}
	end
	return STAGE_HEAD[stage] or STAGE_HEAD.ticking
end

-- The banner shows the same icon as the locator marker, because it REPLACES that marker while it is
-- up. A different icon at the handoff looks like the marker glitching into something else instead of
-- one thing escalating. The stage still reads through colour, size and pulse.
local function banner_icon()
	local marker = modules.Marker
	if marker and marker.icon then
		return marker.icon()
	end
	return nil
end

-- Same label scale as the marker, from the shared helper, so one setting drives both.
local function text_scale()
	local marker = modules.Marker
	if marker and marker.text_scale then
		return marker.text_scale()
	end
	return 1
end

local STATUS_WORD = nil

local function status_word(status)
	if not STATUS_WORD then
		STATUS_WORD = { paused = mod:localize("status_paused"), near_complete = "!" }
	end
	return STATUS_WORD[status]
end

-- The banner is the only thing drawn for a ritual while it is up: marker.lua stands down whenever
-- Warning.is_active, because both anchor the same daemonhost and stacking them put two icons and two
-- text lines on one target. So this label carries everything the marker used to: stage, distance,
-- countdown, and the paused / near-complete status word. "Show timer" governs the countdown and the
-- status word here as well as on the marker; "Show countdown on warning" can still drop the countdown.
-- Returns the label and the timer status.
local function label_for(unit, timer_module, stage)
	local parts = { stage_head(stage) }

	-- Reuses the marker's own distance toggle, since this replaces the marker's readout.
	if setting("marker_show_distance", true) then
		local dist = player_distance(unit)
		if dist then
			parts[#parts + 1] = string.format("%.0fm", dist)
		end
	end

	-- No ETA on approach: nothing has tripped yet, so there is no fill rate to extrapolate from
	-- and any number shown would be invented.
	local status = nil
	if stage ~= "approach" and timer_module then
		local eta
		eta, status = timer_module.update(unit)
		if setting("timer_enabled", true) then
			if setting("warning_show_eta", true) then
				local et = eta_text(eta)
				if et ~= "" then
					parts[#parts + 1] = et
				end
			end
			local word = status_word(status)
			if word then
				parts[#parts + 1] = word
			end
		end
	end

	return table.concat(parts, " | "), status
end

function Warning.sync(ritual_units, timer_module, path_model)
	if not setting("warning_enabled", true) or not Managers.event then
		Warning.teardown_all()
		return
	end

	local alive = {}
	for i = 1, #ritual_units do
		local unit = ritual_units[i]
		local stage, path_ok = path_stage(unit, path_model)
		if not path_ok then
			stage = euclidean_stage(unit, path_model)
		end
		-- Which input produced this refresh's stage, for the trigger log only.
		local source = path_ok and "geometry" or "fallback"

		-- Sample the timer unconditionally, every stage, before consulting has_progressed below.
		-- has_progressed only knows about a tick if Timer.update(unit) has been called for it, and
		-- nothing else guarantees that: marker.lua only samples when its own marker and timer
		-- settings are both on, and label_for below only samples outside the approach stage. Do not
		-- make this conditional again. Approach is exactly the stage where geometry has not tripped
		-- yet, which makes the cultist-damage trigger the only thing that could be advancing the
		-- ritual, so this is the one case the override exists to catch. Timer.update is idempotent
		-- within a tick, so sampling here is free when the marker already sampled this frame.
		if timer_module and timer_module.update then
			timer_module.update(unit)
		end

		-- Ground-truth override. The stage above is a prediction from path geometry and proximity. If
		-- the fill has measurably advanced, the ritual is ticking whatever they say. The wounded-
		-- ritualist check below now covers the damage trigger directly; this still catches the rest,
		-- such as the server counting the team further along the route than this client does.
		if timer_module and timer_module.has_progressed and timer_module.has_progressed(unit) then
			if not stage or STAGE_RANK[stage] < STAGE_RANK.ticking then
				stage = "ticking"
				source = "fill"
			end
		end

		-- Ground truth, exact this time: a wounded ritualist. The game's _check_damage sends the ritual
		-- straight to FULL speed the moment any living ritualist is at 95% health or below, wherever the
		-- team is, so this is red, not amber. In the first test3 run (lm_rails) a ritualist was shot from
		-- 55 to 65m away twice; the fill override above caught both 0.3s later but showed amber TICKING
		-- for a ritual filling at full speed. Skipped in the spawn safe zone, where the game returns
		-- before it ever looks at the ritualists.
		local lowest, living = Detection.ritualist_health(unit)
		if lowest and lowest <= DAMAGE_TRIGGER_PCT
			and not (path_model and path_model.in_safe_zone and path_model.in_safe_zone()) then
			stage = "speedup"
			source = "damage"
			full_known[unit] = true
		end

		-- Ground truth from the fill: full speed fills 9x faster per chanting ritualist than half speed,
		-- so a sustained high rate is full speed whatever the predicted stage says. This catches a ritualist
		-- wounded and killed between two refreshes, a hot-join with no history, and the server crediting the
		-- team past the close wire before this client does. Only once all eight ritualists are known, so a
		-- missed one cannot inflate the rate per ritualist (see Timer.full_speed).
		if stage ~= "speedup" and timer_module and timer_module.full_speed then
			local found = Detection.ritualists_for(unit)
			local complete = found and #found >= (Detection.RITUALIST_COUNT or 8)
			if timer_module.full_speed(unit, living, complete) then
				stage = "speedup"
				source = "fill"
				full_known[unit] = true
			end
		end

		-- Latch: never downgrade. Matches the game, where nothing clears the ritual's speed state.
		local latched = stage_latch[unit]
		if latched then
			if not stage or (STAGE_RANK[stage] or 0) < (STAGE_RANK[latched] or 0) then
				stage = latched
			end
		end
		if stage then
			stage_latch[unit] = stage
		end

		local entry = warnings_by_unit[unit]

		-- The log records escalations only, so handing it the latched stage every refresh is fine.
		local trigger_log = modules.TriggerLog
		if stage and trigger_log then
			trigger_log.observe(unit, stage, source)
		end

		if stage then
			alive[unit] = true
			local text, status = label_for(unit, timer_module, stage)
			local color = STAGE_COLOR[stage] or STAGE_COLOR.ticking
			if status == "near_complete" and setting("timer_enabled", true) then
				color = NEAR_COMPLETE_COLOR
			end
			-- Only CREATE for a unit with a readable position, mirroring Marker.sync's guard. Before
			-- 1.3.0 this was implicit: the euclidean distance check returned nil without a position,
			-- so no stage meant no marker. The has_progressed override broke that, because it sets a
			-- stage from health-extension state alone. This mod already shipped a hard crash where a
			-- world marker left in a bad state took down the game's smart-tagging system
			-- (_find_marker_by_unit indexes marker.template), so do not remove this guard. The UPDATE
			-- path below is deliberately NOT gated: an existing marker keeps its live text.
			-- An entry without an id is an add that reached no marker element (none exists while you are
			-- dead or hogtied), so it is added again.
			if not (entry and entry.id) then
				if Detection.get_unit_position(unit) then
					local data = {
						text = text, color = color, stage = stage,
						size = warning_size(), text_color = warning_text_color(), icon = banner_icon(),
						text_scale = text_scale(), directional = setting("warning_directional", true),
					}
					local new_entry = { id = nil, data = data }
					warnings_by_unit[unit] = new_entry
					Managers.event:trigger("add_world_marker_unit", WARNING_TYPE, unit, function(marker_id)
						new_entry.id = marker_id
					end, data)
				end
			else
				entry.data.text = text
				entry.data.color = color
				entry.data.stage = stage
				entry.data.text_color = warning_text_color()
				entry.data.size = warning_size()
				entry.data.icon = banner_icon()
				entry.data.text_scale = text_scale()
				entry.data.directional = setting("warning_directional", true)
			end
		end
	end

	for unit in pairs(warnings_by_unit) do
		if not alive[unit] then
			Warning.teardown(unit)
		end
	end
	-- A ritual can leave while its banner entry is forgotten (HUD rebuild), so the latches are swept too.
	for unit in pairs(stage_latch) do
		if not alive[unit] then
			stage_latch[unit] = nil
			full_known[unit] = nil
		end
	end
end

-- Is a warning banner currently on screen for this unit? marker.lua asks so it can drop its own ETA
-- and avoid printing the same countdown twice on one daemonhost.
function Warning.is_active(unit)
	return warnings_by_unit[unit] ~= nil
end

-- Diagnostic: the banner's current stage, and which of the three inputs produced it. The banner and
-- the tripwires can disagree, and each cause needs a different fix, so report them apart:
--   geometry = the path comparison put it here. If that looks wrong, `ahead` is wrong.
--   progress = the daemonhost's observed fill raised it, no wire crossing needed. Either a cultist
--              took damage (real, and the wires cannot show it) or the health reading is noisy.
--   fallback = the euclidean path ran, meaning the main path was unavailable this tick.
--   damage   = a living ritualist is at 95% or below, which the game treats as full speed outright.
function Warning.debug(unit, path_model, timer_module)
	local entry = warnings_by_unit[unit]
	local geometric, path_ok = path_stage(unit, path_model)
	local progressed = timer_module and timer_module.has_progressed and timer_module.has_progressed(unit)
	local lowest = Detection.ritualist_health(unit)
	local damaged = lowest and lowest <= DAMAGE_TRIGGER_PCT
	return {
		shown = stage_latch[unit] or (entry and entry.data.stage) or "none",
		geometric = geometric or "none",
		source = (damaged and "damage")
			or (not path_ok and "fallback")
			or (geometric and "geometry")
			or (progressed and "progress")
			or "none",
		progressed = progressed and true or false,
	}
end

function Warning.teardown(unit)
	local entry = warnings_by_unit[unit]
	if entry and entry.id and Managers.event then
		Managers.event:trigger("remove_world_marker", entry.id)
	end
	warnings_by_unit[unit] = nil
	stage_latch[unit] = nil
	full_known[unit] = nil
end

function Warning.teardown_all()
	for unit in pairs(warnings_by_unit) do
		Warning.teardown(unit)
	end
	for unit in pairs(stage_latch) do
		stage_latch[unit] = nil
	end
	for unit in pairs(full_known) do
		full_known[unit] = nil
	end
end

return Warning
