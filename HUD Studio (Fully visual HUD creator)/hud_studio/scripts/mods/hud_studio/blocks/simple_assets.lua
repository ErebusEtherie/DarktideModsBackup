---@class mod : DMFMod
local mod = get_mod("hud_studio")

if mod.hud_studio_simple_assets then
	return mod.hud_studio_simple_assets
end

local PREFIX = "sa:"

local BASE_MATERIAL = "content/ui/materials/base/ui_default_base"
local OWN_MOD = mod:get_name()
local ASSETS_ROOT = "mods/%s/assets/"

local USER_ROOT = ASSETS_ROOT:format(OWN_MOD)
local ROOTED_PATTERN = "^mods/([^/]+)/assets/(.*)$"

local File = mod.dl.file

local Context = mod:core(mod.hud_studio_context, "engine/context")
local type = type
local math_floor = math.floor
local math_min = math.min

---@class SimpleAssetEntry
---@field descriptor table  the ONE descriptor for this image; composite_material caches on it
---@field ready boolean     the texture has landed in descriptor.values.texture_map
---@field url string?       the url_loader cache key it landed under (see SimpleAssets.forget)
---@field width number?     the image's size, once ready
---@field virtual_path string  the `mods/...` path it loads from
---@field version string|false  that file as it was at load (see file_version)
---@field height number?

---@type table<string, SimpleAssetEntry>
local entries = {}

---@type table<string, integer>
local held = mod:persistent_table("simple_assets_held_urls")
if Managers.url_loader then
	for url, count in pairs(held) do
		for _ = 1, count do
			pcall(Managers.url_loader.unload_texture, Managers.url_loader, url)
		end
		held[url] = nil
	end
end

---@class SimpleAssets
local SimpleAssets = {}

SimpleAssets.PARKED_KEY = "parked_material"

