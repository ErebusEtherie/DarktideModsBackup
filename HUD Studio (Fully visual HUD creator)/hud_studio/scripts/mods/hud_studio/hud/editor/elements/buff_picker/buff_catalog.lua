
local mod = get_mod("hud_studio")

if mod.hud_studio_buff_catalog then
	return mod.hud_studio_buff_catalog
end

local Localize = mod:core(mod.hud_studio_source_localize, "sources/localize")
local TraitInfo = mod:core(mod.hud_studio_trait_info, "sources/player/reads/trait_info")

local machine_to_human_text = mod.dl.str.machine_to_human_text

local CATEGORY_OF = {
	talents = "talents",
	talents_secondary = "talents",
	aura = "talents",
	weapon_traits = "blessings",
	generic = "other",
}

local CATEGORY_ORDER = { "talents", "blessings", "stimms", "unlisted" }

local KIND_OF_NODE = {
	ability = "ability",
	ability_modifier = "ability",
	keystone = "keystone",
	keystone_modifier = "keystone",
	aura = "aura",
	tactical = "blitz",
	tactical_modifier = "blitz",
}

local KIND_OF_RAMP = {
	["content/ui/textures/color_ramps/talent_ability"] = "ability",
	["content/ui/textures/color_ramps/talent_keystone"] = "keystone",
	["content/ui/textures/color_ramps/talent_aura"] = "aura",
	["content/ui/textures/color_ramps/talent_blitz"] = "blitz",
}
local KIND_ORDER = { "ability", "keystone", "aura", "blitz", "buff" }

local MODIFIER_NODES = { ability_modifier = true, keystone_modifier = true, tactical_modifier = true }
local SIDE_ORDER = { "melee", "ranged" }
local BESPOKE_PREFIX = "weapon_trait_bespoke_"

local BUFF_BAR_MATERIAL = "content/ui/materials/icons/buffs/hud/buff_container_with_background"
local STIMM_FIELD_SUFFIX = "_stimm_field"

local GEAR_SLOTS = { "slot_primary", "slot_secondary" }

---@class BuffPickerEntry
---@field id string             the Buff ID a pick writes (may hold a `*`)
---@field text string           localised name, else the id
---@field icon table|nil        icon descriptor
---@field category string|nil   a CATEGORY_ORDER key
---@field class string|nil      archetype ("veteran")
---@field kind string|nil       a talent's KIND_ORDER key
---@field order integer|nil     rank in the catalogue's list
---@field melee boolean|nil     a melee blessing
---@field ranged boolean|nil    a ranged blessing
---@field negative boolean|nil  a debuff

---@class BuffCatalog
local Catalog = {}

Catalog.CATEGORY_ORDER = CATEGORY_ORDER

---@class BuffPickerHeading
---@field key string  unique among its siblings ("talents", "veteran")
---@field text string

---@class BuffPickerPlacement
---@field entry BuffPickerEntry
---@field path BuffPickerHeading[]  outermost first

local function index_of(order, value)
	for i = 1, #order do
		if order[i] == value then
			return i
		end
	end
	return 0
end

local GATES = {
	"conditional_stat_buffs_func",
	"conditional_keywords_func",
	"conditional_lerped_stat_buffs_func",
	"conditional_stepped_stat_buffs_func",
}

---@param template table
---@param spawned boolean|nil  another template names it as a child / internal buff
---@param wielded function|nil  ConditionalFunctions.is_item_slot_wielded
---@return boolean
function Catalog.is_static(template, spawned, wielded)
	if spawned or template.duration or template.buff_category == "aura" then
		return false
	end
	if (template.class_name or "buff") ~= "buff" then
		return false
	end
	if (template.max_stacks or 1) > 1 or template.stack_offset or template.check_active_func then
		return false
	end
	if template.update_func or template.proc_events then
		return false
	end
	for i = 1, #GATES do
		local gate = template[GATES[i]]
		if gate and gate ~= wielded then
			return false
		end
	end
	return true
end

local function spawned_buffs(BuffTemplates)
	local spawned = {}
	for _, template in pairs(BuffTemplates) do
		if type(template) == "table" then
			if type(template.child_buff_template) == "string" then
				spawned[template.child_buff_template] = true
			end
			local data = template.buff_data
			if type(data) == "table" and type(data.internal_buff_name) == "string" then
				spawned[data.internal_buff_name] = true
			end
		end
	end
	return spawned
