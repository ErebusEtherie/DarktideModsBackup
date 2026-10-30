---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_captions then
	return mod.hud_studio_block_library_captions
end

---@class BlockLibraryCaptions
local Captions = {}

---@param cat LibraryCategory?
---@return string
function Captions.cat_caption(cat)
	if not cat then
		return "?"
	end
	if cat.kind == "all" then
		return mod:localize("lib_cat_all")
	elseif cat.kind == "workspace" and not cat.workspace then
		return mod:localize("lib_cat_saved")
	end
	return cat.label
end

---@param slot string  a source id
---@param short boolean?
---@return string
function Captions.slot_face(slot, short)
	if slot == "player_spectated" then
		return mod:localize(short and "lib_bind_spectated" or "lib_edit_spectated")
	end

	local slot_number = tonumber(string.match(slot, "^player_(%d+)$"))
	return slot_number == 1 and mod:localize("lib_bind_you")
		or slot_number and mod:localize("lib_bind_player", slot_number)
		or slot
end

---@param slot string
---@return string
function Captions.tile_face(slot)
	local slot_number = tonumber(string.match(slot, "^player_(%d+)$"))
	if slot_number and slot_number > 1 then
		return mod:localize("lib_bind_player_short", slot_number)
	end
	return Captions.slot_face(slot, true)
end

---@type string[]
local CAT_HEADINGS = {}

---@type { rows: string, grid: string }
local MODE_CAPTIONS = {}

---@return string[]
function Captions.cat_headings()
	if not CAT_HEADINGS[1] then
		CAT_HEADINGS[1] = mod:localize("lib_section_workspaces")
		CAT_HEADINGS[2] = mod:localize("lib_section_mods")
	end
	return CAT_HEADINGS
end

---@return { rows: string, grid: string }
function Captions.mode_captions()
	if not MODE_CAPTIONS.rows then
		MODE_CAPTIONS.rows = mod:localize("lib_mode_rows")
		MODE_CAPTIONS.grid = mod:localize("lib_mode_grid")
	end
	return MODE_CAPTIONS
end

mod.hud_studio_block_library_captions = Captions

return Captions
