
local mod = get_mod("hud_studio")

if mod.hud_studio_side_panel_component then
	return mod.hud_studio_side_panel_component
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local PanelHeader = mod:core(mod.hud_studio_panel_header_component, "hud/editor/elements/panel/panel_header")
local PanelBody = mod:core(mod.hud_studio_panel_body_component, "hud/editor/elements/panel/panel_body")

---@class SidePanelSpec
---@field title string
---@field width number|nil   PANEL.DESIGNER_WIDTH when nil
---@field height number|nil  SidePanel.HEIGHT when nil
---@field draw fun(d: Draw, spec: SidePanelSpec, x: number, y: number, w: number, h: number, z: number, ctx: FieldCtx|nil)
---@field on_close fun()|nil

local math_max = math.max
local math_min = math.min

local PANEL = C.PANEL
local PAD = PANEL.PAD
local TITLE_H = PANEL.TITLE_H

local TUCK = 3

local BEHIND = 6

local SidePanel = {}

SidePanel.HEIGHT = 440

---@type SidePanelSpec|nil
local open_spec = nil

local open_host = nil

local frame = { id = "side_panel", x = 0, y = 0, w = 0, title = "" }
local header_opts = {
	close = {
		on_close_panel = function()
			SidePanel.close()
		end,
	},
	drag_target = nil,
}

---@param spec SidePanelSpec
function SidePanel.toggle(spec)
	if open_spec == spec then
		SidePanel.close()
	else
		SidePanel.close()
		open_spec, open_host = spec, nil
	end
end

function SidePanel.close()
	local spec = open_spec
	open_spec, open_host = nil, nil
	if spec and spec.on_close then
		spec.on_close()
	end
end

---@param spec SidePanelSpec|nil  nil = any
---@return boolean
function SidePanel.is_open(spec)
	return open_spec ~= nil and (spec == nil or open_spec == spec)
end

---@return number x
---@return number y
---@return "left"|"right" side
function SidePanel.place(panel, height, w, h)
	local screen_w, screen_h = HudScale.screen()
	local right_x = panel.x + panel.w - TUCK
	local left_x = panel.x - w + TUCK

	local right = right_x + w <= screen_w or left_x < 0
	local y = panel.y + (height - h) * 0.5
	y = math_max(0, math_min(y, screen_h - h))
	return right and right_x or left_x, y, right and "right" or "left"
end

---@param d Draw
---@param host any
---@param panel table       the host panel { x, y, w }
---@param height number     the host's full height
---@param z number          the host's z
---@param ctx FieldCtx|nil  the host's field ctx
function SidePanel.draw(d, host, panel, height, z, ctx)
	local spec = open_spec
	if not spec then
		return
	end
	if open_host == nil then
		open_host = host
	elseif open_host ~= host then
		SidePanel.close()
		return
	end
	local w, h = spec.width or PANEL.DESIGNER_WIDTH, spec.height or SidePanel.HEIGHT
	local x, y = SidePanel.place(panel, height, w, h)
	frame.x, frame.y, frame.w, frame.title = x, y, w, spec.title
	header_opts.drag_target = panel
	local back_z = z - BEHIND
	PanelBody.draw(d, frame, h, back_z)
	PanelHeader.draw(d, frame, back_z, PanelHeader.dragging(d, panel), header_opts)
	spec.draw(d, spec, x + PAD, y + TITLE_H + PAD, w - PAD * 2, h - TITLE_H - PAD * 2, z + 2, ctx)
end

mod.hud_studio_side_panel_component = SidePanel

return SidePanel
