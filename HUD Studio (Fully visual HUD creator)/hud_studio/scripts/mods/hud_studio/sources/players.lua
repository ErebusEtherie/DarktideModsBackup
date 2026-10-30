---@class mod : DL_Mod
local mod = get_mod("hud_studio")

local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")

local PLAYER_COUNT = 4

local Player = mod.dl.player
local Party = mod:core(mod.hud_studio_player_party, "sources/player/party")

local now = mod.dl.time.now
local _time_now = now()

---@class PlayerField
---@field fields table<string, FieldShape|table<string, FieldShape>>   this provider's slice of the player leaf shape; a DataTypes.field(...) leaf is scalar, a nested table is a grouped field (e.g. ability -> {name, cooldown_progress, ...})
---@field sections { id: string, label: string }[]?   optional Field-dropdown headings for this provider's own leaves; pooled across providers by players.lua and handed to the source (see Source.sections)
---@field field_meta table<string, {label: string?, section: string?}>?   optional per-leaf dropdown overrides, keyed by the full "group.leaf" path (e.g. "equipment.ammo_mag_max"); pooled the same way
---@field write fun(values: table, player: DL_PlayerObject?, unit: Unit?, time_now: number)  populate its leaves in place

---@type PlayerField[]
local providers = {}

---@type table<PlayerField, string>
local provider_name = {}
for _, path in ipairs({
	"sources/player/profile",
	"sources/player/appearance",
	"sources/player/archetype",
	"sources/player/state",
	"sources/player/state_movement",
	"sources/player/state_combat",
	"sources/player/state_team",
	"sources/player/toughness",
	"sources/player/health",
	"sources/player/corruption",
	"sources/player/wounds",
	"sources/player/dodges",
	"sources/player/stamina",
	"sources/player/peril",
	"sources/player/crit",
	"sources/player/ability",
	"sources/player/blitz",
	"sources/player/blitz_wielded",
	"sources/player/blitz_charges",
	"sources/player/equipment",
	"sources/player/equipment_wielded",
	"sources/player/equipment_ammo",
	"sources/player/equipment_melee_overheat",
	"sources/player/equipment_ranged_overheat",
	"sources/player/equipment_melee_special",
	"sources/player/equipment_ranged_special",
	"sources/player/equipment_charge",
	"sources/player/equipment_reload",
	"sources/player/combo",
	"sources/player/stimms",
	"sources/player/stimms_wielded",
	"sources/player/stimms_active",
	"sources/player/stimms_hive_scum",
	"sources/player/device",
	"sources/player/pocketables",

}) do
	local key = "hud_studio_player_" .. path:match("[^/]+$")
	local provider = mod:core(mod[key], path)
	providers[#providers + 1] = provider
	provider_name[provider] = path:match("[^/]+$")
end

local FIELDS = {}
for i = 1, #providers do
	for field, shape in pairs(providers[i].fields) do
		if DataTypes.is_leaf(shape) then
			FIELDS[field] = shape
		else
			local group = FIELDS[field]
			if not group or DataTypes.is_leaf(group) then
				group = {}
				FIELDS[field] = group
			end
			for leaf, leaf_shape in pairs(shape) do
				group[leaf] = leaf_shape
			end
		end
	end
end

local SECTIONS = {}
local FIELD_META = {}
local seen_section = {}
for i = 1, #providers do
	local sections = providers[i].sections
	for s = 1, (sections and #sections or 0) do
		local section = sections[s]
		if not seen_section[section.id] then
			seen_section[section.id] = true
			SECTIONS[#SECTIONS + 1] = section
		end
	end
	for path, meta in pairs(providers[i].field_meta or {}) do
		FIELD_META[path] = meta
	end
end

local REMOTE_FIELDS = {}
local REMOTE_FIELD_META = {}
for path, meta in pairs(FIELD_META) do
	REMOTE_FIELD_META[path] = meta
end
for field, shape in pairs(FIELDS) do
	if DataTypes.is_leaf(shape) then
		if not shape.local_only then
			REMOTE_FIELDS[field] = shape
		else
			REMOTE_FIELD_META[field] = nil
		end
	else
		local group = {}
		for leaf, leaf_shape in pairs(shape) do
			if not leaf_shape.local_only then
				group[leaf] = leaf_shape
			else
				REMOTE_FIELD_META[field .. "." .. leaf] = nil
			end
		end
		REMOTE_FIELDS[field] = group
	end
end

---@param a table
---@param b table
---@return boolean
local function by_party_then_slot(a, b)
	if a.in_party ~= b.in_party then
		return a.in_party
	end
	return a.slot < b.slot
end

local ordering_scratch = {}
local others_scratch = {}
local others_frame = nil

---@param frame_id number|nil  the frame this ordering is for; nil (no frame stamped on the

---@return DL_PlayerObject[]   - others, ordered by game slot
local function others_by_slot(frame_id)
	if frame_id ~= nil and frame_id == others_frame then
		return others_scratch
	end
	others_frame = frame_id

	local party_occupants = Party.other_occupants(frame_id)
	if party_occupants then
		local occupant_count = #party_occupants
		for i = 1, occupant_count do
			others_scratch[i] = party_occupants[i].occupant
		end
		for i = #others_scratch, occupant_count + 1, -1 do
			others_scratch[i] = nil
		end
		return others_scratch
	end

	local local_player = Player.local_player()
	local count = 0

	local exclude_strangers = Party.excludes_strangers()

	for _, player in pairs(Player.players()) do
		if player ~= local_player and (not exclude_strangers or Party.is_in_party(player)) then

			local ok, player_slot = pcall(player.slot, player)
			local slot_index = ok and player_slot or math.huge
			local in_party = Party.is_in_party(player)
			count = count + 1
			local entry = ordering_scratch[count]
			if entry then
				entry.player, entry.slot, entry.in_party = player, slot_index, in_party
			else
				ordering_scratch[count] = { player = player, slot = slot_index, in_party = in_party }
			end
		end
	end

	for i = #ordering_scratch, count + 1, -1 do
		ordering_scratch[i] = nil
	end

	table.sort(ordering_scratch, by_party_then_slot)

	for i = 1, count do
		others_scratch[i] = ordering_scratch[i].player
	end
	for i = #others_scratch, count + 1, -1 do
		others_scratch[i] = nil
	end
	return others_scratch
end

---@param slot integer
---@param frame_id number|nil
---@return DL_PlayerObject | nil
local function player_in_slot(slot, frame_id)
	if slot == 1 then
		return Player.local_player()
	end
	return others_by_slot(frame_id)[slot - 1]
end

local stats = mod.hud_studio_source_stats or { provider_runs = 0, timing = false, ms = {} }
stats.ms = stats.ms or {}
mod.hud_studio_source_stats = stats

---@type table<string, table<string, PlayerField[]>>
local leaf_providers = {}
for i = 1, #providers do
	for group, shape in pairs(providers[i].fields) do
		if not DataTypes.is_leaf(shape) then
			local leaves = leaf_providers[group]
			if not leaves then
				leaves = {}
				leaf_providers[group] = leaves
			end
			for leaf in pairs(shape) do
				local list = leaves[leaf]
				if not list then
					list = {}
					leaves[leaf] = list
				end
				list[#list + 1] = providers[i]
			end
		end
	end
end

---@type table<string, Unit|nil>
local units_by_source = {}
mod.hud_studio_player_units = units_by_source

local function register_player_source(id, label, resolve_player, always_remote, order)

	local store = {}

	local ran = {}
	local current_player, current_unit = nil, nil
	local current_frame = -1

	---@param provs PlayerField[]
	local function run(provs)
		_time_now = now()
		for i = 1, #provs do
			local provider = provs[i]
			if ran[provider] ~= current_frame then
				ran[provider] = current_frame
				stats.provider_runs = stats.provider_runs + 1
				if stats.timing then
					local started = os.clock()
					provider.write(store, current_player, current_unit, _time_now)
					local name = provider_name[provider]
					stats.ms[name] = (stats.ms[name] or 0) + (os.clock() - started)
				else
					provider.write(store, current_player, current_unit, _time_now)
				end
			end
		end
	end

	local group_proxies = {}
	for group, leaves in pairs(leaf_providers) do

		local filled_leaf = {}
		group_proxies[group] = setmetatable({}, {
			__index = function(_, leaf)
				if filled_leaf[leaf] ~= current_frame then
					local provs = leaves[leaf]
					if not provs then
						return nil
					end
					filled_leaf[leaf] = current_frame
					run(provs)
				end
				local group_store = store[group]
				return group_store and group_store[leaf]
			end,
		})
	end

	local values = setmetatable({}, {
		__index = function(_, key)
			return group_proxies[key]
		end,
	})

	Registry.register({
		id = id,
		kind = "pull",
		category = "player",
		label = label,
		order = order,
		fields = always_remote and REMOTE_FIELDS or FIELDS,
		sections = SECTIONS,
		field_meta = always_remote and REMOTE_FIELD_META or FIELD_META,
		example = "return " .. id .. ".status.health",
		---@param ctx Context
		resolve = function(ctx)

			current_player = resolve_player(ctx and ctx.frame_id)
			current_unit = current_player and Player.unit(current_player) or nil
			units_by_source[id] = current_unit

			if ctx and ctx.frame_id then
				current_frame = ctx.frame_id
			else
				current_frame = current_frame + 1
			end
			return values
		end,
	})
end

for slot = 1, PLAYER_COUNT do
	register_player_source("player_" .. slot, mod:localize("data_source_player_" .. slot), function(frame_id)
		return player_in_slot(slot, frame_id)
	end, slot > 1, slot)
end

register_player_source("player_spectated", mod:localize("data_source_player_spectated"), Player.spectated_player)
