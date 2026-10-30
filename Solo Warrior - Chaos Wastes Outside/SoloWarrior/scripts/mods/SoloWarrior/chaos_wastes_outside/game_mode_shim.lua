local shim = {}

local stubs = {
	get_current_wave = function() return 0 end,
	get_last_wave_completed = function() return 0 end,
	get_islands_completed = function() return 0 end,
	is_wave_in_progress = function() return false end,
	can_start_wave_one = function() end,
	wait_for_players_to_choose_family = function() end,
}

function shim.install(game_mode)
	if not game_mode then return end
	for name, callback in pairs(stubs) do
		if game_mode[name] == nil then game_mode[name] = callback end
	end
	if game_mode._waves_completed == nil then game_mode._waves_completed = 0 end
end

function shim.missing_members(game_mode)
	local missing = {}
	if not game_mode then return { "game_mode" } end
	for name in pairs(stubs) do
		if type(game_mode[name]) ~= "function" then missing[#missing + 1] = name end
	end
	if game_mode._waves_completed == nil then missing[#missing + 1] = "_waves_completed" end
	return missing
end

return shim
