local mod = get_mod("strategium")

--[[
	Themes: the whole character select screen recoloured, the game's own
	pieces as much as the Strategium's.

	The game draws character select from its terminal palette
	(foundation/utilities/color.lua) in two families:
	  * the greens, hue 93-120: panels, frames, text, icons, buttons
	  * the golds, hue 29-45: whatever is selected, key values, warnings
	and in baked-colour brass art drawn with a white tint (the panel frames,
	the screen's corners, Start's frame).

	A theme is a preset of modules, and any module can be set apart from it:
	  interface   what the greens become, everywhere on the screen
	  tiles       what the Strategium's rooms become (default: the interface)
	  highlight   what the golds become; also the Strategium's accent
	  text        what the greens become in text (default: the interface)
	  panels      how solid the panel fills are (smoked: near-black, with a
	              shade under each big panel)
	  metal       a tint over the brass art
	  frames      which parts of every frame show: line, corner brackets,
	              a glow round the rooms
	  corners     the screen's corner pieces: the ship's brass, a class's
	              own set from class selection, or none
	  lettering   the Strategium's typeface, from the game's own fonts
	  backdrop    the light on the scene (strategium_backdrop)
	  particles   dust, embers, snow, ash or motes (strategium_backdrop)
	  scan line   the deck's scan line
	  scene       the room behind the operative (strategium_backdrop), so
	              a theme is a whole look: each has a room of its own, and
	              a room can serve more than one theme

	A colour module is a key colour. The game's own key is its body-text
	green; a theme's key moves every green by the same turn of hue and
	scales its saturation by key over the game's, keeping each green's
	lightness. So the palette keeps its shape (dark fills stay dark, text
	stays bright) and the game's key gives back the game's palette exactly.

	How colours change on screen. Every widget on character select (the
	game's, ours, the operative list's entries, the button hints) is adopted
	once, and every colour field of its styles is themed from the colour it
	was first given. On this screen the game's change functions only ever
	copy and blend between a style's own fields (default_color, hover_color,
	selected_color, ...), so theming the fields themes what they draw, with
	nothing to do per frame. The Strategium paints its accent straight into
	what is drawn, every frame, from the highlight. Styles marked
	theme_exempt (the difficulty pips, whose colours mean danger) are left
	alone. Styles are copied per widget (UIWidget.init), so nothing here
	reaches another screen.
--]]

local Theme = {}

-- ------------------------------------------------------------------ colour maths

local floor, min, max, abs = math.floor, math.min, math.max, math.abs

local function round(v)
	return floor(v + 0.5)
end

local function clamp(v, lo, hi)
	return v < lo and lo or v > hi and hi or v
end

local function rgb_to_hsl(r, g, b)
	r, g, b = r / 255, g / 255, b / 255

	local hi, lo = max(r, g, b), min(r, g, b)
	local l = (hi + lo) / 2

	if hi == lo then
		return 0, 0, l
	end

	local d = hi - lo
	local s = l > 0.5 and d / (2 - hi - lo) or d / (hi + lo)
	local h

	if hi == r then
		h = (g - b) / d + (g < b and 6 or 0)
	elseif hi == g then
		h = (b - r) / d + 2
	else
		h = (r - g) / d + 4
	end

	return h * 60, s, l
end

local function hue_to_channel(p, q, t)
	if t < 0 then
		t = t + 1
	elseif t > 1 then
		t = t - 1
	end

	if t < 1 / 6 then
		return p + (q - p) * 6 * t
	elseif t < 1 / 2 then
		return q
	elseif t < 2 / 3 then
		return p + (q - p) * (2 / 3 - t) * 6
	end

	return p
end

local function hsl_to_rgb(h, s, l)
	if s <= 0 then
		local v = round(l * 255)

		return v, v, v
	end

	local q = l < 0.5 and l * (1 + s) or l + s - l * s
	local p = 2 * l - q

	h = (h % 360) / 360

	return round(hue_to_channel(p, q, h + 1 / 3) * 255), round(hue_to_channel(p, q, h) * 255), round(hue_to_channel(p, q, h - 1 / 3) * 255)
end

Theme.rgb_to_hsl = rgb_to_hsl
Theme.hsl_to_rgb = hsl_to_rgb

-- How much a colour belongs to a hue band: 1 inside, fading to 0 over
-- `soft` degrees either side; the faintest greys belong to no band.
local function band_weight(h, s, band)
	if s < band.min_s then
		return 0
	end

	local w

	if h >= band.from and h <= band.to then
		w = 1
	elseif h < band.from then
		w = 1 - (band.from - h) / band.soft
	else
		w = 1 - (h - band.to) / band.soft
	end

	if band.full_s and s < band.full_s then
		w = w * (s - band.min_s) / (band.full_s - band.min_s)
	end

	return w > 0 and w or 0
end

-- The game's greens (terminal_background 120 ... terminal_corner 93) and
-- golds (terminal_icon_selected 29 ... terminal_stat_bar_background 45).
local GREENS = {
	from = 80,
	to = 135,
	soft = 20,
	min_s = 0.012,
}
local GOLDS = {
	from = 27,
	to = 50,
	soft = 8,
	min_s = 0.15,
	full_s = 0.3,
}

Theme.GREENS = GREENS
Theme.GOLDS = GOLDS

-- The game's keys: its body-text green, its selected gold.
local GREEN_KEY = {
	169,
	191,
	153,
}
local GOLD_KEY = {
	250,
	189,
	73,
}

Theme.GREEN_KEY = GREEN_KEY
Theme.GOLD_KEY = GOLD_KEY

-- The panel fills (backgrounds, gradients, grids): what "panels" changes.
local FILLS = {
	[49 * 65536 + 56 * 256 + 49] = true,
	[101 * 65536 + 133 * 256 + 96] = true,
	[90 * 65536 + 115 * 256 + 83] = true,
	[67 * 65536 + 75 * 256 + 64] = true,
}

