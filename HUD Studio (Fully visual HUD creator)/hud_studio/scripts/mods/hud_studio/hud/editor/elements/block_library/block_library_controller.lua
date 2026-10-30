---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_controller then
	return mod.hud_studio_block_library_controller
end

local Layout = mod:core(mod.hud_studio_block_library_layout, "hud/editor/elements/block_library/block_library_layout")
local LibraryPanel =
	mod:core(mod.hud_studio_block_library_panel_component, "hud/editor/elements/block_library/block_library_panel")
local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local Session = mod:core(mod.hud_studio_session, "document/session")
local PanelHeader = mod:core(mod.hud_studio_panel_header_component, "hud/editor/elements/panel/panel_header")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local DropdownController = mod:core(mod.hud_studio_dropdown_controller, "hud/editor/elements/field/dropdown_controller")
local Scroll = mod:core(mod.hud_studio_scroll, "hud/editor/input/scroll")
local TextMetrics = mod:core(mod.hud_studio_text_metrics, "hud/editor/input/text/text_metrics")
local ToolbarConstants = mod:core(mod.hud_studio_toolbar_constants, "hud/editor/elements/panel/toolbar_constants")
local LibraryPreview = mod:core(mod.hud_studio_library_preview, "document/library_preview")
local LibraryInsert = mod:core(mod.hud_studio_library_insert, "document/library_insert")
local Query = mod:core(mod.hud_studio_block_library_query, "hud/editor/elements/block_library/block_library_query")
local DetailsModel = mod:core(
	mod.hud_studio_block_library_details_model,
	"hud/editor/elements/block_library/block_library_details_model"
)
local BannerModel =
	mod:core(mod.hud_studio_block_library_banner_model, "hud/editor/elements/block_library/block_library_banner_model")
local EditForm =
	mod:core(mod.hud_studio_block_library_edit_form, "hud/editor/elements/block_library/block_library_edit_form")
local DeleteMenu =
	mod:core(mod.hud_studio_block_library_delete_menu, "hud/editor/elements/block_library/block_library_delete_menu")
local Preview =
	mod:core(mod.hud_studio_block_library_preview, "hud/editor/elements/block_library/block_library_preview")
local State = mod:core(mod.hud_studio_block_library_state, "hud/editor/elements/block_library/block_library_state")
local Filters =
	mod:core(mod.hud_studio_block_library_filters, "hud/editor/elements/block_library/block_library_filters")
local View = mod:core(mod.hud_studio_block_library_view, "hud/editor/elements/block_library/block_library_view")

---@class BlockLibraryCtx
---@field state BlockLibraryState?
---@field panel table            the floating panel box { id, title, x, y, w }
---@field lay LibraryLayout?     this frame's geometry, nil before the first layout
---@field ui table?              this frame's renderer, for measuring button faces
---@field defer fun(fn: function, a: any, b: any)  run fn(a, b) once this frame has drawn
---@field press_textbox fun(ctrl: table, box: Rect, cx: number, cy: number, is_numeric: boolean)
---@field close fun()
---@field reveal fun(index: integer)  select the freshly inserted block and show it in the tree
---@field open_modal fun(spec: ModalSpec)  put a dialog up over the editor
---@field close_modal fun()  close the dialog that is up, without committing it
---@field start_capture fun(capture: LibraryCapture)  enter screenshot mode (HudEditor._start_capture)
---@field start_drag fun(drag: LibraryReorderDrag)  hand the editor an Organise drag

---@class BlockLibraryController : LibraryViewActions
local LibraryController = {}

---@param focus_id string?
---@return BlockLibraryState
function LibraryController.open(focus_id)
	return State.open(focus_id)
end

---@param ctx BlockLibraryCtx
function LibraryController.close(ctx)
	if ctx.state then
		EditForm.close(ctx.state)
	end
	TextEdit.commit_if(Filters.SEARCH_TOKEN)
	LibraryPreview.clear()
end

---@param ctx BlockLibraryCtx
function LibraryController.add(ctx)
	local state = ctx.state
	local details = DetailsModel.details(state)
	if not state or not details then
		return
	end

	local result = LibraryInsert.add_entry(state.selected, details.label, details.bind_from, state.bind_to)
	if result.failed == "load" then
		state.status = mod:localize("lib_status_could_not_load")
		return
	elseif result.failed then
		state.status = mod:localize("lib_status_add_failed")
		return
	end

	if result.skipped and result.skipped > 0 then
		state.status = mod:localize("lib_status_added_skipped", result.skipped)
	elseif result.folder then
		state.status = mod:localize("lib_status_added_folder", result.added, result.folder)
	else
		state.status = mod:localize("lib_status_added")
	end
	ctx.reveal(result.last_index)
