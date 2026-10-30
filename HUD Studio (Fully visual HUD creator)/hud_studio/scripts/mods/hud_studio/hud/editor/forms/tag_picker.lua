---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_tag_picker then
	return mod.hud_studio_tag_picker
end

local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local Schema = mod:core(mod.hud_studio_schema, "document/schema")
local TextEdit = mod:core(mod.hud_studio_text_edit, "hud/editor/input/text/text_edit")
local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")

---@class TagPicker
local TagPicker = {}

local LIMITS = Schema.LIMITS
local PICKED_MARK = mod.dl.icons.icons.check .. " "
local CREATE_MARK = mod.dl.icons.icons.rank .. " "

local VALUE_PREFIX = "\1"

---@param text string?
---@return string
local function tag_name(text)
	return TextEdit.clip(TextEdit.trim(BlockLibrary.clean_tag(text)), LIMITS.tag)
end

---@param tag string
---@return string
local function shown(tag)
	local label = BlockLibrary.tag_label(tag)
	return label ~= "" and label or tag
end

---@class TagPickerSpec

---@field tags fun(): string[]?

---@field write fun(tags: string[]?)

---@field workspace fun(): string?
---@field label string?

---@field plain boolean?

---@param spec TagPickerSpec
---@return FormControl
function TagPicker.control(spec)

	local options_vocab, options_own, options, listed = nil, nil, nil, nil
	local function tag_options()
		local vocab = BlockLibrary.workspace_tags(spec.workspace())
		local own = spec.tags()
		if options and vocab == options_vocab and own == options_own then
			return options
		end
		local picked, names = {}, {}
		listed = {}
		for i = 1, #vocab do
			listed[vocab[i]] = true
			names[#names + 1] = vocab[i]
		end
		for i = 1, own and #own or 0 do
			local tag = own[i]
			if type(tag) == "string" then
				picked[tag] = true
				if not listed[tag] then
					listed[tag] = true
					names[#names + 1] = tag
				end
			end
		end
		table.sort(names)
		options = {}
		for i = 1, #names do
			local tag = names[i]
			options[i] = {
				text = tag,

				search = (tag .. " " .. shown(tag)):lower(),
				value = VALUE_PREFIX .. tag,
				display = (picked[tag] and PICKED_MARK or "") .. shown(tag),
			}
		end
		options_vocab, options_own = vocab, own
		return options
	end

	---@param tag string
	---@return string?
	local function refusal(tag)
		local own = spec.tags()
		local rows = tag_options()
		if own and #own >= LIMITS.tags then
			return "tags_full_record"
		end

		if spec.workspace() ~= nil and not listed[tag] and #rows >= LIMITS.tags then
			return "tags_full_workspace"
		end
		return nil
	end

	local snapshot = {
		get = function()
			return spec.tags() or {}
		end,
		set = function(tags)
			spec.write(tags and #tags > 0 and tags or nil)
		end,
	}

	local ctrl
	ctrl = Control.dropdown({
		label = spec.label,
		plain = spec.plain,
		searchable = true,
		search_placeholder = mod:localize("tags_pick_empty"),
		keep_open = true,
		undo_snapshot = snapshot,
		options = tag_options,

		get = function()
			local own = spec.tags()
			if not own or #own == 0 then
				return mod:localize("tags_pick_empty")
			end
			local labels = {}
			for i = 1, #own do
				labels[i] = shown(own[i])
			end
			return table.concat(labels, ", ")
		end,

		set = function(value)
			if type(value) ~= "string" or value:sub(1, 1) ~= VALUE_PREFIX then
				return
			end
			local tag = value:sub(2)
			local own = spec.tags() or {}
			local kept, had = {}, false
			for i = 1, #own do
				if own[i] == tag then
					had = true
				else
					kept[#kept + 1] = own[i]
				end
			end
			if not had then
				if tag == "" or refusal(tag) then
					return
				end
				kept[#kept + 1] = tag
			end

			snapshot.owner = ctrl.owner
			spec.write(#kept > 0 and kept or nil)
		end,

		query_option = function(typed)
			local name = tag_name(typed)
			local label = BlockLibrary.tag_label(name)
			if label == "" then
				return nil
			end
			local rows = tag_options()
			local lowered = label:lower()
			for i = 1, #rows do
				if BlockLibrary.tag_label(rows[i].text):lower() == lowered then
					return nil
				end
			end
			local refused = refusal(name)
			if refused then
				return { section = true, no_tree = true, text = mod:localize(refused, LIMITS.tags) }
			end
			return { text = CREATE_MARK .. mod:localize("tags_create", label), value = VALUE_PREFIX .. name }
		end,
	})
	return ctrl
end

mod.hud_studio_tag_picker = TagPicker

return TagPicker