Theme.is_fill = function (r, g, b)
	return FILLS[r * 65536 + g * 256 + b] == true
end

-- How much of the family's own spread of hues a theme keeps. The game's
-- greens run 93-120 round its key's 95: turned whole to a warm key, the
-- fills (107-120) would land well off it (ochre fills come out olive), so a
-- theme keeps half the spread; the game's own theme all of it.
local SPREAD = 0.5

-- A target made from a key colour: the turn of hue, the saturation scale
-- and (within limits) the lightness scale that carry the game's key there.
local function target_from_key(key, reference, light_limits)
	local kh, ks, kl = rgb_to_hsl(key[1], key[2], key[3])
	local rh, rs, rl = rgb_to_hsl(reference[1], reference[2], reference[3])
	local same = key[1] == reference[1] and key[2] == reference[2] and key[3] == reference[3]

	return {
		turn = same and 0 or kh - rh,
		around = rh,
		spread = same and 1 or SPREAD,
		sat = same and 1 or rs > 0 and ks / rs or 1,
		light = same and 1 or clamp(kl / rl, light_limits[1], light_limits[2]),
	}
end

Theme.target_from_key = target_from_key

local function identity(target)
	return target.turn == 0 and target.sat == 1 and target.light == 1 and (target.spread or 1) == 1
end

-- The themed rgb of one colour: retinted by its family's target, by the
-- weight it belongs to that family. The game's own target gives the colour
-- back exactly (no round trip through hsl).
local function retint(r, g, b, h, s, l, target, weight)
	if identity(target) then
		return r, g, b
	end

	-- the key's hue, plus what's left of this colour's own offset from the
	-- family's key (hues measured the short way round)
	local offset = ((h - (target.around or h)) + 180) % 360 - 180
	local hue = (target.around or h) + target.turn + offset * (target.spread or 1)
	local nr, ng, nb = hsl_to_rgb(hue, clamp(s * target.sat, 0, 1), clamp(l * target.light, 0, 1))

	if weight >= 1 then
		return nr, ng, nb
	end

	return round(r + (nr - r) * weight), round(g + (ng - g) * weight), round(b + (nb - b) * weight)
end

-- ------------------------------------------------------------------ the modules

-- Colours a module can be set to, by name; "custom" reads a colour picker.
local SWATCHES = {
	terminal = {
		169,
		191,
		153,
	},
	crimson = {
		214,
		120,
		118,
	},
	blood = {
		200,
		90,
		84,
	},
	rust = {
		212,
		128,
		92,
	},
	ochre = {
		214,
		170,
		96,
	},
	violet = {
		176,
		158,
		210,
	},
	ice = {
		150,
		184,
		208,
	},
	teal = {
		136,
		196,
		186,
	},
	steel = {
		150,
		168,
		192,
	},
	ash = {
		178,
		178,
		176,
	},
}

local TEXTS = {
	bone = {
		232,
		224,
		206,
	},
	parchment = {
		228,
		208,
		168,
	},
	white = {
		236,
		236,
		236,
	},
	lilac = {
		218,
		208,
		236,
	},
}

local HIGHLIGHTS = {
	gold = {
		250,
		189,
		73,
	},
	red = {
		222,
		78,
		60,
	},
	crimson = {
		214,
		52,
		64,
	},
	amber = {
		240,
		146,
		56,
	},
	green = {
		128,
		214,
		104,
	},
	cyan = {
		92,
		214,
		226,
	},
	blue = {
		112,
		168,
		255,
	},
	violet = {
		184,
		128,
		255,
	},
	silver = {
		208,
		218,
		232,
	},
	white = {
		244,
		240,
		232,
	},
}

-- The class colours for "match the operative's class" (the game has none;
-- these are ours).
local CLASS_HIGHLIGHT = {
	veteran = "gold",
	zealot = "red",
	psyker = "blue",
	ogryn = "amber",
	adamant = "silver",
	broker = "green",
	cryptic = "violet",
}

Theme.CLASS_HIGHLIGHT = CLASS_HIGHLIGHT

-- Panel fills: alpha, lightness and saturation scales for the backgrounds,
-- and the shade under each big panel (its black's alpha).
local FILL_STYLES = {
	glass = {
		alpha = 1,
		light = 1,
	},
	solid = {
		alpha = 1.7,
		light = 0.72,
	},
	dark = {
		alpha = 1.6,
		light = 0.42,
	},
	faint = {
		alpha = 0.5,
		light = 1,
	},
	-- Improved Character Menu's look: the fills near-black and nearly
	-- colourless (the panel's 90,115,83 to about 24,26,24) at the game's own
	-- alpha, and a 35% black under each big panel, so the room behind shows
	-- at about half its light (the game's panel material shows its colour at
	-- only about a fifth, so a darker colour alone would barely show).
	smoked = {
		alpha = 1,
		light = 0.25,
		sat = 0.2,
		shade = 90,
		-- (the faint grid behind rooms and tiles goes with the fills)
		grid = true,
	},
}

-- Tiles: a key colour and a fill, or as the interface.
local TILE_STYLES = {
	brass = {
		key = {
			214,
			178,
			118,
		},
		fill = "solid",
	},
	dark = {
		key = {
			168,
			172,
			166,
		},
		fill = "dark",
	},
}

-- Metal: a multiply over the brass art. A cool tint takes the yellow out of
-- brass (a tint can only darken, so steel and iron read darker than brass).
local METALS = {
	brass = {
		255,
		255,
		255,
	},
	bronze = {
		255,
		204,
		172,
	},
	gilded = {
		255,
		238,
		168,
	},
	steel = {
		150,
		178,
		255,
	},
	iron = {
		104,
		108,
		118,
	},
	verdigris = {
		150,
		214,
		196,
	},
}

-- Frames: which parts of every frame on the screen show (the game draws a
-- frame as a 2-unit line, frame_tile_2px, and corner brackets,
-- frame_corner_2px: its own list, buttons and Start as much as the
-- Strategium), and whether the Strategium's rooms glow (the game's
-- frame_glow_01, as its news cards use it).
local FRAMES = {
	terminal = {
		line = true,
		corners = true,
	},
	brackets = {
		line = false,
		corners = true,
	},
	outline = {
		line = true,
		corners = false,
	},
	clean = {
		line = false,
		corners = false,
	},
	glow = {
		line = true,
		corners = true,
		glow = true,
	},
}

-- Corners: the screen's four corner pieces (main_menu_view_definitions'
-- metal_corners): the ship's brass, a class's own set (class selection swaps
-- between every class's set, UISettings.inventory_frames_by_archetype, with
-- nothing loaded, and character select keeps class selection loaded), the
-- operative's own class's set, or none.
local CORNERS = {
	metal = true,
	class = true,
	veteran = true,
	zealot = true,
	psyker = true,
	ogryn = true,
	adamant = true,
	broker = true,
	cryptic = true,
	none = true,
}

