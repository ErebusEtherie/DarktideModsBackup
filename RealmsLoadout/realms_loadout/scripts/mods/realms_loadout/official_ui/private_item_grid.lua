-- The five native grid updates use the hotspot for the account-favorites lookup.
-- RL keeps the remaining native rendering, including equipped and owned indicators.
local item_templates = { "item", "item_icon", "gear_item", "ui_item", "character_title_item" }

return function(view, settings)
  view.super._setup_item_grid(view, settings)
  local grid = view._item_grid
  local present = grid.present_grid_layout
  function grid:present_grid_layout(layout, blueprints, ...)
    for _, name in ipairs(item_templates) do
      local template = blueprints[name]
      if template then
        local update = template.update
        template.update = function(parent, widget, ...)
          local render_widget = widget._rl_render_widget
          if not render_widget then
            local content = setmetatable({ hotspot = false }, { __index = widget.content, __newindex = widget.content })
            render_widget = setmetatable({ content = content }, { __index = widget })
            widget._rl_render_widget = render_widget
          end
          return update(parent, render_widget, ...)
        end
      end
    end
    return present(self, layout, blueprints, ...)
  end
end
