
local mod = get_mod("hud_studio")

if mod.hud_studio_eye_toggle_component then
	return mod.hud_studio_eye_toggle_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
local CursorState = mod:core(mod.hud_studio_cursor_state, "hud/editor/input/cursor_state")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local EditorIcons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")

local TINT = {
	NORMAL = { 195, 255, 255, 255 },
	RED = { 255, 255, 90, 90 },
	ORANGE = C.COLOR.FORCE_HIDDEN,
	BLUE = { 255, 100, 255, 255 },
	GREEN = { 255, 150, 255, 180 },
}

local GEO = {
	SIZE = 18, 
	RIGHT_PAD = 8, 
}

local EyeToggle = {}

EyeToggle.TINT = TINT
EyeToggle.SIZE = GEO.SIZE
EyeToggle.RIGHT_PAD = GEO.RIGHT_PAD

function EyeToggle.rect(x, row_y, w, row_h)
	local size = GEO.SIZE
	return {
		x = x + w - size - GEO.RIGHT_PAD,
		y = row_y + math.floor((row_h - size) / 2),
		w = size,
		h = size,
	}
end

local DYNAMIC_ID = "visibility_eye_dynamic_tooltip"
---@type TooltipSpec
local DYNAMIC_TOOLTIP = { id = DYNAMIC_ID }
---@type TooltipSpec
local FORCE_SHOWN_TOOLTIP = { id = DYNAMIC_ID, is_on = true, chip_id = "tooltip_chip_force_shown" }
---@type TooltipSpec
local FORCE_HIDDEN_TOOLTIP = { id = DYNAMIC_ID, is_on = false, chip_id = "tooltip_chip_force_hidden" }

---@return string | TooltipSpec
local function tooltip_label(dynamic, on, is_block, state, override)

	if override then
		return type(override) == "function" and override(on) or override
	end
	if dynamic then

		if state == "off" then
			return FORCE_HIDDEN_TOOLTIP
		elseif state == "on" then
			return FORCE_SHOWN_TOOLTIP
		end
		return DYNAMIC_TOOLTIP
	end
	if on then
		return is_block and Tooltip.loc("visibility_eye_tooltip_hide_block")
			or Tooltip.loc("visibility_eye_tooltip_hide_node")
	end
	return is_block and Tooltip.loc("visibility_eye_tooltip_show_block")
		or Tooltip.loc("visibility_eye_tooltip_show_node")
end

function EyeToggle.draw(d, id, rect, z, opts)

	local computed = opts.dynamic and true or false

	local state = computed and (opts.state or "auto") or nil
	local overridden = state == "on" or state == "off"
	local on = overridden and (state == "on") or (opts.on and true or false)

	local hovered, clicked = CursorState.test(d, id, rect.x, rect.y, rect.w, rect.h, z)

	if opts.error then
		EditorIcons.draw_eye_script_error_icon(d, rect.x, rect.y, z, rect.w, rect.h, TINT.RED)
	elseif computed and not overridden then
		EditorIcons.draw_eye_dynamic_icon(d, rect.x, rect.y, z, rect.w, rect.h, TINT.BLUE)
	elseif overridden and on then
		EditorIcons.draw_eye_force_visible_icon(d, rect.x, rect.y, z, rect.w, rect.h, TINT.GREEN)
	elseif overridden then
		EditorIcons.draw_eye_force_hidden_icon(d, rect.x, rect.y, z, rect.w, rect.h, TINT.ORANGE)
	elseif on then
		EditorIcons.draw_eye_visible_icon(d, rect.x, rect.y, z, rect.w, rect.h, TINT.NORMAL)
	else
		EditorIcons.draw_eye_hidden_icon(d, rect.x, rect.y, z, rect.w, rect.h, TINT.NORMAL)
	end

	if hovered then

		if opts.error then
			Tooltip.draw(d, opts.error, false, true)
		else
			Tooltip.draw(d, tooltip_label(computed, on, opts.is_block, state, opts.tooltip))
		end
	end

	if clicked then
		if computed then
			if opts.on_set_state then
				opts.on_set_state(Visibility.next_eye_state(state, true))
			end
		elseif opts.on_toggle then
			opts.on_toggle(not on)
		end
	end
end

mod.hud_studio_eye_toggle_component = EyeToggle

return EyeToggle
