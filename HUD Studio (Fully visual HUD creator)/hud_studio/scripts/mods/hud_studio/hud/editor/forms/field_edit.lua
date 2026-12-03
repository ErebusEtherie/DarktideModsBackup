
local mod = get_mod("hud_studio")

if mod.hud_studio_field_edit then
	return mod.hud_studio_field_edit
end

local History = mod:core(mod.hud_studio_history, "document/history")

---@class FieldEditHost

---@field save fun(block: Block|nil, recompile: boolean)

---@field owner fun(): Block|nil
---@field commit fun(recompile: boolean)

local FieldEdit = {}

---@param host FieldEditHost
---@param ctrl FormControl
---@return Block|nil
local function owner_of(host, ctrl)
	local owner = ctrl.owner
	if owner == nil then
		return host.owner()
	end
	return owner or nil
end

---@param form table  a Form.layout result
---@param owner Block|false
function FieldEdit.stamp(form, owner)
	local items = form.items
	for i = 1, #items do
		local ctrl = items[i].ctrl
		if ctrl then
			ctrl.owner = owner
		end
	end
end

---@param host FieldEditHost
---@param ctrl FormControl
---@param recompile boolean
function FieldEdit.commit(host, ctrl, recompile)
	if ctrl.no_save then
		return
	end
	if ctrl.owner == nil then
		host.commit(recompile)
	else
		host.save(ctrl.owner or nil, recompile)
	end
end

---@param host FieldEditHost
---@param ctrl FormControl
---@param before any
---@param after any
function FieldEdit.record(host, ctrl, before, after)

	if ctrl.no_undo then
		return
	end
	local rebinds = ctrl.rebinds and true or false
	local owner = owner_of(host, ctrl)

	History.record(
		History.call("field", ctrl, History.copy(before), rebinds, owner),
		History.call("field", ctrl, History.copy(after), rebinds, owner)
	)
end

---@param host FieldEditHost
---@param ctrl FormControl
---@param value any
function FieldEdit.set(host, ctrl, value)
	local before = ctrl.get and ctrl.get()
	if before == value then
		return
	end

	if ctrl.plain then
		ctrl.set(value)
		return
	end
	local snapshot_ctrl = ctrl.undo_snapshot
	if snapshot_ctrl then

		local snapshot_before = History.copy(snapshot_ctrl.get())
		ctrl.set(value)
		FieldEdit.record(host, snapshot_ctrl, snapshot_before, snapshot_ctrl.get())
	else
		FieldEdit.record(host, ctrl, before, value)
		ctrl.set(value)
	end
	FieldEdit.commit(host, ctrl, ctrl.rebinds and true or false)
end

---@param host FieldEditHost
---@param ctrl FormControl
---@param value any  the option being flipped
function FieldEdit.toggle(host, ctrl, value)
	if not ctrl.no_undo then
		local call = History.call("checklist", ctrl, value, owner_of(host, ctrl))
		History.record(call, call)
	end
	ctrl.toggle(value)
	FieldEdit.commit(host, ctrl, false)
end

mod.hud_studio_field_edit = FieldEdit

return FieldEdit
