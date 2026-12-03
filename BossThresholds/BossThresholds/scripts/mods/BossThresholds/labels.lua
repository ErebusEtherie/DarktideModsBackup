local mod = get_mod("BossThresholds")
local modules = mod:persistent_table("BossThresholds_modules")

-- A world marker with the live chance at the lines that matter: by default the next line of each section,
-- optionally every drawn line. Markers sit at a fixed route position (add_world_marker_position), and their
-- text changes through the shared data table, so a chance that climbs never re-adds a marker.
local Labels = {}

local TEMPLATE = mod:io_dofile("BossThresholds/scripts/mods/BossThresholds/BossThresholds_label")
modules.LabelTemplate = TEMPLATE

local NAME_KEY = {
	monster = "label_monster",
	patrol = "label_patrol",
	witch = "label_witch",
	twins = "label_twins",
	captain = "label_captain",
}
local CERTAIN_AT = 0.995
local CAPTAIN_SHOWN_AT = 0.005 -- a captain part that would read 0% is not shown

local markers = {} -- row id -> { id = marker id or nil, data, removed }

-- The template goes into the live HUD element's table on init, and again right before the game looks a
-- template up by type, so an add can never find it missing (a missing template crashes table.clone in
-- _template_by_type). RitualDangerZones also injects on every HUD update; that adds a hook to every frame
-- for nothing, since the template is only ever read through _template_by_type.
local function inject(hud)
	local templates = hud and hud._marker_templates
	if templates and templates[TEMPLATE.name] ~= TEMPLATE then
		templates[TEMPLATE.name] = TEMPLATE
	end
end

mod:hook_require("scripts/ui/hud/elements/world_markers/hud_element_world_markers", function(HudElementWorldMarkers)
	if not modules.Log.first_hook(HudElementWorldMarkers) then
		return
	end
	mod:hook_safe(HudElementWorldMarkers, "init", function(self)
		pcall(inject, self)
		-- A new HUD element has no markers. The player HUD is destroyed on death and rebuilt on respawn
		-- (HudElementWorldMarkers.destroy unregisters every marker), and an add sent before the first one
		-- exists goes nowhere with no callback. Forgetting every entry makes the next sync add them again.
		markers = {}
	end)
	mod:hook(HudElementWorldMarkers, "_template_by_type", function(func, self, marker_type, clone)
		if marker_type == TEMPLATE.name then
			pcall(inject, self)
		end
		return func(self, marker_type, clone)
	end)
	-- The game's raycast callback calls ANY non-nil hits a hit for a marker without a unit, which ours are,
	-- and a clear ray may come back as an empty table. For our markers only, read the hit count instead;
	-- every other marker goes to the original untouched. The HUD's raycast object is in "all" mode, whose
	-- callback also gets num_hits, and the game's other "all" user (chunk_lod_manager.lua) reads only that:
	-- the hits table can be a reused buffer holding more entries than this ray hit.
	mod:hook(HudElementWorldMarkers, "_async_raycast_result_cb", function(func, self, id, data, hits, num_hits, ...)
		local marker = type(data) == "table" and data[1] or nil
		if type(marker) ~= "table" or marker.type ~= TEMPLATE.name then
			return func(self, id, data, hits, num_hits, ...)
		end
		if self.destroyed then
			return
		end
		local count = 0
		if type(num_hits) == "number" then
			count = num_hits
		elseif type(hits) == "table" then
			count = #hits
		end
		marker.raycast_result = count > 0
		marker.raycast_frame_count = 0
	end)
end)

-- One "<Name> N%" part, or "<Name> certain" at CERTAIN_AT and up.
local function part(kind, chance)
	local name = mod:localize(NAME_KEY[kind] or "label_monster")
	if chance >= CERTAIN_AT then
		return name .. " " .. mod:localize("label_certain")
	end
	return string.format("%s %d%%", name, math.floor(chance * 100 + 0.5))
end

