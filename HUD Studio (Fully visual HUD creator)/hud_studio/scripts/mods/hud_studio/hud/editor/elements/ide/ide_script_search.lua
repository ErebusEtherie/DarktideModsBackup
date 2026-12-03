---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_ide_script_search then
	return mod.hud_studio_ide_script_search
end

local HelpSearch = mod:core(mod.hud_studio_help_search, "hud/editor/elements/help/help_search")

local Fuzzy = mod.dl.fuzzy

local STRONG_PATH_QUALITY = 0.8

local CODE_MIN_LENGTH = 3

local SNIPPET_LEAD = 10

local MINE_KEY = ""

local REGIONS = { "setup", "body" }

---@class IdeScriptSearchHit
---@field row table  the ScriptList.collect() row: what to open
---@field path string  plain
---@field folders string[]  the parts of `path` before its last, the script's own name
---@field positions integer[]?  the bytes of `path` the query landed on (a path hit)
---@field region "setup"|"body"|nil  a code hit's box...
---@field line integer?  ...and its line there; nil for a path hit
---@field snippet string?  a code hit's line, indentation off, opening near the match
---@field words string[]?  a near hit: the words of the line it matched, to highlight instead of the query's

---@class IdeScriptSearch
local ScriptSearch = {}

local _lines, _next_lines = {}, {}

