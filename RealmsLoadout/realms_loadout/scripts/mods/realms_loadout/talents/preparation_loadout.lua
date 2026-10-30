-- RL-owned adapter for Realms' pre-1.13 preparation presentation only.
-- Never convert the live profile back to numeric talents: native gameplay and
-- rpc_update_talents now require tier, node_name and target_slot together.
local CharacterSheet = require("scripts/utilities/character_sheet")
local MasterItems = require("scripts/backend/master_items")
local Presentation = {}

function Presentation.build(profile)
	local loadout = profile and profile.loadout or {}
	local skills, signature = {}, {}
	local talents = profile and profile.talents or {}
	local names = table.keys(talents)
	table.sort(names)
	for _, name in ipairs(names) do
		local data = talents[name]
		signature[#signature + 1] = table.concat({ name, data.tier, data.node_name or "", data.target_slot or "" }, "=")
	end
	if profile then
		local class_loadout = { ability = {}, blitz = {}, aura = {}, pocketable = {} }
		CharacterSheet.class_loadout(profile, class_loadout, nil, talents, true)
		for _, id in ipairs({ "ability", "blitz", "aura" }) do
			local entry = class_loadout[id]
			if entry and entry.talent and entry.icon then
				skills[#skills + 1] = { icon = entry.icon, loadout_id = id,
					node_type = id == "blitz" and "tactical" or id, talent = entry.talent }
			end
		end
		local archetype = profile.archetype
		local path = archetype and archetype.talent_layout_file_path
		for _, node in ipairs(path and require(path).nodes or {}) do
			local data = talents[node.talent]
			if node.type == "keystone" and data and data.node_name == node.widget_name and data.tier > 0 then
				skills[#skills + 1] = { icon = node.icon, loadout_id = "keystone",
					node_type = "keystone", talent = archetype.talents[node.talent] }
			end
		end
	end
	local weapons, keys = {}, {}
	for _, slot in ipairs({ "slot_primary", "slot_secondary" }) do
		local item = loadout[slot]
		local master = item and item.name and MasterItems.get_item(item.name)
		weapons[#weapons + 1] = { icon = master and master.hud_icon or item and item.hud_icon, item = item, slot = slot }
		keys[#keys + 1] = item and (item.gear_id or item.name) or ""
	end
	keys[#keys + 1] = table.concat(signature, ",")
	return { loadout_key = table.concat(keys, "\31"), skills = skills, weapons = weapons }
end

function Presentation.install(mod)
	local realms = get_mod("Realms")
	if not realms or Presentation.installed then return end
	Presentation.installed = true
	-- Realms uses io_dofile, not require, and creates a new module per call.
	-- Intercept that exact module before its model captures the returned table.
	mod:hook(realms, "io_dofile", function(func, self, path, ...)
		local result = func(self, path, ...)
		if path == "Realms/scripts/mods/Realms/views/preparation_view/loadout" then
			mod:hook(result, "presentation", function(_, profile) return Presentation.build(profile) end)
		end
		return result
	end)
end

return Presentation
