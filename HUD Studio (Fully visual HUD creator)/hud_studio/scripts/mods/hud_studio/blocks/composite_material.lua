---@class mod : DMFMod
local mod = get_mod("hud_studio")

if mod.hud_studio_composite_material then
	return mod.hud_studio_composite_material
end

local UIRenderer = require("scripts/managers/ui/ui_renderer")

local MaterialDeps = mod:core(mod.hud_studio_material_deps, "document/material_deps")
local SimpleAssets = mod:core(mod.hud_studio_simple_assets, "blocks/simple_assets")
local type = type
local pairs = pairs
local pcall = pcall
local vector2 = Vector2
local vector3_from_array = Vector3 and Vector3.from_array
local quaternion_from_elements = Quaternion and Quaternion.from_elements
local material_set_texture = Material and Material.set_texture
local material_set_scalar = Material and Material.set_scalar
local material_set_resource = Material and Material.set_resource
local material_set_vector2 = Material and Material.set_vector2
local material_set_vector3 = Material and Material.set_vector3
local material_set_vector4 = Material and Material.set_vector4

local materials_by_renderer = setmetatable({}, { __mode = "k" })

---@param ui_renderer table
---@param material userdata
local function destroy_material(ui_renderer, material)
	pcall(UIRenderer.destroy_material, ui_renderer, material, false)
end

---@class CompositeMaterial
local CompositeMaterial = {}

---@param value any
---@return boolean
function CompositeMaterial.is_descriptor(value)
	return type(value) == "table" and type(value.material) == "string" and value.material ~= ""
end

---@param value any
---@return string|nil
function CompositeMaterial.base(value)
	value = SimpleAssets.resolve(value)
	if CompositeMaterial.is_descriptor(value) then
		return value.material
	end
	if type(value) == "string" and value ~= "" then
		return value
	end
	return nil
end

local TEXTURE_SEGMENT = "/textures/"
local TEXTURE_CARRIER = "content/ui/materials/base/ui_default_base"

---@type table<string, table|false>
local texture_descriptors = {}

---@param value any
---@return table|nil
local function texture_descriptor(value)
	if type(value) ~= "string" then
		return nil
	end
	local descriptor = texture_descriptors[value]
	if descriptor == nil then
		descriptor = value:find(TEXTURE_SEGMENT, 1, true) ~= nil
			and { material = TEXTURE_CARRIER, values = { texture_map = value }, static = true }
		texture_descriptors[value] = descriptor
	end
	return descriptor or nil
end

---@param value any
---@return boolean
function CompositeMaterial.is_texture(value)
	return texture_descriptor(value) ~= nil
end

---@param value any
---@param ui_renderer table
---@return string|userdata|nil
function CompositeMaterial.drawable(value, ui_renderer)
	value = SimpleAssets.resolve(value)
	if CompositeMaterial.is_descriptor(value) then
		return CompositeMaterial.resolve(ui_renderer, value)
	end
	if type(value) ~= "string" or value == "" then
		return nil
	end
	local descriptor = texture_descriptor(value)
	if descriptor then
		if not MaterialDeps.ready_to_draw(TEXTURE_CARRIER) then
			return nil
		end
		return CompositeMaterial.resolve(ui_renderer, descriptor)
	end
	return value
end

---@param material userdata
---@param slot string
---@param value string
---@return boolean
local function set_texture_value(material, slot, value)
	if value == "" then
		material_set_texture(material, slot, nil)
		return true
	end
	local status = MaterialDeps.require(value)
	if status == "ready" or status == "unmapped" then
		material_set_texture(material, slot, value)
		return true
	end
	return false
end

---@param material userdata
---@param slot string
---@param value any
---@return boolean
local function set_value(material, slot, value)
	local value_type = type(value)
	if value_type == "string" then
		return set_texture_value(material, slot, value)
	elseif value_type == "number" then
		material_set_scalar(material, slot, value)
	elseif value_type == "userdata" then

		material_set_resource(material, slot, value)
	elseif value_type == "table" then
		local count = #value
		if count == 1 then
			material_set_scalar(material, slot, value[1])
		elseif count == 2 then
			material_set_vector2(material, slot, vector2(value[1], value[2]))
		elseif count == 3 then
			material_set_vector3(material, slot, vector3_from_array(value))
		elseif count == 4 then
			material_set_vector4(material, slot, quaternion_from_elements(value[1], value[2], value[3], value[4]))
		end
	end
	return true
end

---@param material userdata
---@param slot string
---@param value any
---@return boolean
local function apply_value(material, slot, value)
	local ok, applied = pcall(set_value, material, slot, value)
	return not ok or applied
end

---@param ui_renderer table
---@param descriptor table
---@return userdata|nil
function CompositeMaterial.resolve(ui_renderer, descriptor)
	if not ui_renderer or not CompositeMaterial.is_descriptor(descriptor) then
		return nil
	end

	local base_path = descriptor.material
	local materials = materials_by_renderer[ui_renderer]
	if not materials then
		materials = setmetatable({}, { __mode = "k" })
		materials_by_renderer[ui_renderer] = materials
	end

	local entry = materials[descriptor]
	if not entry or entry.base ~= base_path then

		if entry then
			destroy_material(ui_renderer, entry.material)
			materials[descriptor] = nil
		end
		local created_ok, created = pcall(UIRenderer.create_material, ui_renderer, base_path, false)
		if not created_ok or not created then
			return nil
		end
		entry = { base = base_path, material = created }
		materials[descriptor] = entry
	end
	local material = entry.material

	local values = descriptor.values
	if not entry.applied and type(values) == "table" then
		local all_applied = true
		for slot, value in pairs(values) do
			if not apply_value(material, slot, value) then
				all_applied = false
			end
		end
		entry.applied = descriptor.static and all_applied or nil
	end

	return material
end

---@param descriptor table|nil
function CompositeMaterial.release(descriptor)
	if type(descriptor) ~= "table" then
		return
	end
	for ui_renderer, materials in pairs(materials_by_renderer) do
		local entry = materials[descriptor]
		if entry then
			destroy_material(ui_renderer, entry.material)
			materials[descriptor] = nil
		end
	end
end

---@param ui_renderer table|nil
---@return integer destroyed
function CompositeMaterial.release_renderer(ui_renderer)
	local materials = ui_renderer and materials_by_renderer[ui_renderer]
	if not materials then
		return 0
	end
	local destroyed = 0
	for descriptor, entry in pairs(materials) do
		destroy_material(ui_renderer, entry.material)
		materials[descriptor] = nil
		destroyed = destroyed + 1
	end
	materials_by_renderer[ui_renderer] = nil
	return destroyed
end

---@return integer destroyed
function CompositeMaterial.release_all()
	local destroyed = 0
	for ui_renderer in pairs(materials_by_renderer) do
		destroyed = destroyed + CompositeMaterial.release_renderer(ui_renderer)
	end
	return destroyed
end

mod.hud_studio_composite_material = CompositeMaterial
return CompositeMaterial