---@param source string
---@return { plain: string[], lowered: string[] }
local function lines_of(source)
	local entry = _next_lines[source] or _lines[source]
	if not entry then
		local plain, lowered = {}, {}
		for line in (source .. "\n"):gmatch("([^\n]*)\n") do
			plain[#plain + 1] = line
			lowered[#lowered + 1] = line:lower()
		end
		entry = { plain = plain, lowered = lowered }
	end
	_next_lines[source] = entry
	return entry
end

---@param lowered string
---@param needle string  lower case
---@return integer?  the first such byte
local function whole_at(lowered, needle)
	local opens, closes = needle:find("^[%w_]") ~= nil, needle:find("[%w_]$") ~= nil
	local at = lowered:find(needle, 1, true)
	while at do
		local stop = at + #needle
		local joined = (opens and lowered:sub(at - 1, at - 1):find("[%w_]"))
			or (closes and lowered:sub(stop, stop):find("[%w_]"))
		if not joined then
			return at
		end
		at = lowered:find(needle, at + 1, true)
	end
	return nil
end

---@param lowered string  a line that has every word (all_words_in)
---@param phrase string  the query's words, one space between
---@param words string[]
---@param match_start integer  where the earliest word is
---@return integer band, integer match_start
local function closeness(lowered, phrase, words, match_start)
	local phrase_at = whole_at(lowered, phrase)
	if phrase_at then
		return 1, phrase_at
	end
	for i = 1, #words do
		if not whole_at(lowered, words[i]) then
			return 3, match_start
		end
	end
	return 2, match_start
end

---@param line string
---@param match_start integer
---@return string
local function snippet_of(line, match_start)
	local indent = #line:match("^%s*")
	return HelpSearch.snippet_around(line:sub(indent + 1), math.max(match_start - indent, 1), SNIPPET_LEAD)
end

---@param row table  a script row
---@param separator string
---@return string text
---@return string[] folders  the headings' parts of it, outermost first: all of `text` before its last part
function ScriptSearch.path(row, separator)
	local parts = {}
	local parent = row.parent
	while parent do
		if parent.key ~= MINE_KEY then
			table.insert(parts, 1, parent.label)
		end
		parent = parent.parent
	end
	local label = row.workspace_function and row.name or row.label
	local field = row.target and row.target.field
	if field and not label:lower():find(field:lower(), 1, true) then
		label = label .. " (" .. field .. ")"
	end
	local text = #parts > 0 and (table.concat(parts, separator) .. separator .. label) or label
	return text, parts
end

---@param rows table[]  a ScriptList.collect() result
---@param query string
---@param limit integer  hits to return at most
---@param code_of fun(row: table): string?, string?  a script row's setup and body
---@param separator string  what stands between the parts of a path
---@return IdeScriptSearchHit[] hits  best first
---@return string[] words  the query's words, lower case: what a snippet is highlighted by
function ScriptSearch.run(rows, query, limit, code_of, separator)
	_lines, _next_lines = _next_lines, {}

	local words = {}
	for word in query:lower():gmatch("%S+") do
		words[#words + 1] = word
	end
	local letters = #query:gsub("%s", "")

	---@type IdeScriptSearchHit[]
	local hits = {}
	if letters == 0 then
		return hits, words
	end

	local scripts, paths, folders = {}, {}, {}
	for i = 1, #rows do
		local row = rows[i]
		if row.kind == "script" then
			scripts[#scripts + 1] = row
			paths[row], folders[row] = ScriptSearch.path(row, separator)
		end
	end
	local function path_of(row)
		return paths[row]
	end

	local strong_paths, loose_paths = {}, {}
	local ranked, scores = Fuzzy.rank(query, scripts, path_of)
	for rank = 1, #ranked do
		local quality = scores[rank] / letters
		if quality >= STRONG_PATH_QUALITY then
			strong_paths[#strong_paths + 1] = ranked[rank]
		elseif quality >= HelpSearch.MIN_QUALITY then
			loose_paths[#loose_paths + 1] = ranked[rank]
		end
	end

	local function add_paths(list)
		for _, row in ipairs(list) do
			if #hits >= limit then
				return false
			end
			hits[#hits + 1] = {
				row = row,
				path = paths[row],
				folders = folders[row],
				positions = Fuzzy.positions(query, paths[row]),
			}
		end
		return true
	end

	local near_words, near_caches = {}, {}
	for identifier in query:lower():gmatch("[%w_]+") do
		near_words[#near_words + 1] = identifier
		near_caches[#near_caches + 1] = {}
	end

	local sources = {}
	local function each_source(skip, visit)
		for _, row in ipairs(scripts) do
			if not skip[row] then
				sources.setup, sources.body = code_of(row)
				for _, region in ipairs(REGIONS) do
					local source = sources[region]
					if source and source ~= "" and visit(row, region, lines_of(source)) == false then
						return false
					end
				end
			end
		end
		return true
	end

	local code_hit = {}
	local function add_exact()
		local phrase = table.concat(words, " ")
		local found = {}
		each_source(code_hit, function(row, region, lines)
			for line = 1, #lines.lowered do
				local lowered = lines.lowered[line]
				local match_start = HelpSearch.all_words_in(lowered, words)
				if match_start then
					local band, at = closeness(lowered, phrase, words, match_start)
					found[#found + 1] = {
						row = row,
						region = region,
						line = line,
						plain = lines.plain[line],
						at = at,
						band = band,
						order = #found + 1,
					}
				end
			end
		end)
		table.sort(found, function(a, b)
			if a.band ~= b.band then
				return a.band < b.band
			end
			return a.order < b.order
		end)
		for i = 1, #found do
			if #hits >= limit then
				return false
			end
			local hit = found[i]
			code_hit[hit.row] = true
			hits[#hits + 1] = {
				row = hit.row,
				path = paths[hit.row],
				folders = folders[hit.row],
				region = hit.region,
				line = hit.line,
				snippet = snippet_of(hit.plain, hit.at),
			}
		end
		return true
	end

	local function add_near()
		return each_source(code_hit, function(row, region, lines)
			for line = 1, #lines.lowered do
				local match_start, matched = HelpSearch.near_words_in(lines.lowered[line], near_words, near_caches)
				if match_start then
					if #hits >= limit then
						return false
					end
					hits[#hits + 1] = {
						row = row,
						path = paths[row],
						folders = folders[row],
						region = region,
						line = line,
						snippet = snippet_of(lines.plain[line], match_start),
						words = matched,
					}
				end
			end
		end)
	end

	local search_code = letters >= CODE_MIN_LENGTH
	local _ = add_paths(strong_paths)
		and (not search_code or (add_exact() and (#near_words == 0 or add_near())))
		and add_paths(loose_paths)

	return hits, words
end

---@class IdeScriptSearchGroup  one script's hits, as the sidebar lists them under one heading
---@field row table
---@field path string
---@field folders string[]
---@field positions integer[]?  off its path hit, when the path matched
---@field lines IdeScriptSearchHit[]  its code hits, best first

---@param hits IdeScriptSearchHit[]  a ScriptSearch.run result
---@return IdeScriptSearchGroup[]
function ScriptSearch.group(hits)
	local groups, by_row = {}, {}
	for _, hit in ipairs(hits) do
		local group = by_row[hit.row]
		if not group then
			group = { row = hit.row, path = hit.path, folders = hit.folders, lines = {} }
			by_row[hit.row] = group
			groups[#groups + 1] = group
		end
		if hit.line then
			group.lines[#group.lines + 1] = hit
		else
			group.positions = hit.positions
		end
	end
	return groups
end

---@param hit IdeScriptSearchHit|IdeScriptSearchGroup
---@param separator string  what the search joined the path with
---@param folder_separator string  what to join the folders with
---@return string name, integer[]? name_positions, string folders, integer[]? folder_positions
function ScriptSearch.split_path(hit, separator, folder_separator)
	local folders = hit.folders

	local starts, name_start = {}, 1
	for k = 1, #folders do
		starts[k] = name_start
		name_start = name_start + #folders[k] + #separator
	end
	local name_positions, folder_positions = nil, nil
	if hit.positions then
		name_positions, folder_positions = {}, {}

		local shrink = #separator - #folder_separator
		for _, at in ipairs(hit.positions) do
			if at >= name_start then
				name_positions[#name_positions + 1] = at - name_start + 1
			else
				for k = #folders, 1, -1 do
					if at >= starts[k] then

						if at < starts[k] + #folders[k] then
							folder_positions[#folder_positions + 1] = at - (k - 1) * shrink
						end
						break
					end
				end
			end
		end
	end
	return hit.path:sub(name_start), name_positions, table.concat(folders, folder_separator), folder_positions
end

mod.hud_studio_ide_script_search = ScriptSearch

return ScriptSearch
