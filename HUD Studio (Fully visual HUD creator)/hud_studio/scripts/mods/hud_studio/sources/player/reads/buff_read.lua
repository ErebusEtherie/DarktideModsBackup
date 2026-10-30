---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_player_buff_read then
	return mod.hud_studio_player_buff_read
end

local Player = mod.dl.player

---@class DL_BuffInstance
---@field template fun(self: DL_BuffInstance): table
---@field template_name fun(self: DL_BuffInstance): string
---@field duration fun(self: DL_BuffInstance): number | nil
---@field duration_progress fun(self: DL_BuffInstance): number | nil

---@class BuffRead
local Buff = {}

---@param unit Unit | nil
---@return DL_BuffInstance[] | nil
function Buff.list(unit)
	local buff_extension = unit and Player.extensions(unit, "buff_system") or nil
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
	return keywords ~= nil and table.array_contains(keywords, keyword)
end

---@param buff_instance DL_BuffInstance
---@return number progress  1 -> 0 as the buff runs out
---@return number seconds
function Buff.remaining(buff_instance)
	local progress = buff_instance:duration_progress() or 0
	return progress, progress * (buff_instance:duration() or 0)
end

---@param buff_instance DL_BuffInstance
---@return table | nil
function Buff.template_data(buff_instance)
	return rawget(buff_instance, "_template_data")
end

mod.hud_studio_player_buff_read = Buff
return Buff
