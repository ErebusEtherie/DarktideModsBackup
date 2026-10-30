---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_import_export_form then
	return mod.hud_studio_import_export_form
end

local BlockLibrary = mod:core(mod.hud_studio_block_library, "document/block_library")
local Commands = mod:core(mod.hud_studio_commands, "document/commands")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local Rows = mod:core(mod.hud_studio_form_rows, "hud/editor/forms/rows")

local POLL_SECONDS = 1
local PICKED_MARK = mod.dl.icons.icons.check .. " "

local VALUE_PREFIX = "\1"

local side_labelled = Rows.side_labelled
local help_row = Rows.help

---@class ImportExportHost
---@field now fun(): number            the frame clock, seconds
---@field defer fun(fn: function)      run `fn` once the frame has drawn
---@field reveal fun(index: integer)   select and show the block at `index`

---@class ImportExportForm
local ImportExportForm = {}

---@param host ImportExportHost
---@return ModalSpec
function ImportExportForm.modal(host)
	---@type string[]  the files in the import folder, as of `polled_at`
	local pending = {}
	local polled_at = nil
	local function pending_count()
		local now = host.now()
		if not polled_at or now < polled_at or now - polled_at >= POLL_SECONDS then
			polled_at = now
			pending = BlockLibrary.pending_imports()
		end
		return #pending
	end

	---@type string?
	local import_status = nil
	---@type string?
	local export_status = nil

	---@type ExportChoice[]?
	local choices = nil
	---@type table<ExportChoice, boolean>
	local picked = {}
	---@type FormOption[]?
	local options = nil
	---@return ExportChoice[]
	local function export_choices()
		if not choices then
			choices, picked, options = Commands.export_choices(), {}, nil
		end
		return choices
	end

	local function import()
		local imported, failed, last_index, kept = Commands.import_files()
		polled_at, choices = nil, nil
		if failed > 0 then
			import_status = mod:localize("import_export_import_failed", imported, failed)
		else
			import_status = mod:localize("import_export_imported", imported)
		end
		if kept > 0 then
			import_status = import_status .. ". " .. mod:localize("import_export_assets_kept", kept)
		end
		if last_index then
			host.reveal(last_index)
		end
	end

	local exporting = false

	---@param list ExportChoice[]
	local function export(list)
		local job = coroutine.create(function()
			return Commands.export_files(list, coroutine.yield)
		end)
		exporting = true
		export_status = mod:localize("import_export_exporting")
		local function step()

			local ran, ok, result, missing = coroutine.resume(job)
			if ran and coroutine.status(job) ~= "dead" then
				if result > 0 then
					export_status = mod:localize("import_export_exporting_files", ok, result)
				end
				host.defer(step)
				return
			end
			exporting = false
			if not ran then
				mod.dl.log.error("export: nothing was written: %s", tostring(ok))
			end
			if ran and ok then
				export_status = mod:localize("import_export_exported", result)
				if missing > 0 then
					export_status = export_status .. ". " .. mod:localize("import_export_assets_missing", missing)
				end
				mod.dl.file.open_dir(BlockLibrary.export_dir())
			else
				export_status = mod:localize("import_export_export_failed")
			end
		end
		host.defer(step)
	end

	---@return ExportChoice[]
	local function picked_choices()
		local list = export_choices()
		local out = {}
		for i = 1, #list do
			if picked[list[i]] then
				out[#out + 1] = list[i]
			end
		end
		return out
	end

	---@return FormOption[]
	local function export_options()
		local list = export_choices()
		if not options then
			options = {}
			for i = 1, #list do
				local choice = list[i]
				local text = choice.folder and mod:localize("import_export_group_option", choice.label, choice.block_count)
					or choice.label
				options[i] = {
					text = text,

					search = text:lower(),
					value = VALUE_PREFIX .. i,
					display = (picked[choice] and PICKED_MARK or "") .. text,
				}
			end
		end
		return options
	end

	return {
		rows = {
			Rows.note(mod:localize("import_export_import_heading")),
			side_labelled(Control.button({
				label = mod:localize("field_label_step_1"),
				field = "import_export_form/open_import",
				text = mod:localize("import_export_open_import"),
				on_click = function()
					mod.dl.file.open_dir(BlockLibrary.import_dir())
				end,
			})),
			help_row(function()
				return mod:localize("import_export_open_import_help")
			end),
			side_labelled(Control.button({
				label = mod:localize("field_label_step_2"),
				field = "import_export_form/import",
				text = function()
					return mod:localize("import_export_import", pending_count())
				end,
				disabled = function()
					return pending_count() == 0
				end,

				on_click = function()
					host.defer(import)
				end,
			})),
			help_row(function()
				return import_status or mod:localize("import_export_import_help")
			end),
			Control.rule(),
			Rows.note(mod:localize("import_export_export_heading")),
			side_labelled(Control.dropdown({
				label = mod:localize("field_label_step_1"),
				hint = mod:localize("import_export_pick_hint"),
				plain = true,
				searchable = true,
				search_placeholder = mod:localize("import_export_pick_empty"),
				keep_open = true,
				options = export_options,

				get = function()
					local count = #picked_choices()
					return count == 0 and mod:localize("import_export_pick_empty")
						or mod:localize("import_export_pick_count", count)
				end,

				set = function(value)
					local index = type(value) == "string" and value:sub(1, 1) == VALUE_PREFIX and tonumber(value:sub(2))
					local choice = index and export_choices()[index]
					if choice then
						picked[choice] = not picked[choice] or nil
						options = nil
					end
				end,
			})),
			side_labelled(Control.button({
				label = mod:localize("field_label_step_2"),
				field = "import_export_form/export",
				text = function()
					return mod:localize("import_export_export", #picked_choices())
				end,
				disabled = function()
					return exporting or #picked_choices() == 0
				end,
				on_click = function()
					export(picked_choices())
				end,
			})),
			help_row(function()
				return export_status or mod:localize("import_export_export_help")
			end),
		},
		commit_text = mod:localize("workspace_form_close"),
		on_commit = function() end,
	}
end

mod.hud_studio_import_export_form = ImportExportForm

return ImportExportForm
