---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_workspace_actions then
	return mod.hud_studio_block_library_workspace_actions
end

local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local WorkspaceForm = mod:core(mod.hud_studio_workspace_form, "hud/editor/forms/workspace_form")
local BannerModel =
	mod:core(mod.hud_studio_block_library_banner_model, "hud/editor/elements/block_library/block_library_banner_model")
local State = mod:core(mod.hud_studio_block_library_state, "hud/editor/elements/block_library/block_library_state")

---@class BlockLibraryWorkspaceActions
local WorkspaceActions = {}

---@param ctx BlockLibraryCtx
function WorkspaceActions.open_new(ctx)
	local state = ctx.state
	ctx.open_modal(WorkspaceForm.modal(function(ok, result, id)
		if not ok then
			state.status = mod:localize("lib_status_workspace_failed")
			mod.dl.log.error("block library: could not add workspace '%s': %s", id, tostring(result))
			return
		end
		local cats = BlockLibrary.categories()
		for i = 1, #cats do

			if cats[i].workspace and string.lower(cats[i].workspace) == string.lower(id) then
				state.expanded = i
				State.select_cat(state, i)
				break
			end
		end

		state.status = mod:localize(result == "create" and "lib_status_mod_created" or "lib_status_workspace_added")
	end))
end

---@param ctx BlockLibraryCtx
---@param workspace string
local function remove_workspace(ctx, workspace)
	local state = ctx.state
	local ok, reason = BlockLibrary.remove_workspace(workspace)
	if not ok then
		state.status = mod:localize("lib_status_workspace_remove_failed")
		mod.dl.log.error("block library: could not remove workspace '%s': %s", workspace, tostring(reason))
		return
	end
	ctx.close_modal()
	state.expanded = nil
	State.select_cat(state, 1)

	state.status = mod:localize("lib_status_workspace_removed")
end

---@param ctx BlockLibraryCtx
---@param workspace string
local function bring_in(ctx, workspace)
	local brought, failed = BlockLibrary.bring_in(workspace)
	ctx.state.status = failed > 0 and mod:localize("lib_status_brought_in_failed", brought, failed)
		or mod:localize("lib_status_brought_in", brought)
end

---@param ctx BlockLibraryCtx
---@param workspace string
local function open_manage(ctx, workspace)
	local state = ctx.state
	local unadopted = { catalogue = nil, count = 0 }
	ctx.open_modal(WorkspaceForm.manage_modal(workspace, {
		copy_snippet = function()

			local ok, reason = BlockLibrary.ensure_manifest(workspace)
			if not ok then
				mod.dl.log.error(
					"block library: could not write the registration list of '%s': %s",
					workspace,
					tostring(reason)
				)
			end
			if mod.dl.clipboard.copy(BlockLibrary.registration_snippet(workspace), "generic") then
				state.status = mod:localize("lib_status_snippet_copied")
			end
		end,
		copy_nexus = function()
			if mod.dl.clipboard.copy(BlockLibrary.nexus_description_snippet(workspace), "generic") then
				state.status = mod:localize("lib_status_snippet_copied")
			end
		end,
		remove = function()
			ctx.defer(remove_workspace, ctx, workspace)
		end,

		unadopted = function()
			local catalogue = BlockLibrary.catalogue()
			if unadopted.catalogue ~= catalogue then
				local card = BlockLibrary.workspace_card(workspace)
				unadopted.catalogue, unadopted.count = catalogue, card and card.unadopted or 0
			end
			return unadopted.count
		end,
		bring_in = function()
			ctx.defer(bring_in, ctx, workspace)
		end,
	}))
end

---@param state BlockLibraryState
---@param workspace string
---@param ahead integer?  the card's count of blocks edited on the canvas since their save
local function export_all(state, workspace, ahead)
	local exported, failed, registration, first_failure, functions_only = BlockLibrary.export_all(workspace)
	state.status = failed > 0 and mod:localize("lib_status_export_failed", exported, failed)
		or functions_only and mod:localize("lib_status_exported_functions")
		or mod:localize("lib_status_exported", exported)

	local notice = functions_only and string.format("hud_studio: exported the workspace functions to %s", workspace)
		or string.format("hud_studio: exported %d to %s", exported, workspace)
	if failed > 0 then
		notice = string.format("%s, %d failed (%s)", notice, failed, tostring(first_failure))
	end
	local hint = (exported > 0 or functions_only) and BlockLibrary.registration_hint(registration) or nil
	mod:notify("%s", hint and (notice .. " -- " .. hint) or notice)
	if ahead then
		mod:notify("hud_studio: %d edited on the canvas since their last save were not exported: save them first", ahead)
	end
end

---@param ctx BlockLibraryCtx
---@param id LibraryBannerButtonId
function WorkspaceActions.press(ctx, id)
	local state = ctx.state
	local banner = BannerModel.banner(state)

	if id == "switch" then
		local cats = BlockLibrary.categories()
		for i = 1, #cats do
			if banner and cats[i].key == banner.switch_to then
				State.select_cat(state, i)
				return
			end
		end
		return
	end

	if id == "organise" then
		state.organising = not state.organising or nil
		return
	end
	local workspace = banner and banner.workspace
	if not workspace then
		return
	end

	if id == "manage" then
		open_manage(ctx, workspace)
		return
	elseif id == "export_all" then

		export_all(state, workspace, banner.ahead)
	end

	State.reselect(state)
end

mod.hud_studio_block_library_workspace_actions = WorkspaceActions

return WorkspaceActions
