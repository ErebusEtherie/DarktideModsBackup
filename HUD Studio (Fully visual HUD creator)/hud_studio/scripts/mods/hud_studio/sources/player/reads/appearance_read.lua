---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_appearance_read then
	return mod.hud_studio_player_appearance_read
end

local Player = mod.dl.player
local Gameplay = mod.dl.gameplay

local CompositeMaterial = mod:core(mod.hud_studio_composite_material, "blocks/composite_material")

local unit_alive = Unit.alive
local type, pcall, pairs = type, pcall, pairs
local player_profile, player_is_disabled = Player.profile, Player.is_disabled
local gameplay_is_social_space = Gameplay.is_social_space
local composite_material_release = CompositeMaterial.release
local now = mod.dl.time.now
local Managers = _G.Managers

local FRAME_BASE_MATERIAL = "content/ui/materials/base/ui_portrait_frame_base"

local FRAME_EMPTY_BASE_MATERIAL = "content/ui/materials/base/ui_portrait_frame_base_no_render"

local PORTRAIT_BASE_MATERIAL = "content/ui/materials/base/ui_portrait_base"
local INSIGNIA_BASE_MATERIAL = "content/ui/materials/nameplates/insignias/default"
local INSIGNIA_TEXTURE_SLOT = "texture_map"
local FRAME_TEXTURE_SLOT = "portrait_frame_texture"

local STATE_SETTLE_SECONDS = 3

local SHADOW_DESATURATION = 1
local SHADOW_INTENSITY = 0.25

local DEMAND_TIMEOUT = 5

---@class AppearanceRead
local Appearance = {}

---@param player DL_PlayerObject | nil
---@param slot_name string
---@return table|nil
local function loadout_item(player, slot_name)
	local profile = player and player_profile(player) or nil
	local loadout = type(profile) == "table" and profile.loadout or nil
	return type(loadout) == "table" and loadout[slot_name] or nil
end

---@param item table|nil
---@param base_material string
---@param texture_slot string
---@return string|table|nil
local function item_material(item, base_material, texture_slot)
	if type(item) ~= "table" then
		return nil
	end

	local icon_material = item.icon_material
	if type(icon_material) == "string" and icon_material ~= "" then
		return icon_material
	end

	local icon = item.icon
	if type(icon) ~= "string" or icon == "" then
		return nil
	end

	return { material = base_material, values = { [texture_slot] = icon } }
end

---@param item table|nil
---@return string|table|nil
local function frame_empty_material(item)
	local material = item_material(item, FRAME_EMPTY_BASE_MATERIAL, FRAME_TEXTURE_SLOT)
	if type(material) == "table" then
		material.values.use_placeholder_texture = 0
		return material
	end
	if type(material) == "string" then
		return { material = material, values = { use_placeholder_texture = 0 } }
	end
	return nil
end

---@param previous table|nil
---@param current table|nil
---@return boolean
local function frame_values_changed(previous, current)
	previous, current = previous or {}, current or {}
	for slot, value in pairs(current) do
		if previous[slot] ~= value then
			return true
		end
	end
	for slot in pairs(previous) do
		if current[slot] == nil then
			return true
		end
	end
	return false
end

---@param previous string|table|nil
---@param current string|table|nil
---@return string|table|nil
local function stable_material(previous, current)
	if type(previous) ~= "table" or type(current) ~= "table" then

		composite_material_release(previous)
		return current
	end
	if previous.material ~= current.material or frame_values_changed(previous.values, current.values) then
		composite_material_release(previous)
		return current
	end
	return previous
end

---@param state table
---@param key string
local function release_icon(state, key)
	local hold = state[key]
	if not hold then
		return
	end
	state[key] = nil
	local ui_manager = Managers and Managers.ui or nil
	if hold.load_id and ui_manager then
		pcall(ui_manager.unload_item_icon, ui_manager, hold.load_id)
	end
