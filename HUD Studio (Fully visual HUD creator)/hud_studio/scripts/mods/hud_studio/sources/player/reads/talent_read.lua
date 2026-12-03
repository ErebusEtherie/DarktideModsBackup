---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_talent_read then
	return mod.hud_studio_player_talent_read
end

local Localize = mod:core(mod.hud_studio_source_localize, "sources/localize")
local IconOptions = mod:core(mod.hud_studio_icon_options, "sources/icon_options")

local localize_game = Localize.game
local math_max = math.max
local math_min = math.min
local type = type
local is_in_hub = mod.dl.gameplay.is_in_hub

local ICON_MATERIAL = IconOptions.MATERIAL
local ICON_TEXTURE_SLOT = IconOptions.TEXTURE_SLOT
local ICON_PROGRESS_SLOT = IconOptions.PROGRESS_SLOT

---@type table<string, table>
local icon_by_talent = {}

---@type table<string, table<string, string>>
local tree_icons = {}

---@class TalentRead
local Talent = {}

---@param profile table | nil
---@param talent_id string
---@return boolean
function Talent.equipped(profile, talent_id)
	local talents = profile and profile.talents
	return talents ~= nil and talents[talent_id] ~= nil
end

---@param archetype string
---@param talent_id string
---@return table | nil
local function definition(archetype, talent_id)
	local Archetypes = mod:original_require("scripts/settings/archetype/archetypes")
	local talents = Archetypes[archetype] and Archetypes[archetype].talents
	return talents and talents[talent_id]
end

---@param archetype string
---@param talent_id string
---@return string | nil
local function tree_icon(archetype, talent_id)
	local icons = tree_icons[archetype]
	if not icons then
		icons = {}
		tree_icons[archetype] = icons
		local Archetypes = mod:original_require("scripts/settings/archetype/archetypes")
		local path = Archetypes[archetype] and Archetypes[archetype].talent_layout_file_path
		local nodes = path and mod:original_require(path).nodes or {}
		for i = 1, #nodes do
			if nodes[i].talent then
				icons[nodes[i].talent] = nodes[i].icon
			end
		end
	end
	return icons[talent_id]
end

---@param BuffTemplates table
---@param names (string|nil)[]
---@param count integer
---@return string | nil
local function first_hud_icon(BuffTemplates, names, count)
	for i = 1, count do
		local template = names[i] and BuffTemplates[names[i]]
		if template and template.hud_icon then
			return template.hud_icon
		end
	end
	return nil
end

