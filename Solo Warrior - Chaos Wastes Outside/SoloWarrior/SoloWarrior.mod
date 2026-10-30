return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`Solo Warrior` requires Darktide Mod Framework.")
		new_mod("SoloWarrior", {
			mod_script = "SoloWarrior/scripts/mods/SoloWarrior/SoloWarrior",
			mod_data = "SoloWarrior/scripts/mods/SoloWarrior/SoloWarrior_data",
			mod_localization = "SoloWarrior/scripts/mods/SoloWarrior/SoloWarrior_localization",
		})
	end,
	packages = {
		"content/levels/hub/hub_ship/missions/hub_ship",
		"content/levels/training_grounds/missions/mission_tg_shooting_range",
	},
}
