---@class mod : DL_Mod
local mod = get_mod("hud_studio")

mod.blocks_panel_mod_headline = "HUD Studio"

if mod.get_metadata then
	mod.mod_version = mod:get_metadata("version")
	mod.blocks_panel_mod_headline = (mod.blocks_panel_mod_headline .. " " .. mod:get_metadata("version"))
end

mod.bootstrap.script_phase()

---@param status string      "enter" or "exit"
---@param state_name string  the game state being entered/exited
function mod.on_game_state_changed(status, state_name)
	if status ~= "exit" then
		return
	end

	local CompositeMaterial = rawget(mod, "hud_studio_composite_material")
	if CompositeMaterial then
		CompositeMaterial.release_all()
	end

	local Appearance = rawget(mod, "hud_studio_player_appearance")
	if Appearance and Appearance.release_all then
		Appearance.release_all()
	end

	local MaterialDeps = rawget(mod, "hud_studio_material_deps")
	if MaterialDeps and MaterialDeps.revalidate then
		MaterialDeps.revalidate()
	end
end

function mod.on_all_mods_loaded()
	local Session = rawget(mod, "hud_studio_session")
	if Session then
		local changed = Session.refresh_requires()
		if changed > 0 then
			mod:info("on_all_mods_loaded: %d block(s) changed requires state", changed)
		end
	end

	local BlockLibrary = rawget(mod, "hud_studio_block_library")
	if BlockLibrary then

		BlockLibrary.refresh(true)
	end

	local updated = mod:core(mod.hud_studio_library_insert, "document/library_insert").keep_updated()
	if updated > 0 then
		mod:info("on_all_mods_loaded: kept %d block(s) up to date with their mods", updated)
	end
end
