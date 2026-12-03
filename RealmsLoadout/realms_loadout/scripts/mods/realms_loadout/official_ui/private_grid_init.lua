local BaseView = require("scripts/ui/views/base_view")
local GridDefinitions = require("scripts/ui/views/item_grid_view_base/item_grid_view_base_definitions")

return function(view, definitions, settings, context, character_id)
  local parent, player = context.parent, context.player
  local profile = parent._presentation_profile
  view._rl_player, view._rl_preset_id = player, parent._rl_preset_id
  -- Tooltips and icons ask the preview player for its profile again after init.
  local preview = setmetatable({ profile = function() return parent._presentation_profile end }, { __index = player })
  view._preview_player = preview
  view._is_own_player = player == Managers.player:local_player(1)
  view._presentation_profile = table.clone_instance(profile)

  local private_context = table.shallow_copy(context)
  private_context.player, private_context.preview_player = preview, preview
  if character_id then
    private_context.character_id = character_id
    private_context.preview_loadout = context.preview_profile_equipped_items or profile.loadout
  end
  if private_context.preview_loadout then
    view._presentation_profile.loadout = table.clone_instance(private_context.preview_loadout)
  end
  if private_context.character_id then
    view._presentation_profile.character_id = private_context.character_id
  end

  local merged = table.clone(GridDefinitions)
  table.merge_recursive(merged, definitions)
  view._context = private_context
  view._wallet_type = context.wallet_type
  view._grow_direction = "down"
  BaseView.init(view, merged, settings, private_context)
  view._pass_input, view._pass_draw = true, true
end
