---@meta

---@alias FormRowKind

---@alias FormModeId "fixed"|"localized"|"source"|"code"|"thresholds"|"conditions"

---@alias ThresholdScale "percent"|"number"|"boolean"

---@class FormControl
---@field kind FormRowKind
---@field label string|nil
---@field disabled boolean|nil  draws as normal but takes no input (mirrors a value owned elsewhere)
---@field text string|nil        button face text
---@field action string|nil      button semantic action the editor handles (e.g. "delete_node")
---@field tooltip string|nil     button: hover label, for a face too small to carry its wording
---@field trailing boolean|nil   laid on the previous control's line, pinned right at a fixed square width
---@field token string|nil      focus id for text/numeric entry (unique per node)
---@field get fun():any|nil
---@field set fun(v:any)|nil
---@field value fun():string|nil  readonly/note display text
---@field wrap boolean|nil       note: word-wrap the text to the column (help text) instead of one line
---@field multiline boolean|nil  text: a growing box, sized from the host's text_rows() measurement
---@field input_opts table|nil   text: per-control box colours / rich-text formatter ({ bg, bg_hover, format }); absent = shared palette, plain text
---@field button_opts table|nil   button: per-control button opts
---@field options table[]|fun():table[]|nil  dropdown options, or a function returning them (cascading)
---@field searchable boolean|nil dropdown: give the open popup a filter box (long lists)
---@field step number|nil        numeric
---@field min number|nil
---@field max number|nil
---@field decimals number|nil
---@field items table[]|nil      checklist: the option cells ({ label, is_on, set, ... }, see elements/field/checklist)
---@field left_label string|nil  checklist: the name drawn in its own left column
---@field right_column boolean|nil  plain row: laid out in the group right column (indented past the mode dropdown), so it reads as part of the group above it
---@field hidden fun():boolean|nil  layout skips the row/control while this returns true (dynamic show/hide)
---@field rebinds boolean|nil    set() changes a binding, so the host must recompile the block after
---@field no_undo boolean|nil    set() authors nothing (a picker feeding a button, a name box), so it records no undo step
---@field owner table|nil        the block this control edits, when that is NOT the selection (the Code Editor's body edits whatever it is anchored to)
---@field field string|nil       the carrier field this control belongs to -- undo keys, hover keys, and which slot the Designer / Builder / Browser opens for
---@field td_spec fun():table|nil    thresholds: the spec to preview
---@field td_block boolean|nil       thresholds: the carrier is the selected BLOCK's own record (its opacity), not a node
---@field band_scale fun():ThresholdScale|nil  thresholds: how to label the preview bar's edges
---@field cb_node table|nil          conditions: the node carrying the condition list (nil = the block)
---@field cb_spec fun():table|nil    conditions: the spec to preview / open
---@field cb_threshold_slot string|nil  conditions: the threshold band whose conditions these are
---@field cb_expand fun()|nil        conditions: row callbacks the Builder invokes (expand / add / remove / negate / copy / paste)
---@field cb_add fun()|nil
---@field cb_remove fun()|nil
---@field cb_negate fun()|nil
---@field cb_copy fun()|nil
---@field cb_paste fun()|nil
---@field ide_field string|nil       Open IDE: which target the Code Editor opens (see ide_controller for the full set)
---@field ide_style boolean|nil
---@field ide_block_script boolean|nil
---@field ide_block_visible boolean|nil
---@field ide_block_scale boolean|nil
---@field ide_block_shift boolean|nil
---@field ide_block_opacity boolean|nil
---@field ide_block_conditions boolean|nil
---@field ide_condition_slot string|nil
---@field ide_threshold_slot string|nil
---@field width number|fun():number|nil  button: its own width, for a control the layout does not

---@field browse boolean|nil         button: opens the Texture Browser for `field`
---@field browser_open_tooltip string|nil

---@class FormSplit : FormControl[]
---@field hidden fun():boolean|nil  layout skips the whole row while this returns true
---@field side_label boolean|nil    labelled layout only: the first member's label goes in the label column

---@alias FormLabelMode nil|"reserve"|"side"

---@class FormGroup
---@field group boolean          true (marks a group row for layout)
---@field field string
---@field label string
---@field mode FormControl    the left-column binding-mode dropdown
---@field controls (FormControl|FormSplit)[]  every possible right-column control (hidden-gated by mode)
---@field hidden fun():boolean|nil   whole-group hide (e.g. under the style-patch toggle)

---@class FormSection
---@field key string
---@field title string
---@field flat boolean|nil       -- no collapsible header; rows sit at the panel root, always shown
---@field rows (FormControl|FormGroup|FormSplit)[]

---@field action FormControl|nil

---@class FormLayoutOpts
---@field text_rows fun(ctrl: FormControl, content_w: number):integer|nil
---@field note_lines fun(ctrl: FormControl, content_w: number):string[]|nil
---@field label_column boolean|nil

---@class FormItem
---@field t "field"|"header"|"grouplabel"
---@field x number
---@field y number
---@field w number
---@field h number               includes the trailing FIELD_GAP
---@field ctrl FormControl|nil   "field"
---@field label string|nil      "field": the label to paint above the control; nil when the line is

---@field label_rect table|nil   "field": the line above the control (h = 0 when it has no label)
---@field ctrl_rect table|nil    "field": the control's own box
---@field parts table|nil        "field": element sub-rects, from <Element>.parts()
---@field note_lines string[]|nil  "field": a wrap note's measured lines, reused by the draw
---@field on_header boolean|nil  "field": a FormSection.action, laid inside the header bar -- the

---@field key string|nil         "header": the section key the toggle writes
---@field title string|nil       "header"
---@field open boolean|nil       "header"
---@field text string|nil        "grouplabel"
---@field center_h number|nil    "grouplabel": vertically centre the text in this height instead of top-pinning it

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

---@class TransitionHandle : FormHandle
---@field prefix string