end

---@param texture string
---@param ramp string|nil  the template's hud_icon_gradient_map
---@return table
local function bar_icon(texture, ramp)
	return {
		material = BUFF_BAR_MATERIAL,
		values = { talent_icon = texture, gradient_map = ramp, progress = 1, opacity = 1 },
	}
end

local function try(fallback, fn, ...)
	local ok, result = pcall(fn, ...)
	return ok and result or fallback
end

local function archetypes()
	return mod:original_require("scripts/settings/archetype/archetypes")
end

---@return string[]
function Catalog.class_order()
	local ArchetypeSettings = mod:original_require("scripts/settings/archetype/archetype_settings")
	return ArchetypeSettings.archetype_ui_selection_order or {}
end

---@param class string
---@return string
function Catalog.class_name(class)
	local archetype = try({}, archetypes)[class]
	return archetype and archetype.archetype_name and Localize.game(archetype.archetype_name) or class
end

local function talent_info()
	local talents = {}
	local function info(talent_id)
		local found = talents[talent_id]
		if not found then
			found = {}
			talents[talent_id] = found
		end
		return found
	end
	for archetype_name, archetype in pairs(archetypes()) do
		for talent_id, talent in pairs(archetype.talents or {}) do
			local entry = info(talent_id)
			if not entry.class then
				entry.class = archetype_name
				entry.name = talent.display_name and Localize.game(talent.display_name) or nil
			end
		end
		local path = archetype.talent_layout_file_path
		local nodes = path and mod:original_require(path).nodes or {}
		for i = 1, #nodes do
			local node = nodes[i]
			if node.talent then
				local entry = info(node.talent)
				entry.kind = entry.kind or KIND_OF_NODE[node.type] or "buff"
				if MODIFIER_NODES[node.type] then
					entry.modifier_icon = node.icon
				end
			end
		end
	end
	return talents
end

local function buff_kind(template, talent)
	local ramp = template.hud_icon_gradient_map
	if ramp then
		return KIND_OF_RAMP[ramp] or "buff"
	end
	if template.buff_category == "aura" then
		return "aura"
	end
	return talent and talent.kind or "buff"
end

local function class_of(id, talent, is_class)
	if talent and talent.class then
		return talent.class
	end
	local prefix = id:match("^([^_]+)_")
	return is_class[prefix] and prefix or nil
end

local function weapon_sides()
	local sides = {}
	local WeaponTemplates = mod:original_require("scripts/settings/equipment/weapon_templates/weapon_templates")
	for name, template in pairs(WeaponTemplates) do
		local family = type(name) == "string" and name:match("^(.-_p%d+)_m%d+$")
		local keywords = family and type(template) == "table" and template.keywords
		for i = 1, keywords and #keywords or 0 do
			if keywords[i] == "melee" or keywords[i] == "ranged" then
				sides[family] = keywords[i]
				break
			end
		end
	end
	return sides
end

local function label_blessings(rows)
	local name_count = {}
	for i = 1, #rows do
		local row = rows[i]
		row.text = row.text or row.id
		name_count[row.text] = (name_count[row.text] or 0) + 1
	end
	for i = 1, #rows do
		local row = rows[i]
		if name_count[row.text] > 1 then
			row.text = row.text .. " (" .. machine_to_human_text(row.blessing) .. ")"
		end
	end
end

---@return BuffPickerEntry[] rows
---@return table<string, BuffPickerEntry> by_id  every buff ID a row stands for -> the row
---@return table<string, true> claimed  every trait buff, listed or not, so the plain pass never

