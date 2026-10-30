---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_form_control then
	return mod.hud_studio_form_control
end

---@class Control
local Control = {}

---@type table<FormRowKind, string[]>
local REQUIRED = {
	text = { "get", "set", "token" },
	numeric = { "get", "set", "token" },
	dropdown = { "get", "set", "options" },
	checkbox = { "get", "set" },
	checklist = { "items", "is_on", "toggle" },
	toggles = { "items", "is_on", "toggle" },
	rgba = { "get", "set", "token" },
	color_swatch = { "get" },
	button = {},
	readonly = { "value" },
	note = { "value" },
	rule = {},

	thresholds = { "get" },
	conditions = { "get" },
	timing = { "title", "ease", "members" },
	event_card = { "title", "folded", "toggle_fold", "dimmed", "enabled", "run_hidden", "remove", "rows" },
	variable_card = { "head", "buttons", "default", "branches", "winner" },
	variables_alert = { "note", "copy", "paste" },
}
Control.REQUIRED = REQUIRED

---@param kind FormRowKind
---@param spec table
---@return FormControl
local function declare(kind, spec)
	local required = REQUIRED[kind]
	for index = 1, #required do
		if spec[required[index]] == nil then
			error(string.format("Control.%s: `%s` is required", kind, required[index]), 2)
		end
	end
	spec.kind = kind
	return spec
end

---@param spec TextSpec
---@return FormControl
function Control.text(spec)
	return declare("text", spec)
end

---@param spec NumericSpec
---@return FormControl
function Control.numeric(spec)
	return declare("numeric", spec)
end

---@param spec DropdownSpec
---@return FormControl
function Control.dropdown(spec)
	return declare("dropdown", spec)
end

---@param spec CheckboxSpec
---@return FormControl
function Control.checkbox(spec)
	return declare("checkbox", spec)
end

---@param spec ChecklistSpec
---@return FormControl
function Control.checklist(spec)
	return declare("checklist", spec)
end

---@param spec ChecklistSpec
---@return FormControl
function Control.toggles(spec)
	return declare("toggles", spec)
end

---@param spec RgbaSpec
---@return FormControl
function Control.rgba(spec)
	return declare("rgba", spec)
end

---@param spec ColorSwatchSpec
---@return FormControl
function Control.color_swatch(spec)
	return declare("color_swatch", spec)
end

---@param spec ButtonSpec
---@return FormControl
function Control.button(spec)
	return declare("button", spec)
end

---@param spec ReadonlySpec
---@return FormControl
function Control.readonly(spec)
	return declare("readonly", spec)
end

---@param spec NoteSpec
---@return FormControl
function Control.note(spec)
	return declare("note", spec)
end

---@param spec ControlSpec?
---@return FormControl
function Control.rule(spec)
	return declare("rule", spec or {})
end

---@param spec ThresholdsSpec
---@return FormControl
function Control.thresholds(spec)
	return declare("thresholds", spec)
end

---@param spec ConditionsSpec
---@return FormControl
function Control.conditions(spec)
	return declare("conditions", spec)
end

---@param spec TimingSpec
---@return FormControl
function Control.timing(spec)
	return declare("timing", spec)
end

---@param spec EventCardSpec
---@return FormControl
function Control.event_card(spec)
	return declare("event_card", spec)
end

---@param spec VariableCardSpec
---@return FormControl
function Control.variable_card(spec)
	return declare("variable_card", spec)
end

---@param spec VariablesAlertSpec
---@return FormControl
function Control.variables_alert(spec)
	return declare("variables_alert", spec)
end

mod.hud_studio_form_control = Control

return Control
