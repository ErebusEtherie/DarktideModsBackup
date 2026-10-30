---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_view then
	return mod.hud_studio_block_library_view
end

local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local Store = mod:core(mod.hud_studio_store, "document/store")
local LibraryPreview = mod:core(mod.hud_studio_library_preview, "document/library_preview")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local DropdownController = mod:core(mod.hud_studio_dropdown_controller, "hud/editor/elements/field/dropdown_controller")
local Captions =
	mod:core(mod.hud_studio_block_library_captions, "hud/editor/elements/block_library/block_library_captions")
local Query = mod:core(mod.hud_studio_block_library_query, "hud/editor/elements/block_library/block_library_query")
local DetailsModel =
	mod:core(mod.hud_studio_block_library_details_model, "hud/editor/elements/block_library/block_library_details_model")
local BannerModel =
	mod:core(mod.hud_studio_block_library_banner_model, "hud/editor/elements/block_library/block_library_banner_model")
local State = mod:core(mod.hud_studio_block_library_state, "hud/editor/elements/block_library/block_library_state")
local Filters = mod:core(mod.hud_studio_block_library_filters, "hud/editor/elements/block_library/block_library_filters")
local EditForm =
	mod:core(mod.hud_studio_block_library_edit_form, "hud/editor/elements/block_library/block_library_edit_form")
local DeleteMenu =
	mod:core(mod.hud_studio_block_library_delete_menu, "hud/editor/elements/block_library/block_library_delete_menu")
local Preview = mod:core(mod.hud_studio_block_library_preview, "hud/editor/elements/block_library/block_library_preview")
local WorkspaceActions = mod:core(
	mod.hud_studio_block_library_workspace_actions,
	"hud/editor/elements/block_library/block_library_workspace_actions"
)
local Organise =
	mod:core(mod.hud_studio_block_library_organise, "hud/editor/elements/block_library/block_library_organise")

---@class LibraryPanelView
---@field title string
---@field on_close_panel fun()
---@field on_press_background fun()  a press on the panel that hit nothing
---@field scroll_view ScrollView     the entry list's

---@field cats { caption: string, external: boolean }[]
---@field cat_index integer
---@field cat_tags string[]?         the folded-out category's tag rows
---@field cat_tag_active integer?    the row holding the tag filter
---@field cat_headings string[]?
---@field cats_view ScrollView
---@field sidebar_open boolean
---@field sidebar_alpha number       0..1
---@field sidebar_caption string
---@field on_toggle_sidebar fun(d: Draw)
---@field on_select_cat fun(index: integer)
---@field on_select_cat_tag fun(index: integer)
---@field new_workspace_caption string
---@field on_new_workspace fun()?

---@field header LibraryBanner?
---@field on_card_button fun(id: LibraryBannerButtonId)
---@field on_keep_updated fun(owner: string)

---@field search_ctrl table
---@field search_focused boolean

---@field on_press_textbox fun(ctrl: table, box: Rect, d: Draw)
---@field tag_ctrl table
---@field tag_open boolean
---@field on_toggle_tag fun()
---@field active_tag string?     the tag filtering the list; while set, an X beside the dropdown clears it
---@field on_clear_tag fun()
---@field draw_tag_popup fun(d: Draw, z: number)

---@field entries LibraryRow[]
---@field grid boolean
---@field grid_entries LibraryCatalogueEntry[]
---@field mode_captions { rows: string, grid: string }
---@field on_set_rows fun()
---@field on_set_grid fun()
---@field selected_id string?
---@field on_select_entry fun(entry: LibraryCatalogueEntry)

