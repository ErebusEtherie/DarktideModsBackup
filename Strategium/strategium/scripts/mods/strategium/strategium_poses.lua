local mod = get_mod("strategium")

--[[
	Poses: how each operative stands on character select, set per operative
	(by character id) on Customise's Operative tab.

	  (none)     the game's: whoever spawns them decides (the game's idle on
	             character select, or Enhanced Character Selection's pose)
	  melee      holding their melee or ranged weapon, the way the mission
	  ranged     lobby shows them (LobbyView: the archetype's inventory state
	             machine, the weapon's own idle event, its slot wielded)
	  equipped   the end-of-round pose equipped in their Inventory
	             (loadout.slot_animation_end_of_round), as the post-game
	             screen shows it (EndView)
	  <item>     an end-of-round pose they own, by its item's name

	An end-of-round pose goes into a copy of the operative's loadout before
	they spawn, its prop with it, so the profile loader loads their
	animations (the post-game screen and the inventory's preview do the
	same); the spawner then plays its state machine, its events and its
	companion's pose, and wields its prop. Character select hides weapons
	(MainMenuBackgroundViewSettings.ignored_slots), so a pose's weapon or prop
	slot is shown for it.

	It happens in UIProfileSpawner itself, for any spawner in character
	select's world: the game's one, and Enhanced Character Selection's (one
	per operative, each given its own animation and wielded slot as it
	loads). That mod's animation and slot give way to the pose where the
	spawner actually spawns (_spawn_character_profile), so the pose wins
	whoever asked last. A pose picked in Customise shows at once: the
	operative's spawners spawn them again from how they last did.

	Which poses an operative owns comes from the backend (the gear service,
	as the inventory asks it), once per operative per visit to character
	select.
--]]

local MasterItems = require("scripts/backend/master_items")

local Poses = {}

local END_OF_ROUND = "slot_animation_end_of_round"
local WEAPONS = {
	melee = "slot_primary",
	ranged = "slot_secondary",
}

Poses.WEAPONS = WEAPONS

-- ------------------------------------------------------------------ the setting

-- Character id -> pose, kept here (DMF copies a table setting on every
-- read) and saved whole on a change.
local chosen

local function poses()
	if not chosen then
		local saved = mod:get("poses")

		chosen = type(saved) == "table" and saved or {}
	end

	return chosen
end

Poses.get = function (character_id)
	return character_id and poses()[character_id] or nil
end

Poses.set = function (character_id, pose)
	if not character_id then
		return
	end

	local all = poses()

	all[character_id] = pose ~= "game" and pose or nil

	mod:set("poses", all)
	Poses.respawn(character_id)
end

-- ------------------------------------------------------------------ owned poses

-- Character id -> { visit = the background view asked in, items = { item,
-- ... } (nil while the backend is asked) }: asked again on the next visit
-- to character select, so a pose bought since shows.
local owned = {}

Poses.owned_cache = owned

local function fits(item, profile)
	local archetype = profile.archetype

	if item.archetypes and not table.contains(item.archetypes, archetype.name) then
		return false
	end

	if item.breeds and not table.contains(item.breeds, archetype.breed) then
		return false
	end

	return true
end

local function name_of(item)
	local key = item and item.display_name

	if type(key) ~= "string" or key == "" then
		return item and item.name or "?"
	end

	return Localize(key)
end

Poses.name_of = name_of