---@param value any
---@return boolean
function SimpleAssets.is_ref(value)
	return type(value) == "string" and value:sub(1, #PREFIX) == PREFIX
end

---@param path string
---@return string
function SimpleAssets.ref(path)
	return PREFIX .. path
end

---@param value any
---@return string|nil
function SimpleAssets.path_of(value)
	if not SimpleAssets.is_ref(value) then
		return nil
	end
	return value:sub(#PREFIX + 1)
end

---@param value any
---@return string mod_name
---@return string path
function SimpleAssets.split(value)
	local path = SimpleAssets.path_of(value) or ""
	local mod_name, inner = path:match(ROOTED_PATTERN)
	if mod_name then
		return mod_name, inner
	end
	return OWN_MOD, path
end

---@param mod_name string
---@param path string
---@return string
function SimpleAssets.join(mod_name, path)
	if mod_name == OWN_MOD or path:sub(1, 5) == "mods/" then
		return PREFIX .. path
	end
	return PREFIX .. ASSETS_ROOT:format(mod_name) .. path
end

---@param reference string
---@return string
local function virtual_path_of(reference)
	local path = reference:sub(#PREFIX + 1)
	return path:sub(1, 5) == "mods/" and path or (USER_ROOT .. path)
end

---@param reference string
---@return string|nil backup_virtual_path  what to load if the image itself is gone
local function backup(reference)
	local mod_name, path = SimpleAssets.split(reference)

	if mod_name ~= OWN_MOD or path:sub(1, 5) == "mods/" or path:find("..", 1, true) then
		return nil
	end
	local backup_relative = OWN_MOD .. "/assets_backup/" .. path
	local source = File.mods(OWN_MOD .. "/assets/" .. path)
	local source_size = File.size(source)

	if source_size and File.size(File.user_mods(backup_relative)) ~= source_size then
		local copied, err = File.copy(source, File.user_mods(backup_relative))
		if not copied then
			mod.dl.log.error("simple_assets: could not back up '%s': %s", path, tostring(err))
		end
	end
	return "mods/" .. backup_relative
end

---@param virtual_path string
---@return string|false
local function file_version(virtual_path)
	local relative = virtual_path:sub(6)
	local roots = { File.user_mods, File.mods }
	for i = 1, #roots do
		local path = roots[i](relative)
		local size = File.size(path)
		if size then
			local modified = File.modified(path)
			return i .. "_" .. size .. "_" .. (modified and string.format("%.0f", modified) or "0")
		end
	end
	return false
end

---@param simple_assets_mod table
---@param virtual_path string
---@param version string|false
---@return string|nil
local function versioned_url(simple_assets_mod, virtual_path, version)
	local native = simple_assets_mod._simple_assets_native_runtime

	if not (version and native and native.asset_url and native.canonical_asset_path and Managers.url_loader)
		or virtual_path:sub(-8):lower() == ".texture"
	then
		return nil
	end
	local made, url = pcall(function()
		return native.asset_url(native.canonical_asset_path(virtual_path))
	end)
	return made and type(url) == "string" and (url .. "&v=" .. version) or nil
end

---@param load_texture function
---@param entry SimpleAssetEntry
---@param virtual_path string
---@param on_failure fun(reason: any)
local function attempt(load_texture, entry, virtual_path, on_failure)
	local called, promise = pcall(load_texture, virtual_path)
	if not called then
		on_failure(promise)
		return
	end
	promise:next(function(result)
		if result and result.texture then
			entry.descriptor.values.texture_map = result.texture
			entry.url, entry.width, entry.height = result.url, result.width, result.height
			entry.ready = true
			if result.url then
				held[result.url] = (held[result.url] or 0) + 1
			end
		else
			on_failure("loaded no texture")
		end
	end, function(failure)
		on_failure(type(failure) == "table" and failure.error or failure)
	end)
end

---@param reference string
---@return SimpleAssetEntry|nil
local function load(reference)
	local simple_assets_mod = get_mod("SimpleAssets")
	local load_texture = simple_assets_mod and simple_assets_mod.load_texture
	if not load_texture then
		return nil
	end

	local entry = {
		descriptor = { material = BASE_MATERIAL, values = { use_placeholder_texture = 0 } },
		ready = false,
	}
	entries[reference] = entry

	local backed_up, backup_virtual_path = pcall(backup, reference)
	if not backed_up then
		backup_virtual_path = nil
	end

	local virtual_path = virtual_path_of(reference)
	entry.virtual_path, entry.version = virtual_path, file_version(virtual_path)

	local function load_plainly()
		attempt(load_texture, entry, virtual_path, function(reason)
			local function report()
				mod.dl.log.error("simple_assets: '%s' failed: %s", virtual_path, tostring(reason))
			end

			if backup_virtual_path then
				attempt(load_texture, entry, backup_virtual_path, report)
			else
				report()
			end
		end)
	end

	local url = versioned_url(simple_assets_mod, virtual_path, entry.version)
	if url then
		attempt(function()
			return Managers.url_loader:load_texture(url, false)
		end, entry, virtual_path, load_plainly)
	else
		load_plainly()
	end
	return entry
end

---@param nodes Node[]
---@param variables? VariableData[]  the block's variables: a material variable may hold an image too
---@return string[] mod_ids  sorted
function SimpleAssets.required_mods(nodes, variables)
	local found = {}
	local function scan(value)
		if type(value) == "string" then
			if SimpleAssets.is_ref(value) and #value > #PREFIX then
				found.SimpleAssets = true
				local mod_name = SimpleAssets.split(value)
				if mod_name ~= OWN_MOD then
					found[mod_name] = true
				end
			elseif value:find("simple_asset", 1, true) then
				found.SimpleAssets = true
			end
		elseif type(value) == "table" then
			for key, inner in pairs(value) do

				if key ~= SimpleAssets.PARKED_KEY then
					scan(inner)
				end
			end
		end
	end
	for i = 1, #nodes do
		local node = nodes[i]
		scan(node.values)
		scan(node.style)
		scan(node.callbacks)
	end
	scan(variables)
	local mod_ids = {}
	for mod_id in pairs(found) do
		mod_ids[#mod_ids + 1] = mod_id
	end
	table.sort(mod_ids)
	return mod_ids
end

---@class SimpleAssetListing
---@field files string[]   paths inside the assets folder, sorted; empty until a listing lands
---@field listed boolean   a listing has landed at least once
---@field pending boolean  a listing is in flight
---@field stale boolean    wants re-listing; the old `files` stay up until the new ones land

local NO_FILES = {}

---@type table<string, SimpleAssetListing>
local listings = {}

---@type table<string, string[]>
local font_listings = {}

---@return boolean
function SimpleAssets.available()
	local simple_assets_mod = get_mod("SimpleAssets")
	return simple_assets_mod ~= nil and simple_assets_mod.load_texture ~= nil
end

---@param files string[]  sorted
---@return string[]
local function collapse_sequences(files)

	local frame_counts, first_frames, first_numbers, last_numbers = {}, {}, {}, {}
	local sequence_keys, sequence_paths = {}, {}
	for i = 1, #files do
		local dir, number, extension = files[i]:match("^(.-)(%d+)%.([^./]+)$")
		if dir and (dir == "" or dir:sub(-1) == "/") then
			local key = dir .. "." .. extension:lower()
			local frame = tonumber(number)
			sequence_keys[i] = key
			frame_counts[key] = (frame_counts[key] or 0) + 1
			if not first_numbers[key] or frame < first_numbers[key] then
				first_numbers[key], first_frames[key] = frame, files[i]
			end
			if not last_numbers[key] or frame > last_numbers[key] then
				last_numbers[key] = frame
			end

			sequence_paths[key] = dir .. first_numbers[key] .. ".." .. last_numbers[key] .. "." .. extension
		end
	end
	local kept = {}
	for i = 1, #files do
		local key = sequence_keys[i]
		if not key or frame_counts[key] < 2 then
			kept[#kept + 1] = files[i]
		elseif first_frames[key] == files[i] then
			kept[#kept + 1] = sequence_paths[key]
		end
	end
	return kept
end

---@param mod_name string
---@param listing SimpleAssetListing
local function request_listing(mod_name, listing)
	local simple_assets_mod = get_mod("SimpleAssets")
	local load_textures_from_dir = simple_assets_mod and simple_assets_mod.load_textures_from_dir
	if not load_textures_from_dir then
		return
	end
	listing.pending, listing.stale = true, false

	local function finish(results)
		local files = {}
		if type(results) == "table" then
			for relative_path, result in pairs(results) do
				if type(relative_path) == "string" and type(result) == "table" and result.texture then
					files[#files + 1] = (relative_path:gsub("\\", "/"))
				end
			end
			table.sort(files)
		end
		listing.files, listing.listed, listing.pending = collapse_sequences(files), true, false
	end

	local called, promise = pcall(load_textures_from_dir, "mods/" .. mod_name .. "/assets", true)
	if not called then
		finish(nil)
		return
	end
	promise:next(finish, function()
		finish(nil)
	end)
end

---@param mod_name string
---@return string[] files
---@return boolean listed
function SimpleAssets.files(mod_name)
	local listing = listings[mod_name]
	if not listing then
		listing = { files = NO_FILES, listed = false, pending = false, stale = true }
		listings[mod_name] = listing
	end
	if listing.stale and not listing.pending then
		request_listing(mod_name, listing)
	end
	return listing.files, listing.listed
end

function SimpleAssets.refresh_listings()
	for _, listing in pairs(listings) do
		listing.stale = true
	end
	for mod_name in pairs(font_listings) do
		font_listings[mod_name] = nil
	end
end

SimpleAssets.FONTS_FOLDER = "fonts/"

---@type table<string, string|false>
local fonts = {}

local fonts_landed = 0

local FONT_RETRY_SECONDS = 6
local FONT_RETRIES = 10

---@class FontRetry
---@field at number        Context t of the next try
---@field failures integer

---@type table<string, FontRetry>
local font_retries = {}

---@param virtual_path string
---@return string
local function font_alias(virtual_path)
	return OWN_MOD .. "_" .. virtual_path:gsub("%W", "_")
end

---@param reference string
---@return string|nil
function SimpleAssets.font(reference)
	local font_type = fonts[reference]
	if font_type then
		return font_type
	end
	if font_type == false then
		local retry = font_retries[reference]
		if not retry or Context.current().t < retry.at then
			return nil
		end

		retry.at = math.huge
	end
	if not reference:lower():match("%.slug$") then
		fonts[reference] = false
		return nil
	end
	local simple_assets_mod = get_mod("SimpleAssets")
	local load_font = simple_assets_mod and simple_assets_mod.load_font

	if not load_font then
		return nil
	end
	fonts[reference] = false
	local virtual_path = virtual_path_of(reference)
	local function report(reason)
		local failures = (font_retries[reference] and font_retries[reference].failures or 0) + 1
		if failures > FONT_RETRIES then
			font_retries[reference] = nil
			mod.dl.log.error("simple_assets: font '%s' failed: %s", virtual_path, tostring(reason))
			return
		end
		font_retries[reference] = { at = Context.current().t + FONT_RETRY_SECONDS, failures = failures }
		mod.dl.log.info("simple_assets: font '%s' failed (try %d), retrying: %s", virtual_path, failures, tostring(reason))
	end
	local called, promise = pcall(load_font, font_alias(virtual_path), virtual_path)
	if not called then
		report(promise)
		return nil
	end
	promise:next(function(result)
		fonts[reference] = result.font_type
		font_retries[reference] = nil
		fonts_landed = fonts_landed + 1
	end, function(failure)
		report(type(failure) == "table" and failure.error or failure)
	end)
	return nil
end

---@return integer
function SimpleAssets.fonts_landed()
	return fonts_landed
end

---@param mod_name string
---@return string[]
function SimpleAssets.font_files(mod_name)
	local files = font_listings[mod_name]
	if files then
		return files
	end
	files = {}
	local seen = {}
	local relative = mod_name .. "/assets/" .. SimpleAssets.FONTS_FOLDER
	local roots = { File.user_mods, File.mods }
	for i = 1, #roots do
		local names = File.list(roots[i](relative), "slug")
		for j = 1, #names do
			local path = SimpleAssets.FONTS_FOLDER .. names[j]
			if not seen[path] then
				seen[path] = true
				files[#files + 1] = path
			end
		end
	end
	table.sort(files)
	font_listings[mod_name] = files
	return files
end

---@class SimpleAssetSequenceReference
---@field folder string       "" for the assets root
---@field extension string
---@field first_frame integer
---@field last_frame integer

---@type table<string, SimpleAssetSequenceReference|false>
local sequence_references = {}

---@param reference string
---@return SimpleAssetSequenceReference|false
local function sequence_of(reference)
	local parsed = sequence_references[reference]
	if parsed == nil then
		local path = reference:sub(#PREFIX + 1)
		local folder, first_frame, last_frame, extension = path:match("^(.*)/(%d+)%.%.(%d+)%.([^./]+)$")
		if not folder then
			first_frame, last_frame, extension = path:match("^(%d+)%.%.(%d+)%.([^./]+)$")
			folder = first_frame and "" or nil
		end
		parsed = folder
				and {
					folder = folder,
					extension = extension,
					first_frame = tonumber(first_frame),
					last_frame = tonumber(last_frame),
				}
			or false
		sequence_references[reference] = parsed
	end
	return parsed
end

---@param value any
---@return any
function SimpleAssets.resolve(value)
	if not SimpleAssets.is_ref(value) then
		return value
	end

	if #value == #PREFIX or value:sub(-1) == "/" then
		return nil
	end

	local sequence = sequence_of(value)
	if sequence then
		value = SimpleAssets.sequence(
			sequence.folder,
			sequence.extension,
			sequence.first_frame,
			sequence.last_frame,
			nil,
			Context.current().t
		)
		if not value then
			return nil
		end
	end
	local entry = entries[value] or load(value)
	return entry and entry.ready and entry.descriptor or nil
end

---@param reference string
---@return number? width
---@return number? height
function SimpleAssets.size(reference)
	local entry = entries[reference]
	if entry and entry.ready then
		return entry.width, entry.height
	end
	return nil
end

---@param reference string
function SimpleAssets.forget(reference)
	local entry = entries[reference]
	if not entry then
		return
	end
	entries[reference] = nil

	local CompositeMaterial = mod.hud_studio_composite_material
	if CompositeMaterial then
		CompositeMaterial.release(entry.descriptor)
	end
	if entry.url and Managers.url_loader then
		pcall(Managers.url_loader.unload_texture, Managers.url_loader, entry.url)
		local count = (held[entry.url] or 1) - 1
		held[entry.url] = count > 0 and count or nil
	end
end

function SimpleAssets.refresh()
	for reference, entry in pairs(entries) do

		if entry.ready and file_version(entry.virtual_path) ~= entry.version then
			SimpleAssets.forget(reference)
		end
	end
end

---@class SimpleAssetSequence
---@field references table<integer, string>  frame number -> its reference, built once
---@field asked_from integer?                the frame range already sent off to load
---@field asked_to integer?
---@field shown string?                      the last frame's reference that had loaded

local DEFAULT_FRAMES_PER_SECOND = 10

local MAX_SEQUENCE_FRAMES = 600

---@type table<string, table<string, SimpleAssetSequence>>
local sequences = {}

---@param folder string             inside this mod's assets folder, or a full `mods/...` path
---@param extension string          "png", ".png"
---@param start_frame integer
---@param end_frame integer
---@param frames_per_second number? default 10
---@param time number               seconds; the caller's clock
---@return string|nil reference
function SimpleAssets.sequence(folder, extension, start_frame, end_frame, frames_per_second, time)
	if
		type(folder) ~= "string"
		or type(extension) ~= "string"
		or type(start_frame) ~= "number"
		or type(end_frame) ~= "number"
	then
		return nil
	end
	start_frame, end_frame = math_floor(start_frame), math_floor(end_frame)
	if end_frame < start_frame then
		return nil
	end
	end_frame = math_min(end_frame, start_frame + MAX_SEQUENCE_FRAMES - 1)

	local by_extension = sequences[folder]
	if not by_extension then
		by_extension = {}
		sequences[folder] = by_extension
	end
	local sequence = by_extension[extension]
	if not sequence then
		sequence = { references = {} }
		by_extension[extension] = sequence
	end
	local references = sequence.references

	if sequence.asked_from ~= start_frame or sequence.asked_to ~= end_frame then

		local trimmed = folder:gsub("[/\\]+$", "")
		local stem = trimmed == "" and PREFIX or (PREFIX .. trimmed .. "/")
		local suffix = "." .. extension:gsub("^%.", "")
		for frame = start_frame, end_frame do
			local reference = references[frame]
			if not reference then
				reference = stem .. frame .. suffix
				references[frame] = reference
			end
			SimpleAssets.resolve(reference)
		end
		sequence.asked_from, sequence.asked_to = start_frame, end_frame
	end

	local frame_count = end_frame - start_frame + 1
	local elapsed_frames = math_floor((time or 0) * (frames_per_second or DEFAULT_FRAMES_PER_SECOND))
	local reference = references[start_frame + elapsed_frames % frame_count]
	if SimpleAssets.resolve(reference) then
		sequence.shown = reference
	end
	return sequence.shown or reference
end

mod.hud_studio_simple_assets = SimpleAssets
return SimpleAssets
