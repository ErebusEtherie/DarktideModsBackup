---@class mod
local mod = get_mod("hud_studio")

if mod.hud_studio_pocketables_fields then
	return mod.hud_studio_pocketables_fields
end

local Player = mod.dl.player
local Pocketable = mod:core(mod.hud_studio_player_pocketable_read, "sources/player/reads/pocketable_read")
local WieldedSlot = mod:core(mod.hud_studio_wielded_slot_fields, "sources/player/reads/wielded_slot")

local player_extensions, read, read_wielded_slot = Player.extensions, Pocketable.read, WieldedSlot.read

local POCKETABLE_SLOT = WieldedSlot.POCKETABLE

local TOME = {
	item = "tome_pocketable",
	icon = "content/ui/materials/icons/pocketables/hud/scripture",
	icon_small = "content/ui/materials/icons/pocketables/hud/small/party_scripture",
	color = { 255, 235, 200, 110 },
}
local GRIMOIRE = {
	item = "grimoire_pocketable",
	icon = "content/ui/materials/icons/pocketables/hud/grimoire",
	icon_small = "content/ui/materials/icons/pocketables/hud/small/party_grimoire",
	color = { 255, 175, 95, 220 },
}

local DEPLOYABLE_COLOR = { 255, 255, 255, 255 }

---@class PocketablesFields : FieldWriter
local PocketablesFields = {}

---@param out table
local function write_defaults_local(out)
	out.id, out.icon, out._icon_small, out.color = nil, nil, nil, nil
	out.held, out.is_equipped = false, false
	out.deployable_is_held, out.deployable_is_equipped = false, false
	out.tome_is_held, out.tome_is_equipped = false, false
	out.grimoire_is_held, out.grimoire_is_equipped = false, false
end

PocketablesFields.write_defaults = write_defaults_local

---@param out table
---@param unit Unit | nil
function PocketablesFields.write(out, unit)
	local item_name, icon, icon_small, _, template_name = read(unit, POCKETABLE_SLOT)

	if item_name == nil then
		return write_defaults_local(out)
	end

	out.id = template_name

	local unit_data = player_extensions(unit, "unit_data_system")
	local slot_is_wielded = read_wielded_slot(unit_data) == POCKETABLE_SLOT

	local tome_is_held = item_name:find(TOME.item, 1, true) ~= nil
	local grimoire_is_held = item_name:find(GRIMOIRE.item, 1, true) ~= nil

	local deployable_is_held = not tome_is_held and not grimoire_is_held

	out.held = true
	out.tome_is_held = tome_is_held
	out.grimoire_is_held = grimoire_is_held
	out.deployable_is_held = deployable_is_held

	out.is_equipped = slot_is_wielded
	out.tome_is_equipped = tome_is_held and slot_is_wielded
	out.grimoire_is_equipped = grimoire_is_held and slot_is_wielded
	out.deployable_is_equipped = deployable_is_held and slot_is_wielded

	local collectible = (tome_is_held and TOME) or (grimoire_is_held and GRIMOIRE) or nil

	if collectible then
		out.icon = collectible.icon
		out._icon_small = collectible.icon_small
		out.color = collectible.color
	else
		out.icon = icon
		out._icon_small = icon_small
		out.color = DEPLOYABLE_COLOR
	end
end

mod.hud_studio_pocketables_fields = PocketablesFields

return PocketablesFields
