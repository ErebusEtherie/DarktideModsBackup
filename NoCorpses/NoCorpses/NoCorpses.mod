return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`NoCorpses` encountered an error loading the Darktide Mod Framework.")
		new_mod("NoCorpses", {
			mod_script       = "NoCorpses/scripts/mods/NoCorpses/NoCorpses",
			mod_data         = "NoCorpses/scripts/mods/NoCorpses/NoCorpses_data",
			mod_localization = "NoCorpses/scripts/mods/NoCorpses/NoCorpses_localization",
		})
	end,
	packages = {},
}