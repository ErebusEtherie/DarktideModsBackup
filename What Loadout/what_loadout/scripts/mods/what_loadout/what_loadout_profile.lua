local get = rawget(_G, "get_mod")
local mod = get and get("what_loadout")
local require_loadout = mod and mod.what_loadout_load_module or require
local ok_abbrev, Abbrev = pcall(require_loadout, "what_loadout_abbrev")
Abbrev = ok_abbrev and Abbrev or nil

local Profile = {}

Profile.abbrev_loaded = Abbrev ~= nil

-- Engine dependencies are optional so shaping logic remains testable offline.
Profile.deps = {}

local function load_engine_deps()
	local ok_items, ItemUtils = pcall(require, "scripts/utilities/items")
	local ok_master, MasterItems = pcall(require, "scripts/backend/master_items")
	local ok_template, WeaponTemplate = pcall(require, "scripts/utilities/weapon/weapon_template")
	local ok_talent_parser, TalentLayoutParser = pcall(require, "scripts/ui/views/talent_builder_view/utilities/talent_layout_parser")
	local ok_player_talents, PlayerTalents = pcall(require, "scripts/utilities/player_talents/player_talents")

	Profile.deps.display_name = ok_items and ItemUtils and ItemUtils.display_name or nil
	Profile.deps.get_item = ok_master and MasterItems and MasterItems.get_item or nil
	Profile.deps.weapon_template = ok_template and WeaponTemplate and WeaponTemplate.weapon_template_from_item or nil
	Profile.deps.localize = rawget(_G, "Localize")
	local ok_archetypes, Archetypes = pcall(require, "scripts/settings/archetype/archetypes")
	local ok_ui_settings, UISettings = pcall(require, "scripts/settings/ui/ui_settings")

	Profile.deps.archetypes = ok_archetypes and type(Archetypes) == "table" and Archetypes or nil
	Profile.deps.archetype_font_icon = ok_ui_settings and type(UISettings) == "table" and UISettings.archetype_font_icon or nil
	Profile.deps.trait_description = ok_items and ItemUtils and ItemUtils.trait_description or nil
	Profile.deps.expertise_level = ok_items and ItemUtils and ItemUtils.expertise_level or nil
	Profile.deps.talent_parser = ok_talent_parser and TalentLayoutParser or nil
	Profile.deps.player_talents = ok_player_talents and PlayerTalents or nil
	Profile.deps.talent_title = ok_talent_parser and TalentLayoutParser and TalentLayoutParser.talent_title or nil
	Profile.deps.talent_description = ok_talent_parser and TalentLayoutParser and
		(TalentLayoutParser.talent_description or TalentLayoutParser.talent_tooltip) or nil
	Profile.deps.talent_layout = function(path)
		if type(path) ~= "string" or path == "" then
			return nil
		end

		local ok, layout = pcall(require, path)

		return ok and layout or nil
	end
end

load_engine_deps()

Profile.SLOTS = {
	melee = "slot_primary",
	ranged = "slot_secondary",
}

-- Signature choices are identified by Fatshark's tree node types.
Profile.TALENT_TYPES = {
	tactical = "blitz",
	aura = "aura",
	ability = "ability",
	keystone = "keystone",
}

Profile.TALENT_ORDER = { "blitz", "aura", "ability", "keystone" }

local function trim(text)
	return (string.gsub(text, "^%s*(.-)%s*$", "%1"))
end

local function item_display_name(item)
	local fn = Profile.deps.display_name

	if type(item) ~= "table" or type(fn) ~= "function" then
		return ""
	end

	local ok, name = pcall(fn, item)

	if not ok or type(name) ~= "string" then
		return ""
	end

	return trim(name)
end

local function flat_text(text)
	if type(text) ~= "string" then
		return ""
	end

	text = string.gsub(text, "{#[^}]*}", "")
	text = string.gsub(text, "%s+", " ")

	return trim(text)
end

