local mod = get_mod("scores-awards-plugin")
local scoreboard = get_mod("scores")

local function load(path)
	return mod:io_dofile("scores-awards-plugin/scripts/mods/scores-awards-plugin/"..path)
end

load("awards")

function mod.on_all_mods_loaded()
	scoreboard = get_mod("scores")
	if not scoreboard then
		return
	end

	mod:set_scoreboard_dependency(scoreboard)
	mod:install_award_chat_hooks()

	mod:hook_safe(scoreboard, "announce_top_scores", function(_, sorted_rows, groups, loaded_players, is_history, end_view)
		mod:announce_awards(sorted_rows, groups, loaded_players, is_history, end_view)
	end)

	mod:hook_safe(scoreboard, "clear_transient_tracking", function()
		mod:clear_award_announcements()
	end)
end

function mod.update(dt)
	mod:update_award_chat_hooks(dt)
	mod:update_award_announcements(dt)
end

return mod
