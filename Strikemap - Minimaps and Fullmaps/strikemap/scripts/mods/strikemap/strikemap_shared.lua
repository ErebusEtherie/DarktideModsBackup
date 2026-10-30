-- ---------------------------------------------------------------------------
-- Definitions shared by the options menu, the localization table, the
-- tracker and the renderer. Pure data: no engine calls, safe to load from
-- any of those files (whichever DMF runs first caches it on the mod).
-- ---------------------------------------------------------------------------
local Shared = {}

Shared.VERSION = "3.0.0"

-- Named palette (r, g, b). Earlier versions stored colours as these names;
-- the colour pickers now store {a, r, g, b}, and old names are migrated.
Shared.COLOR_NAMES = {
	"red", "crimson", "scarlet", "vermilion", "coral", "salmon", "orange", "tangerine",
	"amber", "gold", "yellow", "lemon", "chartreuse", "lime", "green", "emerald", "jade",
	"mint", "teal", "turquoise", "cyan", "aqua", "sky", "azure", "blue", "cobalt", "indigo",
	"violet", "purple", "plum", "magenta", "pink", "hot_pink", "rose", "lavender", "white",
	"ivory", "silver", "steel", "bone", "slate", "void",
}

Shared.PALETTE = {
	red = { 255, 92, 74 },
	crimson = { 220, 38, 70 },
	scarlet = { 255, 68, 58 },
	vermilion = { 255, 86, 40 },
	coral = { 255, 116, 92 },
	salmon = { 255, 142, 124 },
	orange = { 255, 150, 60 },
	tangerine = { 255, 174, 68 },
	amber = { 255, 190, 70 },
	gold = { 240, 200, 110 },
	yellow = { 255, 232, 96 },
	lemon = { 246, 244, 118 },
	chartreuse = { 190, 236, 82 },
	lime = { 142, 230, 86 },
	green = { 96, 220, 130 },
	emerald = { 72, 216, 154 },
	jade = { 84, 205, 170 },
	mint = { 126, 236, 194 },
	teal = { 72, 202, 202 },
	turquoise = { 72, 224, 220 },
	cyan = { 110, 214, 235 },
	aqua = { 102, 235, 255 },
	sky = { 120, 200, 255 },
	azure = { 92, 174, 255 },
	blue = { 116, 164, 255 },
	cobalt = { 80, 122, 245 },
	indigo = { 126, 112, 235 },
	violet = { 168, 116, 240 },
	purple = { 190, 126, 235 },
	plum = { 205, 116, 210 },
	magenta = { 238, 94, 220 },
	pink = { 255, 126, 194 },
	hot_pink = { 255, 92, 174 },
	rose = { 255, 112, 150 },
	lavender = { 210, 178, 255 },
	white = { 236, 236, 236 },
	ivory = { 246, 238, 198 },
	silver = { 192, 205, 218 },
	steel = { 148, 168, 190 },
	-- Map base tones (the Custom palette's defaults).
	bone = { 224, 220, 200 },
	slate = { 90, 101, 98 },
	void = { 9, 13, 13 },
}

-- Colour settings and their defaults (palette names). One table drives the
-- options widgets, the saved-name migration and the renderer fallbacks.
Shared.COLOR_SETTINGS = {
	monster_color = "red",
	special_color = "yellow",
	elite_color = "orange",
	horde_color = "red",
	ally_color = "cyan",
	objective_color = "gold",
	medicae_color = "green",
	supplies_color = "amber",
	books_color = "violet",
	idols_color = "magenta",
	ammo_pickups_color = "amber",
	grenades_color = "orange",
	ammo_crates_color = "amber",
	med_crates_color = "green",
	stimms_color = "cyan",
	materials_color = "steel",
	companions_color = "silver",
	respawn_color = "mint",
	palette_floor = "slate",
	palette_wall = "bone",
	palette_void = "void",
}

-- Marker shapes offered for enemies. The vector symbols come first (crisp at
-- any size, keylined, distinct by shape as well as colour); the last three
-- are the game's own icon textures.
Shared.ENEMY_ICONS = {
	"dot", "diamond", "triangle", "boss", "square", "cross", "ring", "enemy_priority", "enemy", "skull",
}

-- Default marker per bucket before 3.0 (game icons). Settings migration uses
-- these to tell an untouched old default from a deliberate choice.
Shared.LEGACY_ICONS = { horde = "dot", elite = "enemy", special = "enemy_priority", monster = "enemy_priority" }

function Shared.legacy_icon(entry)
	if entry.key == "renegade_wizard" then
		return "skull"
	elseif entry.key == "renegade_radio_operator" then
		return "enemy_priority"
	end

	return Shared.LEGACY_ICONS[entry.category]
end

-- Every enemy with its own style controls. `category` is the default bucket
-- (the breed's tags decide at runtime; this only orders the options menu),
-- `loc` is the game's own display-name key and `label` the fallback.
Shared.ENEMY_TYPES = {
	{ key = "chaos_poxwalker", category = "horde", icon = "dot", color = "red", loc = "loc_breed_display_name_chaos_poxwalker", label = "Poxwalker", cn = "瘟疫行尸" },
	{ key = "chaos_newly_infected", category = "horde", icon = "dot", color = "red", loc = "loc_breed_display_name_chaos_newly_infected", label = "Groaner", cn = "呻吟者" },
	{ key = "chaos_lesser_mutated_poxwalker", category = "horde", icon = "dot", color = "red", loc = "loc_breed_display_name_chaos_lesser_mutated_poxwalker", label = "Lesser Mutated Poxwalker", cn = "变异瘟疫行尸" },
	{ key = "chaos_mutated_poxwalker", category = "horde", icon = "dot", color = "red", loc = "loc_breed_display_name_chaos_mutated_poxwalker", label = "Mutated Poxwalker", cn = "触须瘟疫行尸" },
	{ key = "chaos_armored_infected", category = "horde", icon = "dot", color = "red", loc = "loc_chaos_armored_infected_breed_name", label = "Infected Trooper", cn = "莫比安21团感染者" },
	{ key = "renegade_melee", category = "horde", icon = "dot", color = "red", loc = "loc_breed_display_name_renegade_melee", label = "Scab Bruiser", cn = "血痂格斗兵" },
	{ key = "renegade_assault", category = "horde", icon = "dot", color = "red", loc = "loc_breed_display_name_renegade_assault", label = "Scab Stalker", cn = "血痂潜行者" },
	{ key = "renegade_rifleman", category = "horde", icon = "dot", color = "red", loc = "loc_breed_display_name_renegade_rifleman", label = "Scab Shooter", cn = "血痂步枪兵" },
	{ key = "renegade_vanguard", category = "horde", icon = "dot", color = "coral", loc = "loc_breed_display_name_renegade_vanguard", label = "Scab Vanguard", cn = "血痂先锋" },
	{ key = "cultist_melee", category = "horde", icon = "dot", color = "red", loc = "loc_breed_display_name_cultist_melee", label = "Dreg Bruiser", cn = "渣滓格斗兵" },
	{ key = "cultist_assault", category = "horde", icon = "dot", color = "red", loc = "loc_breed_display_name_cultist_assault", label = "Dreg Stalker", cn = "渣滓潜行者" },
	{ key = "cultist_rifleman", category = "horde", icon = "dot", color = "red", loc = "loc_breed_display_name_cultist_rifleman", label = "Dreg Shooter", cn = "渣滓步枪兵" },
	{ key = "cultist_vanguard", category = "horde", icon = "dot", color = "coral", loc = "loc_breed_display_name_cultist_vanguard", label = "Dreg Vanguard", cn = "渣滓先锋" },

	{ key = "renegade_executor", category = "elite", icon = "diamond", color = "orange", loc = "loc_breed_display_name_renegade_executor", label = "Scab Mauler", cn = "血痂重锤兵" },
	{ key = "chaos_ogryn_executor", category = "elite", icon = "diamond", color = "orange", loc = "loc_breed_display_name_chaos_ogryn_executor", label = "Crusher", cn = "粉碎者" },
	{ key = "chaos_ogryn_bulwark", category = "elite", icon = "diamond", color = "orange", loc = "loc_breed_display_name_chaos_ogryn_bulwark", label = "Bulwark", cn = "盾卫" },
	{ key = "chaos_ogryn_gunner", category = "elite", icon = "diamond", color = "orange", loc = "loc_breed_display_name_chaos_ogryn_gunner", label = "Reaper", cn = "收割者" },
	{ key = "renegade_berzerker", category = "elite", icon = "diamond", color = "orange", loc = "loc_breed_display_name_renegade_berzerker", label = "Scab Rager", cn = "血痂狂战士" },
	{ key = "cultist_berzerker", category = "elite", icon = "diamond", color = "orange", loc = "loc_breed_display_name_cultist_berzerker", label = "Dreg Rager", cn = "渣滓狂战士" },
	{ key = "renegade_gunner", category = "elite", icon = "diamond", color = "orange", loc = "loc_breed_display_name_renegade_gunner", label = "Scab Gunner", cn = "血痂炮手" },
	{ key = "cultist_gunner", category = "elite", icon = "diamond", color = "orange", loc = "loc_breed_display_name_cultist_gunner", label = "Dreg Gunner", cn = "渣滓重机枪手" },
	{ key = "renegade_shocktrooper", category = "elite", icon = "diamond", color = "orange", loc = "loc_breed_display_name_renegade_shocktrooper", label = "Scab Shotgunner", cn = "血痂霰弹兵" },
	{ key = "cultist_shocktrooper", category = "elite", icon = "diamond", color = "orange", loc = "loc_breed_display_name_cultist_shocktrooper", label = "Dreg Shotgunner", cn = "渣滓霰弹兵" },
	{ key = "renegade_plasma_gunner", category = "elite", icon = "diamond", color = "orange", loc = "loc_breed_display_name_renegade_plasma_gunner", label = "Scab Plasma Gunner", cn = "血痂等离子枪手" },
	{ key = "renegade_radio_operator", category = "elite", icon = "triangle", color = "yellow", loc = "loc_breed_display_name_renegade_radio_operator", label = "Scab Radio Operator", cn = "通讯兵" },

	{ key = "renegade_flamer", category = "special", icon = "triangle", color = "yellow", loc = "loc_breed_display_name_renegade_flamer", label = "Scab Flamer", cn = "血痂火焰兵" },
	{ key = "cultist_flamer", category = "special", icon = "triangle", color = "yellow", loc = "loc_breed_display_name_cultist_flamer", label = "Tox Flamer", cn = "渣滓喷火兵" },
	{ key = "renegade_netgunner", category = "special", icon = "triangle", color = "yellow", loc = "loc_breed_display_name_renegade_netgunner", label = "Trapper", cn = "血痂陷阱手" },
	{ key = "renegade_grenadier", category = "special", icon = "triangle", color = "yellow", loc = "loc_breed_display_name_renegade_grenadier", label = "Scab Bomber", cn = "血痂轰炸者" },
	{ key = "cultist_grenadier", category = "special", icon = "triangle", color = "yellow", loc = "loc_breed_display_name_cultist_grenadier", label = "Tox Bomber", cn = "渣滓剧毒轰炸者" },
	{ key = "renegade_sniper", category = "special", icon = "triangle", color = "yellow", loc = "loc_breed_display_name_renegade_sniper", label = "Scab Sniper", cn = "血痂狙击手" },
	{ key = "cultist_mutant", category = "special", icon = "triangle", color = "yellow", loc = "loc_breed_display_name_cultist_mutant", label = "Mutant", cn = "变种人" },
	{ key = "chaos_hound", category = "special", icon = "triangle", color = "yellow", loc = "loc_breed_display_name_chaos_hound", label = "Pox Hound", cn = "瘟疫猎犬" },
	{ key = "chaos_armored_hound", category = "special", icon = "triangle", color = "yellow", loc = "loc_breed_display_name_chaos_armored_hound", label = "Armoured Pox Hound", cn = "装甲瘟疫猎犬" },
	{ key = "chaos_poxwalker_bomber", category = "special", icon = "triangle", color = "yellow", loc = "loc_breed_display_name_chaos_poxwalker_bomber", label = "Poxburster", cn = "自爆感染者" },
	{ key = "cultist_ritualist", category = "special", icon = "triangle", color = "yellow", loc = "loc_breed_display_name_cultist_ritualist", label = "Ritualist", cn = "渣滓仪式师" },

	{ key = "chaos_ogryn_houndmaster", category = "monster", icon = "boss", color = "red", loc = "loc_breed_display_name_chaos_ogryn_houndmaster", label = "Houndmaster", cn = "猎群大师" },
	{ key = "chaos_plague_ogryn", category = "monster", icon = "boss", color = "red", loc = "loc_breed_display_name_chaos_plage_ogryn", label = "Plague Ogryn", cn = "瘟疫欧格林" },
	{ key = "chaos_spawn", category = "monster", icon = "boss", color = "red", loc = "loc_breed_display_name_chaos_spawn", label = "Chaos Spawn", cn = "混沌魔物" },
	{ key = "chaos_beast_of_nurgle", category = "monster", icon = "boss", color = "red", loc = "loc_breed_display_name_chaos_beast_of_nurgle", label = "Beast of Nurgle", cn = "纳垢兽" },
	{ key = "chaos_daemonhost", category = "monster", icon = "boss", color = "red", loc = "loc_breed_display_name_chaos_daemonhost", label = "Daemonhost", cn = "恶魔宿主" },
	{ key = "renegade_captain", category = "monster", icon = "boss", color = "red", loc = "loc_breed_display_name_renegade_captain", label = "Scab Captain", cn = "血痂连长" },
	{ key = "cultist_captain", category = "monster", icon = "boss", color = "red", loc = "loc_breed_display_name_cultist_captain", label = "Dreg Captain", cn = "渣滓连长" },
	{ key = "renegade_twin_captain", category = "monster", icon = "boss", color = "red", loc = "loc_breed_display_name_renegade_twin_captain", label = "Rinda Karnak", cn = "卡纳克双子：琳达" },
	-- Historical key: holds Rodin (renegade_twin_captain_two) so saved styles survive.
	{ key = "cultist_twin_captain", category = "monster", icon = "boss", color = "red", loc = "loc_breed_display_name_renegade_twin_captain_two", label = "Rodin Karnak", cn = "卡纳克双子：罗丁" },
	{ key = "renegade_wizard", category = "monster", icon = "boss", color = "crimson", loc = "loc_breed_display_name_renegade_wizard_spillway", label = "Prophet of Decay", cn = "腐朽先知" },
}

-- Runtime breed names that share another breed's style controls. Mutator
-- and event variants (Maelstrom mutant waves, Hunting Grounds hounds, the
-- Torment daemonhost...) count as the enemy they look like.
Shared.ENEMY_TYPE_ALIASES = {
	chaos_witch = "chaos_daemonhost",
	chaos_mutator_daemonhost = "chaos_daemonhost",
	chaos_daemonhost_torment = "chaos_daemonhost",
	chaos_hound_mutator = "chaos_hound",
	cultist_mutant_mutator = "cultist_mutant",
	renegade_flamer_mutator = "renegade_flamer",
	chaos_mutator_ritualist = "cultist_ritualist",
	chaos_plague_ogryn_sprayer = "chaos_plague_ogryn",
	renegade_twin_captain_two = "cultist_twin_captain",
	cultist_elite_gunner = "cultist_gunner",
	cultist_elite_shocktrooper = "cultist_shocktrooper",
	cultist_specialist_flamer = "cultist_flamer",
	renegade_elite_executor = "renegade_executor",
	renegade_elite_gunner = "renegade_gunner",
	renegade_elite_shocktrooper = "renegade_shocktrooper",
	renegade_specialist_flamer = "renegade_flamer",
	renegade_specialist_grenadier = "renegade_grenadier",
	renegade_specialist_netgunner = "renegade_netgunner",
	renegade_specialist_sniper = "renegade_sniper",
}

-- Breeds whose tags alone put them in the wrong bucket. Ritualists carry no
-- "special" tag but are exactly what players scan the map for.
Shared.CATEGORY_OVERRIDES = {
	cultist_ritualist = "special",
}

Shared.ENEMY_TYPE_BY_KEY = {}

for i = 1, #Shared.ENEMY_TYPES do
	local entry = Shared.ENEMY_TYPES[i]

	Shared.ENEMY_TYPE_BY_KEY[entry.key] = entry
end

-- {a, r, g, b} for a palette name (colour-picker storage format).
function Shared.argb(name)
	local rgb = Shared.PALETTE[name] or Shared.PALETTE.white

	return { 255, rgb[1], rgb[2], rgb[3] }
end

-- Reads any stored colour form: {a, r, g, b} from the colour picker, a
-- Vector4-style userdata, or a legacy palette name. Returns r, g, b or nil.
function Shared.rgb_of(value)
	local kind = type(value)

	if kind == "table" then
		local r, g, b = tonumber(value[2]), tonumber(value[3]), tonumber(value[4])

		if r and g and b then
			return r, g, b
		end
	elseif kind == "string" then
		local rgb = Shared.PALETTE[value]

		if rgb then
			return rgb[1], rgb[2], rgb[3]
		end
	end

	return nil
end

return Shared
