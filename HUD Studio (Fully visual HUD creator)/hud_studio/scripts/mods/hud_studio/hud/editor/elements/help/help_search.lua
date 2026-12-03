---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_help_search then
	return mod.hud_studio_help_search
end

local Fuzzy = mod.dl.fuzzy
local Str = mod.dl.str

local MIN_QUALITY = 0.5

local BODY_MIN_LENGTH = 3

local SNIPPET_LEAD = 30
local ELLIPSIS = "..."

---@class HelpSearchText
---@field block HelpMarkdownBlock
---@field text string  plain: no rich-text tags
---@field lowered string?  body only

---@class HelpSearchArticle
---@field entry HelpEntry
---@field path string  "Folder > Article", plain
---@field headings HelpSearchText[]
---@field bodies HelpSearchText[]
---@field intro string?  its first paragraph, the snippet of a title hit

---@class HelpSearchHeading : HelpSearchText
---@field article HelpSearchArticle
---@field intro string?  the first paragraph under it

---@class HelpSearchIndex
---@field articles HelpSearchArticle[]
---@field headings HelpSearchHeading[]  every article's, flat
---@field separator string

---@class HelpSearchHit
---@field entry HelpEntry  the article to open
---@field block HelpMarkdownBlock?  the block to open it at; nil = its top
---@field path string  "Folder > Article" or "Folder > Article > Heading", plain
---@field positions integer[]?  the bytes of `path` the query landed on
---@field snippet string?  plain text from the article, opening near the match
---@field words string[]?  a near hit: the words of the text the query matched, to highlight instead of the query's

---@class HelpSearch
local HelpSearch = {}

