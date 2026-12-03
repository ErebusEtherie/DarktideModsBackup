---@class DarkLib
---@field fuzzy DL_Fuzzy

local byte, find, lower, sub = string.byte, string.find, string.lower, string.sub
local max, min = math.max, math.min

local MAX_HAYSTACK = 1024

local SCORE_NONE = -math.huge

local GAP_LEADING = -0.005
local GAP_INNER = -0.01
local GAP_TRAILING = -0.005

local MATCH_CONSECUTIVE = 1.0

local MATCH_AFTER_SLASH = 0.9
local MATCH_WORD_START = 0.8
local MATCH_CAPITAL = 0.7
local MATCH_AFTER_DOT = 0.6

local SYNONYM_PER_LETTER = 0.7

local SYNONYM_MIN_PREFIX = 3

local BYTE_SLASH, BYTE_DOT = byte("/"), byte(".")
local BYTE_SPACE, BYTE_DASH, BYTE_UNDERSCORE = byte(" "), byte("-"), byte("_")
local BYTE_LOWER_A, BYTE_LOWER_Z = byte("a"), byte("z")
local BYTE_UPPER_A, BYTE_UPPER_Z = byte("A"), byte("Z")

---@param mod mod
return function(mod)
	---@class DL_Fuzzy
	local Fuzzy = {}

	---@type integer[]
	local _haystack_bytes = {}
	---@type number[]
	local _bonuses = {}

	---@type number[][]
	local _ending_here = {}

	---@type number[][]
	local _best_so_far = {}

	---@type table<string, string[]>
	local _synonyms = {}

	---@param rows number[][]
	---@param index integer
	---@return number[]
	local function scratch_row(rows, index)
		local row = rows[index]
		if not row then
			row = {}
			rows[index] = row
		end
		return row
	end

	---@param previous integer  the byte before, `/` for the first
	---@param current integer
	---@return number
	local function bonus_after(previous, current)
		if previous == BYTE_SLASH then
			return MATCH_AFTER_SLASH
		elseif previous == BYTE_SPACE or previous == BYTE_DASH or previous == BYTE_UNDERSCORE then
			return MATCH_WORD_START
		elseif previous == BYTE_DOT then
			return MATCH_AFTER_DOT
		elseif
			previous >= BYTE_LOWER_A
			and previous <= BYTE_LOWER_Z
			and current >= BYTE_UPPER_A
			and current <= BYTE_UPPER_Z
		then
			return MATCH_CAPITAL
		end
		return 0
	end

	---@param haystack string
	---@return string lowered  what the words are matched against
	local function prepare(haystack)
		if #haystack > MAX_HAYSTACK then
			haystack = sub(haystack, 1, MAX_HAYSTACK)
		end

		local lowered = lower(haystack)
		local previous = BYTE_SLASH
		for at = 1, #haystack do
			local current = byte(haystack, at)
			_haystack_bytes[at] = byte(lowered, at)
			_bonuses[at] = bonus_after(previous, current)
			previous = current
		end

		return lowered
	end

	---@param word string  lower case
	---@param lowered string  from `prepare`
	---@return number?  nil when the word's letters are not there in order
	local function score_word(word, lowered)

		local found_at = 0
		for letter = 1, #word do
			found_at = find(lowered, sub(word, letter, letter), found_at + 1, true)
			if not found_at then
				return nil
			end
		end

		local word_length, haystack_length = #word, #lowered

		for letter = 1, word_length do
			local letter_byte = byte(word, letter)
			local ending_here = scratch_row(_ending_here, letter)
			local best_so_far = scratch_row(_best_so_far, letter)
			local previous_ending = _ending_here[letter - 1]
			local previous_best = _best_so_far[letter - 1]
			local gap = letter == word_length and GAP_TRAILING or GAP_INNER
			local running = SCORE_NONE

			for at = 1, haystack_length do
				local score = SCORE_NONE
				if _haystack_bytes[at] == letter_byte then
					if letter == 1 then
						score = (at - 1) * GAP_LEADING + _bonuses[at]
					elseif at > 1 then
						score = max(previous_best[at - 1] + _bonuses[at], previous_ending[at - 1] + MATCH_CONSECUTIVE)
					end
				end
				running = max(score, running + gap)
				ending_here[at] = score
				best_so_far[at] = running
			end
		end

		return _best_so_far[word_length][haystack_length]
	end

	---@param word_length integer
	---@param haystack_length integer
	---@param positions integer[]
	local function backtrack(word_length, haystack_length, positions)
		local at = haystack_length

		local must_match = false

		for letter = word_length, 1, -1 do
			local ending_here, best_so_far = _ending_here[letter], _best_so_far[letter]
			while at >= 1 do
				local score = ending_here[at]
				if score ~= SCORE_NONE and (must_match or score == best_so_far[at]) then
					must_match = letter > 1
						and at > 1
						and best_so_far[at] == _ending_here[letter - 1][at - 1] + MATCH_CONSECUTIVE
					positions[#positions + 1] = at
					at = at - 1
					break
				end
				at = at - 1
			end
		end
	end

	---@param lowered string
	---@param term string
	---@return integer?
	local function word_start_of(lowered, term)
		local at = find(lowered, term, 1, true)
		while at do
			if at == 1 or not find(sub(lowered, at - 1, at - 1), "%w") then
				return at
			end
			at = find(lowered, term, at + 1, true)
		end
		return nil
	end

	---@param word string  lower case
	---@param lowered string  from `prepare`
	---@return number?  nil for no match
	---@return integer? synonym_at
	---@return integer? synonym_length
	local function score_with_synonyms(word, lowered)
		local score = score_word(word, lowered)
		local synonyms = _synonyms[word]
		if not synonyms then
			return score
		end

		local synonym_score = #word * SYNONYM_PER_LETTER
		if score and score >= synonym_score then
			return score
		end
		for index = 1, #synonyms do
			local at = word_start_of(lowered, synonyms[index])
			if at then
				return synonym_score, at, #synonyms[index]
			end
		end
		return score
	end

	---@param query string
	---@return string[]  its words, lower case; words that spell a synonym term come back as one
	local function words_of(query)
		local words = {}
		for word in lower(query):gsub("'", ""):gmatch("%S+") do
			local phrase = #words > 0 and words[#words] .. " " .. word
			if phrase and _synonyms[phrase] then
				words[#words] = phrase
			else
				words[#words + 1] = word
			end
		end
		return words
	end

	---@param words string[]
	---@param haystack string
	---@param literal boolean?  no synonyms
	---@return number?
	local function score_words(words, haystack, literal)
		local lowered = prepare(haystack)
		local score_of = literal and score_word or score_with_synonyms
		local total = 0
		for index = 1, #words do
			local score = score_of(words[index], lowered)
			if not score then
				return nil
			end
			total = total + score
		end
		return total
	end

	---@param groups string[][]  lower case terms
	function Fuzzy.set_synonyms(groups)
		_synonyms = {}
		for _, group in ipairs(groups) do
			local added = {}
			for _, term in ipairs(group) do
				for length = min(SYNONYM_MIN_PREFIX, #term), #term do
					local word = sub(term, 1, length)
					if not added[word] then
						added[word] = true
						local synonyms = _synonyms[word] or {}
						_synonyms[word] = synonyms
						for index = 1, #group do
							synonyms[#synonyms + 1] = group[index]
						end
					end
				end
			end
		end
	end

	---@param lowered string  the text, lower case
	---@param word string  lower case, no whitespace
	---@return boolean
	function Fuzzy.has_word(lowered, word)
		lowered, word = lowered:gsub("'", ""), word:gsub("'", "")
		if find(lowered, word, 1, true) then
			return true
		end
		local synonyms = _synonyms[word]
		for index = 1, synonyms and #synonyms or 0 do
			if word_start_of(lowered, synonyms[index]) then
				return true
			end
		end
		return false
	end

	---@param query string
	---@param haystack string
	---@return number?  nil for no match; 0 for a query with no words, which matches anything
	function Fuzzy.score(query, haystack)
		return score_words(words_of(query), haystack)
	end

	---@param query string
	---@param haystack string
	---@return integer[]?  ascending byte indices, each once; nil for no match
	function Fuzzy.positions(query, haystack)
		local words = words_of(query)
		local lowered = prepare(haystack)
		local positions = {}

		for index = 1, #words do
			local score, synonym_at, synonym_length = score_with_synonyms(words[index], lowered)
			if not score then
				return nil
			end
			if synonym_at then
				for at = synonym_at, synonym_at + synonym_length - 1 do
					positions[#positions + 1] = at
				end
			else
				backtrack(#words[index], #lowered, positions)
			end
		end

		table.sort(positions)

		local kept = 0
		for index = 1, #positions do
			if positions[index] ~= positions[kept] then
				kept = kept + 1
				positions[kept] = positions[index]
			end
		end
		for index = #positions, kept + 1, -1 do
			positions[index] = nil
		end

		return positions
	end

	---@generic T
	---@param query string
	---@param items T[]
	---@param text_of (fun(item: T): string?)?  the text to match an item on (nil skips it); without one the items are the texts
	---@param literal boolean?  no synonyms: the query is a name being typed, not a thing being looked for
	---@return T[] hits
	---@return number[] scores  the score of each hit, same order
	function Fuzzy.rank(query, items, text_of, literal)
		local words = words_of(query)
		local matched, matched_scores = {}, {}

		for index = 1, #items do
			local text = items[index]
			if text_of then
				text = text_of(text)
			end
			local score = text and score_words(words, text, literal)
			if score then
				matched[#matched + 1] = index
				matched_scores[index] = score
			end
		end

		table.sort(matched, function(left, right)
			local left_score, right_score = matched_scores[left], matched_scores[right]
			if left_score ~= right_score then
				return left_score > right_score
			end
			return left < right
		end)

		local hits, scores = {}, {}
		for rank = 1, #matched do
			hits[rank] = items[matched[rank]]
			scores[rank] = matched_scores[matched[rank]]
		end

		return hits, scores
	end

	return Fuzzy
end