end

---@param ctx BlockLibraryCtx
function LibraryController.update(ctx)
	local state = ctx.state
	local entry = state and state.selected and BlockLibrary.get(state.selected)
	local targets = DetailsModel.updatable(entry)
	if #targets == 0 then
		return
	end

	local updated, last_block = LibraryInsert.update_copies(state.selected, entry.kind == "folder", targets)
	if updated == 0 then
		state.status = mod:localize("lib_status_update_failed")
		return
	end
	state.status = mod:localize("lib_status_updated", updated)
	ctx.reveal(Session.index_of(last_block))
end

---@param ctx BlockLibraryCtx
---@param owner string
function LibraryController.toggle_keep_updated(ctx, owner)
	local on = not BlockLibrary.keeps_updated(owner)
	BlockLibrary.set_keeps_updated(owner, on)
	if not on then
		return
	end
	local updated = LibraryInsert.keep_updated(owner)
	if updated > 0 then
		ctx.state.status = mod:localize("lib_status_updated", updated)
	end
end

---@param state BlockLibraryState?
---@return LibraryCatalogueEntry?
local function selected_user_entry(state)
	local entry = state and state.selected and BlockLibrary.get(state.selected)
	return entry and entry.origin == "user" and entry or nil
end

---@param ctx BlockLibraryCtx
function LibraryController.toggle_edit(ctx)
	local state = ctx.state
	local entry = selected_user_entry(state)
	if not entry then
		return
	end
	if state.editing then
		EditForm.close(state)
		return
	end
	DeleteMenu.reset(state)
	state.status = nil
	EditForm.open(state, entry)
end

---@param ctx BlockLibraryCtx
function LibraryController.save_edit(ctx)
	local state = ctx.state
	local entry = state and state.editing and selected_user_entry(state)
	if not entry then
		return
	end

	local ok, reason = EditForm.write_back(state, entry)
	if ok == nil then
		state.status = mod:localize("lib_status_could_not_load")
		return
	elseif not ok then
		state.status = reason and mod:localize("lib_edit_failed_reason", tostring(reason))
			or mod:localize("lib_edit_failed")
		return
	end

	EditForm.close(state)
	BlockLibrary.refresh()
	State.reselect(state)
	state.status = mod:localize("lib_edit_saved")
end

---@param ctx BlockLibraryCtx
function LibraryController.delete(ctx)
	local state = ctx.state
	local entry = selected_user_entry(state)
	if not entry then
		return
	end

	DeleteMenu.reset(state)
	EditForm.close(state)

	local ok, reason, still_listed = BlockLibrary.delete(entry.name, entry.workspace)
	if not ok then
		state.status = mod:localize("lib_status_delete_failed")
		mod.dl.log.error("block library: could not delete '%s': %s", entry.name, tostring(reason))
		return
	end

	local status = mod:localize(still_listed and "lib_status_deleted_still_listed" or "lib_status_deleted")
	if reason and not still_listed then
		mod.dl.log.error("block library: deleted '%s', but its mod's list was not updated: %s", entry.name, reason)
	end

	State.deselect(state)
	local entries = Query.entries(state)
	if entries[1] then
		State.select_entry(state, entries[1])
	end

	state.status = status
end

---@param ctx BlockLibraryCtx
function LibraryController.capture(ctx)
	local state = ctx.state
	local capture = state
		and Preview.capture_request(state, function(ok)
			state.status = mod:localize(ok and "lib_preview_saved" or "lib_preview_failed")
		end)
	if capture then
		ctx.start_capture(capture)
	end
end

---@param ctx BlockLibraryCtx
function LibraryController.delete_preview(ctx)
	local state = ctx.state
	local deleted = state and Preview.delete(state)
	if deleted ~= nil then
		state.status = mod:localize(deleted and "lib_preview_deleted" or "lib_preview_delete_failed")
	end
end

local BUTTON_TEXT_PAD = 12
local DROPDOWN_TEXT_PAD = 18

local KEEP_UPDATED_INDICATOR_W = 21

---@param state BlockLibraryState?

---@param ui table?
---@return LibraryActionWidths?
local function action_widths(state, ui)
	if not selected_user_entry(state) then
		return nil
	end
	local edit_face = state.editing and mod:localize("lib_cancel_edit") or mod:localize("lib_edit")
	return {
		edit_w = math.ceil(TextMetrics.measure(ui, edit_face)) + BUTTON_TEXT_PAD * 2,
		delete_w = ToolbarConstants.ICON_BUTTON_W,
		menu_w = math.ceil(TextMetrics.measure(ui, mod:localize("lib_confirm_delete"))) + DROPDOWN_TEXT_PAD * 2,
	}
