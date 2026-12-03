local mod = get_mod("strategium")

local UIWidget = require("scripts/managers/ui/ui_widget")
local UIWorkspaceSettings = require("scripts/settings/ui/ui_workspace_settings")
local ButtonPassTemplates = require("scripts/ui/pass_templates/button_pass_templates")

local Deck = mod.strategium_modules.deck

local PREFIX = "strategium_full_"
local PANEL = PREFIX .. "panel"
local PANEL_W, PANEL_H = 1640, 880
-- Every operative the game allows (MainMenuViewSettings.max_num_characters),
-- two rows of five beside the title, above the wallet.
local MAX_OPERATIVES = 10
local OPERATIVE_COLUMNS = 5
local OPERATIVE_W, OPERATIVE_H, OPERATIVE_GAP, OPERATIVE_ROW_GAP = 172, 34, 10, 8
local OPERATIVES_TOP = 30

local spec = {
	prefix = PREFIX,
	parent = PANEL,
	idle_status = "status_idle_full",
	wallet = {
		x = 60,
		y = 112,
		w = 1000,
		h = 44,
		icon_w = 36,
		icon_h = 26,
		icon_gap = 6,
		gap = 34,
		font = 20,
	},
	map = {
		x = 60,
		y = 168,
		w = 1000,
		h = 560,
		gap = 14,
		grid_step = 40,
		scan_h = 60,
	},
	tile = {
		icon = 84,
		icon_y = 11,
		name = 26,
		name_min = 19,
		name_y = 103,
		status = 18,
		status_min = 14,
		status_y = 135,
		pad = 12,
		mark = 10,
		mark_gap = 8,
	},
	info = {
		x = 1100,
		y = 176,
		w = 480,
		h = 220,
		title = 36,
		status = 20,
		status_below = true,
		status_y = 52,
		desc = 22,
		desc_y = 92,
		max_lines = 4,
	},
	event = {
		x = 1100,
		y = 406,
		w = 480,
		h = 210,
		pad = 16,
		title = 24,
		title_y = 14,
		small = 18,
		time_y = 18,
		objective_y = 50,
		objective_lines = 2,
		numbers_y = 104,
		reward_y = 104,
		reward_font = 18,
		bar_y = 130,
		bar_h = 10,
		button_below = true,
		button = {
			x = 16,
			y = 152,
			w = 220,
			h = 44,
			font = 18,
		},
	},
	open_button = {
		horizontal_alignment = "left",
		vertical_alignment = "top",
		parent = PANEL,
		size = {
			480,
			64,
		},
		position = {
			1100,
			652,
			4,
		},
		font = 22,
	},
	maelstrom_pop = {
		w = 560,
		gap = 10,
		pad = 16,
		title = 22,
		head = 19,
		small = 16,
		icon = 48,
		icon_gap = 14,
		header_h = 38,
		entry_h = 84,
		more_h = 28,
		max = 4,
		time_w = 90,
	},
	quickplay_row = {
		x = 60,
		y = 748,
		w = 1000,
		h = 56,
		arrow = 48,
		arrow_font = 26,
		gap = 10,
		name_w = 260,
		name_font = 28,
		toggle_w = 230,
		toggle_font = 20,
		pip_w = 18,
		pip_h = 36,
		pip_gap = 5,
	},
	-- Quickplay and the Meat Grinder side by side where one button was
	quickplay_button = {
		horizontal_alignment = "left",
		vertical_alignment = "top",
		parent = PANEL,
		size = {
			236,
			64,
		},
		position = {
			1100,
			744,
			4,
		},
		font = 26,
	},
	grinder_button = {
		horizontal_alignment = "left",
		vertical_alignment = "top",
		parent = PANEL,
		size = {
			236,
			64,
		},
		position = {
			1344,
			744,
			4,
		},
		font = 26,
	},
	status = {
		horizontal_alignment = "left",
		vertical_alignment = "top",
		parent = PANEL,
		size = {
			1520,
			34,
		},
		position = {
			60,
			822,
			4,
		},
		font = 20,
	},
}

