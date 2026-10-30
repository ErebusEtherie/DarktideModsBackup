local mod = get_mod("Replays")

local C = mod.rec.const

local ETYPE = C.ETYPE

local Unit_alive = Unit.alive
local Unit_set_local_position = Unit.set_local_position
local Unit_set_local_rotation = Unit.set_local_rotation
local Unit_animation_event_by_index = Unit.animation_event_by_index
local Unit_animation_set_variable = Unit.animation_set_variable
local Unit_set_unit_visibility = Unit.set_unit_visibility
local Unit_has_animation_state_machine = Unit.has_animation_state_machine

local math_pi = math.pi
local TWO_PI = math_pi * 2

local P = {}

P.puppets = {}
P.world = nil
P.unit_spawner = nil
P.profile_spawners = {}
P.retired = {}
P.corpses = {}
P.failed_breeds = {}
P.stats = { minions = 0, players = 0, failed = 0, props = 0, props_alive = 0 }
P.tick = 0
P.corpse_unit_by_eid = {}
P.companions_unbound = {}
P.outline_enabled = false

local failed_gib_units = {}

local CORPSE_LIFETIME = 60
local CORPSE_FALLBACK_CAP = 40

local function trace(msg)
	mod:info("[puppets] " .. msg)
end

local function resource_available(kind, name)
	return Application.can_get_resource(kind, name) ~= false
end

P.resource_available = resource_available

local Breeds, MinionVisualLoadout, MasterItems, VisualLoadoutLodGroup, UIProfileSpawner, UIUnitSpawner
local VisualLoadoutCustomization, PlayerHeight, AttackSelection, AttackSelectionTemplates

local function lazy_require()
	if Breeds then
		return
	end

	Breeds = require("scripts/settings/breed/breeds")
	MinionVisualLoadout = require("scripts/utilities/minion_visual_loadout")
	MasterItems = require("scripts/backend/master_items")
	VisualLoadoutLodGroup = require("scripts/extension_systems/visual_loadout/utilities/visual_loadout_lod_group")
	VisualLoadoutCustomization = require("scripts/extension_systems/visual_loadout/utilities/visual_loadout_customization")
	UIProfileSpawner = require("scripts/managers/ui/ui_profile_spawner")
	UIUnitSpawner = require("scripts/managers/ui/ui_unit_spawner")
	PlayerHeight = require("scripts/utilities/player_height")
	AttackSelection = require("scripts/utilities/minion_attack_selection/minion_attack_selection")
	AttackSelectionTemplates = require("scripts/settings/minion_attack_selection/minion_attack_selection_templates")
end

local function shortest_angle(from, to)
	local d = to - from

	while d > math_pi do
		d = d - TWO_PI
	end

	while d < -math_pi do
		d = d + TWO_PI
	end

	return d
end

function P.init(world)
	lazy_require()
	P.watch_companion_spawns()

	P.world = world
	P.puppets = {}
	P.profile_spawners = {}
	P.kennels = {}

	for eid in pairs(P.companions_unbound) do
		P.companions_unbound[eid] = nil
	end

	P.drain_retired()
	P.clear_corpses()
	P.corpse_event_logged = nil
	P.corpse_unit_by_eid = {}
	P.failed_breeds = {}
	P.always_hidden_units = nil
	P.state_machine_warned = nil
	failed_gib_units = {}
	P.stats.minions = 0
	P.stats.players = 0
	P.stats.failed = 0
	P.stats.props = 0
	P.stats.props_alive = 0

	if UIUnitSpawner and world then
		P.unit_spawner = UIUnitSpawner:new(world)
	end
end

local function material_override_slot(unit, slot_data, seed, item_definitions)
	local items = slot_data.items
	local count = items and #items or 0

	if count == 0 or not VisualLoadoutCustomization then
		return seed
	end

	local next_seed, index = math.next_random(seed, 1, count)
	local item_data = item_definitions[items[index]]
	local overrides = item_data and item_data.material_override_items

	if not overrides then
		return next_seed, item_data
	end

	for _, entry in pairs(overrides) do
		VisualLoadoutCustomization.apply_material_override_item(unit, unit, false, entry, false, item_definitions)
	end

	return next_seed, item_data
end

function P.minion_inventory_inputs(breed, seed, recorded, zone_id)
	if type(recorded) ~= "table" or type(recorded.seed) ~= "number" then
		return seed, zone_id, nil
	end

	local next_seed, inventory_seed, attack_seed, _

	next_seed, _ = math.random_seed(recorded.seed)
	next_seed, inventory_seed = math.random_seed(next_seed)
	next_seed, _ = math.random_seed(next_seed)
	next_seed, attack_seed = math.random_seed(next_seed)

	local used_weapons = nil

	if type(recorded.template) == "string" and AttackSelectionTemplates[recorded.template] then
		local _, weapon_slot_names = AttackSelection.generate(recorded.template, attack_seed)

		used_weapons = weapon_slot_names
	end

	return inventory_seed, recorded.zone or zone_id, used_weapons
end

local function attach_minion_loadout(unit, breed, seed, recorded)
	if not breed.inventory or not MinionVisualLoadout then
		return nil
	end

	local slots = {}
	local override_items = {}
	local item_definitions = MasterItems.get_cached()

	if not item_definitions then
		return slots, nil, override_items
	end

	local resolve_seed, resolve_zone, used_weapons = P.minion_inventory_inputs(breed, seed, recorded,
		Managers.state.mission:mission().zone_id)

	local inventory, next_seed = MinionVisualLoadout.resolve(breed.inventory, resolve_zone, used_weapons, breed.name, resolve_seed)

	if not inventory or not inventory.slots then
		return slots, nil, override_items
	end

	local lod_group = VisualLoadoutLodGroup and VisualLoadoutLodGroup.try_init_and_fetch_lod_group(unit, "lod") or nil
	local lod_shadow = VisualLoadoutLodGroup and VisualLoadoutLodGroup.try_init_and_fetch_lod_group(unit, "lod_shadow") or nil
	local overrides = nil

	for slot_name, slot_data in pairs(inventory.slots) do
		if slot_data.is_material_override_slot then
			overrides = overrides or {}
			overrides[slot_name] = slot_data
		else
			local group, shadow = lod_group, lod_shadow

			if slot_data.is_weapon then
				group, shadow = nil, nil
			end

			local entry, advanced = MinionVisualLoadout.create_visual_loadout_slot_entry(unit, group, shadow, P.world, slot_data,
				next_seed, item_definitions)

			next_seed = advanced or next_seed
			slots[slot_name] = entry

			if slot_data.starts_invisible and entry.unit and Unit_alive(entry.unit) then
				entry.visible = false

				Unit_set_unit_visibility(entry.unit, false, true)
			end
		end
	end

	if overrides then
		for slot_name, slot_data in pairs(overrides) do
			local item_data = nil

			next_seed, item_data = material_override_slot(unit, slot_data, next_seed, item_definitions)
			override_items[slot_name] = item_data
		end
	end

	return slots, inventory.gib_variations, override_items
end

P.breed_looks = {}
P.look_packages_cache = {}

function P.look_settings()
	if not P.look_settings_cache then
		P.look_settings_cache = require("scripts/settings/mutator/mutator_minion_visual_overrides_settings")
	end

	return P.look_settings_cache
end

function P.look_template(look_name, breed)
	local settings = P.look_settings()
	local by_breed = settings and type(look_name) == "string" and rawget(settings, look_name) or nil

	if type(by_breed) ~= "table" or type(breed) ~= "table" then
		return nil
	end

	local template = rawget(by_breed, breed.name)

	if template == nil and type(breed.tags) == "table" then
		for tag in pairs(breed.tags) do
			if rawget(by_breed, tag) ~= nil then
				template = rawget(by_breed, tag)

				break
			end
		end
	end

	if template == nil then
		template = rawget(by_breed, "default")
	end

	return type(template) == "table" and type(template.item_slot_data) == "table" and template or nil
end

