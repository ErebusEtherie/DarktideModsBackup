---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_materials_read then
	return mod.hud_studio_player_materials_read
end

local pcall, tonumber, table_clear = pcall, tonumber, table.clear
local Managers = Managers

---@type table<string, {plasteel: number, diamantine: number, scrap: number}>
local collected = {}

---@param peer_id string
local function bank(peer_id, material, amount)
	local counts = collected[peer_id]
	if not counts then
		counts = { plasteel = 0, diamantine = 0, scrap = 0 }
		collected[peer_id] = counts
	end
	counts[material] = counts[material] + amount
end

local function on_material(_, peer_id, material_type, material_size)
	if peer_id and (material_type == "plasteel" or material_type == "diamantine") then

		local ok, value = pcall(
			Managers.backend.session_setting,
			Managers.backend,
			"craftingMaterials",
			material_type,
			material_size,
			"value"
		)
		bank(peer_id, material_type, ok and tonumber(value) or 0)
	end
end

local function on_scrap(_, peer_id, amount)
	if peer_id and amount then
		bank(peer_id, "scrap", amount)
	end
end

local installed = false

---@class MaterialsRead
local MaterialsRead = {}

function MaterialsRead.watch()
	if installed then
		return
	end

	installed = true

	mod:hook_safe("PickupSystem", "_show_collected_materials_notification", on_material)
	mod:hook_safe("ExpeditionCurrencyHandler", "_show_collected_materials_notification", on_scrap)
	mod:hook_safe("PickupSystem", "init", function()
		table_clear(collected)
	end)
end

---@param player DL_PlayerObject | nil
---@return string | nil
function MaterialsRead.peer_id(player)
	if not player or not player:is_human_controlled() then
		return nil
	end

	local ok, peer_id = pcall(player.peer_id, player)

	return ok and peer_id or nil
end

---@param peer_id string
---@return number plasteel, number diamantine, number scrap
function MaterialsRead.counts(peer_id)
	local counts = collected[peer_id]

	if not counts then
		return 0, 0, 0
	end

	return counts.plasteel, counts.diamantine, counts.scrap
end

---@param peer_id string
---@return number
function MaterialsRead.loot(peer_id)
	local game_mode = Managers.state.game_mode
	game_mode = game_mode and game_mode:game_mode()
	local loot_handler = game_mode and game_mode.get_loot_handler and game_mode:get_loot_handler()
	return loot_handler and loot_handler:collected_player_loot_telemetry_only(peer_id) or 0
end

mod.hud_studio_player_materials_read = MaterialsRead
return MaterialsRead
