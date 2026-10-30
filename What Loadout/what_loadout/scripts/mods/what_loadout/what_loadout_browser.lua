local loadout_mod = rawget(_G, "get_mod") and get_mod("what_loadout")
local require_loadout = loadout_mod and loadout_mod.what_loadout_load_module or require
local Pagination = require_loadout("what_common/pagination")
local Names = require_loadout("what_common/names")

local Browser = {}
Browser.__index = Browser

local COMMENT_LIMIT = 500
local BUILDS_PER_PAGE = 6
Browser.BUILDS_PER_PAGE = BUILDS_PER_PAGE
local SOURCE_NAMES_IN_NOTE = 3

local function clean_comment(value)
	value = tostring(value or "")
	local utf8 = rawget(_G, "Utf8")
	if utf8 then return utf8.sub_string(value, 1, math.min(COMMENT_LIMIT, utf8.string_length(value))) end

	local count, last = 0, 0
	for start, char in value:gmatch("()([%z\1-\127\194-\244][\128-\191]*)") do
		count = count + 1
		if count > COMMENT_LIMIT then break end
		last = start + #char - 1
	end
	value = value:sub(1, last)

	return value
end

local function player_of(record)
	return type(record) == "table" and type(record.player) == "table" and record.player or {}
end

local function item_name(player, slot)
	local weapons = type(player.weapons) == "table" and player.weapons or {}
	local item = type(weapons[slot]) == "table" and weapons[slot] or {}

	return tostring(item.display_name or "-")
end

local function fallback_archetype(name)
	return tostring(name or "unknown")
end

local function localize(self, key, fallback, ...)
	if type(self.localize) == "function" then
		return self.localize(key, ...)
	end

	return string.format(fallback, ...)
end

