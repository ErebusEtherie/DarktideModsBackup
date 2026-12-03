---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_node_registry then
	return mod.hud_studio_node_registry
end

---@class ValueEditor : EditorDoc
---@field kind string                        e.g. "material_browser" | "text" | "number"
---@field modes string[]?                    text: e.g. { "fixed", "localized" }

---@class CallbackSlot : EditorDoc
---@field fields string[]?                   value slot: which node fields it binds
---@field scope string[]                     names in scope, for the editor legend

---@class NodeThresholdValues
---@field current string
---@field max string

---@alias NodeSeed fun(node: Node)

---@alias NodeExtent number[] | fun(node: Node): number, number

---@alias NodeSwatchDraw fun(d: Draw, x: number, y: number, z: number, size: number, color: number[])

---@class NodeType

---@field id string                          preset id stored in the document (e.g. "text")
---@field label string?                      human name for the palette
---@field bindable string[]                  field names that accept a binding
---@field draw fun(ui_renderer: table, x: number, y: number, z: number, scale: number, values: table, style: table?)  immediate-mode draw at screen (x,y,z)

---@field implicit_material fun(values: table, style: table?, node: table?): string|nil
---@field source_filters table<string, fun(value: any): any>?  per-field post-process of a source-bound value

---@field screen_box (fun(node: table?): number?, number?, number?, number?)?

---@field compose fun(node: Node, values: table, style_patch: table?)?

---@field orientations fun(shape: string?): string[]

---@field default_orientation fun(shape: string?): string
---@field fill_textures fun(): ProgressBarFillTexture[]  the curved bar's authored `fill_texture` picks
---@field default_fill_texture fun(): string  the `fill_texture` an unset curved bar draws
---@field fill_materials fun(): string[]  the straight bar's authored `fill_material` picks
---@field value_editor ValueEditor?       the static-value control
---@field style_knobs string[]?              which base-style knobs to expose
---@field fields_class string                the `-- @editor-type` class listing its fields (a style script's return type)

---@field z_extra fun(style: table?): integer
---@field callbacks table<string, CallbackSlot>?  slot name -> slot descriptor

---@field seed NodeSeed?

---@field extent NodeExtent?

---@field swatch_color number[]?
---@field draw_swatch NodeSwatchDraw?

---@field draw_add_icon EditorIconDraw?

---@field value_segments integer?

---@field fields table<string, FieldSpec>?

---@field threshold_values NodeThresholdValues?

---@field return_descriptions table<string, string>?

---@field derived table<string, fun(view: NodeView, node: Node): ...>?

---@class NodeRegistry
local Registry = {}

---@type table<string, NodeType>
local node_types = {}

---@type string[]
local ordered_ids = {}

---@param node_type NodeType
function Registry.register(node_type)
	if node_types[node_type.id] == nil then
		ordered_ids[#ordered_ids + 1] = node_type.id
	end
	node_types[node_type.id] = node_type
end

---@return string[]
function Registry.ids()
	return ordered_ids
end

---@param id string
---@return NodeType?
function Registry.get(id)
	return node_types[id]
end

---@return table<string, NodeType>
function Registry.all()
	return node_types
end

mod.hud_studio_node_registry = Registry

return Registry
