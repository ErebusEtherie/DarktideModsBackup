local mod = get_mod("SoloWarrior")
local MissionTemplates = require("scripts/settings/mission/mission_templates")

local Campaign = {}
if type(mod:get("campaign_progress")) ~= "table" then mod:set("campaign_progress", {}) end

-- Incoming branches are explicit prerequisites. A merge is unlocked only when
-- every listed predecessor has been completed. A node may optionally define
-- special_condition stores a Solo Play circumstance id; if the game build uses
-- a localized-only label, special_condition_label resolves it from Solo Play.
local nodes = {
 { id = "prologue", mission = "prologue", label = "The Tancred Bastion", tier = 1, expedition = "none", chapter = 1, requires = {} },
	{ id = "consignment", mission = "fm_cargo", label = "Consignment Yard", tier = 1, expedition = "none", special_condition = "ember_01", special_condition_display = "Inferno", requires = { "prologue" } },
	{ id = "enclavum", mission = "fm_resurgence", label = "Enclavum Baross", tier = 1, expedition = "none", requires = { "prologue" } },
	{ id = "chasm_logistratum", mission = "lm_rails", label = "Chasm Logistratum", tier = 1, expedition = "lightning", requires = { "prologue" } },
	{ id = "power_matrix", mission = "lm_cooling", label = "Power Matrix", tier = 2, expedition = "none", special_condition = "mutator_havoc_tougher_skin", special_condition_display = "Pus-hardened Skin", requires = { "consignment" } },
	{ id = "comms_plex", mission = "hm_complex", label = "Comms-Plex 154/2f", tier = 2, expedition = "none", special_condition = "ventilation_purge_with_snipers_01", special_condition_display = "Sniper Gauntlet + Ventilation Purge", requires = { "enclavum" } },
	{ id = "ascension_riser", mission = "dm_rise", label = "Ascension Riser 31", tier = 2, expedition = "lightning", special_condition = "moebian_21st_01", requires = { "chasm_logistratum" } },
	{ id = "smelter_complex", mission = "dm_forge", label = "Smelter Complex", tier = 2, expedition = "none", special_condition = "plasma_smugglers_default", special_condition_display = "Outgunned", requires = { "power_matrix" } },
	{ id = "archivum_sycorax", mission = "cm_archives", label = "Archivum Sycorax", tier = 2, expedition = "none", special_condition = "bolstering_minions_01", special_condition_display = "Rampaging Enemies", requires = { "comms_plex" } },
	{ id = "hab_dreyko", mission = "cm_habs", label = "Hab Dreyko", tier = 2, expedition = "lightning", special_condition = "darkness_01", special_condition_display = "Power Supply Interruption", requires = { "ascension_riser" } },
	{ id = "chasm_station", mission = "km_station", label = "Chasm Station", tier = 2, expedition = "lightning", requires = { "hab_dreyko" } },
	{ id = "rolling_steel", mission = "op_train", label = "Rolling Steel", tier = 3, expedition = "none", requires = { "smelter_complex", "archivum_sycorax", "chasm_station" } },
	{ id = "clandestium", mission_candidates = { "core_research", "clandestium_gloriana", "cm_clandestium" }, label = "Clandestium Gloriana", tier = 3, expedition = "none", requires = { "rolling_steel" } },
	{ id = "silo_cluster", mission = "dm_stockpile", label = "Silo Cluster", tier = 3, expedition = "nurgle_flies", special_condition = "rotten_armor", requires = { "clandestium" } },
	{ id = "refinery_delta", mission = "hm_strain", label = "Refinery Delta", tier = 3, expedition = "sand_vortex", special_condition = "mutator_havoc_enemies_corrupted", special_condition_display = "The Blight Spreads", requires = { "clandestium" } },
	{ id = "vigil_station", mission = "hm_cartel", label = "Vigil Station Oblivium", tier = 3, expedition = "nurgle_flies", special_condition = "mutator_encroaching_garden", special_condition_display = "The Encroaching Garden", requires = { "silo_cluster" } },
	{ id = "relay_station", mission = "dm_propaganda", label = "Relay Station TRS-150", tier = 3, expedition = "sand_vortex", requires = { "refinery_delta" } },
	{ id = "magistrati_oubliette", mission = "km_enforcer", label = "Magistrati Oubliette", tier = 3, expedition = "nurgle_flies", special_condition = "toxic_gas_cultist_grenadier", special_condition_display = "Pox Gas + Cultist Grenadiers", requires = { "vigil_station" } },
	{ id = "excise_vault", mission = "lm_scavenge", label = "Excise Vault Spireside-13", tier = 3, expedition = "sand_vortex", special_condition = "hunting_grounds_01", special_condition_label = "Hunting Grounds", requires = { "relay_station" } },
	{ id = "orthus_offensive", mission = "km_enforcer_twins", label = "The Orthus Offensive", tier = 3, expedition = "none", requires = { "magistrati_oubliette" } },
	{ id = "no_mans_land", mission = "op_no_mans_land", label = "No Man's Land", tier = 3, expedition = "none", special_condition = "barren", special_condition_display = "Ransacked Routes", requires = { "excise_vault" } },
	{ id = "mercantile", mission = "fm_armoury", label = "Mercantile HL-70-04", tier = 3, expedition = "none", special_condition = "mutator_stimmed_minions", special_condition_display = "Contaminated Stimms", requires = { "orthus_offensive", "no_mans_land" } },
	{ id = "warren", mission = "cm_raid", label = "Warren 6-19", tier = 3, expedition = "none", special_condition = "mutator_stimmed_minions", special_condition_display = "Contaminated Stimms", requires = { "mercantile" } },
 { id = "dark_communion", mission = "km_heresy", label = "Dark Communion", tier = 3, expedition = "none", special_condition_label = "Heinous Rituals", special_condition_display = "Heinous Rituals", requires = { "warren" } },
	{ id = "spillway", mission = "spillway", label = "Spillway", tier = 3, expedition = "nurgle_flies", special_condition = "flash_mission_01", special_condition_display = "Maelstrom II (Monstrous Specialists) + The Encroaching Garden", requires = { "dark_communion" } },
}