end

local CARD_BUTTON_WIDTHS = {}

---@param banner LibraryBanner?
---@param ui table?
---@return (number|false)[]? widths  one per banner button; false for a square one
local function card_button_widths(banner, ui)
	local buttons = banner and banner.buttons
	local keep_updated = banner and banner.keep_updated
	if not (buttons or keep_updated) then
		return nil
	end
	local n = buttons and #buttons or 0
	for i = 1, n do
		CARD_BUTTON_WIDTHS[i] = not buttons[i].square
			and math.ceil(TextMetrics.measure(ui, buttons[i].caption)) + BUTTON_TEXT_PAD * 2
	end
	if keep_updated then

		n = n + 1
		CARD_BUTTON_WIDTHS[n] = math.ceil(TextMetrics.measure(ui, mod:localize("lib_keep_updated")))
			+ KEEP_UPDATED_INDICATOR_W
			+ BUTTON_TEXT_PAD
	end
	for i = n + 1, #CARD_BUTTON_WIDTHS do
		CARD_BUTTON_WIDTHS[i] = nil
	end
	return CARD_BUTTON_WIDTHS
end

---@type LibraryLayoutInput
local LAYOUT_INPUT = { x = 0, y = 0, w = 0, n_cats = 0, n_binds = 0 }

---@param ctx BlockLibraryCtx
---@return LibraryLayout?
function LibraryController.layout(ctx)
	local state = ctx.state
	if not state then
		return nil
	end
	local cats = BlockLibrary.categories()
	if state.cat > #cats then
		state.cat = 1
	end

	local banner = BannerModel.banner(state)

	DropdownController.update(Filters.menu_ctx(ctx))
	Filters.sync_tags(state)
	Filters.pull_search(state)

	local details = DetailsModel.details(state)
	local n_bind = details and #details.bind_options or 0

	local can_update = details ~= nil and (details.update_count or 0) > 0
	local _, preview_w, preview_h = Preview.image(state)

	local panel = ctx.panel

	local n_entries = state.grid and math.ceil(#Query.grid_entries(state) / Layout.GRID_COLUMNS) or #Query.rows(state)
	local input = LAYOUT_INPUT
	input.x, input.y, input.w = panel.x, panel.y, panel.w
	input.n_cats = #cats
	input.first_mod_cat = Query.first_mod_cat(cats)
	input.n_binds = n_bind
	input.with_header = banner ~= nil
	input.with_star = banner ~= nil and banner.star
	input.with_chips = (state.grid and not LibraryPreview.available()) or BannerModel.has_chips(banner)
	input.with_update = can_update
	input.actions = action_widths(state, ctx.ui)
	input.editing = state.editing == true
	input.n_entries = n_entries
	input.expanded_at = state.expanded
	input.n_tags = #Query.expanded_tags(state)
	input.cat_scroll = state.cats.scroll
	input.with_requires = details ~= nil and details.requires_line ~= nil
	input.header_button_widths = card_button_widths(banner, ctx.ui)
	input.n_edit_rows = state.edit and state.edit.rows and #state.edit.rows or 0
	input.preview_w, input.preview_h = preview_w, preview_h
	input.grid = state.grid
	local lay = Layout.layout(input)

	state.cats.scroll = lay.categories.scroll
	lay.entries.n_entries = n_entries
	lay.entries.max_scroll = Layout.max_scroll(n_entries, lay.entries.visible_rows)
	Scroll.clamp(state, lay.entries.max_scroll)
	return lay
end

---@param ctx BlockLibraryCtx
---@param d Draw
---@return boolean moved
function LibraryController.handle_scroll(ctx, d)
	local lay, state = ctx.lay, ctx.state
	if not lay or not state then
		return false
	end
	if state.tag_menu then
		DropdownController.handle_scroll(Filters.menu_ctx(ctx), d)
	end
	local cats_moved = Scroll.wheel(d, state.cats, lay.categories.max_scroll, 2)

	local entries_moved = Scroll.wheel(d, state, lay.entries.max_scroll, state.grid and 1 or 2)
	return cats_moved or entries_moved
end

---@param d Draw
---@param ctx BlockLibraryCtx
---@param z number
function LibraryController.draw(d, ctx, z)
	local lay, state = ctx.lay, ctx.state
	if not lay or not state then
		return
	end
	local anim_progress = State.tick_anim(state, d.t)
	local view = View.build(d, ctx, LibraryController, anim_progress)
	LibraryPanel.draw(d, ctx.panel, z, lay, PanelHeader.dragging(d, ctx.panel), view)
end

mod.hud_studio_block_library_controller = LibraryController

return LibraryController
