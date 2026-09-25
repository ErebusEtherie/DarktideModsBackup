---@class mod : DL_Mod
local mod = get_mod("hud_studio")

local description = mod.dl.loc_helpers.description

local mint_green = { 255, 41, 255, 224 }

return {
	mod_name = {
		en = mod.dl.str.rich_text(" HUD Studio", { color = mint_green }),
	},
	mod_ver = {
		en = "1.4.4",
	},
	mod_description = {
		en = description("Build your own HUD using a fully visual editor and IDE."),
	},
}
