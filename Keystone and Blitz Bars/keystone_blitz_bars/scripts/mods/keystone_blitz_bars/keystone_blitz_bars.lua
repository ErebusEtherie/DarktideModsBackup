-- Keystone & Blitz Bars
-- Based on "Blitz Bar" by Tomohawk5 (https://www.nexusmods.com/warhammer40kdarktide/mods/180)
-- and its community Arbites/Hive Scum patches.
-- Fork changes: simultaneous Keystone + Blitz bars, per-bar orientation,
-- Arbitrator & Hive Scum keystone support, settings UX rework.

local mod = get_mod("keystone_blitz_bars")

mod:io_dofile("/keystone_blitz_bars/scripts/utils")

local UIViewHandler = mod:original_require("scripts/managers/ui/ui_view_handler")

local base_filename = "keystone_blitz_bars/scripts/mods/keystone_blitz_bars/UI/UI_elements"

-- UIHud instantiates whatever each element file RETURNS (`local class = require(filename)`),
-- and matches visibility groups against the instance's __class_name. So each bar needs its
-- own file returning its own class, with class_name matching exactly.
local bar_elements = {
  {
    class_name = "HudElementKbbKeystone",
    filename = "keystone_blitz_bars/scripts/mods/keystone_blitz_bars/UI/UI_elements_keystone"
  },
  {
    class_name = "HudElementKbbBlitz",
    filename = "keystone_blitz_bars/scripts/mods/keystone_blitz_bars/UI/UI_elements_blitz"
  }
}

local function ui_hud_init_hook(func, self, elements, visibility_groups, params)
  for _, bar in ipairs(bar_elements) do
    if not table.find_by_key(elements, "class_name", bar.class_name) then
      table.insert(elements, {
        class_name = bar.class_name,
        filename = bar.filename,
        use_hud_scale = true,
        visibility_groups = {
          "alive"
        }
      })
    end
  end
  return func(self, elements, visibility_groups, params)
end

mod:add_require_path(base_filename)
for _, bar in ipairs(bar_elements) do
  mod:add_require_path(bar.filename)
end
mod:hook("UIHud", "init", ui_hud_init_hook)

local function recreate_hud()
  local ui_manager = Managers.ui
  if ui_manager then
    local hud = ui_manager._hud
    if hud then
      local player = Managers.player:local_player(1)
      local peer_id = player:peer_id()
      local local_player_id = player:local_player_id()
      local elements = hud._element_definitions
      local visibility_groups = hud._visibility_groups

      hud:destroy()
      ui_manager:create_player_hud(peer_id, local_player_id, elements, visibility_groups)
    end
  end
end

function mod.on_all_mods_loaded()
  recreate_hud()
end

function mod.on_unload(exit_game)
end

mod:hook_safe(UIViewHandler, "close_view", function(self, view_name, force_close)
  --mod:echo(view_name)
  if view_name == "dmf_options_view" or view_name == "inventory_view" or view_name == "inventory_background_view" or view_name == "talent_builder_view" then
    recreate_hud()
  end
end)

mod:command("debug_scenegraph", "", function()
  mod.debugging = not mod.debugging
end)

-- Dump the full detection chain: archetype, relevant talents, settings, and bar states.
-- Run /kbb_debug in the Psykhanium or a mission when a bar is missing.
mod:command("kbb_debug", "Print Keystone & Blitz Bars debug info", function()
  local player = Managers.player and Managers.player:local_player(1)
  if not player then
    mod:echo("[KBB] no local player")
    return
  end

  local archetype_name = player:archetype_name()
  mod:echo("[KBB] archetype_name = " .. tostring(archetype_name))

  mod:echo(string.format("[KBB] settings: show_gauge=%s keystone_bar=%s blitz_bar=%s",
    tostring(mod:get(archetype_name .. "_show_gauge")),
    tostring(mod:get(archetype_name .. "_show_keystone_bar")),
    tostring(mod:get(archetype_name .. "_show_blitz_bar"))))

  local profile = player:profile()
  local player_talents = profile and profile.talents
  if player_talents then
    local patterns = { "blitz", "keystone", "grenade", "whistle", "mine", "forceful", "terminus",
      "execution", "adrenaline", "chemical", "vulture", "knives", "rock", "box", "armor", "martyrdom" }
    local relevant = {}
    for talent_name, points in pairs(player_talents) do
      for _, p in ipairs(patterns) do
        if string.find(talent_name, p) then
          -- 1.13+: values are { tier = N, ... } tables (were plain numbers)
          local tier = type(points) == "table" and points.tier or points
          relevant[#relevant + 1] = talent_name .. "=" .. tostring(tier)
          break
        end
      end
    end
    table.sort(relevant)
    if #relevant > 0 then
      mod:echo("[KBB] talents: " .. table.concat(relevant, ", "))
    else
      mod:echo("[KBB] talents: none matched patterns (profile.talents has entries: " .. tostring(next(player_talents) ~= nil) .. ")")
    end
  else
    mod:echo("[KBB] profile.talents is nil")
  end

  local hud = Managers.ui and Managers.ui._hud
  if not hud then
    mod:echo("[KBB] no hud")
    return
  end
  for _, class_name in ipairs({ "HudElementKbbKeystone", "HudElementKbbBlitz" }) do
    local element = hud:element(class_name)
    if element then
      local res = element._resource_info
      mod:echo(string.format("[KBB] %s: enabled=%s kind=%s resource=%s stacks=%s alpha=%s",
        class_name,
        tostring(element._enabled),
        tostring(element._bar_kind),
        res and tostring(res.display_name) or "nil",
        res and tostring(res.stacks) or "-",
        tostring(element._alpha_multiplier)))
    else
      mod:echo("[KBB] " .. class_name .. ": NOT REGISTERED in HUD")
    end
  end
end)

-- Dump the Zealot Martyrdom wound/buff values so we can fix the corrupted-wound stack count.
-- Run /kbb_martyrdom as a Zealot with Martyrdom equipped, ideally while corrupted.
mod:command("kbb_martyrdom", "Print Zealot Martyrdom wound/buff debug info", function()
  local player = Managers.player and Managers.player:local_player(1)
  local unit = player and player.player_unit
  if not unit then
    mod:echo("[KBB] no player unit")
    return
  end

  local health_ext = ScriptUnit.has_extension(unit, "health_system")
  if health_ext then
    local function safe(fn)
      local ok, v = pcall(fn)
      return ok and tostring(v) or "n/a"
    end
    mod:echo(string.format("[KBB] max_wounds=%s num_wounds=%s corruption=%s",
      safe(function() return health_ext:max_wounds() end),
      safe(function() return health_ext:num_wounds() end),
      safe(function() return health_ext:permanent_damage_taken_percent() end)))
  else
    mod:echo("[KBB] no health extension")
  end

  local buff_ext = ScriptUnit.has_extension(unit, "buff_system")
  if buff_ext then
    local found = false
    local buffs = buff_ext:buffs()
    for i = 1, #buffs do
      local buff = buffs[i]
      local name = buff:template_name()
      if string.find(name, "martyrdom") then
        found = true
        mod:echo(string.format("[KBB] buff '%s': stack_count=%s visual_stack_count=%s",
          name, tostring(buff:stack_count()), tostring(buff:visual_stack_count())))
      end
    end
    if not found then
      mod:echo("[KBB] no martyrdom buff active (take some damage / corruption first)")
    end
  else
    mod:echo("[KBB] no buff extension")
  end
end)

local UIRenderer = mod:original_require("scripts/managers/ui/ui_renderer")

mod:hook_safe(UIRenderer, "begin_pass", function(self, ui_scenegraph, input_service, dt, render_settings)
  if mod.debugging then
      UIRenderer.debug_render_scenegraph(self, ui_scenegraph)
  end
end)
