---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_preview then
	return mod.hud_studio_block_library_preview
end

local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local LibraryPreview = mod:core(mod.hud_studio_library_preview, "document/library_preview")

local time_now = mod.dl.time.now

---@class LibraryCapture
---@field label string                         the block's name, for the hint at the cursor
---@field path string                          the PNG to write
---@field manual boolean?                      no in-game screenshot here: the mode only shows how to take one
---@field on_done fun(ok: boolean, err: string?)  after the shot, or never if it was cancelled

---@class BlockLibraryPreview
local Preview = {}

---@param state BlockLibraryState
---@return LibraryCatalogueEntry?
local function selected(state)
	return state.selected and BlockLibrary.get(state.selected) or nil
end

---@param state BlockLibraryState
---@return string? reference
---@return number? width
---@return number? height
function Preview.image(state)
	if not state.selected then
		return nil
	end
	return LibraryPreview.image(BlockLibrary.get(state.selected), time_now())
end

---@param state BlockLibraryState
---@param on_capture fun()
---@param on_remove fun()
function Preview.build_ctrl(state, on_capture, on_remove)
	state.preview_ctrl = {
		kind = "image_area",
		token = "lib_preview",
		text = mod:localize("lib_preview_create"),
		remove_tooltip = { id = "lib_preview_delete_tooltip" },
		get = function()
			return Preview.image(state)
		end,
		on_click = on_capture,
		on_remove = on_remove,
	}
end

---@param state BlockLibraryState
---@return FormControl
function Preview.ctrl(state)
	local ctrl = state.preview_ctrl
	if ctrl.tooltip_for ~= state.selected then
		ctrl.tooltip_for = state.selected
		local entry = selected(state)
		local description = mod:localize("lib_preview_create_tooltip_description")
		if entry then
			local location = LibraryPreview.location(entry)
			description = description
				.. " "
				.. mod:localize("lib_preview_save_as", location.stem, LibraryPreview.display_dir(location))
		end
		ctrl.tooltip = { id = "lib_preview_create_tooltip", description = description }
	end
	return ctrl
end

---@param state BlockLibraryState
---@param on_done fun(ok: boolean)  after the shot, with the preview cache refreshed
---@return LibraryCapture?
function Preview.capture_request(state, on_done)
	local entry = selected(state)
	if not entry then
		return nil
	end
	local available = mod.dl.screenshot.can_native_screenshot()
	if not available then
		mod.dl.log.error("block library: screenshots unavailable: no Application.save_render_target")
	end
	return {
		label = entry.label or entry.name,
		path = LibraryPreview.capture_path(LibraryPreview.location(entry)),
		manual = not available,
		on_done = function(ok, err)
			LibraryPreview.refresh()
			if not ok then
				mod.dl.log.error("block library: preview screenshot failed: %s", tostring(err))
			end
			on_done(ok)
		end,
	}
end

---@param state BlockLibraryState
---@return boolean? deleted
function Preview.delete(state)
	local entry = selected(state)
	if not entry then
		return nil
	end
	return LibraryPreview.delete(entry) and true or false
end

mod.hud_studio_block_library_preview = Preview

return Preview
