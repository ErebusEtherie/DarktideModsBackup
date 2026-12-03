
local mod = get_mod("hud_studio")

if mod.hud_studio_event_card_component then
	return mod.hud_studio_event_card_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local PropertyCard = mod:core(mod.hud_studio_property_card_component, "hud/editor/elements/field/property_card")

local PANEL = C.PANEL

local BAR_GAP = 4 
local ENABLED_W = 54
local RUN_HIDDEN_W = 140 
local REMOVE_W = 26
local OPEN_PAD = PropertyCard.PAD 
local OFF_ALPHA = 0.35

local EventCard = {}

EventCard.OFF_ALPHA = OFF_ALPHA

local NO_ROWS = {}

function EventCard.height(ctrl)
	if ctrl.folded() then
		return PropertyCard.BAR_HEIGHT
	end
	return PropertyCard.BAR_HEIGHT + PropertyCard.rows_height(ctrl.rows) + OPEN_PAD
end

function EventCard.parts(x, y, w, h, ctrl, parts_of)

	local bar = PropertyCard.bar(x, y, w + PANEL.PAD, BAR_GAP)

	local remove = PropertyCard.bar_member(bar, ctrl.remove, REMOVE_W)
	local run_hidden = PropertyCard.bar_member(bar, ctrl.run_hidden, RUN_HIDDEN_W)
	local enabled = PropertyCard.bar_member(bar, ctrl.enabled, ENABLED_W)
	local folded = ctrl.folded()
	local title = PropertyCard.bar_title(bar)

	local members, elbows = PropertyCard.rows(bar, folded and NO_ROWS or ctrl.rows, parts_of)
	local bar_first = #members + 1
	members[#members + 1] = enabled
	members[#members + 1] = run_hidden
	members[#members + 1] = remove
	return { bar = bar, title = title, members = members, bar_first = bar_first, elbows = elbows, folded = folded }
end

function EventCard.draw_frame(d, ctrl, parts, z, top, bottom, foot)
	if PropertyCard.shown(parts.bar, top, bottom) then
		local hovered, pressed = PropertyCard.bar_test(d, ctrl, parts.bar, z)
		if pressed then
			ctrl.toggle_fold()
		end
		local icon = PropertyCard.fold_icon(parts.folded)
		PropertyCard.draw_bar(d, parts.bar, parts.title, ctrl.title(), z, icon, PropertyCard.EDGE_UV, hovered)
	end
	local member_z = z + PropertyCard.MEMBER_Z
	local full_alpha = nil
	if ctrl.dimmed and ctrl.dimmed() then
		full_alpha = d:alpha()
		d:set_alpha(full_alpha * OFF_ALPHA)
	end
	PropertyCard.draw_elbows(d, parts.elbows, member_z, top, foot)
	return member_z, full_alpha
end

mod.hud_studio_event_card_component = EventCard

return EventCard
