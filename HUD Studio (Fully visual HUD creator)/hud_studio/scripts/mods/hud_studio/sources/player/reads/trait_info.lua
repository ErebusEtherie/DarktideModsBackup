---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_trait_info then
	return mod.hud_studio_trait_info
end

local Localize = mod:core(mod.hud_studio_source_localize, "sources/localize")
local IconOptions = mod:core(mod.hud_studio_icon_options, "sources/icon_options")
local time_now = mod.dl.time.now

local BESPOKE_PREFIX = "weapon_trait_bespoke_"

---@class TraitItem
---@field icon string|nil  texture path
---@field name string|nil  localised

---@class TraitInfo
local TraitInfo = {}

---@type table<string, TraitItem>|nil
local items = nil

---@return table<string, TraitItem>
function TraitInfo.items()
	if items then
		return items
	end
	local built = {}
	local MasterItems = mod:original_require("scripts/backend/master_items")
	for _, item in pairs(MasterItems.get_cached() or {}) do
		local trait = type(item) == "table" and item.trait
		if type(trait) == "string" and not built[trait] then
			local icon = type(item.icon_small) == "string" and item.icon_small ~= "" and item.icon_small or nil
			local name = type(item.display_name) == "string" and item.display_name ~= ""
				and Localize.game(item.display_name) or nil
			built[trait] = { icon = icon, name = name }
		end
	end
	if next(built) then
		items = built
	end
	return built
end

---@param trait_name string
---@param buff_id string
---@return string|nil family
---@return string|nil blessing
function TraitInfo.blessing_of(trait_name, buff_id)
	local family = trait_name:match("^weapon_trait_bespoke_(.-_p%d+)_")
	if not family then
		return nil, nil
	end
	local prefix = BESPOKE_PREFIX .. family .. "_"
	return family, buff_id:sub(1, #prefix) == prefix and buff_id:sub(#prefix + 1) or nil
end

local trait_of_buff, trait_of_blessing = nil, nil

local function index_traits()
	trait_of_buff, trait_of_blessing = {}, {}
	local WeaponTraitTemplates = mod:original_require("scripts/settings/equipment/weapon_traits/weapon_trait_templates")
	for trait_name, trait in pairs(WeaponTraitTemplates) do
		if type(trait_name) == "string" and type(trait) == "table" and type(trait.buffs) == "table" then
			for buff_id in pairs(trait.buffs) do
				trait_of_buff[buff_id] = trait_of_buff[buff_id] or trait_name
				local _, blessing = TraitInfo.blessing_of(trait_name, buff_id)
				if blessing then
					local traits = trait_of_blessing[blessing]
					if not traits then
						traits = {}
						trait_of_blessing[blessing] = traits
					end
					traits[#traits + 1] = trait_name
				end
			end
		end
	end
end

local ONE = {}

---@param buff_id string
---@return string[]|nil
function TraitInfo.traits_of(buff_id)
	if not trait_of_buff then
		index_traits()
	end
	local blessing = buff_id:match("^weapon_trait_bespoke_%*_(.+)$")
	if blessing then
		return trait_of_blessing[blessing]
	end
	local trait = trait_of_buff[buff_id]
	if not trait then
		return nil
	end
	ONE[1] = trait
	return ONE
end

---@param buff_id string
---@return string|nil
function TraitInfo.trait_of(buff_id)
	local traits = TraitInfo.traits_of(buff_id)
	return traits and traits[1] or nil
end

local icon_by_texture = {}
---@param texture string
---@return table|nil
function TraitInfo.texture_icon(texture)
	local descriptor = icon_by_texture[texture]
	if not descriptor then
		local ok, loaded = pcall(Application.can_get_resource, "texture", texture)
		if ok and loaded then
			descriptor = { material = IconOptions.MATERIAL, values = {} }
			descriptor.values[IconOptions.TEXTURE_SLOT] = texture
			descriptor.values[IconOptions.PROGRESS_SLOT] = 1
			icon_by_texture[texture] = descriptor
		end
	end
	return descriptor
end

---@param buff_id string
---@return TraitItem|nil
function TraitInfo.for_buff(buff_id)
	local traits = TraitInfo.traits_of(buff_id)
	local all_items = traits and TraitInfo.items()
	for i = 1, traits and #traits or 0 do
		local item = all_items[traits[i]]
		if item then
			return item
		end
	end
	return nil
end

local icon_of_id, retry_at = {}, {}
local RETRY_SECONDS = 2

---@param buff_id string
---@return table|nil
function TraitInfo.icon(buff_id)
	local descriptor = icon_of_id[buff_id]
	if descriptor then
		return descriptor
	end
	local now = time_now()
	if (retry_at[buff_id] or 0) > now then
		return nil
	end
	local traits = TraitInfo.traits_of(buff_id)
	local all_items = traits and TraitInfo.items()
	for i = 1, traits and #traits or 0 do
		local item = all_items[traits[i]]
		descriptor = item and item.icon and TraitInfo.texture_icon(item.icon)
		if descriptor then
			icon_of_id[buff_id] = descriptor
			return descriptor
		end
	end
	retry_at[buff_id] = now + RETRY_SECONDS
	return nil
end

mod.hud_studio_trait_info = TraitInfo

return TraitInfo