-- A monster row carries two events: the monster itself and, when a captain mutator is active, the captain
-- that can spawn at the same point. Each is its own part, joined with " / ". The monster part is dropped once
-- the monster can no longer spawn there (monster_alive == false); the captain part when it is absent or small.
local function parts_text(row)
	if row.kind == "captain" then
		return part("captain", row.captain_chance or row.chance)
	end
	if row.kind ~= "monster" then
		return part(row.kind, row.chance)
	end
	local parts = {}
	if row.monster_alive ~= false then
		parts[#parts + 1] = part("monster", row.chance)
	end
	local captain_chance = row.captain_chance
	if captain_chance ~= nil and captain_chance >= CAPTAIN_SHOWN_AT then
		parts[#parts + 1] = part("captain", captain_chance)
	end
	if #parts == 0 then
		return part("monster", row.chance)
	end
	return table.concat(parts, " / ")
end

-- A passed line the game is holding a boss on (held), or a captain point still owed one (owed), says so:
-- "Monster certain (held)".
function Labels.text(row)
	local text = parts_text(row)
	if row.held or row.owed then
		return text .. " " .. mod:localize("label_held")
	end
	return text
end

local function color_for(kind)
	local r, g, b = modules.Settings.rgba(kind)
	-- The layer's colour sets the text colour; the label's own opacity setting sets its alpha (the layer's
	-- alpha channel is the bars' opacity).
	local alpha = math.floor(255 * modules.Settings.label_opacity() + 0.5)
	return { alpha, math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5) }
end

local MainPathQueries = nil
local function position_at(distance)
	if MainPathQueries == nil then
		local ok, m = pcall(require, "scripts/utilities/main_path_queries")
		MainPathQueries = ok and m or false
	end
	if not (MainPathQueries and MainPathQueries.is_main_path_registered) then
		return nil
	end
	-- Only while a main path is registered: with none (an expedition between locations) the engine
	-- query crashes the game outright, and pcall cannot catch it.
	local ok_registered, registered = pcall(MainPathQueries.is_main_path_registered)
	if not (ok_registered and registered) then
		return nil
	end
	local ok, position = pcall(MainPathQueries.position_from_distance, distance)
	return ok and position or nil
end

local function trigger(name, ...)
	local events = Managers.event
	if events then
		pcall(events.trigger, events, name, ...)
	end
end

-- The add callback can arrive after the row is already gone; the entry then removes itself on arrival.
local function remove(entry)
	if entry.id then
		trigger("remove_world_marker", entry.id)
		entry.id = nil
	else
		entry.removed = true
	end
end

-- In the "next" scope a held or owed line keeps its label too: it is passed, so it is no section's next
-- line, and it is the line a boss can still come from.
function Labels.sync(rows)
	local Settings = modules.Settings
	local every_line = Settings.label_scope() == "all"
	local through_walls = Settings.labels_through_walls()
	local keep = {}
	for i = 1, #rows do
		local row = rows[i]
		if Settings.layer_enabled(row.kind) and (every_line or row.next or row.held or row.owed) then
			local entry = markers[row.id]
			local text, color = Labels.text(row), color_for(row.kind)
			if entry then
				entry.data.text = text
				entry.data.color = color
				entry.data.through_walls = through_walls
				keep[row.id] = true
			else
				local position = position_at(row.line)
				if position then
					entry = { data = { text = text, color = color, through_walls = through_walls } }
					markers[row.id] = entry
					keep[row.id] = true
					trigger("add_world_marker_position", TEMPLATE.name, position, function(marker_id)
						if entry.removed then
							trigger("remove_world_marker", marker_id)
						else
							entry.id = marker_id
						end
					end, entry.data)
				end
			end
		end
	end
	for id, entry in pairs(markers) do
		if not keep[id] then
			remove(entry)
			markers[id] = nil
		end
	end
end

-- (asked, confirmed): labels the mod has asked the HUD for, and how many it has answered with a marker
-- id. A gap that stays open means the HUD never took the add.
function Labels.health()
	local asked, confirmed = 0, 0
	for _, entry in pairs(markers) do
		asked = asked + 1
		if entry.id then
			confirmed = confirmed + 1
		end
	end
	return asked, confirmed
end

function Labels.teardown()
	for _, entry in pairs(markers) do
		remove(entry)
	end
	markers = {}
end

modules.Labels = Labels
return Labels
