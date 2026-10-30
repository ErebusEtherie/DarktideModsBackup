---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_banner_panel then
	return mod.hud_studio_block_library_banner_panel
end

local Button = mod:core(mod.hud_studio_button_component, "hud/editor/elements/button/button")
local Chip = mod:core(mod.hud_studio_chip_component, "hud/editor/elements/chip/chip")
local Checkbox = mod:core(mod.hud_studio_checkbox_component, "hud/editor/elements/field/checkbox")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local Store = mod:core(mod.hud_studio_store, "document/store")
local Styles = mod:core(mod.hud_studio_block_library_styles, "hud/editor/elements/block_library/block_library_styles")

local HEADING_FONT = Styles.HEADING_FONT
local BODY_FONT = Styles.BODY_FONT
local COLOR = Styles.COLOR
local CONTROL_STYLES = Styles.CONTROL_STYLES
local INVERTED_STYLES = Styles.CANCEL_EDIT_STYLES
local STAR_ON_STYLES = Styles.STAR_ON_STYLES
local STAR_OFF_STYLES = Styles.STAR_OFF_STYLES

local STAR_TOOLTIP = { id = "lib_default_workspace" }

local icons = mod.dl.icons.icons

local KEEP_UPDATED = {
	owner = nil, ---@type string?
	tooltip = { id = "lib_keep_updated" },
}
function KEEP_UPDATED.get()
	return KEEP_UPDATED.owner ~= nil and BlockLibrary.keeps_updated(KEEP_UPDATED.owner)
end
local KEEP_UPDATED_PARTS = { box = nil }
---@type CheckboxOpts
local KEEP_UPDATED_OPTS = { styles = Checkbox.styles.bare, align = "right" }

---@class BlockLibraryBannerPanel
local BannerPanel = {}

---@param d Draw
---@param z number
---@param hr LibraryBannerRects
---@param header LibraryBanner
---@param ctx LibraryPanelView
function BannerPanel.draw(d, z, hr, header, ctx)
	local text_z = z + 2

	if header.star then
		local star = hr.star
		local is_default = Store.default_workspace() == header.workspace
		Button.draw(d, "block_library_default_workspace", star.x, star.y, z + 1, star.w, star.h, icons.star, {
			styles = is_default and STAR_ON_STYLES or STAR_OFF_STYLES,
			tooltip = STAR_TOOLTIP,
			on_mousedown = function()
				Store.set_default_workspace(not is_default and header.workspace or nil)
			end,
		})
	end

	local heading = header.label
	d:text_left_fit(
		heading,
		19,
		hr.heading.x,
		hr.heading.y,
		text_z,
		hr.heading.w,
		hr.heading.h,
		COLOR.TITLE_TEXT,
		HEADING_FONT,
		nil,
		2
	)

	if header.author then
		d:text_left_fit(
			header.author,
			12,
			hr.author.x,
			hr.author.y,
			text_z,
			hr.author.w,
			hr.author.h,
			COLOR.AUTHOR_TEXT,
			BODY_FONT,
			nil,
			2
		)
	end

	local keep_rect = header.keep_updated and hr.buttons[#hr.buttons]
	if keep_rect then
		KEEP_UPDATED.owner = header.keep_updated
		KEEP_UPDATED.on_text = mod:localize("lib_keep_updated")
		KEEP_UPDATED.off_text = KEEP_UPDATED.on_text
		KEEP_UPDATED_PARTS.box = keep_rect
		local pressed, hovered = Checkbox.draw(d, KEEP_UPDATED, KEEP_UPDATED_PARTS, z + 1, KEEP_UPDATED_OPTS)
		if pressed then
			ctx.on_keep_updated(header.keep_updated)
		end
		if hovered then
			Tooltip.draw(d, KEEP_UPDATED.tooltip)
		end
	end

	if header.buttons then
		for i = 1, #header.buttons do
			local r = hr.buttons[i]
			local button = header.buttons[i]
			Button.draw(d, "block_library_card_" .. i, r.x, r.y, z + 1, r.w, r.h, button.caption, {
				styles = button.inverted and INVERTED_STYLES or CONTROL_STYLES,
				tooltip = button.tooltip,
				disabled = button.disabled,
				on_mousedown = function()
					ctx.on_card_button(button.id)
				end,
			})
		end
	end
end

---@param d Draw
---@param x number
---@param y number
---@param z number
---@param header LibraryBanner
---@return number x
function BannerPanel.draw_chips(d, x, y, z, header)
	---@param key string  loc key
	---@param color argb_table
	---@param count integer?  the number the chip's text quotes
	local function chip(key, color, count)
		local text = count and mod:localize(key, count) or mod:localize(key)
		x = x + Chip.draw(d, text, x, y, z, color) + Chip.GAP
	end
	if header.in_sync then
		chip("lib_chip_all_in_sync", Chip.COLOR.ON)
	elseif header.pending then
		chip("lib_chip_to_export", Chip.COLOR.INFO, header.pending)
	end
	if header.ahead then
		chip("lib_chip_canvas_ahead", Chip.COLOR.INFO, header.ahead)
	end
	if header.author_missing then
		chip("lib_chip_no_author", Chip.COLOR.OFF)
	end
	if header.name_missing then
		chip("lib_chip_no_mod_name", Chip.COLOR.OFF)
	end
	return x
end

mod.hud_studio_block_library_banner_panel = BannerPanel

return BannerPanel