-- Class selection draws every class's set at these sizes.
local CLASS_CORNER_SIZE = {
	upper = {
		130,
		272,
	},
	lower = {
		70,
		202,
	},
}

Theme.CLASS_CORNER_SIZE = CLASS_CORNER_SIZE

local frames_by_archetype

-- A class's corner set (left and right, upper and lower), if the game has it.
-- (Looked up until found: too early in the boot, it is asked for again.)
local function class_corners(name)
	if not frames_by_archetype then
		local ok, settings = pcall(require, "scripts/settings/ui/ui_settings")

		frames_by_archetype = ok and type(settings) == "table" and type(settings.inventory_frames_by_archetype) == "table" and settings.inventory_frames_by_archetype or nil
	end

	local set = frames_by_archetype and frames_by_archetype[name or ""]

	if type(set) == "table" and type(set.left_upper) == "string" and type(set.right_upper) == "string" and type(set.left_lower) == "string" and type(set.right_lower) == "string" then
		return set
	end

	return nil
end

Theme.class_corners = class_corners

-- Lettering: the Strategium's typeface, from the game's own fonts (every one
-- is registered for every language: ui_fonts_definitions); how wide it runs
-- against the game's Proxima (fitting text starts from that estimate, then
-- takes the game's own measurement if wider), and whether it draws only
-- capitals (Machine, as the game's boss names and big headers use it), so
-- text is estimated as capitals.
local LETTERING = {
	proxima = {
		font = "proxima_nova_bold",
		width = 1,
	},
	novarese = {
		font = "itc_novarese_bold",
		width = 1.06,
	},
	machine = {
		font = "machine_medium",
		width = 1.12,
		caps = true,
	},
	mono = {
		font = "mono_tide_bold",
		width = 1.24,
	},
	friz = {
		font = "friz_quadrata",
		width = 1.14,
	},
}

-- Particles, drawn by strategium_backdrop.
local PARTICLES = {
	none = true,
	dust = true,
	embers = true,
	snow = true,
	ash = true,
	motes = true,
}

Theme.FRAMES = FRAMES
Theme.CORNERS = CORNERS
Theme.LETTERING = LETTERING
Theme.PARTICLES = PARTICLES
Theme.SWATCHES = SWATCHES
Theme.TEXTS = TEXTS
Theme.HIGHLIGHTS = HIGHLIGHTS
Theme.FILL_STYLES = FILL_STYLES
Theme.TILE_STYLES = TILE_STYLES
Theme.METALS = METALS

-- The base themes: a value for every module, a room each (the class rooms'
-- themes wear their class's corners).
local PRESETS = {
	mourningstar = {
		interface = "terminal",
		tiles = "interface",
		highlight = "gold",
		text = "interface",
		panels = "glass",
		metal = "brass",
		frames = "terminal",
		corners = "metal",
		lettering = "proxima",
		particles = "none",
		backdrop = "game",
		scan_line = "faint",
		scene = "ship",
	},
	-- The game's own look made dark and see-through: Mourningstar with smoked
	-- panels, the frames' line without corner brackets, no scan line.
	shadow = {
		interface = "terminal",
		tiles = "interface",
		highlight = "gold",
		text = "interface",
		panels = "smoked",
		metal = "brass",
		frames = "outline",
		corners = "metal",
		lettering = "proxima",
		particles = "none",
		backdrop = "game",
		scan_line = "off",
		scene = "ship",
	},
	-- (character creation's chamber is where the Inquisition processes you)
	inquisition = {
		interface = "crimson",
		tiles = "dark",
		highlight = "silver",
		text = "bone",
		panels = "dark",
		metal = "iron",
		frames = "outline",
		corners = "metal",
		lettering = "machine",
		particles = "dust",
		backdrop = "night",
		scan_line = "off",
		scene = "creation",
	},
	mechanicus = {
		interface = "rust",
		tiles = "interface",
		highlight = "amber",
		text = "parchment",
		panels = "solid",
		metal = "bronze",
		frames = "brackets",
		corners = "cryptic",
		lettering = "mono",
		particles = "embers",
		backdrop = "forge",
		scan_line = "normal",
		scene = "foundry",
	},
	frost = {
		interface = "ice",
		tiles = "interface",
		highlight = "white",
		text = "white",
		panels = "glass",
		metal = "steel",
		frames = "outline",
		corners = "veteran",
		lettering = "friz",
		particles = "snow",
		backdrop = "frost",
		scan_line = "faint",
		scene = "class_veteran",
	},
	ecclesiarchy = {
		interface = "ochre",
		tiles = "brass",
		highlight = "crimson",
		text = "bone",
		panels = "solid",
		metal = "gilded",
		frames = "glow",
		corners = "zealot",
		lettering = "novarese",
		particles = "motes",
		backdrop = "candle",
		scan_line = "off",
		scene = "class_zealot",
	},
	warp = {
		interface = "violet",
		tiles = "interface",
		highlight = "cyan",
		text = "lilac",
		panels = "dark",
		metal = "iron",
		frames = "glow",
		corners = "psyker",
		lettering = "proxima",
		particles = "motes",
		backdrop = "warp",
		scan_line = "faint",
		scene = "class_psyker",
	},
	ash = {
		interface = "ash",
		tiles = "dark",
		highlight = "gold",
		text = "white",
		panels = "dark",
		metal = "iron",
		frames = "clean",
		corners = "ogryn",
		lettering = "proxima",
		particles = "ash",
		backdrop = "night",
		scan_line = "off",
		scene = "class_ogryn",
	},
	arbites = {
		interface = "steel",
		tiles = "dark",
		highlight = "blue",
		text = "white",
		panels = "dark",
		metal = "steel",
		frames = "outline",
		corners = "adamant",
		lettering = "machine",
		particles = "dust",
		backdrop = "precinct",
		scan_line = "normal",
		scene = "class_adamant",
	},
	-- (Heretic until 1.4.0: the same look, now the Hive Scum's den)
	underhive = {
		interface = "blood",
		tiles = "interface",
		highlight = "red",
		text = "bone",
		panels = "dark",
		metal = "bronze",
		frames = "brackets",
		corners = "broker",
		lettering = "novarese",
		particles = "embers",
		backdrop = "blood",
		scan_line = "faint",
		scene = "class_broker",
	},
	skitarii = {
		interface = "teal",
		tiles = "dark",
		highlight = "red",
		text = "parchment",
		panels = "dark",
		metal = "verdigris",
		frames = "brackets",
		corners = "cryptic",
		lettering = "mono",
		particles = "motes",
		backdrop = "data",
		scan_line = "normal",
		scene = "class_cryptic",
	},
}

Theme.PRESETS = PRESETS
-- (in the order of their rooms: the Mourningstar, character creation's
-- chambers, then the class pick's rooms in its own order)
Theme.PRESET_ORDER = {
	"mourningstar",
	"shadow",
	"inquisition",
	"mechanicus",
	"frost",
	"ecclesiarchy",
	"warp",
	"ash",
	"arbites",
	"underhive",
	"skitarii",
}

-- Themes saved under an older name.
Theme.RENAMED = {
	heretic = "underhive",
}

-- Each module: its setting, the choices it offers besides "theme" (and
-- "custom" where it has a colour picker), its custom colour's setting, and
-- the prefix its choices' names take (value_<prefix><choice>).
Theme.MODULES = {
	{
		id = "interface",
		setting = "theme_interface",
		choices = {
			"terminal",
			"crimson",
			"blood",
			"rust",
			"ochre",
			"violet",
			"ice",
			"teal",
			"steel",
			"ash",
		},
		custom = "theme_interface_custom",
	},
	{
		id = "tiles",
		setting = "theme_tiles",
		choices = {
			"interface",
			"brass",
			"dark",
			"terminal",
			"crimson",
			"blood",
			"rust",
			"ochre",
			"violet",
			"ice",
			"teal",
			"steel",
			"ash",
		},
		custom = "theme_tiles_custom",
	},
	{
		id = "highlight",
		setting = "theme_highlight",
		choices = {
			"gold",
			"red",
			"crimson",
			"amber",
			"green",
			"cyan",
			"blue",
			"violet",
			"silver",
			"white",
			"class",
		},
		custom = "theme_highlight_custom",
	},
	{
		id = "text",
		setting = "theme_text",
		choices = {
			"interface",
			"bone",
			"parchment",
			"white",
			"lilac",
		},
		custom = "theme_text_custom",
	},
	{
		id = "panels",
		setting = "theme_panels",
		choices = {
			"glass",
			"solid",
			"dark",
			"faint",
			"smoked",
		},
	},
	{
		id = "metal",
		setting = "theme_metal",
		choices = {
			"brass",
			"bronze",
			"gilded",
			"steel",
			"iron",
			"verdigris",
		},
		custom = "theme_metal_custom",
	},
	{
		id = "frames",
		setting = "theme_frames",
		prefix = "frames_",
		choices = {
			"terminal",
			"brackets",
			"outline",
			"clean",
			"glow",
		},
	},
	{
		id = "corners",
		setting = "theme_corners",
		prefix = "corners_",
		choices = {
			"metal",
			"class",
			"veteran",
			"zealot",
			"psyker",
			"ogryn",
			"adamant",
			"broker",
			"cryptic",
			"none",
		},
	},
	{
		id = "lettering",
		setting = "theme_lettering",
		prefix = "lettering_",
		choices = {
			"proxima",
			"novarese",
			"machine",
			"mono",
			"friz",
		},
	},
	{
		id = "backdrop",
		setting = "theme_backdrop",
		choices = {
			"game",
			"night",
			"forge",
			"candle",
			"warp",
			"frost",
			"blood",
			"precinct",
			"data",
		},
	},
	{
		id = "particles",
		setting = "theme_particles",
		prefix = "particles_",
		choices = {
			"none",
			"dust",
			"embers",
			"snow",
			"ash",
			"motes",
		},
	},
	{
		id = "scan_line",
		setting = "scan_line",
		choices = {
			"off",
			"faint",
			"normal",
		},
	},
	-- (strategium_backdrop's SCENE_ORDER: kept in step by the harness)
	{
		id = "scene",
		setting = "scene",
		choices = {
			"ship",
			"creation",
			"foundry",
			"class_veteran",
			"class_zealot",
			"class_psyker",
			"class_ogryn",
			"class_adamant",
			"class_broker",
			"class_cryptic",
		},
	},
}

Theme.MODULES_BY_ID = {}

-- (what each module offers, to tell a value saved by an older version)
for _, module in ipairs(Theme.MODULES) do
	Theme.MODULES_BY_ID[module.id] = module
	module.offers = {
		custom = module.custom ~= nil,
	}

	for _, choice in ipairs(module.choices) do
		module.offers[choice] = true
	end
end

-- The custom colour pickers' defaults: the game's own colours, so opening
-- one starts from what the screen shows.
Theme.CUSTOM_DEFAULTS = {
	theme_interface_custom = {
		255,
		169,
		191,
		153,
	},
	theme_tiles_custom = {
		255,
		169,
		191,
		153,
	},
	theme_highlight_custom = {
		255,
		250,
		189,
		73,
	},
	theme_text_custom = {
		255,
		216,
		229,
		207,
	},
	theme_metal_custom = {
		255,
		255,
		255,
		255,
	},
}

-- ------------------------------------------------------------------ resolving the settings

Theme.preset_name = function ()
	local name = mod:get("theme")

	name = Theme.RENAMED[name or ""] or name

	return PRESETS[name or ""] and name or "mourningstar"
end

-- A module's value: its own setting, or the base theme's (also for a
-- value an older version saved that's no longer offered).
Theme.choice = function (id)
	local module = Theme.MODULES_BY_ID[id]
	local value = module and mod:get(module.setting)

	if value == nil or value == "theme" or not module.offers[value] then
		return PRESETS[Theme.preset_name()][id]
	end

	return value
end

local function picked(setting)
	local value = mod:get(setting)

	if type(value) == "table" and #value >= 4 then
		return {
			value[2],
			value[3],
			value[4],
		}
	end

	local default = Theme.CUSTOM_DEFAULTS[setting]

	return {
		default[2],
		default[3],
		default[4],
	}
end

-- The live state the rest of the mod reads. Rebuilt on every setting change
-- (Theme.refresh); `version` tells the screen to re-theme.
Theme.state = {
	version = 1,
}

local function key_of(id, choice, table_)
	if choice == "custom" then
		return picked(Theme.MODULES_BY_ID[id].custom)
	end

	return table_[choice]
end

-- Lightness limits: the interface may lighten or darken a little, text
-- barely (it must stay readable), a highlight a lot (silver and white must
-- shine).
local INTERFACE_LIGHT = {
	0.85,
	1.15,
}
local TEXT_LIGHT = {
	0.92,
	1.1,
}
local HIGHLIGHT_LIGHT = {
	0.7,
	1.5,
}

-- The highlight's key colour for this operative.
Theme.highlight_key = function (archetype_name)
	local choice = Theme.choice("highlight")

	if choice == "class" then
		return HIGHLIGHTS[CLASS_HIGHLIGHT[archetype_name or ""] or "gold"]
	end

	return key_of("highlight", choice, HIGHLIGHTS) or HIGHLIGHTS.gold
end

-- The corner set in force: a class's name, "metal" or "none" ("class" is the
-- operative's; a set the game doesn't have falls back to the brass).
local function corner_set_for(corners, archetype_name)
	if corners == "class" then
		corners = archetype_name or ""
	end

	if corners == "metal" or corners == "none" then
		return corners
	end

	return class_corners(corners) and corners or "metal"
end

Theme.corner_set_for = corner_set_for

Theme.resolve = function (archetype_name)
	local interface_key = key_of("interface", Theme.choice("interface"), SWATCHES) or GREEN_KEY
	local interface = target_from_key(interface_key, GREEN_KEY, INTERFACE_LIGHT)
	local fill = FILL_STYLES[Theme.choice("panels")] or FILL_STYLES.glass

	interface.fill = fill

	local tiles_choice = Theme.choice("tiles")
	local tiles

	if tiles_choice == "interface" then
		tiles = interface
	else
		local style = TILE_STYLES[tiles_choice]
		local key = style and style.key or key_of("tiles", tiles_choice, SWATCHES) or interface_key

		tiles = target_from_key(key, GREEN_KEY, INTERFACE_LIGHT)
		tiles.fill = style and FILL_STYLES[style.fill] or fill
	end

	local text_choice = Theme.choice("text")
	local text

	if text_choice ~= "interface" then
		text = target_from_key(key_of("text", text_choice, TEXTS) or GREEN_KEY, GREEN_KEY, TEXT_LIGHT)
	end

	local highlight = target_from_key(Theme.highlight_key(archetype_name), GOLD_KEY, HIGHLIGHT_LIGHT)
	local metal_choice = Theme.choice("metal")
	local metal = key_of("metal", metal_choice, METALS) or METALS.brass
	local corners = Theme.choice("corners")

	corners = CORNERS[corners or ""] and corners or "metal"

	return {
		preset = Theme.preset_name(),
		interface = interface,
		tiles = tiles,
		text = text,
		highlight = highlight,
		metal = metal,
		metal_identity = metal[1] == 255 and metal[2] == 255 and metal[3] == 255,
		backdrop = Theme.choice("backdrop"),
		scan_line = Theme.choice("scan_line"),
		frames = FRAMES[Theme.choice("frames")] and Theme.choice("frames") or "terminal",
		corners = corners,
		corner_set = corner_set_for(corners, archetype_name),
		lettering = LETTERING[Theme.choice("lettering")] and Theme.choice("lettering") or "proxima",
		particles = PARTICLES[Theme.choice("particles")] and Theme.choice("particles") or "none",
	}
end

-- ------------------------------------------------------------------ theming a colour

local CACHE = {}
local CACHE_SIZE = 0

local function cache_clear()
	CACHE = {}
	CACHE_SIZE = 0
end

-- channel: "interface" or "tiles"; text: a text pass; grid: a line of the
-- grid behind rooms and tiles (a fill where the panels take the grid with
-- them); returns themed rgb and the alpha scale (the panels' fill).
Theme.theme_rgb = function (r, g, b, channel, text, grid)
	local key = ((r * 256 + g) * 256 + b) * 8 + (grid and 4 or 0) + (channel == "tiles" and 2 or 0) + (text and 1 or 0)
	local hit = CACHE[key]

	if hit then
		return hit[1], hit[2], hit[3], hit[4]
	end

	local state = Theme.current
	local h, s, l = rgb_to_hsl(r, g, b)
	local nr, ng, nb, alpha_scale = r, g, b, 1
	local gold = band_weight(h, s, GOLDS)

	if gold > 0 then
		nr, ng, nb = retint(r, g, b, h, s, l, state.highlight, gold)
	else
		local green = band_weight(h, s, GREENS)

		if green > 0 then
			local target = channel == "tiles" and state.tiles or state.interface

			if text and state.text then
				target = state.text
			end

			local fill = target.fill
			local is_fill = FILLS[r * 65536 + g * 256 + b] or grid and fill and fill.grid

			fill = not text and is_fill and fill or nil

			if fill then
				-- a fill: the panels' lightness (and saturation) on top of
				-- the colour's own
				nr, ng, nb = retint(r, g, b, h, s, l, {
					turn = target.turn,
					around = target.around,
					spread = target.spread,
					sat = target.sat * (fill.sat or 1),
					light = target.light * fill.light,
				}, green)
				alpha_scale = fill.alpha
			else
				nr, ng, nb = retint(r, g, b, h, s, l, target, green)
			end
		end
	end

	if CACHE_SIZE > 4096 then
		cache_clear()
	end

	CACHE[key] = {
		nr,
		ng,
		nb,
		alpha_scale,
	}
	CACHE_SIZE = CACHE_SIZE + 1

	return nr, ng, nb, alpha_scale
end

-- ------------------------------------------------------------------ the screen

-- The brass art, tinted by the metal module (the game draws all of it with a
-- white tint; research: main_menu_view_definitions, button_pass_templates).
local METAL_TEXTURES = {
	["content/ui/materials/frames/character_selection_top"] = true,
	["content/ui/materials/frames/character_selection_bottom"] = true,
	["content/ui/materials/frames/screen/metal_01_upper"] = true,
	["content/ui/materials/frames/screen/metal_01_lower"] = true,
	["content/ui/materials/buttons/ready_active"] = true,
	["content/ui/materials/buttons/ready_idle"] = true,
	["content/ui/materials/dividers/horizontal_frame_big_lower"] = true,
}

Theme.METAL_TEXTURES = METAL_TEXTURES

-- The parts of a frame (FRAMES): the line and the corner brackets every
-- terminal frame on the screen is drawn with, and the glow round the
-- Strategium's rooms. Passes drawn in the accent to say something is waiting
-- (style ids "attention...") always show.
local FRAME_PARTS = {
	["content/ui/materials/frames/frame_tile_2px"] = "line",
	["content/ui/materials/frames/frame_corner_2px"] = "corners",
	["content/ui/materials/frames/frame_glow_01"] = "glow",
}

Theme.FRAME_PARTS = FRAME_PARTS

-- What a pass draws (a texture's name, a text). The game keeps it in the
-- widget's content, under the pass's value_id (inside its content_id table
-- when it has one), not on the pass (ui_widget.lua add_definition_pass).
local function pass_value(widget, pass)
	local id = pass.value_id
	local content = widget.content

	if not id or type(content) ~= "table" then
		return nil
	end

	if pass.content_id and type(content[pass.content_id]) == "table" then
		content = content[pass.content_id]
	end

	return content[id]
end

Theme.pass_value = pass_value

local WHITE = {
	255,
	255,
	255,
	255,
}

-- Per style table, per colour field: the colour the game (or the Strategium)
-- gave it, before any theme. Weak, so dropped with the widget.
local ORIGINALS = setmetatable({}, {
	__mode = "k",
})

local function copy4(from, to)
	to[1], to[2], to[3], to[4] = from[1], from[2], from[3], from[4]
end

local function is_color(value)
	return type(value) == "table" and type(value[1]) == "number" and type(value[2]) == "number" and type(value[3]) == "number" and type(value[4]) == "number"
end

-- The colour fields of a style: every "...color" key holding a colour.
-- These are the sources the game's change functions copy and blend from
-- (default_color, hover_color, selected_color, disabled_color, idle_color,
-- highlight_color, default_text_color, ...) as well as what is drawn
-- (color, text_color).
local function color_fields(style)
	local fields = {}

	for key, value in pairs(style) do
		if type(key) == "string" and string.sub(key, -5) == "color" and is_color(value) then
			fields[#fields + 1] = key
		end
	end

	return fields
end

local function originals_of(style)
	local saved = ORIGINALS[style]

	if not saved then
		saved = {}

		for _, key in ipairs(color_fields(style)) do
			local value = style[key]

			saved[key] = {
				value[1],
				value[2],
				value[3],
				value[4],
			}
		end

		ORIGINALS[style] = saved
	end

	return saved
end

-- Frame parts shown or hidden, and the lettering: what the game (or the
-- Strategium) first gave a style's `visible` and `font_type`, kept apart so
-- a part shown again is as it was. Weak, so dropped with the widget.
local VISIBLE_ORIGINALS = setmetatable({}, {
	__mode = "k",
})
local FONT_ORIGINALS = setmetatable({}, {
	__mode = "k",
})

Theme.frames = function ()
	return FRAMES[Theme.current and Theme.current.frames or "terminal"] or FRAMES.terminal
end

-- The shade's alpha under the big panels: the panels' (smoked), else none.
Theme.shade = function ()
	local fill = Theme.current and Theme.current.interface.fill

	return fill and fill.shade or 0
end

Theme.lettering = function ()
	return LETTERING[Theme.current and Theme.current.lettering or "proxima"] or LETTERING.proxima
end

-- The frame part a style draws, shown or hidden by the frames in force. The
-- glow is the Strategium's own and off unless the frames glow.
local function theme_frame(style)
	local part = style.strategium_frame

	if not VISIBLE_ORIGINALS[style] then
		VISIBLE_ORIGINALS[style] = {
			style.visible,
		}
	end

	local shown = Theme.frames()[part] == true

	if part == "glow" then
		style.visible = shown
	elseif shown then
		style.visible = VISIBLE_ORIGINALS[style][1]
	else
		style.visible = false
	end
end

-- The Strategium's own text (deck text_style marks it) in the lettering.
local function theme_font(style)
	if FONT_ORIGINALS[style] == nil then
		FONT_ORIGINALS[style] = style.font_type or false
	end

	style.font_type = Theme.lettering().font
end

-- Themes one style from its originals: every colour field, so whatever the
-- game's change functions blend between is already themed.
local function theme_style(style)
	local saved = originals_of(style)
	local channel = style.strategium_channel
	local text = style.strategium_text

	-- the shade under a big panel (Layouts.shade_pass): shown in the panels'
	-- black while they're smoked
	if style.strategium_smoke then
		local shade = Theme.shade()

		style.visible = shade > 0

		if is_color(style.color) then
			style.color[1] = shade
		end

		return
	end

	if style.strategium_metal then
		local tint = Theme.current.metal
		local color = style.color

		if not is_color(color) then
			color = {
				255,
				255,
				255,
				255,
			}
			style.color = color
		end

		local src = saved.color or WHITE

		color[1] = src[1]
		color[2] = round(src[2] * tint[1] / 255)
		color[3] = round(src[3] * tint[2] / 255)
		color[4] = round(src[4] * tint[3] / 255)

		return
	end

	for key, src in pairs(saved) do
		local value = style[key]

		if is_color(value) then
			local r, g, b, alpha_scale = Theme.theme_rgb(src[2], src[3], src[4], channel, text, style.strategium_grid)

			value[1] = alpha_scale == 1 and src[1] or clamp(round(src[1] * alpha_scale), 0, 255)
			value[2], value[3], value[4] = r, g, b
		end
	end

	if style.strategium_frame then
		theme_frame(style)
	end

	if style.strategium_lettering and text then
		theme_font(style)
	end
end

-- Puts a style's colours (and frame parts, and lettering) back as the game
-- gave them.
local function restore_style(style)
	if style.strategium_smoke then
		style.visible = false

		return
	end

	local was_visible = VISIBLE_ORIGINALS[style]

	if was_visible then
		style.visible = was_visible[1]
	end

	local font = FONT_ORIGINALS[style]

	if font ~= nil then
		style.font_type = font or nil
	end

	local saved = ORIGINALS[style]

	if not saved then
		return
	end

	if style.strategium_metal then
		if is_color(style.color) then
			copy4(saved.color or WHITE, style.color)
		end

		return
	end

	for key, src in pairs(saved) do
		if is_color(style[key]) then
			copy4(src, style[key])
		end
	end
end

local function each_style(widget, fn)
	local styles = widget.style

	if type(styles) ~= "table" then
		return
	end

	for _, pass in ipairs(widget.passes or {}) do
		local style = pass.style_id and styles[pass.style_id]

		if type(style) == "table" and not style.theme_exempt then
			fn(style, pass, widget)
		end
	end
end

-- Takes a widget into the theme: marks its styles (interface or tiles, text
-- or not, brass or not) and themes them now. channel: "interface" (default)
-- or "tiles".
Theme.adopt = function (widget, channel)
	if type(widget) ~= "table" or not widget.passes or widget.strategium_channel then
		return
	end

	channel = channel or "interface"
	widget.strategium_channel = channel

	each_style(widget, function (style, pass)
		local value = pass.pass_type ~= "text" and pass_value(widget, pass)
		local texture = type(value) == "string" and value or nil

		style.strategium_channel = channel
		style.strategium_text = pass.pass_type == "text" or nil
		style.strategium_metal = texture and METAL_TEXTURES[texture] or nil
		style.strategium_frame = texture and not string.find(pass.style_id or "", "^attention") and FRAME_PARTS[texture] or nil
	end)

	Theme.refresh_widget(widget)
end

-- Re-themes a widget for the current theme, once per change of theme.
Theme.refresh_widget = function (widget)
	if not widget.strategium_channel then
		return
	end

	local version = Theme.enabled and Theme.state.version or 0

	if widget.strategium_version == version then
		return
	end

	widget.strategium_version = version

	if Theme.enabled then
		each_style(widget, theme_style)
	else
		each_style(widget, restore_style)
	end
end

-- Puts a widget's colours back as the game gave them, and lets it go.
Theme.release = function (widget)
	if type(widget) ~= "table" or not widget.strategium_channel then
		return
	end

	each_style(widget, restore_style)

	widget.strategium_channel = nil
	widget.strategium_version = nil
end

-- ------------------------------------------------------------------ applying

Theme.enabled = true
Theme.current = Theme.resolve()

-- Re-reads the settings; bumps the version when anything changed.
Theme.refresh = function (archetype_name)
	local resolved = Theme.resolve(archetype_name)
	local old = Theme.current

	Theme.current = resolved
	cache_clear()

	local changed = not old or old.preset ~= resolved.preset or old.backdrop ~= resolved.backdrop or old.scan_line ~= resolved.scan_line or old.frames ~= resolved.frames or old.corners ~= resolved.corners or old.corner_set ~= resolved.corner_set or old.lettering ~= resolved.lettering or old.particles ~= resolved.particles

	for _, part in ipairs({
		"interface",
		"tiles",
		"highlight",
	}) do
		local a, b = old and old[part], resolved[part]

		changed = changed or not a or a.turn ~= b.turn or a.sat ~= b.sat or a.light ~= b.light or a.fill ~= b.fill or a.spread ~= b.spread
	end

	local ta, tb = old and old.text, resolved.text

	changed = changed or (ta == nil) ~= (tb == nil) or ta and (ta.turn ~= tb.turn or ta.sat ~= tb.sat or ta.light ~= tb.light)

	for i = 1, 3 do
		changed = changed or not old or old.metal[i] ~= resolved.metal[i]
	end

	if changed then
		Theme.state.version = Theme.state.version + 1
	end

	return changed
end

-- A setting changed (mod.on_setting_changed): re-read on the next frame.
Theme.dirty = true

Theme.mark_dirty = function ()
	Theme.dirty = true
end

-- Every setting a theme reads, as one string: a change to any of them (from
-- Mod Options, the editor or anywhere else) shows on the next frame.
Theme.settings_key = function ()
	local parts = {
		tostring(mod:get("theme")),
	}

	for _, module in ipairs(Theme.MODULES) do
		parts[#parts + 1] = tostring(mod:get(module.setting))

		if module.custom then
			local value = mod:get(module.custom)

			parts[#parts + 1] = type(value) == "table" and table.concat(value, ",") or tostring(value)
		end
	end

	return table.concat(parts, "|")
end

-- Once a frame on character select: re-reads the settings when they or the
-- operative shown (whose class a class highlight follows) have changed.
Theme.update = function (archetype_name)
	local key = Theme.settings_key()

	if Theme.dirty or key ~= Theme.key or archetype_name ~= Theme.archetype then
		Theme.dirty = false
		Theme.key = key
		Theme.archetype = archetype_name
		Theme.refresh(archetype_name)
	end
end

-- The Strategium's rooms take the tiles' colours; everything else the
-- interface's.
Theme.channel_of = function (name)
	if type(name) == "string" and string.find(name, "room_", 1, true) then
		return "tiles"
	end

	return "interface"
end

local function take(widget, name)
	if widget.strategium_channel then
		Theme.refresh_widget(widget)
	else
		Theme.adopt(widget, Theme.channel_of(name))
	end
end

-- The screen's corners (metal_corners: four pieces of the ship's brass, the
-- right two mirrored by their uvs) dressed as the theme asks: a class's set
-- (its own left and right pieces, at the sizes class selection draws them),
-- none, or the brass as the game has it. Each piece is known by where the
-- game puts it (right or left) and what it first drew (upper or lower).
local CORNER_ORIGINALS = setmetatable({}, {
	__mode = "k",
})

Theme.dress_corners = function (widget)
	if type(widget) ~= "table" or type(widget.passes) ~= "table" or type(widget.style) ~= "table" or type(widget.content) ~= "table" then
		return
	end

	local wanted = Theme.enabled and Theme.current.corner_set or "metal"

	if widget.strategium_corners == wanted then
		return
	end

	widget.strategium_corners = wanted

	local set = wanted ~= "metal" and wanted ~= "none" and class_corners(wanted) or nil

	for _, pass in ipairs(widget.passes) do
		local style = pass.style_id and widget.style[pass.style_id]
		local id = pass.value_id
		local holder = pass.content_id and widget.content[pass.content_id] or widget.content

		if type(style) == "table" and id and type(holder) == "table" then
			local saved = CORNER_ORIGINALS[style]

			if not saved then
				saved = {
					value = holder[id],
					size = style.size,
					uvs = style.uvs,
					visible = style.visible,
				}
				CORNER_ORIGINALS[style] = saved
			end

			if type(saved.value) == "string" then
				local height = string.find(saved.value, "_lower", 1, true) and "lower" or "upper"
				local side = style.horizontal_alignment == "right" and "right" or "left"

				if set then
					local size = CLASS_CORNER_SIZE[height]

					holder[id] = set[side .. "_" .. height]
					style.size = {
						size[1],
						size[2],
					}
					style.uvs = {
						{
							0,
							0,
						},
						{
							1,
							1,
						},
					}
					style.visible = saved.visible
				else
					holder[id] = saved.value
					style.size = saved.size
					style.uvs = saved.uvs

					if wanted == "none" then
						style.visible = false
					else
						style.visible = saved.visible
					end
				end
			end
		end
	end
end

-- Every widget a view draws: its own (the game's and the Strategium's, the
-- operative list's entries are among them as character_slot_N), and those
-- of its elements: the button hints keep their entries apart from their
-- widgets (ViewElementInputLegend._entries).
Theme.adopt_view = function (view)
	for name, widget in pairs(view._widgets_by_name or {}) do
		if type(widget) == "table" then
			take(widget, name)
		end
	end

	local corners = view._widgets_by_name and view._widgets_by_name.metal_corners

	if corners then
		Theme.dress_corners(corners)
	end

	for _, widget in ipairs(view._character_list_widgets or {}) do
		take(widget, "character_slot")
	end

	for _, element in pairs(view._elements or {}) do
		if type(element) == "table" then
			for name, widget in pairs(element._widgets_by_name or {}) do
				if type(widget) == "table" then
					take(widget, name)
				end
			end

			for _, entry in ipairs(element._entries or {}) do
				if type(entry) == "table" and type(entry.widget) == "table" then
					take(entry.widget, "legend")
				end
			end
		end
	end
end

-- The accent the Strategium paints with (strategium_look), from the
-- highlight: the game's gold edge, gold text and gold bar, retinted.
Theme.accent = function ()
	local hl = Theme.current.highlight
	local out = {}

	for kind, source in pairs({
		edge = GOLD_KEY,
		text = {
			226,
			199,
			126,
		},
		bar = {
			218,
			165,
			32,
		},
	}) do
		local h, s, l = rgb_to_hsl(source[1], source[2], source[3])
		local r, g, b = retint(source[1], source[2], source[3], h, s, l, hl, 1)

		out[kind] = {
			255,
			r,
			g,
			b,
		}
	end

	return out
end

return Theme
