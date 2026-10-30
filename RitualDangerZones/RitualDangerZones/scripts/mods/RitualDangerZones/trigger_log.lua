local mod = get_mod("RitualDangerZones")
local modules = mod:persistent_table("RitualDangerZones_modules")
local Detection = modules.Detection

-- ##### Trigger log ##################################################################################
-- One console-log line at each moment that matters for a ritual, so a mission can be graded from
-- %APPDATA%/Fatshark/Darktide/console_logs afterwards instead of from memory. Nothing here draws or
-- changes a warning; it only records what the banner showed against what the game did.
--
--   seen     the daemonhost first appeared, with its route distance and tripwires
--   banner   the banner reached a new stage, and which input put it there
--   TRIGGER  the game started the ritual (its boss health bar appeared), with RDZ's view at that
--            instant and a verdict: warned, or missed and the likeliest reason
--   hit      a living ritualist first dropped to 95% health or below (the damage trigger)
--   fill     the fill speed changed between paused, half and full
--   over     the boss health bar went away
--   drift    solo play only: RDZ's team progress has been more than 3m off the server's for half a
--            second, with how each side placed the player (see update_drift). Carries the number of a
--            ritual waiting at the time, or none (`RDZ drift`) when no ritual is waiting.
--
-- Plus one `RDZ navgroups` line per mission: whether RDZ's rebuilt nav groups map onto the route the
-- way the server's do (solo play), or only that they built (live).
--
-- The trigger moment is the game's own: _setup_progress_bar sends rpc_start_boss_encounter to every
-- client on the first tick the ritual has a speed, which is when it starts ticking, unless a mission event
-- is running. The passive action returns before the bar code while any terror event is active, so a ritual
-- that gets its speed during an event shows no bar until the event ends. When the banner had already shown
-- ticking for a while before the bar, the verdict says so rather than reading the late bar as a late
-- trigger.
local BAR_HELD_NOTE = 3

local TriggerLog = {}

local STAGE_RANK = { approach = 1, ticking = 2, speedup = 3 }
local STAGE_BY_RANK = { "approach", "ticking", "speedup" }

-- _check_damage: any living ritualist at or below 95% health sends the ritual to full speed.
local DAMAGE_TRIGGER_PCT = 95

-- Ritualists come from Detection.ritualist_health, the same tracking the banner's damage check uses.

-- Fill speed. The game adds dt * (0.1 per chanting ritualist) to the ritual's timer at full speed and
-- a ninth of that at half speed (half_time_multiplier = 9), against a total of 21 to 39 seconds
-- depending on difficulty. Per chanting ritualist that is 0.26 to 0.48 %/s at full speed and 0.03 to
-- 0.05 %/s at half, so 0.12 splits them with room on both sides at every difficulty. The count here is
-- living ritualists, which can include a staggered one the game is not counting that moment, so the
-- rate per ritualist reads a little low, never high. Raw numbers are logged beside the verdict.
local FULL_PER_RITUALIST = 0.12
local PAUSED_PER_RITUALIST = 0.01
local FILL_WINDOW = 2

-- A miss this close to a wire or the proximity radius is timing or position sync between the server
-- and this client, not a model error.
local NEAR_MISS = 5
local HEIGHT_SLACK = 2

-- A nav group edge. The nav-group number moves in steps: each group credits only its own stretch of route,
-- so a player standing at the end of one stretch reads as its end until they cross into the next group,
-- then jumps (5 to 10m in the logs so far). Online the server sees that crossing a moment before this
-- client does. A player whose nearest point is past the far wire while their group stops no more than
-- EDGE_GAP short of it is that case. A bigger gap is something else (see the drift line in solo play).
local EDGE_GAP = 15

-- One refresh of movement, the slack for "RDZ agreed with the game".
local AGREE_SLACK = 1

-- records[unit] = per-ritual state for this mission. Cleared by teardown when gameplay ends, not by the
-- mod's general teardown, which runs on every tick with no ritual alive.
local records = {}
local count = 0

