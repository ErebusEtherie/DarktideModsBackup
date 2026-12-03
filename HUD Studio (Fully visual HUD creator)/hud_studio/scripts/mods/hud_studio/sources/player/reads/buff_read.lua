---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_buff_read then
	return mod.hud_studio_player_buff_read
end

local Player = mod.dl.player
local pairs, rawget = pairs, rawget
local player_extensions = Player.extensions
local table_array_contains = table.array_contains
local string_find = string.find
local string_match = string.match

---@class DL_BuffInstance
---@field template fun(self: DL_BuffInstance): table
---@field template_name fun(self: DL_BuffInstance): string
---@field duration fun(self: DL_BuffInstance): number | nil
---@field duration_progress fun(self: DL_BuffInstance): number | nil
---@field active_start_time (fun(self: DL_BuffInstance): number | nil) | nil   ProcBuff only
---@field _active_duration (fun(self: DL_BuffInstance): number | nil) | nil   ProcBuff only
---@field _cooldown_duration (fun(self: DL_BuffInstance): number | nil) | nil   ProcBuff only

---@class BuffRead
local Buff = {}

---@type table<string, DL_BuffInstance>
local index = {}
local index_unit, index_frame = nil, nil

---@param unit Unit | nil
---@return DL_BuffInstance[] | nil
function Buff.list(unit)
	local buff_extension = unit and player_extensions(unit, "buff_system") or nil
	return buff_extension and buff_extension.buffs and buff_extension:buffs() or nil
end

---@param buffs DL_BuffInstance[]
---@param template_name string
---@return DL_BuffInstance | nil
function Buff.find_by_name(buffs, template_name)
	for i = 1, #buffs do
		if buffs[i]:template_name() == template_name then
			return buffs[i]
		end
	end
	return nil
end

---@param unit Unit
---@param frame_id number | nil
---@return table<string, DL_BuffInstance>
function Buff.index(unit, frame_id)
	if frame_id ~= nil and frame_id == index_frame and unit == index_unit then
		return index
	end
	index_unit, index_frame = unit, frame_id
	for name in pairs(index) do
		index[name] = nil
	end
	local buffs = Buff.list(unit)
	for i = 1, (buffs and #buffs or 0) do
		local name = buffs[i]:template_name()
		if index[name] == nil then
			index[name] = buffs[i]
		end
	end
	return index
end

local glob_patterns = {}
local function glob_pattern(buff_id)
	local pattern = glob_patterns[buff_id]
	if not pattern then
		pattern = "^" .. buff_id:gsub("[%^%$%(%)%%%.%[%]%+%-%?]", "%%%0"):gsub("%*", "(.-)") .. "$"
		glob_patterns[buff_id] = pattern
	end
	return pattern
end

local function glob_match(name, pattern)
	local first, second = string_match(name, pattern)
	if not first then
		return false
	end
	return not string_find(first, "_p%d+_") and not (second and string_find(second, "_p%d+_"))
end

---@param index table<string, DL_BuffInstance>
---@param buff_id string
---@param wielded_slot string|nil
---@return string|nil
function Buff.resolve_id(index, buff_id, wielded_slot)
	if not string_find(buff_id, "*", 1, true) then
		return buff_id
	end
	local pattern = glob_pattern(buff_id)
	local fallback = nil
	for name, instance in pairs(index) do
		if glob_match(name, pattern) then
			if wielded_slot and instance:item_slot_name() == wielded_slot then
				return name
			end
			fallback = fallback or name
		end
	end
	return fallback
end

---@param buffs DL_BuffInstance[]
---@param predicate fun(buff_instance: DL_BuffInstance): boolean
---@return DL_BuffInstance | nil
function Buff.find_where(buffs, predicate)
	for i = 1, #buffs do
		if predicate(buffs[i]) then
			return buffs[i]
		end
	end
	return nil
end

---@param buff_instance DL_BuffInstance
---@param keyword string
---@return boolean
function Buff.has_keyword(buff_instance, keyword)
	local template = buff_instance:template()
	local keywords = template and template.keywords
	return keywords ~= nil and table_array_contains(keywords, keyword)
end

---@param buff_instance DL_BuffInstance
---@return number progress  1 -> 0 as the buff runs out
---@return number seconds
function Buff.remaining(buff_instance)
	local progress = buff_instance:duration_progress() or 0
	return progress, progress * (buff_instance:duration() or 0)
end

---@param buff_instance DL_BuffInstance
---@return number | nil active_start_time  nil when the instance is not a proc
---@return number | nil active_duration
---@return number | nil cooldown_duration  nil when the proc has no cooldown
function Buff.proc_timing(buff_instance)
	if not (buff_instance.active_start_time and buff_instance._active_duration) then
		return nil, nil, nil
	end
	return buff_instance:active_start_time(), buff_instance:_active_duration(), buff_instance:_cooldown_duration()
end

---@param buff_instance DL_BuffInstance
---@return table | nil
function Buff.template_data(buff_instance)
	return rawget(buff_instance, "_template_data")
end

mod.hud_studio_player_buff_read = Buff
return Buff
