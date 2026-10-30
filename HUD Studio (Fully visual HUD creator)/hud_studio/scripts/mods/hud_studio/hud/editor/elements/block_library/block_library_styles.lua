---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_styles then
	return mod.hud_studio_block_library_styles
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")

local uv = mod.dl.uv

---@class BlockLibraryStyles
local Styles = {}

Styles.CELL_FONT_SIZE = 14 
Styles.TILE_FONT_SIZE = 13
Styles.TILE_BUTTON_FONT_SIZE = 11
Styles.HEADING_FONT_SIZE = 17
Styles.BODY_FONT_SIZE = 13
Styles.SUBHEADING_FONT_SIZE = 11
Styles.LINE_H = 16 
Styles.CELL_PAD = 6

Styles.HEADING_FONT = mod.dl.fonts.validated("proxima_nova_bold")
Styles.BODY_FONT = mod.dl.fonts.validated("proxima_nova_medium")
Styles.SUBHEADING_FONT = mod.dl.fonts.validated("proxima_nova_medium")

local COLOR = {
	ROW_TEXT = C.COLOR.ROW_TEXT,
	TITLE_TEXT = C.COLOR.TITLE_TEXT,
	NOTE_TEXT = C.COLOR.NOTE_TEXT,
	ENTRIES_BG = { 255, 48, 52, 60 },

	WARN_TEXT = { 255, 235, 180, 70 },

	PANEL_BG = { 255, 54, 61, 67 },
	PANEL_BG_DARKER = { 255, 53, 58, 66 },
	PANEL_HEADER_BG = { 255, 40, 45, 51 },
	PANEL_HEADER_BG_ACTIVE = { 255, 35, 40, 46 },

	BUTTON_BIND_PRESSED_INACTIVE = { 40, 255, 255, 255 },

	BUTTON = { 10, 255, 255, 255 },
	BUTTON_HOVER = { 25, 255, 255, 255 },
	BUTTON_ACTIVE = { 54, 0, 0, 0 },
	BUTTON_HOVER_ACTIVE = { 66, 0, 0, 0 },

	RULE = { 255, 45, 49, 56 }, 
	EMPTY_ICON = { 200, 29, 32, 38 },
	TILE_TOP = { 255, 53, 58, 66 }, 
	TILE_BOTTOM = { 255, 61, 66, 73 },
	TILE_BOTTOM_HOVER = { 255, 69, 73, 81 }, 
	SIDEBAR_BACKDROP = { 120, 0, 0, 0 }, 
	FILTER_RULE = { 255, 45, 49, 56 }, 
	ENTRY_SELECTED = { 50, 255, 255, 255 },
	ENTRY_HOVER = { 20, 255, 255, 255 },
	ENTRY_RULE = { 20, 255, 255, 255 }, 
	AUTHOR_TEXT = { 175, 255, 255, 255 },
	SUBHEADING_TEXT = { 255, 140, 140, 140 },

	CONTROL = { 40, 0, 0, 0 },
	CONTROL_HOVER = { 60, 0, 0, 0 },
	CONTROL_ACTIVE = { 80, 0, 0, 0 },

	CONTROL_POPUP = { 255, 41, 44, 50 },

	CONTROL_INVERT = { 255, 201, 206, 212 },
	CONTROL_INVERT_TEXT = { 200, 0, 0, 0 },
	CONTROL_INVERT_HOVER = { 255, 211, 216, 222 },
	CONTROL_INVERT_ACTIVE = { 255, 221, 226, 232 },
}
Styles.COLOR = COLOR

Styles.BACKDROP_COLOR = COLOR.PANEL_BG_DARKER

---@type ButtonTextStyles
local CAT_TEXT = { neutral = { align = "left" } }
---@type ButtonStyles
Styles.CAT_STYLES = {
	text = CAT_TEXT,
	backing = {
		neutral = { color = COLOR.BUTTON, uv = uv.clip_right(0.9) },
		hover = { color = COLOR.BUTTON_HOVER, uv = uv.clip_right(0.9) },
		active = { color = COLOR.BUTTON_ACTIVE, uv = uv.clip_right(0.9) },
	},
}
---@type ButtonStyles
Styles.CAT_STYLES_SELECTED = {
	text = CAT_TEXT,
	backing = {
		neutral = { color = COLOR.BUTTON_ACTIVE, uv = uv.clip_right(0.9) },
		hover = { color = COLOR.BUTTON_HOVER_ACTIVE, uv = uv.clip_right(0.9) },
		active = { color = COLOR.BUTTON_ACTIVE, uv = uv.clip_right(0.9) },
	},
}

---@type ButtonStyles
Styles.BIND_STYLES = {
	backing = {
		neutral = { color = COLOR.BUTTON },
		hover = { color = COLOR.BUTTON_HOVER },
		active = { color = COLOR.BUTTON_BIND_PRESSED_INACTIVE },
	},
}
---@type ButtonStyles
Styles.BIND_STYLES_SELECTED = {
	backing = {
		neutral = { color = COLOR.BUTTON_HOVER_ACTIVE },
		hover = { color = COLOR.BUTTON_HOVER_ACTIVE },
		active = { color = COLOR.BUTTON_HOVER_ACTIVE },
	},
}