-- Drift, solo play only. The server's progress is readable there (PathModel.server_ahead), so RDZ's own
-- number can be checked against it on every refresh, not just at the trigger. One refresh of lag is
-- normal (the server updates every frame, RDZ every 0.2s, and a nav group change moves the number
-- several metres at once), so a line needs DRIFT_MIN for DRIFT_HOLD. Written after a cm_archives run
-- (2026-10-04) where RDZ's number sat at 107.0 for 4.7s while the server's walked from 107 to 127.6.
local DRIFT_MIN = 3
local DRIFT_HOLD = 0.5
local DRIFT_MAX_LINES = 20
local drift = {}
local drift_lines = 0
local groups_logged = false

local function now()
	local time = Managers.time
	if not (time and time.time) then
		return 0
	end
	local ok, t = pcall(time.time, time, "gameplay")
	if ok and type(t) == "number" then
		return t
	end
	return 0
end

-- Every line this mod logs goes through here, with each percent sign spelled out; RitualDangerZones.lua
-- uses it too (loaded from there before any line is logged). DMF hands a log line to the game's print, and
-- with DMF's "Output Logs to Developer Console" option on (new in DMF, 2026-08-19) that print is the game's own
-- Log._default_print, which runs string.format over the whole line again. A "%" in it then throws inside
-- mod.update, DMF's report of that error carries the "%" too, and the next format, outside every pcall,
-- closes the game. Seen 2026-10-11: 1.4.0's "lowest 100%" at the first ritual. Writing "%%" instead
-- would print doubled on every setup without the console.
function mod.log_text(text)
	return (string.gsub(tostring(text), "%%", " pct"))
end

-- The finished line goes in as an argument to "%s". DMF runs string.format on mod:info's first
-- parameter, and these lines are full of percent signs (ritualist health, fill rate), so passing the
-- line itself dropped every one of them in the first test2 run. See report() in RitualDangerZones.lua.
local function info(line)
	mod:info("%s", mod.log_text(line))
end

local function log(rec, text)
	info(string.format("RDZ ritual #%d %s", rec.n, text))
end

-- A drift line carries the ritual waiting when it started, or none.
local function log_drift(rec, text)
	if rec then
		log(rec, text)
	else
		info("RDZ " .. text)
	end
end

local function num(n)
	return n and string.format("%.1f", n) or "nil"
end

local function signed(n)
	return n and string.format("%+.1f", n) or "nil"
end

local function record(unit)
	local rec = records[unit]
	if not rec then
		count = count + 1
		rec = { n = count, rank = 0, samples = {} }
		records[unit] = rec
	end
	return rec
end

local function local_player_unit()
	local players = Managers.player
	local player = players and players.local_player and players:local_player(1)
	return player and player.player_unit
end

-- Nearest eligible player to the ritual, two ways: inside the game's 4m height window (what the
-- proximity trigger uses) and at any height (to spot a trigger the height window explains).
local function nearest_players(unit, PathModel)
	local ritual = Detection.get_unit_position(unit)
	local players = Managers.player and Managers.player:players()
	if not (ritual and players) then
		return nil
	end
	local rx, ry, rz = Vector3.x(ritual), Vector3.y(ritual), Vector3.z(ritual)
	local me = local_player_unit()
	local out = {}
	for _, player in pairs(players) do
		local player_unit = player.player_unit
		if player_unit and Unit.alive(player_unit) and not PathModel.is_hogtied(player_unit) then
			local p = Detection.get_unit_position(player_unit)
			if p then
				local dx, dy, dz = Vector3.x(p) - rx, Vector3.y(p) - ry, Vector3.z(p) - rz
				local flat = math.sqrt(dx * dx + dy * dy)
				local who = (player_unit == me) and "you" or "teammate"
				if math.abs(dz) <= 4 and (not out.near or flat < out.near) then
					out.near, out.near_who = flat, who
				end
				if not out.any or flat < out.any then
					out.any, out.any_dz, out.any_who = flat, dz, who
				end
			end
		end
	end
	return out
