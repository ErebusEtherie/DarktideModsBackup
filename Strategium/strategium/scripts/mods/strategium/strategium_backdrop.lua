local mod = get_mod("strategium")

--[[
	The scene behind the operative, and where the operative stands in it.

	The backdrop (a theme module) is a mood in two layers:
	  light       the scene's exposure and colour, set in the background
	              world's own shading callback every frame
	              (UIWorldSpawner._shading_callback, where the game itself
	              sets exposure, blur and greyscale), eased in and out
	  atmosphere  a glow rising from the bottom of the screen and a dark
	              vignette round its edges, drawn by the UI under every
	              panel, in bands of plain colour so no texture's direction
	              can surprise
	Particles (their own module) drift over the scene under every panel:
	dust, embers, snow, ash or motes, a few dozen specks, faint.

	The scene (its own option) is the level behind the operative: the
	Mourningstar, one of character creation's two rooms, or one of its
	class pick's seven, which the game keeps loaded on character select.
	(Its home-world pages, the hive cartel and the forge world, are planet
	views with nowhere for an operative to stand: they hand over no spawn
	point.) A class room has figures of its own and a spot no one was ever
	meant to stand on: there the figures are hidden, the spot turned to the
	camera, and the operative framed from scratch. A scene is swapped
	the way the game swaps class selection scenes: the background world torn
	down and built again, the operative spawned again. Before anything is
	torn down the level must be loaded, its package in and staying
	(Application.can_get_resource, PackageManager.has_loaded), and once
	spawned it must have handed over a camera and a spawn point, or the
	Mourningstar is built instead and that scene is not tried again this
	session. While a room is up the scene holds the rooms' packages itself,
	until a few frames after its world is gone: the game lets go of them as
	character select closes, with the room still in the world (see
	packages).

	The operative's framing (its own options): centred, distance, facing.
	Centred is measured from the camera itself (its position, rotation and
	field of view, and where the operative stands in front of it), so the
	operative stands where the layout leaves room in any scene, for any
	class; "the game's" keeps the scene's own camera.

	Another mod may put the operatives in the scene: Enhanced Character
	Selection spawns every operative into it and sets the camera's offset
	itself, every frame. With it on, a scene change first has it let go of
	its operatives (it spawns them again in the new world), the framing goes
	on top of its camera offset, and the pose is its (see scene_taken).
--]]

local MainMenuBackgroundViewSettings = require("scripts/ui/views/main_menu_background_view/main_menu_background_view_settings")
local UIWidget = require("scripts/managers/ui/ui_widget")
local UIWorldSpawner = require("scripts/managers/ui/ui_world_spawner")

local Backdrop = {}

local Theme, Layouts

Backdrop.set_deps = function (deps)
	Theme, Layouts = deps.theme, deps.layouts
end

local MENU_WORLD = MainMenuBackgroundViewSettings.world_name
local MENU_SHADING = MainMenuBackgroundViewSettings.shading_environment

-- ------------------------------------------------------------------ other mods