function P.look_packages(look_name)
	local cached = P.look_packages_cache[look_name]

	if cached ~= nil then
		return cached or nil
	end

	local names = false
	local settings = P.look_settings()
	local by_breed = settings and type(look_name) == "string" and rawget(settings, look_name) or nil

	if type(by_breed) == "table" then
		local found = {}

		require(C.LOOK_MUTATOR_CLASS)._load_subnode_packages({ _override_template = by_breed }, {
			add_package = function(_, name)
				found[#found + 1] = name
			end,
		})

		names = found
	end

	P.look_packages_cache[look_name] = names

	return names or nil
end

function P.look_ready(look_name)
	local names = P.look_packages(look_name)
	local world = mod.rec.world

	if not names or not world or not world.packages_ready then
		return false
	end

	local ready, unknown = world.packages_ready(names, P.apply_waiting_looks)

	if unknown > 0 then
		P.look_packages_cache[look_name] = false

		return false
	end

	return ready
end

function P.prepare_looks()
	local asked = {}

	for _, look_name in pairs(P.breed_looks) do
		if not asked[look_name] then
			asked[look_name] = true

			P.look_ready(look_name)
		end
	end
end

function P.destroy_slot_entry(entry)
	if type(entry) ~= "table" then
		return
	end

	local attachments = rawget(entry, "attachments")

	if type(attachments) == "table" then
		for i = #attachments, 1, -1 do
			local unit = attachments[i]

			if unit and Unit_alive(unit) then
				P.unregister_if_registered(unit)
				World.destroy_unit(P.world, unit)
			end
		end
	end

	local unit = rawget(entry, "unit")

	if unit and Unit_alive(unit) then
		P.unregister_if_registered(unit)
		World.destroy_unit(P.world, unit)
	end
end

function P.apply_minion_look(puppet, template)
	local unit = puppet.unit
	local slots = puppet.slots

	if not unit or not Unit_alive(unit) or type(slots) ~= "table" or not MinionVisualLoadout or not MasterItems then
		return false
	end

	local item_definitions = MasterItems.get_cached()

	if not item_definitions then
		return false
	end

	local lod_group = VisualLoadoutLodGroup and VisualLoadoutLodGroup.try_init_and_fetch_lod_group(unit, "lod") or nil
	local lod_shadow = VisualLoadoutLodGroup and VisualLoadoutLodGroup.try_init_and_fetch_lod_group(unit, "lod_shadow") or nil
	local seed = puppet.eid * 7919 + 17
	local changed = 0

	for slot_name, slot_data in pairs(template.item_slot_data) do
		if slots[slot_name] then
			local entry, advanced = MinionVisualLoadout.create_visual_loadout_slot_entry(unit, lod_group, lod_shadow, P.world,
				slot_data, seed, item_definitions)

			seed = advanced or seed

			P.destroy_slot_entry(slots[slot_name])

			slots[slot_name] = entry
			changed = changed + 1

			if puppet.visible == false and entry.unit and Unit_alive(entry.unit) then
				Unit_set_unit_visibility(entry.unit, false, true)
			end
		end
	end

	puppet.look_pending = nil

	if template.has_gib_override then
		puppet.gib_template = template.has_gib_override
	end

	return changed > 0
end

function P.set_minion_look(eid, look_name)
	local puppet = P.puppets[eid]

	if not puppet or puppet.etype ~= ETYPE.MINION or puppet.look == look_name then
		return false
	end

	local template = P.look_template(look_name, puppet.breed)

	if not template then
		return false
	end

	puppet.look = look_name
	puppet.look_pending = true

	if P.look_ready(look_name) then
		P.apply_minion_look(puppet, template)
	end

	return true
end

function P.apply_waiting_looks()
	local ready = {}

	for eid, puppet in pairs(P.puppets) do
		local look_name = puppet.look_pending and puppet.look

		if look_name then
			if ready[look_name] == nil then
				ready[look_name] = P.look_ready(look_name)
			end

			local template = ready[look_name] and P.look_template(look_name, puppet.breed)

			if template and P.apply_minion_look(puppet, template) and P.look_applied_fn then
				P.look_applied_fn(eid)
			end
		end
	end
end

function P.spawn_companion(eid, breed_name, x, y, z, yaw)
	if P.puppets[eid] or not P.world then
		return nil
	end

	local puppet = {
		eid = eid,
		unit = nil,
		etype = ETYPE.COMPANION,
		breed_name = breed_name,
		borrowed_unit = true,
		px = x, py = y, pz = z, pyaw = yaw,
		tx = x, ty = y, tz = z, tyaw = yaw,
		visible = true,
	}

	P.puppets[eid] = puppet
	P.companions_unbound[eid] = true

	return puppet
end

P.kennels = {}

function P.keeps_companion(owner, breed_name)
	if owner.etype ~= ETYPE.PLAYER then
		return false
	end

	if owner.track_only then
		return P.profile_companion_breed(owner.profile) == breed_name
	end

	if owner.companion_unit == nil and not owner.wants_companion then
		return false
	end

	return owner.companion_breed == nil or owner.companion_breed == breed_name
end

function P.slot_of(owner)
	local resolver = P.slot_resolver

	return resolver and resolver(owner.eid) or nil
end

function P.set_companion_owner_slot(eid, slot)
	local puppet = P.puppets[eid]

	if not puppet or puppet.etype ~= ETYPE.COMPANION or puppet.owner_slot == slot then
		return false
	end

	puppet.owner_slot = slot

	local owner = puppet.owner_eid and P.puppets[puppet.owner_eid]

	if owner and P.slot_of(owner) ~= slot then
		P.release_companion(puppet)
	end

	return true
end

function P.companion_keeper(puppet)
	local best, best_d2 = nil, nil
	local slot = puppet.owner_slot

	for _, owner in pairs(P.puppets) do
		if not owner.companion_claimed and not owner.kennel_claimed and P.keeps_companion(owner, puppet.breed_name)
			and (slot == nil or P.slot_of(owner) == slot) then
			local dx = (owner.tx or 0) - (puppet.tx or 0)
			local dy = (owner.ty or 0) - (puppet.ty or 0)
			local dz = (owner.tz or 0) - (puppet.tz or 0)
			local d2 = dx * dx + dy * dy + dz * dz

			if not best_d2 or d2 < best_d2 then
				best, best_d2 = owner, d2
			end
		end
	end

	return best
end

function P.build_kennel(puppet, keeper)
	local eid = puppet.eid

	if P.kennels[eid] ~= nil or not UIProfileSpawner or not P.unit_spawner or not P.world then
		return false
	end

	local spawner = UIProfileSpawner:new("replays_companion_" .. tostring(eid), P.world, nil, P.unit_spawner, false)

	spawner:spawn_profile(keeper.profile, Vector3(puppet.tx or 0, puppet.ty or 0, puppet.tz or 0),
		Quaternion.axis_angle(Vector3.up(), puppet.tyaw or 0), nil, nil, nil, nil, nil, false, false, nil, true,
		{ attach_to_character = false })
	spawner:toggle_character(false)

	P.kennels[eid] = spawner
	keeper.kennel_claimed = eid
	puppet.owner_eid = keeper.eid
	puppet.kennel_keeper = keeper.eid

	return true
end

function P.close_kennel(puppet)
	local spawner = P.kennels[puppet.eid]

	P.kennels[puppet.eid] = nil

	local keeper = puppet.kennel_keeper and P.puppets[puppet.kennel_keeper]

	puppet.kennel_keeper = nil

	if keeper and keeper.kennel_claimed == puppet.eid then
		keeper.kennel_claimed = nil
	end

	if not spawner then
		return false
	end

	P.retired[#P.retired + 1] = { spawner = spawner, at = P.now or 0 }

	return true
end

function P.update_kennels(dt, t)
	for eid, spawner in pairs(P.kennels) do
		local puppet = P.puppets[eid]

		if not puppet then
			P.kennels[eid] = nil

			if spawner then
				P.retired[#P.retired + 1] = { spawner = spawner, at = P.now or 0 }
			end
		elseif spawner then
			spawner:update(dt, t, nil)

			if not puppet.unit then
				local data = spawner._character_spawn_data
				local companion = data and data.companion_unit_3p

				if not companion or not Unit_alive(companion) then
					companion = P.companion_by_spawner[spawner]
				end

				if data and companion and Unit_alive(companion) then
					local body = data.unit_3p

					if body and Unit_alive(body) then
						Unit_set_unit_visibility(body, false, true)
						P.hide_from_queries(body)
					end

					puppet.unit = companion
					puppet.event_limit = nil
					puppet.body_events = nil
					P.companions_unbound[eid] = nil
					spawner._visible = puppet.visible ~= false

					P.hide_from_queries(companion)
					Unit_set_unit_visibility(companion, puppet.visible ~= false, true)

					if puppet.pending_machine then
						P.set_recorded_machine(eid, puppet.pending_machine)
					end

					P.register_bone_lod(puppet)
				end
			end
		end
	end
end

function P.bind_companions()
	for eid in pairs(P.companions_unbound) do
		local puppet = P.puppets[eid]

		if not puppet or puppet.unit then
			P.companions_unbound[eid] = nil
		elseif P.kennels[eid] == nil then
			local best, best_owner = nil, nil
			local keeper = P.companion_keeper(puppet)

			if keeper and keeper.track_only then
				P.build_kennel(puppet, keeper)
			elseif keeper and not keeper.companion_claimed and keeper.companion_unit and Unit_alive(keeper.companion_unit) then
				best, best_owner = keeper.companion_unit, keeper
			end

			if best then
				best_owner.companion_claimed = eid
				puppet.unit = best

		P.hide_from_queries(best)
				puppet.owner_eid = best_owner.eid
				puppet.event_limit = nil
				puppet.body_events = nil
				P.companions_unbound[eid] = nil

				Unit_set_unit_visibility(best, puppet.visible ~= false, true)

				if puppet.pending_machine then
					P.set_recorded_machine(eid, puppet.pending_machine)
				end

				P.register_bone_lod(puppet)
			end
		end
	end
end

function P.release_companion(puppet)
	P.unregister_bone_lod(puppet)

	local owner_eid = puppet.owner_eid
	local owner = owner_eid and P.puppets[owner_eid]

	if owner and owner.companion_claimed == puppet.eid then
		owner.companion_claimed = nil
	end

	if puppet.unit and Unit_alive(puppet.unit) then
		Unit_set_unit_visibility(puppet.unit, false, true)
	end

	P.close_kennel(puppet)

	puppet.unit = nil
	puppet.owner_eid = nil

	if P.puppets[puppet.eid] then
		P.companions_unbound[puppet.eid] = true
	else
		P.companions_unbound[puppet.eid] = nil
	end
end

function P.spawn_minion(eid, breed_name, x, y, z, yaw)
	if P.puppets[eid] or not P.world then
		return nil
	end

	if P.failed_breeds[breed_name] then
		return nil
	end

	local breed = Breeds and Breeds[breed_name]

	if not breed or not breed.base_unit then
		P.failed_breeds[breed_name] = true
		P.stats.failed = P.stats.failed + 1

		trace("no breed or base_unit for " .. tostring(breed_name))

		return nil
	end

	local unit = World.spawn_unit_ex(P.world, breed.base_unit, nil, Vector3(x, y, z), Quaternion.axis_angle(Vector3.up(), yaw))

	P.hide_from_queries(unit)

	if breed.state_machine then
		Unit.set_animation_state_machine(unit, breed.state_machine)
	end

	local machine = P.breed_graph(breed)

	local world = mod.rec.world
	local recorded = world and world.seed_for and world.seed_for(eid) or nil
	local slots, gib_variations, override_items = attach_minion_loadout(unit, breed, eid * 7919 + 13, recorded)

	local puppet = {
		eid = eid,
		unit = unit,
		etype = ETYPE.MINION,
		breed = breed,
		machine = machine,
		slots = slots,
		gib_variations = gib_variations,
		override_items = override_items,
		px = x, py = y, pz = z, pyaw = yaw,
		tx = x, ty = y, tz = z, tyaw = yaw,
		visible = true,
	}

	P.puppets[eid] = puppet
	P.stats.minions = P.stats.minions + 1

	P.register_bone_lod(puppet)

	local look = P.breed_looks[breed_name]

	if look then
		P.set_minion_look(eid, look)
	end

	return puppet
end

P.prop_cap = 220
P.waiting_props = {}

function P.prop_ready(eid, unit_name, x, y, z, yaw)
	local ready, requested = mod.rec.world.unit_ready(unit_name, P.spawn_waiting_props)

	if ready then
		return true
	end

	if requested then
		P.waiting_props[eid] = { unit_name, x, y, z, yaw }
	else
		P.failed_breeds[unit_name] = true
	end

	return false
end

function P.spawn_waiting_props(unit_name)
	local due = {}

	for eid, entry in pairs(P.waiting_props) do
		if entry[1] == unit_name then
			due[#due + 1] = eid
		end
	end

	for i = 1, #due do
		local eid = due[i]
		local entry = P.waiting_props[eid]

		P.waiting_props[eid] = nil
		P.spawn_prop(eid, entry[1], entry[2], entry[3], entry[4], entry[5])
	end
end

function P.is_always_hidden_unit(unit_name)
	local hidden = P.always_hidden_units

	if not hidden then
		hidden = {}
		P.always_hidden_units = hidden

		local items = require("scripts/backend/master_items")
		local shown = {}

		for _, template in pairs(require("scripts/settings/projectile/projectile_templates")) do
			local name = rawget(template, "unit_name")
			local item_name = rawget(template, "item_name")

			if not name and item_name then
				local item = items.get_item(item_name)

				name = item and rawget(item, "base_unit") or nil
			end

			if name then
				if rawget(template, "always_hidden") then
					hidden[name] = true
				else
					shown[name] = true
				end
			end
		end

		for name in pairs(shown) do
			hidden[name] = nil
		end
	end

	return hidden[unit_name] == true
end

function P.spawn_prop(eid, unit_name, x, y, z, yaw)
	if P.puppets[eid] or not P.world or not unit_name then
		return nil
	end

	if P.failed_breeds[unit_name] then
		return nil
	end

	if P.stats.props_alive >= P.prop_cap then
		return nil
	end

	if not P.prop_ready(eid, unit_name, x, y, z, yaw) then
		return nil
	end

	local unit = World.spawn_unit_ex(P.world, unit_name, nil, Vector3(x, y, z), Quaternion.axis_angle(Vector3.up(), yaw))

	P.hide_from_queries(unit)
	P.make_kinematic(unit)

	local always_hidden = P.is_always_hidden_unit(unit_name)

	if always_hidden then
		Unit_set_unit_visibility(unit, false, true)
	end

	local puppet = {
		eid = eid,
		unit = unit,
		etype = ETYPE.PROP,
		breed_name = nil,
		px = x, py = y, pz = z, pyaw = yaw,
		tx = x, ty = y, tz = z, tyaw = yaw,
		visible = not always_hidden,
		always_hidden = always_hidden or nil,
		moved_at = P.tick,
	}

	P.puppets[eid] = puppet
	P.stats.props = P.stats.props + 1
	P.stats.props_alive = P.stats.props_alive + 1

	return puppet
end

function P.state_machine_breed(path)
	if type(path) ~= "string" then
		return nil
	end

	return string.match(path, "characters/player/([^/]+)/")
end

function P.rig_conflict(sm_breed, breed_name)
	if not sm_breed or not breed_name or sm_breed == breed_name then
		return false
	end

	return (sm_breed == "ogryn") ~= (breed_name == "ogryn")
end

function P.profile_companion_breed(profile)
	if type(profile) ~= "table" then
		return nil
	end

	local archetype = profile.archetype

	if type(archetype) ~= "table" or type(archetype.companion_breed) ~= "string" then
		return nil
	end

	if not Breeds or not Breeds[archetype.companion_breed] then
		return nil
	end

	return archetype.companion_breed
end

function P.breed_of_profile(profile)
	if type(profile) ~= "table" then
		return nil
	end

	local archetype = profile.archetype

	if type(archetype) ~= "table" or type(archetype.breed) ~= "string" then
		return nil
	end

	return archetype.breed
end

P.MIN_BODY_SCALE = 0.5
P.MAX_BODY_SCALE = 2

function P.character_size(profile, breed_name)
	lazy_require()

	local breed = Breeds and breed_name and Breeds[breed_name]
	local heights = breed and breed.heights

	if not heights or type(heights.default) ~= "number" then
		return nil, nil
	end

	local scale = 1

	if PlayerHeight and type(profile) == "table" then
		local value = PlayerHeight.player_character_third_person_scale(breed, profile, nil)

		if type(value) == "number" and value == value
			and value >= P.MIN_BODY_SCALE and value <= P.MAX_BODY_SCALE then
			scale = value
		end
	end

	return heights.default * scale, scale
end

function P.spawn_player(eid, profile, x, y, z, yaw, breed_name, track_only)
	if P.puppets[eid] or not P.world then
		return nil
	end

	local profile_breed = P.breed_of_profile(profile)

	local resolved_breed = profile_breed or breed_name or "human"
	local eye, body_scale = P.character_size(profile, resolved_breed)

	local puppet = {
		eid = eid,
		unit = nil,
		etype = ETYPE.PLAYER,
		profile = profile,
		breed_name = resolved_breed,
		eye_height = eye,
		body_scale = body_scale,
		px = x, py = y, pz = z, pyaw = yaw,
		tx = x, ty = y, tz = z, tyaw = yaw,
		visible = true,
		pending_profile = true,
	}

	P.puppets[eid] = puppet
	P.stats.players = P.stats.players + 1

	if track_only then
		puppet.pending_profile = false
		puppet.track_only = true

		return puppet
	end

	if not UIProfileSpawner or not P.unit_spawner or not profile then
		puppet.pending_profile = false

		trace(string.format("player puppet %d has no body (spawner=%s unit_spawner=%s profile=%s)",
			eid, tostring(UIProfileSpawner ~= nil), tostring(P.unit_spawner ~= nil), tostring(profile ~= nil)))

		return puppet
	end

	local spawner = UIProfileSpawner:new("replays_" .. tostring(eid), P.world, nil, P.unit_spawner, false)
	local companion_data = { ignore = true }

	if P.profile_companion_breed(profile) then
		companion_data = { attach_to_character = false }
		puppet.wants_companion = true
		puppet.companion_breed = P.profile_companion_breed(profile)
	end

	local scale = nil

	if body_scale and body_scale ~= 1 then
		scale = Vector3(body_scale, body_scale, body_scale)
	end

	spawner:spawn_profile(profile, Vector3(x, y, z), Quaternion.axis_angle(Vector3.up(), yaw), scale, nil, nil, nil, nil, false, false, nil, true,
		companion_data)

	puppet.spawner = spawner
	P.profile_spawners[eid] = spawner

	return puppet
end

P.companion_wait_limit = 30

P.companion_by_spawner = setmetatable({}, { __mode = "k" })

function P.watch_companion_spawns()
	if P.companion_hook_installed then
		return
	end

	P.companion_hook_installed = true

	mod:hook(CLASS.UIProfileSpawner, "_spawn_companion", function(func, self, ...)
		local unit = func(self, ...)

		if unit then
			P.companion_by_spawner[self] = unit
		end

		return unit
	end)
end

function P.claim_companion_body(puppet, data, spawner)
	if not puppet or puppet.companion_unit then
		return false
	end

	local companion = data and data.companion_unit_3p

	if (not companion or not Unit_alive(companion)) and spawner then
		companion = P.companion_by_spawner[spawner]
	end

	if not companion or not Unit_alive(companion) then
		return false
	end

	puppet.companion_unit = companion
	puppet.companion_claimed = nil

	Unit_set_unit_visibility(companion, false, true)
	P.hide_from_queries(companion)

	return true
end

function P.update_profile_spawners(dt, t)
	P.now = t or P.now or 0

	P.drain_retired(P.now, 1)

	for eid, spawner in pairs(P.profile_spawners) do
		local puppet = P.puppets[eid]

		if not puppet then
			P.destroy_spawner(spawner, true)

			P.profile_spawners[eid] = nil
		else
			spawner:update(dt, t, nil)

			local spawn_data = spawner._character_spawn_data

			if puppet.wants_companion and not puppet.companion_unit
				and not puppet.pending_profile then
				puppet.companion_wait = (puppet.companion_wait or 0) + (dt or 0)

				if not P.claim_companion_body(puppet, spawn_data, spawner)
					and puppet.companion_wait > P.companion_wait_limit then
					puppet.wants_companion = false

					trace("gave up waiting for a companion body for player puppet " .. tostring(eid))
				end
			end

			if puppet.pending_profile then
				local data = spawn_data
				local unit_3p = data and data.unit_3p

				if unit_3p and Unit_alive(unit_3p) then
					puppet.unit = unit_3p
					puppet.pending_profile = false

					P.hide_from_queries(unit_3p)

					P.claim_companion_body(puppet, data, spawner)

					P.apply_outline(puppet, P.outline_enabled and puppet.visible ~= false)
					P.register_bone_lod(puppet)

					if puppet.pending_machine then
						P.set_recorded_machine(eid, puppet.pending_machine)
					end

					if puppet.wielded_slot then
						P.wield(eid, puppet.wielded_slot, puppet.wielded_template)
					end
				end
			end
		end
	end

	P.update_kennels(dt, t)
	P.bind_companions()
end

P.retire_grace = 1.5
P.parked_loaders = {}
P.null_loader = { destroy = function() end }

function P.park_loaders(spawner)
	local parked = P.parked_loaders
	local single = rawget(spawner, "_single_item_profile_loader")

	if single then
		parked[#parked + 1] = single
		spawner._single_item_profile_loader = nil
	end

	local loading = rawget(spawner, "_loading_profile_data")

	if loading and loading.profile_loader and loading.profile_loader ~= P.null_loader then
		parked[#parked + 1] = loading.profile_loader
		loading.profile_loader = P.null_loader
	end

	local data = rawget(spawner, "_character_spawn_data")

	if data and data.profile_loader and data.profile_loader ~= P.null_loader then
		parked[#parked + 1] = data.profile_loader
		data.profile_loader = P.null_loader
	end
end

function P.destroy_spawner(spawner, keep_packages)
	if keep_packages then
		P.park_loaders(spawner)
	end

	spawner:destroy()
end

function P.release_parked_loaders()
	local parked = P.parked_loaders

	if #parked == 0 then
		return
	end

	P.parked_loaders = {}

	for i = 1, #parked do
		parked[i]:destroy()
	end
end

function P.drain_retired(now, budget)
	local retired = P.retired

	if not now then
		P.retired = {}

		for i = 1, #retired do
			P.destroy_spawner(retired[i].spawner, false)
		end

		P.release_parked_loaders()

		return
	end

	if #retired == 0 then
		return
	end

	local left = budget or 1

	for i = #retired, 1, -1 do
		local entry = retired[i]

		if left <= 0 then
			break
		end

		if now - entry.at >= P.retire_grace then
			table.remove(retired, i)
			left = left - 1

			P.destroy_spawner(entry.spawner, true)
		end
	end
end

function P.despawn(eid)
	P.waiting_props[eid] = nil

	local puppet = P.puppets[eid]

	if not puppet then
		return
	end

	local spawner = P.profile_spawners[eid]

	if spawner then
		P.set_visible(eid, false)

		if P.on_retire_unit and puppet.unit then
			P.on_retire_unit(puppet.unit)
		end

		P.unregister_bone_lod(puppet)

		local claimed = puppet.companion_claimed
		local bound = claimed and P.puppets[claimed]

		if bound then
			P.release_companion(bound)
		end

		P.puppets[eid] = nil
		P.profile_spawners[eid] = nil
		P.retired[#P.retired + 1] = { spawner = spawner, at = P.now or 0 }

		return
	end

	P.puppets[eid] = nil

	if puppet.etype == ETYPE.PROP then
		P.stats.props_alive = P.stats.props_alive - 1
	end

	if puppet.borrowed_unit then
		P.release_companion(puppet)

		return
	end

	P.destroy_units(puppet)
end

function P.register_bone_lod(puppet)
	if not puppet or puppet.bone_lod_id then
		return
	end

	local unit = puppet.unit

	if not unit or not Unit_alive(unit) then
		return
	end

	local mgr = Managers.state and Managers.state.bone_lod

	if not mgr or not mgr.register_unit then
		return
	end

	local breed = puppet.breed

	if not breed or breed.use_bone_lod ~= true then
		return
	end

	local radius = breed.bone_lod_radius

	if type(radius) ~= "number" then
		local defaults = rawget(_G, "BoneLod")

		radius = defaults and defaults.DEFAULT_UNIT_RADIUS
	end

	if type(radius) ~= "number" then
		return
	end

	puppet.bone_lod_id = mgr:register_unit(unit, radius, true)
end

function P.unregister_bone_lod(puppet)
	local id = puppet and puppet.bone_lod_id

	if not id then
		return
	end

	puppet.bone_lod_id = nil

	local mgr = Managers.state and Managers.state.bone_lod

	if mgr and mgr.unregister_unit then
		mgr:unregister_unit(id)
	end
end

function P.unregister_if_registered(unit)
	local manager = Managers.state and Managers.state.extension

	if not manager or not manager.units then
		return
	end

	local units = manager:units()

	if type(units) ~= "table" or units[unit] == nil then
		return
	end

	if not P.registered_destroy_logged then
		P.registered_destroy_logged = true

		trace("a puppet held a unit the game had registered; unregistering it before destroying it: " .. tostring(Unit.debug_name(unit)))
	end

	manager:unregister_unit(unit)
end

function P.before_destroy_unit(unit)
	local hook = P.on_destroy_unit

	if hook and unit then
		hook(unit)
	end
end

function P.destroy_units(holder)
	P.unregister_bone_lod(holder)

	if holder.borrowed_unit then
		holder.unit = nil
	else
		P.before_destroy_unit(holder.unit)
	end

	local gib_units = holder.gib_units

	if gib_units then
		for i = #gib_units, 1, -1 do
			local unit = gib_units[i]

			if unit and Unit_alive(unit) then
				P.unregister_if_registered(unit)
				World.unlink_unit(P.world, unit)
				World.destroy_unit(P.world, unit)
			end
		end

		holder.gib_units = nil
	end

	if holder.slots then
		for _, entry in pairs(holder.slots) do
			P.destroy_slot_entry(entry)
		end
	end

	if holder.unit and Unit_alive(holder.unit) then
		P.unregister_if_registered(holder.unit)
		World.destroy_unit(P.world, holder.unit)
	end
end

local function corpse_cap()
	local cap = Application.user_setting("performance_settings", "max_ragdolls") or GameParameters.default_max_ragdolls

	if type(cap) ~= "number" or cap < 1 then
		cap = CORPSE_FALLBACK_CAP
	end

	return cap
end

local DEFAULT_PUSH_FORCE = 250
local DEFAULT_HIT_ZONE = "torso"
local PUSH_ATTEMPTS = 60

local DamageProfileTemplates

local function push_force_of(damage_profile_name)
	DamageProfileTemplates = DamageProfileTemplates or require("scripts/settings/damage/damage_profile_templates")

	local profile = damage_profile_name and DamageProfileTemplates[damage_profile_name]
	local force = profile and profile.ragdoll_push_force

	if type(force) == "table" then
		force = ((force[1] or DEFAULT_PUSH_FORCE) + (force[2] or DEFAULT_PUSH_FORCE)) * 0.5
	end

	if type(force) ~= "number" or force ~= force then
		return DEFAULT_PUSH_FORCE
	end

	return force
end

function P.apply_corpse_push(corpse)
	local death = corpse.death
	local breed = corpse.breed
	local unit = corpse.unit

	if not death or not breed or not unit or not Unit_alive(unit) then
		return true
	end

	local pushes = breed.hit_zone_ragdoll_pushes

	if not pushes then
		return true
	end

	local by_actor = pushes[death.hit_zone or DEFAULT_HIT_ZONE] or pushes[DEFAULT_HIT_ZONE]

	if not by_actor then
		return true
	end

	local length = math.sqrt(death.dx * death.dx + death.dy * death.dy + death.dz * death.dz)

	if length < 0.001 then
		return true
	end

	local force = push_force_of(death.damage_profile) * (breed.push_multiplier or 1) / length

	if death.speed then
		force = force * death.speed
	end

	local applied = false

	for actor_name, scale in pairs(by_actor) do
		local actor = Unit.actor(unit, actor_name)

		if actor then
			local magnitude = force * scale

			Actor.add_impulse(actor, Vector3(death.dx * magnitude, death.dy * magnitude, death.dz * magnitude))

			applied = true
		end
	end

	if applied then
		return true
	end

	return false
end

function P.make_corpse(eid, t, death)
	local puppet = P.puppets[eid]

	if not puppet then
		return false
	end

	if puppet.etype ~= ETYPE.MINION or not puppet.unit or not Unit_alive(puppet.unit)
		or not puppet.visible or P.profile_spawners[eid] then
		return false
	end

	if puppet.breed and puppet.breed.no_ragdoll then
		return false
	end

	if not P.fire_named_event(puppet.unit, "ragdoll") then
		if not P.corpse_event_logged then
			P.corpse_event_logged = true

			trace("this breed's animation graph has no 'ragdoll' event; its bodies cannot stay on the ground")
		end

		return false
	end

	P.puppets[eid] = nil
	P.corpse_unit_by_eid[eid] = puppet.unit

	local corpses = P.corpses

	corpses[#corpses + 1] = {
		eid = eid,
		unit = puppet.unit,
		slots = puppet.slots,
		gib_units = puppet.gib_units,
		breed = puppet.breed,
		bone_lod_id = puppet.bone_lod_id,
		death = death,
		push_tries = death and death.push and PUSH_ATTEMPTS or 0,
		expires = (t or 0) + CORPSE_LIFETIME,
	}

	local cap = corpse_cap()

	while #corpses > cap do
		local oldest = table.remove(corpses, 1)

		P.destroy_units(oldest)
	end

	return true
end

function P.update_corpses(t)
	local corpses = P.corpses

	for i = #corpses, 1, -1 do
		local corpse = corpses[i]

		if not corpse.unit or not Unit_alive(corpse.unit) then
			table.remove(corpses, i)
		elseif t and corpse.expires <= t then
			table.remove(corpses, i)

			P.destroy_units(corpse)
		elseif corpse.push_tries > 0 then
			corpse.push_tries = corpse.push_tries - 1

			if P.apply_corpse_push(corpse) then
				corpse.push_tries = 0
			end
		end
	end
end

function P.clear_corpses()
	local corpses = P.corpses

	for i = 1, #corpses do
		P.destroy_units(corpses[i])
	end

	P.corpses = {}
end

local GibbingSettings
local GIB_DEFAULT_PUSH_FORCE = 1
local GIB_MAX_FORCE_PER_MASS = 500
local GIB_SCALE = 0.01

local function gibbing_settings()
	GibbingSettings = GibbingSettings or require("scripts/settings/gibbing/gibbing_settings")

	return GibbingSettings
end

local function midpoint(value, fallback)
	if type(value) == "table" then
		return ((value[1] or fallback) + (value[2] or fallback)) * 0.5
	end

	if type(value) == "number" and value == value then
		return value
	end

	return fallback
end

function P.gib_variant_unit(name, variations)
	if type(name) ~= "table" then
		return name
	end

	if variations then
		for i = 1, #variations do
			local wanted = name[variations[i]]

			if wanted then
				return wanted
			end
		end
	end

	return name.default
end

function P.gib_template_for(template, gibs, hit_zone, gib_type, seed)
	local node = template[hit_zone] and (template[hit_zone][gib_type] or template[hit_zone].default)
		or template.fallback_hit_zone and (template.fallback_hit_zone[gib_type] or template.fallback_hit_zone.default)

	if not node then
		return nil
	end

	local conditional = node.conditional

	if conditional then
		for i = 1, #conditional do
			local entry = conditional[i]
			local condition = entry.condition

			if condition then
				if condition.already_gibbed then
					if gibs[condition.already_gibbed] then
						return entry
					end
				elseif condition.always_true then
					return entry
				end
			end
		end
	end

	local count = #node

	if count > 0 then
		return node[seed % count + 1]
	end

	return node
end

local function node_index(unit, name)
	if type(name) ~= "string" or not Unit.has_node(unit, name) then
		return nil
	end

	return Unit.node(unit, name)
end

local function spawn_gib_unit(puppet, unit_name, node_name, link)
	local host = puppet.unit
	local name = P.gib_variant_unit(unit_name, puppet.gib_variations)

	if type(name) ~= "string" or failed_gib_units[name] then
		return nil
	end

	if not resource_available("unit", name) then
		failed_gib_units[name] = true

		return nil
	end

	local index = node_index(host, node_name)

	if not index then
		return nil
	end

	local spawned = World.spawn_unit_ex(P.world, name, nil, Unit.world_position(host, index), Unit.world_rotation(host, index))

	P.hide_from_queries(spawned)

	if link then
		World.link_unit(P.world, spawned, 1, host, index, true)
	end

	puppet.gib_units = puppet.gib_units or {}
	puppet.gib_units[#puppet.gib_units + 1] = spawned

	return spawned, index
end

function P.color_gib_piece(puppet, piece, slot_names)
	if type(slot_names) ~= "table" or not VisualLoadoutCustomization then
		return 0
	end

	local definitions = MasterItems.get_cached()
	local applied = 0

	for i = 1, #slot_names do
		local name = slot_names[i]
		local entry = type(puppet.slots) == "table" and puppet.slots[name] or nil
		local item_data = entry and entry.item_data or (type(puppet.override_items) == "table" and puppet.override_items[name]) or nil
		local items = type(item_data) == "table" and item_data.material_override_items

		if type(items) == "table" then
			for _, item in pairs(items) do
				VisualLoadoutCustomization.apply_material_override_item(piece, piece, item_data.material_override_apply_to_parent, item, false, definitions)

				applied = applied + 1
			end
		end
	end

	return applied
end

local function push_gib(gib_unit, gib_settings, hit_zone, damage_profile, dx, dy, dz)
	local actor_name = gib_settings.gib_actor

	if not actor_name or (dx == 0 and dy == 0 and dz == 0) then
		return
	end

	local actor = Unit.actor(gib_unit, actor_name)

	if not actor then
		return
	end

	local settings = gibbing_settings()
	local multipliers = settings and settings.gib_push_force_multipliers
	local force = midpoint(damage_profile and damage_profile.gib_push_force, GIB_DEFAULT_PUSH_FORCE)
	local multiplier = midpoint(gib_settings.override_push_force or (multipliers and multipliers[hit_zone]), 1)

	local mass = math.max(Actor.mass(actor), 0.05)
	local magnitude = math.min(force / mass * multiplier, GIB_MAX_FORCE_PER_MASS * mass)
	local direction = Vector3(dx, dy, dz)

	Actor.add_impulse(actor, direction * magnitude)
	Actor.add_torque_impulse(actor, -Vector3.cross(direction, Vector3.up()) * 0.5)
end

local function scale_away(unit, name)
	if type(name) == "table" then
		for i = 1, #name do
			scale_away(unit, name[i])
		end

		return
	end

	local index = node_index(unit, name)

	if index then
		Unit.set_local_scale(unit, index, Vector3(GIB_SCALE, GIB_SCALE, GIB_SCALE))
	end
end

local function drop_ragdoll_actors(unit, breed, hit_zone)
	local by_zone = breed.hit_zone_ragdoll_actors

	if not by_zone then
		return
	end

	local names = by_zone[hit_zone]

	if not names then
		return
	end

	for i = 1, #names do
		if Unit.actor(unit, names[i]) then
			Unit.destroy_actor(unit, names[i])
		end
	end
end

function P.gib(eid, hit_zone, gib_type, damage_profile, dx, dy, dz, without_effects)
	local puppet = P.puppets[eid]
	local unit = puppet and puppet.unit
	local breed = puppet and puppet.breed

	if not unit or not Unit_alive(unit) or not breed or not hit_zone then
		return false
	end

	local template = puppet.gib_template or breed.gib_template

	if not template then
		return false
	end

	local gibs = puppet.gibs

	if not gibs then
		gibs = {}
		puppet.gibs = gibs
	end

	if gibs[hit_zone] then
		return false
	end

	local zone_template = P.gib_template_for(template, gibs, hit_zone, gib_type, eid * 31 + #hit_zone)

	if not zone_template then
		return false
	end

	local zone = zone_template.override_hit_zone_name or hit_zone

	if gibs[zone] then
		return false
	end

	gibs[hit_zone] = true
	gibs[zone] = true

	local stump_settings = zone_template.stump_settings

	if stump_settings then
		local stump = spawn_gib_unit(puppet, stump_settings.stump_unit, stump_settings.stump_attach_node, true)

		if stump then
			P.color_gib_piece(puppet, stump, zone_template.material_overrides)

			puppet.last_stump = { unit = stump, vfx = stump_settings.vfx }
		end
	end

	local gib_settings = not without_effects and zone_template.gib_settings

	if gib_settings then
		local gib_unit = spawn_gib_unit(puppet, gib_settings.gib_unit, gib_settings.gib_spawn_node, false)

		if gib_unit then
			P.color_gib_piece(puppet, gib_unit, zone_template.material_overrides)

			puppet.last_gib = { unit = gib_unit, vfx = gib_settings.vfx }

			local flesh_name = gib_settings.gib_flesh_unit

			if type(flesh_name) == "string" then
				local flesh = spawn_gib_unit(puppet, flesh_name, gib_settings.gib_spawn_node, false)

				if flesh then
					World.link_unit(P.world, flesh, 1, gib_unit, 1, true, false)
				end
			end

			if not (damage_profile and damage_profile.ignore_gib_push) then
				push_gib(gib_unit, gib_settings, zone, damage_profile, dx, dy, dz)
			end
		end
	end

	scale_away(unit, zone_template.scale_node)
	drop_ragdoll_actors(unit, breed, zone)

	local extras = zone_template.extra_hit_zone_actors_to_destroy

	if extras then
		for i = 1, #extras do
			drop_ragdoll_actors(unit, breed, extras[i])
		end
	end

	local unequip = zone_template.unequip_inventory_slot
	local slot = unequip and puppet.slots and puppet.slots[unequip]

	if slot and slot.unit and Unit_alive(slot.unit) then
		Unit_set_unit_visibility(slot.unit, false, true)
	end

	local prevents = zone_template.prevents_other_gibs

	if prevents then
		for _, prevented in pairs(prevents) do
			gibs[prevented] = true
		end
	end

	return true
end

P.tick_period = 1 / 30
P.render_delay = 1.5
P.smooth_time = 0.06
P.yaw_smooth_time = 0.03
P.ring_size = 12
P.snap_distance = 4
P.real_tick = nil
P.prev_real_tick = nil

function P.track_reset(puppet, t, x, y, z, yaw)
	local rt = puppet.rt

	if not rt then
		rt = {}
		puppet.rt = rt
		puppet.rx = {}
		puppet.ry = {}
		puppet.rz = {}
		puppet.ryaw = {}
	end

	rt[1] = t
	puppet.rx[1] = x
	puppet.ry[1] = y
	puppet.rz[1] = z
	puppet.ryaw[1] = yaw
	puppet.rn = 1
end

function P.track_push(puppet, t, x, y, z, yaw)
	local n = puppet.rn

	if not n or n == 0 or t < puppet.rt[n] then
		P.track_reset(puppet, t, x, y, z, yaw)

		return
	end

	local rt, rx, ry, rz, ryaw = puppet.rt, puppet.rx, puppet.ry, puppet.rz, puppet.ryaw

	if rt[n] == t then
		rx[n], ry[n], rz[n], ryaw[n] = x, y, z, yaw

		return
	end

	if n >= P.ring_size then
		for i = 1, n - 1 do
			rt[i], rx[i], ry[i], rz[i], ryaw[i] = rt[i + 1], rx[i + 1], ry[i + 1], rz[i + 1], ryaw[i + 1]
		end
	else
		n = n + 1
	end

	rt[n], rx[n], ry[n], rz[n], ryaw[n] = t, x, y, z, yaw
	puppet.rn = n
end

function P.track_eval(puppet, td)
	local n = puppet.rn

	if not n or n == 0 then
		return puppet.tx, puppet.ty, puppet.tz, puppet.tyaw
	end

	local rt, rx, ry, rz, ryaw = puppet.rt, puppet.rx, puppet.ry, puppet.rz, puppet.ryaw

	if td >= rt[n] then
		return rx[n], ry[n], rz[n], ryaw[n]
	end

	if td <= rt[1] then
		return rx[1], ry[1], rz[1], ryaw[1]
	end

	for j = n, 2, -1 do
		local t0 = rt[j - 1]

		if t0 <= td then
			local f = (td - t0) / (rt[j] - t0)

			return rx[j - 1] + (rx[j] - rx[j - 1]) * f,
				ry[j - 1] + (ry[j] - ry[j - 1]) * f,
				rz[j - 1] + (rz[j] - rz[j - 1]) * f,
				ryaw[j - 1] + shortest_angle(ryaw[j - 1], ryaw[j]) * f
		end
	end

	return rx[1], ry[1], rz[1], ryaw[1]
end

function P.note_real_tick(at)
	local real = P.real_tick

	if real == at then
		return
	end

	if real and at < real then
		P.prev_real_tick = nil
	else
		P.prev_real_tick = real
	end

	P.real_tick = at
end

function P.set_target(eid, x, y, z, yaw)
	local puppet = P.puppets[eid]

	if not puppet then
		return
	end

	local at = P.tick

	P.note_real_tick(at)

	puppet.px = puppet.tx
	puppet.py = puppet.ty
	puppet.pz = puppet.tz
	puppet.pyaw = puppet.tyaw

	local n = puppet.rn

	if not n or n == 0 then
		P.track_reset(puppet, math.min(puppet.moved_at or (at - 1), at - 1), puppet.tx, puppet.ty, puppet.tz, puppet.tyaw)

		n = 1
	end

	local held = P.prev_real_tick

	if held and held < at and puppet.rt[n] < held then
		P.track_push(puppet, held, puppet.tx, puppet.ty, puppet.tz, puppet.tyaw)
	end

	puppet.tx = x
	puppet.ty = y
	puppet.tz = z
	puppet.tyaw = yaw
	puppet.moved_at = at

	P.track_push(puppet, at, x, y, z, yaw)
end

function P.snap(eid, x, y, z, yaw)
	local puppet = P.puppets[eid]

	if not puppet then
		return
	end

	puppet.px = x
	puppet.py = y
	puppet.pz = z
	puppet.pyaw = yaw
	puppet.tx = x
	puppet.ty = y
	puppet.tz = z
	puppet.tyaw = yaw
	puppet.moved_at = P.tick
	puppet.sx = nil

	P.track_reset(puppet, P.tick, x, y, z, yaw)
end

P.aim_height = { ogryn = 2.05, human = 1.55, cryptic = 1.55 }

P.aim_smooth_time = 0.035

function P.aim_push(puppet, t, ox, oy, oz)
	local at = puppet.at

	if not at then
		at = {}
		puppet.at = at
		puppet.ax = {}
		puppet.ay = {}
		puppet.az = {}
		puppet.an = 0
	end

	local n = puppet.an

	if n > 0 and t < at[n] then
		n = 0
		puppet.sax = nil
	end

	if n > 0 and at[n] == t then
		puppet.ax[n], puppet.ay[n], puppet.az[n] = ox, oy, oz

		return
	end

	if n >= P.ring_size then
		for i = 1, n - 1 do
			at[i], puppet.ax[i], puppet.ay[i], puppet.az[i] = at[i + 1], puppet.ax[i + 1], puppet.ay[i + 1], puppet.az[i + 1]
		end
	else
		n = n + 1
	end

	at[n], puppet.ax[n], puppet.ay[n], puppet.az[n] = t, ox, oy, oz
	puppet.an = n
end

function P.aim_eval(puppet, td)
	local n = puppet.an

	if not n or n == 0 then
		return puppet.aim_ox, puppet.aim_oy, puppet.aim_oz
	end

	local at, ax, ay, az = puppet.at, puppet.ax, puppet.ay, puppet.az

	if td >= at[n] then
		return ax[n], ay[n], az[n]
	end

	for j = n, 2, -1 do
		local t0 = at[j - 1]

		if t0 <= td then
			local f = (td - t0) / (at[j] - t0)

			return ax[j - 1] + (ax[j] - ax[j - 1]) * f, ay[j - 1] + (ay[j] - ay[j - 1]) * f, az[j - 1] + (az[j] - az[j - 1]) * f
		end
	end

	return ax[1], ay[1], az[1]
end

function P.aim_update(puppet, td, dt)
	local ox, oy, oz = P.aim_eval(puppet, td)

	if not ox then
		return
	end

	if not puppet.sax or dt <= 0 then
		if not puppet.sax then
			puppet.sax, puppet.say, puppet.saz = ox, oy, oz
		end

		return
	end

	local f = 1 - math.exp(-dt / P.aim_smooth_time)

	puppet.sax = puppet.sax + (ox - puppet.sax) * f
	puppet.say = puppet.say + (oy - puppet.say) * f
	puppet.saz = puppet.saz + (oz - puppet.saz) * f
end

function P.aim_offset(puppet)
	if puppet.sax then
		return puppet.sax, puppet.say, puppet.saz
	end

	return puppet.aim_ox, puppet.aim_oy, puppet.aim_oz
end

function P.set_aim_offset(eid, ox, oy, oz)
	local puppet = P.puppets[eid]

	if not puppet then
		return
	end

	puppet.aim_ox = ox
	puppet.aim_oy = oy
	puppet.aim_oz = oz

	P.aim_push(puppet, P.tick, ox, oy, oz)
end

function P.eye_height(eid)
	local puppet = P.puppets[eid]

	if puppet and puppet.eye_height then
		return puppet.eye_height
	end

	return P.aim_height[puppet and puppet.breed_name or "human"] or 1.55
end

function P.aim_direction(eid)
	local puppet = P.puppets[eid]

	if not puppet then
		return nil
	end

	local height = puppet.eye_height or P.aim_height[puppet.breed_name] or 1.55
	local ox, oy, oz = P.aim_offset(puppet)

	if ox then
		local dz = oz - height
		local length = math.sqrt(ox * ox + oy * oy + dz * dz)

		if length > 0.01 then
			return ox / length, oy / length, dz / length, height
		end
	end

	local yaw = puppet.tyaw or 0

	return -math.sin(yaw), math.cos(yaw), 0, height
end

function P.look_push(puppet, t, x, y, z)
	local ring = puppet.look

	if not ring then
		ring = { t = {}, x = {}, y = {}, z = {}, n = 0 }
		puppet.look = ring
	end

	local at, lx, ly, lz = ring.t, ring.x, ring.y, ring.z
	local n = ring.n

	if n > 0 and t < at[n] then
		n = 0
		ring.sx = nil
	end

	if n > 0 and at[n] == t then
		lx[n], ly[n], lz[n] = x, y, z

		return
	end

	if n >= P.ring_size then
		for i = 1, n - 1 do
			at[i], lx[i], ly[i], lz[i] = at[i + 1], lx[i + 1], ly[i + 1], lz[i + 1]
		end
	else
		n = n + 1
	end

	at[n], lx[n], ly[n], lz[n] = t, x, y, z
	ring.n = n
end

function P.look_eval(ring, td)
	local n = ring.n

	if n == 0 then
		return nil
	end

	local at, lx, ly, lz = ring.t, ring.x, ring.y, ring.z

	if td >= at[n] then
		return lx[n], ly[n], lz[n]
	end

	for j = n, 2, -1 do
		local t0 = at[j - 1]

		if t0 <= td then
			local f = (td - t0) / (at[j] - t0)

			return lx[j - 1] + (lx[j] - lx[j - 1]) * f, ly[j - 1] + (ly[j] - ly[j - 1]) * f, lz[j - 1] + (lz[j] - lz[j - 1]) * f
		end
	end

	return lx[1], ly[1], lz[1]
end

function P.look_update(puppet, td, dt)
	local ring = puppet.look

	if not ring then
		return
	end

	local x, y, z = P.look_eval(ring, td)

	if not x then
		return
	end

	if not ring.sx or dt <= 0 then
		if not ring.sx then
			ring.sx, ring.sy, ring.sz = x, y, z
		end

		return
	end

	local f = 1 - math.exp(-dt / P.aim_smooth_time)

	ring.sx = ring.sx + (x - ring.sx) * f
	ring.sy = ring.sy + (y - ring.sy) * f
	ring.sz = ring.sz + (z - ring.sz) * f
end

function P.set_look(eid, yaw, pitch)
	local puppet = P.puppets[eid]

	if not puppet or type(yaw) ~= "number" or type(pitch) ~= "number" or yaw ~= yaw or pitch ~= pitch then
		return false
	end

	local cos_pitch = math.cos(pitch)

	P.look_push(puppet, P.tick, -math.sin(yaw) * cos_pitch, math.cos(yaw) * cos_pitch, math.sin(pitch))

	return true
end

function P.look_direction(eid)
	local puppet = P.puppets[eid]
	local ring = puppet and puppet.look

	if ring and ring.n > 0 then
		local x, y, z = ring.sx, ring.sy, ring.sz

		if not x then
			x, y, z = ring.x[ring.n], ring.y[ring.n], ring.z[ring.n]
		end

		local length = math.sqrt(x * x + y * y + z * z)

		if length > 0.01 then
			return x / length, y / length, z / length, P.eye_height(eid)
		end
	end

	return P.aim_direction(eid)
end

function P.set_minion_aim(eid, x, y, z)
	local puppet = P.puppets[eid]

	if not puppet or type(x) ~= "number" or type(y) ~= "number" or type(z) ~= "number" then
		return false
	end

	local length = math.sqrt(x * x + y * y + z * z)

	if length < 0.001 then
		return false
	end

	puppet.maim_x, puppet.maim_y, puppet.maim_z = x / length, y / length, z / length

	return true
end

function P.minion_aim_setup(puppet)
	lazy_require()

	local unit = puppet.unit
	local breed = puppet.breed or (Breeds and puppet.breed_name and rawget(Breeds, puppet.breed_name))
	local config = type(breed) == "table" and rawget(breed, "aim_config")
	local setup = false

	if type(config) == "table" and type(config.target) == "string" and type(config.node) == "string"
		and Unit_has_animation_state_machine(unit) and Unit.animation_has_constraint_target(unit, config.target)
		and Unit.has_node(unit, config.node) then
		setup = {
			unit = unit,
			idx = Unit.animation_find_constraint_target(unit, config.target),
			node = Unit.node(unit, config.node),
			distance = type(config.distance) == "number" and config.distance or C.AIM_CONSTRAINT_DISTANCE,
			speed = type(config.lerp_speed) == "number" and config.lerp_speed or 5,
		}
	end

	puppet.maim_setup = setup
	puppet.maim_px = nil

	return setup
end

function P.minion_aim_apply(puppet, dt)
	local setup = puppet.maim_setup

	if setup == nil or (setup and setup.unit ~= puppet.unit) then
		setup = P.minion_aim_setup(puppet)
	end

	if not setup or not Unit_has_animation_state_machine(puppet.unit) then
		return false
	end

	local ox, oy, oz = Vector3.to_elements(Unit.world_position(puppet.unit, setup.node))
	local distance = setup.distance
	local tx = ox + puppet.maim_x * distance
	local ty = oy + puppet.maim_y * distance
	local tz = oz + puppet.maim_z * distance
	local px = puppet.maim_px

	if px then
		local f = math.min(math.max(dt, 0) * setup.speed, 1)

		tx = px + (tx - px) * f
		ty = puppet.maim_py + (ty - puppet.maim_py) * f
		tz = puppet.maim_pz + (tz - puppet.maim_pz) * f
	end

	puppet.maim_px, puppet.maim_py, puppet.maim_pz = tx, ty, tz

	Unit.animation_set_constraint_target(puppet.unit, setup.idx, Vector3(tx, ty, tz))

	return true
end

function P.aim_at(puppet, x, y, z, yaw)
	local unit = puppet.unit

	if not Unit_has_animation_state_machine(unit) then
		return
	end

	local idx = puppet.aim_constraint

	if idx == nil then
		idx = Unit.animation_has_constraint_target(unit, C.AIM_CONSTRAINT_TARGET)
			and Unit.animation_find_constraint_target(unit, C.AIM_CONSTRAINT_TARGET)
		puppet.aim_constraint = idx
	end

	if not idx then
		return
	end

	local ox, oy, oz = P.aim_offset(puppet)

	if not ox then
		local distance = C.AIM_CONSTRAINT_DISTANCE

		ox = -math.sin(yaw) * distance
		oy = math.cos(yaw) * distance
		oz = puppet.eye_height or P.aim_height[puppet.breed_name] or 1.55
	end

	Unit.animation_set_constraint_target(unit, idx, Vector3(x + ox, y + oy, z + oz))
end

function P.smooth_axis(s, v, target, omega, dt)
	local k = omega * dt
	local decay = 1 / (1 + k + 0.48 * k * k + 0.235 * k * k * k)
	local change = s - target
	local temp = (v + omega * change) * dt

	return target + (change + temp) * decay, (v - omega * temp) * decay
end

function P.smooth(puppet, x, y, z, yaw, dt, td)
	local sx = puppet.sx

	if sx then
		local dx, dy, dz = x - sx, y - puppet.sy, z - puppet.sz
		local limit = P.snap_distance

		if dx * dx + dy * dy + dz * dz > limit * limit then
			sx = nil
		end
	end

	if not sx or dt <= 0 then
		if not sx then
			puppet.sx, puppet.sy, puppet.sz, puppet.syaw = x, y, z, yaw
			puppet.svx, puppet.svy, puppet.svz = 0, 0, 0
		end

		puppet.s_td = td

		return puppet.sx, puppet.sy, puppet.sz, puppet.syaw
	end

	local omega = 2 / P.smooth_time

	puppet.sx, puppet.svx = P.smooth_axis(sx, puppet.svx, x, omega, dt)
	puppet.sy, puppet.svy = P.smooth_axis(puppet.sy, puppet.svy, y, omega, dt)
	puppet.sz, puppet.svz = P.smooth_axis(puppet.sz, puppet.svz, z, omega, dt)

	local turn = 1 - math.exp(-dt / P.yaw_smooth_time)

	puppet.syaw = puppet.syaw + shortest_angle(puppet.syaw, yaw) * turn
	puppet.s_td = td

	return puppet.sx, puppet.sy, puppet.sz, puppet.syaw
end

function P.apply(alpha, dt)
	if alpha < 0 then
		alpha = 0
	elseif alpha > 1 then
		alpha = 1
	end

	dt = (type(dt) == "number" and dt == dt and dt > 0) and dt or 0

	local up = Vector3.up()
	local td = P.tick + alpha - P.render_delay

	P.last_td = td

	for _, puppet in pairs(P.puppets) do
		local unit = puppet.unit

		if unit and Unit_alive(unit) and not puppet.held_by then
			local tx, ty, tz, tyaw = P.track_eval(puppet, td)
			local x, y, z, yaw = P.smooth(puppet, tx, ty, tz, tyaw, dt, td)

			Unit_set_local_position(unit, 1, Vector3(x, y, z))
			Unit_set_local_rotation(unit, 1, Quaternion.axis_angle(up, yaw))

			if puppet.etype == ETYPE.PLAYER then
				P.aim_update(puppet, td, dt)
				P.look_update(puppet, td, dt)
				P.aim_at(puppet, x, y, z, yaw)
			elseif puppet.maim_x and not puppet.borrowed_unit then
				P.minion_aim_apply(puppet, dt)
			end
		elseif puppet.track_only and not unit then
			local tx, ty, tz, tyaw = P.track_eval(puppet, td)

			if type(tx) == "number" and type(ty) == "number" and type(tz) == "number" and type(tyaw) == "number" then
				P.smooth(puppet, tx, ty, tz, tyaw, dt, td)
			end
		end
	end
end

function P.drawn_position(eid)
	local puppet = P.puppets[eid]

	if not puppet or not puppet.sx then
		return nil
	end

	return puppet.sx, puppet.sy, puppet.sz
end

function P.interpolated_position(eid, alpha)
	local puppet = P.puppets[eid]

	if not puppet or not puppet.tx then
		return nil
	end

	if alpha < 0 then
		alpha = 0
	elseif alpha > 1 then
		alpha = 1
	end

	local td = P.tick + alpha - P.render_delay

	if puppet.sx and puppet.s_td then
		local ahead = td - puppet.s_td

		if ahead > 2 then
			ahead = 2
		elseif ahead < -2 then
			ahead = -2
		end

		local seconds = ahead * P.tick_period

		return puppet.sx + puppet.svx * seconds, puppet.sy + puppet.svy * seconds, puppet.sz + puppet.svz * seconds
	end

	local x, y, z = P.track_eval(puppet, td)

	return x, y, z
end

function P.interpolated_yaw(eid, alpha)
	local puppet = P.puppets[eid]

	if not puppet or not puppet.tx then
		return nil
	end

	if alpha < 0 then
		alpha = 0
	elseif alpha > 1 then
		alpha = 1
	end

	local _, _, _, yaw = P.track_eval(puppet, P.tick + alpha - P.render_delay)

	if type(yaw) ~= "number" or yaw ~= yaw then
		return nil
	end

	return yaw
end

function P.track_delta(puppet)
	local td = P.last_td or ((P.tick or 0) - (P.render_delay or 0))
	local x1, y1, z1 = P.track_eval(puppet, td)
	local x0, y0, z0 = P.track_eval(puppet, td - 1)

	if type(x1) ~= "number" or type(y1) ~= "number" or type(z1) ~= "number"
		or type(x0) ~= "number" or type(y0) ~= "number" or type(z0) ~= "number" then
		return 0, 0, 0
	end

	local dx, dy, dz = x1 - x0, y1 - y0, z1 - z0

	if dx ~= dx or dy ~= dy or dz ~= dz then
		return 0, 0, 0
	end

	return dx, dy, dz
end

function P.tick_delta(eid)
	local puppet = P.puppets[eid]

	if not puppet or not puppet.tx then
		return nil
	end

	if not puppet.sx then
		return P.track_delta(puppet)
	end

	local period = P.tick_period

	return puppet.svx * period, puppet.svy * period, puppet.svz * period
end

local Unit_animation_event_count = Unit.animation_event_count

function P.anim_event_on_unit(unit, index)
	if not unit or not Unit_alive(unit) or not Unit_has_animation_state_machine(unit) then
		return
	end

	if index < 0 or index >= Unit_animation_event_count(unit) then
		return
	end

	Unit_animation_event_by_index(unit, index)
end

function P.resolve_anim_index(unit, index, name)
	if type(name) ~= "string" or name == "" then
		return index
	end

	if not Unit.has_animation_event(unit, name) then
		return nil
	end

	return Unit.index_by_animation_event(unit, name)
end

function P.anim_event(eid, index, name)
	local puppet = P.puppets[eid]
	local unit = puppet and puppet.unit

	if not unit or not Unit_alive(unit) or not Unit_has_animation_state_machine(unit) then
		return
	end

	index = P.resolve_anim_index(unit, index, name)

	if not index then
		return
	end

	local limit = puppet.event_limit

	if limit == nil then
		limit = Unit_animation_event_count(unit)
		puppet.event_limit = limit
	end

	if index < 0 or index >= limit then
		return
	end

	Unit_animation_event_by_index(unit, index)

	if puppet.etype == ETYPE.PLAYER then
		P.note_body_move(puppet, index)
	end
end

P.body_move_names = { "idle", "move_fwd", "move_bwd", "sprint" }
P.body_stance_names = { "to_ironsight", "to_unaim_ironsight", "to_crouch", "to_uncrouch" }

function P.body_events(puppet)
	local known = puppet.body_events

	if known then
		return known
	end

	known = { by_index = {}, by_name = {} }

	for pass = 1, 2 do
		local names = pass == 1 and P.body_move_names or P.body_stance_names

		for i = 1, #names do
			local name = names[i]

			if Unit.has_animation_event(puppet.unit, name) then
				local index = Unit.index_by_animation_event(puppet.unit, name)

				known.by_index[index] = { pass == 1 and "move" or "stance", name }
				known.by_name[name] = index
			end
		end
	end

	puppet.body_events = known

	return known
end

function P.note_body_move(puppet, index)
	local known = P.body_events(puppet)
	local entry = known.by_index[index]

	if not entry then
		return
	end

	if entry[1] == "move" then
		puppet.body_move = entry[2]

		return
	end

	local move = puppet.body_move and known.by_name[puppet.body_move]

	if move then
		Unit_animation_event_by_index(puppet.unit, move)
	end
end

local Unit_animation_variable_count = Unit.animation_variable_count

function P.fire_named_event(unit, name)
	if not unit or not Unit_alive(unit) or not name then
		return false
	end

	if not Unit.has_animation_state_machine(unit) or not Unit.has_animation_event(unit, name) then
		return false
	end

	local index = Unit.animation_event(unit, name)

	if type(index) ~= "number" then
		return false
	end

	if index >= Unit_animation_event_count(unit) then
		return false
	end

	return true
end

function P.named_anim_event(eid, event)
	local puppet = P.puppets[eid]

	return P.fire_named_event(puppet and puppet.unit, event)
end

function P.anim_var(eid, index, value)
	local puppet = P.puppets[eid]
	local unit = puppet and puppet.unit

	if not unit or not Unit_alive(unit) or not Unit_has_animation_state_machine(unit) then
		return
	end

	if value ~= value then
		return
	end

	local limit = puppet.var_limit

	if limit == nil then
		limit = Unit_animation_variable_count(unit)
		puppet.var_limit = limit
	end

	if index < 0 or index >= limit then
		return
	end

	Unit_animation_set_variable(unit, index, value)
end

P.anim_state_invalid = nil

P.seed_scratch = {}

function P.signed_seed(value)
	if value >= 2147483648 then
		return value - 4294967296
	end

	return value
end

function P.sync_seeds(unit, seeds)
	local n = #seeds
	local want = P.seed_scratch

	for i = 1, n do
		local v = seeds[i]

		if type(v) ~= "number" or v ~= v or v ~= math.floor(v) then
			return false
		end

		want[i] = P.signed_seed(v)
	end

	local live = Unit.animation_get_seeds(unit)

	if #live ~= n then
		return false
	end

	local same = true

	for i = 1, n do
		if live[i] ~= want[i] then
			same = false

			break
		end
	end

	if not same then
		Unit.animation_set_seeds(unit, unpack(want, 1, n))
	end

	return true
end

function P.apply_pose(puppet, state, seeds, limit)
	if not P.pose_restore_allowed then
		return false
	end

	local unit = puppet.unit

	if not Unit_has_animation_state_machine(unit) then
		return false
	end

	local want = type(state) == "table" and #state or 0
	local corrected = false

	if want > 0 then
		local live = Unit.animation_get_state(unit)

		if #live ~= want then
			return false
		end

		local differs = false

		for i = 1, want do
			local v = state[i]

			if type(v) ~= "number" or v ~= v or v < 0 or v ~= math.floor(v) or (limit and v >= limit) then
				return false
			end

			if live[i] ~= v then
				differs = true
			end
		end

		if differs then
			Unit.animation_set_state(unit, unpack(state, 1, want))

			corrected = true
			puppet.posed = true
		else
			puppet.posed = true
		end
	end

	if type(seeds) == "table" and #seeds > 0 then
		P.sync_seeds(unit, seeds)
	end

	return corrected
end

function P.breed_graph(breed)
	if breed.state_machine then
		return breed.state_machine
	end

	if breed.base_unit then
		return "base:" .. breed.base_unit
	end

	return nil
end

function P.minion_pose(puppet, state, seeds, machine)
	local breed = puppet.breed
	local graph = breed and P.breed_graph(breed)

	if not graph or puppet.machine ~= graph then
		return false
	end

	if type(machine) == "string" and machine ~= "" and machine ~= puppet.machine then
		return false
	end

	return P.apply_pose(puppet, state, seeds, nil)
end

function P.invalid_pose_value()
	if P.anim_state_invalid == nil then
		P.anim_state_invalid = NetworkConstants.invalid_player_anim_state
	end

	return P.anim_state_invalid
end

function P.player_pose(puppet, state, seeds, machine)
	if type(machine) ~= "string" or machine == "" then
		return false
	end

	if puppet.machine ~= machine then
		return false
	end

	return P.apply_pose(puppet, state, seeds, P.invalid_pose_value())
end

function P.anim_state(eid, state, seeds, machine)
	local puppet = P.puppets[eid]

	if not puppet or not puppet.unit or not Unit_alive(puppet.unit) then
		return
	end

	if puppet.etype == ETYPE.MINION then
		P.minion_pose(puppet, state, seeds, machine)

		return
	end

	if not P.anim_state_enabled then
		return
	end

	P.player_pose(puppet, state, seeds, machine)
end

local WEAPON_SLOTS = {
	slot_primary = true,
	slot_secondary = true,
	slot_grenade_ability = true,
	slot_combat_ability = true,
	slot_pocketable = true,
	slot_pocketable_small = true,
	slot_device = true,
	slot_luggable = true,
	slot_unarmed = true,
}

local WeaponTemplates, WeaponTemplate, MachineSettings

local resolved_templates = {}

function P.apply_weapon_state_machine(puppet, template_name)
	if not template_name or not puppet.unit or not Unit_alive(puppet.unit) then
		return false
	end

	if not WeaponTemplates then
		WeaponTemplates = require("scripts/settings/equipment/weapon_templates/weapon_templates")
		WeaponTemplate = require("scripts/utilities/weapon/weapon_template")
	end

	local key = resolved_templates[template_name]

	if key == nil then
		key = false

		if WeaponTemplates[template_name] then
			key = template_name
		else
			local base = string.match(template_name, "([^/]+)$")

			if base and WeaponTemplates[base] then
				key = base
			end
		end

		resolved_templates[template_name] = key

		if not key then
			trace("unknown weapon template " .. tostring(template_name))
		end
	end

	if not key then
		return false
	end

	template_name = key

	if puppet.state_machine == template_name then
		return false
	end

	local template = WeaponTemplates[template_name]

	local breed_name = puppet.breed_name or "human"
	local sm_3p = WeaponTemplate.state_machines(template, breed_name)

	if type(sm_3p) ~= "string" or sm_3p == "" then
		return false
	end

	local sm_breed = P.state_machine_breed(sm_3p)

	if P.rig_conflict(sm_breed, breed_name) then
		puppet.state_machine = template_name

		if not P.state_machine_warned then
			P.state_machine_warned = true

			trace(string.format("refused to put a %s animation state machine on a %s body (%s) - that combination is an engine crash, not a glitch",
				tostring(sm_breed), breed_name, tostring(template_name)))
		end

		return false
	end

	MachineSettings = MachineSettings or require("scripts/settings/animation/player_unit_animation_state_machine_settings")

	local settings = MachineSettings[sm_3p]
	local blend_time = settings and settings.blend_time

	if blend_time then
		Unit.set_animation_state_machine_blend_base_layer(puppet.unit, sm_3p, blend_time)
	else
		Unit.set_animation_state_machine(puppet.unit, sm_3p)
	end

	puppet.state_machine_blended = blend_time ~= nil

	puppet.state_machine = template_name
	puppet.event_limit = nil
	puppet.body_events = nil
	puppet.var_limit = nil
	puppet.aim_constraint = nil

	return true
end

function P.set_recorded_machine(eid, machine_name)
	local puppet = P.puppets[eid]

	if not puppet or not machine_name then
		return false
	end

	if not puppet.unit or not Unit_alive(puppet.unit) then
		puppet.pending_machine = machine_name

		return false
	end

	if puppet.machine == machine_name then
		return true
	end

	local sm_breed = P.state_machine_breed(machine_name)
	local breed_name = puppet.breed_name or "human"

	if P.rig_conflict(sm_breed, breed_name) then
		return false
	end

	MachineSettings = MachineSettings or require("scripts/settings/animation/player_unit_animation_state_machine_settings")

	local settings = MachineSettings[machine_name]
	local blend_time = settings and settings.blend_time

	if blend_time then
		Unit.set_animation_state_machine_blend_base_layer(puppet.unit, machine_name, blend_time)
	else
		Unit.set_animation_state_machine(puppet.unit, machine_name)
	end

	puppet.machine = machine_name
	puppet.state_machine = nil
	puppet.pending_machine = nil
	puppet.event_limit = nil
	puppet.body_events = nil
	puppet.var_limit = nil
	puppet.aim_constraint = nil
	puppet.maim_setup = nil

	return true
end

function P.link_minion_gear(puppet, gear, wielded)
	local item = type(gear) == "table" and gear.item_data
	local node_name = type(item) == "table" and rawget(item, wielded and "wielded_attach_node" or "unwielded_attach_node")
	local unit = gear and gear.unit

	if type(node_name) ~= "string" or not unit or not Unit_alive(unit) then
		return false
	end

	local index = node_index(puppet.unit, node_name)

	if not index then
		return false
	end

	World.unlink_unit(P.world, unit, rawget(item, "reset_scene_graph_on_unlink"))
	World.link_unit(P.world, unit, 1, puppet.unit, index, wielded)

	return true
end

function P.wield_minion(puppet, slot_name)
	local slots = puppet.slots

	if type(slots) ~= "table" or puppet.minion_wielded == slot_name then
		return false
	end

	local current = puppet.minion_wielded

	if current and slots[current] then
		P.link_minion_gear(puppet, slots[current], false)
	end

	puppet.minion_wielded = nil

	local gear = slots[slot_name]

	if not gear then
		return false
	end

	if P.link_minion_gear(puppet, gear, true) then
		puppet.minion_wielded = slot_name

		return true
	end

	return false
end

function P.wield(eid, slot_name, template_name)
	local puppet = P.puppets[eid]

	if not puppet or not slot_name then
		return
	end

	if puppet.etype == ETYPE.MINION then
		P.wield_minion(puppet, slot_name)

		return
	end

	puppet.wielded_slot = slot_name
	puppet.wielded_template = template_name or puppet.wielded_template

	if puppet.etype == ETYPE.PLAYER and not puppet.machine then
		P.apply_weapon_state_machine(puppet, puppet.wielded_template)
	end

	local spawner = puppet.spawner

	if not spawner then
		return
	end

	local data = spawner._character_spawn_data
	local slots = data and data.slots

	if not slots then
		return
	end

	local target = slots[slot_name]

	if not target and not WEAPON_SLOTS[slot_name] then
		return
	end

	P.show_wielded(puppet)
end

function P.show_wielded(puppet)
	local spawner = puppet.spawner
	local data = spawner and spawner._character_spawn_data
	local slots = data and data.slots

	if not slots or not puppet.wielded_slot then
		return false
	end

	local shown = puppet.visible ~= false

	for name, slot in pairs(slots) do
		if WEAPON_SLOTS[name] then
			local slot_unit = slot.unit_3p

			if slot_unit and Unit_alive(slot_unit) then
				Unit_set_unit_visibility(slot_unit, shown and name == puppet.wielded_slot, true)
			end
		end
	end

	return true
end

function P.hold_prop(prop_eid, body_unit, node)
	local puppet = P.puppets[prop_eid]
	local unit = puppet and puppet.unit

	if not unit or not Unit_alive(unit) or not body_unit or not Unit_alive(body_unit) or not P.world then
		return false
	end

	if puppet.held_by == body_unit then
		return true
	end

	if puppet.held_by then
		P.release_prop(prop_eid)
	end

	World.link_unit(P.world, unit, 1, body_unit, node, false)

	puppet.held_by = body_unit

	return true
end

function P.release_prop(prop_eid)
	local puppet = P.puppets[prop_eid]

	if not puppet or not puppet.held_by then
		return false
	end

	puppet.held_by = nil
	puppet.sx = nil

	if puppet.unit and Unit_alive(puppet.unit) and P.world then
		World.unlink_unit(P.world, puppet.unit, false)
	end

	return true
end

local function slot_units(puppet, fn)
	local spawner = puppet.spawner
	local data = spawner and spawner._character_spawn_data
	local slots = data and (data.equipment or data.slots or data.item_units)

	if type(slots) ~= "table" then
		return
	end

	for _, entry in pairs(slots) do
		if type(entry) == "table" then
			for _, key in ipairs({ "unit_3p", "unit_1p", "unit" }) do
				local unit = entry[key]

				if unit and Unit_alive(unit) then
					fn(unit)
				end
			end
		elseif entry and Unit_alive(entry) then
			fn(entry)
		end
	end
end

local OUTLINE_LAYERS = { "player_outline_general", "player_outline_general_depth" }
local Unit_set_material_layer = Unit.set_material_layer
local Unit_get_child_units = Unit.get_child_units

local function outline_walk(unit, fn, depth)
	fn(unit)

	if depth > 3 or not Unit_get_child_units then
		return
	end

	local children = Unit_get_child_units(unit)

	if not children then
		return
	end

	for i = 1, #children do
		local child = children[i]

		if child and Unit_alive(child) then
			outline_walk(child, fn, depth + 1)
		end
	end
end

local function outline_tree(unit, on, depth)
	outline_walk(unit, function(target)
		for i = 1, #OUTLINE_LAYERS do
			Unit_set_material_layer(target, OUTLINE_LAYERS[i], on)
		end
	end, depth)
end

function P.outline_unit(unit, on)
	if not unit or not Unit_alive(unit) then
		return false
	end

	outline_tree(unit, on and true or false, 0)
	Unit.set_unit_culling(unit, not on, true)

	return true
end

function P.apply_outline(puppet, on)
	if not puppet or puppet.etype ~= ETYPE.PLAYER then
		return
	end

	on = on and true or false

	if (puppet.outlined == true) == on then
		return
	end

	local unit = puppet.unit

	if not unit or not Unit_alive(unit) then
		return
	end

	puppet.outlined = on

	outline_tree(unit, on, 0)

	slot_units(puppet, function(slot_unit)
		outline_tree(slot_unit, on, 0)
	end)

	Unit.set_unit_culling(unit, not on, true)
end

P.outline_settings = nil

P.outline_table_for = {
	[ETYPE.MINION] = "MinionOutlineExtension",
	[ETYPE.COMPANION] = "CompanionOutlineExtension",
	[ETYPE.PLAYER] = "PlayerUnitOutlineExtension",
}

P.outline_table_order = { "MinionOutlineExtension", "PlayerUnitOutlineExtension", "CompanionOutlineExtension" }

function P.outline_setting(etype, name)
	if type(name) ~= "string" or name == "" then
		return nil
	end

	if not P.outline_settings then
		P.outline_settings = require("scripts/settings/outline/outline_settings")
	end

	local preferred = P.outline_table_for[etype]
	local table_of = preferred and P.outline_settings[preferred]
	local found = table_of and table_of[name]

	if found then
		return found
	end

	for i = 1, #P.outline_table_order do
		local other = P.outline_settings[P.outline_table_order[i]]
		local entry = other and other[name]

		if entry then
			return entry
		end
	end

	return nil
end

local function paint_outline(puppet, setting, on)
	local unit = puppet.unit
	local layers = setting and setting.material_layers

	if not unit or not layers or not Unit_alive(unit) then
		return
	end

	local color = on and setting.color or nil
	local color_vec = color and Vector3(color[1], color[2], color[3]) or nil

	local function paint(target)
		for i = 1, #layers do
			local layer = layers[i]

			if layer ~= "" then
				Unit_set_material_layer(target, layer, on)

				if color_vec then
					Unit.set_vector3_for_material(target, layer, "outline_color", color_vec)
				end
			end
		end
	end

	outline_walk(unit, paint, 0)

	slot_units(puppet, function(slot_unit)
		outline_walk(slot_unit, paint, 0)
	end)

	Unit.set_unit_culling(unit, not on, true)
end

function P.set_named_outline(eid, name, on)
	local puppet = P.puppets[eid]

	if not puppet then
		return false
	end

	local active = puppet.named_outlines

	if not active then
		if not on then
			return false
		end

		active = {}
		puppet.named_outlines = active
	end

	if on then
		if type(name) ~= "string" or name == "" then
			return false
		end

		active[name] = true
	elseif type(name) ~= "string" or name == "" then
		for key in pairs(active) do
			active[key] = nil
		end
	else
		active[name] = nil
	end

	local best, best_priority = nil, nil

	for key in pairs(active) do
		local setting = P.outline_setting(puppet.etype, key)

		if setting then
			local priority = setting.priority

			if type(priority) ~= "number" then
				priority = 99
			end

			if not best_priority or priority < best_priority then
				best = setting
				best_priority = priority
			end
		end
	end

	if puppet.painted_outline == best then
		return true
	end

	if puppet.painted_outline then
		paint_outline(puppet, puppet.painted_outline, false)
	end

	puppet.painted_outline = best

	if best then
		paint_outline(puppet, best, true)
	end

	if puppet.etype == ETYPE.PLAYER then
		P.apply_outline(puppet, P.outline_enabled and best == nil and puppet.visible ~= false)
	end

	return true
end

P.companion_outline_names = { own = "owned_companion", ally = "allied_companion" }

function P.is_companion_outline(name)
	return name == P.companion_outline_names.own or name == P.companion_outline_names.ally
end

P.companion_outline_breeds = {}

function P.companion_takes_outline(breed_name)
	if type(breed_name) ~= "string" then
		return false
	end

	local known = P.companion_outline_breeds[breed_name]

	if known == nil then
		local breed = require("scripts/settings/breed/breeds")[breed_name]

		known = breed ~= nil and rawget(breed, "outline_config") ~= nil
		P.companion_outline_breeds[breed_name] = known
	end

	return known
end

function P.sync_companion_outline(puppet)
	local unit = puppet.unit

	if not unit or not Unit_alive(unit) or not P.companion_takes_outline(puppet.breed_name) then
		return false
	end

	local wanted = nil

	if P.outline_enabled and puppet.visible ~= false then
		local own = puppet.owner_eid ~= nil and puppet.owner_eid == P.own_eid

		wanted = own and P.companion_outline_names.own or P.companion_outline_names.ally
	end

	if puppet.companion_outline == wanted and puppet.companion_outline_unit == unit then
		return false
	end

	if puppet.companion_outline_unit ~= unit then
		puppet.painted_outline = nil
	end

	if puppet.companion_outline and puppet.companion_outline ~= wanted then
		P.set_named_outline(puppet.eid, puppet.companion_outline, false)
	end

	puppet.companion_outline = wanted
	puppet.companion_outline_unit = unit

	if wanted then
		P.set_named_outline(puppet.eid, wanted, true)
	end

	return true
end

function P.sync_companion_outlines()
	for _, puppet in pairs(P.puppets) do
		if puppet.etype == ETYPE.COMPANION then
			P.sync_companion_outline(puppet)
		end
	end
end

function P.refresh_outlines()
	for _, puppet in pairs(P.puppets) do
		if puppet.etype == ETYPE.PLAYER then
			P.apply_outline(puppet, P.outline_enabled and puppet.visible ~= false)
		elseif puppet.etype == ETYPE.COMPANION then
			P.sync_companion_outline(puppet)
		end
	end
end

function P.set_visible(eid, visible)
	local puppet = P.puppets[eid]

	if not puppet then
		return false
	end

	local spawner = puppet.spawner or P.kennels[eid] or nil
	local resync = false

	if spawner and rawget(spawner, "_visible") ~= nil and rawget(spawner, "_visible") ~= visible then
		spawner._visible = visible
		resync = true
	end

	if not puppet.unit or not Unit_alive(puppet.unit) then
		return false
	end

	if puppet.always_hidden then
		visible = false
	end

	if puppet.visible == visible and not resync then
		return true
	end

	puppet.visible = visible

	Unit_set_unit_visibility(puppet.unit, visible, true)

	slot_units(puppet, function(unit)
		Unit_set_unit_visibility(unit, visible, true)
	end)

	if visible and puppet.etype == ETYPE.PLAYER then
		P.show_wielded(puppet)
	end

	if puppet.companion_unit and not puppet.companion_claimed and Unit_alive(puppet.companion_unit) then
		Unit_set_unit_visibility(puppet.companion_unit, false, true)
	end

	P.apply_outline(puppet, P.outline_enabled and visible)

	return true
end

function P.marker_height(eid)
	local puppet = P.puppets[eid]

	if not puppet then
		return 1.6
	end

	return puppet.eye_height or P.aim_height[puppet.breed_name or ""] or 1.6
end

function P.make_kinematic(unit)
	local actor_id = Unit.find_actor(unit, "dynamic")
	local actor = actor_id and Unit.actor(unit, actor_id)

	if not actor then
		return false
	end

	Actor.set_kinematic(actor, true)

	return true
end

function P.hide_from_queries(unit)
	if not unit then
		return
	end

	for i = 1, Unit.num_actors(unit) do
		local actor = Unit.actor(unit, i)

		if actor then
			Actor.set_scene_query_enabled(actor, false)
		end
	end
end

function P.breed_of(eid)
	local puppet = P.puppets[eid]

	return puppet and puppet.breed or nil
end

function P.unit_of(eid)
	local puppet = P.puppets[eid]

	if puppet then
		return puppet.unit
	end

	local corpse = P.corpse_unit_by_eid[eid]

	if corpse and Unit_alive(corpse) then
		return corpse
	end

	return nil
end

function P.get(eid)
	return P.puppets[eid]
end

function P.count()
	local n = 0

	for _ in pairs(P.puppets) do
		n = n + 1
	end

	return n
end

function P.clear_scene()
	for eid, puppet in pairs(P.puppets) do
		if puppet.etype ~= ETYPE.PLAYER then
			P.despawn(eid)
		end
	end

	P.waiting_props = {}
	P.clear_corpses()
end

function P.retire_unconfirmed(confirmed)
	for eid, puppet in pairs(P.puppets) do
		if puppet.etype == ETYPE.PLAYER and not confirmed[eid] then
			P.despawn(eid)
		end
	end
end

function P.clear()
	for eid in pairs(P.puppets) do
		P.despawn(eid)
	end

	for eid, spawner in pairs(P.kennels) do
		if spawner then
			P.retired[#P.retired + 1] = { spawner = spawner, at = 0 }
		end
	end

	P.kennels = {}
	P.puppets = {}
	P.profile_spawners = {}
	P.waiting_props = {}
	P.drain_retired()
	P.clear_corpses()

	if P.unit_spawner then
		P.unit_spawner:destroy()

		P.unit_spawner = nil
	end

	P.world = nil
end

return P
