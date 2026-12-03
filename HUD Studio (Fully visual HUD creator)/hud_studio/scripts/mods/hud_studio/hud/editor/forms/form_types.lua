---@meta

---@alias FormRowKind

---@alias FormModeId "fixed"|"fill"|"localized"|"image"|"font"|"screen"|"source"|"controls"|"signals"|"code"|"variable"|"cases"|"thresholds"|"conditions"|"sound"

---@alias ThresholdScale "percent"|"number"|"boolean"

---@alias FormTabOptsFn fun(): ButtonOpts

---@class FormControl
---@field kind FormRowKind

---@field dictionary FormControl|nil

---@field side_panel (fun(): SidePanelSpec|nil)|nil

---@field keep_open boolean|nil

---@field query_option (fun(typed: string): FormOption|nil)|nil

---@field search_placeholder string|nil
---@field label string|nil

---@field hint string|nil

---@field disabled boolean|nil
---@field text string|nil        button face text

---@field lead number|(fun(): number)|nil

---@field action string|nil

---@field id string|nil
---@field w number|fun(): number|nil

---@field tooltip string|TooltipSpec|nil

---@field trailing boolean|nil
---@field trailing_w number|nil   a trailing control's width; default two field heights

---@field outside_label boolean|nil
---@field token string|nil      focus id for text/numeric entry (unique per node)
---@field get fun():any|nil
---@field set fun(v:any)|nil
---@field value fun():string|nil  readonly/note display text

---@field wrap boolean|nil

---@field help boolean|nil

---@field multiline boolean|nil

---@field input_opts TextInputOpts|nil

---@field title string|fun():string|nil
---@field ease FormControl|nil

---@field clipboard RowClipboard|nil
---@field members FormControl[]|nil

---@field fold FormControl|nil
---@field folded (fun():boolean)|nil
---@field dimmed (fun():boolean)|nil
---@field enabled FormControl|nil
---@field remove FormControl|nil
---@field rows FormControl[][]|nil

---@field press_value fun():any|nil

---@field icon function|nil

---@field button_opts ButtonOpts|nil
---@field options FormOption[]|fun():FormOption[]|nil  dropdown options, or a function returning them (cascading)
---@field searchable boolean|nil dropdown: give the open popup a filter box (long lists)
---@field step number|nil        numeric
---@field min number|nil
---@field max number|nil
---@field decimals number|nil
---@field unit string|nil  numeric: appended to the value while the box is not focused ("%", "s")

---@field items ChecklistOption[]|nil
---@field left_label string|nil  checklist: the name drawn in its own left column

---@field right_column boolean|nil

---@field hidden fun():boolean|nil

---@field rebinds boolean|nil

---@field no_undo boolean|nil

---@field no_save boolean|nil

---@field undo_snapshot FormControl|nil

---@field channels FormControl[]|nil

---@field tab_next FormControl|nil
---@field tab_prev FormControl|nil

---@field prefix string|nil
---@field suffix string|nil
---@field affix table|nil

---@field prefix_color number[]|nil
---@field suffix_color number[]|nil

---@field owner Block|false|nil

---@field field string|nil
---@field td_spec fun():table|nil    thresholds: the spec to preview

---@field td_block boolean|nil
---@field band_scale fun():ThresholdScale|nil  thresholds: how to label the preview bar's edges

---@field cb_node table|nil
---@field cb_spec fun():table|nil    conditions: the spec to preview / open
---@field cb_threshold_slot string|nil  conditions: the threshold band whose conditions these are
---@field cb_event integer|nil       conditions: the block event whose trigger these are

---@field cb_variable (fun(): string?)|nil
---@field cb_case integer|nil

---@field reorder FormReorder|nil

---@field cb_expand fun()|nil
---@field cb_remove fun()|nil
---@field cb_negate fun()|nil
---@field cb_copy_code boolean|nil   the Builder's Copy as Code button
---@field cb_copy fun()|nil
---@field cb_paste fun()|nil

---@field ide_field string|nil
---@field ide_style boolean|nil
---@field ide_block_script boolean|nil
---@field ide_block_visible boolean|nil
---@field ide_block_scale boolean|nil
---@field ide_block_shift boolean|nil
---@field ide_block_opacity boolean|nil
---@field ide_block_conditions boolean|nil
---@field ide_block_event integer|nil  the block event (by index) whose trigger this opens
---@field ide_block_variable (fun(): string|nil)|nil  the block variable (by id, read at the press) whose code this opens
---@field ide_condition_slot string|nil
---@field ide_threshold_slot string|nil

---@field width number|fun():number|nil

---@field align_left boolean|nil

---@field height number|nil
---@field tab string|nil            tab strip button: the tab it selects (see FormTabs)
---@field tab_group string|nil      tab strip button: the strip's FormTabs.group

