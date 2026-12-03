return {
	design_aspect = 1.7777777777777777,
	design_hud_scale = 1,
	design_resolution = {
		2560,
		1440,
	},
	gamemodes = {
		meatgrinder = true,
		mission = true,
	},
	grid_cols = 0,
	grid_rows = 0,
	label = "Full Reload",
	library_label = "Full Reload",
	localizations = {},
	member_id = "full_reload",
	name = "full_reload",
	nodes = {
		{
			callbacks = {
				value = {
					text = {
						body = "text = \
    \"remaining_seconds: \" ..my.equipment.reload_time_remaining_seconds \
    ..\", reload_total_time: \" ..my.equipment.reload_total_time \
    ..\", smallest: \" ..tostring(block.state.smallest)\
    ..\", largest: \" ..tostring(block.state.largest)\
    ..\", get_current(): \" ..block.state.get_current()\
    ..\", get_max(): \" ..block.state.get_max()\
    ..\", get_remaining(): \"\
block.state.get_remaining()\
    \
    \
    \
",
						kind = "code",
					},
				},
			},
			id = "test_output",
			label = "(Test output)",
			offset = {
				-288,
				-494,
			},
			style = {
				shadow = true,
				size = {
					234,
					333,
				},
				visible = false,
			},
			type = "text",
			values = {
				mode = "fixed",
				text = "Text",
			},
		},
		{
			callbacks = {
				value = {
					current = {
						kind = "fixed",
					},
					max = {
						kind = "fixed",
					},
				},
			},
			group = 1,
			id = "filler_right",
			label = "Filler Right",
			offset = {
				1,
				-46,
			},
			style = {
				bg_color = {
					0,
					0,
					0,
					0,
				},
				color = {
					255,
					211,
					221,
					210,
				},
				fill_texture = "square",
				orientation = "semicircle_right_reversed",
				outline_color = {
					0,
					0,
					0,
					0,
				},
				outline_thickness = 0,
				rotation = -2,
				segment_gap = 0,
				segments = 1,
				shape = "curved",
				size = {
					50,
					95,
				},
				thickness = 0.035000000000000003,
			},
			type = "progress_bar",
			update_rate = "data",
			values = {
				current = 1,
				max = 1,
			},
		},
		{
			callbacks = {
				value = {
					current = {
						kind = "fixed",
					},
					max = {
						kind = "fixed",
					},
					visible = {
						conditions = {
							rows = {},
						},
						kind = "conditions",
					},
				},
			},
			group = 1,
			id = "filler_left",
			label = "Filler Left",
			offset = {
				-51,
				-46,
			},
			style = {
				bg_color = {
					0,
					0,
					0,
					0,
				},
				color = {
					255,
					211,
					221,
					210,
				},
				orientation = "semicircle_left",
				outline_color = {
					0,
					0,
					0,
					0,
				},
				outline_thickness = 0,
				rotation = 2,
				segment_gap = 0,
				segments = 1,
				shape = "curved",
				size = {
					50,
					95,
				},
				thickness = 0.035000000000000003,
			},
			type = "progress_bar",
			update_rate = "data",
			values = {
				current = 1,
				max = 1,
			},
		},
		{
			callbacks = {
				value = {
					current = {
						body = "\
current = block.state.get_current()-block.state.get_max()/2",
						kind = "code",
					},
					max = {
						body = "max = block.state.get_max()/2",
						kind = "code",
					},
					visible = {
						conditions = {
							rows = {},
						},
						kind = "conditions",
					},
				},
			},
			group = 2,
			id = "clockwise_right",
			label = "Clockwise Right",
			offset = {
				1,
				-46,
			},
			style = {
				bg_color = {
					0,
					211,
					221,
					210,
				},
				color = {
					255,
					215,
					0,
					0,
				},
				fill_texture = "square",
				orientation = "semicircle_right",
				outline_color = {
					0,
					0,
					0,
					0,
				},
				outline_thickness = 0,
				rotation = -2,
				segment_gap = 0,
				segments = 1,
				shape = "curved",
				size = {
					50,
					95,
				},
				thickness = 0.035000000000000003,
			},
			type = "progress_bar",
			update_rate = "data",
			values = {
				current = 60,
				max = 50,
			},
		},
		{
			callbacks = {
				value = {
					current = {
						body = "local total_current = 0\
\
current = block.state.get_current()",
						kind = "code",
					},
					max = {
						body = "max = block.state.get_max()/2\
\
",
						kind = "code",
					},
					visible = {
						conditions = {
							rows = {},
						},
						kind = "conditions",
					},
				},
			},
			group = 2,
			id = "clockwise_left",
			label = "Clockwise Left",
			offset = {
				-51,
				-46,
			},
			style = {
				bg_color = {
					0,
					211,
					221,
					210,
				},
				color = {
					255,
					215,
					0,
					0,
				},
				orientation = "semicircle_left_reversed",
				outline_color = {
					0,
					0,
					0,
					0,
				},
				outline_thickness = 0,
				rotation = 2,
				segment_gap = 0,
				segments = 1,
				shape = "curved",
				size = {
					50,
					95,
				},
				thickness = 0.035000000000000003,
			},
			type = "progress_bar",
			update_rate = "data",
			values = {
				current = 60,
				max = 50,
			},
		},
		{
			group = 3,
			id = "shadow",
			label = "Shadow",
			offset = {
				-42,
				-42,
			},
			style = {
				color = {
					116,
					255,
					255,
					255,
				},
				size = {
					87,
					87,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/masks/gradient_radial_invert",
			},
		},
		{
			group = 3,
			id = "ammo_icon_2",
			label = "Ammo Icon 2",
			offset = {
				-38,
				-37,
			},
			style = {
				color = {
					255,
					255,
					29,
					29,
				},
				size = {
					76,
					76,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/hud/communication_wheel/icons/ammo",
			},
		},
		{
			group = 3,
			id = "cross",
			label = "Cross",
			offset = {
				-27,
				-27,
			},
			style = {
				color = {
					255,
					203,
					203,
					203,
				},
				size = {
					56,
					56,
				},
			},
			type = "rect",
			values = {
				material = "content/ui/materials/icons/items/salvage_middle",
			},
		},
	},
	offset = {
		0,
		1,
	},
	rate_cap = "data",
	save_name = "full_reload",
	scale_anchor = "origin",
	screen_anchor = "top",
	script = {
		body = "setup ({\
    \
    -- Smallest and largest reload time left between reload start and reload finish\
    smallest = nil,\
    largest = nil,\
    \
    reloading = false, -- Is there a reload (active or interrupted) going on?\
    \
    -- Get the current uninterrupted reload time left (for progress bar Current value)\
    get_current = function()\
        local current\
        if block.state.smallest==nil then\
            if my.equipment.reload_total_time>0 then\
                block.state.smallest = my.equipment.reload_total_time -- Record total reload time at start of reload\
            end\
        elseif block.state.smallest>my.equipment.reload_total_time and my.equipment.reload_total_time>0 then\
            block.state.smallest = my.equipment.reload_total_time -- Record new smallest reload time\
        end\
        if my.equipment.reload_time_remaining_seconds>0 then -- If reload is actively ongoing, return remaining uninterrupted reload time\
            current = my.equipment.reload_time_remaining_seconds\
        elseif block.state.smallest~=nil then\
            current = block.state.smallest -- If reload is interrupted, return recorded total reload time\
        else\
            current = 0 -- If smallest is not yet recorded, return 0\
        end\
        return current\
    end,\
    \
    -- Get the total uninterrupted reload time (for progess bar Max value)\
    get_max = function()\
        local max\
        if block.state.largest==nil then -- Record total reload time at start of reload\
            -- if my.equipment.reload_time_remaining_seconds>0 then\
            --     block.state.largest = my.equipment.reload_time_remaining_seconds\
            if my.equipment.reload_total_time>0 then\
                block.state.largest = my.equipment.reload_total_time\
            end\
        end\
        if block.state.largest~=nil then\
            max = block.state.largest -- Return recorded total reload time\
        else\
            max = 0\
        end\
        return max\
    end,\
\
    -- Call this by a process monitoring reload state to signal the start or end of a reload. \
    -- Discard recorded reload times between reloads\
    toggle_reloading = function(r)\
        if not block.state.reloading == r then\
            block.state.reloading = r\
            block.state.smallest = nil\
            block.state.largest = nil\
        end\
    end,\
    \
    get_reload_states = get_mod(\"grimpunk_hud\").get_reload_states,\
    \
    get_remaining = function()\
        local player_unit = unit_from_player_slot(1)\
        block.state.get_reload_states(player_unit)\
        -- local max_time, remaining_time = block.state.get_reload_states(player_unit)\
        -- return remaining_time\
    end,\
    \
    -- get_max_time = function()\
    --     local player_unit = unit_from_player_slot(1)\
    --     local max_time, remaining_time = block.state.get_reload_states(my.equipment.ranged_id, player_unit)\
    --     return max_time\
    -- end,\
    \
})",
	},
	version = 5,
	visible = {
		body = "if my.equipment.ammo_mag_remaining == 0 then\
    block.state.toggle_reloading(true)\
    visible = true\
else\
    block.state.toggle_reloading(false)\
    visible = false\
end\
",
		kind = "code",
	},
}