---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_capture_mode then
	return mod.hud_studio_capture_mode
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local Outlines = mod:core(mod.hud_studio_outlines_component, "hud/editor/elements/outlines/outlines")
local LibraryStyles =
	mod:core(mod.hud_studio_block_library_styles, "hud/editor/elements/block_library/block_library_styles")

local floor = math.floor
local min = math.min
local abs = math.abs

local MIN_BOX = 8

local SHOOT_DELAY_FRAMES = 3

local SETTLE_FRAMES = 300
local POLL_FRAMES = 10
local OUTLINE_COLOR = Outlines.COLOR.MULTI_OUTLINE
local GUIDE_COLOR = mod.dl.colors.to_argb(100, OUTLINE_COLOR)
local HINT_BG = Tooltip.COLOR.FILL
local HINT_FONT_SIZE = 14
local HINT_OFFSET = 30
local HINT_W = 460
local HINT_H = 98

---@class CaptureState : LibraryCapture
---@field phase "arm"|"drag"|"shoot"|"settle"
---@field start_x number  the press, design units
---@field start_y number
---@field box_x number    the box, design units
---@field box_y number
---@field box_w number
---@field box_h number
---@field frames integer  clean frames left before the shot
---@field hint string
---@field shot DL_NativeScreenshot?  the screenshot in flight, during "settle"

---@class CaptureMode
local CaptureMode = {}

---@param capture LibraryCapture
---@return CaptureState
function CaptureMode.start(capture)
	mod.hud_studio_capture_backdrop = LibraryStyles.BACKDROP_COLOR
	return {
		label = capture.label,
		path = capture.path,
		on_done = capture.on_done,
		manual = capture.manual,
		phase = "arm",
		start_x = 0,
		start_y = 0,
		box_x = 0,
		box_y = 0,
		box_w = 0,
		box_h = 0,
		frames = 0,
		hint = capture.manual and mod:localize("lib_capture_hint_unavailable")
			or mod:localize("lib_capture_hint", capture.label),
	}
end

function CaptureMode.stop()
	mod.hud_studio_capture_backdrop = nil
end

---@param state CaptureState
---@return integer x, integer y, integer width, integer height
local function backbuffer_box(state)
	local inverse_scale = (RESOLUTION_LOOKUP and RESOLUTION_LOOKUP.inverse_scale) or 1
	local x = floor(state.box_x / inverse_scale + 0.5)
	local y = floor(state.box_y / inverse_scale + 0.5)
	local right = floor((state.box_x + state.box_w) / inverse_scale + 0.5)
	local bottom = floor((state.box_y + state.box_h) / inverse_scale + 0.5)
	return x, y, right - x, bottom - y
end

---@param state CaptureState
---@return boolean done
local function shoot(state)
	local shot, err = mod.dl.screenshot.take_native_screenshot(state.path, backbuffer_box(state))
	if not shot then
		state.on_done(false, err)
		return true
	end
	state.shot = shot
	state.phase = "settle"
	state.frames = SETTLE_FRAMES
	return false
end

---@param state CaptureState
---@return boolean done
local function settle(state)
	local ok, err, pending = mod.dl.screenshot.poll_native_screenshot(state.shot)
	if pending and state.frames > 0 then
		return false
	end
	state.shot = nil
	if ok then
		Mods.lua.os.remove(mod.dl.file.sanitize_path((state.path:gsub("%.dds$", ".png"))))
	end
	state.on_done(ok, err)
	return true
end

---@param d Draw
---@param state CaptureState
---@param z number
---@return boolean done
function CaptureMode.draw(d, state, z)
	if state.phase == "shoot" then
		state.frames = state.frames - 1
		if state.frames > 0 then
			return false
		end
		return shoot(state)
	end
	if state.phase == "settle" then
		state.frames = state.frames - 1
		if state.frames > 0 and state.frames % POLL_FRAMES ~= 0 then
			return false
		end
		return settle(state)
	end

	if state.phase == "arm" and d.left_pressed and not state.manual then
		state.phase = "drag"
		state.start_x, state.start_y = d.cx, d.cy
	end
	if state.phase == "drag" then
		state.box_x, state.box_y = min(state.start_x, d.cx), min(state.start_y, d.cy)
		state.box_w, state.box_h = abs(d.cx - state.start_x), abs(d.cy - state.start_y)
		if not d.left_held then
			if state.box_w >= MIN_BOX and state.box_h >= MIN_BOX then
				state.phase = "shoot"
				state.frames = SHOOT_DELAY_FRAMES
				return false
			end
			state.phase = "arm"
		end
	end

	if state.phase == "drag" then
		local x, y, w, h = state.box_x, state.box_y, state.box_w, state.box_h
		d:outline(x, y, z, w, h, OUTLINE_COLOR, "dashed")
	end

	local screen_w, screen_h = HudScale.screen()
	local hint_x = d.cx + HINT_OFFSET
	local hint_y = d.cy + HINT_OFFSET
	if hint_x + HINT_W > screen_w then
		hint_x = d.cx - HINT_OFFSET - HINT_W
	end
	if hint_y + HINT_H > screen_h then
		hint_y = d.cy - HINT_OFFSET - HINT_H
	end

	if state.phase == "arm" then
		d:rect(0, d.cy, z, screen_w, 1, GUIDE_COLOR)
		d:rect(d.cx, 0, z, 1, screen_h, GUIDE_COLOR)
	end

	d:rect_rounded(hint_x, hint_y, z, HINT_W, HINT_H, HINT_BG)
	d:text_center(state.hint, HINT_FONT_SIZE, hint_x, hint_y, z + 1, HINT_W, HINT_H, C.COLOR.TITLE_TEXT, nil, true)
	return false
end

mod.hud_studio_capture_mode = CaptureMode

return CaptureMode
