
local mod = get_mod("hud_studio")

if mod.hud_studio_swatch_component then
	return mod.hud_studio_swatch_component
end

local NodeTypes = mod:core(mod.hud_studio_node_registry, "blocks/registry")
local RectNode = mod:core(mod.hud_studio_nodes_rect, "blocks/node_types/rect")
local MaterialDeps = mod:core(mod.hud_studio_material_deps, "document/material_deps")
local CompositeMaterial = mod:core(mod.hud_studio_composite_material, "blocks/composite_material")
local SimpleAssets = mod:core(mod.hud_studio_simple_assets, "blocks/simple_assets")

local Swatch = {}

local COLOR = {
	BG = { 50, 130, 130, 138 },
}

function Swatch.draw(d, spec, x, y, z, size, opts)
	local node_type = NodeTypes.get(spec.type)
	opts = opts or {}

	local color = spec.color or (node_type and node_type.swatch_color) or Color.white(255, true)

	d:rect(x, y, z, size, size, opts.bg or COLOR.BG)
	d:outline(x, y, z + 5, size, size, Color.black(80, true))

	local material = SimpleAssets.resolve(spec.material)
	local base = CompositeMaterial.base(material)
	local has_material = (type(base) == "string" and base ~= "")

	if has_material then

		if MaterialDeps.ready_to_draw(base) then
			local uvs = RectNode.uv_name_to_value(spec.uv) or nil
			local drawable = material
			if CompositeMaterial.is_descriptor(material) then
				drawable = CompositeMaterial.resolve(d.ui_renderer, material)
			end

			if drawable then
				d:texture(drawable, x + 2, y + 2, z + 1, size - 4, size - 4, color, uvs)
			end
		end
	elseif node_type and node_type.draw_swatch then
		node_type.draw_swatch(d, x, y, z, size, color)
	end
end

mod.hud_studio_swatch_component = Swatch

return Swatch
