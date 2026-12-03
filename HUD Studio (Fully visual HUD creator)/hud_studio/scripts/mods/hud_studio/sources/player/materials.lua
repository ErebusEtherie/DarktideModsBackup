---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_materials then
	return mod.hud_studio_player_materials
end

local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local MaterialsFields = mod:core(mod.hud_studio_materials_fields, "sources/player/fields/materials/materials")
local write = MaterialsFields.write

---@type PlayerField
local Field = {
	fields = {
		materials = {
			plasteel_count = DataTypes.integer({ short = "Plasteel collected this mission" }),
			diamantine_count = DataTypes.integer({ short = "Diamantine collected this mission" }),
			scrap_count = DataTypes.integer({ short = "Expedition scrap collected this mission" }),
			loot_count = DataTypes.integer({
				short = "Expedition loot collected this mission",
				long = "Minus what they dropped on death",
			}),
		},
	},
	write = function(values, player)
		local materials = values.materials or {}
		values.materials = materials

		write(materials, player)
	end,
}

mod.hud_studio_player_materials = Field
return Field
