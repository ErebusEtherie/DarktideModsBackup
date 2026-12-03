---@class mod
local mod = get_mod("hud_studio")

if mod.hud_studio_materials_fields then
	return mod.hud_studio_materials_fields
end

local MaterialsRead = mod:core(mod.hud_studio_player_materials_read, "sources/player/reads/materials_read")
local watch, read_peer_id, read_counts, read_loot =
	MaterialsRead.watch, MaterialsRead.peer_id, MaterialsRead.counts, MaterialsRead.loot

---@class MaterialsFields : FieldWriter
local MaterialsFields = {}

---@param out table
local function write_defaults_local(out)
	out.plasteel_count, out.diamantine_count, out.scrap_count, out.loot_count = 0, 0, 0, 0
end

MaterialsFields.write_defaults = write_defaults_local

---@param out table
---@param player DL_PlayerObject | nil
function MaterialsFields.write(out, player)
	watch()

	local peer_id = read_peer_id(player)

	if not peer_id then
		return write_defaults_local(out)
	end

	out.plasteel_count, out.diamantine_count, out.scrap_count = read_counts(peer_id)
	out.loot_count = read_loot(peer_id)
end

mod.hud_studio_materials_fields = MaterialsFields

return MaterialsFields
