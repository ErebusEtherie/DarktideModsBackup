---@class mod : DL_Mod
local mod = get_mod("hud_studio")

local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local LegacyLeaves = mod:core(mod.hud_studio_legacy_leaves, "sources/legacy_leaves")

local PLAYER_COUNT = 4

local Player = mod.dl.player
local Party = mod:core(mod.hud_studio_player_party, "sources/player/party")

local now = mod.dl.time.now
local _time_now = now()

---@class PlayerField
---@field fields FieldGroup                    its groups (several providers may share one)
---@field sections FieldSection[]?
---@field field_meta table<string, FieldMeta>?  keyed by full field path
---@field write fun(values: table, player: DL_PlayerObject?, unit: Unit?, time_now: number, frame: number)  fills its leaves in place; `frame` changes every resolution frame
---@field ingredients table<string, string[]>?  group -> undeclared keys it also writes, read through the group proxy (gated like a leaf) but never advertised: what a leaf with options resolves from (`_icon_small`)

---@type PlayerField[]
local providers = {}

---@type table<PlayerField, string>
local provider_name = {}
for _, path in ipairs({
	"sources/player/profile",
	"sources/player/profile_mod_names",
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
	"sources/player/materials",
	"sources/player/effects",
	"sources/player/talents",
	"sources/player/buffs",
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
local FOLDED_SECTIONS = {}
local FIELD_META = {}
local seen_section = {}
for i = 1, #providers do
	local sections = providers[i].sections
	for s = 1, (sections and #sections or 0) do
		local section = sections[s]
		if section.group then
			for group_name in pairs(providers[i].fields) do
				FOLDED_SECTIONS[group_name .. "#" .. section.id] = true
			end
		end
		if not seen_section[section.id] then
			seen_section[section.id] = true
			SECTIONS[#SECTIONS + 1] = section
		end
	end
	for path, meta in pairs(providers[i].field_meta or {}) do
		FIELD_META[path] = meta
	end
end

local REMOTE_FIELD_META = {}
for path, meta in pairs(FIELD_META) do
	REMOTE_FIELD_META[path] = meta
end

---@param shape FieldShape
---@return FieldShape
local function remote_leaf(shape)
	if not shape.remote_options then
		return shape
	end
	local copy = {}
	for key, value in pairs(shape) do
		copy[key] = value
	end
	copy.options = shape.remote_options
	return copy
end

---@param group FieldGroup
---@param prefix string  the group's path and a dot ("" at the top)
---@param remote_of table<FieldShape, FieldShape>
---@return FieldGroup|nil
local function remote_group(group, prefix, remote_of)
	local copy = nil
	for name, shape in pairs(group) do
		local kept = nil
		if DataTypes.is_leaf(shape) then
			if not shape.local_only then
				kept = remote_of[shape] or remote_leaf(shape)
				remote_of[shape] = kept
			end
		else
			kept = remote_group(shape, prefix .. name .. ".", remote_of)
		end
		if kept then
			copy = copy or {}
			copy[name] = kept
		else
			REMOTE_FIELD_META[prefix .. name] = nil
		end
	end
	return copy
end
local REMOTE_FIELDS = remote_group(FIELDS, "", {}) or {}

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
stats.clock = stats.clock or os.clock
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
	for group, keys in pairs(providers[i].ingredients or {}) do
		local leaves = leaf_providers[group]
		if not leaves then
			leaves = {}
			leaf_providers[group] = leaves
		end
		for k = 1, #keys do
			local list = leaves[keys[k]] or {}
			leaves[keys[k]] = list
			list[#list + 1] = providers[i]
		end
	end
end

---@type table<string, Unit|nil>
local units_by_source = {}
mod.hud_studio_player_units = units_by_source

---@type table<string, DL_PlayerObject|nil>
local players_by_source = {}
mod.hud_studio_players = players_by_source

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
					local clock = stats.clock
					local started = clock()
					provider.write(store, current_player, current_unit, _time_now, current_frame)
					local name = provider_name[provider]
					stats.ms[name] = (stats.ms[name] or 0) + (clock() - started)
				else
					provider.write(store, current_player, current_unit, _time_now, current_frame)
				end
			end
		end
	end

	local group_proxies = {}

	local advertised = always_remote and REMOTE_FIELDS or FIELDS
	local fallbacks = LegacyLeaves.group_fallbacks(advertised)
	for group, leaves in pairs(leaf_providers) do
		local legacy = fallbacks[group]

		local filled_leaf = {}
		group_proxies[group] = setmetatable({}, {
			__index = function(proxy, leaf)
				if filled_leaf[leaf] ~= current_frame then
					local provs = leaves[leaf]
					if not provs then
						local fallback = legacy and legacy[leaf]
						return fallback and fallback.resolve(proxy, fallback.options)
					end
					filled_leaf[leaf] = current_frame
					run(provs)
				end
				local group_store = store[group]
				return group_store and group_store[leaf]
			end,
		})

		Registry.describe_group(group_proxies[group], advertised[group])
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
		folded_sections = FOLDED_SECTIONS,
		field_meta = always_remote and REMOTE_FIELD_META or FIELD_META,
		example = "return " .. id .. ".status.health",
		---@param ctx Context
		resolve = function(ctx)

			current_player = resolve_player(ctx and ctx.frame_id)
			current_unit = current_player and Player.unit(current_player) or nil
			units_by_source[id] = current_unit
			players_by_source[id] = current_player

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

Registry.alias("effects", "player_1", "effects")
Registry.alias("talents", "player_1", "talents")

register_player_source("player_spectated", mod:localize("data_source_player_spectated"), Player.spectated_player)
