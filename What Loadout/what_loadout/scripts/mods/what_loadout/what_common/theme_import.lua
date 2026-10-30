-- Import VS Code workbench colors by role, never from syntax tokens.
local Import = {}
local MAX_BYTES = 1024 * 1024
local MAX_INCLUDES = 4
local OPEN_VSX = "https://open-vsx.org/"
local ROLES = {
	label = {"foreground", "editor.foreground"},
	value = {"editor.foreground", "foreground"},
	white = {"editor.foreground", "foreground"},
	title = {"titleBar.activeForeground", "foreground", "editor.foreground"},
	terminal_text = {"editorHoverWidget.foreground", "editor.foreground", "foreground"},
	terminal_title = {"panelTitle.activeForeground", "foreground"},
	muted = {"descriptionForeground", "disabledForeground"},
	hint = {"descriptionForeground", "disabledForeground"},
	accent = {"focusBorder", "textLink.foreground"},
	total = {"textLink.foreground", "focusBorder"},
	panel = {"panel.background", "sideBar.background", "editor.background"},
	panel_dark = {"editor.background"},
	frame = {"panel.border", "contrastBorder"},
	corner = {"panel.border", "contrastBorder"},
	corner_selected = {"focusBorder"},
	ornament = {"panel.border", "contrastBorder"},
	button_ground = {"button.background"},
	button_ground_hover = {"button.hoverBackground"},
	button_ground_selected = {"button.hoverBackground", "button.background"},
	button_ground_disabled = {"button.secondaryBackground"},
	row_highlight = {"list.hoverBackground"},
	bar_leader = {"progressBar.background", "focusBorder"},
	bar_worst = {"editorError.foreground", "errorForeground"},
	card_ground = {"editorHoverWidget.background", "editor.background"},
	card_border = {"editorHoverWidget.border", "panel.border", "contrastBorder"},
	card_rule = {"editorHoverWidget.border", "panel.border"},
	card_header = {"sideBarSectionHeader.background", "sideBar.background"},
	card_header_glow = {"focusBorder"},
	cell = {"editor.background"},
	cell_rule = {"panel.border", "contrastBorder"},
	cell_border = {"panel.border", "contrastBorder"},
	dossier_ground = {"editor.background"},
	dossier_panel = {"sideBar.background", "panel.background"},
	compact_ground = {"editor.background"},
	list_ground = {"sideBar.background", "editor.background"},
	text_selection = {"editor.selectionBackground", "selection.background"},
	import_ground = {"editorWidget.background", "editor.background"},
	import_option = {"input.background", "editorWidget.background"},
	import_option_frame = {"input.border", "editorWidget.border", "panel.border"},
	import_option_selected = {"list.activeSelectionBackground"},
	warning = {"editorWarning.foreground"},
	worst = {"editorError.foreground", "errorForeground"},
	lost = {"editorError.foreground", "errorForeground"},
	won = {"testing.iconPassed", "terminal.ansiGreen"},
	gain = {"testing.iconPassed", "terminal.ansiGreen"},
	medical = {"editorInfo.foreground"},
}

local function hex_color(value)
	if type(value) ~= "string" or not value:match("^#%x+$") then return nil end
	local hex = value:sub(2)
	if #hex == 3 or #hex == 4 then
		hex = hex:gsub("%x", function(char) return char .. char end)
	end
	if #hex ~= 6 and #hex ~= 8 then return nil end
	-- The source alpha is validated, but the What UI retains its own opacity.
	return {255, tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16)}
end

