---@class mod
local mod = get_mod("hud_studio")

if mod.hud_studio_toughness_fields then
	return mod.hud_studio_toughness_fields
end

local UIHudSettings = mod:original_require("scripts/settings/ui/ui_hud_settings")

local math_floor, math_min = math.floor, math.min

local TOUGHNESS_COLOR = UIHudSettings.color_tint_6
local GOLDEN_TOUGHNESS_COLOR = UIHudSettings.color_tint_10

---@class ToughnessFields : FieldWriter
local ToughnessFields = {}

---@param out table
function ToughnessFields.write_defaults(out)

	out.has_golden_toughness = false
	out.toughness_color = TOUGHNESS_COLOR
	out.toughness_broken = true
	out.toughness = 0
	out.toughness_regular_max = 0
	out.toughness_regular = 0
	out.toughness_regular_percent = 0
	out.toughness_gold = 0
	out.toughness_percent = 0
end

---@param out table
---@param extension table   the unit's toughness_system
function ToughnessFields.write(out, extension)

	local blue_and_gold = extension:remaining_toughness() or 0 
	local blue_max = extension:max_toughness_visual() or 0 
	local toughness_broken = blue_and_gold <= 0
	local has_gold = not toughness_broken and math_floor(blue_and_gold - blue_max) > 0

	local blue = has_gold and blue_max or math_min(blue_and_gold, blue_max)
	out.toughness_broken = toughness_broken
	out.has_golden_toughness = has_gold
	out.toughness_color = has_gold and GOLDEN_TOUGHNESS_COLOR or TOUGHNESS_COLOR
	out.toughness = blue_and_gold
	out.toughness_regular_max = blue_max
	out.toughness_regular = blue
	local blue_percent = not toughness_broken and blue >= 1 and (blue / (blue_max or 1) * 100) or 0
	local gold = has_gold and (blue_and_gold - blue) or 0
	local gold_pct_rel_to_blue_max = not toughness_broken and gold >= 1 and (gold / (blue_max or 1) * 100) or 0

	out.toughness_regular_percent = blue_percent
	out.toughness_gold = gold
	out.toughness_percent = not toughness_broken and (blue_percent + gold_pct_rel_to_blue_max) or 0
end

mod.hud_studio_toughness_fields = ToughnessFields

return ToughnessFields
