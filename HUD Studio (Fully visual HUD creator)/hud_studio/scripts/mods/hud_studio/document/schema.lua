---@class mod : DMFMod
local mod = get_mod("hud_studio")

if mod.hud_studio_schema then
	return mod.hud_studio_schema
end

local CURRENT_VERSION = 8

---@class Index
---@field version integer
---@field blocks string[]                     active block names, draw order == Z

---@class CanvasData
---@field version integer
---@field vanilla table<string, boolean>?     vanilla-HUD element toggles keyed by element id; false == that

---@field hide_hidden_in_editor boolean?      true == blocks that resolve hidden are left off the editor

---@field show_raw_row_names boolean?     		  true == show raw row names in blocks panel
---@field buffs_offset number[]?             opt-in { x, y } design-px nudge applied to the vanilla buff

---@field killfeed_offset number[]?           the same for the kill feed
---@field objectives_offset number[]?         the same for the objective list (top right)
---@field objective_popup_offset number[]?    the same for the objective popup (top centre)
---@field chat_offset number[]?               the same for the chat window (left)
---@field folders table<string, FolderData>?  Folders, keyed by name. A key existing IS the

---@class FolderData
---@field visible boolean?     false == every member block is forced hidden. Absent == visible.
---@field row_color string?   editor-only: the tree row's colour tag, a C.ROW_COLOR id
---@field row_tag string?     editor-only: the tree row's glyph tag, drawn before its name
---@field collapsed boolean?   editor-only: member rows folded away. Absent == expanded.
---@field index integer?       the folder's place in the tree, ascending from the top.

---@field export_mod string?   the workspace the group saves into, and so the mod it exports to;

---@field save_name string?    the library / export filename the group last saved under, so a

---@field summary string?      the group's description in the Block Library
---@field tags string[]?       the group's library tags
---@field mod_version integer? the author's content version for the whole group; absent == 1.

---@field variables VariableData[]?  group variables: Fixed ones every member reads as `group_vars.<id>`

