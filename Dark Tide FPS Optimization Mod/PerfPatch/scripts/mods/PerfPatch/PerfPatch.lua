local mod = get_mod("PerfPatch")

-- 便宜粒子：被限流时用它顶替，保证 World.create_particles 的返回值依然有效（避免调用方拿到 nil 出错）。
local FALLBACK_PARTICLE = "content/fx/particles/impacts/flesh/blood_splatter_reduced_damage_01"

local enabled = true
local budget = 150
local cull_distance = 0

local spawned_this_frame = 0

local function refresh_setting(id)
	if id == "enabled" then
		enabled = mod:get(id) ~= false
	elseif id == "max_particles_per_frame" then
		budget = tonumber(mod:get(id)) or 150
	elseif id == "cull_distance" then
		cull_distance = tonumber(mod:get(id)) or 0
	end
end

refresh_setting("enabled")
refresh_setting("max_particles_per_frame")
refresh_setting("cull_distance")

mod.on_setting_changed = function(id)
	refresh_setting(id)
end

-- 取本地玩家位置；拿不到就返回 nil，后面会自动跳过距离剔除，不影响限流。
local function local_player_position()
	local ok, position = pcall(function()
		local player = Managers.player:local_player()
		if player and player.world_position then
			return player:world_position()
		end
	end)
	if ok then
		return position
	end
	return nil
end

local function should_skip(position)
	if not enabled then
		return false
	end

	-- 每帧预算用完之后，剩下的粒子一律降级
	if budget and budget > 0 and spawned_this_frame >= budget then
		return true
	end

	-- 可选的距离剔除：太远的粒子直接降级
	if cull_distance and cull_distance > 0 and position then
		local player_position = local_player_position()
		if player_position then
			local ok, distance = pcall(Vector3.distance, player_position, position)
			if ok and distance and distance > cull_distance then
				return true
			end
		end
	end

	return false
end

mod:hook("World", "create_particles", function(func, world, particle_name, position, rotation, ...)
	if should_skip(position) then
		return func(world, FALLBACK_PARTICLE, position or Vector3.zero(), rotation or Quaternion.identity())
	end

	spawned_this_frame = spawned_this_frame + 1
	return func(world, particle_name, position, rotation, ...)
end)

-- 每帧清零预算（沿用 FXlimiter 的做法，挂在 FxSystem.update 上）
mod:hook_safe(CLASS.FxSystem, "update", function(self, ...)
	spawned_this_frame = 0
end)