local scenegraph_definition = {
	screen = UIWorkspaceSettings.screen,
	-- the whole window, whatever its shape (ultrawide included): centred and
	-- far bigger than any screen in UI units
	[PREFIX .. "dim"] = {
		horizontal_alignment = "center",
		parent = "screen",
		vertical_alignment = "center",
		size = {
			7680,
			4320,
		},
		position = {
			0,
			0,
			0,
		},
	},
	[PANEL] = {
		horizontal_alignment = "center",
		parent = "screen",
		vertical_alignment = "center",
		size = {
			PANEL_W,
			PANEL_H,
		},
		position = {
			0,
			-20,
			1,
		},
	},
	[PREFIX .. "title"] = {
		horizontal_alignment = "left",
		parent = PANEL,
		vertical_alignment = "top",
		size = {
			560,
			80,
		},
		position = {
			60,
			30,
			3,
		},
	},
}

local operatives_left = PANEL_W - 60 - OPERATIVE_COLUMNS * OPERATIVE_W - (OPERATIVE_COLUMNS - 1) * OPERATIVE_GAP

for i = 1, MAX_OPERATIVES do
	local column, row = (i - 1) % OPERATIVE_COLUMNS, math.floor((i - 1) / OPERATIVE_COLUMNS)

	scenegraph_definition[PREFIX .. "operative_" .. i] = {
		horizontal_alignment = "left",
		parent = PANEL,
		vertical_alignment = "top",
		size = {
			OPERATIVE_W,
			OPERATIVE_H,
		},
		position = {
			operatives_left + column * (OPERATIVE_W + OPERATIVE_GAP),
			OPERATIVES_TOP + row * (OPERATIVE_H + OPERATIVE_ROW_GAP),
			4,
		},
	}
end

local widget_definitions = {
	[PREFIX .. "dim"] = UIWidget.create_definition({
		{
			pass_type = "rect",
			style = {
				color = {
					200,
					0,
					0,
					0,
				},
			},
		},
	}, PREFIX .. "dim"),
	[PANEL] = UIWidget.create_definition({
		{
			pass_type = "texture",
			value = "content/ui/materials/backgrounds/terminal_basic",
			style = {
				horizontal_alignment = "center",
				scale_to_material = true,
				vertical_alignment = "center",
				size_addition = {
					18,
					24,
				},
				color = Color.terminal_grid_background(nil, true),
			},
		},
		-- The terminal button's own frame and corner art, at panel size: the
		-- same materials the character select screen already has loaded.
		{
			pass_type = "texture",
			value = "content/ui/materials/frames/frame_tile_2px",
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "center",
				color = Color.terminal_frame(nil, true),
				offset = {
					0,
					0,
					2,
				},
			},
		},
		{
			pass_type = "texture",
			value = "content/ui/materials/frames/frame_corner_2px",
			style = {
				horizontal_alignment = "center",
				vertical_alignment = "center",
				color = Color.terminal_corner(nil, true),
				offset = {
					0,
					0,
					3,
				},
			},
		},
		-- a hairline between the deck plan and the room card
		{
			pass_type = "rect",
			style = {
				color = {
					90,
					121,
					136,
					109,
				},
				size = {
					1,
					560,
				},
				offset = {
					1080,
					168,
					2,
				},
			},
		},
	}, PANEL),
	[PREFIX .. "title"] = UIWidget.create_definition({
		{
			pass_type = "text",
			value_id = "title",
			value = "",
			style = {
				font_type = "proxima_nova_bold",
				font_size = 40,
				text_color = Color.terminal_text_header_selected(255, true),
				text_horizontal_alignment = "left",
				text_vertical_alignment = "top",
				offset = {
					0,
					0,
					3,
				},
			},
		},
		{
			pass_type = "text",
			value_id = "subtitle",
			value = "",
			style = {
				font_type = "proxima_nova_bold",
				font_size = 18,
				text_color = Color.terminal_text_body(255, true),
				text_horizontal_alignment = "left",
				text_vertical_alignment = "top",
				offset = {
					0,
					48,
					3,
				},
			},
		},
	}, PREFIX .. "title"),
}

for i = 1, MAX_OPERATIVES do
	local node = PREFIX .. "operative_" .. i

	widget_definitions[node] = UIWidget.create_definition(ButtonPassTemplates.terminal_button, node, {
		original_text = "",
	}, nil, {
		text = {
			font_size = 17,
		},
	})
end

Deck.build(scenegraph_definition, widget_definitions, spec)

return {
	scenegraph_definition = scenegraph_definition,
	widget_definitions = widget_definitions,
	spec = spec,
	PREFIX = PREFIX,
	MAX_OPERATIVES = MAX_OPERATIVES,
	OPERATIVE_W = OPERATIVE_W,
}
