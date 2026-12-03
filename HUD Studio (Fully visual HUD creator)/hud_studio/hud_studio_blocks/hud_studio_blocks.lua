return {
	author = "malevhf",
	blocks = {
		"hud_studio_blocks/compact_player_panel",
		"hud_studio_blocks/_compact_player_panel_mirrored_vertically",
		"hud_studio_blocks/dodge_and_status_bars",
		"hud_studio_blocks/_fancy_player_1_panel",
		"hud_studio_blocks/vanilla_player_1_panel",
		"hud_studio_blocks/_vanilla_player_24_panel",
		"hud_studio_blocks/portrait_frame_and_insignia",
		"hud_studio_blocks/ability_container",
	},
	functions = {
		{
			body = "\
anim.approach_array(\
    current, \
    condition and grow_target or grow_origin, \
    20\
)\
\
return current",
			exported = true,
			name = "icon_shrink",
			params = {
				{
					name = "current",
					type = "number[]",
				},
				{
					name = "condition",
					type = "boolean",
				},
			},
			returns = {
				{
					type = "number[]",
				},
			},
			setup = "local shrink_by = 8\
local grow_origin, grow_target = {0,0}, {-shrink_by, -shrink_by} ",
		},
		{
			body = "\
anim.approach_array(\
    current, \
    condition and target or origin, \
    speed\
)\
\
return current",
			exported = true,
			name = "icon_size",
			params = {
				{
					name = "current",
					type = "number[]",
				},
				{
					name = "condition",
					type = "boolean",
				},
			},
			returns = {
				{
					type = "number[]",
				},
			},
			setup = "local size_change, speed = 8, 20\
local origin, target = {0,0}, {size_change, size_change} ",
		},
		{
			body = "if grow_w then\
    current[1] = approach(\
        current[1], \
        condition and target_w or 0, \
        speed\
    )\
end\
\
current[2] = approach(\
    current[2], \
    condition and target_h or 0, \
    speed\
)\
\
return current",
			name = "eq_section_size",
			params = {
				{
					name = "current",
					type = "number[]",
				},
				{
					name = "condition",
					type = "boolean",
				},
				{
					name = "grow_w",
					type = "boolean?",
				},
			},
			returns = {},
			setup = "local size_change, speed = 28, 20\
local target_w, target_h = 100, 28\
local approach = anim.approach",
		},
		{
			body = "\
if extra_x then\
    current[1] = approach(\
        current[1], \
        condition and extra_x or 0, \
        speed\
    )\
end\
\
current[2] = approach(\
    current[2], \
    (condition and (half and target_y / 2 or target_y) or 0) * (invert and -1 or 1), \
    speed\
)\
\
\
return current",
			name = "eq_section_shift",
			params = {
				{
					name = "current",
					type = "number[]",
				},
				{
					name = "condition",
					type = "boolean",
				},
				{
					name = "half",
					type = "boolean?",
				},
				{
					name = "invert",
					type = "boolean?",
				},
				{
					name = "extra_x",
					type = "number?",
				},
			},
			returns = {},
			setup = "local size_change, speed = 28, 20\
local approach = anim.approach\
local target_y = 28\
local target_x = 0\
",
		},
		{
			body = "\
anim.approach_array(\
    current, \
    condition and target or origin, \
    speed\
)\
\
return current",
			name = "eq_icon_size",
			params = {
				{
					name = "current",
					type = "number[]",
				},
				{
					name = "condition",
					type = "boolean",
				},
			},
			returns = {
				{
					description = "number[]",
					type = "current",
				},
			},
			setup = "local size_change, speed = 20, 20\
local origin, target = {0,0}, {size_change, size_change} ",
		},
	},
	generated_by = "hud_studio",
	label = "HUD Studio",
}