end

-- Every player's route position for the TRIGGER line: the raw projection, how far they stand from
-- it, and the progress RDZ credited them, shown only when it differs (track() refused the projection
-- because they were too far off the route). Hogtied players are listed but never count.
local function describe_players(PathModel)
	local rows = PathModel.player_rows and PathModel.player_rows() or {}
	local me = local_player_unit()
	local parts = {}
	for i = 1, #rows do
		local row = rows[i]
		local text = string.format("%s %s (off %s", row.unit == me and "you" or "mate", num(row.projected), num(row.offset))
		if row.exact then
			text = text .. ", group " .. num(row.exact)
		end
		local live = row.exact or row.projected
		if row.credited and (not live or math.abs(row.credited - live) > 0.5) then
			text = text .. ", credited " .. num(row.credited)
		elseif not row.credited then
			text = text .. ", credited nil"
		end
		if row.hogtied then
			text = text .. ", hogtied"
		end
		parts[#parts + 1] = text .. ")"
	end
	return #parts > 0 and table.concat(parts, "; ") or "none"
end

-- Everything RDZ knows about one ritual right now, for the seen, banner and TRIGGER lines.
local function snapshot(unit, PathModel)
	local s = {}
	s.far, s.close = PathModel.offsets()
	s.far, s.close = s.far or 30, s.close or 15
	s.D = PathModel.ritual_distance(unit)
	s.wires = PathModel.wires(unit)
	s.ahead = PathModel.ahead_distance()
	if s.wires and s.ahead then
		s.far_margin = s.ahead - s.wires.far
		s.close_margin = s.ahead - s.wires.close
	end
	s.players = nearest_players(unit, PathModel) or {}
	s.lowest, s.alive = Detection.ritualist_health(unit)
	s.safe = PathModel.in_safe_zone()
	s.server = PathModel.server_ahead and PathModel.server_ahead()
	if s.wires and s.server then
		s.server_margin = s.server - s.wires.far
	end
	-- Live projections at this instant, which can be up to one refresh ahead of the credited `ahead`.
	-- Split by the 20m off-route rule: `live` is the furthest player the rule would credit, `offroute` the
	-- furthest it refuses. The second is the open question about that rule.
	local limit = PathModel.ON_PATH_MAX_OFFSET or 20
	local rows = PathModel.player_rows and PathModel.player_rows() or {}
	for i = 1, #rows do
		local row = rows[i]
		if not row.hogtied then
			if row.exact then
				-- The server's own method: credited outright, however far from the route.
				if not s.live or row.exact > s.live then
					s.live = row.exact
				end
				if s.wires and row.projected and row.projected >= s.wires.far - AGREE_SLACK
					and row.exact < s.wires.far - AGREE_SLACK and row.exact >= s.wires.far - EDGE_GAP then
					s.edge_count = (s.edge_count or 0) + 1
					if not s.edge or row.projected > s.edge.projected then
						s.edge = row
					end
				end
			elseif row.projected then
				if not row.offset or row.offset <= limit then
					if not s.live or row.projected > s.live then
						s.live = row.projected
					end
				elseif not s.offroute or row.projected > s.offroute.projected then
					s.offroute = row
				end
			end
		end
	end
	s.method, s.method_reason = "nearest", nil
	if PathModel.progress_method then
		s.method, s.method_reason = PathModel.progress_method()
	end
	if s.wires and s.live then
		s.live_margin = s.live - s.wires.far
	end
	return s
end

local function describe(s)
	local path
	if s.wires and s.ahead then
		path = string.format("path: ahead=%s far_wire=%s (%s) close_wire=%s (%s)",
			num(s.ahead), num(s.wires.far), signed(s.far_margin), num(s.wires.close), signed(s.close_margin))
		if s.server then
			path = path .. string.format(" server=%s (%s)", num(s.server), signed(s.server_margin))
		end
		if s.method == "groups" then
			path = path .. " [groups]"
		elseif s.method then
			path = path .. string.format(" [nearest: %s]", s.method_reason or "?")
		end
	else
		path = string.format("path: no data (D=%s ahead=%s)", num(s.D), num(s.ahead))
	end
	local p = s.players
	local near = p.near and string.format("near=%s %s", num(p.near), p.near_who) or "near=nobody on its floor"
	if p.any and p.any ~= p.near then
		near = near .. string.format(" (any height: %s %s, dz %s)", num(p.any), p.any_who, signed(p.any_dz))
	end
	local ritualists = s.lowest
		and string.format("ritualists %d alive, lowest %.0f%%", s.alive, s.lowest)
		or "ritualists none found"
	return string.format("%s | %s | %s%s", path, near, ritualists, s.safe and " | SAFE ZONE" or "")
end

-- Why the game started a ritual the banner had not warned about. Every cause that fits is listed,
-- since two can hold at once (a teammate near the wire while someone clips a ritualist).
--
-- unseen: RDZ had never found this daemonhost before the trigger. The game spawns a ritual when the
-- server counts the team 55m of route short of it (mutator_spawner, trigger_distance 55), which
-- normally leaves 25m before the 30m wire. A daemonhost that turns up with the team already past the
-- wire triggers on its first tick, and no client can warn about a unit that does not exist yet.
local function miss_causes(s, unseen)
	local causes = {}
	if unseen then
		causes[#causes + 1] = "daemonhost not seen before the trigger (it appeared with the team already in range)"
	end
	if s.lowest and s.lowest <= DAMAGE_TRIGGER_PCT then
		causes[#causes + 1] = string.format("ritualist damage (lowest %.0f%%, the game goes full speed at 95%%)", s.lowest)
	end
	-- Ground truth, solo play only: the server's own progress against the far wire.
	if s.server_margin then
		if s.server_margin >= 0 then
			causes[#causes + 1] = string.format("SERVER: path half, its progress %.1f is %.1fm past the far wire", s.server, s.server_margin)
		else
			causes[#causes + 1] = string.format("SERVER: not the path half, its progress %.1f is %.1fm short", s.server, -s.server_margin)
		end
	end
	if s.offroute and s.wires and s.offroute.projected >= s.wires.far - NEAR_MISS then
		causes[#causes + 1] = string.format(
			"off-route: a player projects to %.1f (%+.1f against the far wire) but stands %.1fm from the route, so the 20m rule held them at %s",
			s.offroute.projected, s.offroute.projected - s.wires.far, s.offroute.offset or 0, num(s.offroute.credited))
	end
	-- Past the wire by our own numbers means RDZ agreed; the banner just had not refreshed (or the unit
	-- was unseen). Short of it by a little means the server counted the team further along than we did.
	if s.far_margin and s.far_margin >= 0 then
		causes[#causes + 1] = string.format("path, ours %.1fm past the far wire too", s.far_margin)
	elseif s.far_margin and s.far_margin > -NEAR_MISS then
		causes[#causes + 1] = string.format("path, ours %.1fm short of the far wire (server progress ahead of ours)", -s.far_margin)
	end
	if s.edge then
		local whose = s.edge_count > 1
			and string.format("%d players' nearest points are past the far wire (furthest %.1f) but their nav groups stop",
				s.edge_count, s.edge.projected)
			or string.format("a player's nearest point is past the far wire (%.1f) but their nav group stops", s.edge.projected)
		causes[#causes + 1] = string.format(
			"group edge: %s at %.1f, so the server likely moved them into the next group a moment before this client did",
			whose, s.edge.exact)
	end
	local p = s.players
	if p.near and p.near <= s.far then
		causes[#causes + 1] = string.format("proximity, %s %.1fm away, inside %dm by ours too", p.near_who, p.near, s.far)
	elseif p.near and p.near - s.far <= NEAR_MISS then
		causes[#causes + 1] = string.format("proximity, %s %.1fm outside %dm", p.near_who, p.near - s.far, s.far)
	end
	-- The game's 4m height window is strict, so only a player just outside it is a plausible cause: the
	-- server's copy of their position and this client's can differ by that much. Further out is noise.
	local dz = math.abs(p.any_dz or 0)
	if p.any and p.any <= s.far + NEAR_MISS and dz > 4 and dz <= 4 + HEIGHT_SLACK then
		causes[#causes + 1] = string.format("proximity just outside the 4m height window (%s %.1fm flat, dz %+.1f)",
			p.any_who, p.any, p.any_dz)
	end
	if s.safe then
		causes[#causes + 1] = "RDZ still read the safe zone"
	end
	if #causes == 0 then
		causes[1] = "unexplained"
	end
	return table.concat(causes, "; ")
end

-- Whether RDZ's own numbers, at the trigger, say the game should have started the ritual: past the far
-- wire, inside the far radius, or a wounded ritualist. AGREE_SLACK allows one refresh of movement.
local function agrees(s)
	if s.far_margin and s.far_margin >= -AGREE_SLACK then
		return true
	end
	if s.live_margin and s.live_margin >= -AGREE_SLACK then
		return true
	end
	if s.players.near and s.players.near <= s.far + AGREE_SLACK then
		return true
	end
	return s.lowest ~= nil and s.lowest <= DAMAGE_TRIGGER_PCT
end

local function banner_enabled()
	local v = mod:get("warning_enabled")
	return v == nil or v == true
end

-- Called by Warning.sync every refresh with the stage the banner shows after its latch. source is the
-- input that produced the stage this refresh: geometry (path or proximity), fallback (no main path, so
-- proximity alone) or fill (the ritual was seen filling with no wire or radius crossed).
function TriggerLog.observe(unit, stage, source)
	local rank = STAGE_RANK[stage]
	if not rank then
		return
	end
	local rec = record(unit)
	if rank <= rec.rank then
		return
	end
	rec.rank = rank
	local t = now()
	rec.amber_t = rec.amber_t or t
	if rank >= STAGE_RANK.ticking then
		rec.ticking_t = rec.ticking_t or t
	end
	local PathModel = modules.PathModel
	local after = rec.trigger_t and string.format(" (%.1fs after the game's trigger)", t - rec.trigger_t) or ""
	local detail = PathModel and describe(snapshot(unit, PathModel)) or ""
	log(rec, string.format("banner %s from %s%s | %s", stage, source or "?", after, detail))
end

function TriggerLog.on_trigger(unit)
	local unseen = records[unit] == nil
	local rec = record(unit)
	if rec.trigger_t then
		return
	end
	local t = now()
	rec.trigger_t = t
	-- A daemonhost first seen at the trigger has never been searched; look now, not in a second.
	Detection.ritualists_for(unit, true)
	local PathModel = modules.PathModel
	if not PathModel then
		log(rec, "TRIGGER (no path model loaded)")
		return
	end
	local s = snapshot(unit, PathModel)
	local banner, verdict
	if not banner_enabled() then
		banner, verdict = "banner off in Mod Options", "not graded"
	elseif rec.amber_t then
		-- Approach counts as warned when RDZ's own numbers had reached the trigger too: the game starts
		-- the ritual the moment a wire or radius is crossed, and RDZ's ticking follows one refresh plus
		-- network lag later, so approach is what an on-time warning shows at this instant. When RDZ's
		-- numbers were still well short, the amber was luck (approach starts 10m early), so say so: that
		-- is a model miss even though the player was warned.
		banner = string.format("banner %s, amber %.1fs before", STAGE_BY_RANK[rec.rank], t - rec.amber_t)
		if rec.rank >= STAGE_RANK.ticking or agrees(s) then
			verdict = "warned"
		else
			verdict = "warned by approach only, RDZ's numbers had not reached it: " .. miss_causes(s, unseen)
		end
	else
		banner = "banner none"
		verdict = "MISSED, " .. miss_causes(s, unseen)
	end
	-- A bar held back by a mission event: the banner had read ticking or higher for a while already.
	if rec.ticking_t and t - rec.ticking_t >= BAR_HELD_NOTE then
		verdict = verdict .. string.format("; the banner had shown ticking for %.1fs, so a mission event may have held the bar back (the game pauses every ritual while one runs)",
			t - rec.ticking_t)
	end
	-- Solo play: RDZ's number had been off the server's for a while, so it was stale, not one refresh late.
	if drift.start and t - drift.start >= DRIFT_HOLD and s.ahead and s.server then
		local diff = s.ahead - s.server
		verdict = verdict .. string.format("; RDZ's progress was %.1fm %s the server's, more than %dm off for %.1fs",
			math.abs(diff), diff < 0 and "behind" or "ahead of", DRIFT_MIN, t - drift.start)
	end
	log(rec, string.format("TRIGGER: %s | %s | players: %s | verdict: %s", banner, describe(s),
		describe_players(PathModel), verdict))
end

function TriggerLog.on_end(unit)
	local rec = records[unit]
	if not rec or rec.ended then
		return
	end
	rec.ended = true
	local pct = Detection.health_percent(unit)
	local _, alive = Detection.ritualist_health(unit)
	local since = rec.trigger_t and string.format("trigger+%.1fs", now() - rec.trigger_t) or "no trigger seen"
	log(rec, string.format("over at %s: fill %s%%, ritualists alive %d", since, pct and string.format("%.0f", pct) or "?", alive))
end

-- Fill speed from the daemonhost's health, which the game drives as the ritual's progress bar. Starts
-- only once the bar has visibly dropped: the trigger slams the daemonhost to 1 HP, and a sample taken
-- before that lands reads a full bar and would pass for a huge negative rate.
local function sample_fill(unit, rec, t)
	local pct = Detection.health_percent(unit)
	if not pct then
		return
	end
	if not rec.fill_live then
		if pct >= 99 then
			return
		end
		rec.fill_live = true
	end
	-- A finished ritual sits at a full bar, which would read as a stall. Stop measuring there.
	if pct >= 99.5 then
		return
	end
	local samples = rec.samples
	samples[#samples + 1] = { t = t, pct = pct }
	while #samples > 2 and t - samples[1].t > FILL_WINDOW do
		table.remove(samples, 1)
	end
	local first = samples[1]
	local span = t - first.t
	if span < FILL_WINDOW * 0.75 then
		return
	end
	local rate = (pct - first.pct) / span
	local _, alive = Detection.ritualist_health(unit)
	-- Every ritualist dead means the game is about to end the ritual; the rate here is just the last
	-- samples draining out of the window, and logging it read as a fourth speed.
	if alive == 0 then
		return
	end
	local per = rate / alive
	local speed
	if per < PAUSED_PER_RITUALIST then
		speed = "PAUSED"
	elseif per < FULL_PER_RITUALIST then
		speed = "HALF"
	else
		speed = "FULL"
	end
	if speed == rec.speed then
		return
	end
	rec.speed = speed
	log(rec, string.format("fill %s at trigger+%.1fs: %.2f%%/s from %d ritualists (%s each), fill %.0f%% | banner %s",
		speed, t - (rec.trigger_t or t), rate, alive, string.format("%.3f", per), pct,
		STAGE_BY_RANK[rec.rank] or "none"))
end

-- The earliest ritual seen and not yet triggered, whose number a drift line carries.
local function pending_record()
	local best = nil
	for unit, rec in pairs(records) do
		if rec.seen_logged and not rec.trigger_t and Unit.alive(unit) and (not best or rec.n < best.n) then
			best = rec
		end
	end
	return best
end

local function who(unit)
	if not unit then
		return "unknown"
	end
	return unit == local_player_unit() and "you" or "mate"
end

-- Solo play only: RDZ's team progress against the server's, every refresh, for the whole mission. An
-- episode is logged once it has lasted DRIFT_HOLD and gets an `over` line when it closes. test7 only
-- watched while a ritual was waiting, which missed the stretch where the number had frozen before.
local function update_drift(PathModel, t)
	local server, server_unit = nil, nil
	if PathModel.server_ahead then
		server, server_unit = PathModel.server_ahead()
	end
	local ours = PathModel.ahead_distance()
	local diff = (server and ours) and (ours - server) or nil
	if not diff or math.abs(diff) <= DRIFT_MIN then
		if drift.logged then
			log_drift(drift.rec, string.format("drift over after %.1fs, worst %+.1fm%s", t - drift.start, drift.worst,
				diff and "" or " (no server reading)"))
		end
		if drift.start then
			drift = {}
		end
		return
	end
	if not drift.start then
		drift.start, drift.rec, drift.worst = t, pending_record(), diff
	end
	if math.abs(diff) > math.abs(drift.worst) then
		drift.worst = diff
	end
	if drift.logged or drift.skipped or t - drift.start < DRIFT_HOLD then
		return
	end
	drift_lines = drift_lines + 1
	if drift_lines > DRIFT_MAX_LINES then
		drift.skipped = true
		if drift_lines == DRIFT_MAX_LINES + 1 then
			log_drift(drift.rec, string.format("drift: more than %d episodes this mission, the rest are not logged", DRIFT_MAX_LINES))
		end
		return
	end
	drift.logged = true
	local detail = string.format("server's ahead %s: %s", who(server_unit), PathModel.drift_detail(server_unit))
	local our_unit = PathModel.ahead_player_unit and PathModel.ahead_player_unit()
	if our_unit and our_unit ~= server_unit then
		detail = detail .. string.format(" || RDZ's ahead %s: %s", who(our_unit), PathModel.drift_detail(our_unit))
	end
	log_drift(drift.rec, string.format("drift: RDZ %s, server %s (%s) for %.1fs | %s", num(ours), num(server), signed(diff),
		t - drift.start, detail))
end

-- Every refresh, after PathModel.track() and before the ritual scan, so it also runs with no daemonhost
-- alive: the once-per-mission nav-group line, and drift.
function TriggerLog.tick()
	local PathModel = modules.PathModel
	if not PathModel then
		return
	end
	if not groups_logged and PathModel.compare_nav_groups then
		local text = PathModel.compare_nav_groups()
		if text then
			groups_logged = true
			info("RDZ navgroups: " .. text)
		end
	end
	if PathModel.drift_detail then
		update_drift(PathModel, now())
	end
end

-- Once per refresh, after Warning.sync, for every live daemonhost.
function TriggerLog.update(units)
	local PathModel = modules.PathModel
	if not PathModel then
		return
	end
	local t = now()
	for i = 1, #units do
		local unit = units[i]
		local rec = record(unit)

		if not rec.seen_logged then
			rec.seen_logged = true
			local position = Detection.get_unit_position(unit)
			local old3d = position and PathModel.travel_distance(position)
			local after = rec.trigger_t and string.format(" (%.1fs after the game's trigger)", t - rec.trigger_t) or ""
			log(rec, string.format("seen%s: D=%s (old3d=%s) | %s", after, num(PathModel.ritual_distance(unit)), num(old3d),
				describe(snapshot(unit, PathModel))))
		end

		if not rec.hit_logged then
			local lowest = Detection.ritualist_health(unit)
			if lowest and lowest <= DAMAGE_TRIGGER_PCT then
				rec.hit_logged = true
				local when = rec.trigger_t and string.format("trigger+%.1fs", t - rec.trigger_t) or "before the trigger"
				log(rec, string.format("hit: a ritualist is at %.0f%% (%s), which sends the game to full speed | banner %s",
					lowest, when, STAGE_BY_RANK[rec.rank] or "none"))
			end
		end

		if rec.trigger_t and not rec.ended then
			sample_fill(unit, rec, t)
		end
	end
end

function TriggerLog.teardown()
	records = {}
	count = 0
	drift = {}
	drift_lines = 0
	groups_logged = false
end

modules.TriggerLog = TriggerLog
return TriggerLog