local by_id = {}
for _, node in ipairs(nodes) do by_id[node.id] = node end

local function append_extension_nodes(extension)
	local added = 0
	for _, node in ipairs(extension.nodes or {}) do
		if type(node) == "table" and type(node.id) == "string" and not by_id[node.id] then
			nodes[#nodes + 1] = node
			by_id[node.id] = node
			added = added + 1
		end
	end
	return added
end

-- Optional add-ons append nodes without owning or replacing this graph.
local extension_ids = {}
for id in pairs(mod._campaign_extensions or {}) do extension_ids[#extension_ids + 1] = id end
table.sort(extension_ids)
for _, extension_id in ipairs(extension_ids) do
	local extension = mod._campaign_extensions[extension_id]
	append_extension_nodes(extension)
end

local function normalized(value)
	return string.lower(tostring(value or "")):gsub("[^%w]", "")
end

local function resolve_mission(node)
	if node.resolved_mission ~= nil then return node.resolved_mission or nil end
	local candidates = node.mission_candidates or { node.mission }
	for _, id in ipairs(candidates) do
		if id and MissionTemplates[id] then node.resolved_mission = id; return id end
	end
	local wanted = normalized(node.label)
	for id, mission in pairs(MissionTemplates) do
		local localized = mission.mission_name and Localize(mission.mission_name)
		if normalized(localized) == wanted then node.resolved_mission = id; return id end
		if node.id == "clandestium" then
			local name_key = normalized(mission.mission_name)
			if string.find(name_key, "clandestium", 1, true) or string.find(name_key, "foundryplex", 1, true) then
				node.resolved_mission = id
				return id
			end
		end
	end
	node.resolved_mission = false
	return nil
end

for _, node in ipairs(nodes) do by_id[node.id] = node end

function Campaign.nodes()
	return nodes
end
mod._campaign_api = Campaign

function Campaign.node(id)
	return by_id[id]
end

function Campaign.register_extension(id, extension)
	if type(id) ~= "string" or type(extension) ~= "table" then return false end
	mod._campaign_extensions = mod._campaign_extensions or {}
	mod._campaign_extensions[id] = extension
	append_extension_nodes(extension)
	return true
end

function Campaign.mission_id(id)
	local node = by_id[id]
	return node and resolve_mission(node)
end

function Campaign.mission_label(id)
	local node = by_id[id]
	local mission = node and MissionTemplates[resolve_mission(node)]
	local label = mission and mission.mission_name and Localize(mission.mission_name)
	return label and label ~= "" and not string.starts_with(label, "<") and label or node and node.label or id
end

function Campaign.node_for_mission(mission_id)
	for _, node in ipairs(nodes) do
		if resolve_mission(node) == mission_id then return node end
	end
	return nil
end

function Campaign.progress()
	local saved = mod:get("campaign_progress")
	return type(saved) == "table" and saved or {}
end

function Campaign.completed_count(progress)
	progress = progress or Campaign.progress()
	local count = 0
	for _, node in ipairs(nodes) do
		if progress[node.id] == true then count = count + 1 end
	end
	return count
end

function Campaign.is_unlocked(id, progress)
	local node = by_id[id]
	if not node then return false end
	progress = progress or Campaign.progress()
	if progress[id] == true then return true end
	for _, prerequisite in ipairs(node.requires) do
		if progress[prerequisite] ~= true then return false end
	end
	return true
end

function Campaign.available_nodes(debug_mode, progress)
	progress = progress or Campaign.progress()
	local available = {}
	for _, node in ipairs(nodes) do
		local launcher = node.launch_handler and mod._campaign_launch_handlers and mod._campaign_launch_handlers[node.launch_handler]
		if (resolve_mission(node) or type(launcher) == "function") and (debug_mode or Campaign.is_unlocked(node.id, progress)) then
			available[#available + 1] = node
		end
	end
	return available
end

function Campaign.record_completion(id)
	if not by_id[id] then return false end
	local progress = Campaign.progress()
	if progress[id] == true then return false end
	progress[id] = true
	mod:set("campaign_progress", progress)
	mod:info("Campaign progress saved: " .. id .. " (" .. tostring(Campaign.completed_count(progress)) .. "/" .. tostring(#nodes) .. ")")
	return true
end

function Campaign.reset()
	mod:set("campaign_progress", {})
end

return Campaign
