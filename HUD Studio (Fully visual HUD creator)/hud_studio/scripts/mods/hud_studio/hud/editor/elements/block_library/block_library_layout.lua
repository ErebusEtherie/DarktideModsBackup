---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_layout then
	return mod.hud_studio_block_library_layout
end

---@class LibraryColumn
---@field bounds Rect
---@field content Rect

---@class LibraryCategories : LibraryColumn
---@field items Rect[]
---@field tags Rect[]
---@field headings Rect[]
---@field new_workspace Rect  the "+ New" button, at the right of the workspaces' caption
---@field scrollbar Rect
---@field scroll integer
---@field max_scroll integer
---@field n_rows integer      scrollable rows (every category but "All", plus the fold-out)
---@field visible_rows integer  how many of them fit the band

---@class LibraryBannerRects : LibraryColumn
---@field shown boolean
---@field heading Rect
---@field star Rect    the Default Workspace toggle, a square ahead of the heading (0 wide when absent)
---@field author Rect
---@field buttons Rect[]  the banner's actions, on the heading row

---@class LibraryFilter : LibraryColumn
---@field sidebar Rect  the Workspaces & Mods button, which shows the category sidebar
---@field search Rect
---@field tag Rect  on the Rows / Grid toggle's row, left-aligned
---@field clear_tag Rect  the X after it, which clears the tag (drawn only while one is set)
---@field rule Rect

---@class LibraryEntries : LibraryColumn
---@field header LibraryBannerRects
---@field filter LibraryFilter
---@field cells Rect[]       Rows mode; empty in Grid
---@field tiles LibraryTile[]  Grid mode; empty in Rows
---@field mode_rows Rect       the Rows / Grid toggle, right-aligned above the list
---@field mode_grid Rect
---@field chips Rect           the chip row under the toggle; zero-height when there are none
---@field scrollbar Rect
---@field visible_rows integer
---@field n_entries integer
---@field max_scroll integer

---@class LibraryDetailsRects : LibraryColumn
---@field title_label Rect
---@field heading Rect
---@field desc_label Rect
---@field summary Rect       a band, not a line: the host wraps into it and draws what fits
---@field preview Rect       the preview image, fitted to its aspect and centred, its bottom on the Tags caption; zero-height when there is none
---@field tags_label Rect
---@field tags Rect
---@field meta_label Rect
---@field meta Rect          derived metadata lines (nodes / sources / saved)
---@field requires_label Rect  zero-height when the entry declares no requirements
---@field requires Rect
---@field bind_label Rect
---@field binds Rect[]       one button per offered rebind target
---@field add Rect
---@field update Rect        zero-height when there is nothing to update (`with_update` false)
---@field edit Rect          the Edit / Cancel Edit button, packed right on the pane's first row
---@field delete Rect        the delete icon button, right of it (hidden while editing)
---@field delete_menu Rect   what the delete menu hangs off: as wide as its option, ending where the button does
---@field edit_labels Rect[] edit form: the caption above each of name / description / tags
---@field edit_fields Rect[] edit form: the three inputs
---@field edit_row_labels Rect[] edit form: the label of each one-line row under them (a mod workspace's)
---@field edit_row_fields Rect[] edit form: and its control, beside it
---@field edit_preview Rect  edit form: the preview's image area (field/image_area.lua), above the Tags box
---@field edit_save Rect     edit form: Save

---@class LibraryLayout
---@field frame Rect
---@field title Rect
---@field categories LibraryCategories
---@field entries LibraryEntries
---@field details LibraryDetailsRects

---@class LibraryLayoutInput
---@field x number
---@field y number
---@field w number
---@field n_cats integer          number of category buttons
---@field first_mod_cat integer?  index of the first mod's category, which the MODS caption sits over; nil == none listed
---@field n_binds integer         rebind targets offered for the selected entry (0 == no bind section)
---@field with_header boolean?    reserve the third-party banner above the list
---@field with_chips boolean?     show the chip row under the Rows / Grid toggle (BannerModel.has_chips / previews off)
---@field with_update boolean?    the Update row is drawn (there is something on the canvas to update)
---@field actions LibraryActionWidths?  nil for an entry that is not the user's to edit
---@field editing boolean?        lay the pane out as the edit form rather than the details view
---@field n_entries integer?      rows in the filtered list (grid rows in Grid)
---@field expanded_at integer?    the category whose tag rows are folded out under it, nil for none
---@field n_tags integer?         how many tag rows it has
---@field cat_scroll integer?     rows of the category column scrolled past ("All" never scrolls)
---@field with_requires boolean?  reserve the Requires section (entries that declare nothing skip it)
---@field header_button_widths (number|false)[]?  the banner's action buttons' measured widths, false for a square one
---@field with_star boolean?      the banner's heading leads with the Default Workspace star
---@field n_edit_rows integer?    the edit form's one-line rows under its three fields (a mod workspace's)
---@field preview_w number?       the selected entry's preview image size; nil when it has none (yet)
---@field preview_h number?
---@field grid boolean?           the entry list is the Grid of tiles (`entries.tiles`), not Rows

---@class LibraryActionWidths
---@field edit_w number
---@field delete_w number
---@field menu_w number

---@class LibraryLayoutFrame
---@field title_h number
---@field pad number
---@field pad_x number
---@field sb_gap number        between a list and its scrollbar
---@field scrollbar_w number
---@field header_row_h number  a banner row, and the buttons on it (Edit / Delete share the height)
---@field header_button_gap number
---@field x number
---@field y number
---@field content_y number     where the columns' content starts, under the filter row
---@field body_h number
---@field bounds_y number
---@field bounds_h number
---@field entries_bw number
---@field details_x number

