
local mod = get_mod("hud_studio")

if mod.hud_studio_buff_picker then
	return mod.hud_studio_buff_picker
end

local C = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local Table = mod:core(mod.hud_studio_table_component, "hud/editor/elements/table/table")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local TextInput = mod:core(mod.hud_studio_text_input_component, "hud/editor/elements/field/text_input")
local Kinds = mod:core(mod.hud_studio_field_kinds, "hud/editor/elements/field/kinds")
local Checkbox = mod:core(mod.hud_studio_checkbox_component, "hud/editor/elements/field/checkbox")
local Tooltip = mod:core(mod.hud_studio_tooltip_component, "hud/editor/elements/tooltip/tooltip")
local Band = mod:core(mod.hud_studio_layout_band,"hud/editor/elements/layout/band")
local SidePanel = mod:core(mod.hud_studio_side_panel_component, "hud/editor/elements/panel/side_panel")
local CompositeMaterial = mod:core(mod.hud_studio_composite_material, "blocks/composite_material")
local MaterialDeps = mod:core(mod.hud_studio_material_deps, "document/material_deps")
local Buff = mod:core(mod.hud_studio_player_buff_read, "sources/player/reads/buff_read")
local Catalog = mod:core(mod.hud_studio_buff_catalog, "hud/editor/elements/buff_picker/buff_catalog")
local RecentBuffs = mod:core(mod.hud_studio_recent_buffs, "sources/player/reads/recent_buffs")

local pairs = pairs
local table_sort = table.sort
local player_local_player_unit = mod.dl.player.local_player_unit
local buff_list = Buff.list
local recent_buffs_list = RecentBuffs.list
local material_deps_ready_to_draw = MaterialDeps.ready_to_draw
local composite_material_resolve = CompositeMaterial.resolve
local band_reset = Band.reset
local band_right = Band.right
local band_rest = Band.rest
local text_edit_is_focused = TextEdit.is_focused
local text_edit_text = TextEdit.text
local text_input_draw = TextInput.draw
local kinds_draw_dropdown = Kinds.draw_dropdown
local table_prepare = Table.prepare
local table_draw = Table.draw
local scroll_wheel = Scroll.wheel

local COLOR = C.COLOR
local FIELD_H = C.PANEL.FIELD_H
local ICON = 18 
local GAP = 4
local TEXT_SIZE = 12
local WHEEL_LINES = 3
local RECENT_HEADER = mod:localize("buff_picker_category_recent")
local FILTER_W = 170
local SHOW_ALL_W = 100
local SEARCH_TOKEN = "hud_studio_buff_search"
local SEARCH_OPTS = { id = SEARCH_TOKEN, placeholder = mod:localize("search_placeholder") }

---@class BuffPickerSpec : SidePanelSpec
---@field ctrl FormControl  the Buff ID box a pick writes

---@type BuffPickerPlacement[]|nil
local all = nil
---@type table<string, BuffPickerEntry>
local by_id = {}

---@type table<boolean, table>
local built_catalogues = {}

local gear_rows = nil

local ACCEPT = {
	all = function()
		return true
	end,
	gear = function(entry)
		return gear_rows ~= nil and gear_rows[entry] == true
	end,
	melee_blessing = function(entry)
		return entry.melee == true
	end,
	ranged_blessing = function(entry)
		return entry.ranged == true
	end,
	negative = function(entry)
		return entry.negative == true
	end,
}
for i = 1, #Catalog.CATEGORY_ORDER do
	local category = Catalog.CATEGORY_ORDER[i]
	ACCEPT[category] = function(entry)
		return entry.category == category
	end
end

local function class_accept(class)
	local key = "class:" .. class
	if not ACCEPT[key] then
		ACCEPT[key] = function(entry)
			return entry.class == class
		end
	end
	return ACCEPT[key]
end

local function option(value)
	return { value = value, text = mod:localize("buff_picker_filter_" .. value) }
end

local function section(key)
	return { text = mod:localize("buff_picker_filter_section_" .. key), section = true }
end

