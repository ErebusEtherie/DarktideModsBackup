local mod = get_mod("RespawnRewind")

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
	options = {
		widgets = {
			-- No "Enabled" checkbox. The switch in the DMF mod list is the real one; a setting named "enabled"
			-- means nothing to DMF and nothing here read it, so unticking it changed nothing (removed in 1.5.1).
			-- Both markers are independently switchable. Turning the respawn marker off and keeping the
			-- run-back point is a real preference, not an edge case: the hold-back line is the part that
			-- tells you to do something.
			{ setting_id = "show_active",   type = "checkbox", default_value = true },
			{ setting_id = "show_runback",  type = "checkbox", default_value = true },
			-- The game hides all world markers while you are dead. On by default: the dead player is the one
			-- the respawn marker is about.
			{ setting_id = "show_while_dead", type = "checkbox", default_value = true },
			-- Sends text to real players, so off unless the player turns it on.
			{ setting_id = "announce_in_chat", type = "checkbox", default_value = false, tooltip = "announce_in_chat_description" },
			{ setting_id = "runback_margin", type = "numeric", default_value = 0, range = { 0, 30 } },
			{
				-- Map practice. The master toggle gates the whole set, the two under it choose which half
				-- you get. All off by default: this is a study aid, not something to have on in a run.
				setting_id = "practice_group", type = "group",
				sub_widgets = {
					{ setting_id = "practice_enabled",  type = "checkbox", default_value = false },
					{ setting_id = "practice_beacons",  type = "checkbox", default_value = true },
					{ setting_id = "practice_lines",    type = "checkbox", default_value = true },
					{ setting_id = "practice_numbers",  type = "checkbox", default_value = true },
				},
			},
			{ setting_id = "marker_size",   type = "numeric",  default_value = 64, range = { 8, 124 } },
			{ setting_id = "through_walls", type = "checkbox", default_value = true },
			{ setting_id = "show_distance", type = "checkbox", default_value = true },
			{
				setting_id = "marker_icon", type = "dropdown", default_value = "skull",
				options = {
					{ text = "icon_skull",      value = "skull" },
					{ text = "icon_assistance", value = "assistance" },
					{ text = "icon_location",   value = "location" },
					{ text = "icon_attention",  value = "attention" },
					{ text = "icon_objective",  value = "objective" },
					{ text = "icon_resupply",   value = "resupply" },
					{ text = "icon_default",    value = "default" },
				},
			},
		},
	},
}
