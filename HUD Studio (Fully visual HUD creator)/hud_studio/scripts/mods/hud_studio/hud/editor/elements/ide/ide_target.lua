
local mod = get_mod("hud_studio")

if mod.ide_target_component then
	return mod.ide_target_component
end

local IdeTarget = {}

local CARRIER_LABEL = {
	visible = "Visible",
	script = "Script",
	scale = "Zoom",
	shift = "Offset",
	opacity = "Opacity",
	style = "Style",
}

local function pretty(name)
	return (tostring(name):gsub("_", " "):gsub("^%l", string.upper))
end

---@param target table   an IdeTarget / a script-index row's target
---@return IdeTargetDesc
function IdeTarget.describe(target)

	local carrier = (target.block_script and "script")
		or (target.block_scale and "scale")
		or (target.block_shift and "shift")
		or (target.block_opacity and "opacity")
		or ((target.block_visible or target.block_conditions) and "visible")
		or (target.style and "style")
		or tostring(target.field)
	local block_level = target.block_visible
		or target.block_conditions
		or target.block_script
		or target.block_scale
		or target.block_shift
		or target.block_opacity
		or false
	block_level = block_level and true or false

	local error_key = (block_level and carrier == "visible") and nil or carrier
	local rv = carrier
	local segments = { CARRIER_LABEL[carrier] or pretty(carrier) }

	if target.threshold_slot then

		rv = target.threshold_slot
		error_key = (error_key and error_key .. "/" or "") .. target.threshold_slot
		segments[#segments + 1] = "Thresholds"
		segments[#segments + 1] = pretty(target.threshold_slot)
	end

	if target.condition_slot then

		rv = "value"
		error_key = (error_key and error_key .. "/" or "") .. target.condition_slot
		local row_index, slot = tostring(target.condition_slot):match("^(%d+)%.(%w+)$")
		segments[#segments + 1] = "Conditions"
		segments[#segments + 1] = "Row " .. (row_index or "?")
		segments[#segments + 1] = pretty(slot or "?")
	end

	return {
		block_level = block_level,
		carrier = carrier,
		field = (not block_level) and not target.style and target.field or nil,
		threshold_slot = target.threshold_slot,
		condition_slot = target.condition_slot,
		rv = rv,
		error_key = error_key,

		fn = (carrier == "script" and block_level) and "block_script" or (rv .. "_func"),
		segments = segments,
		path = table.concat(segments, " > "),
	}
end

mod.ide_target_component = IdeTarget

return IdeTarget