---@field tab_opts ButtonOpts|FormTabOptsFn|nil
---@field browse FormControl|nil     button: the path box a Texture Browser pick writes through
---@field browser_open_tooltip string|nil

---@field absorb_hidden_next boolean|nil

---@field absorb_hidden_prev boolean|nil

---@field unfolds fun(value: any):boolean|nil

---@field section string|nil

---@field gap number|nil

---@field weight number|nil

---@class ControlSpec
---@field label? string
---@field hint? string
---@field tooltip? string|TooltipSpec
---@field hidden? fun(): boolean
---@field disabled? boolean|fun(): boolean
---@field field? string            the carrier field: undo keys, hover keys, which slot a designer opens
---@field owner? Block|false
---@field lead? number|(fun(): number)
---@field gap? number
---@field height? number
---@field width? number|fun(): number
---@field align_left? boolean
---@field weight? number
---@field right_column? boolean
---@field trailing? boolean
---@field trailing_w? number
---@field absorb_hidden_next? boolean
---@field absorb_hidden_prev? boolean
---@field rebinds? boolean
---@field no_undo? boolean
---@field preview? boolean         a read-only echo of a result (Code's Value Preview): names no row clipboard
---@field undo_snapshot? FormControl
---@field quick? table             a Filters row's entry in the section's Add Filter menu (blocks/visibility.lua)

---@class TextSpec : ControlSpec
---@field get fun(): string|nil
---@field set fun(value: string)
---@field token string
---@field multiline? boolean
---@field code? boolean            multiline: bracket pairing, auto-indent, soft tabs (the Code Editor)
---@field rows? integer            multiline: the box's height in rows, grown past only by text that needs more
---@field input_opts? TextInputOpts
---@field dictionary? FormControl
---@field side_panel? fun(): SidePanelSpec|nil
---@field plain? boolean
---@field prefix? string
---@field suffix? string
---@field prefix_color? number[]
---@field suffix_color? number[]

---@class NumericSpec : ControlSpec
---@field get fun(): number|nil
---@field set fun(value: number)
---@field token string
---@field min? number
---@field max? number
---@field step? number
---@field decimals? number
---@field prefix? string
---@field suffix? string
---@field prefix_color? number[]
---@field suffix_color? number[]
---@field no_buttons? boolean  no -/+ caps: the whole cell is the typed value box (a narrow cell)
---@field tab_next? FormControl
---@field tab_prev? FormControl

---@class DropdownSpec : ControlSpec
---@field get fun(): any
---@field set fun(value: any)
---@field options FormOption[]|fun(): FormOption[]
---@field token? string
---@field searchable? boolean
---@field default_collapsed? fun(options: FormOption[], current: any): table  first-open folds (Dropdown.default_collapsed)
---@field open_value_group? boolean  false = first open shows only headers, the current value's group folded too (default true)
---@field dropdown_grid? table

---@class CheckboxSpec : ControlSpec
---@field get fun(): boolean|nil
---@field set fun(value: boolean)
---@field checkbox_opts? CheckboxOpts
---@field on_text? string   shown in place of "On"
---@field off_text? string  shown in place of "Off"
---@field unset_text? string  shown for a nil state; without it nil reads as Off

---@class ChecklistSpec : ControlSpec
---@field items ChecklistOption[]
---@field is_on fun(value: any): boolean
---@field toggle fun(value: any)
---@field left_label? string

---@class RgbaSpec : ControlSpec
---@field get fun(): number[]|nil
---@field set fun(value: number[])
---@field token string
---@field inline_picker? boolean
---@field prefix_color? number[]
---@field bare_channels? boolean   the channel boxes' plates go without their A R G B letters (a thin tinted strip)

---@class FormReorder
---@field list fun(): table[]|nil         the live list
---@field index integer                   the handle's own entry in it
---@field snapshot FormControl            the get / set pair the gesture's undo step is recorded through
---@field middle fun(index: integer): number|nil  the middle y of the list's slot `index`, as laid out

---@class ColorSwatchSpec : ControlSpec
---@field get fun(): number[]|nil

---@class ButtonSpec : ControlSpec
---@field text? string|fun(): string
---@field action? string
---@field button_opts? ButtonOpts|fun(): ButtonOpts
---@field press_value? fun(): any
---@field get? fun(): any
---@field set? fun(value: any)
---@field options? FormOption[]|fun(): FormOption[]
---@field unfolds? fun(value: any): boolean
---@field id? string
---@field w? number|fun(): number
---@field browse? FormControl
---@field tab? string
---@field tab_group? string
---@field tab_opts? ButtonOpts|FormTabOptsFn
---@field [string] any             the ide_* / cb_* target flags

---@class ReadonlySpec : ControlSpec
---@field value fun(): string|nil

---@class NoteSpec : ControlSpec

---@field value fun(): string|nil, boolean?
---@field wrap? boolean
---@field help? boolean

---@class ThresholdsSpec : ControlSpec
---@field get fun(): table|nil
---@field td_spec? fun(): table|nil
---@field td_block? boolean
---@field band_scale? fun(): ThresholdScale|nil

---@class ConditionsSpec : ControlSpec
---@field get fun(): table|nil
---@field cb_node? table
---@field cb_spec? fun(): table|nil
---@field cb_threshold_slot? string
---@field cb_event? integer
---@field cb_variable? fun(): string?
---@field cb_case? integer

---@class TimingSpec : ControlSpec
---@field title string|fun(): string
---@field ease FormControl
---@field members FormControl[]
---@field clipboard? RowClipboard
---@field icon? function

---@class EventCardSpec : ControlSpec
---@field title fun(): string
---@field folded fun(): boolean
---@field toggle_fold fun()
---@field dimmed fun(): boolean
---@field enabled FormControl
---@field run_hidden FormControl
---@field remove FormControl
---@field rows FormControl[][]

---@class VariableCardSpec : ControlSpec
---@field head FormControl[]        the type, the name, the id
---@field buttons FormControl[]     packed against the head's right end
---@field default FormControl[]     the mode, then the default's control (one shown at a time)
---@field branches FormControl[][]  a line each: its lead, then what it gives; `hidden` and `tail` (buttons at the right end) on the array
---@field winner fun(): integer     the line that gave the value: 0 the default, n the n-th branch
---@field bare_default? fun(): boolean  the default's value goes without its label (it is the whole variable)
---@field duplicate? FormControl  the Duplicate chip button, on the head's label line after the "in use" chip
---@field uses? fun(): integer  how many things read the variable: above none, the card shows its "in use" chip

---@class VariableSlotSpec : ControlSpec
---@field type FormControl  the dropdown whose pick adds a variable of that type; `hidden` on all but the next slot

---@class FormSplit : FormControl[]
---@field hidden fun():boolean|nil  layout skips the whole row while this returns true

---@field side_label boolean|nil

---@field wide_label boolean|nil

---@alias FormLabelMode nil|"reserve"|"side"

---@class FormGroup
---@field group boolean          true (marks a group row for layout)
---@field field string
---@field label string
---@field mode FormControl    the left-column binding-mode dropdown
---@field controls (FormControl|FormSplit)[]  every possible right-column control (hidden-gated by mode)
---@field hidden fun():boolean|nil   whole-group hide (e.g. under the style-patch toggle)

---@field clipboard RowClipboard|nil

---@class FormOption
---@field value any
---@field text string
---@field disabled boolean|nil  shown, but not pickable
---@field group boolean|nil     a foldable header; the `child` rows after it are its leaves
---@field child boolean|nil
---@field section boolean|nil   a plain heading
---@field display string|nil    drawn in place of `text`; a "\n" in it makes the row two lines tall
---@field search string|nil     text a query fuzzy-matches in place of the label ("" = never matches)
---@field search_note string|nil  a description a query matches by plain words
---@field selected string|nil   what the closed dropdown shows while this is picked, in place of the (group-qualified) label

---@class RowClipboardValue
---@field record table|nil  the binding record; nil = never bound
---@field statics any[]     the fixed controls' values, in row order

---@field ratio { current: Binding, max: Binding }|nil  what the spec reads off its node while it mirrors
---@field own_ratio boolean|nil  the node's type has nothing to mirror

---@class BindingRecordSlot
---@field get fun(): table|nil
---@field set fun(rec: table|nil)

---@class RowClipboard
---@field shape string   rows of one shape may trade values
---@field name string    the row's name
---@field label (fun(): string)|nil  what the row is showing right now ("Width + Height"); nil = `name`

---@field get fun(): any
---@field set fun(value: any)
---@field accepts (fun(value: any): boolean)|nil

---@field import (fun(shape: string, value: any): any)|nil
---@field rebinds boolean|nil

---@field no_undo boolean|nil
---@field owner Block|false|nil

---@field disabled (fun(): boolean)|nil

---@field code (fun(): string|nil)|nil

---@class FormSection
---@field key string
---@field title string

---@field icon EditorIconDraw|nil

---@field flat boolean|nil
---@field rows (FormControl|FormGroup|FormSplit)[]

---@field action FormControl|nil

---@field pad_top number|nil
---@field pad_bottom number|nil

---@field tab string|nil

---@class FormTabs : FormControl[]

---@field group string

---@field default string

---@field corner FormControl|nil

---@field per_row integer|nil

---@class FieldBoxParts
---@field box Rect

---@class TextBoxParts : FieldBoxParts
---@field glyph Rect|nil      the button
---@field glyph_box Rect|nil  the box narrowed for it

---@class FormLayoutOpts
---@field text_rows fun(ctrl: FormControl, content_w: number):integer|nil
---@field note_lines fun(ctrl: FormControl, content_w: number):string[]|nil
---@field text_width (fun(text: string, size: number):number|nil)|nil
---@field label_column boolean|nil
---@field tab_state table<string, string>|nil  the host's selected tab per FormTabs.group
---@field scroll number|nil  px the content under the tab strip is scrolled up by

---@class FormItem
---@field t "field"|"header"|"grouplabel"|"rect"
---@field x number
---@field y number
---@field w number
---@field h number               includes the trailing FIELD_GAP
---@field ctrl FormControl|nil   "field"

---@field label string|nil

---@field hint string|true|nil  true = the box's own live count (TextInputOpts.count)

---@field label_rect table|nil
---@field label_right boolean|nil  the label hugs label_rect's right end (an outside_label)
---@field ctrl_rect table|nil    "field": the control's own box

---@field parts table|nil

---@field popup_opts DropdownOpts|nil
---@field note_lines string[]|nil  "field": a wrap note's measured lines, reused by the draw

---@field button_opts ButtonOpts|nil

---@field on_header boolean|nil
---@field key string|nil         "header": the section key the toggle writes
---@field title string|nil       "header"
---@field open boolean|nil       "header"
---@field icon EditorIconDraw|nil  "header": the section's icon (FormSection.icon)

---@field inert boolean|nil
---@field text string|nil        "grouplabel"

---@field center_h number|nil

---@field right boolean|nil
---@field color table|nil        "rect": argb fill, or the texture's tint (nil = white)
---@field material string|nil    "rect": draw this material instead of a flat fill

---@field uv table|nil

---@field z number|nil

---@class FormHandle
---@field get fun():table|nil
---@field ensure fun():table

---@class BindingCursor
---@field get fun():table|nil       the record, or nil when none has been allocated yet
---@field ensure fun():table        the record, allocating it (and its parents) on demand

---@class NumericOpts
---@field label string|nil
---@field hidden fun():boolean|nil
---@field min number|nil
---@field max number|nil
---@field step number|nil
---@field decimals number|nil
---@field default number|nil     value used when the carrier holds nothing yet
---@field token string|nil       focus id; defaults to one derived from the carrier + key

---@class RecordOpts
---@field is_default fun(rec: table):boolean
---@field value fun():any|nil
---@field seed fun(rec: table, mode: FormModeId)|nil

---@class LibrarySaveHandle
---@field state table
---@field field string         the group's carrier field (undo / hover key)
---@field token string
---@field action string          the button action the editor dispatches
---@field label_key string       localization key for the button face
---@field name_from fun():string  the default name, from the carrier being saved
---@field workspace (fun():string?)|nil  the workspace the save lands in; My workspace when absent

---@class TransitionHandle : FormHandle
---@field prefix string
---@field hidden fun():boolean|nil  hides both rows (nothing bound for them to act on)

---@alias NodePredicate fun(node: Node): boolean

---@class FieldNumberSpec
---@field min number|nil
---@field max number|nil
---@field step number|nil
---@field decimals number|nil
---@field unit string|nil

---@field default number|FieldNumberDefault|nil

---@alias FieldNumberDefault fun(node: Node): number

---@alias FieldEnumOptions fun(node: Node): table[]
---@alias FieldEnumDefault fun(node: Node): any
---@alias FieldEnumOnSet fun(node: Node, value: any)
---@alias FieldEnumTrailing fun(node: Node): FormControl

---@class FieldEnumSpec
---@field options FieldEnumOptions

---@field default any|FieldEnumDefault|nil

---@field store "style"|nil

---@field on_set FieldEnumOnSet|nil

---@field dropdown_grid DropdownGridCtrlConfig|nil

---@field aliases table<any, any>|nil

---@field trailing FieldEnumTrailing|nil

---@alias FieldType "bool"|"color"|"vector"|"number"|"text"|"material"|"enum"|"dropdown"|"clip"

---@class FieldSpec
---@field type FieldType

---@field row_fields string[]|nil

---@field below_fields string[]|nil

---@field companion boolean|nil

---@field disabled_value any

---@field tint ProgressBarTint|nil

---@field label string|nil

---@field tooltip string|TooltipSpec|nil

---@field visible_when NodePredicate|nil

---@field disabled_when NodePredicate|nil
---@field disabled_id string|nil

---@field store "style"|nil
---@field number FieldNumberSpec|nil  type "number"
---@field enum FieldEnumSpec|nil      type "enum"

---@field no_fixed boolean|nil
---@field no_data_source boolean|nil

---@field thresholds ThresholdPayload|nil

---@field default_mode FormModeId|nil

---@field screen boolean|nil

---@field size_anchor boolean|nil
