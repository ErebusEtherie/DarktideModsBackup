local mod = get_mod("realms_loadout")
if mod._stimm_workspace_class then return mod._stimm_workspace_class end
require("scripts/ui/views/broker_stimm_builder_view/broker_stimm_builder_view")
local NodeBase = require("scripts/ui/views/node_builder_view_base/node_builder_view_base")
local PlayerAbilities = require("scripts/settings/ability/player_abilities/player_abilities")
local TalentView = mod:io_dofile("realms_loadout/scripts/mods/realms_loadout/talents/workspace_talent_view")
local definitions = table.clone_instance(require("scripts/ui/views/broker_stimm_builder_view/broker_stimm_builder_view_definitions"))
local View = class("RealmsLoadoutStimmView", "BrokerStimmBuilderView")
mod._stimm_workspace_class = View
View._workspace_definitions = definitions
View._rl_nodes_field = "specialization_nodes"
View.init = TalentView.init
View.on_exit = TalentView.on_exit
View.replace_selected_nodes = TalentView.replace_selected_nodes
View._add_node_point_on_widget = TalentView._add_node_point_on_widget
View._remove_node_point_on_widget = TalentView._remove_node_point_on_widget
View.clear_node_points = TalentView.clear_node_points
View.event_on_profile_preset_changed = TalentView.event_on_profile_preset_changed

function View:on_enter()
  self._definitions.scenegraph_definition.layout_background.horizontal_alignment = "center"
  self._talent_hover_data = {}
  NodeBase.on_enter(self)
  self:replace_selected_nodes(self._context.current_profile_equipped_talents)
  self._all_nodes_cost_one = false
  local Overlay = require("scripts/ui/view_elements/view_element_tutorial_overlay/view_element_tutorial_overlay")
  self._tutorial_overlay = self:_add_element(Overlay, "tutorial_overlay", 200, {})
end

View._update_center_progress = function (self, dt, t)
	local max_points = self._rl_editor_cap or 0
	local spent_points = self._rl_spent_points or 0
	local available_points = max_points - spent_points
	local target_fill = max_points == 0 and 0 or available_points / max_points
	local start_node = self:start_node()
	local content = start_node.content

	content.velocity = content.velocity or 0

	local current_fill = content.current_fill or target_fill
	local diff = target_fill - current_fill

	if diff ~= 0 or not content.current_fill then
		local target_velocity = math.remap(0, 1, 0.01, 10, math.abs(diff)) * math.sign(diff)
		local dt_multiplier = math.abs(target_velocity) < math.abs(content.velocity) and 40 or 2

		content.velocity = math.lerp(content.velocity, target_velocity, dt * dt_multiplier)

		local step = content.velocity * dt

		if math.abs(step) > math.abs(diff) then
			current_fill = target_fill
		else
			current_fill = current_fill + step
		end

		current_fill = math.clamp01(current_fill)
		content.current_fill = current_fill
		start_node.style.center_texture.material_values.fill_amount = math.remap(0, 1, 0.21, 0.76, current_fill)

		local player = self._preview_player

		if player then
			local widgets_by_name = self._widgets_by_name
			local profile = player:profile()

			widgets_by_name.summary_header.content.viscocity_text = string.format("%s%%", math.round((1 - content.current_fill) * 100))

			local syringe_ability = PlayerAbilities.broker_ability_syringe
			local lerp_cooldown = syringe_ability.cooldown
			local temp_profile = self._temp_profile or {}

			self._temp_profile = temp_profile
			temp_profile.selected_nodes = self._node_widget_tiers
			temp_profile.archetype = profile.archetype
			temp_profile.expertise_points = max_points

			local cooldown = syringe_ability.resource_cost_per_charge_lerp_func(self._temp_profile, lerp_cooldown.min, lerp_cooldown.max, 1 - current_fill)

			widgets_by_name.summary_header.content.cooldown_text = string.format("%ss", cooldown)
		end
	end

	local outer_fill_anim_time = 1
	local should_have_fill = spent_points > 0

	content.outer_filled = content.outer_filled or should_have_fill and 1 or 0

	local outer_from = should_have_fill and 0 or 1
	local outer_to = outer_from == 1 and 0 or 1

	if content.had_fill ~= should_have_fill or not content.change_outer_fill_t then
		content.had_fill = should_have_fill
		content.change_outer_fill_t = t - math.ilerp(outer_from, outer_to, content.outer_filled) * outer_fill_anim_time
	end

	local outer_progress = math.ease_in_out_quart(math.clamp01((t - content.change_outer_fill_t) / outer_fill_anim_time))
	local outer_fill = math.lerp_clamped(outer_from, outer_to, outer_progress)

	start_node.style.fill_texture.material_values.fill_amount = outer_fill
	content.outer_filled = outer_fill

	local invert = outer_from == 1

	self:_update_start_node_color(invert and 1 - outer_fill or outer_fill)
end

return View