local function description_text(text)
	if type(text) ~= "string" then
		return ""
	end

	text = string.gsub(text, "{#[^}]*}", "")
	text = string.gsub(text, "\r\n", "\n")
	text = string.gsub(text, "[ \t]+", " ")
	text = string.gsub(text, " *\n *", "\n")

	return trim(text)
end

-- Talent descriptions may contain Enhanced Descriptions' inline colour and
-- bullet markup. Keep that markup for the card tooltip; the short card line
-- strips it separately when it extracts its numeric summary.
local function talent_description_text(text)
	if type(text) ~= "string" then
		return ""
	end

	text = string.gsub(text, "\r\n", "\n")
	text = string.gsub(text, "[ \t]+", " ")
	text = string.gsub(text, " *\n *", "\n")

	return trim(text)
end

local function talent_title(definition, points)
	local fn = Profile.deps.talent_title

	if type(definition) ~= "table" or type(fn) ~= "function" then
		return ""
	end

	local ok, title = pcall(fn, definition, tonumber(points) or 1)

	return ok and flat_text(title) or ""
end

local function localized_talent_value(value)
	local localize = Profile.deps.localize

	if type(value) ~= "string" or value == "" then
		return ""
	end

	if type(localize) == "function" then
		local ok, localized = pcall(localize, value)

		if ok and type(localized) == "string" and localized ~= "" then
			return localized
		end
	end

	return value
end

local function talent_icon(definition)
	if type(definition) ~= "table" then
		return nil
	end

	for _, key in ipairs({ "medium_icon", "icon", "icon_path", "icon_material", "texture", "texture_path" }) do
		local value = definition[key]

		if type(value) == "string" and value ~= "" then
			return value
		end
	end

	return nil
end

local function talent_description(definition, points)
	if type(definition) ~= "table" then
		return ""
	end

	local formatter = Profile.deps.talent_description

	if type(formatter) == "function" then
		local ok, text = pcall(formatter, definition, tonumber(points) or 1)

		if ok and type(text) == "string" and text ~= "" then
			return talent_description_text(text)
		end
	end

	for _, key in ipairs({ "description", "description_text", "tooltip", "tooltip_text" }) do
		local value = definition[key]

		if type(value) == "function" then
			local ok, result = pcall(value, definition, tonumber(points) or 1)
			value = ok and result or nil
		end

		if type(value) == "string" and value ~= "" then
			return talent_description_text(localized_talent_value(value))
		end
	end

	return ""
end

local function empty_talent_map()
	local out = {}

	for i = 1, #Profile.TALENT_ORDER do
		out[Profile.TALENT_ORDER[i]] = ""
	end

	return out
end

function Profile.talent_name(definition, points)
	return talent_title(definition, points)
end

