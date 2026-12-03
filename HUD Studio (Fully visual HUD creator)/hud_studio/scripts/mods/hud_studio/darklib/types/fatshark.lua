---@meta types

---@alias FS_DamageEfficiency "full" | "reduced" | "negated" | "push"

---@class FS_DamageProfile
---@field name string
---@field melee_attack_strength string | nil  # e.g. "light" | "heavy" (melee_attack_strengths)
---@field charge_level_scaler any | nil
---@field targets table | nil

---@alias FS_HookCallback_AttackReportManager_AddAttackResult fun(

---@class FS_HudElementDefinitions
---@field scenegraph_definition table<string, table>
---@field widget_definitions table<string, UIWidgetDefinition>
---@field animations table<string, table> | nil

---@class HudElementBase
---@field super HudElementBase   set by class("X", "HudElementBase"); call as X.super.init(self, ...)
---@field destroyed boolean | nil   true once destroy has run
---@field protected _definitions FS_HudElementDefinitions
---@field protected _draw_layer number
---@field protected _parent table   the owning UIHud
---@field protected _event_list table<string, string>   event_name -> function_name
---@field protected _ui_scenegraph Scenegraph
---@field protected _widgets UIWidget[]
---@field protected _widgets_by_name table<string, UIWidget>
---@field protected _ui_sequence_animator table | nil   nil unless definitions.animations is set
---@field protected _update_scenegraph boolean | nil   next update re-lays out the scenegraph and dirties all widgets
local HudElementBase = {}

---@param parent table
---@param draw_layer number
---@param start_scale number
---@param definitions FS_HudElementDefinitions
function HudElementBase:init(parent, draw_layer, start_scale, definitions) end

---@param dt number
---@param t number
---@param ui_renderer UIRenderer
---@param render_settings table
---@param input_service table
function HudElementBase:begin_update(dt, t, ui_renderer, render_settings, input_service) end

---@param dt number
---@param t number
---@param ui_renderer UIRenderer
---@param render_settings table
---@param input_service table
function HudElementBase:update(dt, t, ui_renderer, render_settings, input_service) end

---@param dt number
---@param t number
---@param ui_renderer UIRenderer
---@param render_settings table
---@param input_service table
function HudElementBase:end_update(dt, t, ui_renderer, render_settings, input_service) end

---@param dt number
---@param t number
---@param ui_renderer UIRenderer
---@param render_settings table
---@param input_service table
function HudElementBase:draw(dt, t, ui_renderer, render_settings, input_service) end

---@param ui_renderer UIRenderer | nil  # nil skips UIWidget.destroy on the widgets
function HudElementBase:destroy(ui_renderer) end

---@param visible boolean
---@param ui_renderer UIRenderer
---@param use_retained_mode boolean | nil
function HudElementBase:set_visible(visible, ui_renderer, use_retained_mode) end

function HudElementBase:set_dirty() end

function HudElementBase:on_resolution_modified() end

---@param name string
---@return boolean
function HudElementBase:has_widget(name) end

---@param scenegraph_id string
---@param visible boolean
function HudElementBase:set_scenegraph_widgets_visible(scenegraph_id, visible) end

---@param id string
---@param scale number | nil
---@return number[] size
function HudElementBase:scenegraph_size(id, scale) end

---@param id string
---@return number[] position  # local position, live table
function HudElementBase:scenegraph_position(id) end

---@param id string
---@param scale number | nil
---@return number[] position
function HudElementBase:scenegraph_world_position(id, scale) end

---@param id string
---@param x number | nil
---@param y number | nil
---@param z number | nil
---@param horizontal_alignment "left" | "center" | "right" | nil
---@param vertical_alignment "top" | "center" | "bottom" | nil
function HudElementBase:set_scenegraph_position(id, x, y, z, horizontal_alignment, vertical_alignment) end

---@protected
---@param id string
---@param width number | nil
---@param height number | nil
function HudElementBase:_set_scenegraph_size(id, width, height) end

---@protected
---@param name string
---@param definition UIWidgetDefinition
---@return UIWidget
function HudElementBase:_create_widget(name, definition) end

---@protected
---@param name string
function HudElementBase:_unregister_widget_name(name) end

---@protected
---@param dt number
---@param t number
---@param input_service table
---@param ui_renderer UIRenderer
---@param render_settings table
function HudElementBase:_draw_widgets(dt, t, input_service, ui_renderer, render_settings) end

---@protected
---@param animation_sequence_name string
---@param widgets table<string, UIWidget> | nil  # defaults to _widgets_by_name
---@param speed number | nil  # defaults to 1
---@param params table | nil
---@return integer animation_id
function HudElementBase:_start_animation(animation_sequence_name, widgets, speed, params) end

---@protected
---@param animation_id integer
function HudElementBase:_stop_animation(animation_id) end

---@protected
---@param animation_id integer
function HudElementBase:_stop_animation_if_active(animation_id) end

---@protected
---@param animation_id integer
---@return boolean
function HudElementBase:_is_animation_active(animation_id) end

---@protected
---@param event_name string
---@param function_name string | nil  # defaults to event_name
function HudElementBase:_register_event(event_name, function_name) end

---@protected
---@param event_name string
function HudElementBase:_unregister_event(event_name) end

---@protected
---@param event_name string
function HudElementBase:_play_sound(event_name) end

---@protected
---@param event_name string
---@param position Vector3
function HudElementBase:_play_3d_sound(event_name, position) end

---@protected
---@param text string
---@param no_cache boolean | nil
---@param context table | nil
---@return string
function HudElementBase:_localize(text, no_cache, context) end

---@protected
---@param ui_renderer UIRenderer
---@param text string
---@param style table
---@param optional_size number[] | nil
---@param use_max_extents boolean | nil
---@return number width
---@return number height
---@return Vector3 min
---@return Vector3 caret
function HudElementBase:_text_size(ui_renderer, text, style, optional_size, use_max_extents) end
