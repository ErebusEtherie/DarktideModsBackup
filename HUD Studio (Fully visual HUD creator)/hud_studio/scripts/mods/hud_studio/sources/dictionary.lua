---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_dictionary then
	return mod.hud_studio_dictionary
end

local Localize = mod:core(mod.hud_studio_source_localize, "sources/localize")
local Ability = mod:core(mod.hud_studio_player_ability_read, "sources/player/reads/ability_read")
local MasterItems = mod:core(mod.hud_studio_master_items, "sources/master_items")
local Keystone = mod:core(mod.hud_studio_player_keystone_read, "sources/player/reads/keystone_read")
local Talent = mod:core(mod.hud_studio_player_talent_read, "sources/player/reads/talent_read")

---@class DictionaryEntry
---@field id string
---@field name string|nil   readable name, in the player's language
---@field group string|nil  the header it folds under; nil = a flat list

---@class DictionaryList : DictionaryTree
---@field option_by_id table<string, FormOption>

---@class DictionaryTree
---@field options FormOption[]
---@field pinned_ids string[]|nil    what `pinned` was built for, with their dictionaries
---@field pinned_kinds string[]|nil
---@field pinned_count integer|nil
---@field pinned FormOption[]|nil    `options` under the equipped group

---@class DictionaryEquipped
---@field ids string[]
---@field kinds string[]
---@field count integer

local ARCHETYPES_PATH = "scripts/settings/archetype/archetypes"
local ITEMS_PATH = "scripts/utilities/items"
local DEVICE_ITEM_PREFIX = "content/items/devices/"

local POCKETABLE_ITEM_PREFIX = "content/items/pocketable/"
local STIMM_ITEM_PREFIX = "content/items/pocketable/syringe_"

local NONE = {}

local ID_STYLE = { color = { 255, 170, 170, 170 } }

---@param path string
---@return table|nil
local function game_table(path)
	local ok, result = pcall(mod.original_require, mod, path)
	return ok and type(result) == "table" and result or nil
end