---@field variable_values table<string, any>?  the user's values for the exposed ones, by id (placement data)
---@field edited boolean?      a member has left since the group last saved (Session.set_block_folder

---@class BlockOrigin
---@field mod string        the registering mod's id (the owning mod may since have been uninstalled)
---@field file string       the entry's relpath inside that mod's folder, no extension
---@field version integer   the entry version this copy was taken at
---@field requires string[]? other mod ids this block's bindings reach into, as the author declared them.

---@field member string?    which block of a shipped GROUP this is (its BlockData.member_id there).

---@field bind_from string? the player slot the copy was re-pointed from when it was added,
---@field bind_to string?   and the one it was pointed at: an update re-applies the pair.

---@class BlockData
---@field version integer
---@field name string                         identity AND filename; safe slug, unique
---@field label string?                       optional display label (name is canonical)
---@field offset number[]                     { x, y } from the design-space screen CENTRE, always, design px
---@field nodes Node[]                      array order == Z order
---@field visible Binding?                  block-level visibility; nil == visible (default true)
---@field scale Binding?                      block-level zoom multiplier, applied to every node's offset and geometry about the block's `scale_anchor`
---@field scale_anchor string?                which point the zoom above grows from; nil == "origin" (the block's own anchor, and the pre-anchor behaviour)
---@field screen_anchor string?               which REGION of the screen this block was composed against; placement metadata read only by the library insert. nil == "center"
---@field design_aspect number?                width/height of the screen it was composed on; placement metadata read only by the library insert. nil == assume 16:9
---@field design_hud_scale number?             the author's HUD-scale slider as a fraction (1.0 == 100%) when it was composed; placement metadata read only by the library insert; nil == assume the player's own
---@field design_resolution number[]?          { w, h } backbuffer px of the screen it was composed on
---@field follow BlockFollow?                 Follow Camera / Motion deltas added to `shift`; nil == both off
---@field shift Binding?                      block-level per-frame offset DELTA, added to `offset` and never written back to it; code kind only, nil == no delta
---@field opacity Binding?                     block-level alpha multiplier 0..1; nil == 1, and it rides `transition` when it changes
---@field transition TransitionData?          block-level fade in/out; nil == instant
---@field script { body: string? }?         block script: code run once per block update before the block's

---@field gamemodes table<string, boolean>?    allowed gamemodes set (nil == all); { mission?, mourningstar?, meatgrinder? }
---@field classes table<string, boolean>?      allowed archetype-id set (nil == all)
---@field players table<string, table<string, boolean>>?  player-state quick filter, keyed by party slot

---@field events BlockEvent[]?                 "when the trigger does this, run that action" rules; absent == none.

---@field variables VariableData[]?            named values the block's own bindings read; absent == none.

---@field variable_values table<string, any>?  a mod block USER's own values for its exposed variables, by

---@field folder string?                       folder membership; absent == root (in no folder).

---@field origin BlockOrigin?                  provenance: present iff this block was inserted from a

---@field requires string[]?                   mod ids this block's bindings reach into, as the author declared them.

---@field summary string?                     author's one-line description of what the block does

---@field mod_version integer?                 the AUTHOR's content version, bumped when they ship a

---@field tags string[]?                       library categories this block files itself under
---@field read_from ReadFromSpec?              what the Block Library's Read From offers a user of this

---@field export_mod string?                   the mod id this block was last exported into

---@field library_label string?                the block's title in the Block Library: what a library save

---@field save_name string?                    the library / export filename this block last saved under

---@field edited boolean?                      changed on the canvas since it last went into the library

---@field member_id string?                    the block's identity inside a group saved to the library:

---@field locked boolean?                      editor-only, as Node.locked: the canvas does not pick the

---@field row_color string?                   editor-only: the tree row's colour tag, a C.ROW_COLOR id
---@field row_tag string?                     editor-only: the tree row's glyph tag, drawn before its name
---@field rate_cap "data"|"animation"|nil       placement cap on every node's update rate; nil == as authored.

---@field trashed_from string?                 where a TRASHED block came from

---@field deleted_nodes Node[]?                the block's own node bin

---@field localizations table<string, table>? embedded loc: key -> { en = "...", ... }

---@alias VariableType "number"|"text"|"bool"|"color"|"material"|"enum"

---@class VariableData
---@field id string            a Lua identifier, unique in the block: `vars.<id>` in code
---@field label string?        the name as typed; absent == the id
---@field type VariableType    what it holds, and which fields may read it
---@field binding Binding      fixed, code or cases; `value` is the default under each, `read` a variable or data source field to take it from
---@field exposed boolean?     a Fixed one a mod block's user may set (BlockData.variable_values); absent == not
---@field options string[]?    an enum's choices, in dropdown order

---@class VariableCase
---@field value any
---@field read Binding?        a `variable` or `source` binding: the case gives what it reads, `value` being the fallback
---@field conditions ConditionSpec

---@class ReadFromSpec
---@field subject string?         the slot Read From replaces, everywhere the block reads it; nil == the slot it reads most
---@field offer string[]|false?   the source ids a user may pick; nil == the four party slots and the spectated player, false == never offered
---@field code boolean|"bindings"|"script"|nil  which code follows the re-point: nil / true == every binding's

---@class Binding
---@field kind "fixed"|"source"|"code"|"thresholds"|"conditions"|"variable"|"cases"|"screen"|"off"|"patch"
---@field on boolean?                         visible field: the eye override (nil = auto)
---@field conditions ConditionSpec?           conditions kind: the rule list + linger/delay
---@field source string?                      source kind: source id
---@field field string?                       source kind: field within the source
---@field options table<string, string>?     source kind, a leaf with options: its non-default choices by option id (DataTypes.clean_options); absent == every default
---@field body string?                        code kind: the stored expression body
---@field variable string?                    variable kind: the id of the block variable read
---@field scope "group"?                      variable kind: "group" reads the block's folder's variable (FolderData.variables); absent == the block's own
---@field alpha number?                       variable kind, a colour read: its alpha at this percent (0..100, Variables.fade); absent == 100
---@field lightness number?                   variable kind, a colour read: its r/g/b at this percent (0..400, clipped at 255, Variables.fade); absent == 100. No version bump: an older build just draws the colour unshaded
---@field cases VariableCase[]?               cases kind (a variable's own binding only): earliest true wins
---@field read Binding?                       a variable's own binding only, any kind: a `variable` binding its default is taken from
---@field value any?                          nested binding, fixed kind: the static value
---@field thresholds ThresholdSpec?           thresholds kind: the bands + their current/max
---@field screen ScreenSpec?                  screen kind: where on the screen, and how much of it
---@field anchor string?                      code kind, a rect / bar `size` only: the point the size grows from (Block.SCALE_ANCHORS; nil == "origin", the top left)
---@field delta true?                         code kind, a rect / bar `size` only: the body returns `size_delta`, added to the Static size (Schema.code_result); nil == it returns the size itself

---@class ScreenSpec
---@field align "center"     where the box sits on the screen
---@field width number       percent of the design screen's width
---@field height number      percent of the design screen's height

---@class ThresholdSpec
---@field list ThresholdEntry[]
---@field scale "percent"|"number"|"boolean"|nil   nil reads as "percent"
---@field behaviour "gradient"|"smooth"|nil   nil is step; see blocks/thresholds.lua
---@field current Binding?   on the "boolean" scale this may be a `conditions` binding: a rule list

---@field max Binding?

---@class ThresholdEntry
---@field pct number                          the band's lower edge (a percent, or a raw value)
---@field color number[]                      { a, r, g, b }

---@class ConditionSpec
---@field rows ConditionRow[]
---@field linger number?
---@field delay number?

---@class ConditionRow
---@field join "and"|"or"|"unless"
---@field negate boolean?
---@field lhs Binding
---@field op string                            an operator id (Conditions.OP_BY_ID)
---@field rhs Binding?
---@field rhs2 Binding?

---@class TransitionData
---@field fade_in number?                     duration in seconds to fade in; nil == instant
---@field fade_out number?                    duration in seconds to fade out; nil == instant
---@field ease "linear"|"in_out"?             easing curve; nil / "linear" == linear

---@class Node
---@field id string                          block-local, stable; keys the node's widget
---@field label string                       node label
---@field type string                        node-type id (indexes blocks/registry)
---@field offset number[]                    { x, y } from the block
---@field style table<string, any>           static base style, reset each frame; per-node-type knobs (see the type's style_knobs)
---@field values table<string, any>          static fallback values, one per the node type's value fields
---@field callbacks NodeCallbacks?        per-slot bindings
---@field players table<string, table<string, boolean>>?  player-state quick filter, keyed by party slot

---@field gamemodes table<string, boolean>?    allowed gamemodes set (nil == all), as on the block
---@field classes table<string, boolean>?      allowed archetype-id set (nil == all), as on the block
---@field group integer?                      editor-only: adjacent nodes sharing an id move as one

---@field locked boolean?                     editor-only: the canvas does not pick it; only its

---@field row_color string?                  editor-only: as BlockData.row_color
---@field row_tag string?                    editor-only: as BlockData.row_tag

---@class NodeCallbacks
---@field value table<string, Binding>?
---@field style Binding?

---@class Schema
local Schema = {}

Schema.CURRENT_VERSION = CURRENT_VERSION

Schema.LIMITS = {
	label = 48,

	mod_blocks = 64,

	group_members = 32,

	summary = 300,
	summary_paragraphs = 3,

	tag = 25,

	tags = 14,

	mod_id = 30,
	mod_name = 30,
	mod_author = 30,
}

Schema.CANVAS_OFFSETS = { "buffs_offset", "killfeed_offset", "objectives_offset", "objective_popup_offset", "chat_offset" }

Schema.TRASH_FOLDER = "deleted_items_folder"

Schema.RESOLVED_KINDS = { source = true, code = true, variable = true }

---@param binding Binding|nil
---@return boolean
function Schema.is_resolved(binding)
	return type(binding) == "table" and Schema.RESOLVED_KINDS[binding.kind] == true
end

---@param field string
---@param binding Binding|nil
---@return string
function Schema.code_result(field, binding)
	return (binding and binding.delta) and field .. "_delta" or field
end

---@param name any
---@return boolean
function Schema.is_valid_name(name)
	return type(name) == "string" and name ~= "" and string.match(name, "^[%w_%-]+$") ~= nil
end

Schema.RESERVED_NAMES = { index = true, canvas = true, hud_studio_blocks = true }

---@param name any
---@return boolean
function Schema.is_reserved_name(name)
	return type(name) == "string" and Schema.RESERVED_NAMES[name:lower()] == true
end

---@param path any
---@return boolean
function Schema.is_valid_relpath(path)
	if type(path) ~= "string" or path == "" then
		return false
	end
	if path:find("\\", 1, true) or path:find("//", 1, true) or path:sub(1, 1) == "/" or path:sub(-1) == "/" then
		return false
	end
	for segment in path:gmatch("[^/]+") do
		if not Schema.is_valid_name(segment) then
			return false 
		end
	end
	return true
end

---@param name any
---@return boolean
function Schema.is_valid_folder_name(name)
	if type(name) ~= "string" or name == "" then
		return false
	end
	if name:find("/", 1, true) or name == Schema.TRASH_FOLDER then
		return false
	end
	return name:match("^%s") == nil and name:match("%s$") == nil
end

---@param label any
---@return string
function Schema.slugify(label)
	local slug = tostring(label or "")
	slug = slug:gsub("^%s+", ""):gsub("%s+$", "") 
	slug = slug:gsub("[%s%-]+", "_") 
	slug = slug:gsub("[^%w_]", "") 
	slug = slug:gsub("_+", "_"):gsub("^_", ""):gsub("_$", "") 
	return slug:lower()
end

---@param name any
---@param label any
---@return boolean
function Schema.is_slug_of(name, label)
	if type(name) ~= "string" then
		return false
	end
	local text = tostring(label or "")
	local legacy = text:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", "_"):gsub("[^%w_%-]", ""):lower()
	local unsuffixed = name:match("^(.-)_%d+$")
	for _, base in ipairs({ Schema.slugify(text), legacy }) do
		if base ~= "" and (name == base or unsuffixed == base) then
			return true
		end
	end
	return false
end

---@param name any
---@return string
function Schema.address(name)
	if Schema.is_valid_name(name) then
		return name:lower()
	end
	return Schema.slugify(name)
end

---@param name string
---@return BlockData
function Schema.empty_block(name)
	return {
		version = CURRENT_VERSION,
		name = name,
		offset = { 0, 0 },
		nodes = {},

		scale_anchor = mod.hud_studio_block.SCALE_ANCHOR_DEFAULT,
		localizations = {},
	}
end

---@return Index
function Schema.empty_index()
	return {
		version = CURRENT_VERSION,
		blocks = {},
	}
end

---@return CanvasData
function Schema.empty_canvas()
	return {
		version = CURRENT_VERSION,
		folders = {},
	}
end

---@param block any
---@return boolean ok
---@return string? reason
function Schema.validate_block(block)
	if type(block) ~= "table" then
		return false, "block is not a table"
	end
	if type(block.version) ~= "number" then
		return false, "missing version"
	end
	if block.version > CURRENT_VERSION then
		return false, "made by a newer HUD Studio (document version " .. block.version .. ")"
	end
	if not Schema.is_valid_name(block.name) then
		return false, "block name is missing or not a safe slug"
	end
	if type(block.nodes) ~= "table" then
		return false, "missing nodes list"
	end

	if block.scale ~= nil and type(block.scale) ~= "table" then
		return false, "scale is not a binding table"
	end

	if block.scale_anchor ~= nil and type(block.scale_anchor) ~= "string" then
		return false, "scale_anchor is not a string"
	end

	if block.screen_anchor ~= nil and type(block.screen_anchor) ~= "string" then
		return false, "screen_anchor is not a string"
	end

	if block.design_aspect ~= nil and type(block.design_aspect) ~= "number" then
		return false, "design_aspect is not a number"
	end

	if block.design_hud_scale ~= nil and type(block.design_hud_scale) ~= "number" then
		return false, "design_hud_scale is not a number"
	end
	if block.design_resolution ~= nil and type(block.design_resolution) ~= "table" then
		return false, "design_resolution is not a { w, h } table"
	end

	if block.shift ~= nil and type(block.shift) ~= "table" then
		return false, "shift is not a binding table"
	end

	if block.follow ~= nil and type(block.follow) ~= "table" then
		return false, "follow is not a table"
	end
	if block.opacity ~= nil and type(block.opacity) ~= "table" then
		return false, "opacity is not a binding table"
	end
	if block.gamemodes ~= nil and type(block.gamemodes) ~= "table" then
		return false, "gamemodes is not a table"
	end
	if block.classes ~= nil and type(block.classes) ~= "table" then
		return false, "classes is not a table"
	end
	if block.players ~= nil and type(block.players) ~= "table" then
		return false, "players is not a table"
	end

	if block.events ~= nil then
		if type(block.events) ~= "table" then
			return false, "events is not a list"
		end
		for i = 1, #block.events do
			if type(block.events[i]) ~= "table" then
				return false, "events[" .. i .. "] is not a table"
			end
		end
	end

	if block.variables ~= nil then
		if type(block.variables) ~= "table" then
			return false, "variables is not a list"
		end
		for i = 1, #block.variables do
			local variable = block.variables[i]
			if type(variable) ~= "table" or type(variable.id) ~= "string" or type(variable.binding) ~= "table" then
				return false, "variables[" .. i .. "] is not a variable"
			end
		end
	end
	if block.variable_values ~= nil and type(block.variable_values) ~= "table" then
		return false, "variable_values is not a table"
	end
	if block.requires ~= nil and type(block.requires) ~= "table" then
		return false, "requires is not a list"
	end

	if block.read_from ~= nil and type(block.read_from) ~= "table" then
		return false, "read_from is not a table"
	end
	if block.summary ~= nil and type(block.summary) ~= "string" then
		return false, "summary is not a string"
	end
	if block.mod_version ~= nil and type(block.mod_version) ~= "number" then
		return false, "mod_version is not a number"
	end
	if block.tags ~= nil and type(block.tags) ~= "table" then
		return false, "tags is not a list"
	end
	if block.export_mod ~= nil and type(block.export_mod) ~= "string" then
		return false, "export_mod is not a string"
	end
	if block.library_label ~= nil and type(block.library_label) ~= "string" then
		return false, "library_label is not a string"
	end
	if block.save_name ~= nil and type(block.save_name) ~= "string" then
		return false, "save_name is not a string"
	end

	if block.rate_cap ~= nil and type(block.rate_cap) ~= "string" then
		return false, "rate_cap is not a string"
	end
	if block.folder ~= nil and type(block.folder) ~= "string" then
		return false, "folder is not a string"
	end
	if block.trashed_from ~= nil and type(block.trashed_from) ~= "string" then
		return false, "trashed_from is not a string"
	end

	if block.deleted_nodes ~= nil and type(block.deleted_nodes) ~= "table" then
		return false, "deleted_nodes is not a table"
	end
	for i = 1, #block.nodes do
		local node = block.nodes[i]
		if type(node) ~= "table" or type(node.id) ~= "string" then
			return false, "node " .. i .. " has no id"
		end
		if type(node.type) ~= "string" then
			return false, "node " .. i .. " has no type"
		end
	end
	return true
end

---@param idx any
---@return boolean ok
---@return string? reason
function Schema.validate_index(idx)
	if type(idx) ~= "table" or type(idx.blocks) ~= "table" then
		return false, "index has no blocks list"
	end
	for i = 1, #idx.blocks do
		if not Schema.is_valid_name(idx.blocks[i]) then
			return false, "index entry " .. i .. " is not a safe name"
		end
	end
	return true
end

---@param canvas any
---@return boolean ok
---@return string? reason
function Schema.validate_canvas(canvas)
	if type(canvas) ~= "table" then
		return false, "canvas is not a table"
	end
	if canvas.vanilla ~= nil and type(canvas.vanilla) ~= "table" then
		return false, "vanilla is not a table"
	end
	if canvas.hide_hidden_in_editor ~= nil and type(canvas.hide_hidden_in_editor) ~= "boolean" then
		return false, "hide_hidden_in_editor is not a boolean"
	end
	if canvas.show_raw_row_names ~= nil and type(canvas.show_raw_row_names) ~= "boolean" then
		return false, "show_raw_row_names is not a boolean"
	end
	for i = 1, #Schema.CANVAS_OFFSETS do
		local field = Schema.CANVAS_OFFSETS[i]
		local offset = canvas[field]
		if offset ~= nil then
			if type(offset) ~= "table" or type(offset[1]) ~= "number" or type(offset[2]) ~= "number" then
				return false, field .. " is not an { x, y } number pair"
			end
		end
	end
	if canvas.folders ~= nil and type(canvas.folders) ~= "table" then
		return false, "folders is not a table"
	end
	return true
end

---@param raw any
---@return table<string, FolderData>
function Schema.sanitize_folders(raw)
	local out = {}
	if type(raw) ~= "table" then
		return out
	end
	for name, rec in pairs(raw) do
		if type(name) == "string" and name ~= "" and type(rec) == "table" then
			local clean = {}

			if rec.visible == false then
				clean.visible = false
			end
			if rec.collapsed == true then
				clean.collapsed = true
			end
			if type(rec.index) == "number" then
				clean.index = math.floor(rec.index)
			end

			if type(rec.export_mod) == "string" and rec.export_mod ~= "" then
				clean.export_mod = rec.export_mod
			end
			if Schema.is_valid_name(rec.save_name) then
				clean.save_name = rec.save_name
			end
			if type(rec.summary) == "string" and rec.summary ~= "" then
				clean.summary = rec.summary
			end
			if type(rec.tags) == "table" then
				local tags = {}
				for t = 1, #rec.tags do
					if type(rec.tags[t]) == "string" and rec.tags[t] ~= "" then
						tags[#tags + 1] = rec.tags[t]
					end
				end
				clean.tags = #tags > 0 and tags or nil
			end
			if type(rec.mod_version) == "number" and rec.mod_version > 1 then
				clean.mod_version = math.floor(rec.mod_version)
			end
			if rec.edited == true then
				clean.edited = true
			end

			if name ~= Schema.TRASH_FOLDER and type(rec.variables) == "table" then
				local variables = {}
				for v = 1, #rec.variables do
					local variable = rec.variables[v]
					if type(variable) == "table" and type(variable.id) == "string" and type(variable.binding) == "table" then
						variables[#variables + 1] = variable
					end
				end
				clean.variables = #variables > 0 and variables or nil
				if clean.variables and type(rec.variable_values) == "table" then
					clean.variable_values = rec.variable_values
				end
			end
			out[name] = clean
		end
	end
	return out
end

---@param raw any
---@return Node[]?
function Schema.sanitize_deleted_nodes(raw)
	if type(raw) ~= "table" then
		return nil
	end
	local out = {}
	for i = 1, #raw do
		local node = raw[i]
		if type(node) == "table" and type(node.id) == "string" and type(node.type) == "string" then
			out[#out + 1] = node
		end
	end
	if #out == 0 then
		return nil
	end
	return out
end

---@return number? linger, number? delay
local function take_pair(spec)
	if type(spec) ~= "table" then
		return nil, nil
	end
	local linger, delay = tonumber(spec.linger), tonumber(spec.delay)
	spec.linger, spec.delay = nil, nil
	return (linger and linger > 0) and linger or nil, (delay and delay > 0) and delay or nil
end

---@param visible_rec table?
---@param opacity_rec table?
---@param transition table?
---@param bound boolean
---@param report fun(message: string)
---@return table? transition  possibly allocated
local function migrate_carrier_timing(visible_rec, opacity_rec, transition, bound, report)

	local visible_live = type(visible_rec) == "table" and visible_rec.kind ~= "code" and visible_rec.kind ~= "source"
	local vis_linger, vis_delay = take_pair(type(visible_rec) == "table" and visible_rec.conditions or nil)
	if not visible_live then
		vis_linger, vis_delay = nil, nil
	end
	if transition and (transition.linger or transition.delay) then
		vis_linger, vis_delay = transition.linger, transition.delay
	end

	local thresholds = type(opacity_rec) == "table" and opacity_rec.thresholds or nil
	local current = type(thresholds) == "table" and thresholds.current or nil
	local opacity_spec = type(current) == "table" and current.conditions or nil
	local opacity_live = type(opacity_spec) == "table"
		and opacity_rec.kind == "thresholds"
		and thresholds.scale == "boolean"
		and current.kind == "conditions"
	local op_linger, op_delay = take_pair(opacity_spec)
	if not opacity_live then
		op_linger, op_delay = nil, nil
	end

	local linger, delay = vis_linger, vis_delay
	local has_vis = vis_linger ~= nil or vis_delay ~= nil
	if op_linger or op_delay then
		if not has_vis and not bound then
			linger, delay = op_linger, op_delay
		elseif op_linger ~= vis_linger or op_delay ~= vis_delay then
			report(
				has_vis and "opacity Linger/Delay differed from visibility's; visibility's kept"
					or "opacity Linger/Delay dropped; on the carrier it would have delayed visibility too"
			)
		end
	elseif has_vis and opacity_live then
		report("opacity rules now follow visibility's Linger/Delay")
	end

	if linger or delay then
		transition = transition or {}
		transition.linger, transition.delay = linger, delay
	end
	return transition
end

---@param block BlockData
local function migrate_v1_timing(block)

	local Visibility = mod:core(mod.hud_studio_visibility, "blocks/visibility")
	local function reporter(where)
		return function(message)
			mod:info("migrate %s %s: %s", tostring(block.name), where, message)
		end
	end

	block.transition = migrate_carrier_timing(
		block.visible,
		block.opacity,
		block.transition,
		Visibility.block_is_bound(block),
		reporter("(block)")
	)
	for i = 1, #block.nodes do
		local node = block.nodes[i]
		if type(node) == "table" then
			local value = node.callbacks and node.callbacks.value
			local style = node.style
			local transition = migrate_carrier_timing(
				value and value.visible,
				value and value.opacity,
				style and style.transition,
				Visibility.node_is_bound(node),
				reporter("node " .. tostring(node.id or i))
			)
			if transition then
				node.style = style or {}
				node.style.transition = transition
			end
		end
	end
end

local RENAMED_FIELDS = {

	["identity.slot_color_bright"] = "identity.slot_color",
}

local FLIP_NODE_TYPES = { rect = true, text = true }

---@param block BlockData
local function run_migrations(block)
	if block.version < 2 then
		migrate_v1_timing(block)
	end
	if block.version < 3 then

		local Migrate = mod:core(mod.hud_studio_migrate, "document/migrate")
		Migrate.rename_fields(block, RENAMED_FIELDS)
	end
	if block.version < 4 then

		if block.save_name then
			block.library_label = block.library_label or block.label
		end
	end
	if block.version < 7 then
		local Migrate = mod:core(mod.hud_studio_migrate, "document/migrate")
		Migrate.move_source(block, "effects", "player_1", "effects.")
		Migrate.move_source(block, "talents", "player_1", "talents.")
		Migrate.rename_source(block, "signals_player_1", "signals")
	end
	if block.version < 8 then

		local Migrate = mod:core(mod.hud_studio_migrate, "document/migrate")
		Migrate.rename_value_field(block, FLIP_NODE_TYPES, "uvs", "flip")
	end

	local LegacyLeaves = mod:core(mod.hud_studio_legacy_leaves, "sources/legacy_leaves")
	if next(LegacyLeaves.ENABLED) ~= nil then
		local Migrate = mod:core(mod.hud_studio_migrate, "document/migrate")
		Migrate.leaf_options(block, LegacyLeaves.active())
	end
	block.version = CURRENT_VERSION
end

---@param block BlockData
---@return BlockData? block
---@return string? reason
function Schema.migrate_block(block)
	local ok, why = pcall(run_migrations, block)
	if not ok then
		return nil, "migration failed: " .. tostring(why)
	end
	return block
end

---@param blocks table[]
---@param field string
---@return string[]?
function Schema.member_union(blocks, field)
	local seen, out = {}, {}
	for i = 1, #blocks do
		local list = type(blocks[i]) == "table" and blocks[i][field] or nil
		for r = 1, type(list) == "table" and #list or 0 do
			local id = list[r]
			if type(id) == "string" and id ~= "" and not seen[id] then
				seen[id] = true
				out[#out + 1] = id
			end
		end
	end
	return #out > 0 and out or nil
end

---@param record any
---@return BlockData|table|nil record
---@return string? reason
function Schema.load_record(record)
	if type(record) ~= "table" then
		return nil, "the file did not return a table"
	end
	if record.kind ~= "folder" then
		local valid, why = Schema.validate_block(record)
		if not valid then
			return nil, why
		end
		return Schema.migrate_block(record)
	end

	if type(record.blocks) ~= "table" then
		return nil, "folder record has no blocks"
	end
	local seen = {}
	for i = 1, #record.blocks do
		local member = record.blocks[i]
		local valid, why = Schema.validate_block(member)
		if not valid then
			return nil, string.format("block %d: %s", i, tostring(why))
		end
		local migrated, migrate_why = Schema.migrate_block(member)
		if not migrated then
			return nil, string.format("block %d: %s", i, tostring(migrate_why))
		end
		local id = member.member_id or member.name
		if seen[id] then
			return nil, string.format("block %d: shares the member id '%s' with block %d", i, id, seen[id])
		end
		seen[id] = i
	end
	return record
end

mod.hud_studio_schema = Schema

return Schema