---@class BlockLibraryLayout
local BlockLibraryLayout = {}

local PANEL = mod:core(mod.hud_studio_editor_constants, "hud/editor/constants").PANEL
local Singleton = mod:core(mod.hud_studio_layout_singleton, "hud/editor/elements/layout/singleton")
local SidebarLayout = mod:core(
	mod.hud_studio_block_library_sidebar_layout,
	"hud/editor/elements/block_library/block_library_sidebar_layout"
)
local EntriesLayout = mod:core(
	mod.hud_studio_block_library_entries_layout,
	"hud/editor/elements/block_library/block_library_entries_layout"
)
local DetailsLayout = mod:core(
	mod.hud_studio_block_library_details_layout,
	"hud/editor/elements/block_library/block_library_details_layout"
)
local rect, set = Singleton.rect, Singleton.set

local max = math.max

local TITLE_H = PANEL.TITLE_H
local PAD = 10
local PAD_X = 12

---@type LibraryLayoutFrame
local FRAME = {
	title_h = TITLE_H,
	pad = PAD,
	pad_x = PAD_X,
	sb_gap = 6,
	scrollbar_w = 4,
	header_row_h = 20,
	header_button_gap = 2,
	x = 0,
	y = 0,
	content_y = 0,
	body_h = 0,
	bounds_y = 0,
	bounds_h = 0,
	entries_bw = 0,
	details_x = 0,
}

BlockLibraryLayout.GRID_COLUMNS = EntriesLayout.GRID_COLUMNS
BlockLibraryLayout.TILE_REVEAL_H = EntriesLayout.TILE_REVEAL_H
BlockLibraryLayout.TITLE_H = TITLE_H
BlockLibraryLayout.PAD = PAD
BlockLibraryLayout.PAD_X = PAD_X
BlockLibraryLayout.CELL_H = EntriesLayout.CELL_H

BlockLibraryLayout.WIDTH = SidebarLayout.W + EntriesLayout.W + DetailsLayout.W + 6 * PAD_X

---@type LibraryLayout
local L = {
	frame = rect(),
	title = rect(),
	categories = {
		bounds = rect(),
		content = rect(),
		items = {},
		tags = {},
		headings = { rect(), rect() },
		new_workspace = rect(),
		scrollbar = rect(),
		scroll = 0,
		max_scroll = 0,
		n_rows = 0,
		visible_rows = 0,
	},
	entries = {
		bounds = rect(),
		content = rect(),
		header = {
			shown = false,
			bounds = rect(),
			content = rect(),
			heading = rect(),
			star = rect(),
			author = rect(),
			buttons = {},
		},
		filter = { bounds = rect(), content = rect(), sidebar = rect(), search = rect(), tag = rect(), clear_tag = rect(), rule = rect() },
		cells = {},
		tiles = {},
		mode_rows = rect(),
		chips = rect(),
		mode_grid = rect(),
		scrollbar = rect(),
		visible_rows = 0,
		n_entries = 0,
		max_scroll = 0,
	},
	details = {
		bounds = rect(),
		content = rect(),
		title_label = rect(),
		heading = rect(),
		desc_label = rect(),
		summary = rect(),
		preview = rect(),
		tags_label = rect(),
		tags = rect(),
		meta_label = rect(),
		meta = rect(),
		requires_label = rect(),
		requires = rect(),
		bind_label = rect(),
		binds = {},
		add = rect(),
		update = rect(),
		edit = rect(),
		delete = rect(),
		delete_menu = rect(),
		edit_labels = {},
		edit_fields = {},
		edit_row_labels = {},
		edit_row_fields = {},
		edit_preview = rect(),
		edit_save = rect(),
	},
}

---@return integer max_scroll
function BlockLibraryLayout.max_scroll(n_entries, visible_rows)
	return max(0, n_entries - visible_rows)
end

---@param input LibraryLayoutInput
---@return LibraryLayout
function BlockLibraryLayout.layout(input)
	local x, y, w = input.x, input.y, input.w
	set(L.title, x, y, w, TITLE_H)

	local content_y = y + TITLE_H + EntriesLayout.FILTER_BAND_H + PAD

	local entries_bw = max(80 + PAD_X * 2, w - (DetailsLayout.W + PAD_X * 2))

	local details_lead = content_y - (y + TITLE_H + PAD)
	local body_h = max(DetailsLayout.height(input) - details_lead, EntriesLayout.min_h(input.grid, PAD, input.with_chips))

	local f = FRAME
	f.x, f.y = x, y
	f.content_y, f.body_h = content_y, body_h
	f.bounds_y, f.bounds_h = content_y - PAD, body_h + PAD * 2
	f.entries_bw, f.details_x = entries_bw, x + entries_bw
	set(L.frame, x, y, w, content_y - y + body_h + PAD)

	SidebarLayout.layout(L.categories, input, f)
	EntriesLayout.layout(L.entries, input, f)
	local edit_bottom = DetailsLayout.layout(L.details, input, f)
	if edit_bottom then
		L.frame.h = max(content_y + body_h, edit_bottom) + PAD - y

		L.categories.bounds.h = L.frame.y + L.frame.h - L.categories.bounds.y
		L.details.bounds.h = L.frame.y + L.frame.h - L.details.bounds.y
	end
	return L
end

mod.hud_studio_block_library_layout = BlockLibraryLayout

return BlockLibraryLayout
