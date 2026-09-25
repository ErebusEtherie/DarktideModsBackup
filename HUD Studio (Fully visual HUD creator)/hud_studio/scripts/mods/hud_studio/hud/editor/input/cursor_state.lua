
local mod = get_mod("hud_studio")

if mod.cursor_state then
	return mod.cursor_state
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
	end
end

function CursorState.test(d, id, x, y, w, h, z)
	local inside = d:in_rect(x, y, w, h)
	CursorState.claim(d, id, inside, z)

	local hovered = inside and d.hot_id_prev == id

	local pressed = hovered and d.pressed or false
	if pressed then
		d.active_id = id
	end

	local held = d.active_id == id
	local clicked = false

	if held and not d.hold then
		if hovered then
			clicked = true
		end
		d.active_id = nil
	end

	return hovered, clicked, held, pressed
end

mod.cursor_state = CursorState

return CursorState
