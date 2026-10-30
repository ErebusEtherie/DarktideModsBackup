
local mod = get_mod("hud_studio")

if mod.hud_studio_cursor_state then
	return mod.hud_studio_cursor_state
end

local CursorState = {}

function CursorState.claim(d, id, inside, z)
	if not inside then
		return
	end
	z = z or 0
	if d.hot_id == nil or z >= (d.hot_z or 0) then
		d.hot_id = id
		d.hot_z = z

		d.hot_owner = d.claim_owner
	end
end

---@alias CursorStateTestWhich "left" | "right" | "either"

function CursorState.test(d, id, x, y, w, h, z, filter)
	filter = filter or "left"

	local inside = d:in_rect(x, y, w, h)
	CursorState.claim(d, id, inside, z)

	local hovered = inside and d.hot_id_prev == id

	local which = filter
	if filter == "either" then
		which = (d.left_pressed and "left") or (d.right_pressed and "right") or nil
	end

	local pressed = hovered and (which == "left" and d.left_pressed or which == "right" and d.right_pressed) or false
	if pressed then
		d.active_id = id
		d.active_button = which
	end

	local held = d.active_id == id
	local clicked = false

	if held then

		which = d.active_button

		if not (which == "left" and d.left_held or which == "right" and d.right_held) then
			if hovered then
				clicked = true
			end
			d.active_id = nil
			d.active_button = nil
		end
	elseif not pressed then
		which = nil
	end

	return hovered, clicked, held, pressed, which
end

mod.hud_studio_cursor_state = CursorState

return CursorState