local filter_options = nil
local function build_filter_options()
	local rows = { option("all"), option("recent"), option("on_you") }
	rows[#rows + 1] = section("classes")
	rows[#rows + 1] = { value = "class:yours", text = mod:localize("buff_picker_filter_your_class") }
	rows[#rows + 1] = option("talents")
	for _, name in ipairs(Catalog.class_order()) do
		rows[#rows + 1] = { value = "class:" .. name, text = Catalog.class_name(name) }
	end
	rows[#rows + 1] = section("gear")
	rows[#rows + 1] = option("gear")
	rows[#rows + 1] = option("melee_blessing")
	rows[#rows + 1] = option("ranged_blessing")
	rows[#rows + 1] = section("other")
	for _, key in ipairs({ "stimms", "negative" }) do
		rows[#rows + 1] = option(key)
	end
	return rows
end

local picked_id = nil
local function pick(row)
	picked_id = row.buff_id
end

local function entry_cell(entry)
	local cell = entry.cell
	if not cell then
		cell = {
			text = entry.text,
			slot_draw = function(d, cell_x, cell_y, cell_w, cell_h, cell_z)
				local icon = entry.icon
				if icon and material_deps_ready_to_draw(icon.material) then
					local material = composite_material_resolve(d.ui_renderer, icon)
					if material then
						d:texture(material, cell_x, cell_y + (cell_h - ICON) * 0.5, cell_z, ICON, ICON)
					end
				end
				d:text_left_fit(entry.text, TEXT_SIZE, cell_x + ICON + GAP, cell_y, cell_z, cell_w - ICON - GAP, cell_h, COLOR.ROW_TEXT)
			end,
		}
		entry.cell = cell
	end
	return cell
end

local rows_by_prefix = {}
local function entry_row(entry, prefix)
	local rows = rows_by_prefix[prefix]
	if not rows then
		rows = {}
		rows_by_prefix[prefix] = rows
	end
	local row = rows[entry]
	if not row then
		row = {
			key = prefix .. entry.id,
			cells = { entry_cell(entry) },
			on_click = pick,
			buff_id = entry.id,
			tooltip = entry.id,
			search = entry.id,
		}
		rows[entry] = row
	end
	return row
end

---@return TableRow[]
local function category_rows(accept)
	local rows, heading_rows = {}, {}
	for i = 1, #all do
		local placement = all[i]
		if accept(placement.entry) then
			local siblings, key = rows, "category"
			local path = placement.path
			for level = 1, #path do
				key = key .. "/" .. path[level].key
				local heading_row = heading_rows[key]
				if not heading_row then
					heading_row = { key = key, cells = { path[level].text }, children = {} }
					heading_rows[key] = heading_row
					siblings[#siblings + 1] = heading_row
				end
				siblings = heading_row.children
			end
			siblings[#siblings + 1] = entry_row(placement.entry, key .. "/")
		end
	end
	return rows
end

local on_you_now, recent_rest, seen = {}, {}, {}

local function clear(list)
	for i = #list, 1, -1 do
		list[i] = nil
	end
end

local function by_order(a, b)
	return (a.order or math.huge) < (b.order or math.huge)
end

local function add(list, entry)
	if entry and not seen[entry] then
		seen[entry] = true
		list[#list + 1] = entry
	end
end

---@param with_recent boolean  fill recent_rest too (not just On You Now)
---@param show_all boolean  list every buff on you, not just the ones the bar shows
local function fill_live(with_recent, show_all)
	clear(on_you_now)
	clear(recent_rest)
	for entry in pairs(seen) do
		seen[entry] = nil
	end
	local buffs = buff_list(player_local_player_unit())
	for i = 1, buffs and #buffs or 0 do
		if show_all or buffs[i]:has_hud() then
			add(on_you_now, by_id[buffs[i]:template_name()])
		end
	end
	if with_recent then
		local recent = recent_buffs_list()
		for i = 1, #recent do
			add(recent_rest, by_id[recent[i]])
		end
	end
	table_sort(on_you_now, by_order)
	table_sort(recent_rest, by_order)
end

local RECENT_KEY = "recent"
local ON_YOU_KEY = "on_you"
local ON_YOU_HEADER = mod:localize("buff_picker_filter_on_you")

local state = {
	search = "",
	filter = "all",
	show_all = false,
	model = {
		id = "buff_picker",
		rows = {},
		view = { scroll = 0, accum = 0, open = { [RECENT_KEY] = true } },
	},

	built_for = nil,
	built_categories = nil,
	live_ids = {},
}

local search_ctrl = {
	token = SEARCH_TOKEN,
	plain = true,
	get = function()
		return state.search
	end,
	set = function(text)
		state.search = text or ""
	end,
	rect = {},
}

local filter_ctrl = {
	plain = true,
	rect = {},
	get = function()
		return state.filter
	end,
	set = function(value)
		state.filter = value
		state.model.view.scroll = 0
	end,
	options = function()
		filter_options = filter_options or build_filter_options()
		return filter_options
	end,
}

local SHOW_ALL_TEXT = mod:localize("buff_picker_show_all")
local show_all_ctrl = {
	on_text = SHOW_ALL_TEXT,
	off_text = SHOW_ALL_TEXT,
	tooltip = { id = "buff_picker_show_all" },
	get = function()
		return state.show_all
	end,
}
local SHOW_ALL_PARTS = { box = {} }

local categories_for = {}

---@param show_all boolean
local function use_catalogue(show_all)
	local catalogue = built_catalogues[show_all]
	if not catalogue then
		local ok, list, rows_by_id = pcall(Catalog.build, show_all)
		if not ok then
			mod.dl.log.error("Buff picker: building the catalogue failed: %s", tostring(list))
		end
		catalogue = { ok and list or {}, ok and rows_by_id or {} }
		built_catalogues[show_all] = catalogue
	end
	if all ~= catalogue[1] then
		all, by_id = catalogue[1], catalogue[2]

		categories_for, gear_rows, state.built_for = {}, nil, nil
	end
end
---@return TableRow[]
local function catalogue_rows(filter_value)
	if filter_value == "gear" then
		local rows = Catalog.gear_rows(by_id)
		if rows ~= gear_rows then
			gear_rows, categories_for.gear = rows, nil
		end
	elseif filter_value == "class:yours" then
		local class = Catalog.local_class()
		filter_value = class and ("class:" .. class) or "none"
	end
	local rows = categories_for[filter_value]
	if not rows then
		local accept = ACCEPT[filter_value]
		if not accept and filter_value:find("^class:") then
			accept = class_accept(filter_value:sub(7))
		end
		rows = accept and category_rows(accept) or {}
		categories_for[filter_value] = rows
	end
	return rows
end

local LIVE_SPLIT = "|"
local function note_id(ids, index, id)
	if ids[index] ~= id then
		ids[index] = id
		return true
	end
	return false
end
local function live_changed()
	local ids, count, changed = state.live_ids, 0, false
	for i = 1, #on_you_now do
		count = count + 1
		changed = note_id(ids, count, on_you_now[i].id) or changed
	end
	count = count + 1
	changed = note_id(ids, count, LIVE_SPLIT) or changed
	for i = 1, #recent_rest do
		count = count + 1
		changed = note_id(ids, count, recent_rest[i].id) or changed
	end
	for i = #ids, count + 1, -1 do
		ids[i] = nil
		changed = true
	end
	return changed
end

---@param key_prefix string  "" at the top level, or the Recent heading's key path
---@return TableRow[]
local function recent_rows(key_prefix)
	local rows = {}
	if #on_you_now > 0 then
		local group_key = key_prefix .. ON_YOU_KEY
		local group = { key = group_key, cells = { ON_YOU_HEADER }, children = {}, always_open = true }
		for i = 1, #on_you_now do
			group.children[i] = entry_row(on_you_now[i], group_key .. "/")
		end
		rows[1] = group
	end
	for i = 1, #recent_rest do
		rows[#rows + 1] = entry_row(recent_rest[i], key_prefix .. RECENT_KEY .. "/")
	end
	return rows
end

local function update_rows(filter_value)
	local model = state.model
	local live_filter = filter_value == "recent" or filter_value == "on_you"
	if live_filter or filter_value == "all" then
		pcall(fill_live, filter_value ~= "on_you", state.show_all)
	else
		clear(on_you_now)
		clear(recent_rest)
	end
	local categories = not live_filter and catalogue_rows(filter_value) or nil
	local changed = live_changed()
	if not changed and state.built_for == filter_value and state.built_categories == categories then
		return
	end
	state.built_for, state.built_categories = filter_value, categories
	local rows
	if filter_value == "on_you" then
		rows = {}
		for i = 1, #on_you_now do
			rows[i] = entry_row(on_you_now[i], ON_YOU_KEY .. "/")
		end
	elseif filter_value == "recent" then
		rows = recent_rows("")
	else
		rows = {}
		local recent = recent_rows(RECENT_KEY .. "/")
		if #recent > 0 then
			rows[1] = { key = RECENT_KEY, cells = { RECENT_HEADER }, children = recent }
		end
		for i = 1, #categories do
			rows[#rows + 1] = categories[i]
		end
	end
	model.rows = rows
	model.empty_text = mod:localize(filter_value == "recent" and "buff_picker_recent_empty" or "buff_picker_empty")
end

local BuffPicker = {}

local BAND = {}

---@param d Draw
---@param spec BuffPickerSpec
---@param ctx FieldCtx|nil
local function draw(d, spec, x, y, w, h, z, ctx)

	band_reset(BAND, x, w, 0, GAP)
	local filter_x = band_right(BAND, FILTER_W)
	local show_all_x = band_right(BAND, SHOW_ALL_W)
	local search_x, search_w = band_rest(BAND)
	local show_all_box = SHOW_ALL_PARTS.box
	show_all_box.x, show_all_box.y, show_all_box.w, show_all_box.h = show_all_x, y, SHOW_ALL_W, FIELD_H
	local show_all_pressed, show_all_hovered = Checkbox.draw(d, show_all_ctrl, SHOW_ALL_PARTS, z)
	if show_all_pressed then
		state.show_all = not state.show_all
		state.model.view.scroll = 0
	end
	if show_all_hovered then
		Tooltip.draw(d, show_all_ctrl.tooltip)
	end
	local search = search_ctrl.rect
	search.x, search.y, search.w, search.h = search_x, y, search_w, FIELD_H
	local focused = text_edit_is_focused(SEARCH_TOKEN)
	local pressed, _, input = text_input_draw(d, search_ctrl, search, focused, z, SEARCH_OPTS)
	if pressed and ctx then
		ctx.press_textbox(search_ctrl, input, false)
	end
	local filter_box = filter_ctrl.rect
	filter_box.x, filter_box.y, filter_box.w, filter_box.h = filter_x, y, FILTER_W, FIELD_H
	kinds_draw_dropdown(d, filter_ctrl, filter_box, z)

	use_catalogue(state.show_all)
	update_rows(state.filter)
	local model = state.model
	local query = focused and text_edit_text() or state.search
	local list_y = y + FIELD_H + GAP
	local lay = table_prepare(model, query, x, list_y, w, h - FIELD_H - GAP, d.ui_renderer)

	scroll_wheel(d, model.view, lay.max_scroll, WHEEL_LINES)
	picked_id = nil
	table_draw(d, lay, z)

	local picked = picked_id
	if picked then
		picked_id = nil

		if TextEdit.is_focused(spec.ctrl.token) then
			TextEdit.cancel()
		end

		if ctx then
			ctx.edit(spec.ctrl, picked)
		end
		SidePanel.close()
	end
end

local function on_close()
	if TextEdit.is_focused(SEARCH_TOKEN) then
		TextEdit.cancel()
	end
end

---@param ctrl FormControl  the box
---@return BuffPickerSpec
function BuffPicker.new(ctrl)
	return { title = mod:localize("buff_picker_title"), draw = draw, ctrl = ctrl, on_close = on_close }
end

mod.hud_studio_buff_picker = BuffPicker

return BuffPicker
