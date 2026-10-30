---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_library_preview then
	return mod.hud_studio_library_preview
end

local Store = mod:core(mod.hud_studio_store, "document/store")
local SimpleAssets = mod:core(mod.hud_studio_simple_assets, "blocks/simple_assets")
local File = mod.dl.file

local EXTENSIONS = { "png", "jpg", "jpeg", "dds" }
local POLL_SECONDS = 1

---@return boolean
local function previews_supported()
	local simple_assets_mod = get_mod("SimpleAssets")
	return simple_assets_mod ~= nil and simple_assets_mod.load_texture ~= nil and simple_assets_mod.load_font ~= nil
end

---@class LibraryPreviewLocation
---@field dir string             relative to a mods folder: "<owner>/hud_studio_blocks/previews/[my/]"
---@field stem string            the file name without its extension
---@field user_only boolean      My workspace: the user mods folder only, never the game's

---@class LibraryPreview
local LibraryPreview = {}

---@param entry LibraryCatalogueEntry
---@return LibraryPreviewLocation
function LibraryPreview.location(entry)

	local relpath = entry.relpath or entry.name
	local stem = relpath:match("([^/]+)$") or relpath
	local previews = Store.EXPORT_DIR .. "/previews/"
	if entry.origin == "user" then
		if entry.workspace then
			return { dir = entry.workspace .. "/" .. previews, stem = stem, user_only = false }
		end
		return { dir = mod:get_name() .. "/" .. previews .. "my/", stem = stem, user_only = true }
	end
	return { dir = (entry.owner or mod:get_name()) .. "/" .. previews, stem = stem, user_only = false }
end

---@param location LibraryPreviewLocation
---@return string dir
function LibraryPreview.write_dir(location)
	return location.user_only and File.user_mods(location.dir) or File.mods(location.dir)
end

---@param location LibraryPreviewLocation
---@return string path
function LibraryPreview.capture_path(location)
	return LibraryPreview.write_dir(location) .. location.stem .. ".dds"
end

---@param location LibraryPreviewLocation
---@return string
function LibraryPreview.display_dir(location)
	return (LibraryPreview.write_dir(location):gsub("^%.\\%.%.\\", ""))
end

local current = { id = nil, ref = nil, path = nil, signature = nil, checked_at = -math.huge }

local thumbs = {}
local thumb_refs = {}

local function drop_current(changed)
	if current.ref and (changed or not thumb_refs[current.ref]) then
		SimpleAssets.forget(current.ref)
	end
	current.ref, current.path, current.signature = nil, nil, nil
end

local function drop_thumbs()
	for reference in pairs(thumb_refs) do
		SimpleAssets.forget(reference)
	end
	thumbs, thumb_refs = {}, {}
end

---@param location LibraryPreviewLocation
---@return string? reference
---@return string? signature
---@return string? path  the file on disk
local function probe(location)
	local roots = location.user_only and { File.user_mods } or { File.user_mods, File.mods }
	for e = 1, #EXTENSIONS do
		local file_name = location.stem .. "." .. EXTENSIONS[e]
		for r = 1, #roots do
			local path = roots[r](location.dir .. file_name)
			local size = File.size(path)
			if size and size > 0 then
				return SimpleAssets.ref("mods/" .. location.dir .. file_name), path .. ":" .. size, path
			end
		end
	end
	return nil, nil
end

---@param entry LibraryCatalogueEntry?
---@param t number  seconds, any monotonic clock
---@return string? reference
---@return number? width
---@return number? height
function LibraryPreview.image(entry, t)
	if not entry then
		return nil
	end
	if current.id ~= entry.id then
		drop_current()
		current.id, current.checked_at = entry.id, -math.huge
	end
	if t - current.checked_at >= POLL_SECONDS then
		current.checked_at = t
		local reference, signature, path = probe(LibraryPreview.location(entry))
		if signature ~= current.signature then
			drop_current(true)
			current.ref, current.signature, current.path = reference, signature, path

			thumbs[entry.id] = reference or false
			if reference then
				thumb_refs[reference] = true
			end
		end
	end
	if not current.ref or not previews_supported() or not SimpleAssets.resolve(current.ref) then
		return nil
	end
	local width, height = SimpleAssets.size(current.ref)
	return current.ref, width, height
end

---@param entry LibraryCatalogueEntry
---@return string? reference
---@return number? width
---@return number? height
function LibraryPreview.thumb(entry)
	local reference = thumbs[entry.id]
	if reference == nil then
		reference = probe(LibraryPreview.location(entry)) or false
		thumbs[entry.id] = reference
		if reference then
			thumb_refs[reference] = true
		end
	end
	if not reference or not previews_supported() or not SimpleAssets.resolve(reference) then
		return nil
	end
	local width, height = SimpleAssets.size(reference)
	return reference, width, height
end

function LibraryPreview.refresh()
	drop_current(true)
	drop_thumbs()
	current.checked_at = -math.huge
end

---@param entry LibraryCatalogueEntry
---@return boolean removed
function LibraryPreview.delete(entry)
	local path = current.id == entry.id and current.path or select(3, probe(LibraryPreview.location(entry)))
	if not path then
		return false
	end
	local removed = Mods.lua.os.remove(File.sanitize_path(path)) ~= nil
	LibraryPreview.refresh()
	return removed
end

---@return boolean
function LibraryPreview.available()
	return previews_supported()
end

function LibraryPreview.clear()
	drop_current(true)
	drop_thumbs()
	current.id = nil
end

mod.hud_studio_library_preview = LibraryPreview

return LibraryPreview
