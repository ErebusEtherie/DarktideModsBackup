---@class mod
local mod = get_mod("hud_studio")

if mod.hud_studio_archetype_fields then
	return mod.hud_studio_archetype_fields
end

local Player = mod.dl.player
local Localize = mod:core(mod.hud_studio_source_localize, "sources/localize")

local UISettings = require("scripts/settings/ui/ui_settings")

local read, localize, slot_colors = Player.archetype, Localize.game, UISettings.player_slot_colors

local pcall, type = pcall, type
local _icons = mod.dl.icons.icons

local _archetype_glyph = {
	psyker = _icons.emblem_psyker_alt,
	ogryn = _icons.emblem_ogryn,
	veteran = _icons.emblem_veteran,
	zealot = _icons.emblem_zealot,
	adamant = _icons.emblem_arbitrator,
	broker = _icons.emblem_hive_scum,
	cryptic = _icons.emblem_skitarii,
}

---@param player DL_PlayerObject
---@return integer|nil
local function game_slot(player)
	if not player.slot then
		return nil
	end
	local ok, slot = pcall(player.slot, player)
	return ok and type(slot) == "number" and slot or nil
end

---@class ArchetypeFields : FieldWriter
local ArchetypeFields = {}

---@param out table
local function write_defaults_local(out)
	out.id, out.archetype, out.text_icon, out.slot, out.slot_color = nil, nil, nil, nil, nil
end

ArchetypeFields.write_defaults = write_defaults_local

---@param out table
---@param player DL_PlayerObject | nil
function ArchetypeFields.write(out, player)
	if not player then
		return write_defaults_local(out)
	end

	local archetype = read(player)
	out.id = archetype and archetype.name or nil
	out.archetype = archetype and localize(archetype.archetype_name) or nil
	out.text_icon = archetype and _archetype_glyph[archetype.name] or nil

	local slot = game_slot(player)
	out.slot = slot

	out.slot_color = slot and slot_colors[slot] or nil
end

mod.hud_studio_archetype_fields = ArchetypeFields

return ArchetypeFields