end

---@param state table
---@param key string   which hold on `state` (one per cosmetic slot)
---@param item table|nil
---@return boolean
local function icon_ready(state, key, item)
	local gear_id = type(item) == "table" and (item.gear_id or item.name) or nil
	local hold = state[key]
	if hold and hold.gear_id == gear_id then
		return hold.loaded
	end
	release_icon(state, key)
	local ui_manager = Managers and Managers.ui or nil
	if not gear_id or not ui_manager then
		return false
	end
	hold = { gear_id = gear_id, loaded = false }
	state[key] = hold
	local ok, load_id = pcall(ui_manager.load_item_icon, ui_manager, item, function()
		hold.loaded = true
	end)
	if ok then
		hold.load_id = load_id
	end
	return hold.loaded
end

---@type number|nil
local settled_at = nil

---@return boolean
local function settling()
	if not settled_at then
		return false
	end
	if now() >= settled_at then
		settled_at = nil
		return false
	end
	return true
end

---@param state table
local function release_descriptors(state)
	composite_material_release(state.descriptor)
	composite_material_release(state.descriptor_unframed)
	composite_material_release(state.descriptor_untinted)
	composite_material_release(state.descriptor_unframed_untinted)
	state.descriptor, state.descriptor_unframed = nil, nil
	state.descriptor_untinted, state.descriptor_unframed_untinted = nil, nil
end

---@param state table
local function release_portrait(state)
	if state.load_id then
		local ui_manager = Managers and Managers.ui or nil
		if ui_manager then
			pcall(ui_manager.unload_profile_portrait, ui_manager, state.load_id)
		end
		state.load_id = nil
	end
	state.character_id = nil

	release_descriptors(state)
	state.render = nil
end

---@param state table
local function rebuild_descriptor(state)

	release_descriptors(state)
	if not state.render then
		return
	end
	local base = state.frame_material or FRAME_BASE_MATERIAL
	local values = {}

	for slot, value in pairs(state.frame_values or {}) do
		values[slot] = value
	end
	for slot, value in pairs(state.render) do
		values[slot] = value
	end

	if state.shadowed then
		values.desaturation = SHADOW_DESATURATION
		values.intensity = SHADOW_INTENSITY
	end
	state.descriptor = { material = base, values = values }

	local unframed_values = {}
	for slot, value in pairs(state.render) do
		unframed_values[slot] = value
	end
	if state.shadowed then
		unframed_values.desaturation = SHADOW_DESATURATION
		unframed_values.intensity = SHADOW_INTENSITY
	end
	state.descriptor_unframed = { material = PORTRAIT_BASE_MATERIAL, values = unframed_values }

	if state.shadowed then
		local plain, plain_unframed = {}, {}
		for slot, value in pairs(values) do
			plain[slot] = value
		end
		for slot, value in pairs(unframed_values) do
			plain_unframed[slot] = value
		end
		plain.desaturation, plain.intensity = nil, nil
		plain_unframed.desaturation, plain_unframed.intensity = nil, nil
		state.descriptor_untinted = { material = base, values = plain }
		state.descriptor_unframed_untinted = { material = PORTRAIT_BASE_MATERIAL, values = plain_unframed }
	end
end

---@param state table
---@param profile table
local function request_portrait(state, profile)
	local ui_manager = Managers and Managers.ui or nil
	if not ui_manager then
		return
	end

	state.character_id = profile.character_id

	local function on_unload()

		release_descriptors(state)
	end

	local function on_load(grid_index, rows, columns, render_target)
		state.render = {
			texture_icon = render_target,
			rows = rows,
			columns = columns,

			grid_index = (grid_index or 1) - 1,

			use_placeholder_texture = 0,
		}
		rebuild_descriptor(state)
	end

	local ok, load_id = pcall(ui_manager.load_profile_portrait, ui_manager, profile, on_load, nil, on_unload)
	if ok then
		state.load_id = load_id
	end
