---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_export_assets then
	return mod.hud_studio_export_assets
end

local SimpleAssets = mod:core(mod.hud_studio_simple_assets, "blocks/simple_assets")
local SimpleAudio = mod:core(mod.hud_studio_simple_audio, "blocks/simple_audio")

local OWN_MOD = mod:get_name()
local File = mod.dl.file

local AUDIO_EXTENSIONS = { "mp3", "ogg", "wav", "flac", "opus", "m4a", "aac", "wma" }

local ASSET_CALL = "simple_asset%s*%(%s*[\"']([^\"']+)[\"']%s*%)"

local GIF_CALL = "simple_asset_gif%s*%(%s*[\"']([^\"']*)[\"']%s*,%s*[\"'](%w+)[\"']%s*,%s*(%d+)%s*,%s*(%d+)"

local SEQUENCE = "^(.*)/(%d+)%.%.(%d+)%.([^./]+)$"
local ROOT_SEQUENCE = "^(%d+)%.%.(%d+)%.([^./]+)$"

---@class ExportAssets
local ExportAssets = {}

---@param blocks BlockData[]
---@return string[] paths  each once, sorted
function ExportAssets.paths(blocks)
	local found = {}

	---@param folder string  "" == the assets folder itself
	local function add_frames(folder, extension, first_frame, last_frame)
		local prefix = "assets/" .. (folder ~= "" and folder .. "/" or "")
		for frame = tonumber(first_frame), tonumber(last_frame) do
			found[prefix .. frame .. "." .. extension] = true
		end
	end

	---@param path string
	local function add_image(path)
		local folder, first_frame, last_frame, extension = path:match(SEQUENCE)
		if not folder then
			first_frame, last_frame, extension = path:match(ROOT_SEQUENCE)
			folder = ""
		end
		if first_frame then
			add_frames(folder, extension, first_frame, last_frame)
		elseif path ~= "" then
			found["assets/" .. path] = true
		end
	end

	local function scan(value)
		if type(value) == "string" then
			if SimpleAssets.is_ref(value) then
				local mod_name, path = SimpleAssets.split(value)
				if mod_name == OWN_MOD then
					add_image(path)
				end
			elseif value:find("simple_asset", 1, true) then
				for path in value:gmatch(ASSET_CALL) do
					add_image(path)
				end
				for folder, extension, first_frame, last_frame in value:gmatch(GIF_CALL) do
					add_frames(folder, extension, first_frame, last_frame)
				end
			end
		elseif type(value) == "table" then
			for key, inner in pairs(value) do

				if key ~= SimpleAssets.PARKED_KEY then
					scan(inner)
				end
			end
		end
	end

	for b = 1, #blocks do
		local block = blocks[b]
		scan(block)
		local events = block.events or {}
		for e = 1, #events do
			local actions = events[e].actions or {}
			for a = 1, #actions do
				local action = actions[a]
				local mod_name, path = SimpleAudio.split(action.file)

				if (action.kind or "audio") == "audio" and mod_name == OWN_MOD and path ~= "" then
					if SimpleAudio.is_random(path) then

						local folder = SimpleAudio.folder_of(path)
						local inside = "audio/" .. (folder ~= "" and folder .. "/" or "")

						for x = 1, #AUDIO_EXTENSIONS do
							for _, root in ipairs({ File.mods, File.user_mods }) do
								local names = File.list(root(OWN_MOD .. "/" .. inside), AUDIO_EXTENSIONS[x])
								for n = 1, #names do
									found[inside .. names[n]] = true
								end
							end
						end
					else
						found["audio/" .. path] = true
					end
				end
			end
		end
	end

	local paths = {}
	for path in pairs(found) do
		paths[#paths + 1] = path
	end
	table.sort(paths)
	return paths
end

mod.hud_studio_export_assets = ExportAssets

return ExportAssets
