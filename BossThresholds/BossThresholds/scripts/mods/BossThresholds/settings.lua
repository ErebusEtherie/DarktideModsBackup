local mod = get_mod("BossThresholds")
local modules = mod:persistent_table("BossThresholds_modules")

-- Every setting, read live with its default, so a change in the options menu applies on the next tick and
-- an install that never saved a value still behaves. Defaults are the spec's (Phase 1 decisions).
local Settings = {}

local LAYER_DEFAULT = { monster = true, patrol = true, witch = false, twins = true }

-- r, g, b, a in 0 to 100. Red for a monster, orange for a patrol, purple for a daemonhost, teal for the twins.
local RGBA_DEFAULT = {
	monster = { 100, 15, 15, 40 },
	patrol = { 100, 55, 0, 40 },
	witch = { 70, 20, 100, 40 },
	twins = { 0, 75, 75, 40 },
}

local DRAW_DISTANCE_DEFAULT = 150
local BAR_LENGTH_DEFAULT = 6
local DEPTH_DEFAULT = 0.6

local function get(setting_id)
	local ok, value = pcall(mod.get, mod, setting_id)
	if ok then
		return value
	end
	return nil
end

-- DMF does not clamp a slider to its declared range minimum, so a saved 0 (which would collapse a decal
-- or hide every line) reads as the default.
local function positive(setting_id, default)
	local value = get(setting_id)
	if type(value) == "number" and value > 0 then
		return value
	end
	return default
end

-- Captain chances ride on the monster labels, so a captain row is drawn when the monster layer is on and
-- captain chances are not switched off. It has no layer or colour of its own.
function Settings.layer_enabled(kind)
	if kind == "captain" then
		return Settings.layer_enabled("monster") and Settings.captain_chances()
	end
	local value = get("layer_" .. tostring(kind))
	if value == nil then
		return LAYER_DEFAULT[kind] == true
	end
	return value and true or false
end

function Settings.rgba(kind)
	if kind == "captain" then
		kind = "monster"
	end
	local default = RGBA_DEFAULT[kind] or RGBA_DEFAULT.monster
	local channels = { "r", "g", "b", "a" }
	local out = {}
	for i = 1, 4 do
		local value = get("color_" .. tostring(kind) .. "_" .. channels[i])
		if type(value) ~= "number" then
			value = default[i]
		end
		out[i] = value / 100
	end
	return out[1], out[2], out[3], out[4]
end

function Settings.label_scope()
	if get("label_scope") == "all" then
		return "all"
	end
	return "next"
end

function Settings.draw_distance()
	return positive("draw_distance", DRAW_DISTANCE_DEFAULT)
end

function Settings.bar_length()
	return positive("bar_length", BAR_LENGTH_DEFAULT)
end

function Settings.depth()
	return positive("projection_depth", DEPTH_DEFAULT)
end

-- Off by default since 0.1.0; BossThresholds.lua migrates installs that ran a test build.
function Settings.debug_log()
	local value = get("debug_log")
	if value == nil then
		return false
	end
	return value and true or false
end

-- On by default: the chance of a captain on a monster label.
function Settings.captain_chances()
	local value = get("captain_chances")
	if value == nil then
		return true
	end
	return value and true or false
end

-- On by default: labels stay visible behind walls.
function Settings.labels_through_walls()
	local value = get("labels_through_walls")
	if value == nil then
		return true
	end
	return value and true or false
end

-- How opaque the chance labels are, 0.1 to 1 (100 by default). A label can sit over enemies the player is
-- tracking, so it can be faded (asked for on the Nexus page, 2026-11-04). DMF does not clamp a slider to its
-- range minimum, so a saved value below 10 reads as 10 and a label never vanishes outright.
function Settings.label_opacity()
	local value = get("label_opacity")
	if type(value) ~= "number" then
		value = 100
	end
	return math.min(100, math.max(10, value)) / 100
end

modules.Settings = Settings
return Settings
