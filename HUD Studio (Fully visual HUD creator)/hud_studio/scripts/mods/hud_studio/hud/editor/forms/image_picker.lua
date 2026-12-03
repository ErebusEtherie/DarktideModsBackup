---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_image_picker then
	return mod.hud_studio_image_picker
end

local SimpleAssets = mod:core(mod.hud_studio_simple_assets, "blocks/simple_assets")
local CompositeMaterial = mod:core(mod.hud_studio_composite_material, "blocks/composite_material")
local MaterialDeps = mod:core(mod.hud_studio_material_deps, "document/material_deps")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")

---@class ImagePicker
local ImagePicker = {}

---@type table[]|nil
local image_mod_options_cache = nil

local function image_mod_options()
	if not image_mod_options_cache then
		local File = mod.dl.file
		image_mod_options_cache = {}
		local enabled_mods = mod.dl.mods.enabled()
		for i = 1, #enabled_mods do
			local name = enabled_mods[i]:get_name()
			local option = { value = name, text = name }

			if enabled_mods[i] == mod then
				table.insert(image_mod_options_cache, 1, option)
			elseif File.is_dir(File.mods(name .. "/assets")) or File.is_dir(File.user_mods(name .. "/assets")) then
				image_mod_options_cache[#image_mod_options_cache + 1] = option
			end
		end
	end
	return image_mod_options_cache
end

---@param reference string
---@return DropdownGridSlotDrawCallback
local function image_slot_draw(reference)
	return function(x, y, z, w, h, slot_state)
		local d = slot_state.draw
		local descriptor = SimpleAssets.resolve(reference)
		if descriptor and MaterialDeps.ready_to_draw(descriptor.material) then
			local material = CompositeMaterial.resolve(d.ui_renderer, descriptor)
			if material then
				d:texture(material, x, y, z, w, h)
			end
		end
	end
end

local function image_file_options(parts)
	local memo_files, memo_path, memo_options = nil, nil, nil
	return function()
		local mod_name, path = parts()
		local files, listed = SimpleAssets.files(mod_name)
		if files == memo_files and path == memo_path then
			return memo_options
		end
		local options = {}
		local found = path == ""
		for i = 1, #files do
			options[i] = {
				value = files[i],
				text = files[i],
				slot_draw = image_slot_draw(SimpleAssets.join(mod_name, files[i])),
			}
			found = found or files[i] == path
		end

		if listed and not found then
			table.insert(options, 1, { value = path, text = mod:localize("image_file_missing", path) })
		end
		if #options == 0 then

			local key = (not SimpleAssets.available() and "image_simple_assets_missing")
				or (listed and "image_files_none")
				or "image_files_loading"
			options[1] = { value = "", text = mod:localize(key), disabled = true }
		end
		memo_files, memo_path, memo_options = files, path, options
		return options
	end
end

local function font_file_options(parts)
	local memo_files, memo_path, memo_landed, memo_options = nil, nil, nil, nil
	return function()
		local mod_name, path = parts()
		local files = SimpleAssets.font_files(mod_name)
		local landed = SimpleAssets.fonts_landed()
		if files == memo_files and path == memo_path and landed == memo_landed then
			return memo_options
		end
		local options = {}
		local found = path == ""
		for i = 1, #files do
			local file = files[i]
			options[i] = {
				value = file,
				text = (file:sub(#SimpleAssets.FONTS_FOLDER + 1):gsub("%.[sS][lL][uU][gG]$", "")),
				font = SimpleAssets.font(SimpleAssets.join(mod_name, file)),
			}
			found = found or file == path
		end

		if not found then
			table.insert(options, 1, { value = path, text = mod:localize("image_file_missing", path) })
		end
		if #options == 0 then
			options[1] = { value = "", text = mod:localize("font_files_none"), disabled = true }
		end
		memo_files, memo_path, memo_landed, memo_options = files, path, landed, options
		return options
	end
end

---@param get fun(): any
---@param set fun(reference: string)
---@param hidden? fun(): boolean
---@param trailing? FormControl  rides at the row's end (the fill's Flip)
---@param fonts? boolean  pick a .slug font from the mod's fonts folder instead (a Text node's Custom font)
function ImagePicker.controls(get, set, hidden, trailing, fonts)
	local function parts()
		return SimpleAssets.split(get())
	end
	local row = {
		Control.dropdown({
			searchable = true,
			weight = 2,
			tooltip = { id = fonts and "font_mod_tooltip" or "image_mod_tooltip" },
			options = image_mod_options,
			get = function()
				local mod_name = parts()
				return mod_name
			end,

			set = function(v)
				set(SimpleAssets.join(v, ""))
			end,
		}),
		Control.dropdown({
			weight = 3,
			dropdown_grid = not fonts and { columns = 5, close_on_click = true } or nil,
			tooltip = { id = fonts and "font_file_tooltip" or "image_file_tooltip" },
			options = fonts and font_file_options(parts) or image_file_options(parts),
			get = function()
				local _, path = parts()
				return path
			end,
			set = function(v)
				local mod_name = parts()
				set(SimpleAssets.join(mod_name, v))
			end,
		}),
	}
	if trailing then
		trailing.weight = 2
		row[3] = trailing
	end
	row.hidden = hidden
	return row
end

function ImagePicker.refresh()
	image_mod_options_cache = nil
	SimpleAssets.refresh_listings()
end

mod.hud_studio_image_picker = ImagePicker

return ImagePicker