end

---@param state table        the slot's state, see fields/profile/appearance
---@param unframed boolean   serve the frame-less descriptor instead of the framed one
---@param untinted boolean   never greyed out while the player is dead / disabled (Tint When Dead: No)
---@return table|nil
function Appearance.portrait(state, unframed, untinted)

	if settling() then
		return nil
	end

	state.demanded_at = now()

	local player_profile = state.profile
	if type(player_profile) ~= "table" then
		return nil
	end

	if not state.load_id or state.character_id ~= player_profile.character_id then
		release_portrait(state)
		request_portrait(state, player_profile)
	end

	if unframed then

		return untinted and state.descriptor_unframed_untinted or state.descriptor_unframed
	end

	if untinted and state.descriptor_untinted then
		return state.descriptor_untinted
	end
	if state.descriptor then
		return state.descriptor
	end

	return state.portrait_frame
end

---@param state table
local function sweep_demand(state)
	if not state.load_id then
		return
	end
	if not state.demanded_at or now() - state.demanded_at >= DEMAND_TIMEOUT then
		release_portrait(state)
	end
end

---@param state table
function Appearance.release(state)
	release_portrait(state)
	state.insignia = stable_material(state.insignia, nil)
	state.portrait_frame = stable_material(state.portrait_frame, nil)
	state.frame_material, state.frame_values = nil, nil
	state.profile, state.demanded_at, state.shadowed = nil, nil, nil
	release_icon(state, "insignia_hold")
	release_icon(state, "frame_hold")
end

function Appearance.settle()
	settled_at = now() + STATE_SETTLE_SECONDS
end

---@param state table                      see fields/profile/appearance
---@param player DL_PlayerObject | nil     slot occupant, or nil when the slot is empty
---@param unit Unit | nil                  the player's live unit, or nil when dead/absent
---@return string|table|nil insignia
---@return string|table|nil portrait_frame
function Appearance.read(state, player, unit)
	if settling() then

		Appearance.release(state)
		return nil, nil
	end

	local shadowed = player ~= nil
			and not gameplay_is_social_space()
			and (unit == nil or not unit_alive(unit) or player_is_disabled(unit))
		or false
	if state.shadowed ~= shadowed then
		state.shadowed = shadowed
		rebuild_descriptor(state)
	end

	local frame_item = loadout_item(player, "slot_portrait_frame")
	if not icon_ready(state, "frame_hold", frame_item) then
		frame_item = nil
	end
	local insignia_item = loadout_item(player, "slot_insignia")
	if not icon_ready(state, "insignia_hold", insignia_item) then
		insignia_item = nil
	end

	local insignia = item_material(insignia_item, INSIGNIA_BASE_MATERIAL, INSIGNIA_TEXTURE_SLOT)
	state.insignia = stable_material(state.insignia, insignia)

	state.portrait_frame = stable_material(state.portrait_frame, frame_empty_material(frame_item))

	local frame_material = item_material(frame_item, FRAME_BASE_MATERIAL, FRAME_TEXTURE_SLOT)
	local portrait_base, portrait_frame_values = FRAME_BASE_MATERIAL, nil
	if type(frame_material) == "string" then
		portrait_base = frame_material
	elseif type(frame_material) == "table" then

		portrait_base = frame_material.material
		portrait_frame_values = frame_material.values
	end

	if state.frame_material ~= portrait_base or frame_values_changed(state.frame_values, portrait_frame_values) then
		state.frame_material = portrait_base
		state.frame_values = portrait_frame_values

		rebuild_descriptor(state)
	end

	state.profile = player and player_profile(player) or nil

	if not state.profile then

		release_portrait(state)
		return state.insignia, state.portrait_frame
	end

	sweep_demand(state)
	return state.insignia, state.portrait_frame
end

mod.hud_studio_player_appearance_read = Appearance
return Appearance