---@return DictionaryEntry[]|nil
local function archetypes()
	local Archetypes = game_table(ARCHETYPES_PATH)
	if not Archetypes then
		return nil
	end
	local entries = {}
	for archetype_name, archetype in pairs(Archetypes) do
		if type(archetype) == "table" then
			entries[#entries + 1] = { id = archetype_name, name = Localize.game(archetype.archetype_name) }
		end
	end
	return entries
end

---@return DictionaryEntry[]|nil
local function abilities()
	local Archetypes = game_table(ARCHETYPES_PATH) or NONE
	local other = mod:localize("dictionary_group_other")
	local entries = {}
	local named = false
	for config, identity in pairs(Ability.identities()) do
		local archetype_name = type(config.archetypes) == "table" and config.archetypes[1]
			or identity.id:match("^[^_]+")
		local archetype = rawget(Archetypes, archetype_name)
		local name = Localize.game(identity.name_loc)
		named = named or name ~= nil
		entries[#entries + 1] = {
			id = identity.id,
			name = name,
			group = type(archetype) == "table" and Localize.game(archetype.archetype_name) or other,
		}
	end

	return named and entries or nil
end

---@return DictionaryEntry[]
local function ability_groups()
	local entries = {}
	local seen = {}
	for _, identity in pairs(Ability.identities()) do
		local group = identity.group
		if type(group) == "string" and not seen[group] then
			seen[group] = true
			entries[#entries + 1] = { id = group }
		end
	end
	return entries
end

---@param registry_key "ENTRIES"|"AURAS"
---@return fun(): DictionaryEntry[]|nil
local function talents_of(registry_key)
	return function()
		local Archetypes = game_table(ARCHETYPES_PATH)
		if not Archetypes then
			return nil
		end
		local registry = Keystone[registry_key]
		local entries = {}
		for i = 1, #registry do
			local entry = registry[i]
			local archetype = Archetypes[entry.archetype]
			entries[i] = {
				id = entry.talent,
				name = Talent.name(entry.archetype, entry.talent),
				group = archetype and Localize.game(archetype.archetype_name),
			}
		end
		return entries
	end
end

---@param item_type "WEAPON_MELEE"|"WEAPON_RANGED"
---@return fun(): DictionaryEntry[]|nil
local function weapons(item_type)
	return function()
		local items = MasterItems.all()
		local Items = game_table(ITEMS_PATH)
		if not (items and Items) then
			return nil
		end
		local entries = {}
		local entry_by_template = {}
		for item_name, item in pairs(items) do
			local template = type(item) == "table" and item.item_type == item_type and item.weapon_template
			if type(template) == "string" and template ~= "" then
				local entry = entry_by_template[template]
				if not entry then
					entry = { id = template }
					entry_by_template[template] = entry
					entries[#entries + 1] = entry
				end
				if not entry.name or tostring(item_name):match("[^/]+$") == template then
					local ok, name = pcall(Items.display_name, item)

					if
						ok
						and type(name) == "string"
						and not name:find("n/a", 1, true)
						and not name:find("<unlocalized", 1, true)
					then
						entry.name = name
					end
				end
			end
		end
		return entries
	end
end

---@param prefix string
---@param except string|nil
---@return fun(): DictionaryEntry[]|nil
local function items_under(prefix, except)
	return function()
		local items = MasterItems.all()
		if not items then
			return nil
		end
		local entries = {}
		for item_name, item in pairs(items) do
			if
				type(item_name) == "string"
				and item_name:sub(1, #prefix) == prefix
				and not (except and item_name:sub(1, #except) == except)
			then
				entries[#entries + 1] = {
					id = item_name:match("[^/]+$"),
					name = type(item) == "table" and Localize.game(item.display_name) or nil,
				}
			end
		end
		return entries
	end
end

---@type table<string, fun(): DictionaryEntry[]|nil>
local BUILDERS = {
	archetype = archetypes,
	ability = abilities,
	ability_group = ability_groups,
	keystone = talents_of("ENTRIES"),
	aura = talents_of("AURAS"),
	weapon_melee = weapons("WEAPON_MELEE"),
	weapon_ranged = weapons("WEAPON_RANGED"),
	device = items_under(DEVICE_ITEM_PREFIX),
	pocketable = items_under(POCKETABLE_ITEM_PREFIX, STIMM_ITEM_PREFIX),
	stimm = items_under(STIMM_ITEM_PREFIX),
}

---@param a DictionaryEntry
---@param b DictionaryEntry
local function by_group_then_name(a, b)
	local group_a, group_b = a.group or "", b.group or ""
	if group_a ~= group_b then
		return group_a < group_b
	end
	local name_a, name_b = a.name or a.id, b.name or b.id
	if name_a ~= name_b then
		return name_a < name_b
	end
	return a.id < b.id
end

---@param entries DictionaryEntry[]
---@return DictionaryList
local function to_list(entries)
	table.sort(entries, by_group_then_name)
	local options, option_by_id = {}, {}
	local group = nil
	for i = 1, #entries do
		local entry = entries[i]
		if entry.group ~= group then
			group = entry.group
			options[#options + 1] = { text = group, group = true }
		end
		local named = entry.name ~= nil and entry.name ~= entry.id
		local option = {
			value = entry.id,
			text = entry.name or entry.id,
			display = named and (entry.name .. "\n" .. mod.dl.str.rich_text(entry.id, ID_STYLE)) or nil,
			search = string.lower((group or "") .. " " .. (named and entry.name .. " " or "") .. entry.id),
			child = group ~= nil or nil,
		}
		option_by_id[entry.id] = option
		options[#options + 1] = option
	end
	return { options = options, option_by_id = option_by_id }
end

---@class Dictionary
local Dictionary = {}

---@type table<string, DictionaryList>
local lists = {}

---@param kind string
---@return DictionaryList|nil
local function list_of(kind)
	local list = lists[kind]
	if not list then
		local build = BUILDERS[kind]
		local entries = build and build()
		if not entries or #entries == 0 then
			return nil
		end
		list = to_list(entries)
		lists[kind] = list
	end
	return list
end

---@param tree DictionaryTree
---@param equipped DictionaryEquipped|nil
---@param kind string|nil
---@return FormOption[]
local function with_equipped(tree, equipped, kind)
	local ids, kinds = tree.pinned_ids or {}, tree.pinned_kinds or {}
	tree.pinned_ids, tree.pinned_kinds = ids, kinds
	local count = 0
	local changed = false
	for i = 1, equipped and equipped.count or 0 do
		if kind == nil or equipped.kinds[i] == kind then
			count = count + 1
			changed = changed or ids[count] ~= equipped.ids[i] or kinds[count] ~= equipped.kinds[i]
			ids[count], kinds[count] = equipped.ids[i], equipped.kinds[i]
		end
	end
	if count == 0 then
		return tree.options
	end
	if changed or count ~= tree.pinned_count or not tree.pinned then
		tree.pinned_count = count
		local options = { { text = mod:localize("dictionary_equipped"), group = true } }
		local seen = {}
		for i = 1, count do
			local id = ids[i]
			if not seen[id] then
				seen[id] = true
				local list = lists[kinds[i]]
				local option = list and list.option_by_id[id]
				options[#options + 1] = {
					value = id,
					text = option and option.text or id,
					display = option and option.display or nil,

					search = "",
					child = true,
				}
			end
		end
		for i = 1, #tree.options do
			options[#options + 1] = tree.options[i]
		end
		tree.pinned = options
	end
	return tree.pinned
end

---@param kind string         a DataTypes.id_field dictionary
---@param equipped DictionaryEquipped|nil
---@return FormOption[]
function Dictionary.options(kind, equipped)
	local list = list_of(kind)
	if not list then
		return NONE
	end
	return with_equipped(list, equipped, kind)
end

local ALL_KINDS = { "archetype", "ability", "ability_group", "weapon_melee", "weapon_ranged", "device", "pocketable", "stimm" }
---@type DictionaryTree
local all_tree = { options = NONE }
local all_built = 0

---@param equipped DictionaryEquipped|nil
---@return FormOption[]
function Dictionary.all(equipped)
	local built = 0
	for i = 1, #ALL_KINDS do
		built = built + (list_of(ALL_KINDS[i]) and 1 or 0)
	end
	if built == all_built then
		return with_equipped(all_tree, equipped, nil)
	end
	local options = {}
	for i = 1, #ALL_KINDS do
		local list = lists[ALL_KINDS[i]]

		local title = mod:localize("dictionary_kind_" .. ALL_KINDS[i])
		local rows = list and list.options or NONE
		if rows[1] and not rows[1].group then
			options[#options + 1] = { text = title, group = true }
		end
		for k = 1, #rows do
			local row = rows[k]
			if row.group then
				options[#options + 1] = { text = title .. "  " .. row.text, group = true }
			else
				options[#options + 1] = {
					value = row.value,
					text = row.text,
					display = row.display,
					search = string.lower(title) .. " " .. row.search,
					child = true,
				}
			end
		end
	end
	all_tree = { options = options }
	all_built = built
	return with_equipped(all_tree, equipped, nil)
end

mod.hud_studio_dictionary = Dictionary

return Dictionary