---@field organising boolean
---@field on_drag_entry fun(entry: LibraryCatalogueEntry)
---@field dragging_id string?  the entry being dragged: drawn hovered wherever it has got to
---@field tile_binds fun(entry: LibraryCatalogueEntry): LibraryDetails?
---@field tile_preview fun(entry: LibraryCatalogueEntry): string?, number?, number?
---@field previews_disabled boolean
---@field anim_id string?            the tile opening
---@field anim_prev string?          the tile closing
---@field anim_progress number       0..1
---@field on_tile_bind fun(entry: LibraryCatalogueEntry, slot: string)
---@field on_tile_add fun(entry: LibraryCatalogueEntry)

---@field details LibraryDetailsView?
---@field can_add boolean
---@field bind_to string?
---@field preview string?            the selected entry's preview image reference
---@field delete_ctrl FormControl
---@field on_add fun()
---@field on_bind fun(slot: string)
---@field on_update fun()

---@field editing boolean
---@field edit_ctrls FormControl[]
---@field edit_labels string[]
---@field edit_focused integer?
---@field edit_rows LibraryEditRow[]
---@field preview_ctrl FormControl?  the preview's image area, while editing
---@field is_focused fun(token: any): boolean
---@field on_edit fun()
---@field on_save_edit fun()

---@class LibraryViewActions
---@field add fun(ctx: BlockLibraryCtx)
---@field update fun(ctx: BlockLibraryCtx)
---@field toggle_keep_updated fun(ctx: BlockLibraryCtx, owner: string)
---@field toggle_edit fun(ctx: BlockLibraryCtx)
---@field save_edit fun(ctx: BlockLibraryCtx)
---@field delete fun(ctx: BlockLibraryCtx)
---@field capture fun(ctx: BlockLibraryCtx)
---@field delete_preview fun(ctx: BlockLibraryCtx)

---@class BlockLibraryView
local View = {}

---@param ctx BlockLibraryCtx
---@param actions LibraryViewActions
---@return LibraryPanelView
local function new_view(ctx, actions)
	local state = ctx.state

	local function deferred(action)
		return function()
			ctx.defer(action, ctx)
		end
	end
	local function now(action)
		return function()
			action(ctx)
		end
	end
	---@type LibraryPanelView
	local view = {
		on_close_panel = ctx.close,
		on_new_workspace = now(WorkspaceActions.open_new),
		on_card_button = function(id)
			ctx.defer(WorkspaceActions.press, ctx, id)
		end,

		on_keep_updated = function(owner)
			ctx.defer(actions.toggle_keep_updated, ctx, owner)
		end,
		on_press_textbox = function(ctrl, box, d)
			ctx.press_textbox(ctrl, box, d.cx, d.cy, false)
		end,
		on_toggle_tag = function()
			Filters.toggle_tag_menu(state)
		end,
		on_clear_tag = function()
			Filters.tag_ctrl(state).set(Query.ANY_TAG)
		end,

		draw_tag_popup = function(d, popup_z)
			DropdownController.draw_popup(d, Filters.menu_ctx(ctx), popup_z)
		end,
		on_toggle_sidebar = function(d)
			State.set_sidebar(state, not state.sidebar_open, d.t)
		end,
		on_select_entry = function(entry)
			State.select_entry(state, entry)
		end,
		on_drag_entry = function(entry)
			ctx.start_drag(Organise.drag(ctx, entry))
		end,

		on_press_background = function()
			if not state.editing and not state.organising then
				State.deselect(state)
			end
		end,
		on_set_rows = function()
			State.set_grid(state, false)
		end,
		on_set_grid = function()
			State.set_grid(state, true)
		end,
		tile_binds = function(entry)
			return DetailsModel.tile_binds(state, entry)
		end,
		tile_preview = LibraryPreview.thumb,

		on_tile_bind = function(entry, slot)
			if state.selected ~= entry.id then
				State.select_entry(state, entry)
			end
			state.bind_to = slot
		end,
		on_tile_add = function(entry)
			if state.selected ~= entry.id then
				State.select_entry(state, entry)
			end
			actions.add(ctx)
		end,
		on_select_cat = function(index)
			state.expanded = state.expanded ~= index and index or nil
			State.select_cat(state, index)
		end,
		on_select_cat_tag = function(index)
			Filters.press_tag_row(state, index)
		end,
		on_add = now(actions.add),
		on_bind = function(slot)
			state.bind_to = slot
		end,
		on_edit = now(actions.toggle_edit),
		on_save_edit = now(actions.save_edit),
		on_update = now(actions.update),
		is_focused = TextEdit.is_focused,
		search_ctrl = Filters.search_ctrl(state),
		cats_view = state.cats,
		scroll_view = state,
		new_workspace_caption = mod:localize("lib_workspace_new"),
		sidebar_caption = mod:localize("lib_sidebar_button"),
		delete_ctrl = DeleteMenu.ctrl(state, deferred(actions.delete)),
	}

	Preview.build_ctrl(state, deferred(actions.capture), deferred(actions.delete_preview))
	return view
