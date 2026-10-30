---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_filters then
	return mod.hud_studio_block_library_filters
end

local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local Styles = mod:core(mod.hud_studio_block_library_styles, "hud/editor/elements/block_library/block_library_styles")
local Query = mod:core(mod.hud_studio_block_library_query, "hud/editor/elements/block_library/block_library_query")
local State = mod:core(mod.hud_studio_block_library_state, "hud/editor/elements/block_library/block_library_state")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local DropdownController = mod:core(mod.hud_studio_dropdown_controller, "hud/editor/elements/field/dropdown_controller")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")

---@class BlockLibraryFilters
local Filters = {}

Filters.SEARCH_TOKEN = "block_library/search"

local TAG_SEARCH_TOKEN = "block_library/tag_search"

local ANY_TAG = Query.ANY_TAG

---@param state BlockLibraryState
---@return FormControl ctrl
function Filters.search_ctrl(state)
	if not state.search_ctrl then
		state.search_ctrl = {
			token = Filters.SEARCH_TOKEN,

			plain = true,
			get = function()
				return state.search or ""
			end,

			set = function(text)
				local value = text ~= "" and text or nil
				if value == state.search then
					return
				end
				state.search = value
				state.scroll = 0
				state.accum = 0
			end,
		}
	end
	return state.search_ctrl
end

---@param state BlockLibraryState
function Filters.pull_search(state)
	if TextEdit.is_focused(Filters.SEARCH_TOKEN) then
		local typed = TextEdit.text()
		if typed ~= (state.search or "") then
			Filters.search_ctrl(state).set(typed)
		end
	end
end

---@param state BlockLibraryState
---@return table ctrl
function Filters.tag_ctrl(state)
	local ctrl = state.tag_ctrl
	if ctrl then
		return ctrl
	end
	ctrl = Control.dropdown({
		searchable = true,
		options = function()
			return Query.tag_options(state)
		end,
		get = function()
			return state.tag or ANY_TAG
		end,
		set = function(value)
			state.tag = value ~= ANY_TAG and value or nil
			State.refocus_list(state)
		end,
	})
	state.tag_ctrl = ctrl
	return ctrl
end

---@param state BlockLibraryState
---@param index integer  a row of Query.expanded_tags
function Filters.press_tag_row(state, index)
	local tag = Query.expanded_tags(state)[index]
	if not tag then
		return
	end
	local scrolled_to = state.cats.scroll
	State.select_cat(state, state.expanded)
	Filters.tag_ctrl(state).set(state.tag == tag and ANY_TAG or tag)
	state.cats.scroll = scrolled_to
end

---@param state BlockLibraryState
function Filters.sync_tags(state)
	local catalogue = BlockLibrary.catalogue()
	if state.tag_catalogue == catalogue then
		return
	end
	local was_seen = state.tag_catalogue ~= nil
	state.tag_catalogue = catalogue
	if not was_seen then

		return
	end
	state.tag_menu = nil
	if not state.tag then
		return
	end
	local cats = BlockLibrary.categories()
	local entries = BlockLibrary.entries_in(cats[state.cat])
	for i = 1, #entries do
		if Query.has_tag(entries[i], state.tag) then
			return
		end
	end
	state.tag = nil
	state.scroll = 0
	state.accum = 0
end

---@type DropdownOpts
local TAG_MENU_OPTS = { styles = Styles.DROPDOWN_STYLES }

local function edit_filter(ctrl, value)
	ctrl.set(value)
end

---@param ctx BlockLibraryCtx
---@return table
function Filters.menu_ctx(ctx)
	local state = ctx.state
	local menu = state.tag_menu_ctx
	if not menu then
		menu = {
			search_token = TAG_SEARCH_TOKEN,
			press_textbox = ctx.press_textbox,
			close = function()
				state.tag_menu = nil
			end,
			edit = edit_filter,

			opts = TAG_MENU_OPTS,
		}
		state.tag_menu_ctx = menu
	end
	menu.state = state.tag_menu
	menu.box = ctx.lay and ctx.lay.entries.filter.tag
	return menu
end

---@param state BlockLibraryState
function Filters.toggle_tag_menu(state)
	state.tag_menu = state.tag_menu == nil and DropdownController.open_state(Filters.tag_ctrl(state), TAG_SEARCH_TOKEN)
		or nil
end

mod.hud_studio_block_library_filters = Filters

return Filters
