---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_dodges_fields then
	return mod.hud_studio_dodges_fields
end

local Dodges = mod:core(mod.hud_studio_player_dodges_read, "sources/player/reads/dodges_read")

local efficient_dodges = Dodges.efficient
local math_ceil = math.ceil
local math_clamp = math.clamp

---@class DodgesFields : FieldWriter
local DodgesFields = {}

---@param out table
local function write_defaults_local(out)
	out.dodges, out.dodges_clamped, out.dodges_max = 0, 0, 0
	out.dodge_refresh_percent, out.dodge_refresh_seconds = 100, 0
end

DodgesFields.write_defaults = write_defaults_local

---@param out table
---@param unit_data table
---@param weapon_extension table
---@param buff_extension table
function DodgesFields.write(out, unit_data, weapon_extension, buff_extension)
	local efficient_max, consecutive_used, refresh_seconds, refresh_span, refresh_held =
		efficient_dodges(unit_data, weapon_extension, buff_extension)

	if not efficient_max then
		return write_defaults_local(out)
	end

	if refresh_held then
		out.dodge_refresh_percent, out.dodge_refresh_seconds = 0, 0
	elseif refresh_span > 0 and refresh_seconds > 0 then
		out.dodge_refresh_percent = math_clamp((1 - refresh_seconds / refresh_span) * 100, 0, 100)
		out.dodge_refresh_seconds = refresh_seconds
	else
		out.dodge_refresh_percent, out.dodge_refresh_seconds = 100, 0
	end

	local dodges_max = math_ceil(efficient_max)
	local dodges = dodges_max - consecutive_used

	out.dodges = dodges
	out.dodges_max = dodges_max
	out.dodges_clamped = math_clamp(dodges, 0, dodges_max)
end

mod.hud_studio_dodges_fields = DodgesFields

return DodgesFields
