
local mod = get_mod("hud_studio")

if mod.hud_studio_tooltip_component then
	return mod.hud_studio_tooltip_component
end

local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Chip = mod:core(mod.hud_studio_chip_component, "hud/editor/elements/chip/chip")

local TOOLTIP_Z = C.Z.TOOLTIP

local COLOR = {
	FILL = { 255, 34, 34, 34 },
	BORDER = { 255, 15, 15, 15 },
	RULE = { 255, 70, 70, 70 }, 
	TEXT = { 255, 232, 232, 232 },
	DETAILS = { 255, 176, 176, 176 },
	PROGRESS = { 255, 120, 120, 120 },
}
local TEXT_SIZE = 14
local DETAILS_TEXT_SIZE = TEXT_SIZE - 1
local PADDING_X = 8
local TITLE_PADDING_Y = 6 
local TITLE_FALLBACK_H = 26 
local PERF_GAP = 20 
local DETAILS_PADDING_BOTTOM = 10
local DETAILS_MAX_W = 400

local DETAILS_H_TRIM = 8
local DETAILS_LINE_GAP = 1 
local NOTE_GAP = 0 
local NOTE_LIFT = 3 
local NOTE_PADDING_BOTTOM = 0

local TREE_X = 10 
local TREE_ARM = 8
local TREE_TEXT_GAP = 4
local NOTE_INDENT = TREE_X + TREE_ARM + TREE_TEXT_GAP
local DETAILS_GAP = 10

local RULE_Y = 2 
local RULE_TRIM_RIGHT = 4
local CHIP_Y = 6 
local PROGRESS_H = 2
local PROGRESS_EASE_POWER = 4 
local CURSOR_OFFSET_X = 10 
local CURSOR_OFFSET_Y = 11

local SETTLE_SECONDS = 0.1
local ARM_SECONDS = 0.9
local STILL_TOLERANCE = 3 
local ARM_ZONE = 13 
local HOVER_GAP_SECONDS = 0.1

local SETTLING, ARMING, EXPANDED = 1, 2, 3

local _label = nil
local _last_seen = -math.huge
local _phase = SETTLING
local _phase_start = 0
local _anchor_x, _anchor_y = 0, 0
local _frozen_x, _frozen_y = nil, nil

local function settle(d, now)
	_phase = SETTLING
	_phase_start = now
	_anchor_x, _anchor_y = d.cx, d.cy
	_frozen_x, _frozen_y = nil, nil
end

local function dwell(d, label, speed)
	local settle_seconds, arm_seconds = SETTLE_SECONDS / speed, ARM_SECONDS / speed
	local now = d.t or 0

	if label ~= _label or now - _last_seen > HOVER_GAP_SECONDS then
		_label = label
		settle(d, now)
	end
	_last_seen = now

	if _phase == EXPANDED then
		return true, nil
	end

	local reach = (_phase == ARMING) and ARM_ZONE or STILL_TOLERANCE
	local elapsed = now - _phase_start

	if math.abs(d.cx - _anchor_x) > reach or math.abs(d.cy - _anchor_y) > reach then
		settle(d, now)
	elseif _phase == SETTLING and elapsed >= settle_seconds then
		_phase = ARMING
		_phase_start = now
		return false, 0
	elseif _phase == ARMING then
		if elapsed >= arm_seconds then
			_phase = EXPANDED
			return true, nil
		end
		return false, elapsed / arm_seconds
	end

	return false, nil
end

local _wrap_source, _wrap_scale = nil, nil
local _wrap_lines, _wrap_w, _wrap_h = nil, 0, 0

