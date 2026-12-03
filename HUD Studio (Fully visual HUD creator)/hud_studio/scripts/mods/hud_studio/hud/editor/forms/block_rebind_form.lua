---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_block_rebind_form then
	return mod.hud_studio_block_rebind_form
end

local Rebind = mod:core(mod.hud_studio_rebind, "document/rebind")
local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local Rows = mod:core(mod.hud_studio_form_rows, "hud/editor/forms/rows")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")

---@class BlockRebindForm
local BlockRebindForm = {}

local REBIND_WARNING = mod:localize("b_form_rebind_warning")

local rebind = { block = nil, from = nil, to = nil, code = true, script = true }

---@return boolean|"bindings"|"script"
local function code_flag()
	if rebind.code and rebind.script then
		return true
	end
	return rebind.code and "bindings" or rebind.script and "script" or false
end

---@param ids string[]
---@param out table[]
---@return table[]
local function add_source_options(ids, out)
	for i = 1, #ids do
		local source = Registry.get(ids[i])
		out[#out + 1] = {
			value = ids[i],
			text = source and source.label or ids[i],
		}
	end
	return out
end

local function used_source_options()
	local ids = rebind.block and Rebind.rebind_candidates(rebind.block) or {}
	return add_source_options(ids, {
		{
			value = Rebind.ANY_PLAYER,
			text = mod:localize("b_form_rebind_any_player"),
		},
	})
end

local function rebind_button_text()
	if not (rebind.from and rebind.to) or rebind.from == rebind.to then
		return mod:localize("b_form_rebind_button_text")
	end

	local changed, skipped, code = Rebind.run(rebind.block, rebind.from, rebind.to, code_flag(), true)
	changed = changed + code
	if changed == 0 then
		return mod:localize("b_form_rebind_button_text_nothing_to_rebind")
	elseif skipped > 0 then
		return mod:localize("b_form_rebind_button_text_changed_and_skipped", changed, skipped)
	end
	return mod:localize("b_form_rebind_button_text_changed", changed)
end

local function rebind_group()
	return {
		group = true,
		field = "rebind",
		label = mod:localize("b_form_rebind_label"),
		mode = Control.dropdown({
			no_undo = true,
			tooltip = { id = "b_form_rebind_from_tooltip" },
			options = used_source_options,
			get = function()
				return rebind.from
			end,
			set = function(v)
				rebind.from = v
			end,
		}),
		controls = {
			Control.dropdown({
				no_undo = true,
				label = mod:localize("field_label_to"),
				tooltip = { id = "b_form_rebind_to_tooltip" },
				options = function()
					return add_source_options(BlockLibrary.PLAYER_SLOTS, {})
				end,
				get = function()
					return rebind.to
				end,
				set = function(v)
					rebind.to = v
				end,
			}),
			Control.checkbox({
				no_undo = true,
				label = mod:localize("b_form_rebind_rewrite_code"),
				tooltip = { id = "b_form_rebind_rewrite_code_tooltip" },
				get = function()
					return rebind.code
				end,
				set = function(on)
					rebind.code = on and true or false
				end,
			}),
			Control.checkbox({
				no_undo = true,
				label = mod:localize("b_form_rebind_rewrite_script"),
				tooltip = { id = "b_form_rebind_rewrite_script_tooltip" },
				get = function()
					return rebind.script
				end,
				set = function(on)
					rebind.script = on and true or false
				end,
			}),
			Control.button({
				text = rebind_button_text,
				action = "rebind_sources",
			}),
		},
	}
end

local function rebind_warning_row()
	return Rows.note(REBIND_WARNING)
end

local function cleanup_rows()
	local function cleaned()
		return rebind.block and Rebind.cleanup(rebind.block, true) or 0
	end
	return {
		{
			Control.button({
				label = mod:localize("b_form_cleanup_label"),
				action = "cleanup_bindings",
				text = function()
					local count = cleaned()
					if count == 0 then
						return mod:localize("b_form_cleanup_button_text_nothing")
					end
					return mod:localize("b_form_cleanup_button_text", count)
				end,
				disabled = function()
					return cleaned() == 0
				end,
			}),
			side_label = true,
		},
		Rows.note(mod:localize("b_form_cleanup_note")),
	}
end

---@param block Block
function BlockRebindForm.seed(block)
	if rebind.block ~= block then
		rebind.block, rebind.from, rebind.to = block, Rebind.ANY_PLAYER, nil
	end
end

---@return table[]
function BlockRebindForm.rows()
	local cleanup = cleanup_rows()
	return { rebind_group(), rebind_warning_row(), cleanup[1], cleanup[2] }
end

---@return Block? block, string? from, string? to, boolean|"bindings"|"script" code
function BlockRebindForm.pending()
	return rebind.block, rebind.from, rebind.to, code_flag()
end

function BlockRebindForm.clear()
	rebind.from, rebind.to = Rebind.ANY_PLAYER, nil
end

mod.hud_studio_block_rebind_form = BlockRebindForm

return BlockRebindForm
