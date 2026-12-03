---@class mod : DL_Mod
local mod = get_mod("hud_studio")

local Bootstrap = {}

mod:io_dofile("hud_studio/scripts/mods/hud_studio/lib/lib_loader")(mod)

local function load(path)
	mod:io_dofile("hud_studio/scripts/mods/hud_studio/" .. path)
end

mod:io_dofile("hud_studio/scripts/mods/hud_studio/darklib/darklib")(mod, "hud_studio/scripts/mods/hud_studio/darklib")

mod.dl.register("component_color", "hud_studio/scripts/mods/hud_studio/lib/component_color_palette")

load("api/register_blocks")

function Bootstrap.script_phase()
	mod.dl.fuzzy.set_synonyms(mod:io_dofile("hud_studio/scripts/mods/hud_studio/hud/editor/search_synonyms"))

	load("engine/compiler")
	load("engine/registry")
	load("engine/context")
	load("blocks/anim")
	load("engine/sandbox")

	load("blocks/registry")
	load("blocks/block")
	load("blocks/node_types/text")
	load("blocks/node_types/rect")
	load("blocks/node_types/progress_bar")

	load("sources/manifest")
	load("sources/debug_dump")

	load("document/schema")
	load("document/serialize")
	load("document/store")

	load("document/material_deps")

	load("document/session")

	load("hooks/hud_registration")

	load("hooks/editor_input")

	load("hooks/vanilla_hud")

	load("hud/news/news")
	load("hooks/news_registration")
end

mod.bootstrap = Bootstrap

return Bootstrap