local function wrap_details(ui_renderer, text)
	local scale = ui_renderer and ui_renderer.scale
	if text ~= _wrap_source or scale ~= _wrap_scale then
		local lines, widest = {}, 0
		for hard_line in (text .. "\n"):gmatch("(.-)\n") do
			for _, line in ipairs(TextMetrics.wrap_words(ui_renderer, hard_line, DETAILS_MAX_W)) do
				lines[#lines + 1] = line
				widest = math.max(widest, TextMetrics.measure(ui_renderer, line))
			end
		end
		local _, block_h = TextMetrics.measure(ui_renderer, table.concat(lines, "\n"), true)
		_wrap_source, _wrap_scale = text, scale
		_wrap_lines, _wrap_w = lines, widest
		_wrap_h = (block_h or (DETAILS_TEXT_SIZE * #lines)) - DETAILS_H_TRIM + (#lines - 1) * DETAILS_LINE_GAP
	end
	return _wrap_lines, _wrap_w, _wrap_h
end

local Tooltip = {}

Tooltip.COLOR = COLOR

local function localize_optional(key)
	local dmf = get_mod("DMF")
	if dmf and dmf.quick_localize and dmf.quick_localize(mod, key) ~= nil then
		return mod:localize(key)
	end
end

local _chip_disabled, _chip_error, _chip_on, _chip_off = nil, nil, nil, nil

local PERF_COLOR = {
	none = Chip.COLOR.DISABLED,
	low = Chip.COLOR.ON,
	medium = Chip.COLOR.OFF,
	high = Chip.COLOR.ERROR,
}

local _chip_perf = {}

local function perf_chip_of(perf)
	local resolved = _chip_perf[perf]
	if resolved == nil then
		local from_level, to_level = perf:match("^(%a+)_to_(%a+)$")
		local worst_level = to_level or perf
		resolved = false
		if PERF_COLOR[worst_level] and (not from_level or PERF_COLOR[from_level]) then
			local wording = mod:localize("tooltip_chip_perf_" .. worst_level)
			if from_level then
				wording = mod:localize("tooltip_chip_perf_" .. from_level) .. " - " .. wording
			end
			resolved = {
				text = mod:localize("tooltip_chip_perf", wording),
				color = PERF_COLOR[worst_level],
			}
		end
		_chip_perf[perf] = resolved
	end
	return resolved
end

local _families = {}

local function family(id)
	local resolved = _families[id]
	if not resolved then
		resolved = {
			title = mod:localize(id),
			description = localize_optional(id .. "_description") or false,
			disabled = localize_optional(id .. "_disabled") or false,
			error = localize_optional(id .. "_error") or false,
		}
		_families[id] = resolved
	end
	return resolved
end

local _loc_specs, _loc_specs_on, _loc_specs_off = {}, {}, {}

function Tooltip.loc(id, is_on)
	local specs = (is_on == nil and _loc_specs) or (is_on and _loc_specs_on) or _loc_specs_off
	local spec = specs[id]
	if not spec then
		spec = { id = id }
		if is_on ~= nil then
			spec.is_on = is_on and true or false
		end
		specs[id] = spec
	end
	return spec
end

function Tooltip.draw(d, tooltip, is_disabled, is_error)
	local spec = type(tooltip) == "table" and tooltip or nil
	local resolved = spec and spec.id and family(spec.id) or nil
	local label = (spec and (spec.text or (resolved and resolved.title))) or (not spec and tooltip) or nil
	if not label or label == "" then
		return
	end

	is_disabled = is_disabled or (spec and spec.is_disabled) or false
	is_error = is_error or (spec and spec.is_error) or false

	local chip, chip_color, note = nil, nil, nil
	if is_error then
		_chip_error = _chip_error or mod:localize("tooltip_chip_error")
		chip, chip_color = _chip_error, Chip.COLOR.ERROR
		note = resolved and resolved.error or nil
	elseif is_disabled then
		_chip_disabled = _chip_disabled or mod:localize("tooltip_chip_disabled")
		chip, chip_color = _chip_disabled, Chip.COLOR.DISABLED
		note = spec and spec.disabled_id and family(spec.disabled_id).title or (resolved and resolved.disabled) or nil
	elseif spec and spec.is_on then
		_chip_on = _chip_on or mod:localize("tooltip_chip_on")
		chip, chip_color = spec.chip_id and family(spec.chip_id).title or _chip_on, Chip.COLOR.ON
	elseif spec and spec.is_on == false then
		_chip_off = _chip_off or mod:localize("tooltip_chip_off")
		chip, chip_color = spec.chip_id and family(spec.chip_id).title or _chip_off, Chip.COLOR.OFF
	end

	local note_indent = NOTE_INDENT
	if not note and spec and spec.live then
		note, note_indent = spec.live(), 0
	end

	local is_slot = spec ~= nil and spec.slot_draw ~= nil
	local text = spec and (spec.description or (resolved and resolved.description)) or nil
	local stick = not (spec and spec.stick == false)

	local expanded, arm_progress = false, nil
	if is_slot or (text and text ~= "") then
		expanded, arm_progress = dwell(d, label, spec.speed or 1)
	end

	local label_w, label_h = TextMetrics.measure(d.ui_renderer, label, label:find("\n", 1, true) ~= nil)
	local title_h = (label_h and label_h + TITLE_PADDING_Y) or TITLE_FALLBACK_H

	local chip_w = chip and Chip.width(d, chip) or 0
	local title_indent = chip and (chip_w + Chip.GAP) or 0

	local perf = spec and spec.perf and perf_chip_of(spec.perf) or nil
	local perf_chip, perf_color, perf_w = nil, nil, 0
	if perf then
		perf_chip, perf_color = perf.text, perf.color
		perf_w = Chip.width(d, perf_chip)
	end
	local perf_indent = title_indent + label_w + PERF_GAP

	local note_w, note_h = 0, 0
	if note then
		note_w, note_h = TextMetrics.measure(d.ui_renderer, note, true)
		note_h = (note_h or TEXT_SIZE) + NOTE_GAP + NOTE_PADDING_BOTTOM
	end

	local details_w, details_h, details_lines = 0, 0, nil
	if expanded then
		if is_slot then
			details_w, details_h = spec.w, spec.h
		else
			details_lines, details_w, details_h = wrap_details(d.ui_renderer, text)
		end
	end

	local head_h = title_h + note_h
	local head_w = perf_chip and (perf_indent + perf_w) or (title_indent + label_w)
	local box_w = math.max(head_w, note and (note_indent + note_w) or 0, details_w) + (PADDING_X * 2)
	local box_h = head_h + (expanded and (details_h + DETAILS_GAP + DETAILS_PADDING_BOTTOM) or 0)

	local box_x, box_y = _frozen_x, _frozen_y
	if not (expanded and stick and box_x) then
		box_x = d.cx + CURSOR_OFFSET_X
		box_y = d.cy + CURSOR_OFFSET_Y

		local screen_w, screen_h = HudScale.screen()

		local x_max = screen_w - CURSOR_OFFSET_X - box_w
		if box_x >= x_max then
			box_x = math.max(0, d.cx - box_w - CURSOR_OFFSET_X)
		end

		local y_max = screen_h - CURSOR_OFFSET_Y - box_h
		if box_y >= y_max then
			box_y = math.max(0, d.cy - box_h - CURSOR_OFFSET_Y)
		end

		if expanded then
			_frozen_x, _frozen_y = box_x, box_y
		end
	end

	local alpha = d:alpha()
	d:set_alpha(1)
	d:rect_rounded(box_x, box_y, TOOLTIP_Z + 1, box_w, box_h, COLOR.FILL)
	if chip then
		Chip.draw(d, chip, box_x + PADDING_X, box_y + CHIP_Y, TOOLTIP_Z + 2, chip_color, chip_w)
	end
	d:text_left(label, TEXT_SIZE, box_x + PADDING_X + title_indent, box_y, TOOLTIP_Z + 2, box_w, title_h, COLOR.TEXT)
	if perf_chip then

		local perf_x = box_x + box_w - PADDING_X - perf_w
		Chip.draw(d, perf_chip, perf_x, box_y + CHIP_Y, TOOLTIP_Z + 2, perf_color, perf_w)
	end
	if note then
		local note_y = box_y + title_h + NOTE_GAP - NOTE_LIFT
		local note_text_h = note_h - NOTE_GAP - NOTE_PADDING_BOTTOM

		if chip then
			local stem_x = box_x + PADDING_X + TREE_X
			local stem_y = box_y + CHIP_Y + Chip.H
			local arm_y = note_y + math.floor(math.min(note_text_h, TEXT_SIZE + 4) / 2)
			d:rect(stem_x, stem_y, TOOLTIP_Z + 2, 1, arm_y - stem_y + 1, COLOR.RULE)
			d:rect(stem_x, arm_y, TOOLTIP_Z + 2, TREE_ARM, 1, COLOR.RULE)
		end
		d:text_left(
			note,
			TEXT_SIZE - 1,
			box_x + PADDING_X + note_indent,
			note_y,
			TOOLTIP_Z + 2,
			box_w,
			note_text_h,
			COLOR.DETAILS
		)
	end

	if expanded then
		local details_x, details_y = box_x + PADDING_X, box_y + head_h + DETAILS_GAP
		local rule_w = box_w - PADDING_X * 2 - RULE_TRIM_RIGHT
		d:rect(details_x, box_y + head_h + RULE_Y, TOOLTIP_Z + 2, rule_w, 1, COLOR.RULE)
		if is_slot then
			spec.slot_draw(d, details_x, details_y, TOOLTIP_Z + 2, details_w, details_h)
		else

			local line_count = #details_lines
			local line_h = (details_h - (line_count - 1) * DETAILS_LINE_GAP) / line_count
			for i = 1, line_count do
				local line_y = details_y + (i - 1) * (line_h + DETAILS_LINE_GAP)
				d:text_left(
					details_lines[i],
					DETAILS_TEXT_SIZE,
					details_x,
					line_y,
					TOOLTIP_Z + 2,
					DETAILS_MAX_W * 2,
					line_h,
					COLOR.DETAILS
				)
			end
		end
	elseif arm_progress then

		local eased_progress
		if arm_progress < 0.5 then
			eased_progress = 0.5 * (2 * arm_progress) ^ PROGRESS_EASE_POWER
		else
			eased_progress = 1 - 0.5 * (2 - 2 * arm_progress) ^ PROGRESS_EASE_POWER
		end
		d:rect_rounded(
			box_x + 1,
			box_y + box_h - PROGRESS_H,
			TOOLTIP_Z + 2,
			(box_w * eased_progress) - 2,
			PROGRESS_H,
			COLOR.PROGRESS
		)
	end
	d:set_alpha(alpha)
end

Tooltip.SETTLE_SECONDS = SETTLE_SECONDS
Tooltip.ARM_SECONDS = ARM_SECONDS
Tooltip.STILL_TOLERANCE = STILL_TOLERANCE
Tooltip.ARM_ZONE = ARM_ZONE

mod.hud_studio_tooltip_component = Tooltip

return Tooltip
