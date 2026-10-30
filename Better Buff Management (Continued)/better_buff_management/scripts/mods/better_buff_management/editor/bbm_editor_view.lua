require("scripts/ui/views/base_view")
local UIWidget = require("scripts/managers/ui/ui_widget")
local HudUtil = require("scripts/utilities/ui/hud")
-- The HUD bar spaces its icons with the vanilla buff spacing (hud_element_buff_bar.lua).
local PlayerBuffsSettings = require("scripts/ui/hud/elements/player_buffs/hud_element_player_buffs_settings")
local definition_path = "better_buff_management/scripts/mods/better_buff_management/editor/bbm_editor_view_definitions"
local BBMEditorView = class("BBMEditorView", "BaseView")

local mod = get_mod("better_buff_management")
local BarConfig = mod:io_dofile("better_buff_management/scripts/mods/better_buff_management/models/bar_config")
-- The main script's instance (mod.catalog), so the view and mod.reindex_buffs_catalog share one cache.
local Catalog = mod.catalog or mod:io_dofile("better_buff_management/scripts/mods/better_buff_management/models/catalog")
-- Shared across the io_dofile + require loads of this file, so its per-buff cache is shared too.
mod.buff_info = mod.buff_info or mod:io_dofile("better_buff_management/scripts/mods/better_buff_management/models/buff_info")
local BuffInfo = mod.buff_info

-- Keep in sync with bbm_editor_view_definitions.lua.
local BAR_ROWS, CLASS_BTNS, PK_ROWS = 10, 8, 10
local BAR_COLS, BAR_GRID_ROWS = 8, 3
local CAT_COLS, CAT_GRID_ROWS = 10, 6
local BAR_CELLS, CAT_CELLS = BAR_COLS * BAR_GRID_ROWS, CAT_COLS * CAT_GRID_ROWS

-- Preview ghosts (keep GHOSTS / GHOST_ICONS in sync with the definitions).
local GHOSTS, GHOST_ICONS = 12, 6
local GHOST_IDS, ICON_IDS = {}, {}
for i = 1, GHOSTS do GHOST_IDS[i] = "gh_" .. i end
for i = 1, GHOST_ICONS do ICON_IDS[i] = "icon_" .. i end
-- HUD bar geometry in HUD workspace units: the 'buff' node (hud_element_buff_bar_definitions
-- BUFF_SIZE) is the icon box; spacing is the vanilla horizontal_spacing.
local BUFF = 38
local BUFF_HALF = BUFF * 0.5
local SPACING = PlayerBuffsSettings.horizontal_spacing or 42
local GHOST_PAD = 3 -- frame margin around the icon extent, view units

local HUD_KEY_PREFIX = "HudElementBuffBar_"

local BARS_SETTING_ID = "bars"
local RECENT_LIMIT_SETTING_ID = "recent_buffs_display_limit"
local WORKSPACE_W, WORKSPACE_H = 1920, 1080

-- The three global toggles shown in the left column (short editor labels: bbm_opt_<id>).
local OPTIONS = { "toggle_default_bar", "leave_default_bar_alone", "group_buffs_in_categories" }

local COL_DEFAULT = { 255, 225, 225, 225 }
local COL_CUSTOM  = { 255, 255, 214, 96 }
local COL_HOVER   = { 255, 255, 255, 255 }
local SEL_EDGE    = { 255, 255, 214, 96 }
local SEL_FILL    = { 205, 120, 96, 30 }
-- Icon frames (hover = white is applied by the frame pass itself).
local FRAME_SELECTED = { 255, 255, 214, 96 }
local FRAME_ASSIGNED = { 255, 90, 110, 140 }
local FRAME_PLAIN    = { 255, 60, 60, 60 }

local function fit(text, max_chars)
	if Utf8 and Utf8.string_length(text) > max_chars then
		return Utf8.sub_string(text, 1, max_chars - 2) .. ".."
	end
	return text
end

local function set_button(b, visible, disabled)
	b.content.visible = visible
	if b.content.hotspot then
		b.content.hotspot.disabled = disabled
	end
end

local function is_assigned(buff)
	return not string.is_nil_or_whitespace(buff.bar_name)
end

-- An unloaded texture in material_values.talent_icon can crash the engine (C side, pcall does not
-- catch it), so only icons the resource system can hand out right now are ever shown. Cached per
-- path; cleared on every view enter because a package loaded since can make a miss resolvable.
local TEXTURE_OK = {}

local function icon_ok(icon)
	if type(icon) ~= "string" or icon == "" then
		return false
	end
	local ok = TEXTURE_OK[icon]
	if ok == nil then
		local called, result = pcall(Application.can_get_resource, "texture", icon)
		ok = called and result == true
		TEXTURE_OK[icon] = ok
	end
	return ok
end

local function trim(text)
	return (text or ""):match("^%s*(.-)%s*$")
end

local function LOC(self, key, ...)
	return self._mod:localize("bbm_" .. key, ...)
end

BBMEditorView.init = function (self, settings, context)
	local definitions = require(definition_path)
	BBMEditorView.super.init(self, definitions, settings, context)
	self._mod = (context and context.mod) or mod
	self._tab = "recent"
	self._search = ""
	self._search_raw = ""
	self._search_terms = {}
	self._only_unassigned = false
	self._selected = {} -- catalog selection: buff name -> true (survives tab / search / page changes)
	self._bar_selected = {} -- selection in the "buffs on this bar" grid
	self._bar_offset = 0
	self._bb_row = 0
	self._cat_row = 0
	self._cat_cells = {}
	self._bar_cells = {}
	self._icon_cache = {} -- widget name -> icon currently in its material
	self._confirm = nil -- "delete" | "reset" while waiting for the second click
	self._message = nil
	self._hover_buff = nil
	self._hover_widget = nil
	-- Structural edits only (bars added / removed / renamed, assignments, class filter, global
	-- options): the HUD is recreated after close. Position / direction / order / opacity / ADS edits are
	-- pushed live into the HUD element instead (_live_apply) and don't set this.
	self._dirty = false
	self._hud_els = {} -- bar name -> live HudElementBBMBuffBar, or false when there is none
	self._preview = false
	self._pv_slot_bar = {} -- ghost slot -> bar index
	self._drag = { slot = nil, sx = 0, sy = 0, px = 0, py = 0, moved = false }
end

