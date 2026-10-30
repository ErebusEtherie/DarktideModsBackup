---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_status_chips then
	return mod.hud_studio_block_library_status_chips
end

local Chip = mod:core(mod.hud_studio_chip_component, "hud/editor/elements/chip/chip")
local Session = mod:core(mod.hud_studio_session, "document/session")

---@class BlockLibraryStatusChips
local StatusChips = {}

local SYNC_CHIP = {
	synced = { key = "lib_sync_synced", color = Chip.COLOR.ON },
	changed = { key = "lib_sync_changed", color = Chip.COLOR.INFO },
	unexported = { key = "lib_sync_unexported", color = Chip.COLOR.OFF },
}

---@param d Draw
---@param entry LibraryCatalogueEntry
---@return number width
function StatusChips.draw(d, entry, right, y, z)
	local used = 0
	local chip = SYNC_CHIP[entry.sync]
	if chip then
		local text = mod:localize(chip.key)
		local w = Chip.width(d, text)
		Chip.draw(d, text, right - w, y, z, chip.color, w)
		used = w + Chip.GAP
	end
	if entry.origin == "user" and Session.edited_saves(entry.workspace)[entry.name] then
		local text = mod:localize("lib_chip_unsaved_changes")
		local w = Chip.width(d, text)
		Chip.draw(d, text, right - used - w, y, z, Chip.COLOR.UNSAVED, w)
		used = used + w + Chip.GAP
	end
	return used
end

mod.hud_studio_block_library_status_chips = StatusChips

return StatusChips