end

---@param state BlockLibraryState
---@param cats LibraryCategory[]
---@return { caption: string, external: boolean }[]
local function cat_buttons(state, cats)
	local memo = state._cat_buttons
	local default = Store.default_workspace() or false
	if memo and memo.cats == cats and memo.default == default then
		return memo.buttons
	end
	local buttons = {}
	for i = 1, #cats do
		local cat = cats[i]
		local caption = Captions.cat_caption(cat)
		if cat.kind == "workspace" and (cat.workspace or false) == default then
			caption = mod.dl.icons.icons.star .. " " .. caption
		end
		buttons[i] = {
			caption = caption,
			external = cat.kind == "mod",
		}
	end
	state._cat_buttons = { cats = cats, default = default, buttons = buttons }
	return buttons
end

---@param d Draw
---@param ctx BlockLibraryCtx
---@param actions LibraryViewActions
---@param anim_progress number  0..1
---@return LibraryPanelView
function View.build(d, ctx, actions, anim_progress)
	local state = ctx.state
	local view = state.handlers
	if not view then
		view = new_view(ctx, actions)
		state.handlers = view
	end

	local cats = BlockLibrary.categories()
	local details = DetailsModel.details(state)

	local title =
		mod:localize("panel_library_title_dynamic", Captions.cat_caption(cats[state.cat]), #Query.entries(state))
	if state.status then
		title = mod:localize("panel_library_title_status", title, state.status)
	end
	view.title = title

	view.cats = cat_buttons(state, cats)
	view.cat_index = state.cat
	view.cat_tags, view.cat_tag_active = Query.expanded_tags(state)
	view.cat_headings = Captions.cat_headings()
	view.sidebar_open = state.sidebar_open == true
	view.sidebar_alpha = State.sidebar_alpha(state, d.t)

	view.header = BannerModel.banner(state)

	view.search_focused = TextEdit.is_focused(Filters.SEARCH_TOKEN)
	view.tag_ctrl = Filters.tag_ctrl(state)
	view.tag_open = state.tag_menu ~= nil
	view.active_tag = state.tag

	view.entries = Query.rows(state)
	view.grid = state.grid == true
	view.grid_entries = Query.grid_entries(state)
	view.mode_captions = Captions.mode_captions()
	view.previews_disabled = view.grid and not LibraryPreview.available()
	view.anim_id = state.anim_id
	view.anim_prev = state.anim_prev
	view.anim_progress = anim_progress
	view.selected_id = state.selected
	view.organising = state.organising == true
	view.dragging_id = state.dragging

	view.details = details
	view.can_add = details ~= nil
	view.bind_to = state.bind_to
	view.preview = Preview.image(state)

	view.editing = state.editing == true
	view.edit_ctrls = EditForm.ctrls(state)
	view.edit_labels = EditForm.labels(state)
	view.edit_focused = EditForm.focused()
	view.edit_rows = state.edit and state.edit.rows or Query.EMPTY
	view.preview_ctrl = state.editing and Preview.ctrl(state) or nil
	return view
end

mod.hud_studio_block_library_view = View

return View
