---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_recent_buffs then
	return mod.hud_studio_recent_buffs
end

local SETTING = "buff_picker_recent"
local MAX = 30

---@type string[]|nil
local recent = nil

local function load()
	if recent then
		return recent
	end
	recent = {}
	local saved = mod:get(SETTING)
	if type(saved) == "table" then
		for i = 1, math.min(#saved, MAX) do
			if type(saved[i]) == "string" then
				recent[#recent + 1] = saved[i]
			end
		end
	end
	return recent
end

---@class RecentBuffs
local RecentBuffs = {}

RecentBuffs.MAX = MAX

---@param buff_id string
function RecentBuffs.add(buff_id)
	local list = load()
	if list[1] == buff_id then
		return
	end
	for i = 2, #list do
		if list[i] == buff_id then
			table.remove(list, i)
			break
		end
	end
	table.insert(list, 1, buff_id)
	list[MAX + 1] = nil

	mod:set(SETTING, list)
end

---@return string[]
function RecentBuffs.list()
	return load()
end

function RecentBuffs.clear()
	recent = {}
	mod:set(SETTING, recent)
end

local function on_buff_shown(self)
	local active = self._active_buffs_data
	for i = 1, active and #active or 0 do
		local buff_data = active[i]
		if buff_data.show and not buff_data.widget and not buff_data.remove then
			local buff_id = buff_data.buff_name
			if type(buff_id) == "string" then
				RecentBuffs.add(buff_id)
			end
			return
		end
	end
end

mod:hook_safe("HudElementPlayerBuffs", "_get_available_widget", on_buff_shown)

mod.hud_studio_recent_buffs = RecentBuffs

return RecentBuffs