local function compact_source_names(self, names)
	if #names <= SOURCE_NAMES_IN_NOTE then
		return table.concat(names, ", ")
	end

	local shown = {}

	for i = 1, SOURCE_NAMES_IN_NOTE do
		shown[i] = names[i]
	end

	shown[#shown + 1] = localize(self, "wl_library_more", "+%d more",
		#names - SOURCE_NAMES_IN_NOTE)

	return table.concat(shown, ", ")
end

function Browser.new(file_store, archetype_label, page_size, localize_text)
	page_size = math.floor(tonumber(page_size) or BUILDS_PER_PAGE)
	if page_size < 1 then page_size = BUILDS_PER_PAGE end
	return setmetatable({
		file_store = file_store,
		archetype_label = type(archetype_label) == "function" and archetype_label or fallback_archetype,
		localize = type(localize_text) == "function" and localize_text or nil,
		page_size = page_size,
		records = {},
		selected_index = 1,
		list_page = 1,
		path = nil,
		error = nil,
		next_build_id = nil,
	}, Browser)
end

function Browser:page_count()
	return Pagination.page_count(#self.records, self.page_size)
end

function Browser:load(decode, deps)
	local records, path, code, err, next_build_id = self.file_store.load(decode, deps)

	self.path = path
	self.error = code == "missing" and nil or err
	self.records = type(records) == "table" and records or {}
	self.library = self.records
	self.next_build_id = tonumber(next_build_id)
	self.selected_index = math.max(1, math.min(self.selected_index, math.max(1, #self.records)))
	self.list_page = Pagination.page_for_index(self.selected_index, self.page_size)

	return self.records, path, code, err
end

local function save_options(deps, next_build_id)
	if next_build_id == nil then
		return deps
	end

	local options = {}

	for key, value in pairs(deps or {}) do
		options[key] = value
	end

	options.next_build_id = next_build_id

	return options
end

-- Sorted, so a character's made-up name does not depend on library order.
local function library_names(records, file_store)
	local seen, list, gender_of = {}, {}, {}
	local function add(name, gender)
		if type(name) == "string" and not seen[name] then
			seen[name] = true
			list[#list + 1] = name
		end
		if type(name) == "string" and gender_of[name] == nil then gender_of[name] = gender end
	end
	local sources = type(file_store) == "table" and file_store.source_names
	for i = 1, #records do
		local player = player_of(records[i])
		add(player.name, player.gender)
		if type(sources) == "function" then
			for _, name in ipairs(sources(records[i]) or {}) do add(name) end
		end
	end
	table.sort(list)
	local genders = {}
	for i = 1, #list do genders[i] = gender_of[list[i]] end
	local generated, names = Names.distinct(list, genders), {}
	for i = 1, #list do names[list[i]] = generated[i] end
	return names
end

function Browser:use_generated_names(enabled)
	self.generated_names = enabled == true
end

-- The whole loaded library is named at once, so filtered pickers agree with F8.
function Browser:shown_name(name)
	if not self.generated_names or type(name) ~= "string" then return name end
	local library = self.library or self.records
	if self.names_for ~= library then
		self.names_for, self.names = library, library_names(library, self.file_store)
	end
	return self.names[name] or Names.generated(name) or name
end

function Browser:retain_archetype(archetype)
	local wanted = tostring(archetype or "")
	local filtered = {}

	for i = 1, #self.records do
		local record = self.records[i]
		local player = player_of(record)

		if tostring(player.archetype or "") == wanted then
			filtered[#filtered + 1] = record
		end
	end

	self.records = filtered
	self.selected_index = 1
	self.list_page = 1

	return filtered
end

function Browser:current()
	return self.records[self.selected_index]
end

function Browser:move(delta)
	local page_count = self:page_count()

	if page_count <= 1 then
		self.list_page = 1

		return self:current(), false
	end

	local previous_page = self.list_page

	-- Clamp rather than wrap, matching the what_stats history browser: at either
	-- end the button goes inactive instead of jumping to the far side.
	self.list_page = Pagination.clamp_page(self.list_page + (tonumber(delta) or 0),
		#self.records, self.page_size)
	self.selected_index = Pagination.index(self.list_page, 1, self.page_size)

	return self:current(), self.list_page ~= previous_page
end

function Browser:select(index)
	index = math.floor(tonumber(index) or 0)

	if index < 1 or index > #self.records or index == self.selected_index then
		return self:current(), false
	end

	self.selected_index = index
	self.list_page = Pagination.page_for_index(index, self.page_size)

	return self:current(), true
end


function Browser:select_slot(slot)
	local index = Pagination.index(self.list_page, tonumber(slot) or 0, self.page_size)

	return self:select(index)
end

function Browser:list_rows()
	local rows = {}
	local page = Pagination.paginate(self.records, self.list_page, self.page_size)
	local first = Pagination.index(page.page, 1, self.page_size)

	for slot = 1, self.page_size do
		local index = first + slot - 1
		local record = page.rows[slot]

		if record then
			local player = player_of(record)
			local marker = index == self.selected_index and "> " or "  "
			local archetype = player.archetype and self.archetype_label(player.archetype) or nil
			if archetype == nil or archetype == "" or archetype == "unknown" then
				archetype = localize(self, "wl_library_unknown", "Unknown")
			end
			local title = localize(self, "wl_library_row_title", "%d. %s (%s)", index,
				tostring(self:shown_name(player.name) or localize(self, "wl_library_unknown", "Unknown")),
				archetype)
			local subtitle = item_name(player, "melee") .. " / " .. item_name(player, "ranged")

			rows[slot] = {
				index = index,
				title = title,
				subtitle = subtitle,
				text = localize(self, "wl_library_row_text", "%s%s  -  %s",
					marker,
					title,
					subtitle
				),
			}
		else
			rows[slot] = { text = " " }
		end
	end

	return rows
end

function Browser:list_status()
	return localize(self, "wl_library_list_status", "Build list - page %d of %d (%d saved)",
		self.list_page, self:page_count(), #self.records)
end

function Browser:comment()
	local record = self:current()

	return record and clean_comment(record.comment) or ""
end

function Browser:saved_label()
	local record = self:current()

	return record and record.saved_at
		and localize(self, "wl_library_saved", "Saved: %s", tostring(record.saved_at))
		or localize(self, "wl_library_saved_unavailable", "Saved time unavailable")
end

function Browser:library_note()
	local record = self:current()

	if not record then
		return ""
	end

	local parts = {}
	local source_names
	local current_name = player_of(record).name

	if type(self.file_store.source_names) == "function" then
		source_names = self.file_store.source_names(record)
	else
		source_names = {}
		local player = player_of(record)
		local name = type(player.name) == "string" and player.name or nil

		if name and name ~= "" then
			source_names[1] = name
		end
	end

	local additional_sources = {}

	for i = 1, #source_names do
		if source_names[i] ~= current_name then
			additional_sources[#additional_sources + 1] = self:shown_name(source_names[i])
		end
	end

	if #additional_sources > 0 then
		parts[#parts + 1] = localize(self, "wl_library_also_seen", "Also seen on: %s",
			compact_source_names(self, additional_sources))
	end

	local same_talents = type(self.file_store.same_talents) == "function"
		and self.file_store.same_talents or nil
	local talent_matches = {}

	if same_talents then
		for i = 1, #self.records do
			local other = self.records[i]

			if other ~= record and same_talents(record, other) then
				local other_player = player_of(other)
				local other_name = tostring(self:shown_name(other_player.name)
					or localize(self, "wl_library_unknown", "Unknown"))
				local other_gear = item_name(other_player, "melee") .. " / "
					.. item_name(other_player, "ranged")

				talent_matches[#talent_matches + 1] = string.format(
					"%s (%s)", other_name, other_gear)
			end
		end
	end

	if #talent_matches > 0 then
		parts[#parts + 1] = localize(self, "wl_library_same_talents", "Same talents as: %s",
			compact_source_names(self, talent_matches))
	end

	return table.concat(parts, "  |  ")
end

function Browser:set_comment(value, encode, deps)
	local record = self:current()

	if not record then
		return false, localize(self, "wl_library_no_selection", "no saved build selected")
	end

	local comment = clean_comment(value)

	if clean_comment(record.comment) == comment then
		return true
	end

	local previous_comment = record.comment
	record.comment = comment ~= "" and comment or nil
	local path, err = self.file_store.save(self.records, encode,
		save_options(deps, self.next_build_id))

	if not path then
		record.comment = previous_comment
		return false, err
	end

	self.path = path

	return true, path
end

function Browser:delete_current(encode, deps)
	local index = self.selected_index
	local record = self.records[index]

	if not record then
		return false, localize(self, "wl_library_no_selection", "no saved build selected")
	end

	table.remove(self.records, index)

	for i = 1, #self.records do
		self.records[i].index = i
	end

	local path, err = self.file_store.save(self.records, encode,
		save_options(deps, self.next_build_id))

	if not path then
		table.insert(self.records, index, record)

		for i = 1, #self.records do
			self.records[i].index = i
		end

		return false, err
	end

	self.path = path
	self.selected_index = math.max(1, math.min(index, math.max(1, #self.records)))
	self.list_page = Pagination.page_for_index(self.selected_index, self.page_size)

	return true, path
end

return Browser
