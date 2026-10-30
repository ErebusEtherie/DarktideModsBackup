---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_stimms then
	return mod.hud_studio_player_stimms
end

local Ability = mod:core(mod.hud_studio_player_ability_read, "sources/player/reads/ability_read")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Pocketable = mod:core(mod.hud_studio_player_pocketable_read, "sources/player/reads/pocketable_read")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")

local STIM_SLOT = WieldedSlot.STIMM

local HIVE_SCUM_ABILITY_ID = "pocketable_ability"

local HIVE_SCUM_ICON = "content/ui/materials/icons/pocketables/hud/syringe_broker"

local scratch = {}

---@type PlayerField
local Field = {
	fields = {
		stimms = {
			id = DataTypes.id_field("stimm", "id of the held stimm"),
			icon = DataTypes.field("material", "path of material to held stimm icon"),
			icon_small = DataTypes.field("material", "path of material to held stimm icon (small)"),
			held = DataTypes.field("boolean", "whether a stim is currently carried"),
			held_color = DataTypes.field("rgba", "the color tint for the current stimm"),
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
		["stimms.icon_small"] = { section = "icon" },
		["stimms.held"] = { section = "status" },
		["stimms.held_color"] = { section = "hive_scum" },
	},
}

---@param values table                    per-slot output table, rewritten in place
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
function Field.write(values, player, unit)
	local stimms = values.stimms or {}
	values.stimms = stimms

	local item_name
	item_name, stimms.icon, stimms.icon_small, stimms.held_color, stimms.id = Pocketable.read(unit, STIM_SLOT)
	stimms.held = item_name ~= nil

	if not stimms.icon and Ability.read_config(unit, HIVE_SCUM_ABILITY_ID, scratch, player).id ~= nil then
		stimms.icon = HIVE_SCUM_ICON
	end
end

mod.hud_studio_player_stimms = Field
return Field
