---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_vanilla_hud then
	return mod.hud_studio_vanilla_hud
end

local Session = mod:core(mod.hud_studio_session, "document/session")

---@class VanillaHud
local VanillaHud = {}

---@param id string
---@return boolean
local function is_hidden(id)
	if not mod:is_enabled() then
		return false
	end
	local vanilla = Session.canvas().vanilla
	return vanilla and vanilla[id] == false or false
end

---@param id string
---@return boolean
local function off(id)
	local vanilla = Session.canvas().vanilla
	return vanilla ~= nil and vanilla[id] == false
end

---@type { wanted: fun(): boolean, install: fun() }[]
local pending = {}

---@param wanted fun(): boolean  armed when this first returns true
---@param install fun()          installs the real hook; called at most once
local function defer(wanted, install)
	pending[#pending + 1] = { wanted = wanted, install = install }
end

function VanillaHud.sync()
	for i = #pending, 1, -1 do
		if pending[i].wanted() then
			pending[i].install()
			table.remove(pending, i)
		end
	end
end

---@type table<table, boolean>
local retained_cleared = setmetatable({}, { __mode = "k" })

---@param class_name string
---@param hidden_for fun(self: table): boolean
---@param wanted fun(): boolean  armed only once this is true (see the deferred-install note)
local function wrap_draw(class_name, hidden_for, wanted)
	defer(wanted, function()
		mod:hook(class_name, "draw", function(next, self, dt, t, ui_renderer, render_settings, input_service)
			if hidden_for(self) then
				if not retained_cleared[self] and self.set_visible then
					self:set_visible(false, ui_renderer, render_settings and render_settings.force_retained_mode)
					retained_cleared[self] = true
				end
				return
			end

			if retained_cleared[self] then
				if self.set_visible then
					self:set_visible(true, ui_renderer, render_settings and render_settings.force_retained_mode)
				end
				retained_cleared[self] = nil
			end

			return next(self, dt, t, ui_renderer, render_settings, input_service)
		end)
	end)
end

local ELEMENT_CLASSES = {
	dodge_stamina = { "HudElementStamina", "HudElementDodgeCounter" },
	peril = { "HudElementOvercharge" },
	ability = { "HudElementPlayerAbilityHandler" },
	equipment = { "HudElementPlayerWeaponHandler" },
}

for id, class_names in pairs(ELEMENT_CLASSES) do
	for i = 1, #class_names do
		local toggle_id = id
		wrap_draw(class_names[i], function()
			return is_hidden(toggle_id)
		end, function()
			return off(toggle_id)
		end)
	end
end

local PANEL_SLOT_ID = {
	local_player = "player_1",
	player_1 = "player_2",
	player_2 = "player_3",
	player_3 = "player_4",
}

local PANEL_CLASSES = {
	"HudElementPersonalPlayerPanel",
	"HudElementTeamPlayerPanel",
	"HudElementPersonalPlayerPanelHub",
	"HudElementTeamPlayerPanelHub",
}

---@param panel table
---@return boolean
local function panel_hidden(panel)
	local data = panel._data
	local scenegraph_id = data and data.scenegraph_id
	local id = scenegraph_id and PANEL_SLOT_ID[scenegraph_id]
	return id ~= nil and is_hidden(id)
end

local function any_panel_off()
	for _, id in pairs(PANEL_SLOT_ID) do
		if off(id) then
			return true
		end
	end
	return false
end

for i = 1, #PANEL_CLASSES do
	wrap_draw(PANEL_CLASSES[i], panel_hidden, any_panel_off)
end

local function _hide_weapon_counter_widget(slot_widgets, slot_name)
	local widget = slot_widgets[slot_name]
	if widget then
		widget.visible = false
	end
end

defer(function()
	return off("weapon_heat") or off("force_greatsword_charge") or off("weapon_special_charges")
end, function()
	mod:hook("HudElementWeaponCounter", "_draw_widgets", function(next, self, ...)
		if is_hidden("weapon_heat") or is_hidden("force_greatsword_charge") or is_hidden("weapon_special_charges") then
			local counter_types = self._slot_weapon_counter_type
			local slot_widgets = self._slot_widgets
			if counter_types and slot_widgets then
				for slot_name, counter_type in pairs(counter_types) do
					if counter_type == "kill_charges" and is_hidden("force_greatsword_charge") then
						_hide_weapon_counter_widget(slot_widgets, slot_name)
					end
					if counter_type == "overheat_lockout" and is_hidden("weapon_heat") then
						_hide_weapon_counter_widget(slot_widgets, slot_name)
					end
					if counter_type == "cooldown_charges" and is_hidden("weapon_special_charges") then
						_hide_weapon_counter_widget(slot_widgets, slot_name)
					end
				end
			end
		end

		return next(self, ...)
	end)
end)

defer(function()
	return off("weapon_charge_up")
end, function()
	mod:hook("HudElementCrosshair", "_get_current_crosshair_type", function(next, self, ...)
		local crosshair_type = next(self, ...)

		if (crosshair_type == "charge_up" or crosshair_type == "charge_up_ads") and is_hidden("weapon_charge_up") then
			return "none"
		end

		return crosshair_type
	end)
end)

defer(function()
	return off("subtitles")
end, function()
	mod:hook("ConstantElementSubtitles", "_draw_widgets", function(next, self, ...)
		if is_hidden("subtitles") then
			return
		end
		return next(self, ...)
	end)
end)

---@type table<string, { class: string, definitions: string?, node: string, live: boolean? }>
local MOVED = {
	buffs_offset = {
		class = "HudElementPlayerBuffs",
		definitions = "scripts/ui/hud/elements/player_buffs/hud_element_player_buffs_definitions",
		node = "background",
	},
	killfeed_offset = {
		class = "HudElementCombatFeed",
		definitions = "scripts/ui/hud/elements/combat_feed/hud_element_combat_feed_definitions",
		node = "background",
	},
	objectives_offset = {
		class = "HudElementMissionObjectiveFeed",
		definitions = "scripts/ui/hud/elements/mission_objective_feed/hud_element_mission_objective_feed_definitions",
		node = "area",
	},
	objective_popup_offset = {
		class = "HudElementMissionObjectivePopup",
		definitions = "scripts/ui/hud/elements/mission_objective_popup/hud_element_mission_objective_popup_definitions",
		node = "mission_popup",
	},
	chat_offset = {
		class = "ConstantElementChat",
		node = "chat_window",
		live = true,
	},
}

---@param field string
---@return number x, number y
local function authored_offset(field)
	if not mod:is_enabled() then
		return 0, 0
	end
	local offset = Session.canvas()[field]
	if not offset then
		return 0, 0
	end
	return offset[1] or 0, offset[2] or 0
end

---@param moved { definitions: string, node: string }
---@return number[]?
local function base_position(moved)
	local ok, definitions = pcall(require, moved.definitions)
	local scenegraph = ok and definitions and definitions.scenegraph_definition
	local node = scenegraph and scenegraph[moved.node]
	local position = node and node.position
	if not position then
		return nil
	end
	return { position[1], position[2] }
end

---@param self table
---@param node string
---@param offset_x number
---@param offset_y number
local function apply_live(self, node, offset_x, offset_y)
	local position = self._ui_scenegraph[node].position
	local state = self.__hud_studio_moved
	if not state then
		state = { base = { position[1], position[2] }, applied = { 0, 0 } }
		self.__hud_studio_moved = state
	end
	local base, applied = state.base, state.applied
	for axis = 1, 2 do
		if position[axis] ~= base[axis] + applied[axis] then
			base[axis] = position[axis]
			applied[axis] = 0
		end
	end
	if applied[1] ~= offset_x or applied[2] ~= offset_y then
		self:set_scenegraph_position(node, base[1] + offset_x, base[2] + offset_y)
		applied[1], applied[2] = offset_x, offset_y
	end
end

for field, moved in pairs(MOVED) do

	---@type number[]?
	local base

	---@type table<table, number[]>
	local applied_offset = setmetatable({}, { __mode = "k" })

	defer(function()
		local offset = Session.canvas()[field]
		return offset ~= nil and ((offset[1] or 0) ~= 0 or (offset[2] or 0) ~= 0)
	end, function()
		mod:hook(moved.class, "update", function(next, self, ...)
			if moved.live then
				local offset_x, offset_y = authored_offset(field)
				apply_live(self, moved.node, offset_x, offset_y)
				return next(self, ...)
			end

			base = base or base_position(moved)
			if not base then
				return next(self, ...)
			end

			local offset_x, offset_y = authored_offset(field)
			local applied = applied_offset[self]
			if not applied or applied[1] ~= offset_x or applied[2] ~= offset_y then
				self:set_scenegraph_position(moved.node, base[1] + offset_x, base[2] + offset_y)
				applied_offset[self] = { offset_x, offset_y }
			end

			return next(self, ...)
		end)
	end)
end

VanillaHud.sync()

mod.hud_studio_vanilla_hud = VanillaHud

return VanillaHud