function Profile.read_talents(profile)
	local out = empty_talent_map()
	local icons = {}
	local descriptions = {}

	if type(profile) ~= "table" or type(profile.talents) ~= "table" or type(profile.archetype) ~= "table" then
		return out, icons, descriptions
	end

	local archetype = profile.archetype
	local definitions = archetype.talents
	local load_layout = Profile.deps.talent_layout
	local layout

	if type(load_layout) == "function" then
		local ok, loaded = pcall(load_layout, archetype.talent_layout_file_path)

		if ok then
			layout = loaded
		end
	end

	local nodes = type(layout) == "table" and layout.nodes or nil

	if type(definitions) ~= "table" or type(nodes) ~= "table" then
		return out, icons, descriptions
	end

	local choices = {}

	for i = 1, #Profile.TALENT_ORDER do
		choices[Profile.TALENT_ORDER[i]] = {}
	end

	for i = 1, #nodes do
		local node = nodes[i]
		local category = type(node) == "table" and Profile.TALENT_TYPES[node.type]

		if category and node.talent then
			choices[category][#choices[category] + 1] = node
		end
	end

	for i = 1, #Profile.TALENT_ORDER do
		local category = Profile.TALENT_ORDER[i]
		local category_choices = choices[category]

-- Recover signature order from the tree layout instead of a per-class table.
		table.sort(category_choices, function(a, b)
			local ax, bx = tonumber(a.x) or math.huge, tonumber(b.x) or math.huge

			if ax ~= bx then
				return ax < bx
			end

			local ay, by = tonumber(a.y) or math.huge, tonumber(b.y) or math.huge

			if ay ~= by then
				return ay < by
			end

			return tostring(a.talent) < tostring(b.talent)
		end)

		for choice = 1, #category_choices do
			local node = category_choices[choice]
			local talent = node.talent
			local points = profile.talents[talent]

			if points then
				local definition = definitions[talent]
				local title = talent_title(definition, points)

				out[category] = title ~= "" and string.format("%d %s", choice, title) or tostring(choice)
				-- The selected tree node owns the icon used by the native talent
				-- view. Keep the talent definition as a fallback for layouts that
				-- do not repeat the icon on their nodes.
				icons[category] = talent_icon(node) or talent_icon(definition)
				descriptions[category] = talent_description(definition, points)

				break
			end
		end
	end

	return out, icons, descriptions
end

local function talent_entries_map(entries)
	if type(entries) ~= "table" then
		return {}
	end

	if entries[1] == nil then
		return entries
	end

	local out = {}

	for i = 1, #entries do
		local entry = entries[i]
		local key = type(entry) == "table" and entry.key
		local value = type(entry) == "table" and entry.value

		if type(key) == "string" and key ~= "" and tonumber(value) ~= nil then
			out[key] = tonumber(value)
		end
	end

	return out
end

Profile.saved_talent_map = talent_entries_map

-- Re-read talent metadata for historical What Stats builds. The raw build
-- stores selected talent ids, while the current game owns the localized name,
-- icon, and description.
function Profile.read_saved_talents(player)
	if type(player) ~= "table" then
		return empty_talent_map(), {}, {}
	end

	local archetypes = Profile.deps.archetypes
	local archetype = type(archetypes) == "table" and archetypes[player.archetype] or nil

	if type(archetype) ~= "table" then
		return empty_talent_map(), {}, {}
	end

	return Profile.read_talents({
		talents = talent_entries_map(player.talents),
		archetype = archetype,
	})
end

local function master_item_name(id)
	local fn = Profile.deps.get_item

	if type(id) ~= "string" or type(fn) ~= "function" then
		return ""
	end

	local ok, item = pcall(fn, id)

	if not ok or not item then
		return ""
	end

	return item_display_name(item)
end

-- HUD icons belong to the master item, not to the rolled weapon instance.
-- Keep the resource path alongside the captured card data so historical cards
-- do not need the original networked item to be present.
local function item_hud_icon(item)
	local fn = Profile.deps.get_item

	if type(item) ~= "table" or type(item.name) ~= "string" or type(fn) ~= "function" then
		return nil
	end

	local ok, master = pcall(fn, item.name)
	local icon = ok and type(master) == "table" and master.hud_icon or nil

	return type(icon) == "string" and icon ~= "" and icon or nil
end

local function blessing_description(data)
	local get, describe = Profile.deps.get_item, Profile.deps.trait_description
	if type(get) == "function" and type(describe) == "function" and type(data.id) == "string" then
		local ok, item = pcall(get, data.id)
		if ok and item then
			local described, text = pcall(describe, item, data.rarity or data.tier, data.value)
			if described and type(text) == "string" then return text end
		end
	end
	return type(data.description) == "string" and data.description or ""
end

function Profile.refresh_weapon_blessings(weapon)
	for _, blessing in ipairs(type(weapon) == "table" and weapon.blessings or {}) do
		if type(blessing) == "table" then blessing.description = blessing_description(blessing) end
	end
end

local function read_traits(list)
	local out = {}

	if type(list) ~= "table" then
		return out
	end

	for i = 1, #list do
		local data = list[i]

		if type(data) == "table" then
			out[#out + 1] = {
				id = type(data.id) == "string" and data.id or nil,
				trait = Profile.trait_name(data.id),
				name = master_item_name(data.id),
				tier = tonumber(data.rarity or data.tier),
				value = tonumber(data.value),
				description = blessing_description(data),
			}
		end
	end

	return out
end

-- ItemUtils.trait_description provides the localized rolled perk text.
local function full_perk_text(data)
	local describe = Profile.deps.trait_description
	local get = Profile.deps.get_item

	if type(describe) ~= "function" or type(get) ~= "function" or type(data.id) ~= "string" then
		return ""
	end

	local ok_item, perk_item = pcall(get, data.id)

	if not ok_item or not perk_item then
		return ""
	end

	local ok, text = pcall(describe, perk_item, data.rarity, data.value)

	if not ok or type(text) ~= "string" then
		return ""
	end

	text = string.gsub(text, "{#[^}]*}", "")
	text = string.gsub(text, "%s+", " ")

	return trim(text)
end

local function perk_text(data)
	local text = full_perk_text(data)

	text = string.gsub(text, " [Ee]nemies", "")
	text = string.gsub(text, " Damage vs ", " vs ")
	text = string.gsub(text, " Critical Strike Chance", " Crit")
	text = string.gsub(text, " Melee Critical Chance", " Melee Crit")
	text = string.gsub(text, " Ranged Critical Strike Chance", " Ranged Crit")
	text = string.gsub(text, " Reload Speed", " Reload")
	text = string.gsub(text, " when Weapon is Active", " active")
	text = string.gsub(text, " Stamina", " Stam")

	return trim(text)
end

-- Perk values are parsed from the rendered description because entries store no value.
local function perk_parts(data, text)
	local code = Abbrev and Abbrev.perk(Profile.trait_name(data.id)) or ""

	if type(text) ~= "string" then
		return "", ""
	end

	local amount = code ~= "" and string.match(text, "^([%+%-]?%d+[.,]?%d*%%?)%s") or nil

	if not amount then
		return text, ""
	end

	return code, amount
end

local function shape_perk(data)
	local rendered = perk_text(data)
	local name, amount = perk_parts(data, rendered)
	local display_name = rendered

	if amount ~= "" and display_name ~= "" then
		display_name = trim(string.sub(display_name, #amount + 1))
	end

	return {
		id = type(data.id) == "string" and data.id or nil,
		trait = Profile.trait_name(data.id),
		name = name,
		amount = amount,
		display_name = display_name ~= "" and display_name or nil,
		value = tonumber(data.value),
		rarity = tonumber(data.rarity),
	}
end

local function read_perks(list)
	local out = {}

	if type(list) ~= "table" then
		return out
	end

	for i = 1, #list do
		local data = list[i]

		if type(data) == "table" then
			out[#out + 1] = shape_perk(data)
		end
	end

	return out
end

function Profile.refresh_weapon_perks(weapon)
	if type(weapon) ~= "table" or type(weapon.perks) ~= "table" then
		return weapon
	end

	for i = 1, #weapon.perks do
		local perk = weapon.perks[i]

		if type(perk) == "table" and type(perk.id) == "string" then
			local refreshed = shape_perk(perk)

			for key, value in pairs(refreshed) do
				if value ~= nil then
					perk[key] = value
				end
			end
		end
	end

	return weapon
end

-- Match WeaponStats.get_comparing_stats for saved items.
local function read_stats(item, weapon_kind)
	local out = {}
	local fn = Profile.deps.weapon_template
	local item_stats = type(item) == "table" and item.base_stats

	if type(fn) ~= "function" or type(item_stats) ~= "table" then
		return out
	end

	local ok, template = pcall(fn, item)

	if not ok or type(template) ~= "table" or type(template.base_stats) ~= "table" then
		return out
	end

	for i = 1, #item_stats do
		local stat = item_stats[i]
		local name = stat and stat.name
		local stat_template = name and template.base_stats[name]
		local key = stat_template and stat_template.display_name

		if key then
			local display_name
			local localize = Profile.deps.localize

			if type(localize) == "function" then
				local localized, text = pcall(localize, key)

				display_name = localized and type(text) == "string" and text ~= "" and text or nil
			end

			if not display_name then
				display_name = string.gsub(key, "^loc_stats_display_", "")
				display_name = string.gsub(display_name, "_stat$", "")
				display_name = string.gsub(display_name, "_", " ")
				display_name = string.gsub(display_name, "(%a)([%w']*)", function(first, rest)
					return string.upper(first) .. string.lower(rest)
				end)
			end

			out[#out + 1] = {
				key = Abbrev and Abbrev.stat(key, weapon_kind) or key,
				display_key = key,
				weapon_kind = weapon_kind,
				display_name = display_name,
				value = tonumber(stat.value) and math.floor(tonumber(stat.value) * 100 + 0.5) or nil,
			}
		end
	end

	return out
end

-- Rebuild saved weapon stats from the master item and exported rolls.
function Profile.saved_weapon_stats(item, weapon_kind)
	if type(item) ~= "table" or type(item.base_stats) ~= "table" then
		return {}
	end

	local template_item = item
	local get_item = Profile.deps.get_item

	if type(get_item) == "function" and type(item.master_id) == "string" then
		local ok, master_item = pcall(get_item, item.master_id)

		if ok and type(master_item) == "table" then
			template_item = master_item
		end
	end

	local shaped_item = {}

	for key, value in pairs(template_item) do
		shaped_item[key] = value
	end

	shaped_item.base_stats = item.base_stats

	return read_stats(shaped_item, weapon_kind)
end

-- Shape exported weapon data for the standalone build-browser card.
function Profile.read_saved_weapon(item, weapon_kind)
	if type(item) ~= "table" then
		return nil
	end

	local entries = item.blessings or item.traits
	local blessings = read_traits(entries)

	for i = 1, #(type(entries) == "table" and entries or {}) do
		if not blessings[i] or blessings[i].name == "" then
			local source = entries[i]
			blessings[i] = {
				id = source and source.id,
				description = source and blessing_description(source) or "",
				name = tostring(source and (source.name or source.trait or source.id) or ""),
				tier = tonumber(source and (source.tier or source.rarity)),
			}
		end
	end

	local perks = read_perks(item.perks)

	for i = 1, #(type(item.perks) == "table" and item.perks or {}) do
		if not perks[i] or perks[i].name == "" then
			local source = item.perks[i]
			perks[i] = {
				name = tostring(source and (source.name or source.trait or source.id) or ""),
				amount = "",
				rarity = tonumber(source and (source.rarity or source.tier)),
			}
		end
	end

	local stats = Profile.saved_weapon_stats(item, weapon_kind)
	local hud_icon = type(item.hud_icon) == "string" and item.hud_icon or nil

	-- Older saved builds may have the master id but predate icon capture. Resolve
	-- the current master item as a safe fallback so their cards can still use the
	-- native weapon stencil.
	if not hud_icon and type(item.master_id) == "string"
			and type(Profile.deps.get_item) == "function" then
		local ok, master_item = pcall(Profile.deps.get_item, item.master_id)
		local resolved = ok and type(master_item) == "table" and master_item.hud_icon or nil

		if type(resolved) == "string" and resolved ~= "" then
			hud_icon = resolved
		end
	end

	return {
		name = tostring(item.display_name or item.name or ""),
		master_id = type(item.master_id) == "string" and item.master_id or nil,
		hud_icon = hud_icon,
		rating = tonumber(item.rating or item.item_level),
		rarity = tonumber(item.rarity),
		stats = stats,
		blessings = blessings,
		perks = perks,
	}
end

-- `itemLevel` is a raw budget; use the item-card rating functions.
function Profile.rating(item)
	local fn = Profile.deps.expertise_level

	if type(item) ~= "table" then
		return nil
	end

	if type(fn) ~= "function" then
		return tonumber(item.itemLevel)
	end

	local ok, level, has_level = pcall(fn, item, true)

	if not ok or has_level == false then
		return nil
	end

	return tonumber(level)
end

function Profile.read_weapon(loadout, slot_name)
	local item = type(loadout) == "table" and loadout[slot_name] or nil

	if type(item) ~= "table" then
		return nil
	end

	local weapon_kind = slot_name == Profile.SLOTS.melee and "melee"
		or slot_name == Profile.SLOTS.ranged and "ranged"
		or nil

	return {
		name = item_display_name(item),
		master_id = type(item.name) == "string" and item.name or nil,
		hud_icon = item_hud_icon(item),
		rating = Profile.rating(item),
		rarity = tonumber(item.rarity),
		stats = read_stats(item, weapon_kind),
		blessings = read_traits(item.traits),
		perks = read_perks(item.perks),
	}
end

-- Resolve exported modifiers through the same APIs used by live cards.
function Profile.saved_trait(entry, kind)
	if type(entry) ~= "table" then
		return ""
	end

	if kind == "perk" then
		local full = full_perk_text(entry)

		if full ~= "" then
			return full
		end

		local perk = read_perks({ entry })[1]

		if perk then
			return table.concat({ perk.name or "", perk.amount or "" }, " "):gsub("%s+$", "")
		end
	else
		local blessing = read_traits({ entry })[1]

		if blessing and blessing.name and blessing.name ~= "" then
			local tier = ({ "I", "II", "III", "IV", "V" })[blessing.tier]

			return blessing.name .. (tier and (" " .. tier) or "")
		end
	end

	return ""
end

function Profile.saved_modifier_description(entry)
	return type(entry) == "table" and full_perk_text(entry) or ""
end

-- Keep the native curio description for display. Curios reads numeric buff
-- definitions independently; localized prose never enters its calculations.
function Profile.trait_description(entry)
	return type(entry) == "table" and full_perk_text(entry) or ""
end

-- MasterItems maps modifier ids to the buff templates used by gadget extensions.
function Profile.trait_name(id)
	local get = Profile.deps.get_item

	if type(get) ~= "function" or type(id) ~= "string" then
		return nil
	end

	local ok, item = pcall(get, id)

	if not ok or type(item) ~= "table" then
		return nil
	end

	return item.trait
end

-- archetype_name is the display localization key; name is an internal codename.
function Profile.archetype_name(archetype)
	if type(archetype) ~= "table" then
		return nil
	end

	local key = archetype.archetype_name
	local localize = Profile.deps.localize

	if type(key) == "string" and type(localize) == "function" then
		local ok, text = pcall(localize, key)

		if ok and type(text) == "string" and text ~= "" then
			return text
		end
	end

	return type(archetype.name) == "string" and archetype.name or nil
end

function Profile.archetype_label(name)
	local archetypes = Profile.deps.archetypes
	local archetype = type(archetypes) == "table" and archetypes[name] or nil

	return archetype and Profile.archetype_name(archetype) or tostring(name or "unknown")
end

-- Single source for the class icon glyph everywhere a codename is known,
-- whether from a live profile or a saved build record.
function Profile.archetype_icon(name)
	local icons = Profile.deps.archetype_font_icon

	return type(name) == "string" and type(icons) == "table" and icons[name] or nil
end

function Profile.read_compact(profile)
	local loadout = type(profile) == "table" and profile.loadout or nil
	local archetype_data = type(profile) == "table" and profile.archetype or nil
	local archetype = Profile.archetype_name(archetype_data)
	local archetype_icon = Profile.archetype_icon(type(archetype_data) == "table" and archetype_data.name or nil)

	return {
		archetype = archetype,
		archetype_icon = archetype_icon,
		melee = Profile.read_weapon(loadout, Profile.SLOTS.melee),
		ranged = Profile.read_weapon(loadout, Profile.SLOTS.ranged),
	}
end

function Profile.read(profile)
	local shaped = Profile.read_compact(profile)
	local talents, talent_icons, talent_descriptions = Profile.read_talents(profile)

	shaped.talents = talents
	shaped.talent_icons = talent_icons
	shaped.talent_descriptions = talent_descriptions

	return shaped
end

function Profile.card_snapshot(profile, curios)
	local shaped = Profile.read(profile)
	if not shaped.melee or not shaped.ranged then return nil end
	shaped.curios = type(curios) == "table" and curios or {}
	return shaped
end

return Profile