BBMEditorView.on_enter = function (self)
	BBMEditorView.super.on_enter(self)
	local m = self._mod

	-- Settings are read once here; every edit writes through (mod:set) and updates this state.
	self._buffs = Catalog.load_buffs_data()
	self._alias = Catalog.alias_index(self._buffs)
	local bars = m:get(BARS_SETTING_ID)
	self._bars = type(bars) == "table" and bars or {}
	-- Normalize every config once so the working copy always has every field (a save from an older
	-- version can lack e.g. order_mode). Edits keep the values valid from here on.
	self._bar_configs = BarConfig.get_all()
	for name, cfg in pairs(self._bar_configs) do
		self._bar_configs[name] = BarConfig.normalize(cfg)
	end
	self._options = {}
	for i = 1, #OPTIONS do
		self._options[i] = m:get(OPTIONS[i]) == true
	end
	self:_read_recent_limit()
	self._sel_bar = #self._bars > 0 and 1 or nil

	-- Localized labels, built once.
	self._dir_options = {}
	for i = 1, #BarConfig.DIRECTIONS do
		local v = BarConfig.DIRECTIONS[i]
		self._dir_options[i] = { value = v, label = m:localize("buff_direction_option_" .. v) }
	end
	self._ord_options = {}
	for i = 1, #BarConfig.ORDER_MODES do
		local v = BarConfig.ORDER_MODES[i]
		self._ord_options[i] = { value = v, label = m:localize("buff_order_option_" .. v) }
	end
	self._ads_options = {}
	for i = 1, #BarConfig.ADS_MODES do
		local v = BarConfig.ADS_MODES[i]
		self._ads_options[i] = { value = v, label = m:localize("buff_ads_option_" .. v) }
	end
	-- Fall back to a capitalized internal name for any class without a class_label_<name>
	-- string (e.g. a future archetype the localization file doesn't cover yet).
	self._class_labels = {}
	for i = 1, #BarConfig.CLASS_NAMES do
		local name = BarConfig.CLASS_NAMES[i]
		local key = "class_label_" .. name
		local label = m:localize(key)
		if type(label) ~= "string" or label == "" or label == key or label:find("^<") then
			label = name:sub(1, 1):upper() .. name:sub(2)
		end
		self._class_labels[i] = label
	end

	-- Pooled widget arrays, so per-frame / per-refresh code never builds widget name strings.
	local w = self._widgets_by_name
	self._bar_row_w, self._bar_icon_w, self._cat_icon_w = {}, {}, {}
	for r = 1, BAR_ROWS do
		self._bar_row_w[r] = w["bar_" .. r]
	end
	for i = 1, BAR_CELLS do
		self._bar_icon_w[i] = w["bicon_" .. i]
	end
	for i = 1, CAT_CELLS do
		self._cat_icon_w[i] = w["cicon_" .. i]
	end
	self._ghost_w = {}
	for i = 1, GHOSTS do
		self._ghost_w[i] = w[GHOST_IDS[i]]
	end
	-- Draw lists: the editor never draws the preview widgets, preview mode draws only the ghosts,
	-- its toolbar and the shared picker.
	self._ed_draw, self._pv_draw = {}, {}
	for i = 1, #self._widgets do
		local widget = self._widgets[i]
		local name = widget.name
		local preview_only = name:find("^gh_") or name:find("^pv_")
		if not preview_only then
			self._ed_draw[#self._ed_draw + 1] = widget
		end
		if preview_only or name:find("^pk_") then
			self._pv_draw[#self._pv_draw + 1] = widget
		end
	end
	for icon in pairs(TEXTURE_OK) do
		TEXTURE_OK[icon] = nil
	end

	-- Edits made in this game state; see on_exit / mod.update.
	self._state_serial = m._state_serial
	m._bbm_view = self

	w.search_input.content.placeholder_text = LOC(self, "search_placeholder")
	w.name_input.content.placeholder_text = LOC(self, "name_placeholder")
	self:_set_name_input()

	self:_wire()
	self:_refresh()
end

BBMEditorView._read_recent_limit = function (self)
	local limit = tonumber(self._mod:get(RECENT_LIMIT_SETTING_ID)) or 30
	self._recent_limit = math.max(5, math.min(50, math.floor(limit)))
end

local function select_style(b)
	local s = b.style
	if s.frame then s.frame.selected_color = SEL_EDGE end
	if s.corner then s.corner.selected_color = SEL_EDGE end
	if s.background then s.background.selected_color = SEL_FILL end
	if s.background_gradient then s.background_gradient.selected_color = SEL_FILL end
end

-- Two-click buttons keep the double-click swallow so a quick double click cannot confirm.
local CONFIRM_BUTTONS = { btn_delete_bar = true, btn_reset = true }

BBMEditorView._wire = function (self)
	local w = self._widgets_by_name
	local function bind(id, ...)
		local b = w[id]
		if b and b.content.hotspot then
			local hotspot = b.content.hotspot
			hotspot.pressed_callback = callback(self, ...)
			-- Fast repeat clicks arrive as double clicks; without this they would be swallowed.
			if not CONFIRM_BUTTONS[id] then
				hotspot.double_click_callback = hotspot.pressed_callback
			end
		end
	end

	bind("btn_close", "cb_close")

	for r = 1, BAR_ROWS do
		bind("bar_" .. r, "cb_bar_select", r)
		select_style(self._bar_row_w[r])
	end
	bind("bar_prev", "cb_bar_page", -1)
	bind("bar_next", "cb_bar_page", 1)
	bind("btn_new_bar", "cb_new_bar")
	for i = 1, #OPTIONS do
		bind("opt_" .. i .. "_btn", "cb_option_toggle", i)
		select_style(w["opt_" .. i .. "_btn"])
	end
	bind("btn_reindex", "cb_reindex")
	bind("btn_reset", "cb_reset")

	bind("btn_rename", "cb_rename")
	bind("op_d3", "cb_opacity_step", "opacity", -25)
	bind("op_d2", "cb_opacity_step", "opacity", -10)
	bind("op_d1", "cb_opacity_step", "opacity", -1)
	bind("op_i1", "cb_opacity_step", "opacity", 1)
	bind("op_i2", "cb_opacity_step", "opacity", 10)
	bind("op_i3", "cb_opacity_step", "opacity", 25)
	bind("fade_btn", "cb_fade_toggle")
	select_style(w.fade_btn)
	bind("ft_d3", "cb_fade_step", "fade_timeout", -10)
	bind("ft_d2", "cb_fade_step", "fade_timeout", -5)
	bind("ft_d1", "cb_fade_step", "fade_timeout", -1)
	bind("ft_i1", "cb_fade_step", "fade_timeout", 1)
	bind("ft_i2", "cb_fade_step", "fade_timeout", 5)
	bind("ft_i3", "cb_fade_step", "fade_timeout", 10)
	bind("fo_d3", "cb_opacity_step", "fade_opacity", -25)
	bind("fo_d2", "cb_opacity_step", "fade_opacity", -10)
	bind("fo_d1", "cb_opacity_step", "fade_opacity", -1)
	bind("fo_i1", "cb_opacity_step", "fade_opacity", 1)
	bind("fo_i2", "cb_opacity_step", "fade_opacity", 10)
	bind("fo_i3", "cb_opacity_step", "fade_opacity", 25)
	bind("fi_d1", "cb_fade_step", "fade_in", -0.1)
	bind("fi_i1", "cb_fade_step", "fade_in", 0.1)
	bind("fx_d1", "cb_fade_step", "fade_out", -0.1)
	bind("fx_i1", "cb_fade_step", "fade_out", 0.1)
	bind("btn_preview", "cb_preview")
	bind("pv_snap", "cb_snap")
	bind("pv_dir", "cb_pv_dir_open")
	bind("pv_done", "_pv_exit")
	bind("dir_btn", "cb_dir_open")
	bind("ord_btn", "cb_ord_open")
	bind("ads_btn", "cb_ads_open")
	for i = 1, CLASS_BTNS do
		bind("cls_" .. i, "cb_class_toggle", i)
		select_style(w["cls_" .. i])
	end
	bind("btn_clear_bar", "cb_clear_bar")
	bind("btn_delete_bar", "cb_delete_bar")
	for i = 1, BAR_CELLS do
		bind("bicon_" .. i, "cb_bar_icon", i)
	end
	bind("bb_prev", "cb_bb_page", -1)
	bind("bb_next", "cb_bb_page", 1)
	bind("btn_remove_sel", "cb_remove_selected")

	bind("tab_recent", "cb_tab", "recent")
	bind("tab_all", "cb_tab", "all")
	select_style(w.tab_recent)
	select_style(w.tab_all)
	bind("btn_clear_recent", "cb_clear_recent")
	bind("btn_clear_search", "cb_clear_search")
	bind("btn_unassigned", "cb_unassigned")
	select_style(w.btn_unassigned)
	for i = 1, CAT_CELLS do
		bind("cicon_" .. i, "cb_cat_icon", i)
	end
	bind("cat_prev", "cb_cat_page", -1)
	bind("cat_next", "cb_cat_page", 1)
	bind("btn_select_vis", "cb_select_visible")
	bind("btn_deselect", "cb_deselect_all")
	bind("btn_add_sel", "cb_add_selected")

	for i = 1, PK_ROWS do
		bind("pk_row_" .. i, "_pk_pick", i)
		select_style(w["pk_row_" .. i])
	end
	bind("pk_up", "_pk_scroll", -PK_ROWS)
	bind("pk_down", "_pk_scroll", PK_ROWS)
end

-- ---------------------------------------------------------------------------
-- State helpers
-- ---------------------------------------------------------------------------

BBMEditorView._bar_name = function (self)
	return self._sel_bar and self._bars[self._sel_bar] or nil
end

-- The bar's (already normalized, see on_enter) config; a bar without one gets the defaults.
BBMEditorView._cfg = function (self, bar)
	local cfg = self._bar_configs[bar]
	if cfg == nil then
		cfg = BarConfig.normalize(nil)
		self._bar_configs[bar] = cfg
	end
	return cfg
end

-- HUD element keys are 'HudElementBuffBar_' .. to_pascal_case(name), so two names that only differ
-- in case / spacing would collide on the HUD. Compare on that key, ignoring bar `except_index`.
BBMEditorView._name_taken = function (self, name, except_index)
	local key = string.to_pascal_case(name)
	for i = 1, #self._bars do
		if i ~= except_index and string.to_pascal_case(self._bars[i]) == key then
			return true
		end
	end
	return false
end

BBMEditorView._save_bars = function (self)
	self._mod:set(BARS_SETTING_ID, self._bars)
	self._dirty = true
end

-- live_bar = a bar whose position / direction / order / opacity / ADS mode changed: pushed into its HUD
-- element now. Without it (class filter, rename, delete) the edit is structural.
BBMEditorView._save_bar_configs = function (self, live_bar)
	self._mod:set(BarConfig.SETTING_ID, self._bar_configs)
	if live_bar then
		self:_live_apply(live_bar)
	else
		self._dirty = true
	end
end

-- The bar's live HUD element (cached per session: the HUD is never rebuilt while this view is
-- open, see mod.update / on_exit). Element key = the definition class_name the main script builds.
BBMEditorView._hud_bar = function (self, bar)
	local el = self._hud_els[bar]
	if el == nil then
		local ui = Managers.ui
		local hud = ui and rawget(ui, "_hud")
		local elements = hud and rawget(hud, "_elements")
		el = elements and elements[HUD_KEY_PREFIX .. string.to_pascal_case(bar)]
		if not (el and el.apply_bar_config) then
			el = false
		end
		self._hud_els[bar] = el
	end
	return el or nil
end

-- A bar without a live element (created this session, or no HUD) falls back to the rebuild.
BBMEditorView._live_apply = function (self, bar)
	local el = self:_hud_bar(bar)
	if not (el and pcall(el.apply_bar_config, el, self:_cfg(bar))) then
		self._dirty = true
	end
end

BBMEditorView._assignments_changed = function (self)
	self._dirty = true
	self._mod:bump_buffs_data_revision()
end

-- Every callback starts here: any other action cancels a pending two-click confirm and the
-- one-shot status message.
BBMEditorView._touch = function (self)
	self._confirm = nil
	self._message = nil
end

BBMEditorView._text_inputs = function (self)
	local w = self._widgets_by_name
	return w.name_input, w.search_input
end

BBMEditorView._writing_input = function (self)
	local a, b = self:_text_inputs()
	if a.content.is_writing then
		return a
	elseif b.content.is_writing then
		return b
	end
	return nil
end

BBMEditorView._stop_writing = function (self, widget)
	local content = widget.content
	content.selected_text = nil
	content._selection_start = nil
	content._selection_end = nil
	content.is_writing = false
end

BBMEditorView._set_name_input = function (self)
	local content = self._widgets_by_name.name_input.content
	local name = self:_bar_name() or ""
	if content.is_writing then
		self:_stop_writing(self._widgets_by_name.name_input)
	end
	content.input_text = name
	content.caret_position = Utf8 and Utf8.string_length(name) + 1 or #name + 1
end

BBMEditorView._select_bar = function (self, index)
	self._sel_bar = index
	self._bar_selected = {}
	self._bb_row = 0
	if index then
		-- Keep the selected row inside the visible page.
		if index <= self._bar_offset then
			self._bar_offset = index - 1
		elseif index > self._bar_offset + BAR_ROWS then
			self._bar_offset = index - BAR_ROWS
		end
	end
	self:_set_name_input()
end

-- Catalog entries shown in the current tab, after search + "unassigned only".
BBMEditorView._build_visible = function (self)
	local list = {}
	local terms = self._search_terms
	local only_unassigned = self._only_unassigned
	-- Every search word must appear in the buff's name, title or description (so "crit chance"
	-- or "reload" finds buffs by the stat they modify).
	-- ponytail: the first non-empty search resolves the tooltip info of every catalog buff (a
	-- one-time hitch, cached after); spread over frames if it's ever noticeable.
	local function matches(buff)
		if #terms == 0 then
			return true
		end
		local text = BuffInfo.search_text(buff.name)
		for i = 1, #terms do
			if not text:find(terms[i], 1, true) then
				return false
			end
		end
		return true
	end
	local function accept(buff)
		return icon_ok(buff.icon)
			and not (only_unassigned and is_assigned(buff))
			and matches(buff)
	end

	if self._tab == "recent" then
		local recent = self._mod.get_recent_buffs() or {}
		local added = {}
		for i = 1, #recent do
			local buff = Catalog.resolve_recent(self._alias, recent[i])
			if buff and not added[buff.name] and accept(buff) then
				added[buff.name] = true
				list[#list + 1] = buff
				if #list >= self._recent_limit then
					break
				end
			end
		end
	else
		local sorted = Catalog.sorted(self._buffs)
		for i = 1, #sorted do
			if accept(sorted[i]) then
				list[#list + 1] = sorted[i]
			end
		end
	end
	return list
end

-- ---------------------------------------------------------------------------
-- Refresh
-- ---------------------------------------------------------------------------

BBMEditorView._set_icon = function (self, widget, buff, frame_color)
	local visible = buff ~= nil and icon_ok(buff.icon)
	set_button(widget, visible, not visible)
	if not visible then
		return
	end
	local icon = buff.icon
	if self._icon_cache[widget.name] ~= icon then
		self._icon_cache[widget.name] = icon
		widget.style.icon.material_values.talent_icon = icon
		widget.style.icon.material_values.gradient_map = nil
		widget.dirty = true
	end
	widget.content.frame_color = frame_color
end

BBMEditorView._refresh = function (self)
	local w = self._widgets_by_name
	if not w then
		return
	end
	local m = self._mod
	local on_label, off_label = LOC(self, "on"), LOC(self, "off")

	w.title.content.text = LOC(self, "title")
	w.btn_close.content.original_text = "X"

	-- Per-bar buff counts + the selected bar's buffs (sorted by name, the HUD's preserved order).
	local bar = self:_bar_name()
	local counts, on_bar = {}, {}
	for _, buff in pairs(self._buffs) do
		if is_assigned(buff) then
			counts[buff.bar_name] = (counts[buff.bar_name] or 0) + 1
			if buff.bar_name == bar and icon_ok(buff.icon) then
				on_bar[#on_bar + 1] = buff
			end
		end
	end
	table.sort(on_bar, function (a, b) return a.name < b.name end)

	-- Left column: bar list.
	w.bars_label.content.text = LOC(self, "bars")
	local total_bars = #self._bars
	local max_bar_offset = math.max(0, total_bars - BAR_ROWS)
	self._bar_offset = math.clamp(self._bar_offset, 0, max_bar_offset)
	for r = 1, BAR_ROWS do
		local b = self._bar_row_w[r]
		local index = self._bar_offset + r
		local name = self._bars[index]
		set_button(b, name ~= nil, name == nil)
		if name then
			b.content.original_text = string.format("%s (%d)", fit(name, 26), counts[name] or 0)
			b.content.hotspot.is_selected = index == self._sel_bar
			b.style.text.default_color = COL_DEFAULT
			b.style.text.hover_color = COL_HOVER
		end
	end
	local first = total_bars > 0 and (self._bar_offset + 1) or 0
	w.bar_page_label.content.text = string.format("%d-%d %s %d", first,
		math.min(self._bar_offset + BAR_ROWS, total_bars), LOC(self, "page_of"), total_bars)
	w.bar_prev.content.original_text = "<"
	w.bar_next.content.original_text = ">"
	set_button(w.bar_prev, true, self._bar_offset <= 0)
	set_button(w.bar_next, true, self._bar_offset >= max_bar_offset)
	w.btn_new_bar.content.original_text = LOC(self, "new_bar")

	-- Left column: global settings.
	w.settings_label.content.text = LOC(self, "settings")
	for i = 1, #OPTIONS do
		w["opt_" .. i .. "_label"].content.text = LOC(self, "opt_" .. OPTIONS[i])
		local b = w["opt_" .. i .. "_btn"]
		b.content.original_text = self._options[i] and on_label or off_label
		b.content.hotspot.is_selected = self._options[i]
	end
	w.btn_reindex.content.original_text = LOC(self, "reindex")
	w.btn_reset.content.original_text = LOC(self, self._confirm == "reset" and "reset_confirm" or "reset")

	-- Middle column: selected bar (everything hidden while no bar exists).
	local has_bar = bar ~= nil
	w.hdr_bar.content.text = LOC(self, "no_bars")
	w.hdr_bar.content.visible = not has_bar
	local cfg = has_bar and self:_cfg(bar) or nil

	for _, id in ipairs({ "name_label", "dir_label", "ord_label", "op_label", "cls_label", "fade_label", "ft_label",
		"fo_label", "fio_label", "fi_hint", "bar_buffs_label", "op_val", "bb_page_label" }) do
		w[id].content.visible = has_bar
	end
	for _, id in ipairs({ "btn_rename", "btn_preview", "fade_btn", "dir_btn", "ord_btn", "ads_btn", "btn_clear_bar", "btn_delete_bar",
		"bb_prev", "bb_next", "btn_remove_sel" }) do
		set_button(w[id], has_bar, not has_bar)
	end
	set_button(w.name_input, has_bar, not has_bar)
	if not has_bar and w.name_input.content.is_writing then
		self:_stop_writing(w.name_input)
	end

	-- enabled = false greys the stepper out (fade rows while the fade is off) but keeps it visible.
	local function stepper(p, value, text, min, max, steps, enabled)
		for part, delta in pairs(steps) do
			local b = w[p .. "_" .. part]
			local show = has_bar and delta ~= 0
			set_button(b, show, not show or enabled == false or (delta < 0 and value <= min + 1e-6) or (delta > 0 and value >= max - 1e-6))
			b.content.original_text = string.format("%+g", delta) -- %g: 0.1 steps print as "+0.1", not float noise
		end
		w[p .. "_val"].content.text = text
		w[p .. "_val"].content.visible = has_bar
	end
	local function pct(v)
		return math.floor((v or 1) * 100 + 0.5)
	end
	local PCT_STEPS = { d3 = -25, d2 = -10, d1 = -1, i1 = 1, i2 = 10, i3 = 25 }
	local opacity = cfg and pct(cfg.opacity) or 100
	stepper("op", opacity, opacity .. "%", 0, 100, PCT_STEPS)
	local fade_on = cfg ~= nil and cfg.fade_enabled
	local fade_opacity = cfg and pct(cfg.fade_opacity) or 0
	local R = BarConfig.FADE_RANGES
	local ft, fi, fx = cfg and cfg.fade_timeout or 5, cfg and cfg.fade_in or 0.25, cfg and cfg.fade_out or 1
	stepper("fo", fade_opacity, fade_opacity .. "%", 0, 100, PCT_STEPS, fade_on)
	stepper("ft", ft, string.format("%.0fs", ft), R.fade_timeout[1], R.fade_timeout[2], { d3 = -10, d2 = -5, d1 = -1, i1 = 1, i2 = 5, i3 = 10 }, fade_on)
	stepper("fi", fi, string.format("%.2fs", fi), R.fade_in[1], R.fade_in[2], { d1 = -0.1, i1 = 0.1 }, fade_on)
	stepper("fx", fx, string.format("%.2fs", fx), R.fade_out[1], R.fade_out[2], { d1 = -0.1, i1 = 0.1 }, fade_on)
	w.fade_btn.content.original_text = fade_on and on_label or off_label
	w.fade_btn.content.hotspot.is_selected = fade_on
	w.fade_label.content.text = LOC(self, "fade")
	w.ft_label.content.text = LOC(self, "fade_timeout")
	w.fo_label.content.text = LOC(self, "fade_opacity")
	w.fio_label.content.text = LOC(self, "fade_in_out")
	w.fi_hint.content.text = "/"

	w.name_label.content.text = LOC(self, "name")
	w.btn_rename.content.original_text = m:localize("rename_buff_bar_button")
	w.btn_preview.content.original_text = LOC(self, "preview")
	w.dir_label.content.text = m:localize("buff_direction_label")
	w.ord_label.content.text = m:localize("buff_order_label")
	w.op_label.content.text = LOC(self, "opacity")
	w.cls_label.content.text = m:localize("class_filter_label")
	if cfg then
		w.dir_btn.content.original_text = m:localize("buff_direction_option_" .. cfg.direction)
		w.ord_btn.content.original_text = m:localize("buff_order_option_" .. cfg.order_mode)
		w.ads_btn.content.original_text = m:localize("buff_ads_option_" .. cfg.ads_mode)
	end
	for i = 1, CLASS_BTNS do
		local b = w["cls_" .. i]
		local name = BarConfig.CLASS_NAMES[i]
		local show = has_bar and name ~= nil
		set_button(b, show, not show)
		if show then
			local on = BarConfig.class_enabled(cfg.classes, name)
			b.content.original_text = self._class_labels[i]
			b.content.hotspot.is_selected = on
			b.style.text.default_color = on and COL_CUSTOM or COL_DEFAULT
			b.style.text.hover_color = COL_HOVER
		end
	end
	w.btn_clear_bar.content.original_text = LOC(self, "clear_bar")
	w.btn_delete_bar.content.original_text = LOC(self, self._confirm == "delete" and "delete_confirm" or "delete_bar")
	set_button(w.btn_clear_bar, has_bar, not has_bar or not counts[bar])

	-- Middle column: buffs on the selected bar.
	w.bar_buffs_label.content.text = LOC(self, "bar_buffs", #on_bar)
	local bb_max = math.max(0, math.ceil(#on_bar / BAR_COLS) - BAR_GRID_ROWS)
	self._bb_row = math.clamp(self._bb_row, 0, bb_max)
	local bar_sel_count = 0
	for i = 1, BAR_CELLS do
		local buff = has_bar and on_bar[self._bb_row * BAR_COLS + i] or nil
		self._bar_cells[i] = buff
		self:_set_icon(self._bar_icon_w[i], buff, buff and self._bar_selected[buff.name] and FRAME_SELECTED or FRAME_PLAIN)
	end
	for name in pairs(self._bar_selected) do
		local buff = self._buffs[name]
		if buff and buff.bar_name == bar then
			bar_sel_count = bar_sel_count + 1
		end
	end
	local bb_pages = math.max(1, math.ceil(#on_bar / BAR_CELLS))
	w.bb_page_label.content.text = string.format("%d / %d", math.floor(self._bb_row / BAR_GRID_ROWS) + 1, bb_pages)
	w.bb_prev.content.original_text = "<"
	w.bb_next.content.original_text = ">"
	set_button(w.bb_prev, has_bar, not has_bar or self._bb_row <= 0)
	set_button(w.bb_next, has_bar, not has_bar or self._bb_row >= bb_max)
	w.btn_remove_sel.content.original_text = LOC(self, "remove_selected", bar_sel_count)
	set_button(w.btn_remove_sel, has_bar, not has_bar or bar_sel_count == 0)

	-- Right column: catalog.
	local is_recent = self._tab == "recent"
	w.tab_recent.content.original_text = LOC(self, "tab_recent")
	w.tab_recent.content.hotspot.is_selected = is_recent
	w.tab_all.content.original_text = LOC(self, "tab_all")
	w.tab_all.content.hotspot.is_selected = not is_recent
	w.btn_clear_recent.content.original_text = m:localize("clear_recent")
	set_button(w.btn_clear_recent, is_recent, not is_recent)
	w.btn_clear_search.content.original_text = m:localize("clear_search")
	set_button(w.btn_clear_search, true, self._search_raw == "")
	w.btn_unassigned.content.original_text = LOC(self, "unassigned_only")
	w.btn_unassigned.content.hotspot.is_selected = self._only_unassigned

	local visible = self:_build_visible()
	self._visible = visible
	local cat_max = math.max(0, math.ceil(#visible / CAT_COLS) - CAT_GRID_ROWS)
	self._cat_row = math.clamp(self._cat_row, 0, cat_max)
	local base = self._cat_row * CAT_COLS
	for i = 1, CAT_CELLS do
		local buff = visible[base + i]
		self._cat_cells[i] = buff
		local frame = FRAME_PLAIN
		if buff and self._selected[buff.name] then
			frame = FRAME_SELECTED
		elseif buff and is_assigned(buff) then
			frame = FRAME_ASSIGNED
		end
		self:_set_icon(self._cat_icon_w[i], buff, frame)
	end
	local cat_first = #visible > 0 and (base + 1) or 0
	w.cat_page_label.content.text = string.format("%d-%d %s %d", cat_first,
		math.min(base + CAT_CELLS, #visible), LOC(self, "page_of"), #visible)
	w.cat_prev.content.original_text = "<"
	w.cat_next.content.original_text = ">"
	set_button(w.cat_prev, true, self._cat_row <= 0)
	set_button(w.cat_next, true, self._cat_row >= cat_max)

	local selected_count = 0
	for _ in pairs(self._selected) do
		selected_count = selected_count + 1
	end
	w.cat_count.content.text = LOC(self, "selected_count", selected_count)
	w.btn_select_vis.content.original_text = LOC(self, "select_visible")
	set_button(w.btn_select_vis, true, #visible == 0)
	w.btn_deselect.content.original_text = LOC(self, "deselect_all")
	set_button(w.btn_deselect, true, selected_count == 0)
	w.btn_add_sel.content.original_text = has_bar and LOC(self, "add_selected", fit(bar, 30)) or LOC(self, "add_selected_no_bar")
	set_button(w.btn_add_sel, true, not has_bar or selected_count == 0)
	w.cat_note.content.text = is_recent and m:localize("recent_buffs_help") or ""

	self:_update_status()
	if self._preview then
		self:_pv_sync()
	end
end

-- Footer: hovered buff name, else the last action message, else the hint.
BBMEditorView._update_status = function (self)
	local text = self._message or LOC(self, "hint")
	local status = self._widgets_by_name.status
	if status.content.text ~= text then
		status.content.text = text
	end
end

-- Cheap per-frame scan of the visible icon hotspots; the tooltip is only rebuilt when the hovered
-- buff (or the cell showing it) changes.
BBMEditorView._scan_hover = function (self)
	local hovered, widget
	local cat_w, bar_w = self._cat_icon_w, self._bar_icon_w
	for i = 1, CAT_CELLS do
		local buff = self._cat_cells[i]
		if buff and cat_w[i].content.hotspot.is_hover then
			hovered, widget = buff, cat_w[i]
			break
		end
	end
	if not hovered then
		for i = 1, BAR_CELLS do
			local buff = self._bar_cells[i]
			if buff and bar_w[i].content.hotspot.is_hover then
				hovered, widget = buff, bar_w[i]
				break
			end
		end
	end
	if hovered ~= self._hover_buff or widget ~= self._hover_widget then
		self:_set_tooltip(hovered, widget)
	end
end

local TT_W, TT_PAD, TT_GAP, TT_ICON_GAP = 440, 12, 6, 12
local TT_TEXT_W = TT_W - 28
local TT_TEXTS = { "title", "subtitle", "description", "internal" }

-- Wrapped height of one tooltip text, measured like vanilla tooltips (text extents within the
-- text width; colour markup in talent / blessing descriptions is handled by the text renderer).
BBMEditorView._tt_text_height = function (self, text, style)
	local ok, _, height = pcall(self._text_size, self, text, style, { TT_TEXT_W, style.font_size }, true)
	if ok and type(height) == "number" and height > 0 then
		return math.ceil(height)
	end
	return style.font_size + 4 -- ponytail: unmeasured fallback, one line
end

-- Show the tooltip for `buff` next to `widget` (its icon cell), or hide it (buff == nil).
BBMEditorView._set_tooltip = function (self, buff, widget)
	self._hover_buff, self._hover_widget = buff, widget
	local tt = self._widgets_by_name.tooltip
	if not buff then
		tt.content.visible = false
		return
	end

	local info = BuffInfo.get(buff.name)
	local content, style = tt.content, tt.style
	content.title = info.title or ""
	content.subtitle = info.subtitle or ""
	content.description = info.description or ""
	content.internal = info.internal or ""

	local y = TT_PAD
	for i = 1, #TT_TEXTS do
		local id = TT_TEXTS[i]
		local text_style = style[id]
		local text = content[id]
		if text ~= "" then
			local height = self:_tt_text_height(text, text_style)
			text_style.offset[2] = y
			text_style.size[2] = height
			y = y + height + TT_GAP
		else
			text_style.size[2] = 0
		end
	end
	local h = y - TT_GAP + TT_PAD

	-- Right of the icon, else left; top-aligned with it, else flipped above; clamped inside root.
	local ix, iy = self:_scenegraph_position(widget.name)
	local iw, ih = self:_scenegraph_size(widget.name)
	local rw, rh = self:_scenegraph_size("root")
	local x = ix + iw / 2 + TT_ICON_GAP + TT_W / 2
	if x + TT_W / 2 > rw / 2 - 10 then
		x = ix - iw / 2 - TT_ICON_GAP - TT_W / 2
	end
	x = math.clamp(x, -rw / 2 + TT_W / 2 + 10, rw / 2 - TT_W / 2 - 10)
	local top = iy - ih / 2
	if top + h > rh / 2 - 10 then
		top = iy + ih / 2 - h
	end
	top = math.clamp(top, -rh / 2 + 10, rh / 2 - 10 - h)

	self:_set_scenegraph_size("tooltip", TT_W, h)
	self:_set_scenegraph_position("tooltip", x, top + h / 2)
	content.visible = true
end

-- ---------------------------------------------------------------------------
-- Callbacks: left column
-- ---------------------------------------------------------------------------

BBMEditorView.cb_bar_select = function (self, r)
	local index = self._bar_offset + r
	if self._bars[index] then
		self:_touch()
		self:_select_bar(index)
		self:_refresh()
	end
end

BBMEditorView.cb_bar_page = function (self, direction)
	self:_touch()
	self._bar_offset = self._bar_offset + direction * BAR_ROWS
	self:_refresh()
end

BBMEditorView.cb_new_bar = function (self)
	self:_touch()
	local n, name = 1, nil
	repeat
		name = LOC(self, "default_bar_name", n)
		n = n + 1
	until not self:_name_taken(name)
	self._bars[#self._bars + 1] = name
	self:_save_bars()
	self:_select_bar(#self._bars)
	self:_refresh()
end

-- No notify: on_setting_changed would recreate the HUD while the view is open. The deferred
-- rebuild after close (mod._pending_recreate) applies it instead.
BBMEditorView.cb_option_toggle = function (self, i)
	self:_touch()
	self._options[i] = not self._options[i]
	self._mod:set(OPTIONS[i], self._options[i])
	self._dirty = true
	self:_refresh()
end

BBMEditorView.cb_reindex = function (self)
	self:_touch()
	-- Reindex re-overlays SAVED assignments, so persist this session's edits first.
	Catalog.save_buffs_data(self._buffs)
	self._buffs = Catalog.reindex()
	self._alias = Catalog.alias_index(self._buffs)
	self._icon_cache = {}
	self._message = LOC(self, "reindexed")
	self:_refresh()
end

-- Resets every option widget to its default (not the keybind / button); asks for a second click.
BBMEditorView.cb_reset = function (self)
	if self._confirm ~= "reset" then
		self:_touch()
		self._confirm = "reset"
	else
		self:_touch()
		local m = self._mod
		local options = m:get_internal_data("options")
		local widgets = options and options.widgets or {}
		for i = 1, #widgets do
			local widget = widgets[i]
			if widget.type ~= "keybind" and widget.type ~= "button" and widget.setting_id then
				m:set(widget.setting_id, widget.default_value)
			end
		end
		for i = 1, #OPTIONS do
			self._options[i] = m:get(OPTIONS[i]) == true
		end
		self:_read_recent_limit()
		self._dirty = true
		self._message = LOC(self, "reset_done")
	end
	self:_refresh()
end

-- ---------------------------------------------------------------------------
-- Callbacks: middle column
-- ---------------------------------------------------------------------------

-- The name is the identity key everywhere, so rekey all three stores: the `bars` order array,
-- every buff's `bar_name`, and the `bar_configs` entry. Rejects empty names and duplicates.
BBMEditorView.cb_rename = function (self)
	self:_touch()
	local old_name = self:_bar_name()
	local input = self._widgets_by_name.name_input
	local new_name = trim(input.content.input_text)
	self:_stop_writing(input)
	if not old_name or new_name == old_name then
		self:_refresh()
		return
	end
	if new_name == "" or self:_name_taken(new_name, self._sel_bar) then
		self._message = LOC(self, "rename_rejected")
		self:_refresh()
		return
	end

	self._bars[self._sel_bar] = new_name
	self:_save_bars()

	local moved = false
	for _, buff in pairs(self._buffs) do
		if buff.bar_name == old_name then
			buff.bar_name = new_name
			moved = true
		end
	end
	if moved then
		self:_assignments_changed()
	end

	local cfg = self._bar_configs[old_name]
	if cfg ~= nil then
		self._bar_configs[old_name] = nil
		self._bar_configs[new_name] = cfg
		self:_save_bar_configs()
	end
	self:_set_name_input()
	self:_refresh()
end

-- key = "opacity" (in-combat cap) or "fade_opacity" (out-of-combat), both stored 0-1, stepped in %.
BBMEditorView.cb_opacity_step = function (self, key, delta)
	local bar = self:_bar_name()
	if not bar then
		return
	end
	self:_touch()
	local cfg = self:_cfg(bar)
	local pct = math.floor((cfg[key] or 1) * 100 + 0.5)
	cfg[key] = math.clamp(pct + delta, 0, 100) / 100
	self:_save_bar_configs(bar)
	self:_refresh()
end

BBMEditorView.cb_fade_toggle = function (self)
	local bar = self:_bar_name()
	if not bar then
		return
	end
	self:_touch()
	local cfg = self:_cfg(bar)
	cfg.fade_enabled = not cfg.fade_enabled
	self:_save_bar_configs(bar)
	self:_refresh()
end

-- Fade times in seconds; rounded to 0.01 so repeated 0.1 steps don't drift.
BBMEditorView.cb_fade_step = function (self, key, delta)
	local bar = self:_bar_name()
	if not bar then
		return
	end
	self:_touch()
	local cfg = self:_cfg(bar)
	local range = BarConfig.FADE_RANGES[key]
	cfg[key] = math.clamp(math.floor((cfg[key] + delta) * 100 + 0.5) / 100, range[1], range[2])
	self:_save_bar_configs(bar)
	self:_refresh()
end

BBMEditorView.cb_snap = function (self)
	local bar = self:_bar_name()
	if not bar then
		return
	end
	self:_touch()
	local cfg = self:_cfg(bar)
	cfg.pos_x = BarConfig.DEFAULT_SNAP_POS[1]
	cfg.pos_y = BarConfig.DEFAULT_SNAP_POS[2]
	self:_save_bar_configs(bar)
	self:_refresh()
end

BBMEditorView._cfg_picker = function (self, anchor_id, key, options)
	local bar = self:_bar_name()
	if not bar then
		return
	end
	self:_touch()
	local cfg = self:_cfg(bar)
	self:picker_open(anchor_id, options, cfg[key], function (value)
		cfg[key] = value
		self:_save_bar_configs(bar)
		self:_refresh()
	end, 300)
end

BBMEditorView.cb_dir_open = function (self)
	self:_cfg_picker("dir_btn", "direction", self._dir_options)
end

BBMEditorView.cb_ord_open = function (self)
	self:_cfg_picker("ord_btn", "order_mode", self._ord_options)
end

BBMEditorView.cb_ads_open = function (self)
	self:_cfg_picker("ads_btn", "ads_mode", self._ads_options)
end

-- cfg.classes is nil (all) or a map of enabled archetype names; BarConfig.toggle_class collapses
-- all-on back to nil.
BBMEditorView.cb_class_toggle = function (self, i)
	local bar = self:_bar_name()
	local name = BarConfig.CLASS_NAMES[i]
	if not bar or not name then
		return
	end
	self:_touch()
	local cfg = self:_cfg(bar)
	cfg.classes = BarConfig.toggle_class(cfg.classes, name, not BarConfig.class_enabled(cfg.classes, name))
	self:_save_bar_configs()
	self:_refresh()
end

BBMEditorView._unassign_bar = function (self, bar)
	local changed = false
	for _, buff in pairs(self._buffs) do
		if buff.bar_name == bar then
			buff.bar_name = ""
			changed = true
		end
	end
	if changed then
		self:_assignments_changed()
	end
end

BBMEditorView.cb_clear_bar = function (self)
	local bar = self:_bar_name()
	if bar then
		self:_touch()
		self:_unassign_bar(bar)
		self._bar_selected = {}
		self:_refresh()
	end
end

-- Unassigns its buffs and drops its config (so it can't resurrect on a name reuse); two clicks.
BBMEditorView.cb_delete_bar = function (self)
	local bar = self:_bar_name()
	if not bar then
		return
	end
	if self._confirm ~= "delete" then
		self:_touch()
		self._confirm = "delete"
		self:_refresh()
		return
	end
	self:_touch()
	self:_unassign_bar(bar)
	table.remove(self._bars, self._sel_bar)
	self:_save_bars()
	if self._bar_configs[bar] ~= nil then
		self._bar_configs[bar] = nil
		self:_save_bar_configs()
	end
	local count = #self._bars
	self:_select_bar(count > 0 and math.min(self._sel_bar, count) or nil)
	self:_refresh()
end

BBMEditorView.cb_bar_icon = function (self, i)
	local buff = self._bar_cells[i]
	if buff then
		self:_touch()
		self._bar_selected[buff.name] = (not self._bar_selected[buff.name]) or nil
		self:_refresh()
	end
end

BBMEditorView.cb_bb_page = function (self, direction)
	self:_touch()
	self._bb_row = self._bb_row + direction * BAR_GRID_ROWS
	self:_refresh()
end

BBMEditorView.cb_remove_selected = function (self)
	local bar = self:_bar_name()
	if not bar then
		return
	end
	self:_touch()
	local changed = false
	for name in pairs(self._bar_selected) do
		local buff = self._buffs[name]
		if buff and buff.bar_name == bar then
			buff.bar_name = ""
			changed = true
		end
	end
	self._bar_selected = {}
	if changed then
		self:_assignments_changed()
	end
	self:_refresh()
end

-- ---------------------------------------------------------------------------
-- Callbacks: right column
-- ---------------------------------------------------------------------------

BBMEditorView.cb_tab = function (self, tab)
	self:_touch()
	if self._tab ~= tab then
		self._tab = tab
		self._cat_row = 0
	end
	self:_refresh()
end

BBMEditorView.cb_clear_recent = function (self)
	self:_touch()
	self._mod.clear_recent_buffs()
	self._cat_row = 0
	self:_refresh()
end

BBMEditorView._set_search = function (self, raw)
	self._search_raw = raw
	self._search = raw:lower()
	local terms = {}
	for term in self._search:gmatch("%S+") do
		terms[#terms + 1] = term
	end
	self._search_terms = terms
	self._cat_row = 0
end

BBMEditorView.cb_clear_search = function (self)
	self:_touch()
	local input = self._widgets_by_name.search_input
	self:_stop_writing(input)
	input.content.input_text = ""
	input.content.caret_position = 1
	self:_set_search("")
	self:_refresh()
end

BBMEditorView.cb_unassigned = function (self)
	self:_touch()
	self._only_unassigned = not self._only_unassigned
	self._cat_row = 0
	self:_refresh()
end

BBMEditorView.cb_cat_icon = function (self, i)
	local buff = self._cat_cells[i]
	if buff then
		self:_touch()
		self._selected[buff.name] = (not self._selected[buff.name]) or nil
		self:_refresh()
	end
end

BBMEditorView._scroll_catalog = function (self, delta_rows)
	self._cat_row = self._cat_row + delta_rows
	self:_refresh()
end

BBMEditorView.cb_cat_page = function (self, direction)
	self:_touch()
	self:_scroll_catalog(direction * CAT_GRID_ROWS)
end

-- Selects every entry matching the current tab + filters (all pages, like v1 "Select all").
BBMEditorView.cb_select_visible = function (self)
	self:_touch()
	local visible = self._visible or {}
	for i = 1, #visible do
		self._selected[visible[i].name] = true
	end
	self:_refresh()
end

BBMEditorView.cb_deselect_all = function (self)
	self:_touch()
	self._selected = {}
	self:_refresh()
end

BBMEditorView.cb_add_selected = function (self)
	local bar = self:_bar_name()
	if not bar then
		return
	end
	self:_touch()
	local changed = false
	for name in pairs(self._selected) do
		local buff = self._buffs[name]
		if buff and buff.bar_name ~= bar then
			buff.bar_name = bar
			changed = true
		end
	end
	self._selected = {}
	if changed then
		self:_assignments_changed()
	end
	self:_refresh()
end

BBMEditorView.cb_close = function (self)
	pcall(function () Managers.ui:close_view(self.view_name) end)
end

-- ---------------------------------------------------------------------------
-- Preview mode: panel and blur hidden, every bar drawn as a ghost at its exact HUD screen spot.
-- Click a ghost to select it, drag to move, arrows nudge 1 (Shift 10); Esc / right click / Done
-- return to the editor. Layout is recomputed only on change (enter, edits, drag moves).
-- ---------------------------------------------------------------------------

-- Mirror of hud_element_buff_bar.lua _axis_offset ('center' lays out like left_right).
local function axis(direction, p)
	if direction == "right_left" then
		return -SPACING * p, 0
	elseif direction == "top_bottom" then
		return 0, SPACING * p
	elseif direction == "bottom_top" then
		return 0, -SPACING * p
	end
	return SPACING * p, 0
end

local function by_name(a, b)
	return a.name < b.name
end

BBMEditorView.cb_preview = function (self)
	self:_touch()
	local writing = self:_writing_input()
	if writing then
		self:_stop_writing(writing)
	end
	self:_set_tooltip(nil)

	-- Each bar's first GHOST_ICONS icons, in the HUD's 'preserved' order (by name); hidden
	-- buffs are left out like the HUD filter does.
	local icons = {}
	for _, buff in pairs(self._buffs) do
		if is_assigned(buff) and not buff.is_hidden and icon_ok(buff.icon) then
			local list = icons[buff.bar_name]
			if not list then
				list = {}
				icons[buff.bar_name] = list
			end
			list[#list + 1] = buff
		end
	end

	-- ponytail: first GHOSTS bars only (the selected one always included); raise GHOSTS if needed.
	local slots = self._pv_slot_bar
	for slot = 1, GHOSTS do
		slots[slot] = self._bars[slot] and slot or nil
	end
	if self._sel_bar and self._sel_bar > GHOSTS then
		slots[GHOSTS] = self._sel_bar
	end
	for slot = 1, GHOSTS do
		local gw = self._ghost_w[slot]
		local bar = slots[slot] and self._bars[slots[slot]]
		local list = bar and icons[bar] or {}
		table.sort(list, by_name)
		local n = math.min(#list, GHOST_ICONS)
		gw.content.text = bar and fit(bar, 30) or ""
		gw.content.n_icons = n
		gw.content.hotspot.is_hover = false
		for i = 1, GHOST_ICONS do
			local style = gw.style[ICON_IDS[i]]
			style.visible = i <= n
			if i <= n then
				style.material_values.talent_icon = list[i].icon
				style.material_values.gradient_map = nil
			end
		end
	end

	-- HUD bars render at the HUD scale s_h = fit scale * (hud_scale setting / 100)
	-- (Hud.hud_scale, applied by UIHud for use_hud_scale elements); this view renders at the plain
	-- fit scale s_v (its render scale). Both scenegraphs anchor at the same screen top-left
	-- (same safe-rect offset), so HUD unit u lands on pixel u * s_h and view unit v on v * s_v.
	-- A HUD point is therefore at view units u * k with k = s_h / s_v, and a cursor delta of
	-- d pixels is d / s_h HUD units.
	local s_v = self:render_scale() or RESOLUTION_LOOKUP.scale
	local ok, s_h = pcall(HudUtil.hud_scale)
	if not ok or type(s_h) ~= "number" or s_h <= 0 then
		s_h = s_v
	end
	self._pv_k = s_h / s_v
	self._pv_inv_hud = 1 / s_h
	self._pv_pos_x, self._pv_pos_y = nil, nil

	local vd = self._view_data
	if vd and self._pv_blur == nil then
		self._pv_blur = vd.game_world_blur
		vd.game_world_blur = 0
	end
	self._preview = true
	self:_refresh() -- ends in _pv_sync
end

BBMEditorView._pv_end_drag = function (self)
	local drag = self._drag
	if drag.slot then
		drag.slot = nil
		if drag.moved then
			self._mod:set(BarConfig.SETTING_ID, self._bar_configs) -- write-through once, on release
		end
	end
end

BBMEditorView._pv_exit = function (self)
	if not self._preview then
		return
	end
	self:_pv_end_drag()
	self._preview = false
	local vd = self._view_data
	if vd and self._pv_blur ~= nil then
		vd.game_world_blur = self._pv_blur
	end
	self._pv_blur = nil
	self:_refresh()
end

BBMEditorView.cb_pv_dir_open = function (self)
	self:_cfg_picker("pv_dir", "direction", self._dir_options)
end

-- Place ghost `slot` exactly over the HUD bar: same icon math as HudElementBuffBar
-- _update_buff_alignments (slot p -> axis offset, 'center' shifted by half the run and half a
-- buff node), converted to view units with k (see cb_preview). A bar with no icons keeps a
-- one-icon frame so it can still be grabbed. Category grouping gaps are not mirrored.
BBMEditorView._pv_layout_slot = function (self, slot)
	local gw = self._ghost_w[slot]
	local index = self._pv_slot_bar[slot]
	local bar = index and self._bars[index]
	if not bar then
		gw.content.visible = false
		return
	end
	local content = gw.content
	content.visible = true
	content.selected = index == self._sel_bar

	local cfg = self:_cfg(bar)
	local dir = cfg.direction
	local n = content.n_icons
	local count = n > 0 and n or 1
	local centered = dir == "center"
	local shift = centered and (count - 1) * 0.5 or 0
	local cpx = centered and BUFF_HALF or 0
	local ax, ay = axis(dir, -shift)
	local bx, by = axis(dir, count - 1 - shift)
	local min_x, min_y = math.min(ax, bx) - cpx, math.min(ay, by)
	local max_x, max_y = math.max(ax, bx) - cpx + BUFF, math.max(ay, by) + BUFF

	local k = self._pv_k
	local id = GHOST_IDS[slot]
	self:_set_scenegraph_position(id, k * (cfg.pos_x + min_x) - GHOST_PAD, k * (cfg.pos_y + min_y) - GHOST_PAD)
	self:_set_scenegraph_size(id, k * (max_x - min_x) + 2 * GHOST_PAD, k * (max_y - min_y) + 2 * GHOST_PAD)
	local size = k * BUFF
	local style = gw.style
	for i = 1, n do
		local s = style[ICON_IDS[i]]
		local tx, ty = axis(dir, (i - 1) - shift)
		s.offset[1] = k * (tx - cpx - min_x) + GHOST_PAD
		s.offset[2] = k * (ty - min_y) + GHOST_PAD
		s.size[1], s.size[2] = size, size
		s.material_values.opacity = cfg.opacity
	end
	gw.dirty = true
end

-- "X: n  Y: n", rebuilt only when the numbers change.
BBMEditorView._pv_pos_text = function (self)
	local bar = self:_bar_name()
	local cfg = bar and self:_cfg(bar)
	local x, y = cfg and cfg.pos_x or 0, cfg and cfg.pos_y or 0
	if x ~= self._pv_pos_x or y ~= self._pv_pos_y then
		self._pv_pos_x, self._pv_pos_y = x, y
		self._widgets_by_name.pv_pos.content.text = cfg and LOC(self, "preview_pos", x, y) or ""
	end
end

-- Full preview refresh (after any edit / selection change; runs from _refresh).
BBMEditorView._pv_sync = function (self)
	for slot = 1, GHOSTS do
		self:_pv_layout_slot(slot)
	end
	local w, m = self._widgets_by_name, self._mod
	local bar = self:_bar_name()
	local cfg = bar and self:_cfg(bar)
	w.pv_name.content.text = bar and fit(bar, 30) or LOC(self, "no_bars")
	self._pv_pos_x = nil
	self:_pv_pos_text()
	w.pv_snap.content.original_text = m:localize("snap_to_default_bar")
	w.pv_dir.content.original_text = cfg and m:localize("buff_direction_option_" .. cfg.direction) or ""
	w.pv_done.content.original_text = LOC(self, "preview_done")
	set_button(w.pv_snap, true, not bar)
	set_button(w.pv_dir, true, not bar)
end

-- Move the bar in `slot` to (x, y) HUD units: rounded, clamped to the workspace, pushed live into
-- the HUD element. No settings write here (callers do it once); false when nothing changed.
BBMEditorView._pv_move = function (self, slot, x, y)
	local bar = self._bars[self._pv_slot_bar[slot]]
	local cfg = self:_cfg(bar)
	x = math.clamp(math.floor(x + 0.5), 0, WORKSPACE_W)
	y = math.clamp(math.floor(y + 0.5), 0, WORKSPACE_H)
	if x == cfg.pos_x and y == cfg.pos_y then
		return false
	end
	cfg.pos_x, cfg.pos_y = x, y
	self:_live_apply(bar)
	self:_pv_layout_slot(slot)
	self:_pv_pos_text()
	return true
end

BBMEditorView._pv_input = function (self, input_service)
	local drag = self._drag
	if drag.slot then
		local cursor = input_service:get("left_hold") and input_service:get("cursor")
		if cursor then
			local inv = self._pv_inv_hud
			if self:_pv_move(drag.slot, drag.px + (cursor[1] - drag.sx) * inv, drag.py + (cursor[2] - drag.sy) * inv) then
				drag.moved = true
			end
			return
		end
		self:_pv_end_drag()
	end

	if input_service:get("back") or input_service:get("right_pressed") then
		self:_pv_exit()
		return
	end

	-- Click a ghost (topmost first; never through the toolbar): select it and start a drag.
	if input_service:get("left_pressed") and not self._widgets_by_name.pv_bg.content.hotspot.is_hover then
		for slot = GHOSTS, 1, -1 do
			local content = self._ghost_w[slot].content
			if content.visible and content.hotspot.is_hover then
				local index = self._pv_slot_bar[slot]
				if index ~= self._sel_bar then
					self:_touch()
					self:_select_bar(index)
					self:_refresh()
				end
				local cursor = input_service:get("cursor")
				if cursor then
					local cfg = self:_cfg(self._bars[index])
					drag.slot, drag.moved = slot, false
					drag.sx, drag.sy, drag.px, drag.py = cursor[1], cursor[2], cfg.pos_x, cfg.pos_y
				end
				return
			end
		end
	end

	-- Arrow keys nudge the selected bar (View service: navigate_*_pressed; Shift = select_text).
	local dx = (input_service:get("navigate_right_pressed") and 1 or 0) - (input_service:get("navigate_left_pressed") and 1 or 0)
	local dy = (input_service:get("navigate_down_pressed") and 1 or 0) - (input_service:get("navigate_up_pressed") and 1 or 0)
	if (dx ~= 0 or dy ~= 0) and self._sel_bar then
		for slot = 1, GHOSTS do
			if self._pv_slot_bar[slot] == self._sel_bar then
				local step = input_service:get("select_text") and 10 or 1
				local cfg = self:_cfg(self._bars[self._sel_bar])
				if self:_pv_move(slot, cfg.pos_x + dx * step, cfg.pos_y + dy * step) then
					self._mod:set(BarConfig.SETTING_ID, self._bar_configs)
				end
				break
			end
		end
	end
end

-- ---------------------------------------------------------------------------
-- Dropdown picker: one pooled overlay (veil + panel + rows) re-anchored under whichever field opened it.
-- Hotspots have no z-blocking, so while it is open every other hotspot (text inputs included) is
-- muted with force_disabled.
-- ---------------------------------------------------------------------------

local PK_ROW_H, PK_STEP, PK_ARROW_H, PK_PAD, PK_W_MIN = 40, 42, 30, 8, 260
local PK_WHEEL = 2
local PK_IDS = { "pk_veil", "pk_panel", "pk_up", "pk_down" }
for i = 1, PK_ROWS do
	PK_IDS[#PK_IDS + 1] = "pk_row_" .. i
end

-- options = { { value = <any>, label = "text" }, ... }; on_select(value) runs after the picker closed.
BBMEditorView.picker_open = function (self, anchor_id, options, current, on_select, width)
	if self._pk or #options == 0 then
		return
	end
	local writing = self:_writing_input()
	if writing then
		self:_stop_writing(writing)
	end
	self:_set_tooltip(nil)
	local ax, ay = self:_scenegraph_position(anchor_id)
	local aw, ah = self:_scenegraph_size(anchor_id)
	local rw, rh = self:_scenegraph_size("root")
	local total = #options
	local n = math.min(total, PK_ROWS)
	local scroll = total > n
	local w = math.min(math.max(width or aw, PK_W_MIN), 700)
	local h = PK_PAD * 2 + n * PK_STEP - (PK_STEP - PK_ROW_H) + (scroll and 2 * (PK_ARROW_H + 2) or 0)

	-- Below the field if it fits, else above; clamped inside the panel (root-centre relative).
	local x = math.clamp(ax, -rw / 2 + w / 2 + 10, rw / 2 - w / 2 - 10)
	local top = ay + ah / 2 + 4
	if top + h > rh / 2 - 10 then
		top = ay - ah / 2 - 4 - h
	end
	top = math.clamp(top, -rh / 2 + 10, rh / 2 - 10 - h)

	self:_set_scenegraph_size("pk_panel", w, h)
	self:_set_scenegraph_position("pk_panel", x, top + h / 2)
	local y = top + PK_PAD
	if scroll then
		self:_set_scenegraph_size("pk_up", w - 2 * PK_PAD, PK_ARROW_H)
		self:_set_scenegraph_position("pk_up", x, y + PK_ARROW_H / 2)
		y = y + PK_ARROW_H + 2
	end
	for i = 1, PK_ROWS do
		self:_set_scenegraph_size("pk_row_" .. i, w - 2 * PK_PAD, PK_ROW_H)
		self:_set_scenegraph_position("pk_row_" .. i, x, y + PK_ROW_H / 2 + (i - 1) * PK_STEP)
	end
	if scroll then
		y = y + n * PK_STEP
		self:_set_scenegraph_size("pk_down", w - 2 * PK_PAD, PK_ARROW_H)
		self:_set_scenegraph_position("pk_down", x, y + PK_ARROW_H / 2)
	end

	local index = 1
	for i = 1, total do
		if options[i].value == current then
			index = i
			break
		end
	end
	-- armed = false: nothing is shown or clickable until the next update, when the moved scenegraph is
	-- live (and the click that opened us cannot hit a row drawn later in this same frame).
	self._pk = { options = options, current = current, on_select = on_select, n = n, scroll = scroll,
		offset = math.clamp(index - math.ceil(n / 2), 0, total - n), armed = false }
	self:_pk_block(true)
end

BBMEditorView.picker_close = function (self)
	if not self._pk then
		return
	end
	self._pk = nil
	self._pk_unblock = true -- re-enable the panel next frame so this frame's click cannot fall through
	local w = self._widgets_by_name
	for i = 1, #PK_IDS do
		w[PK_IDS[i]].content.visible = false
	end
end

BBMEditorView._pk_block = function (self, on)
	local widgets = self._widgets
	for i = 1, #widgets do
		local widget = widgets[i]
		local hotspot = widget.content.hotspot
		if hotspot and not string.find(widget.name, "^pk_") then
			hotspot.force_disabled = on or nil
		end
	end
end

BBMEditorView._pk_refresh = function (self)
	local pk, w = self._pk, self._widgets_by_name
	local total = #pk.options
	pk.offset = math.clamp(pk.offset, 0, total - pk.n)
	w.pk_veil.content.visible = not self._preview -- the veil is panel-sized; preview has no panel
	w.pk_panel.content.visible = true
	for i = 1, PK_ROWS do
		local b = w["pk_row_" .. i]
		local o = i <= pk.n and pk.options[pk.offset + i] or nil
		b.content.visible = o ~= nil
		if o then
			local is_cur = o.value == pk.current
			b.content.original_text = o.label
			b.content.hotspot.is_selected = is_cur
			b.style.text.default_color = is_cur and COL_CUSTOM or COL_DEFAULT
			b.style.text.hover_color = COL_HOVER
		end
	end
	w.pk_up.content.visible = pk.scroll
	w.pk_up.content.original_text = "^"
	w.pk_up.content.hotspot.disabled = pk.offset <= 0
	w.pk_down.content.visible = pk.scroll
	w.pk_down.content.original_text = "v"
	w.pk_down.content.hotspot.disabled = pk.offset >= total - pk.n
end

BBMEditorView._pk_pick = function (self, i)
	local pk = self._pk
	local o = pk and pk.armed and pk.options[pk.offset + i]
	if o then
		local on_select = pk.on_select
		self:picker_close()
		on_select(o.value)
	end
end

BBMEditorView._pk_scroll = function (self, delta)
	if self._pk and self._pk.armed then
		self._pk.offset = self._pk.offset + delta
		self:_pk_refresh()
	end
end

-- Called first thing in _handle_input while the picker is open; the rest of the view gets no input.
BBMEditorView._pk_input = function (self, input_service)
	local pk = self._pk
	if not pk.armed then
		pk.armed = true
		self:_pk_refresh()
		return
	end
	local inside = self._widgets_by_name.pk_panel.content.hotspot.is_hover
	if input_service:get("back")
		or ((input_service:get("left_pressed") or input_service:get("right_pressed")) and not inside) then
		self:picker_close()
		return
	end
	local ok, axis = pcall(input_service.get, input_service, "scroll_axis")
	local scroll = ok and axis and axis[2] or 0
	if scroll ~= 0 and pk.scroll then
		self:_pk_scroll(scroll > 0 and -PK_WHEEL or PK_WHEEL)
	end
end

-- ---------------------------------------------------------------------------

-- view_data: UIViewHandler passes its per-view record as a 4th argument; preview mode edits its
-- game_world_blur (read by the handler every frame) to turn the blur off.
BBMEditorView.update = function (self, dt, t, input_service, view_data)
	self._view_data = view_data
	-- Live search: compare the field to the last seen value (the input's own passes edit
	-- content.input_text during draw), not per-keystroke callbacks.
	local w = self._widgets_by_name
	if w then
		local raw = w.search_input.content.input_text or ""
		if raw ~= self._search_raw then
			self:_set_search(raw)
			self:_refresh()
		end
		if not self._pk and not self._preview then
			self:_scan_hover()
		end
	end
	return BBMEditorView.super.update(self, dt, t, input_service)
end

BBMEditorView._handle_input = function (self, input_service, dt, t)
	if not input_service or input_service:is_null_service() then
		return
	end

	if self._pk_unblock then
		self._pk_unblock = nil
		self:_pk_block(false)
	end
	if self._pk then
		self:_pk_input(input_service)
		return
	end
	if self._preview then
		self:_pv_input(input_service)
		return
	end

	-- While a text field has focus: Esc / a click elsewhere only unfocus it, Enter commits a
	-- rename, and nothing else (close, wheel) reacts to the keys being typed.
	local writing = self:_writing_input()
	if writing then
		if input_service:get("back") then
			self:_stop_writing(writing)
		elseif input_service:get("confirm_pressed") then
			self:_stop_writing(writing)
			if writing == self._widgets_by_name.name_input then
				self:cb_rename()
			end
		elseif (input_service:get("left_pressed") or input_service:get("right_pressed"))
			and not writing.content.hotspot.is_hover then
			self:_stop_writing(writing)
		end
		return
	end

	if input_service:get("back") then
		self:cb_close()
		return
	end

	if self:using_cursor_navigation() and self._widgets_by_name.cat_area.content.hotspot.is_hover then
		local ok, axis = pcall(input_service.get, input_service, "scroll_axis")
		local scroll = ok and axis and axis[2] or 0
		if scroll ~= 0 then
			self:_scroll_catalog(scroll > 0 and -1 or 1)
		end
	end
end

BBMEditorView._draw_widgets = function (self, dt, t, input_service, ui_renderer, render_settings)
	local widgets = (self._preview and self._pv_draw) or self._ed_draw or self._widgets
	for i = 1, #widgets do
		UIWidget.draw(widgets[i], ui_renderer)
	end
end

BBMEditorView.on_exit = function (self)
	self:_pv_end_drag() -- a drag cut short by a close still persists its position
	-- Assignments were edited in place on the catalog's buffs_data; persist them once here
	-- (bars / bar_configs / options were written through on each edit).
	if self._buffs then
		Catalog.save_buffs_data(self._buffs)
	end
	-- Tag the rebuild with the game state the edits were made in: if the view is closed late (after
	-- on_game_state_changed bumped the serial), mod.update drops it instead of rebuilding a new HUD.
	if self._dirty then
		self._mod._pending_recreate = self._state_serial
	end
	if self._mod._bbm_view == self then
		self._mod._bbm_view = nil
	end
	BBMEditorView.super.on_exit(self)
end

return BBMEditorView
