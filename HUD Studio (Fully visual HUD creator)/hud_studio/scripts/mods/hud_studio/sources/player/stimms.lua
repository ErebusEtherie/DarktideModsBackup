---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_stimms then
	return mod.hud_studio_player_stimms
end

local AbilityFields = mod:core(mod.hud_studio_ability_fields, "sources/player/fields/ability/ability")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Pocketable = mod:core(mod.hud_studio_player_pocketable_read, "sources/player/reads/pocketable_read")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")

local read, write_config = Pocketable.read, AbilityFields.write_config

local STIM_SLOT = WieldedSlot.STIMM

local HIVE_SCUM_ABILITY_ID = "pocketable_ability"

local HIVE_SCUM_ICON = "content/ui/materials/icons/pocketables/hud/syringe_broker"

local scratch = {}

---@type PlayerField
local Field = {
	fields = {
		stimms = {
			id = DataTypes.id_field("stimm", "id of the held stimm"),
			icon = DataTypes.material({
				short = "Held stimm icon",
				options = DataTypes.VARIANT_OPTIONS,
				resolve = DataTypes.resolve_icon_variant,
			}),
			held = DataTypes.boolean({ short = "Any stimm held right now?" }),
			held_color = DataTypes.argb({ short = "Vanilla tint for held stimm" }),
		},
	},
	sections = {
		{ id = "id", label = "ID" },
		{ id = "icon", label = "Icon" },
		{ id = "status", label = "Status" },
		{ id = "hive_scum", label = "Hive Scum" },
	},
	field_meta = {
		["stimms.id"] = { section = "id" },
		["stimms.icon"] = { section = "icon" },
		["stimms.held"] = { section = "status" },
		["stimms.held_color"] = { section = "hive_scum" },
	},

	ingredients = { stimms = { "_icon_small" } },
	write = function(values, player, unit, time_now)
		local stimms = values.stimms or {}
		values.stimms = stimms

		local item_name
		item_name, stimms.icon, stimms._icon_small, stimms.held_color, stimms.id = read(unit, STIM_SLOT)
		stimms.held = item_name ~= nil

		if not stimms.icon and write_config(scratch, unit, HIVE_SCUM_ABILITY_ID, player).id ~= nil then
			stimms.icon = HIVE_SCUM_ICON
		end
	end,
}

mod.hud_studio_player_stimms = Field
return Field