---@param talent table
---@param entry table | nil
---@return string | nil
local function buff_icon(talent, entry)
	if entry and entry.hud_icon then
		return entry.hud_icon
	end
	local BuffTemplates = mod:original_require("scripts/settings/buff/buff_templates")
	local coherency, passive = talent.coherency, talent.passive
	local icon = first_hud_icon(
		BuffTemplates,
		{ coherency and coherency.buff_template_name, passive and passive.buff_template_name },
		2
	)
	if icon or not entry then
		return icon
	end
	local lists = { entry.buffs, entry.active }
	for i = 1, 2 do
		icon = lists[i] and first_hud_icon(BuffTemplates, lists[i], #lists[i])
		if icon then
			return icon
		end
	end
	local by_slot = entry.by_slot
	return by_slot and first_hud_icon(BuffTemplates, { by_slot.slot_primary, by_slot.slot_secondary }, 2) or nil
end

---@param archetype string
---@param talent_id string
---@return string | nil
function Talent.name(archetype, talent_id)
	local talent = definition(archetype, talent_id)
	return talent and localize_game(talent.display_name)
end

---@param archetype string
---@param talent_id string
---@param entry table | nil  its keystone / aura registry entry, for the buffs it reads
---@return table | nil descriptor  a composite material (see blocks/composite_material)
function Talent.icon(archetype, talent_id, entry)
	local descriptor = icon_by_talent[talent_id]
	if descriptor then
		return descriptor
	end
	local talent = definition(archetype, talent_id)
	local icon = (talent and buff_icon(talent, entry))
		or tree_icon(archetype, talent_id)
		or (talent and talent.icon)
	if not icon then
		return nil
	end
	descriptor = { material = ICON_MATERIAL, values = {} }
	descriptor.values[ICON_TEXTURE_SLOT] = icon
	descriptor.values[ICON_PROGRESS_SLOT] = 1
	icon_by_talent[talent_id] = descriptor
	return descriptor
end

local icon_by_template = {}
---@param template_name string
---@return table|nil
function Talent.template_icon(template_name)
	local descriptor = icon_by_template[template_name]
	if descriptor == nil then
		local BuffTemplates = mod:original_require("scripts/settings/buff/buff_templates")
		local icon = first_hud_icon(BuffTemplates, { template_name }, 1)
		descriptor = false
		if icon then
			descriptor = { material = ICON_MATERIAL, values = {} }
			descriptor.values[ICON_TEXTURE_SLOT] = icon
			descriptor.values[ICON_PROGRESS_SLOT] = 1
		end
		icon_by_template[template_name] = descriptor
	end
	return descriptor or nil
end

local FILL_LEAF = {
	cooldown = "cooldown_progress_percent",
	talent_active = "active_progress_percent",
	stacks = "stacks_percent",
	stack_timer = "stack_progress_percent",
	buff_bar = "buff_bar_progress_percent",
	adaptive = "adaptive_progress_percent",
}

---@param own_ramp string  the kind's [Vanilla] Adaptive ramp
---@param fills string[]
---@return LeafOption[]
local function icon_options(own_ramp, fills)
	return IconOptions.axes("talent", "talent_default_mask", "[Vanilla] Buff", nil, own_ramp, fills)
end

Talent.KEYSTONE_ICON_OPTIONS = icon_options(
	IconOptions.KEYSTONE_RAMP,
	{ "adaptive", "buff_bar", "cooldown", "talent_active", "stack_timer", "stacks", "full", "none" }
)
Talent.AURA_ICON_OPTIONS = icon_options(IconOptions.AURA_RAMP, { "adaptive", "cooldown", "full", "none" })

Talent.TEAMMATE_KEYSTONE_ICON_OPTIONS = icon_options(IconOptions.KEYSTONE_RAMP, { "full" })
Talent.TEAMMATE_AURA_ICON_OPTIONS = icon_options(IconOptions.AURA_RAMP, { "full" })

local variants_by_entry = setmetatable({}, { __mode = "k" })

---@param group table   the entry proxy (talents.keystone, aura_1, talents.<id>...)
---@param options table<string, string>
---@param own_ramp string
---@param base table|nil  the entry's unoptioned icon
---@param stateless boolean|nil
---@return table|nil
local function resolve_icon(group, options, own_ramp, base, stateless)
	local mask, ramp, fill = options.mask, options.ramp, options.fill_behaviour
	local texture = type(base) == "table" and base.values and base.values[ICON_TEXTURE_SLOT]
	if not texture then
		return base
	end
	local variants = variants_by_entry[group]
	if not variants then
		variants = {}
		variants_by_entry[group] = variants
	end
	local descriptor = variants[options]
	if not descriptor then
		descriptor = IconOptions.descriptor(mask, nil, IconOptions.ramp_path(ramp, own_ramp), 1)
		variants[options] = descriptor
	end
	descriptor.values[ICON_TEXTURE_SLOT] = texture
	local progress = 1
	if fill == "none" then
		progress = 0
	elseif FILL_LEAF[fill] and group._is_local ~= false and not stateless then
		local percent = group[FILL_LEAF[fill]]
		progress = type(percent) == "number" and math_max(0, math_min(1, percent / 100)) or 1
	end
	descriptor.values[ICON_PROGRESS_SLOT] = progress
	return descriptor
end

---@param group table
---@param options table<string, string>
---@return table|nil
function Talent.resolve_keystone_icon(group, options)
	return resolve_icon(group, options, IconOptions.KEYSTONE_RAMP, group.icon, is_in_hub())
end

---@param group table
---@param options table<string, string>
---@return table|nil
function Talent.resolve_aura_icon(group, options)
	return resolve_icon(group, options, IconOptions.AURA_RAMP, group.icon, is_in_hub())
end

Talent.BUFF_ICON_OPTIONS = Talent.KEYSTONE_ICON_OPTIONS

---@param state KeystoneState
---@param options table<string, string>
---@param base table|nil
---@return table|nil
function Talent.resolve_buff_icon(state, options, base)
	return resolve_icon(state, options, IconOptions.KEYSTONE_RAMP, base, is_in_hub())
end

mod.hud_studio_player_talent_read = Talent
return Talent
