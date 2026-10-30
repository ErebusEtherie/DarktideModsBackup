---@class mod: DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_library_edit_rows then
	return mod.hud_studio_block_library_edit_rows
end

local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local Captions =
	mod:core(mod.hud_studio_block_library_captions, "hud/editor/elements/block_library/block_library_captions")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local BlockSaveForm = mod:core(mod.hud_studio_block_save_form, "hud/editor/forms/block_save_form")
local AnchorGrids = mod:core(mod.hud_studio_anchor_grids, "hud/editor/forms/anchor_grids")
local VariablesForm = mod:core(mod.hud_studio_variables_form, "hud/editor/forms/variables_form")

---@class LibraryEditRow
---@field label string
---@field tooltip TooltipSpec  shown over the label or the control
---@field ctrl FormControl  a text box (it has a token) or a dropdown

---@class BlockLibraryEditRows
local EditRows = {}

local AUTO = "auto"

local OFFER_PREFIX = "\1"

---@param record table
---@param key string
---@param value any
local function set_read_from(record, key, value)
	local spec = record.read_from or {}
	spec[key] = value
	record.read_from = next(spec) ~= nil and spec or nil
end

---@param record table
---@return FormControl
local function offer_ctrl(record)
	local slots = BlockLibrary.PLAYER_SLOTS

	local function offered()
		local offer = record.read_from and record.read_from.offer
		local set = {}
		if offer == nil then
			offer = slots
		end
		for i = 1, offer and #offer or 0 do
			set[offer[i]] = true
		end
		return set
	end
	return Control.dropdown({
		plain = true,
		keep_open = true,
		options = function()
			local set = offered()
			local mark = mod.dl.icons.icons.check .. " "
			local options = {}
			for i = 1, #slots do
				options[i] = {
					text = (set[slots[i]] and mark or "") .. Captions.slot_face(slots[i]),
					value = OFFER_PREFIX .. slots[i],
				}
			end
			return options
		end,

		get = function()
			local set = offered()
			local faces = {}
			for i = 1, #slots do
				if set[slots[i]] then
					faces[#faces + 1] = Captions.slot_face(slots[i])
				end
			end
			if #faces == #slots then
				return mod:localize("lib_edit_offer_all")
			end
			return #faces > 0 and table.concat(faces, ", ") or mod:localize("lib_edit_offer_none")
		end,
		set = function(value)
			local set = offered()
			local slot = value:sub(#OFFER_PREFIX + 1)
			set[slot] = not set[slot] or nil
			local list, all = {}, true
			for i = 1, #slots do
				if set[slots[i]] then
					list[#list + 1] = slots[i]
					set[slots[i]] = nil
				else
					all = false
				end
			end
			for id in pairs(set) do
				list[#list + 1] = id
				all = false
			end
			local offer = list
			if all then
				offer = nil
			elseif #list == 0 then
				offer = false
			end
			set_read_from(record, "offer", offer)
		end,
	})
end

---@param record table  a BlockData or a folder bundle
---@return LibraryEditRow[]
function EditRows.rows(record)
	local rows = {}
	---@param label_key string
	---@param tooltip_id string  a tooltip loc family
	---@param ctrl FormControl
	local function row(label_key, tooltip_id, ctrl)

		ctrl.plain = true
		rows[#rows + 1] = { label = mod:localize(label_key), tooltip = { id = tooltip_id }, ctrl = ctrl }
	end

	---@param block BlockData
	---@param token string
	---@return FormControl
	local function requires_ctrl(block, token)
		return {
			token = token,
			get = function()
				return BlockSaveForm.join_csv(block.requires)
			end,
			set = function(text)
				block.requires = BlockSaveForm.split_csv(text)
			end,
		}
	end

	if not BlockLibrary.is_folder(record) then
		row("field_label_requires", "lib_edit_requires_tooltip", requires_ctrl(record, "block_library/edit_requires"))
		row("field_label_screen_anchor", "field_screen_anchor_tooltip", AnchorGrids.screen_anchor_row(record))
	else
		local requires_label = mod:localize("field_label_requires")
		for i = 1, #record.blocks do
			local member = record.blocks[i]
			local ctrl = requires_ctrl(member, "block_library/edit_requires/" .. i)
			ctrl.plain = true
			rows[#rows + 1] = {
				label = requires_label .. ": " .. tostring(member.label or member.name),
				tooltip = { id = "lib_edit_requires_tooltip" },
				ctrl = ctrl,
			}
		end
	end

	local subjects = { { text = mod:localize("lib_edit_auto"), value = AUTO } }
	for i = 1, #BlockLibrary.PLAYER_SLOTS do
		local slot = BlockLibrary.PLAYER_SLOTS[i]
		subjects[#subjects + 1] = { text = Captions.slot_face(slot), value = slot }
	end
	row(
		"lib_read_from",
		"lib_edit_subject_tooltip",
		Control.dropdown({
			options = subjects,
			get = function()
				return record.read_from and record.read_from.subject or AUTO
			end,
			set = function(value)
				set_read_from(record, "subject", value ~= AUTO and value or nil)
			end,
		})
	)
	row("lib_edit_offer", "lib_edit_offer_tooltip", offer_ctrl(record))

	row(
		"variable_exposed",
		"variable_exposed_tooltip",
		VariablesForm.expose_picker(function()
			return BlockLibrary.blocks_of(record)
		end, { plain = true })
	)

	row(
		"lib_edit_code",
		"lib_edit_code_tooltip",
		Control.dropdown({
			options = {
				{ text = mod:localize("lib_edit_code_all"), value = AUTO },
				{ text = mod:localize("lib_edit_code_bindings"), value = "bindings" },
				{ text = mod:localize("lib_edit_code_script"), value = "script" },
				{ text = mod:localize("lib_edit_code_none"), value = "none" },
			},
			get = function()
				local code = record.read_from and record.read_from.code
				if code == false then
					return "none"
				end
				return (code == "bindings" or code == "script") and code or AUTO
			end,
			set = function(value)
				local code = value
				if value == AUTO then
					code = nil
				elseif value == "none" then
					code = false
				end
				set_read_from(record, "code", code)
			end,
		})
	)
	return rows
end

---@param blocks BlockData[]
---@param spec ReadFromSpec?
---@return BlockData[]
function EditRows.with_read_from(blocks, spec)
	local out = {}
	for i = 1, #blocks do
		out[i] = BlockLibrary.record_copy(blocks[i])
		out[i].read_from = i == 1 and spec or nil
	end
	return out
end

mod.hud_studio_block_library_edit_rows = EditRows

return EditRows
