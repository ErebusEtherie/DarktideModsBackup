local mod = get_mod("HavocMinimalHUD")

-- This mod's blocks, exported from HUD Studio. The list is regenerated on every export.
-- Keep this at the end of the script: it wraps the on_all_mods_loaded set above it.
local on_all_mods_loaded = mod.on_all_mods_loaded
mod.on_all_mods_loaded = function(...)
	if on_all_mods_loaded then
		on_all_mods_loaded(...)
	end
	local hud_studio = get_mod("hud_studio")
	local blocks = hud_studio and hud_studio.register_blocks and mod:io_dofile("HavocMinimalHUD/hud_studio_blocks/hud_studio_blocks")
	if blocks then
		hud_studio.register_blocks(mod, blocks)
	end
end
