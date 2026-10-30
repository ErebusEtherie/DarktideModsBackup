---@class mod : DMFMod
local mod = get_mod("hud_studio")

if mod.hud_studio_mod_scaffold then
	return mod.hud_studio_mod_scaffold
end

local File = mod.dl.file
local ModInfo = mod:core(mod.hud_studio_mod_info, "document/mod_info")

---@class ModScaffold
local Scaffold = {}

local MOD_FILE = [[
return {
	run = function()
		fassert(rawget(_G, "new_mod"), "`<id>` encountered an error loading the Darktide Mod Framework.")

		new_mod("<id>", {
			mod_script = "<id>/scripts/mods/<id>/<id>",
			mod_data = "<id>/scripts/mods/<id>/<id>_data",
			mod_localization = "<id>/scripts/mods/<id>/<id>_localization",
		})
	end,
	packages = {},
}
]]

local REGISTRATION = [[
-- This mod's blocks, exported from HUD Studio. The list is regenerated on every export.
-- Keep this at the end of the script: it wraps the on_all_mods_loaded set above it.
local on_all_mods_loaded = mod.on_all_mods_loaded
mod.on_all_mods_loaded = function(...)
	if on_all_mods_loaded then
		on_all_mods_loaded(...)
	end
	local hud_studio = get_mod("hud_studio")
	local blocks = hud_studio and hud_studio.register_blocks and mod:io_dofile("<manifest>")
	if blocks then
		hud_studio.register_blocks(mod, blocks)
	end
end
]]

local MAIN_FILE = [[
local mod = get_mod("<id>")

]] .. REGISTRATION

local DATA_FILE = [[
local mod = get_mod("<id>")

return {
	name = mod:localize("mod_name"),
	description = mod:localize("mod_description"),
	is_togglable = true,
}
]]

local LOCALIZATION_FILE = [[
return {
	mod_name = {
		en = <name>,
	},
	mod_description = {
		en = <description>,
	},
}
]]

local NEXUS_DESCRIPTION_SNIPPET = [[
[b][size=4]Installation Instructions[/size][/b]

HUD Studio mods don't add anything to your screen by themselves - you need to open the HUD Studio editor, open the Library, and pick which elements you want. HUD elements in the mod are called [b]Blocks.[/b] 

[i]The steps below assume that you installed HUD Studio.[/i]

Step by step:
[list=1]
[*]In-game, go to[b] Settings > Mod Settings > HUD Studio[/b][/*]
[*]Bind a key to the [b]Toggle Editor[/b] setting[/*]
[*]Close the settings, and [b]in the Meatgrinder / Hub[/b], press the key you just bound to open the editor[/*]
[*]In the [b]Blocks [/b]panel that just opened, at the top, click the [b]Library[/b] button[/*]
[*]On the left-hand side of the library, [b]click on <name>[/b][/*]
[/list]
From there, you will see a listing of this mod's HUD elements - have a read at what's available, pick and choose which ones you like, and add them to your screen (Canvas) by clicking on 'Add To Canvas'.

The [b]Read From [/b]section selects which player's information is being used in the selected block. For a complete set of player panels for example, you would select Player 1 -> Add to Canvas, then Player 2 -> Add to Canvas, etc. until all player slots are filled.

Take a look at [url=https://www.nexusmods.com/warhammer40kdarktide/mods/1263]HUD Studio's Nexus page[/url] for an explanation of how the mod works.
]]

local DESCRIPTION = "HUD blocks for HUD Studio."

---@param template string
---@param id string
---@param manifest_path string
---@param name string
---@return string
local function filled(template, id, manifest_path, name)

	local text = template:gsub("<id>", function()
		return id
	end)
	text = text:gsub("<manifest>", function()
		return manifest_path
	end)
	text = text:gsub("<description>", function()
		return string.format("%q", DESCRIPTION)
	end)

	return (text:gsub("<name>", function()
		return string.format("%q", name)
	end))
end

---@param manifest_path string
---@return string
function Scaffold.registration_snippet(manifest_path)
	return (REGISTRATION:gsub("<manifest>", function()
		return manifest_path
	end))
end

---@param name string
---@return string
function Scaffold.nexus_description_snippet(name)

	return (NEXUS_DESCRIPTION_SNIPPET:gsub("<name>", function()
		return name
	end))
end

---@param id string
---@return boolean
function Scaffold.mod_exists(id)
	return File.file_exists(File.mods(id .. "/" .. id .. ".mod"))
end

---@param id string  a valid name (Schema.is_valid_name): it becomes folder and file names
---@param manifest_path string
---@param name string?  the mod's readable name, for its info.json and its localization; the id when blank
---@param author string?  who its info.json credits; left empty when blank, which the workspace's card flags
---@return boolean ok
---@return string? reason
function Scaffold.create(id, manifest_path, name, author)
	if Scaffold.mod_exists(id) then
		return false, "mod already exists"
	end
	name = (name and name:match("%S")) and name or id
	local scripts = id .. "/scripts/mods/" .. id .. "/"

	local wrote, why = File.write(File.mods(id .. "/info.json"), ModInfo.source(name, DESCRIPTION, author or ""))
	if not wrote then
		return false, tostring(why)
	end
	local files = {
		{ scripts .. id .. ".lua", MAIN_FILE },
		{ scripts .. id .. "_data.lua", DATA_FILE },
		{ scripts .. id .. "_localization.lua", LOCALIZATION_FILE },
		{ id .. "/" .. id .. ".mod", MOD_FILE },
	}
	for i = 1, #files do
		local ok, reason = File.write(File.mods(files[i][1]), filled(files[i][2], id, manifest_path, name))
		if not ok then
			return false, tostring(reason)
		end
	end
	return true
end

local LOAD_ORDER = "mod_load_order.txt"

---@return boolean
function Scaffold.load_order_readable()
	return File.read(File.mods(LOAD_ORDER)) ~= nil
end

---@param id string
---@return boolean ok
---@return string? reason
function Scaffold.add_to_load_order(id)
	local path = File.mods(LOAD_ORDER)
	local text = File.read(path)
	if not text then
		return false, "mod_load_order.txt could not be read"
	end

	local wanted = string.lower(id)
	for line in text:gmatch("[^\r\n]+") do
		local entry = line:match("^%s*(.-)%s*$")
		if entry:sub(1, 2) ~= "--" and string.lower(entry) == wanted then
			return true
		end
	end
	local lead = (text == "" or text:sub(-1) == "\n") and "" or "\n"
	return File.append(path, lead .. id .. "\n")
end

mod.hud_studio_mod_scaffold = Scaffold

return Scaffold
