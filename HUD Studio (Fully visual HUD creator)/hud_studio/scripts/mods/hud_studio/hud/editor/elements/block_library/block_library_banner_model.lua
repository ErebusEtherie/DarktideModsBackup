---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_banner_model then
	return mod.hud_studio_block_library_banner_model
end

local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local Store = mod:core(mod.hud_studio_store, "document/store")
local Session = mod:core(mod.hud_studio_session, "document/session")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")

local LIMITS = Schema.LIMITS

---@alias LibraryBannerButtonId "manage"|"organise"|"export_all"|"switch"

---@class LibraryBannerButton
---@field id LibraryBannerButtonId
---@field caption string
---@field disabled boolean?
---@field inverted boolean? the light look: the Workspace / Show Mod switch, and Organise while it is on
---@field square boolean?   an icon square, as wide as the row is tall: Show Mod
---@field tooltip string?   an icon's face does not say what it does

---@class LibraryBanner
---@field label string
---@field author string?          nil: a registering mod that names no author, so no author line
---@field workspace string?       a workspace card: its id (nil on a mod's banner)
---@field in_sync boolean?        a workspace card: registered, nothing pending, nothing edited since saving
---@field pending integer?        a workspace card: entries saved but not yet exported
---@field ahead integer?          a workspace card: blocks edited on the canvas since their save
---@field author_missing boolean? a workspace with no author: the NO AUTHOR chip leads the line
---@field name_missing boolean?   a workspace with no mod name: the NO MOD NAME chip, likewise
---@field keep_updated string?    a registering mod's banner: its id, whose Keep Updated box sits right on the heading row
---@field switch_to string?       the category key the switch button opens: a mod's workspace, or a workspace's mod
---@field star boolean?           a workspace's banner (My workspace's too): the Default Workspace star leads the heading

---@field buttons LibraryBannerButton[]?

---@class BlockLibraryBannerModel
local BannerModel = {}

---@param card WorkspaceCard
---@return string?
local function card_status(card)
	if card.state == "not_loaded" then
		return mod:localize("lib_workspace_not_loaded")
	elseif card.state == "not_registered" then
		return mod:localize("lib_workspace_not_registered")
	elseif card.state == "by_hand" then
		if card.unadopted > 0 then
			return mod:localize("lib_workspace_by_hand_missing", card.unlisted, card.unadopted)
		end
		return mod:localize("lib_workspace_by_hand", card.unlisted)
	end
	return nil
end

---@param workspace string
---@return integer
local function canvas_ahead(workspace)
	local ahead = 0
	for name in pairs(Session.edited_saves(workspace)) do
		if Store.library_exists(name, workspace) then
			ahead = ahead + 1
		end
	end
	return ahead
end

---@param organising boolean
---@return LibraryBannerButton
local function organise_button(organising)
	return {
		id = "organise",
		caption = mod:localize("lib_workspace_organise"),
		inverted = organising or nil,
		tooltip = mod:localize("lib_workspace_organise_tooltip"),
	}
end

---@param cat LibraryCategory?
---@param organising boolean
---@return LibraryBanner?
local function banner_of(cat, organising)
	if not cat then
		return nil
	end
	if cat.kind == "mod" then

		local workspace = Store.workspace_id(cat.key)
		return {
			label = cat.label,
			author = cat.author,
			keep_updated = cat.key,

			switch_to = workspace and ("workspace:" .. workspace),
			buttons = workspace and {
				{
					id = "switch",
					caption = mod:localize("lib_mod_workspace"),
					inverted = true,
					tooltip = mod:localize("lib_mod_workspace_tooltip"),
				},
			},
		}
	end

	if cat.kind == "workspace" and not cat.workspace then
		return {
			label = mod:localize("lib_cat_saved"),
			author = mod:localize("lib_my_workspace_author"),
			star = true,
			buttons = { organise_button(organising) },
		}
	end
	local card = cat.kind == "workspace" and cat.workspace and BlockLibrary.workspace_card(cat.workspace)
	if not card then
		return nil
	end
	local status = card_status(card)
	local ahead = canvas_ahead(card.id)

	local line = status
	if card.entries > LIMITS.mod_blocks then
		local over = mod:localize("lib_workspace_over_cap", card.entries, LIMITS.mod_blocks)
		line = status and (status .. ", " .. over) or over
	end
	local author = card.author and mod:localize("lib_workspace_card_author", card.author)

	local mod_key = nil
	local cats = BlockLibrary.categories()
	for i = 1, #cats do
		if cats[i].kind == "mod" and Store.workspace_id(cats[i].key) == card.id then
			mod_key = cats[i].key
			break
		end
	end
	return {
		label = card.id,
		author = (author and line) and mod:localize("lib_workspace_card_line", card.author, line) or author or line,
		in_sync = status == nil and card.pending == 0 and ahead == 0,
		pending = status == nil and card.pending > 0 and card.pending or nil,
		ahead = ahead > 0 and ahead or nil,
		author_missing = card.author == nil,
		name_missing = card.name == nil,
		workspace = card.id,
		star = true,
		switch_to = mod_key,
		buttons = {
			{
				id = "switch",
				caption = mod.dl.icons.icons.person,

				disabled = mod_key == nil,
				inverted = true,
				square = true,
				tooltip = mod:localize("lib_workspace_show_mod"),
			},
			{ id = "manage", caption = mod:localize("lib_workspace_manage") },
			organise_button(organising),
			{ id = "export_all", caption = mod:localize("lib_workspace_export_all") },
		},
	}
end

---@param banner LibraryBanner?
---@return boolean
function BannerModel.has_chips(banner)
	return banner ~= nil
		and (banner.in_sync or banner.pending or banner.ahead or banner.author_missing or banner.name_missing) and true
		or false
end

---@param state BlockLibraryState?
---@return LibraryBanner?
function BannerModel.banner(state)
	if not state then
		return nil
	end
	local catalogue = BlockLibrary.catalogue()
	local memo = state._header
	local revision = Session.revision()
	local organising = state.organising == true
	if
		not (
			memo
			and memo.catalogue == catalogue
			and memo.cat == state.cat
			and memo.revision == revision
			and memo.organising == organising
		)
	then
		memo = {
			catalogue = catalogue,
			cat = state.cat,
			revision = revision,
			organising = organising,
			header = banner_of(BlockLibrary.categories()[state.cat], organising),
		}
		state._header = memo
	end
	return memo.header
end

mod.hud_studio_block_library_banner_model = BannerModel

return BannerModel
