return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`Scores Awards plugin` encountered an error loading the Darktide Mod Framework.")

		new_mod("scores-awards-plugin", {
			mod_script = "scores-awards-plugin/scripts/mods/scores-awards-plugin/scores_awards_plugin",
			mod_data = "scores-awards-plugin/scripts/mods/scores-awards-plugin/scores_awards_plugin_data",
			mod_localization = "scores-awards-plugin/scripts/mods/scores-awards-plugin/scores_awards_plugin_localization",
		})
	end,
	packages = {},
	dependencies = {"scores"},
}
