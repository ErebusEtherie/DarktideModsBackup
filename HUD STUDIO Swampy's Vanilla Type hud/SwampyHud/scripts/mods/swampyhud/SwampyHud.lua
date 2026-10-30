local mod = get_mod("SwampyHud")

-- registering after all mods have loaded ensures that load order does not matter.
mod.on_all_mods_loaded = function()

  -- grab the HUD Studio handle with get_mod
  local hud_studio = get_mod("hud_studio")

  -- throw an error if it is not found (it must be installed by the end user) and exit
  if not hud_studio then
    mod:error("Error at block registration: HUD Studio is not installed.")
    return
  end

  -- register our blocks here
  hud_studio.register_blocks(
    -- we are passing our mod (my_dps_mod) as the first parameter.
    -- HUD Studio will use this to get your mod's name and stash your blocks
    mod,

    -- the second parameter is a table that expects your name (as the author) and the blocks array
    {
      author = "TheSwampylad",
      blocks = {
        -- one path per block
        "scripts/mods/swampyhud/equipment",
	"scripts/mods/swampyhud/equipment_compact",
	"scripts/mods/swampyhud/crosshair",
	"hud_studio_blocks/crosshair",
	"scripts/mods/swampyhud/morning_star_info",
	"scripts/mods/swampyhud/vitals",
	"scripts/mods/swampyhud/vitals_alt",
	"scripts/mods/swampyhud/player_info_large_p2",
	"scripts/mods/swampyhud/player_info_large_p3",
	"scripts/mods/swampyhud/player_info_large_p4",
	"scripts/mods/swampyhud/player_info_small_p2",
	"scripts/mods/swampyhud/player_info_small_p3",
	"scripts/mods/swampyhud/player_info_small_p4",
    },
  })
end