---@param block HelpMarkdownBlock
---@return string?  nil for a block with no text of its own
local function plain_text(block)
	if block.kind == "table" then
		local cells = {}
		for _, row in ipairs(block.rows) do
			for _, cell in ipairs(row) do
				cells[#cells + 1] = Str.strip_rich_text(cell)
			end
		end
		return table.concat(cells, " ")
	elseif block.kind == "paragraph" or block.kind == "item" or block.kind == "code" then
		return Str.strip_rich_text(block.content)
	end
	return nil
end

---@param entries HelpEntry[]  the article tree, in index order
---@param blocks_of fun(entry: HelpEntry): HelpMarkdownBlock[]  an article's parsed blocks, its title heading first
---@param separator string  what stands between the parts of a path
---@return HelpSearchIndex
function HelpSearch.build(entries, blocks_of, separator)
	---@type HelpSearchIndex
	local index = { articles = {}, headings = {}, separator = separator }
	local folder_at_depth = {}

	for _, entry in ipairs(entries) do
		if not entry.file then
			folder_at_depth[entry.depth] = entry.title
		else
			local parts = {}
			for depth = 0, entry.depth - 1 do
				parts[#parts + 1] = folder_at_depth[depth]
			end
			parts[#parts + 1] = entry.title

			---@type HelpSearchArticle
			local article = { entry = entry, path = table.concat(parts, separator), headings = {}, bodies = {} }

			local awaiting_intro = article

			for block_index, block in ipairs(blocks_of(entry)) do

				if block.kind == "heading" and block_index > 1 then
					local heading = { block = block, text = block.content, article = article }
					article.headings[#article.headings + 1] = heading
					index.headings[#index.headings + 1] = heading
					awaiting_intro = heading
				elseif block.kind ~= "heading" then
					local text = plain_text(block)
					if text and text ~= "" then
						article.bodies[#article.bodies + 1] = { block = block, text = text, lowered = text:lower() }
						if awaiting_intro and block.kind ~= "code" then
							awaiting_intro.intro = text
							awaiting_intro = nil
						end
					end
				end
			end

			index.articles[#index.articles + 1] = article
		end
	end

	return index
end

---@param article HelpSearchArticle
---@return string
local function article_path(article)
	return article.path
end

---@param heading HelpSearchHeading
---@return string
local function heading_text(heading)
	return heading.text
end

---@param text string
---@param match_start integer
---@param lead integer?  bytes ahead of the match; SNIPPET_LEAD by default
---@return string
local function snippet_around(text, match_start, lead)
	lead = lead or SNIPPET_LEAD
	if match_start <= lead then
		return text
	end

	local word_start = text:find("%s%S", match_start - lead)
	local from = word_start and word_start < match_start and word_start + 1 or match_start
	return ELLIPSIS .. text:sub(from)
end

---@param lowered string
---@param words string[]
---@return integer?  nil unless all of them are there
local function all_words_in(lowered, words)
	local earliest = nil
	for word_index = 1, #words do
		local found_at = lowered:find(words[word_index], 1, true)
		if not found_at then
			return nil
		end
		earliest = math.min(earliest or found_at, found_at)
	end
	return earliest
end

---@param lowered string
---@param words string[]
---@param near_caches table<string, boolean>[]  per query word: text word -> matches, kept for one run
---@return integer?  nil unless all of them are there
---@return string[]?  the text words matched, one per query word
local function near_words_in(lowered, words, near_caches)
	local earliest, matched = nil, {}
	for word_index = 1, #words do
		local word, near_cache = words[word_index], near_caches[word_index]
		local found_at = nil
		for at, text_word in lowered:gmatch("()([%w_]+)") do
			local near = near_cache[text_word]
			if near == nil then
				local score = text_word:byte(1) == word:byte(1) and Fuzzy.score(word, text_word)
				near = score and score / #word >= MIN_QUALITY or false
				near_cache[text_word] = near
			end
			if near then
				found_at = at
				matched[word_index] = text_word
				break
			end
		end
		if not found_at then
			return nil
		end
		earliest = math.min(earliest or found_at, found_at)
	end
	return earliest, matched
end

---@generic T
---@param query string
---@param letters integer  the query's length without its spaces
---@param items T[]
---@param text_of fun(item: T): string
---@return T[]
local function good_matches(query, letters, items, text_of)
	local hits, scores = Fuzzy.rank(query, items, text_of)
	for rank = 1, #hits do
		if scores[rank] / letters < MIN_QUALITY then
			for dropped = #hits, rank, -1 do
				hits[dropped] = nil
			end
			break
		end
	end
	return hits
end

HelpSearch.MIN_QUALITY = MIN_QUALITY
HelpSearch.snippet_around = snippet_around
HelpSearch.all_words_in = all_words_in
HelpSearch.near_words_in = near_words_in
HelpSearch.good_matches = good_matches

---@param index HelpSearchIndex
---@param query string
---@param limit integer  hits to return at most
---@return HelpSearchHit[] hits  best first
---@return string[] words  the query's words, lower case: what a snippet is highlighted by
function HelpSearch.run(index, query, limit)
	local words = {}
	for word in query:lower():gmatch("%S+") do
		words[#words + 1] = word
	end
	local letters = #query:gsub("%s", "")

	---@type HelpSearchHit[]
	local hits = {}
	if letters == 0 then
		return hits, words
	end

	local title_hit = {}
	for _, article in ipairs(good_matches(query, letters, index.articles, article_path)) do
		if #hits >= limit then
			return hits, words
		end
		title_hit[article] = true
		hits[#hits + 1] = {
			entry = article.entry,
			path = article.path,
			positions = Fuzzy.positions(query, article.path),
			snippet = article.intro,
		}
	end

	for _, heading in ipairs(good_matches(query, letters, index.headings, heading_text)) do
		if #hits >= limit then
			return hits, words
		end
		local prefix = heading.article.path .. index.separator
		local positions = Fuzzy.positions(query, heading.text)
		for position_index = 1, #positions do
			positions[position_index] = positions[position_index] + #prefix
		end
		hits[#hits + 1] = {
			entry = heading.article.entry,
			block = heading.block,
			path = prefix .. heading.text,
			positions = positions,
			snippet = heading.intro,
		}
	end

	if letters < BODY_MIN_LENGTH then
		return hits, words
	end

	local near_caches = {}
	for word_index = 1, #words do
		near_caches[word_index] = {}
	end

	for pass = 1, 2 do
		for _, article in ipairs(index.articles) do

			if not title_hit[article] then
				for _, body in ipairs(article.bodies) do
					local match_start, matched
					if pass == 1 then
						match_start = all_words_in(body.lowered, words)
					else
						match_start, matched = near_words_in(body.lowered, words, near_caches)
					end
					if match_start then
						if #hits >= limit then
							return hits, words
						end
						title_hit[article] = true
						hits[#hits + 1] = {
							entry = article.entry,
							block = body.block,
							path = article.path,
							snippet = snippet_around(body.text, match_start),
							words = matched,
						}
						break
					end
				end
			end
		end
	end

	return hits, words
end

---@param text string
---@param words string[]  lower case
---@return integer[]  ascending, each once
function HelpSearch.word_positions(text, words)
	local lowered = text:lower()
	local marked = {}
	for word_index = 1, #words do
		local word = words[word_index]
		local found_at = lowered:find(word, 1, true)
		while found_at do
			for position = found_at, found_at + #word - 1 do
				marked[position] = true
			end
			found_at = lowered:find(word, found_at + #word, true)
		end
	end

	local positions = {}
	for position = 1, #text do
		if marked[position] then
			positions[#positions + 1] = position
		end
	end
	return positions
end

---@param text string
---@param positions integer[]?  ascending; one past the end of `text` is ignored
---@param color argb_table
---@return string
function HelpSearch.highlight(text, positions, color)
	if not positions or #positions == 0 then
		return text
	end

	local parts = {}
	local copied_to = 0
	local position_index = 1
	local options = { color = color }

	while position_index <= #positions and positions[position_index] <= #text do
		local run_start = positions[position_index]
		local run_end = run_start
		while positions[position_index + 1] == run_end + 1 and run_end < #text do
			position_index = position_index + 1
			run_end = run_end + 1
		end
		parts[#parts + 1] = text:sub(copied_to + 1, run_start - 1)
		parts[#parts + 1] = Str.rich_text(text:sub(run_start, run_end), options)
		copied_to = run_end
		position_index = position_index + 1
	end
	parts[#parts + 1] = text:sub(copied_to + 1)

	return table.concat(parts)
end

mod.hud_studio_help_search = HelpSearch

return HelpSearch