---@type ButtonStyles
Styles.CONTROL_STYLES = {
	backing = {
		neutral = { color = COLOR.CONTROL },
		hover = { color = COLOR.CONTROL_HOVER },
		active = { color = COLOR.CONTROL_ACTIVE },
	},
}

---@type ButtonStyles
Styles.TOGGLE_OFF_STYLES = {
	backing = {
		neutral = { color = { 0, 0, 0, 0 } },
		hover = { color = COLOR.CONTROL_HOVER },
		active = { color = COLOR.CONTROL_ACTIVE },
	},
}
---@type ButtonStyles
Styles.TOGGLE_ON_STYLES = {
	backing = {
		neutral = { color = COLOR.CONTROL_ACTIVE },
		hover = { color = COLOR.CONTROL_ACTIVE },
		active = { color = COLOR.CONTROL_ACTIVE },
	},
}

---@type ButtonStyles
Styles.TILE_BIND_STYLES =
	{ text = { neutral = { size = Styles.TILE_BUTTON_FONT_SIZE } }, backing = Styles.BIND_STYLES.backing }
---@type ButtonStyles
Styles.TILE_BIND_STYLES_SELECTED =
	{ text = { neutral = { size = Styles.TILE_BUTTON_FONT_SIZE } }, backing = Styles.BIND_STYLES_SELECTED.backing }

---@type ButtonStyles
Styles.ADD_STYLES = {
	text = { neutral = { color = COLOR.CONTROL_INVERT_TEXT, size = 14 } },
	backing = {
		neutral = { color = COLOR.CONTROL_INVERT },
		hover = { color = COLOR.CONTROL_INVERT_HOVER },
		active = { color = COLOR.CONTROL_INVERT_ACTIVE },
	},
}

---@type ButtonStyles
Styles.CANCEL_EDIT_STYLES = {
	text = { neutral = { color = COLOR.CONTROL_INVERT_TEXT } },
	backing = Styles.ADD_STYLES.backing,
}

---@type ButtonStyles
Styles.TILE_ADD_STYLES = {
	text = { neutral = { color = COLOR.CONTROL_INVERT_TEXT, size = Styles.TILE_BUTTON_FONT_SIZE } },
	backing = Styles.ADD_STYLES.backing,
}

local STAR_BACKING = {
	neutral = { color = { 0, 0, 0, 0 } },
	hover = { color = { 0, 0, 0, 0 } },
	active = { color = { 0, 0, 0, 0 } },
}
---@type ButtonStyles
Styles.STAR_ON_STYLES = {
	text = { neutral = { color = { 255, 255, 196, 64 }, size = 12 } },
	backing = STAR_BACKING,
}
---@type ButtonStyles
Styles.STAR_OFF_STYLES = {
	text = { neutral = { color = { 255, 255, 255, 255 }, size = 12 } },
	backing = STAR_BACKING,
}
---@type ButtonStyles
Styles.UPDATE_STYLES = { backing = { neutral = { color = { 60, 0, 0, 0 } } } }

---@type TextInputStyles
Styles.INPUT_STYLES = {
	backing = {
		neutral = { color = COLOR.CONTROL },
		hover = { color = COLOR.CONTROL_HOVER },
		active = { color = COLOR.CONTROL_HOVER },
	},
	outline = { neutral = false },
}

---@type DropdownStyles
Styles.DROPDOWN_STYLES = {
	backing = {
		neutral = { color = COLOR.CONTROL },
		hover = { color = COLOR.CONTROL_HOVER },
		active = { color = COLOR.CONTROL_HOVER },
	},
	outline = { neutral = false },
	arrow = { neutral = { color = COLOR.CONTROL } },
	popup = {
		neutral = { color = COLOR.CONTROL_POPUP },
		hover = { color = COLOR.CONTROL_HOVER },
		active = { color = COLOR.CONTROL_ACTIVE },
		outline = { color = COLOR.CONTROL_POPUP },
	},
	search = Styles.INPUT_STYLES,
}

---@type DropdownGridPopupStyles
Styles.GRID_STYLES = {
	card_styles = {
		backing = { neutral = { color = COLOR.CONTROL_POPUP } },
		outline = { neutral = { color = COLOR.PANEL_BG } },
	},
	styles = {
		backing = {
			neutral = { color = COLOR.CONTROL },
			hover = { color = COLOR.CONTROL_HOVER },
			active = { color = COLOR.CONTROL_ACTIVE },
		},
		outline = { neutral = { color = COLOR.PANEL_BG } },
	},
	selected_styles = {
		backing = {
			neutral = { color = COLOR.CONTROL_ACTIVE },
			hover = { color = COLOR.CONTROL_ACTIVE },
			active = { color = COLOR.CONTROL_ACTIVE },
		},
	},
}
---@type DropdownOpts
Styles.DROPDOWN_OPTS = { styles = Styles.DROPDOWN_STYLES, grid = Styles.GRID_STYLES }

mod.hud_studio_block_library_styles = Styles

return Styles