local function blessing_rows(BuffTemplates, spawned, wielded)
	local sides = try({}, weapon_sides)
	local items = try({}, TraitInfo.items)
	local WeaponTraitTemplates = mod:original_require("scripts/settings/equipment/weapon_traits/weapon_trait_templates")
	local rows, by_wildcard, by_id, claimed = {}, {}, {}, {}

	local function add(trait_name, buff_id)
		claimed[buff_id] = true
		local family, blessing = TraitInfo.blessing_of(trait_name, buff_id)
		local template = BuffTemplates[buff_id]
		if not family or type(template) ~= "table" or template.hide_icon_in_hud
			or Catalog.is_static(template, spawned[buff_id], wielded) then
			return
		end
		local wildcard = blessing and (BESPOKE_PREFIX .. "*_" .. blessing) or buff_id
		local row = by_wildcard[wildcard]
		if not row then
			row = { id = wildcard, category = "blessings", blessing = blessing or buff_id }
			by_wildcard[wildcard] = row
			rows[#rows + 1] = row
		end

		local side = sides[family] or sides[(family:gsub("_p%d+$", "_p1"))]
		if side then
			row[side] = true
		end
		local item = items[trait_name]
		row.text = row.text or (item and item.name)

		if not row.icon and item and item.icon and TraitInfo.texture_icon(item.icon) then
			row.icon = bar_icon(item.icon, template.hud_icon_gradient_map)
		end
		by_id[buff_id] = row

		local child = template.child_buff_template
		if type(child) == "string" then
			by_id[child], claimed[child] = row, true
		end
	end

	for trait_name, trait in pairs(WeaponTraitTemplates) do
		if type(trait_name) == "string" and type(trait) == "table" and type(trait.buffs) == "table" then
			for buff_id in pairs(trait.buffs) do
				add(trait_name, buff_id)
			end
		end
	end
	label_blessings(rows)
	return rows, by_id, claimed
end

local function category_of(id, template)
	local category = CATEGORY_OF[template.buff_category or "generic"]
	if category == "other" then
		return id:find("^syringe_") and "stimms" or nil
	end
	return category
end

local function is_stimm_field_twin(id, BuffTemplates)
	return id:sub(-#STIMM_FIELD_SUFFIX) == STIMM_FIELD_SUFFIX
		and BuffTemplates[id:sub(1, -#STIMM_FIELD_SUFFIX - 1)] ~= nil
end

---@param game table  the tables Catalog.build loads
---@return BuffPickerEntry|nil
---@return string|nil twin_id
local function plain_row(id, template, game)

	local own_talent = game.talents[id]
	local tree_icon = not template.hud_icon and template.duration and own_talent and own_talent.modifier_icon or nil
	local category = tree_icon and "talents" or category_of(id, template)
	local icon = template.hud_icon or tree_icon
	if not category or not icon or template.hide_icon_in_hud or is_stimm_field_twin(id, game.templates)
		or Catalog.is_static(template, game.spawned[id], game.wielded) then
		return nil
	end
	local related = template.related_talents
	local talent = related and game.talents[related[1]] or (tree_icon and own_talent) or nil
	local title = template.display_title and Localize.game(template.display_title) or nil
	local row = {
		id = id,

		text = title or talent and talent.name or id,
		icon = bar_icon(icon, template.hud_icon_gradient_map),
		category = category,
		negative = template.is_negative and true or nil,
	}
	if category == "talents" then
		row.class = class_of(id, talent, game.is_class)
		row.kind = buff_kind(template, talent)

		if not row.class then
			return nil
		end
	end
	local twin_id = id .. STIMM_FIELD_SUFFIX
	if not game.templates[twin_id] then
		return row
	end

	row.id = id .. "*"
	row.text = machine_to_human_text((id:gsub("^syringe_", ""):gsub("_buff$", ""))) .. " Stimm"
	return row, twin_id
end

local function by_rank(a, b)
	if a.rank ~= b.rank then
		return a.rank < b.rank
	end
	if a.entry.text ~= b.entry.text then
		return a.entry.text < b.entry.text
	end
	return a.entry.id < b.entry.id
end

---@return BuffPickerPlacement[]
local function place(rows, class_order)

	local headings = {}
	local function heading(path, key, text)
		local found = headings[path]
		if not found then
			found = { key = key, text = text }
			headings[path] = found
		end
		return found
	end
	local list = {}
	local function put(row, rank, path)
		list[#list + 1] = { entry = row, rank = rank, path = path }
	end

	for i = 1, #rows do
		local row = rows[i]
		local category = row.category
		local top = heading(category, category, mod:localize("buff_picker_category_" .. category))
		local rank = index_of(CATEGORY_ORDER, category) * 10000
		if category == "talents" then
			local class_path = "talents/" .. row.class
			put(row, rank + index_of(class_order, row.class) * 10 + index_of(KIND_ORDER, row.kind), {
				top,
				heading(class_path, row.class, Catalog.class_name(row.class)),
				heading(class_path .. "/" .. row.kind, row.kind, mod:localize("buff_picker_kind_" .. row.kind)),
			})
		elseif category == "blessings" and (row.melee or row.ranged) then
			for side_index = 1, #SIDE_ORDER do
				local side = SIDE_ORDER[side_index]
				if row[side] then
					put(row, rank + side_index, {
						top,
						heading("blessings/" .. side, side, mod:localize("buff_picker_kind_" .. side)),
					})
				end
			end
		else
			put(row, rank, { top })
		end
	end
	table.sort(list, by_rank)

	for i = 1, #list do
		local row = list[i].entry
		row.order = row.order or i
	end
	return list
end

---@param show_all boolean|nil  also list every buff the rules drop, by ID, under "unlisted"
---@return BuffPickerPlacement[] list  in list order
---@return table<string, BuffPickerEntry> by_id  every buff name a row stands for -> the row
function Catalog.build(show_all)
	local BuffTemplates = mod:original_require("scripts/settings/buff/buff_templates")
	local ConditionalFunctions = try({}, mod.original_require, mod,
		"scripts/settings/buff/helper_functions/conditional_functions")
	local class_order = Catalog.class_order()
	local is_class = {}
	for i = 1, #class_order do
		is_class[class_order[i]] = true
	end
	local game = {
		templates = BuffTemplates,
		talents = try({}, talent_info),
		is_class = is_class,
		spawned = spawned_buffs(BuffTemplates),
		wielded = ConditionalFunctions.is_item_slot_wielded,
	}

	local ok, rows, by_id, claimed = pcall(blessing_rows, BuffTemplates, game.spawned, game.wielded)
	if not ok then
		rows, by_id, claimed = {}, {}, {}
	end
	for id, template in pairs(BuffTemplates) do
		if type(id) == "string" and type(template) == "table" and not claimed[id] then
			local row, twin_id = plain_row(id, template, game)
			if row then
				rows[#rows + 1] = row
				by_id[id] = row
				if twin_id then
					by_id[twin_id] = row
				end
			end
		end
	end
	if show_all then
		for id, template in pairs(BuffTemplates) do
			if type(id) == "string" and type(template) == "table" and not by_id[id] then
				local icon = template.hud_icon
				local row = {
					id = id,
					text = id,
					icon = icon and bar_icon(icon, template.hud_icon_gradient_map) or nil,
					category = "unlisted",
					negative = template.is_negative and true or nil,
				}
				rows[#rows + 1] = row
				by_id[id] = row
			end
		end
	end
	return place(rows, class_order), by_id
end

local function local_profile()
	local player = mod.dl.player.local_player()
	return player and player:profile() or nil
end

---@return string|nil
function Catalog.local_class()
	local profile = local_profile()
	return profile and profile.archetype and profile.archetype.name or nil
end

local gear_profile, gear_rows = nil, nil

---@param by_id table<string, BuffPickerEntry>
---@return table<BuffPickerEntry, true>|nil
function Catalog.gear_rows(by_id)
	local profile = local_profile()
	if not profile then
		return nil
	end
	if profile == gear_profile then
		return gear_rows
	end
	local WeaponTraitTemplates = mod:original_require("scripts/settings/equipment/weapon_traits/weapon_trait_templates")
	local items = mod:original_require("scripts/backend/master_items").get_cached() or {}
	local rows = {}
	local loadout = profile.loadout or {}
	for s = 1, #GEAR_SLOTS do
		local item = loadout[GEAR_SLOTS[s]]
		local traits = item and item.traits
		for i = 1, type(traits) == "table" and #traits or 0 do
			local definition = traits[i] and items[traits[i].id]
			local trait = definition and WeaponTraitTemplates[definition.trait]
			for buff_id in pairs(trait and trait.buffs or {}) do
				if by_id[buff_id] then
					rows[by_id[buff_id]] = true
				end
			end
		end
	end
	gear_profile, gear_rows = profile, rows
	return rows
end

mod.hud_studio_buff_catalog = Catalog

return Catalog
