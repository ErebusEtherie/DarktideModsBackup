---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_guides_form then
	return mod.hud_studio_guides_form
end

local Guides = mod:core(mod.hud_studio_guides, "document/guides")
local HudScale = mod:core(mod.hud_studio_scale, "blocks/hud_scale")
local Rows = mod:core(mod.hud_studio_form_rows, "hud/editor/forms/rows")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local EditorIcons = mod:core(mod.hud_studio_editor_icons, "hud/editor/elements/icon/editor_icons")
local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")

local REMOVE_OPTS = { icon = EditorIcons.draw_trash_icon, styles = Button.styles.quiet }
local REMOVE_W = 24
local ADD_W = 64
local CELLS_MAX = 100
local PERCENT_MIN = 0.01
local PERCENT_MAX = 99.99

---@class GuidesForm
local GuidesForm = {

	OWNER = {},
}

---@type FormControl
local SNAPSHOT = Guides.HANDLE

local cells = { h = 3, v = 3 }

---@param axis "h"|"v"
---@param label_key string
---@return FormControl
local function cells_numeric(axis, label_key)
	return Control.numeric({
		label = mod:localize(label_key),
		token = "guides/cells." .. axis,
		plain = true,
		no_undo = true,
		step = 1,
		min = 1,
		max = CELLS_MAX,
		decimals = 0,
		get = function()
			return cells[axis]
		end,
		set = function(value)
			cells[axis] = math.floor(value)
		end,
	})
end

---@param spec table   the button's own keys (text, tooltip, width, button_opts, ...)
---@param change fun(value: GuidesSetting)
---@return FormControl
local function guides_button(spec, change)
	spec.action = "apply_field"
	spec.undo_snapshot = SNAPSHOT
	spec.no_save = true
	spec.get = function()
		return false
	end
	spec.press_value = function()
		return true
	end
	spec.set = function()
		local value = Guides.copy()
		change(value)
		Guides.set(value)
	end
	return Control.button(spec)
end

---@return FormSection
local function generate_section()
	return {
		key = "guides_generate",
		title = mod:localize("section_guides_generate"),
		rows = {
			{ cells_numeric("h", "rows"), cells_numeric("v", "columns") },
			guides_button({
				text = mod:localize("guides_generate"),
				tooltip = { id = "guides_generate_tooltip" },
			}, function(value)
				Guides.even(value, "h", cells.h)
				Guides.even(value, "v", cells.v)
			end),
		},
	}
end

---@param axis "h"|"v"
---@param id integer
---@param resolution number  the backbuffer px along this axis, for the label
---@return FormControl[]
local function guide_row(axis, id, resolution)
	local guide = Guides.find(Guides.get(), axis, id)
	local at = guide and guide.at or 0
	return {
		Control.numeric({
			label = mod:localize("guides_px", math.floor(at * resolution + 0.5)),
			token = "guides/" .. axis .. "." .. id,
			undo_snapshot = SNAPSHOT,
			no_save = true,
			step = 1,
			min = PERCENT_MIN,
			max = PERCENT_MAX,
			decimals = 2,
			suffix = "%",
			get = function()
				local live = Guides.find(Guides.get(), axis, id)
				return live and live.at * 100 or nil
			end,
			set = function(percent)
				local value = Guides.copy()
				local live = Guides.find(value, axis, id)
				if live then
					live.at = Guides.clamp(percent / 100)
					Guides.set(value)
				end
			end,
		}),
		guides_button({
			text = "",
			width = REMOVE_W,
			button_opts = REMOVE_OPTS,
			tooltip = { id = "guides_remove_tooltip" },
		}, function(value)
			local _, index = Guides.find(value, axis, id)
			if index then
				table.remove(value[axis], index)
			end
		end),
	}
end

---@param axis "h"|"v"
---@param title_key string
---@param resolution number
---@return FormSection
local function axis_section(axis, title_key, resolution)
	local rows = {}
	local list = Guides.get()[axis]
	for i = 1, #list do
		rows[i] = guide_row(axis, list[i].id, resolution)
	end
	if #rows == 0 then
		rows[1] = Rows.note(function()
			return mod:localize("guides_empty")
		end)
	end
	local add = guides_button({
		width = ADD_W,
		text = mod:localize("guides_add"),
		tooltip = { id = "guides_add_tooltip" },
	}, function(value)
		Guides.add(value, axis, Guides.free_spot(value, axis))
	end)

	add.unfolds = function()
		return true
	end
	return {
		key = "guides_" .. axis,
		title = mod:localize(title_key),
		action = add,
		rows = rows,
	}
end

---@return FormSection[]
function GuidesForm.build()
	local res_w, res_h = HudScale.resolution()
	return {
		generate_section(),
		axis_section("h", "section_guides_horizontal", res_h),
		axis_section("v", "section_guides_vertical", res_w),
	}
end

mod.hud_studio_guides_form = GuidesForm

return GuidesForm