-- Strip JSONC comments and trailing commas without touching quoted strings.
local function clean_jsonc(text)
	text = text:gsub("^\239\187\191", "")
	local out, i, quoted = {}, 1, false
	while i <= #text do
		local char, pair = text:sub(i, i), text:sub(i, i + 1)
		if quoted then
			out[#out + 1] = char
			if char == "\\" then
				i = i + 1
				out[#out + 1] = text:sub(i, i)
			elseif char == '"' then quoted = false end
		elseif char == '"' then quoted = true; out[#out + 1] = char
		elseif pair == "//" then
			i = text:find("\n", i + 2, true) or (#text + 1)
			out[#out + 1] = "\n"
		elseif pair == "/*" then
			local ending = text:find("*/", i + 2, true)
			if not ending then return nil end
			i = ending + 1
			out[#out + 1] = " "
		else out[#out + 1] = char end
		i = i + 1
	end
	text = table.concat(out)
	out, i, quoted = {}, 1, false
	while i <= #text do
		local char = text:sub(i, i)
		if quoted then
			out[#out + 1] = char
			if char == "\\" then
				i = i + 1; out[#out + 1] = text:sub(i, i)
			elseif char == '"' then quoted = false end
		elseif char == '"' then quoted = true; out[#out + 1] = char
		elseif char == "," then
			local next_char = text:match("^%s*(.)", i + 1)
			if next_char ~= "}" and next_char ~= "]" then out[#out + 1] = char end
		else out[#out + 1] = char end
		i = i + 1
	end
	return table.concat(out)
end

local function decode_text(text, decode)
	if type(text) ~= "string" or #text == 0 or #text > MAX_BYTES then return nil end
	local cleaned = clean_jsonc(text)
	if not cleaned then return nil end
	local ok, data = pcall(decode, cleaned)
	return ok and type(data) == "table" and data or nil
end

local function map_colors(data)
	local colors = data.colors or data["workbench.colorCustomizations"] or data
	if type(colors) ~= "table" then return nil, "invalid" end
	local mapped = {}
	for role, candidates in pairs(ROLES) do
		for _, key in ipairs(candidates) do
			local value = colors[key]
			if type(value) == "string" then
				local color = hex_color(value)
				if not color then return nil, "invalid" end
				mapped[role] = color
				break
			end
		end
	end
	if next(mapped) == nil then return nil, "no_colors" end
	return mapped
end

function Import.parse(text, decode)
	local data = decode_text(text, decode)
	if not data then return nil, "invalid" end
	if data.include then return nil, "inherited" end
	return map_colors(data)
end

-- vscodethemes.com slugs are lowercased labels with punctuation runs as hyphens.
local function slug(text)
	return (tostring(text or ""):lower():gsub("[^%w]+", "-"):gsub("^%-+", ""):gsub("%-+$", ""))
end

function Import.link(text)
	if type(text) ~= "string" or not text:match("^%s*%S+%s*$") then return nil end
	local publisher, extension, theme = text:match("vscodethemes%.com/e/([^/%.%s]+)%.([^/%s%?#]+)/?([^/%s%?#]*)")
	if not publisher then return nil end
	return {publisher = publisher, extension = extension, theme = theme:lower()}
end

local function encode(path)
	return (path:gsub("[^%w%-%._~/]", function(char) return string.format("%%%02X", char:byte()) end))
end

local function join(directory, relative)
	local parts = {}
	for part in (directory .. "/" .. relative):gmatch("[^/]+") do
		if part == ".." then parts[#parts] = nil
		elseif part ~= "." then parts[#parts + 1] = part end
	end
	return table.concat(parts, "/")
end

local function theme_path(manifest, wanted)
	local themes = type(manifest.contributes) == "table" and manifest.contributes.themes
	if type(themes) ~= "table" then return nil end
	local only
	for _, theme in ipairs(themes) do
		if type(theme) == "table" and type(theme.path) == "string" then
			local file = theme.path:match("([^/]+)%.json$")
			if wanted == "" or slug(theme.label) == wanted or slug(theme.id) == wanted or slug(file) == wanted then
				return theme.path
			end
			only = only == nil and theme.path or false
		end
	end
	return only or nil
end

local function github_root(repository)
	local url = type(repository) == "table" and repository.url or repository
	if type(url) ~= "string" then return nil end
	local owner, repo = url:match("github%.com[/:]([^/]+)/([^/#%s]+)")
	if not owner then owner, repo = url:match("^github:([^/]+)/([^/#%s]+)$") end
	if not owner then owner, repo = url:match("^([%w%-_%.]+)/([%w%-_%.]+)$") end
	if not owner then return nil end
	local root = "https://cdn.jsdelivr.net/gh/" .. encode(owner) .. "/" .. encode((repo:gsub("%.git$", ""))) .. "/"
	local directory = type(repository) == "table" and repository.directory
	if type(directory) == "string" and directory ~= "" then root = root .. encode(join("", directory)) .. "/" end
	return root
end

-- fetch(url, done) calls done with a decoded table, JSON text, or nil on failure.
-- Open VSX serves exact package files; marketplace-only themes fall back to their GitHub source.
function Import.resolve(link, fetch, decode, done)
	local function get(url, on_data, on_fail)
		fetch(url, function(body)
			local data = type(body) == "table" and body or decode_text(body, decode)
			if not data then return on_fail() end
			local ok = pcall(on_data, data)
			if not ok then done(nil, "invalid") end
		end)
	end
	local function network() done(nil, "network") end
	local function from_manifest(manifest, root)
		local path = theme_path(manifest, link.theme)
		if not path then return done(nil, "theme_missing") end
		local colors, depth = {}, 0
		local function finish() done(map_colors({colors = colors})) end
		-- The linked theme loads first; each included base only fills its gaps.
		local function load(file)
			depth = depth + 1
			get(root .. encode(file), function(theme)
				for key, value in pairs(type(theme.colors) == "table" and theme.colors or {}) do
					if colors[key] == nil then colors[key] = value end
				end
				if type(theme.include) == "string" and depth < MAX_INCLUDES then
					return load(join(file:match("^(.*)/[^/]*$") or "", theme.include))
				end
				finish()
			end, depth == 1 and network or finish)
		end
		load(join("", path))
	end
	local function marketplace()
		local publisher, extension = encode(link.publisher:lower()), encode(link.extension)
		get("https://" .. publisher .. ".gallery.vsassets.io/_apis/public/gallery/publisher/" .. publisher
			.. "/extension/" .. extension .. "/latest/assetbyname/Microsoft.VisualStudio.Code.Manifest", function(manifest)
			local root = github_root(manifest.repository)
			if not root then return network() end
			from_manifest(manifest, root)
		end, network)
	end
	get(OPEN_VSX .. "api/" .. encode(link.publisher) .. "/" .. encode(link.extension), function(info)
		if type(info.namespace) ~= "string" or type(info.name) ~= "string" or type(info.version) ~= "string" then
			return marketplace()
		end
		local root = OPEN_VSX .. "vscode/unpkg/" .. encode(info.namespace) .. "/" .. encode(info.name)
			.. "/" .. encode(info.version) .. "/extension/"
		get(root .. "package.json", function(manifest) from_manifest(manifest, root) end, network)
	end, marketplace)
end

function Import.backend_fetch(url, done)
	local managers = rawget(_G, "Managers")
	local backend = managers and managers.backend
	if not backend or type(backend.url_request) ~= "function" then return done(nil) end
	local ok, promise = pcall(backend.url_request, backend, url, {require_auth = false, response_timeout_seconds = 15})
	if not ok or type(promise) ~= "table" then return done(nil) end
	promise:next(function(data) done(type(data) == "table" and data.body or nil) end, function() done(nil) end)
end

local function clipboard_text()
	local clipboard = rawget(_G, "Clipboard")
	if not clipboard or type(clipboard.get) ~= "function" then return nil end
	local ok, text = pcall(clipboard.get)
	return ok and text or nil
end

function Import.bind(mod, theme, settings, decode, owner, fetch)
	local pending = false
	local function finish(colors, reason)
		pending = false
		if colors and settings.apply_import(mod, theme, colors, owner) == 0 then
			colors, reason = nil, "no_colors"
		end
		mod:notify("%s", mod:localize(colors and "theme_import_success" or "theme_import_" .. reason))
		return colors ~= nil
	end
	return function()
		if pending then return false end
		local text = clipboard_text()
		if not text then return finish(nil, "clipboard") end
		local link = Import.link(text)
		if not link then return finish(Import.parse(text, decode)) end
		pending = true
		mod:notify("%s", mod:localize("theme_import_fetching"))
		Import.resolve(link, fetch or Import.backend_fetch, decode, finish)
		return true
	end
end

return Import
