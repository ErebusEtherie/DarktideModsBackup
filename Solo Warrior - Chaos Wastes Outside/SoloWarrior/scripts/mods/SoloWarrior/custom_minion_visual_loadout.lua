local mod = get_mod("SoloWarrior")

local handlers_by_breed = {}
local handlers_by_unit = setmetatable({}, { __mode = "k" })

mod._register_custom_minion_visual_loadout = function(breed_name, callbacks)
	assert(type(breed_name) == "string" and type(callbacks) == "table")
	local registered = handlers_by_breed[breed_name] or {}
	for name, callback in pairs(callbacks) do registered[name] = callback end
	handlers_by_breed[breed_name] = registered
end

local function hook_loadout_extension(LoadoutExtension)
	if LoadoutExtension._solo_warrior_custom_minion_visual_loadout_hooked then return end
	LoadoutExtension._solo_warrior_custom_minion_visual_loadout_hooked = true

	mod:hook(LoadoutExtension, "init", function(func, self, extension_init_context, unit, extension_init_data, ...)
		local breed = extension_init_data and extension_init_data.breed
		local callbacks = breed and handlers_by_breed[breed.name]
		local tracked = callbacks and callbacks.before_init and callbacks.before_init(unit, extension_init_data)
		if tracked then handlers_by_unit[unit] = callbacks end

		local results = { pcall(func, self, extension_init_context, unit, extension_init_data, ...) }
		if not results[1] then
			if tracked then
				handlers_by_unit[unit] = nil
				if callbacks.init_failed then callbacks.init_failed(unit) end
			end
			error(results[2], 0)
		end
		if tracked and callbacks.after_init then callbacks.after_init(self, unit) end
		return unpack(results, 2)
	end)

	if type(LoadoutExtension.extensions_ready) == "function" then
		mod:hook(LoadoutExtension, "extensions_ready", function(func, self, world, unit, ...)
			local results = { func(self, world, unit, ...) }
			local callbacks = self and handlers_by_unit[self._unit]
			if callbacks and callbacks.after_extensions_ready then
				callbacks.after_extensions_ready(self, unit or self._unit)
			end
			return unpack(results)
		end)
	end

	for _, method_name in ipairs({ "_wield_slot", "_unwield_slot" }) do
		if type(LoadoutExtension[method_name]) == "function" then
			mod:hook(LoadoutExtension, method_name, function(func, self, slot_name, ...)
				local results = { func(self, slot_name, ...) }
				local callbacks = self and handlers_by_unit[self._unit]
				if callbacks and callbacks.after_slot_change then
					callbacks.after_slot_change(self, slot_name)
				end
				return unpack(results)
			end)
		end
	end

end

local function hook_minion_visual_loadout(MinionVisualLoadout)
	if MinionVisualLoadout._solo_warrior_custom_minion_visual_loadout_hooked then return end
	MinionVisualLoadout._solo_warrior_custom_minion_visual_loadout_hooked = true
	mod:hook(MinionVisualLoadout, "create_visual_loadout_slot_entry", function(func, unit, lod_group,
		lod_shadow_group, world, item_slot_data, random_seed, item_definitions, ...)
		local callbacks = handlers_by_unit[unit]
		local safe_definitions = item_definitions
		if callbacks and callbacks.before_visual_slot_entry then
			safe_definitions = callbacks.before_visual_slot_entry(unit, item_slot_data, safe_definitions) or safe_definitions
		end
		local results = { func(unit, lod_group, lod_shadow_group, world, item_slot_data,
			random_seed, safe_definitions, ...) }
		if callbacks and callbacks.after_visual_slot_entry then
			callbacks.after_visual_slot_entry(unit, results[1], item_slot_data)
		end
		return unpack(results)
	end)
end

local function hook_visual_loadout_customization(Customization)
	if Customization._solo_warrior_custom_minion_visual_loadout_hooked then return end
	Customization._solo_warrior_custom_minion_visual_loadout_hooked = true
	mod:hook(Customization, "spawn_base_unit", function(func, item_data, attach_settings, parent_unit, ...)
		local character_unit = attach_settings and attach_settings.character_unit
		local callbacks = character_unit and handlers_by_unit[character_unit]
		local restore_spawn_settings = callbacks and callbacks.before_base_item_spawn
			and callbacks.before_base_item_spawn(character_unit, item_data, attach_settings)
		local ok, unit, bind_pose
		local prologue_wrapper = mod._solo_warrior_spawn_base_unit_wrapper
		if prologue_wrapper then
			ok, unit, bind_pose = pcall(prologue_wrapper, func, item_data, attach_settings, parent_unit, ...)
		else
			ok, unit, bind_pose = pcall(func, item_data, attach_settings, parent_unit, ...)
		end
		if restore_spawn_settings then
			local restore_ok, restore_error = pcall(restore_spawn_settings)
			if not restore_ok and not mod._custom_visual_pose_restore_warning then
				mod._custom_visual_pose_restore_warning = true
				mod:warning("Could not restore temporary custom visual spawn pose: " .. tostring(restore_error))
			end
		end
		if not ok then error(unit, 0) end
		if callbacks and callbacks.after_base_item_spawn then
			callbacks.after_base_item_spawn(character_unit, item_data, unit)
		end
		return unit, bind_pose
	end)
end

local LOADOUT_EXTENSION_PATH = "scripts/extension_systems/visual_loadout/minion_visual_loadout_extension"
mod:hook_require(LOADOUT_EXTENSION_PATH, hook_loadout_extension)
local ok, LoadoutExtension = pcall(require, LOADOUT_EXTENSION_PATH)
if ok and LoadoutExtension then hook_loadout_extension(LoadoutExtension) end

local VISUAL_LOADOUT_PATH = "scripts/utilities/minion_visual_loadout"
mod:hook_require(VISUAL_LOADOUT_PATH, hook_minion_visual_loadout)
local visual_ok, MinionVisualLoadout = pcall(require, VISUAL_LOADOUT_PATH)
if visual_ok and MinionVisualLoadout then hook_minion_visual_loadout(MinionVisualLoadout) end

local CUSTOMIZATION_PATH = "scripts/extension_systems/visual_loadout/utilities/visual_loadout_customization"
mod:hook_require(CUSTOMIZATION_PATH, hook_visual_loadout_customization)
local customization_ok, Customization = pcall(require, CUSTOMIZATION_PATH)
if customization_ok and Customization then hook_visual_loadout_customization(Customization) end

return mod._register_custom_minion_visual_loadout
