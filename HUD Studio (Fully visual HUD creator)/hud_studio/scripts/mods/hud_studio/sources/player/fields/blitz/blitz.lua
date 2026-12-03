---@class mod
local mod = get_mod("hud_studio")

if mod.hud_studio_blitz_fields then
	return mod.hud_studio_blitz_fields
end

local AbilityFields = mod:core(mod.hud_studio_ability_fields, "sources/player/fields/ability/ability")
local Blitz = mod:core(mod.hud_studio_player_blitz_read, "sources/player/reads/blitz_read")
local Localize = mod:core(mod.hud_studio_source_localize, "sources/localize")

local write_config, read_item, read_icon_small, localize =
	AbilityFields.write_config, Blitz.item, Blitz.icon_small, Localize.game

local ABILITY_ID = "grenade_ability"

local scratch = {}

---@class BlitzFields : FieldWriter
local BlitzFields = {}

---@param out table
function BlitzFields.write_defaults(out)
	out.id, out.name, out.icon, out._icon_small = nil, nil, nil, nil
end

---@param out table
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
function BlitzFields.write(out, player, unit)
	local ability, config = write_config(scratch, unit, ABILITY_ID, player)
	local item = read_item(player, unit, ability.inventory_item_name)
	out.id = ability.id
	out.name = localize(item and item.display_name) or localize(ability.name_loc)
	out.icon = item and item.hud_icon or ability.icon
	out._icon_small = read_icon_small(item, config)
end

mod.hud_studio_blitz_fields = BlitzFields

return BlitzFields