-- Mods that put the operatives into character select's scene themselves.
-- Enhanced Character Selection (Nexus 845) spawns every operative, each
-- through its own UIProfileSpawner, the selected one on the scene's spawn
-- point and the rest in a row behind, and sets the camera's offset itself
-- every frame (set_target_camera_offset, from its update hook). Torn down
-- under it, the world takes its operatives with it, and it crashed clearing
-- them up as character select closed (ui_unit_spawner: "UnitReference is
-- not valid"): so it lets go of them first (release_scene_mod).
Backdrop.SCENE_MODS = {
	"enhanced_character_selection",
}

-- The name of the mod that has the operatives, or nil.
Backdrop.scene_taken = function ()
	for _, name in ipairs(Backdrop.SCENE_MODS) do
		local ok, other = pcall(get_mod, name)

		if ok and other then
			local asked, on = pcall(other.is_enabled, other)

			if not asked or on ~= false then
				return name
			end
		end
	end

	return nil
end

-- Before the world is torn down: the mod that has the operatives lets go
-- of them while their world still stands. Enhanced Character Selection's
-- on_unload does just that (it clears its spawners), and its update spawns
-- them all again into the new world within half a second (its count no
-- longer matches the operative list). Returns false when that couldn't be
-- done: then the world must stay.
Backdrop.release_scene_mod = function ()
	local name = Backdrop.scene_taken()

	if not name then
		return true
	end

	local other = get_mod(name)
	local release = other and other.on_unload

	if type(release) ~= "function" then
		return false
	end

	local ok, err = pcall(release)

	if not ok then
		mod:warning("%s couldn't let go of its operatives: %s", name, tostring(err))
	end

	return ok
end

-- ------------------------------------------------------------------ moods

-- exposure: added to the scene's exposure compensation (stops); grey: how
-- much colour goes (0-1); glow: {r, g, b, alpha at the bottom edge};
-- vignette: alpha at the screen's edges.
Backdrop.MOODS = {
	game = {
		exposure = 0,
		grey = 0,
		vignette = 0,
	},
	night = {
		exposure = -0.7,
		grey = 0.25,
		vignette = 150,
		glow = {
			60,
			84,
			130,
			46,
		},
	},
	forge = {
		exposure = 0.1,
		grey = 0,
		vignette = 90,
		glow = {
			255,
			116,
			40,
			64,
		},
	},
	candle = {
		exposure = -0.25,
		grey = 0.1,
		vignette = 120,
		glow = {
			255,
			176,
			92,
			56,
		},
	},
	warp = {
		exposure = -0.45,
		grey = 0.3,
		vignette = 120,
		glow = {
			150,
			84,
			255,
			64,
		},
	},
	frost = {
		exposure = 0.2,
		grey = 0.45,
		vignette = 70,
		glow = {
			160,
			205,
			255,
			50,
		},
	},
	blood = {
		exposure = -0.55,
		grey = 0.15,
		vignette = 140,
		glow = {
			200,
			24,
			24,
			72,
		},
	},
	-- (cold and grey, a blue glow below: the Arbites)
	precinct = {
		exposure = -0.3,
		grey = 0.4,
		vignette = 140,
		glow = {
			90,
			130,
			210,
			44,
		},
	},
	-- (a teal-green glow off the machines: the Skitarii)
	data = {
		exposure = -0.35,
		grey = 0.25,
		vignette = 130,
		glow = {
			60,
			200,
			170,
			52,
		},
	},
}

-- The light eases from where it is to where the mood wants it.
local EASE = 3

local light = {
	exposure = 0,
	grey = 0,
}

Backdrop.light = light

local function mood()
	local name = Theme and Theme.current and Theme.current.backdrop

	return Backdrop.MOODS[name or "game"] or Backdrop.MOODS.game
end

Backdrop.mood = mood

local function approach(current, target, step)
	if current < target then
		return math.min(current + step, target)
	end

	return math.max(current - step, target)
end

-- Every frame on character select.
Backdrop.update_light = function (dt)
	local target = mood()
	local step = EASE * (dt or 0)

	light.exposure = approach(light.exposure, target.exposure, step)
	light.grey = approach(light.grey, target.grey, step)
end

-- After the game's own shading callback, for the character select world.
local function shade(world_spawner, shading_env)
	if world_spawner._world_name ~= MENU_WORLD or not mod:is_enabled() then
		return
	end

	if light.exposure ~= 0 then
		ShadingEnvironment.set_scalar(shading_env, "exposure_compensation", ShadingEnvironment.scalar(shading_env, "exposure_compensation") + light.exposure)
	end

	if light.grey > 0 then
		local world = world_spawner._world
		local game_grey = world and World.get_data(world, "greyscale") or 0

		ShadingEnvironment.set_scalar(shading_env, "grey_scale_enabled", 1)
		ShadingEnvironment.set_scalar(shading_env, "grey_scale_amount", math.clamp(math.max(light.grey, game_grey), 0, 1))
		ShadingEnvironment.set_vector3(shading_env, "grey_scale_weights", Vector3(0.33, 0.33, 0.33))
	end
end

Backdrop.shade = shade

-- ------------------------------------------------------------------ atmosphere

local GLOW_BANDS = 24
local GLOW_H = 432
local EDGE_BANDS = 14
local EDGE_W = 238
local EDGE_H = 140

Backdrop.ATMOSPHERE = "stratatmos"

local function band(style_id, x, y, w, h, h_align, v_align)
	return {
		pass_type = "rect",
		style_id = style_id,
		style = {
			horizontal_alignment = h_align,
			vertical_alignment = v_align,
			theme_exempt = true,
			size = {
				w,
				h,
			},
			offset = {
				x,
				y,
				0,
			},
			color = {
				0,
				0,
				0,
				0,
			},
		},
	}
end

-- How strong the fade is k slices in from the edge (of n): full at the
-- edge, gone at the far side, falling off with the square so it fades like
-- light rather than a ramp.
Backdrop.falloff = function (k, n)
	local t = 1 - (k - 1) / n

	return t * t
end

-- The bands are nested: band b covers the first b slices from the edge, so
-- every band starts at the edge and none meets another side by side (no
-- seams at any screen scale). Slice k is under bands k..n; for it to show
-- strength * falloff(k), band k's alpha (0-1) is
-- 1 - (1 - strength * falloff(k)) / (1 - strength * falloff(k + 1)).
Backdrop.band_alpha = function (k, n, strength)
	local here = strength * Backdrop.falloff(k, n)
	local deeper = k < n and strength * Backdrop.falloff(k + 1, n) or 0

	return 1 - (1 - here) / (1 - deeper)
end

-- The glow (bands up from the bottom) and the vignette (bands in from each
-- side, the top and the bottom), each band a plain rect.
Backdrop.atmosphere_definition = function ()
	local passes = {}
	local glow_h = GLOW_H / GLOW_BANDS
	local edge_w = EDGE_W / EDGE_BANDS
	local edge_h = EDGE_H / EDGE_BANDS

	for b = 1, GLOW_BANDS do
		passes[#passes + 1] = band("glow_" .. b, 0, 0, 1920, b * glow_h, "left", "bottom")
	end

	for b = 1, EDGE_BANDS do
		passes[#passes + 1] = band("left_" .. b, 0, 0, b * edge_w, 1080, "left", "top")
		passes[#passes + 1] = band("right_" .. b, 0, 0, b * edge_w, 1080, "right", "top")
		passes[#passes + 1] = band("top_" .. b, 0, 0, 1920, b * edge_h, "left", "top")
		passes[#passes + 1] = band("bottom_" .. b, 0, 0, 1920, b * edge_h, "left", "bottom")
	end

	return UIWidget.create_definition(passes, Backdrop.ATMOSPHERE)
end

Backdrop.atmosphere_node = function ()
	return {
		horizontal_alignment = "left",
		vertical_alignment = "top",
		parent = "screen",
		size = {
			1920,
			1080,
		},
		position = {
			0,
			0,
			0,
		},
	}
end

-- The atmosphere and the particles cover the whole window, whatever its
-- shape: the node is defined at 1920x1080 and sized to the window here
-- (wider on an ultrawide, taller at a small interface size), with every
-- band stretched across it.
Backdrop.fit_atmosphere = function (view)
	local w, h = Layouts.screen_units(view)

	w, h = math.ceil(w), math.ceil(h)

	local fit = view._strategium_atmos_size

	if fit and fit[1] == w and fit[2] == h then
		return
	end

	view._strategium_atmos_size = {
		w,
		h,
	}

	if view._ui_scenegraph[Backdrop.ATMOSPHERE] then
		view:_set_scenegraph_size(Backdrop.ATMOSPHERE, w, h)
	end

	local widget = view._widgets_by_name[Backdrop.ATMOSPHERE]
	local style = widget and widget.style

	if style then
		for b = 1, GLOW_BANDS do
			style["glow_" .. b].size[1] = w
		end

		for b = 1, EDGE_BANDS do
			style["left_" .. b].size[2] = h
			style["right_" .. b].size[2] = h
			style["top_" .. b].size[1] = w
			style["bottom_" .. b].size[1] = w
		end
	end

	Backdrop.motes.w, Backdrop.motes.h = w, h
end

-- Paints the atmosphere for the mood in force; eased like the light.
local shown = {
	glow = 0,
	vignette = 0,
	color = {
		0,
		0,
		0,
	},
}

Backdrop.shown = shown

Backdrop.update_atmosphere = function (widget, dt, visible)
	if not widget then
		return
	end

	local target = mood()
	local glow = visible and target.glow
	local step = 255 * EASE * (dt or 0)

	shown.glow = approach(shown.glow, glow and glow[4] or 0, step)
	shown.vignette = approach(shown.vignette, visible and target.vignette or 0, step)

	if glow then
		shown.color[1], shown.color[2], shown.color[3] = glow[1], glow[2], glow[3]
	end

	widget.content.visible = shown.glow > 0 or shown.vignette > 0

	if not widget.content.visible then
		return
	end

	local style = widget.style

	-- The strength is the glow's (or vignette's) alpha at the edge.
	for b = 1, GLOW_BANDS do
		local color = style["glow_" .. b].color

		color[1] = math.floor(255 * Backdrop.band_alpha(b, GLOW_BANDS, shown.glow / 255) + 0.5)
		color[2], color[3], color[4] = shown.color[1], shown.color[2], shown.color[3]
	end

	-- Two sides meet in the corners, so each side gives half.
	for b = 1, EDGE_BANDS do
		local alpha = math.floor(255 * Backdrop.band_alpha(b, EDGE_BANDS, shown.vignette / 510) + 0.5)

		for _, side in ipairs({
			"left_",
			"right_",
			"top_",
			"bottom_",
		}) do
			style[side .. b].color[1] = alpha
		end
	end
end

-- ------------------------------------------------------------------ particles

-- A few dozen specks, each a small plain rect moved every frame: they wrap
-- round the screen and fade near its top and bottom so none pops in or out,
-- and the whole layer eases in and out like the atmosphere.
Backdrop.PARTICLES = "stratatmos_motes"

local PARTICLE_COUNT = 36
local PARTICLE_MAX = PARTICLE_COUNT * 2
local SCREEN_W, SCREEN_H = 1920, 1080
local EDGE_FADE = 90

Backdrop.PARTICLE_COUNT = PARTICLE_COUNT
Backdrop.PARTICLE_MAX = PARTICLE_MAX

-- color (or the theme's accent), alpha and size ranges, fall speed range
-- (units a second; less than 0 rises), sway (units either side) and its
-- period range (seconds), and how it lives: flicker (embers), dimming as it
-- rises (embers), tumbling (ash flakes), a slow pulse (motes).
Backdrop.PARTICLE_KINDS = {
	dust = {
		color = {
			206,
			196,
			176,
		},
		alpha = {
			18,
			48,
		},
		size = {
			2,
			3,
		},
		fall = {
			-4,
			-10,
		},
		sway = 14,
		period = {
			9,
			16,
		},
	},
	embers = {
		color = {
			255,
			136,
			48,
		},
		alpha = {
			60,
			140,
		},
		size = {
			2,
			3,
		},
		fall = {
			-22,
			-46,
		},
		sway = 16,
		period = {
			3,
			6,
		},
		flicker = true,
		rise_fade = true,
	},
	snow = {
		color = {
			232,
			240,
			255,
		},
		alpha = {
			40,
			100,
		},
		size = {
			2,
			4,
		},
		fall = {
			14,
			30,
		},
		sway = 20,
		period = {
			4,
			8,
		},
	},
	ash = {
		color = {
			150,
			146,
			140,
		},
		alpha = {
			40,
			90,
		},
		size = {
			3,
			5,
		},
		fall = {
			8,
			18,
		},
		sway = 24,
		period = {
			5,
			9,
		},
		tumble = true,
	},
	motes = {
		accent = true,
		alpha = {
			30,
			84,
		},
		size = {
			3,
			4,
		},
		fall = {
			-3,
			-8,
		},
		sway = 28,
		period = {
			8,
			14,
		},
		pulse = true,
	},
}

Backdrop.particles_definition = function ()
	local passes = {}

	-- (room for a wide screen's extra specks; unused ones stay clear)
	for i = 1, PARTICLE_MAX do
		passes[i] = {
			pass_type = "rotated_rect",
			style_id = "mote_" .. i,
			style = {
				theme_exempt = true,
				size = {
					2,
					2,
				},
				offset = {
					0,
					0,
					0,
				},
				angle = 0,
				pivot = {
					1,
					1,
				},
				color = {
					0,
					255,
					255,
					255,
				},
			},
		}
	end

	return UIWidget.create_definition(passes, Backdrop.ATMOSPHERE)
end

-- The same specks every time (a fixed seed), so a theme looks the same each
-- visit.
local seed = 1

local function rand()
	seed = (seed * 1103515245 + 12345) % 2147483648

	return seed / 2147483648
end

local function between(range)
	return range[1] + (range[2] - range[1]) * rand()
end

-- w, h: the window, in UI units (fit_atmosphere keeps them).
local motes = {
	kind = nil,
	shown = 0,
	list = {},
	w = SCREEN_W,
	h = SCREEN_H,
}

Backdrop.motes = motes

-- The specks spread over the whole window, as many as on 16:9 for every
-- 1920 across, so a wide screen isn't sparser.
local function scatter(kind)
	seed = 1
	motes.list = {}
	motes.scattered_w = motes.w

	local count = math.max(PARTICLE_COUNT, math.floor(PARTICLE_COUNT * motes.w / SCREEN_W + 0.5))

	count = math.min(count, PARTICLE_MAX)

	for i = 1, count do
		motes.list[i] = {
			x = rand() * motes.w,
			y = rand() * motes.h,
			t = 0,
			phase = rand() * math.pi * 2,
			size = math.floor(between(kind.size) + 0.5),
			alpha = between(kind.alpha),
			fall = between(kind.fall),
			period = between(kind.period),
			spin = (rand() - 0.5) * 2,
		}
	end
end

Backdrop.update_particles = function (widget, dt, visible)
	if not widget then
		return
	end

	dt = dt or 0

	local name = Theme and Theme.current and Theme.current.particles or "none"
	local wanted = Backdrop.PARTICLE_KINDS[name]

	if wanted and (motes.kind ~= name or motes.scattered_w ~= motes.w) then
		motes.kind = name
		scatter(wanted)
	end

	motes.shown = approach(motes.shown, visible and wanted and 1 or 0, EASE * dt)
	widget.content.visible = motes.shown > 0 and motes.kind ~= nil

	if not widget.content.visible then
		return
	end

	local kind = Backdrop.PARTICLE_KINDS[motes.kind]
	local color = kind.color

	-- motes: the highlight, worked out once per change of theme
	if kind.accent then
		local version = Theme and Theme.state.version or 0

		if motes.accent_version ~= version or not motes.accent then
			local edge = Theme and Theme.current and Theme.accent().edge

			motes.accent_version = version
			motes.accent = edge and {
				edge[2],
				edge[3],
				edge[4],
			} or {
				250,
				189,
				73,
			}
		end

		color = motes.accent
	end

	local w, h = motes.w, motes.h

	for i, m in ipairs(motes.list) do
		local style = widget.style["mote_" .. i]

		m.t = m.t + dt
		m.y = m.y + m.fall * dt

		if m.fall > 0 and m.y > h + 10 then
			m.y = -10
			m.x = rand() * w
		elseif m.fall < 0 and m.y < -10 then
			m.y = h + 10
			m.x = rand() * w
		end

		local alpha = m.alpha * math.max(0, math.min(1, (m.y + 10) / EDGE_FADE, (h + 10 - m.y) / EDGE_FADE))

		if kind.flicker then
			alpha = alpha * (0.65 + 0.35 * math.sin(m.t * 9 + m.phase))
		end

		if kind.pulse then
			alpha = alpha * (0.55 + 0.45 * math.sin(m.t * 1.3 + m.phase))
		end

		if kind.rise_fade then
			alpha = alpha * math.min(1, m.y / h * 1.4)
		end

		style.size[1], style.size[2] = m.size, m.size
		style.pivot[1], style.pivot[2] = m.size / 2, m.size / 2
		style.offset[1] = m.x + math.sin(m.t * math.pi * 2 / m.period + m.phase) * kind.sway
		style.offset[2] = m.y
		style.angle = kind.tumble and m.t * m.spin + m.phase or 0
		style.color[1] = math.max(0, math.floor(alpha * motes.shown))
		style.color[2], style.color[3], style.color[4] = color[1], color[2], color[3]
	end

	for i = #motes.list + 1, PARTICLE_MAX do
		local style = widget.style["mote_" .. i]

		if style then
			style.color[1] = 0
		end
	end
end

-- ------------------------------------------------------------------ scenes

-- The game's character showcase rooms: the level, its own lighting, and
-- the events its flow fires as it spawns (character_appearance_view: one
-- camera per body size, one spawn point).
Backdrop.SCENES = {
	creation = {
		level = "content/levels/ui/character_create/character_create",
		shading = "content/shading_environments/ui/character_create",
	},
	foundry = {
		level = "content/levels/ui/character_create_cryptic/character_create_cryptic",
		shading = "content/shading_environments/ui/character_create",
	},
}

Backdrop.SCENE_ORDER = {
	"ship",
	"creation",
	"foundry",
}

local CAMERA_EVENTS = {
	human_sized = "event_register_human_sized_character_appearance_default_camera",
	ogryn_sized = "event_register_ogryn_sized_character_appearance_default_camera",
}

-- The class rooms from character creation's class pick (class_selection_view,
-- which the menu's loader keeps loaded on character select, its seven levels
-- with it). Each shows its class with figures of its own (the Hive Scum pair
-- on their rock, the Zealot at prayer) and asks for a character's spot it
-- never stands anyone on, so its camera was set for the figures and the
-- spot points wherever it happens to (class_room: see "class rooms"). One
-- camera each (event_register_character_camera), the class pick's own
-- lighting, and its view's package held with the rooms (the lighting may
-- live there).
local CLASS_ROOM_CAMERA = {
	human_sized = "event_register_character_camera",
}

Backdrop.CLASS_ROOMS = {
	"veteran",
	"zealot",
	"psyker",
	"ogryn",
	"adamant",
	"broker",
	"cryptic",
}

for _, class_name in ipairs(Backdrop.CLASS_ROOMS) do
	local id = "class_" .. class_name

	Backdrop.SCENES[id] = {
		level = "content/levels/ui/class_selection/class_selection_" .. class_name .. "/class_selection_" .. class_name,
		shading = "content/shading_environments/ui/class_selection",
		camera_events = CLASS_ROOM_CAMERA,
		packages = {
			"packages/ui/views/class_selection_view/class_selection_view",
		},
		class_room = true,
	}
	Backdrop.SCENE_ORDER[#Backdrop.SCENE_ORDER + 1] = id
end
local SPAWN_EVENT = "event_register_character_spawn_point"

-- Scenes that failed to build this session (missing, or handed over no
-- camera or spawn point): not tried again.
local failed = {}

Backdrop.failed = failed

local function loaded(kind, name)
	if not name then
		return false
	end

	local ok, yes = pcall(Application.can_get_resource, kind, name)

	return ok and yes == true
end

Backdrop.loaded = loaded

-- ------------------------------------------------------------------ packages

--[[
	A showcase room is one of character creation's levels, and on character
	select only the main menu's loader holds their packages (it loads
	character_appearance_view, levels and all: main_menu_loader.lua). The
	menu state drops the loader as it exits (StateMainMenu.on_exit), while
	this view is still fading out with the room in its world, and the engine
	stops dead when a package unloads under a world that still uses it. A
	player's crash, the Mechanicus chamber up and Play pressed: "Trying to
	unload resource ... that's used elsewhere by the engine", the rooms'
	lighting, as character_create_cryptic unloaded.

	So while a room is up the scene holds the rooms' packages itself, as the
	UI manager holds a view's levels (with the item packages their units
	use), and lets go of them a few frames after its world is destroyed (the
	game waits a frame after a view's world too: BaseView.destroy). The ids
	live on the view, with the world they keep standing.
--]]
local PACKAGE_REFERENCE = "Strategium scene"
local LET_GO_FRAMES = 3

-- Ids whose world is gone, each waiting out its frames.
local letting_go = {}

-- Views holding packages, until they're let go of.
local holders = {}

Backdrop.PACKAGE_REFERENCE = PACKAGE_REFERENCE
Backdrop.letting_go = letting_go

-- In and staying: loaded, and not on its way out.
local function package_in(name)
	local packages = Managers.package

	if not packages or not name then
		return false
	end

	local ok, yes = pcall(packages.has_loaded, packages, name)

	return ok and yes == true
end

Backdrop.package_in = package_in

-- Held by someone (loaded, or on its way in).
local function package_known(name)
	local packages = Managers.package

	if not packages then
		return false
	end

	local ok, yes = pcall(packages.package_is_known, packages, name)

	return ok and yes == true
end

-- What a room stands on: every room's level (they share their lighting,
-- and a resource stays only while a package that has it is in), and the
-- item packages the UI manager loads with each (UIManager.load_view).
Backdrop.scene_packages = function ()
	local names, seen = {}, {}

	local function add(name)
		if type(name) == "string" and not seen[name] and package_known(name) then
			seen[name] = true
			names[#names + 1] = name
		end
	end

	for _, scene_name in ipairs(Backdrop.SCENE_ORDER) do
		local scene = Backdrop.SCENES[scene_name]
		local level = scene and scene.level

		-- (a level's items can only be read with the level in)
		if level and loaded("level", level) and package_in(level) then
			add(level)

			for _, name in ipairs(scene.packages or {}) do
				if package_in(name) then
					add(name)
				end
			end

			local ok, items = pcall(function ()
				local ItemPackage = require("scripts/foundation/managers/package/utilities/item_package")
				local MasterItems = require("scripts/backend/master_items")

				return ItemPackage.level_resource_dependency_packages(MasterItems.get_cached(), level)
			end)

			if ok and type(items) == "table" then
				for name in pairs(items) do
					add(name)
				end
			end
		end
	end

	return names
end

-- Holds what a room stands on, for the view's world.
Backdrop.hold = function (view)
	local packages = Managers.package

	if not packages then
		return
	end

	-- (added to, never replaced: what a standing world holds stays held)
	local ids = view._strategium_packages or {}

	for _, name in ipairs(Backdrop.scene_packages()) do
		local ok, id = pcall(packages.load, packages, name, PACKAGE_REFERENCE, nil, true)

		if ok and id then
			ids[#ids + 1] = id
		end
	end

	view._strategium_packages = ids
	holders[view] = true
end

-- The view's world is gone: what it held goes a few frames on.
Backdrop.let_go = function (view)
	if not view then
		return
	end

	local ids = view._strategium_packages

	holders[view] = nil
	view._strategium_packages = nil

	if ids and #ids > 0 then
		letting_go[#letting_go + 1] = {
			ids = ids,
			frames = LET_GO_FRAMES,
		}
	end
end

local function release(ids)
	local packages = Managers.package

	if not packages then
		return
	end

	for _, id in ipairs(ids) do
		local ok, err = pcall(packages.release, packages, id)

		if not ok then
			mod:warning("couldn't let go of a scene package: %s", tostring(err))
		end
	end
end

-- Once a frame, on every screen (the mod's update, which runs with the mod
-- switched off too): what's due goes, and a view that closed without our
-- exit hook (switched off, its hooks with it) is let go of all the same.
Backdrop.update_packages = function ()
	for view in pairs(holders) do
		if view._destroyed then
			Backdrop.let_go(view)
		end
	end

	for i = #letting_go, 1, -1 do
		local entry = letting_go[i]

		entry.frames = entry.frames - 1

		if entry.frames <= 0 then
			table.remove(letting_go, i)
			release(entry.ids)
		end
	end
end

-- The mod unloading. On a mods reload the waiting ids' worlds are long gone,
-- so they go now (a view still standing keeps its own, for the reloaded mod
-- to let go of); as the game closes, the game lets go of everything itself.
Backdrop.unload_packages = function (exit_game)
	while #letting_go > 0 do
		local entry = table.remove(letting_go)

		if not exit_game then
			release(entry.ids)
		end
	end
end

-- The scene to build: the theme's room, or the one set apart from it,
-- unless it can't be.
Backdrop.wanted_scene = function ()
	local name = mod:is_enabled() and Theme and Theme.choice("scene") or "ship"
	local scene = Backdrop.SCENES[name or ""]

	-- (its package in and staying, for the scene to hold: see packages)
	if not scene or failed[name] or not loaded("level", scene.level) or not package_in(scene.level) then
		return "ship", nil
	end

	return name, scene
end

-- The shading for a scene's viewport: its own if loaded, else the
-- Mourningstar's (in use, so loaded).
local function scene_shading(scene)
	if loaded("shading_environment", scene.shading) then
		return scene.shading
	end

	return MENU_SHADING
end

-- ------------------------------------------------------------------ class rooms

-- A class room's figures: level units the game's own components make into
-- characters (PlayerCustomization dresses a body in its gear, NpcAnimation
-- poses it; a companion or an enemy likewise), which the world's component
-- system lists by name as the level spawns.
local FIGURES = {
	"PlayerCustomization",
	"NpcAnimation",
	"CompanionCustomization",
	"MinionCustomization",
	"CutsceneCharacter",
}

Backdrop.FIGURES = FIGURES

local function class_room(view)
	local scene = Backdrop.SCENES[view._strategium_scene or "ship"]

	return scene ~= nil and scene.class_room == true
end

-- Hides a class room's figures, each with everything linked to it (its
-- gear), the way the game hides its "new character" dummy. Returns them.
local function hide_figures(spawner)
	local ui = Managers.ui
	local extensions = ui and ui:world_extension_manager(spawner:world())
	local components = extensions and extensions:system("component_system")
	local hidden = {}

	if not components then
		return hidden
	end

	local done = {}

	for _, name in ipairs(FIGURES) do
		for _, unit in ipairs(components:get_units_from_component_name(name)) do
			if not done[unit] and Unit.alive(unit) then
				done[unit] = true
				hidden[#hidden + 1] = unit

				Unit.set_unit_visibility(unit, false, true)
			end
		end
	end

	return hidden
end

-- How far out from the middle of a room's view a point stands (0 the
-- middle, 1 the edge), or nil where its camera can't see it.
local function in_view(spawner, position)
	local start = spawner:boxed_camera_start_position():unbox()
	local rotation = spawner:boxed_camera_start_rotation():unbox()
	local offset = position - start
	local ahead = Vector3.dot(offset, Quaternion.forward(rotation))

	if ahead < 1 then
		return nil
	end

	local width, height = RESOLUTION_LOOKUP.width or 1920, RESOLUTION_LOOKUP.height or 1080
	local half_width = math.tan(Camera.vertical_fov(spawner:camera()) / 2) * (width / height) * ahead
	local out = math.abs(Vector3.dot(offset, Quaternion.right(rotation))) / half_width

	return out <= 1 and out or nil
end

-- Where a class room's operative stands: on its spot when the room's
-- camera sees it, else where the class pick's own figure stood, the one
-- nearest the middle of its view (the Veteran's spot is 23 m behind its
-- camera). Returns true when the spot moved.
local function place_spot(spawner, spot, figures)
	if in_view(spawner, Unit.world_position(spot, 1)) then
		return false
	end

	local best, nearest

	for _, unit in ipairs(figures) do
		local out = in_view(spawner, Unit.world_position(unit, 1))

		if out and (not nearest or out < nearest) then
			best, nearest = unit, out
		end
	end

	if not best then
		return false
	end

	Unit.set_local_position(spot, 1, Unit.world_position(best, 1))
	World.update_unit(spawner:world(), spot)

	return true
end

-- Turns a class room's spot to look back down its camera: the class pick
-- never stands anyone there, so which way it points is happenstance. The
-- operative faces out of the screen (Facing turns them from there), and
-- another mod's row of operatives lines up behind them.
local function face_camera(spawner, spot)
	local rotation = spawner:boxed_camera_start_rotation():unbox()
	local back = Vector3.flat(-Quaternion.forward(rotation))

	if Vector3.length(back) < 0.01 then
		return
	end

	Unit.set_local_rotation(spot, 1, Quaternion.look(Vector3.normalize(back), Vector3.up()))
	World.update_unit(spawner:world(), spot)
end

-- Where a class room's spot is from its camera, for the log: a room that
-- frames badly can be told from one that doesn't.
local function spot_report(view)
	local spawner = view._world_spawner
	local start = spawner:boxed_camera_start_position():unbox()
	local rotation = spawner:boxed_camera_start_rotation():unbox()
	local offset = Unit.world_position(view._spawn_point_unit, 1) - start

	return string.format("%.1f m ahead, %.1f m across, %.1f m up from the camera (field of view %.0f)", Vector3.dot(offset, Quaternion.forward(rotation)), Vector3.dot(offset, Quaternion.right(rotation)), Vector3.dot(offset, Quaternion.up(rotation)), math.deg(Camera.vertical_fov(spawner:camera())))
end

-- A class room, built: its figures hidden, its spot where the camera sees
-- it and turned (each on its own: if one fails, the room still stands).
local function clear_class_room(view, name, spawner)
	local hid, figures = pcall(hide_figures, spawner)
	local placed, moved = pcall(place_spot, spawner, view._spawn_point_unit, hid and figures or {})
	local turned, err = pcall(face_camera, spawner, view._spawn_point_unit)

	if not hid then
		mod:warning("%s: the room's figures stay (%s)", name, tostring(figures))
	end

	if not placed then
		mod:warning("%s: the spot stays where it is (%s)", name, tostring(moved))
	end

	if not turned then
		mod:warning("%s: the spot isn't turned (%s)", name, tostring(err))
	end

	local measured, where = pcall(spot_report, view)

	mod:info("%s: %s figure(s) hidden; the spot%s is %s", name, hid and tostring(#figures) or "no", placed and moved and " (moved to where the class pick's figure stood)" or "", measured and where or "not measured")
end

-- The class rooms' cameras don't move: the framing that moves the creation
-- chambers' camera left theirs where they stood, in every room (seen in
-- game). So a class room is seen through a camera unit of our own, set
-- where the room's stands and seeing as it does (field of view, near and
-- far), which the framing moves.
local CAMERA_UNIT = "core/units/camera"

local function own_camera(world, room_camera)
	if not loaded("unit", CAMERA_UNIT) then
		return nil
	end

	local theirs = Unit.camera(room_camera, "camera")
	local unit = World.spawn_unit_ex(world, CAMERA_UNIT, nil, Unit.world_position(room_camera, 1), Unit.world_rotation(room_camera, 1))
	local ours = Unit.camera(unit, "camera")

	Camera.set_vertical_fov(ours, Camera.vertical_fov(theirs))
	Camera.set_near_range(ours, Camera.near_range(theirs))
	Camera.set_far_range(ours, Camera.far_range(theirs))

	return unit
end

-- Builds a showcase scene into the background view, standing in for
-- MainMenuBackgroundView._setup_background_world. Returns true when the
-- level handed over a camera and a spawn point.
local function build_scene(view, name, scene)
	-- first: no world of a room's outlasts its packages
	Backdrop.hold(view)

	local cameras = {}
	local camera_events = scene.camera_events or CAMERA_EVENTS

	view._strategium_scene_cameras = cameras
	view._strategium_class_frame = nil
	view._strategium_frame_said = nil

	for body_size, event_name in pairs(camera_events) do
		local method = "strategium_camera_" .. body_size

		view[method] = function (self, camera_unit)
			self:_unregister_event(event_name)

			if scene.class_room then
				local ok, own = pcall(own_camera, self._world_spawner:world(), camera_unit)

				camera_unit = ok and own or camera_unit
			end

			cameras[body_size] = camera_unit

			if not self._world_spawner:camera() and body_size == "human_sized" then
				self._world_spawner:create_viewport(camera_unit, MainMenuBackgroundViewSettings.viewport_name, MainMenuBackgroundViewSettings.viewport_type, MainMenuBackgroundViewSettings.viewport_layer, scene_shading(scene))
			end
		end

		view:_register_event(event_name, method)
	end

	view.strategium_spawn_point = function (self, spawn_point_unit)
		self:_unregister_event(SPAWN_EVENT)
		self:event_register_main_menu_spawn_point(spawn_point_unit)
	end

	view:_register_event(SPAWN_EVENT, "strategium_spawn_point")

	local spawner = UIWorldSpawner:new(MENU_WORLD, MainMenuBackgroundViewSettings.world_layer, MainMenuBackgroundViewSettings.timer_name, view.view_name)

	view._world_spawner = spawner

	if view._context then
		view._context.background_world_spawner = spawner
	end

	spawner:spawn_level(scene.level)

	-- The level's flow has run (it fires these as it spawns): whatever didn't
	-- arrive isn't coming.
	for _, event_name in pairs(camera_events) do
		view:_unregister_event(event_name)
	end

	view:_unregister_event(SPAWN_EVENT)

	if not cameras.human_sized and cameras.ogryn_sized then
		cameras.human_sized = cameras.ogryn_sized
		view[("strategium_camera_human_sized")](view, cameras.ogryn_sized)
	end

	local ok = spawner:camera() ~= nil and view._spawn_point_unit ~= nil

	if ok then
		-- The game hides and shows its "new character" dummy through this;
		-- the showcase rooms have none, so the spawn point stands in.
		view._dummy_unit = view._spawn_point_unit

		if scene.class_room then
			clear_class_room(view, name, spawner)
		end
	end

	return ok
end

-- Undoes a background world (what on_exit does, less the profile loaders).
local function tear_down(view)
	if view._profile_spawner then
		view._profile_spawner:destroy()

		view._profile_spawner = nil
	end

	if view._world_spawner then
		view._world_spawner:destroy()

		view._world_spawner = nil
	end

	-- (the world gone, what kept it standing can go)
	Backdrop.let_go(view)

	view._spawn_point_unit = nil
	view._companion_spawn_point_unit = nil
	view._dummy_unit = nil
	view._spawned_profile = nil
	view._screen_blurred = nil
	view._strategium_scene_cameras = nil
	view._strategium_body_size = nil
	view._strategium_class_frame = nil
	view._strategium_frame_said = nil
end

Backdrop.tear_down = tear_down

-- MainMenuBackgroundView._setup_background_world, with the scene chosen:
-- the game's own setup for the Mourningstar, the showcase room otherwise
-- (falling back to the Mourningstar if it can't be built).
Backdrop.setup_world = function (func, view)
	local name, scene = Backdrop.wanted_scene()

	view._strategium_scene = "ship"

	if scene then
		local ok, built = pcall(build_scene, view, name, scene)

		if ok and built then
			view._strategium_scene = name

			return
		end

		failed[name] = true

		mod:warning("the %s scene could not be built (%s); using the Mourningstar", name, ok and "no camera or spawn point" or tostring(built))
		pcall(tear_down, view)
	end

	return func(view)
end

-- Rebuilds the background world when the scene setting has changed (a
-- moment after, so stepping through the options doesn't rebuild at each).
local REBUILD_DELAY = 0.35

Backdrop.update_scene = function (view, dt)
	if not view or not view._world_spawner then
		return
	end

	local wanted = Backdrop.wanted_scene()

	-- (a world built before the mod loaded, or before a reload, is the game's)
	if wanted == (view._strategium_scene or "ship") then
		view._strategium_rebuild_t = nil

		return
	end

	view._strategium_rebuild_t = (view._strategium_rebuild_t or REBUILD_DELAY) - (dt or 0)

	if view._strategium_rebuild_t > 0 then
		return
	end

	view._strategium_rebuild_t = nil

	-- another mod's operatives go first, while their world still stands;
	-- if it can't let go of them, the world stays (and isn't tried again)
	if view._strategium_rebuild_blocked == wanted then
		return
	end

	if not Backdrop.release_scene_mod() then
		view._strategium_rebuild_blocked = wanted

		mod:warning("the scene stays: %s couldn't let go of its operatives", tostring(Backdrop.scene_taken()))

		return
	end

	local ok, err = pcall(function ()
		tear_down(view)
		view:_setup_background_world()
	end)

	if not ok then
		mod:error("could not change the scene: %s", tostring(err))
	end
end

local function body_size_of(archetype)
	local Breeds = require("scripts/settings/breed/breeds")
	local breed = archetype and Breeds[archetype.breed]

	return breed and breed.body_size == "ogryn_sized" and "ogryn_sized" or "human_sized"
end

-- The camera for this operative's body size, in a showcase room.
local function scene_camera(view, archetype)
	local cameras = view._strategium_scene_cameras

	if not cameras then
		return
	end

	local body_size = body_size_of(archetype)
	local unit = cameras[body_size] or cameras.human_sized

	if unit and body_size ~= view._strategium_body_size then
		local before = cameras[view._strategium_body_size or "human_sized"] or cameras.human_sized

		view._strategium_body_size = body_size

		-- (a room with one camera keeps it: changing to the camera already
		-- in use drops the framing, and the camera jumps before it eases back)
		-- The camera left behind is put back where the room put it, as the
		-- game's cosmetics shop changes cameras: the spawner moves the camera
		-- unit itself, and the next change to a camera starts from where its
		-- unit stands, so a camera left moved drifted further on every swap.
		if unit ~= before then
			view._world_spawner:change_camera_unit(unit, nil, true)
		end
	end
end

-- ------------------------------------------------------------------ framing

-- Distance: the camera's distance to the operative, scaled.
Backdrop.DISTANCE = {
	closer = 0.82,
	game = 1,
	further = 1.22,
}

-- Facing: the operative turned (radians; + turns them to their left).
Backdrop.FACING = {
	game = 0,
	left = 0.42,
	right = -0.42,
}

-- Centred (the default): the operative stands where the layout leaves room,
-- whatever the scene's camera does. The game's: the scene's own framing.
Backdrop.centred = function ()
	return mod:get("operative_across") ~= "game"
end

Backdrop.distance = function ()
	return Backdrop.DISTANCE[mod:get("operative_distance") or "game"] or 1
end

Backdrop.facing = function ()
	return Backdrop.FACING[mod:get("operative_facing") or "game"] or 0
end

local function lerp_offset(offset, t)
	if type(offset) == "table" then
		return math.lerp(offset[1], offset[2], t or 0.5)
	end

	return offset or 0
end

-- The operative's middle (a metre up from where they stand).
local MIDDLE = 1

-- How long the camera takes to a new framing, as the game moves it.
local CAMERA_TIME = 0.75

-- A class room's camera was set for its figures, not for anyone on its spot,
-- which can be anywhere in front of it: there the camera is framed from
-- scratch. It keeps its direction and its distance to the operative
-- (within NEAREST and FURTHEST), slides so their middle is where the layout
-- leaves room ("the game's" across: the middle of the screen), and zooms
-- so their whole height fills FILL of the screen: zooms rather than backs
-- off, the rooms being built for a narrow view from where their camera
-- stands.
local FILL = 0.74
local NEAREST = 4
local FURTHEST = 12

-- How tall the frame holds an operative: feet to a little over the head.
local STANDING = {
	human_sized = 1.9,
	ogryn_sized = 2.6,
}

Backdrop.FILL = FILL
Backdrop.STANDING = STANDING

-- The body size of the operative on the spot: the one the camera was last
-- moved for, or (another mod's operatives) the one picked in the list.
local function standing(view)
	local camera = not Backdrop.scene_taken() and view._strategium_camera
	local archetype = camera and camera.archetype

	if not archetype then
		local ui = Managers.ui
		local menu = ui and ui:view_instance("main_menu_view")
		local widgets = menu and menu._character_list_widgets
		local widget = widgets and widgets[menu._selected_character_list_index or 1]
		local profile = widget and widget.content and widget.content.profile

		archetype = profile and profile.archetype
	end

	return body_size_of(archetype)
end

local function frame_whole(view)
	local spawner = view._world_spawner
	local start = spawner:boxed_camera_start_position():unbox()
	local rotation = spawner:boxed_camera_start_rotation():unbox()
	local forward = Quaternion.forward(rotation)
	local right = Quaternion.right(rotation)
	local height = STANDING[standing(view)]
	local middle = Unit.world_position(view._spawn_point_unit, 1) + Vector3(0, 0, height / 2)
	local depth = math.clamp(Vector3.dot(middle - start, forward), NEAREST, FURTHEST)
	local tan_half = height / (FILL * 2 * depth) * Backdrop.distance()
	local width, screen_height = RESOLUTION_LOOKUP.width or 1920, RESOLUTION_LOOKUP.height or 1080
	local share = Backdrop.centred() and Layouts and Layouts.operative_across(nil, view) or 0
	local across = share * tan_half * (width / screen_height) * depth
	local offset = middle - forward * depth - right * across - start

	return Vector3.x(offset), Vector3.y(offset), Vector3.z(offset), math.deg(2 * math.atan(tan_half))
end

-- Once a room, in the console log: where a class room's framing put the
-- camera, or why it couldn't.
local function frame_said(view, ok, x, y, z, fov)
	if view._strategium_frame_said or not class_room(view) then
		return
	end

	view._strategium_frame_said = true

	if not ok then
		mod:warning("%s couldn't be framed: %s", tostring(view._strategium_scene), tostring(x))

		return
	end

	local rotation = view._world_spawner:boxed_camera_start_rotation():unbox()
	local offset = Vector3(x, y, z)

	mod:info("%s: framed, the camera %.1f m across, %.1f m up and %.1f m ahead of the room's, field of view %.0f", view._strategium_scene, Vector3.dot(offset, Quaternion.right(rotation)), Vector3.dot(offset, Quaternion.up(rotation)), Vector3.dot(offset, Quaternion.forward(rotation)), fov or 0)
end

-- The camera offset (world axes) that frames the operative as asked, on
-- top of a camera offset someone else chose (x, y, z: the game's per-class
-- offsets on the Mourningstar, none in a showcase room, or Enhanced
-- Character Selection's). Measured, not assumed: from the camera's start
-- pose and field of view, where the operative on the spawn point stands now
-- across the screen (a showcase room's camera puts them well to one side:
-- character creation has its menus on the left), and the camera slides so
-- they stand where the layout leaves room. A class room's camera is placed
-- from scratch instead, whatever offset was asked for (frame_whole).
Backdrop.frame = function (view, x, y, z)
	if class_room(view) then
		return frame_whole(view)
	end

	local spawner = view._world_spawner
	local centred = Backdrop.centred()
	local scale = Backdrop.distance()

	if not centred and scale == 1 then
		return x, y, z
	end

	local start = spawner:boxed_camera_start_position():unbox()
	local rotation = spawner:boxed_camera_start_rotation():unbox()
	local forward = Quaternion.forward(rotation)
	local right = Quaternion.right(rotation)
	local camera = start + Vector3(x, y, z)
	local feet = view._spawn_point_unit and Unit.world_position(view._spawn_point_unit, 1)

	if not feet then
		return x, y, z
	end

	local offset = feet + Vector3(0, 0, MIDDLE) - camera
	local depth = Vector3.dot(offset, forward)
	local lateral = Vector3.dot(offset, right)

	if depth < 0.5 then
		return x, y, z
	end

	-- Further or closer: back or forward along the view.
	local back = depth * (scale - 1)
	local new_depth = depth + back

	-- Across: half the view's width at that depth; the camera slides along
	-- its right so the operative's middle lands at the layout's share of it.
	local slide = 0

	if centred then
		local vfov = Camera.vertical_fov(spawner:camera())
		local width, height = RESOLUTION_LOOKUP.width or 1920, RESOLUTION_LOOKUP.height or 1080
		local half_width = math.tan(vfov / 2) * (width / height) * new_depth
		local share = Layouts and Layouts.operative_across(nil, view) or 0

		slide = lateral - share * half_width
	end

	local result = Vector3(x, y, z) - forward * back + right * slide

	return Vector3.x(result), Vector3.y(result), Vector3.z(result)
end

-- The game's own offset for an operative's class (on the Mourningstar; a
-- showcase room has none), framed as asked.
Backdrop.camera_offset = function (view, archetype, lerp_t)
	local in_scene = view._strategium_scene and view._strategium_scene ~= "ship"
	local offsets = not in_scene and archetype and archetype.main_menu_camera_offsets
	local x = offsets and lerp_offset(offsets.x, lerp_t) or 0
	local y = offsets and lerp_offset(offsets.y, lerp_t) or 0
	local z = offsets and lerp_offset(offsets.z, lerp_t) or 0

	return Backdrop.frame(view, x, y, z)
end

-- The framing on top of another mod's camera offset: Enhanced Character
-- Selection sets the menu world's camera offset itself, every frame, and
-- keeps the selected operative on the spawn point.
Backdrop.frame_other = function (spawner, dx, dy, dz)
	if spawner._world_name ~= MENU_WORLD or not mod:is_enabled() or not Backdrop.scene_taken() then
		return dx, dy, dz
	end

	local ui = Managers.ui
	local view = ui and ui:view_instance("main_menu_background_view")

	if not view or view._world_spawner ~= spawner then
		return dx, dy, dz
	end

	local ok, x, y, z, fov = pcall(Backdrop.frame, view, dx or 0, dy or 0, dz or 0)

	frame_said(view, ok, x, y, z, fov)

	if not ok then
		return dx, dy, dz
	end

	-- A class room's framing is all ours (its offsets are made for the
	-- Mourningstar): set again only when it changes (another operative
	-- picked, an option), and then eased there as the game moves its
	-- camera. Nothing back: it's on its way there already.
	if class_room(view) then
		local last = view._strategium_class_frame

		if last and math.abs(last[1] - x) + math.abs(last[2] - y) + math.abs(last[3] - z) < 0.001 and math.abs(last[4] - fov) < 0.01 then
			return nil
		end

		view._strategium_class_frame = {
			x,
			y,
			z,
			fov,
		}

		spawner:set_target_camera_fov(fov, CAMERA_TIME, math.easeOutCubic)

		return x, y, z, CAMERA_TIME, math.easeOutCubic
	end

	return x, y, z
end

-- MainMenuBackgroundView._move_camera, framed as asked (the game's own
-- while another mod has the operatives: it sets the camera itself, and
-- frame_other frames whatever it sets).
Backdrop.move_camera = function (func, view, archetype, lerp_t)
	if Backdrop.scene_taken() then
		view._strategium_camera = nil

		return func(view, archetype, lerp_t)
	end

	view._strategium_camera = {
		archetype = archetype,
		lerp_t = lerp_t,
	}

	local spawner = view._world_spawner

	if not mod:is_enabled() or not spawner or not archetype then
		return func(view, archetype, lerp_t)
	end

	pcall(scene_camera, view, archetype)

	local ok, x, y, z, fov = pcall(Backdrop.camera_offset, view, archetype, lerp_t)

	frame_said(view, ok, x, y, z, fov)

	if not ok then
		return func(view, archetype, lerp_t)
	end

	spawner:set_target_camera_offset(x, y, z, CAMERA_TIME, math.easeOutCubic)

	-- (a class room zooms too)
	if fov then
		spawner:set_target_camera_fov(fov, CAMERA_TIME, math.easeOutCubic)
	end
end

-- Frames the operative again (a framing option or the layout changed).
Backdrop.reframe = function ()
	local ui = Managers.ui
	local view = ui and ui:view_instance("main_menu_background_view")
	local args = view and view._strategium_camera

	if args then
		pcall(view._move_camera, view, args.archetype, args.lerp_t)
	end
end

-- After an operative spawns: turned as asked (the game turns them back to
-- 0 on every spawn). Not when another mod poses the operatives.
Backdrop.face = function (view)
	local spawner = view and view._profile_spawner

	if spawner and mod:is_enabled() and not Backdrop.scene_taken() then
		pcall(spawner.set_character_default_rotation, spawner, Backdrop.facing())
	end
end

-- ------------------------------------------------------------------ hooks

Backdrop.install = function ()
	mod:hook_safe(CLASS.UIWorldSpawner, "_shading_callback", function (self, world, shading_env)
		shade(self, shading_env)
	end)

	mod:hook(CLASS.MainMenuBackgroundView, "_setup_background_world", function (func, self)
		return Backdrop.setup_world(func, self)
	end)

	-- Character select closed, its world destroyed: a room's packages go.
	mod:hook_safe(CLASS.MainMenuBackgroundView, "on_exit", function (self)
		Backdrop.let_go(self)
	end)

	-- Another mod's camera offset on character select, framed as asked.
	mod:hook(CLASS.UIWorldSpawner, "set_target_camera_offset", function (func, self, dx, dy, dz, animation_time, func_ptr)
		local x, y, z, time, easing = Backdrop.frame_other(self, dx, dy, dz)

		if x == nil then
			return
		end

		return func(self, x, y, z, time or animation_time, easing or func_ptr)
	end)

	mod:hook_safe(CLASS.MainMenuBackgroundView, "_spawn_profile", function (self)
		Backdrop.face(self)
	end)

	-- The game shows its "new character" dummy when there are no operatives;
	-- in a showcase room the stand-in is the spawn point, which stays hidden.
	mod:hook(CLASS.MainMenuBackgroundView, "_show_dummy_unit", function (func, self)
		if self._strategium_scene and self._strategium_scene ~= "ship" then
			if self._profile_spawner then
				self._profile_spawner:destroy()

				self._profile_spawner = nil
			end

			self._presentation_profile = nil

			return
		end

		return func(self)
	end)
end

return Backdrop