-- The end-of-round poses this operative owns (the ones always owned too),
-- by name; nil while the backend is asked.
Poses.owned = function (profile)
	local character_id = profile and profile.character_id

	if not character_id then
		return {}
	end

	local ui = Managers.ui
	local visit = ui and ui:view_instance("main_menu_background_view") or false
	local entry = owned[character_id]

	if entry and entry.visit == visit then
		return entry.items
	end

	entry = {
		visit = visit,
	}
	owned[character_id] = entry

	local gear = Managers.data_service and Managers.data_service.gear

	if not gear then
		entry.items = {}

		return entry.items
	end

	local function sorted(found)
		local items = {}

		for _, item in pairs(found) do
			if item.state_machine and item.animation_event and fits(item, profile) then
				items[#items + 1] = item
			end
		end

		table.sort(items, function (a, b)
			return name_of(a) < name_of(b)
		end)

		return items
	end

	local ok, promise = pcall(gear.fetch_inventory, gear, character_id, {
		END_OF_ROUND,
	})

	if not ok or not promise then
		entry.items = {}

		return entry.items
	end

	promise:next(function (items)
		local found = {}

		for _, item in pairs(items or {}) do
			if item.name then
				found[item.name] = MasterItems.get_item(item.name) or item
			end
		end

		for name, item in pairs(MasterItems.get_cached() or {}) do
			if item.always_owned and item.slots and table.contains(item.slots, END_OF_ROUND) then
				found[name] = item
			end
		end

		entry.items = sorted(found)
	end):catch(function ()
		entry.items = {}
	end)

	return entry.items
end

-- ------------------------------------------------------------------ the choices

-- An operative's choices, in order: the game's, their two weapons (if they
-- carry them), their equipped pose (if any), and every pose they own.
Poses.choices = function (profile)
	local list = {
		"game",
	}
	local loadout = profile and profile.loadout or {}

	if loadout.slot_primary then
		list[#list + 1] = "melee"
	end

	if loadout.slot_secondary then
		list[#list + 1] = "ranged"
	end

	if loadout[END_OF_ROUND] then
		list[#list + 1] = "equipped"
	end

	for _, item in ipairs(Poses.owned(profile) or {}) do
		list[#list + 1] = item.name
	end

	return list
end

-- What a choice is called: the game's, a weapon, the equipped one, or the
-- pose's own name.
Poses.choice_name = function (pose)
	if pose == nil or pose == "game" or pose == "melee" or pose == "ranged" or pose == "equipped" then
		return mod:localize("value_pose_" .. (pose or "game"))
	end

	return name_of(MasterItems.get_item(pose) or {
		name = pose,
	})
end

-- ------------------------------------------------------------------ the plan

-- What a pose asks of the spawner for this operative, or nil (the game's,
-- or a pose they can't take: no such weapon, no pose equipped, an item
-- that isn't a pose).
local function plan(profile, pose)
	local archetype = profile.archetype
	local loadout = profile.loadout

	if not archetype or not loadout then
		return nil
	end

	local weapon_slot = WEAPONS[pose]

	if weapon_slot then
		local weapon = loadout[weapon_slot]

		if not weapon or not archetype.inventory_state_machine then
			return nil
		end

		return {
			profile = profile,
			state_machine = archetype.inventory_state_machine,
			animation_event = weapon.inventory_animation_event or "inventory_idle_default",
			show = {
				[weapon_slot] = true,
			},
			wield = weapon_slot,
		}
	end

	local item

	if pose == "equipped" then
		item = loadout[END_OF_ROUND]
	else
		item = MasterItems.get_item(pose)
	end

	if not item or not item.state_machine or not item.animation_event then
		return nil
	end

	-- (a copy of the operative carries the pose and its prop, so the
	-- profile loader loads their animations)
	local copy = table.clone_instance(profile)

	copy.loadout[END_OF_ROUND] = item

	local companion_state_machine = item.companion_state_machine
	local companion_event = item.companion_animation_event
	local result = {
		profile = copy,
		state_machine = item.state_machine,
		animation_event = item.animation_event,
		face_animation_event = item.face_animation_event ~= "" and item.face_animation_event or nil,
		companion_state_machine = companion_state_machine ~= "" and companion_state_machine or nil,
		companion_animation_event = companion_event ~= "" and companion_event or nil,
		show = {},
	}
	local prop_name = item.prop_item
	local prop = prop_name and prop_name ~= "" and MasterItems.get_item(prop_name)
	local prop_slot = prop and prop.slots and prop.slots[1]

	if prop_slot then
		copy.loadout[prop_slot] = prop
		result.show[prop_slot] = true
		result.wield = prop_slot
	end

	return result
end

Poses.plan = plan

-- ------------------------------------------------------------------ the spawners

local function in_character_select(spawner)
	local ui = Managers.ui
	local view = ui and ui:view_instance("main_menu_background_view")
	local world_spawner = view and view._world_spawner
	local world = world_spawner and world_spawner:world()

	return world ~= nil and spawner._world == world
end

Poses.in_character_select = in_character_select

-- A spawner in character select's world and how it last spawned its
-- operative (its vectors boxed: the spawn's own expire with the frame).
local spawned = setmetatable({}, {
	__mode = "k",
})

Poses.spawned = spawned

local function boxed_companion(data)
	if type(data) ~= "table" then
		return nil
	end

	local copy = {}

	for key, value in pairs(data) do
		copy[key] = value
	end

	copy.position = data.position and Vector3Box(data.position)
	copy.rotation = data.rotation and QuaternionBox(data.rotation)

	return copy
end

local function unboxed_companion(data)
	if not data then
		return nil
	end

	local copy = {}

	for key, value in pairs(data) do
		copy[key] = value
	end

	copy.position = data.position and data.position:unbox()
	copy.rotation = data.rotation and data.rotation:unbox()

	return copy
end

-- The companion as the pose has it, if it has one.
local function companion_for(data, pose)
	if not pose.companion_state_machine then
		return data
	end

	local copy = {}

	for key, value in pairs(type(data) == "table" and data or {}) do
		copy[key] = value
	end

	copy.state_machine = pose.companion_state_machine
	copy.animation_event = pose.companion_animation_event

	return copy
end

local function spawn_with_pose(func, self, profile, position, rotation, scale_or_nil, state_machine_or_nil, animation_event_or_nil, face_state_machine_key_or_nil, face_animation_event_or_nil, force_highest_mip_or_nil, disable_hair_state_machine_or_nil, optional_unit_3p, optional_ignore_state_machine, companion_data_or_nil)
	local here = profile and in_character_select(self)

	if here then
		spawned[self] = {
			profile = profile,
			position = position and Vector3Box(position),
			rotation = rotation and QuaternionBox(rotation),
			scale = scale_or_nil and Vector3Box(scale_or_nil),
			state_machine = state_machine_or_nil,
			animation_event = animation_event_or_nil,
			face_key = face_state_machine_key_or_nil,
			face_event = face_animation_event_or_nil,
			mip = force_highest_mip_or_nil,
			hair = disable_hair_state_machine_or_nil,
			ignore_state_machine = optional_ignore_state_machine,
			companion = boxed_companion(companion_data_or_nil),
			-- (the slots the spawner hid, as its owner asked: a pose shows some)
			ignored = table.clone(self._ignored_slots),
		}
	end

	local wanted = here and mod:is_enabled() and Poses.get(profile.character_id)
	local ok, pose = false, nil

	if wanted then
		ok, pose = pcall(plan, profile, wanted)
	end

	if not ok or not pose then
		self._strategium_pose = nil

		return func(self, profile, position, rotation, scale_or_nil, state_machine_or_nil, animation_event_or_nil, face_state_machine_key_or_nil, face_animation_event_or_nil, force_highest_mip_or_nil, disable_hair_state_machine_or_nil, optional_unit_3p, optional_ignore_state_machine, companion_data_or_nil)
	end

	-- (the rest is put on as they spawn: spawn_character)
	self._strategium_pose = pose

	func(self, pose.profile, position, rotation, scale_or_nil, pose.state_machine, pose.animation_event, face_state_machine_key_or_nil, pose.face_animation_event or face_animation_event_or_nil, force_highest_mip_or_nil, disable_hair_state_machine_or_nil, optional_unit_3p, optional_ignore_state_machine, companion_for(companion_data_or_nil, pose))
end

-- Where the spawner actually spawns: whatever was asked of it while the
-- operative loaded (another mod's animation, its wielded slot, the slots
-- its owner hid) gives way to the pose. (The spawner plays the animation
-- it's given here over any it was asked for earlier.)
local function spawn_character(func, self, profile, profile_loader, position, rotation, scale, state_machine, animation_event, face_state_machine_key, face_animation_event, force_highest_mip, disable_hair_state_machine, optional_unit_3p, optional_ignore_state_machine, companion_data)
	local pose = self._strategium_pose

	if pose then
		state_machine = pose.state_machine
		animation_event = pose.animation_event
		face_animation_event = pose.face_animation_event or face_animation_event
		self._request_wield_slot_id = pose.wield

		for slot_id in pairs(pose.show) do
			self._ignored_slots[slot_id] = nil
		end
	end

	return func(self, profile, profile_loader, position, rotation, scale, state_machine, animation_event, face_state_machine_key, face_animation_event, force_highest_mip, disable_hair_state_machine, optional_unit_3p, optional_ignore_state_machine, companion_data)
end

-- An operative's spawners spawn them again, as they last did: a pose
-- picked shows at once (they stay as they are until the new one's in).
-- Where they stand now, though: Enhanced Character Selection slides its row
-- about as the pick changes, and wouldn't move them back (to it they're
-- there already); their companion moves the same way.
Poses.respawn = function (character_id)
	for spawner, last in pairs(spawned) do
		if last.profile.character_id == character_id then
			local position = last.position and last.position:unbox()
			local companion = unboxed_companion(last.companion)
			local standing = spawner._character_spawn_data
			local unit = standing and standing.unit_3p

			if position and unit and Unit.alive(unit) then
				local now = Unit.world_position(unit, 1)

				if companion and companion.position then
					companion.position = companion.position + (now - position)
				end

				position = now
			end

			spawner._ignored_slots = table.clone(last.ignored)

			pcall(spawner.spawn_profile, spawner, last.profile, position, last.rotation and last.rotation:unbox(), last.scale and last.scale:unbox(), last.state_machine, last.animation_event, last.face_key, last.face_event, last.mip, last.hair, nil, last.ignore_state_machine, companion)
		end
	end
end

-- The operative picked in the list (the one Customise poses).
Poses.selected_profile = function ()
	local ui = Managers.ui
	local menu = ui and ui:view_instance("main_menu_view")
	local widgets = menu and menu._character_list_widgets
	local widget = widgets and widgets[menu._selected_character_list_index or 1]
	local content = widget and widget.content

	return content and content.profile or nil
end

Poses.install = function ()
	mod:hook(CLASS.UIProfileSpawner, "spawn_profile", spawn_with_pose)
	mod:hook(CLASS.UIProfileSpawner, "_spawn_character_profile", spawn_character)

	mod:hook_safe(CLASS.UIProfileSpawner, "destroy", function (self)
		spawned[self] = nil
	end)
end

return Poses
