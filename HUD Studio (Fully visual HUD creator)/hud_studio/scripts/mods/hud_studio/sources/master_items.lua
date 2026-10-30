---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_master_items then
	return mod.hud_studio_master_items
end

local MASTER_ITEMS_PATH = "scripts/backend/master_items"

---@class MasterItemsRead
local MasterItems = {}

---@return table<string, table>|nil
function MasterItems.all()

	local ok_require, GameMasterItems = pcall(mod.original_require, mod, MASTER_ITEMS_PATH)
	if not ok_require or type(GameMasterItems) ~= "table" then
		return nil
	end
	local ok_cache, items = pcall(GameMasterItems.get_cached)
	return ok_cache and type(items) == "table" and items or nil
end

mod.hud_studio_master_items = MasterItems

return MasterItems
