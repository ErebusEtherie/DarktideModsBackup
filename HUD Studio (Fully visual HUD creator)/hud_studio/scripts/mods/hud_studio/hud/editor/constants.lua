---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_editor_constants then
	return mod.hud_studio_editor_constants
end

local control_plt = mod.dl.component_color.new({ 255, 73, 73, 73 }, { 255, 230, 230, 230 })

control_plt.backing.hover = control_plt.backing:darken(0.04)
control_plt.backing.active = control_plt.backing:darken(0.08)

local Constants = {

	CLASS_NAME = "HudEditor",

	VISIBILITY_GROUPS = { "alive" },

	Z = {

		GRID = 299,
		BLOCK = 300,
		CANVAS = 300,

		PANEL_BASE = 300,
		PANEL_STEP = 50,

		MODAL = 850,
		POPPER = 950,

		TOOLTIP = 995,
	},

	PANEL = {

		TITLE_H = 28, 
		PAD = 12, 
		BLOCKS_WIDTH = 325,
		DESIGNER_WIDTH = 450,

		DESIGNER_WIDTH_LABELLED = 500,
		MIN_H = 70,

		SECTION_H = 24, 
		SECTION_ACTION_INSET = 3, 
		FIELD_LABEL_H = 15, 
		FIELD_H = 18, 
		FIELD_GAP = 14, 
		TAB_H = 26, 
		TAB_CORNER_H = 18, 
		TAB_CORNER_W = 130, 
		TAB_CORNER_PAD = 8, 
		TAB_CORNER_TEXT_SIZE = 11,
		TAB_CLIP_TOP = 0.75, 
		NOTE_LINE_H = 15,

		HELP_NOTE_SIZE = 12, 
		HELP_NOTE_LINE_H = 13, 
		HELP_NOTE_LIFT = 8, 
		SECTION_GAP = 3, 
		STEP_W = 22,

		MODE_COL_W = 112, 
		COL_GAP = 6,

		LABEL_COL_W = 90,

		MULTILINE_LINE_H = 18, 
		MULTILINE_PAD = 4,

		IDE_WIDTH = 1240,

		BROWSER_WIDTH = 700,

		HELP_WIDTH = 800,

		THRESHOLD_WIDTH = 625,

		CONDITION_WIDTH = 900,

		TEXT_CHAIN_WIDTH = 792,
	},

	BEGIN_DRAG_THRESHOLD = 1,

	MOVE_DRAG_THRESHOLD = 2,

	BOX_SELECT_THRESHOLD = 3,

	BOX_SELECT_MODE = "touch",

	BLOCK_GRAB_PAD = 0,

	NODE_ROTATE_HANDLE = 10,

	NODE_ROTATE_DEG_PER_PX = 1,

	NODE_ROTATE_SNAP = 15,

	BLOCK_SCALE_HANDLE = 10,

	BLOCK_SCALE_PER_PX = 0.01,

	BLOCK_SCALE_SNAP = 0.1,

	NODE_EXTENT_DEFAULT = { 80, 24 },

	COLOR = {
		PANEL_RULE = { 255, 56, 56, 56 },
		TITLE_TEXT = { 255, 255, 255, 255 },
		ROW_TEXT = { 255, 210, 210, 220 },
		ROW_NODE_TEXT = { 255, 240, 240, 240 }, 
		ROW_SELECTED = { 255, 107, 107, 107 },
		TREE_LINE = { 255, 120, 120, 120 }, 
		IDE_BG = { 255, 40, 44, 52 },

		CTRL_BG = control_plt.backing.neutral, 
		CTRL_BG_HOVER = control_plt.backing.hover,
		CTRL_BORDER = control_plt.border.neutral,
		CTRL_TEXT = control_plt.text.neutral,

		CTRL_BG_DISABLED = { 255, 55, 55, 55 },
		CTRL_TEXT_MUTED = { 255, 200, 200, 200 }, 
		CTRL_TEXT_PLACEHOLDER = { 125, 200, 200, 200 },
		CTRL_TEXT_HOVER = control_plt.text.hover, 
		CHECK_ON = { 255, 240, 240, 240 }, 
		CHECK_OFF = { 255, 110, 110, 110 }, 
		STEP_BG = { 255, 69, 69, 69 }, 
		SCROLL_THUMB = { 255, 40, 40, 40 },
		STEP_BG_HOVER = { 245, 62, 64, 86 },
		STEP_TEXT = { 255, 230, 230, 242 },
		DROPDOWN_CARET = { 190, 230, 230, 242 },
		FOCUS_BORDER = { 255, 120, 180, 255 },

		NOTE_TEXT = { 255, 140, 145, 150 },

		FORCE_HIDDEN = { 255, 220, 145, 75 },

		CTRL_PALETTE = control_plt,
	},
}

mod.hud_studio_editor_constants = Constants

return Constants
