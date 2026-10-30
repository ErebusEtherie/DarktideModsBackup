local mod = get_mod("scores")
local Breed = mod:original_require("scripts/utilities/breed")
local string_find = string.find
local string_format = string.format
local string_lower = string.lower
local tostring = tostring
local type = type

mod.bosses = {
	chaos_beast_of_nurgle = true,
	chaos_daemonhost = true,
	chaos_spawn = true,
	chaos_plague_ogryn = true,
	chaos_plague_ogryn_sprayer = true,
	renegade_captain = true,
	renegade_twin_captain = true,
	renegade_twin_captain_two = true,
	cultist_captain = true,
	chaos_mutator_daemonhost = true,
	chaos_ogryn_houndmaster = true,
}

local function is_boss_breed(breed)
	if not breed then
		return false
	end

	if breed.is_boss then
		return true
	end

	local breed_name = breed.name
	if breed_name and mod.bosses[breed_name] then
		return true
	end

	local tags = breed.tags
	return tags and (tags.monster or tags.captain or tags.cultist_captain or tags.witch) or false
end

mod.current_health = setmetatable({}, {__mode = "k"})
mod.player_account_ids_by_unit = setmetatable({}, {__mode = "k"})
mod.accuracy_shot_snapshots = mod.accuracy_shot_snapshots or {}
mod.accuracy_ammo_snapshots = mod.accuracy_ammo_snapshots or {}
mod.accuracy_shot_snapshot_modes = mod.accuracy_shot_snapshot_modes or {}
mod.accuracy_last_hit_shot_count = mod.accuracy_last_hit_shot_count or {}
mod.accuracy_pending_end_time_skips = mod.accuracy_pending_end_time_skips or {}
mod.accuracy_pending_ammo_skips = mod.accuracy_pending_ammo_skips or {}
mod.overkill_damage_mode = tonumber(mod:get("overkill_damage_mode")) or 2

local diagnostic_key_patterns = {
	"stagger",
	"impact",
	"hit",
	"attack",
	"damage",
	"result",
	"source",
	"target",
	"unit",
	"breed",
	"profile",
	"type",
}

local function safe_tostring(value)
	local ok, text = pcall(tostring, value)
	return ok and text or "<tostring failed>"
end

local function diagnostic_enabled()
	return mod.get
		and mod:get("dev_mode") == true
		and mod:get("native_scoreboard_diagnostics") == true
end

local function value_summary(value)
	local value_type = type(value)
	if value_type == "string" or value_type == "number" or value_type == "boolean" or value == nil then
		return safe_tostring(value)
	end

	return value_type.." "..safe_tostring(value)
end

local function key_matches(key)
	local text = string_lower(safe_tostring(key))
	for i = 1, #diagnostic_key_patterns do
		if string_find(text, diagnostic_key_patterns[i], 1, true) then
			return true
		end
	end

	return false
end

local function append_matching_table_fields(lines, label, value, limit)
	if type(value) ~= "table" then
		lines[#lines+1] = label..": "..value_summary(value)
		return
	end

	local count = 0
	for key, child in pairs(value) do
		if key_matches(key) then
			count = count + 1
			lines[#lines+1] = string_format("%s.%s = %s", label, safe_tostring(key), value_summary(child))
			if count >= limit then
				break
			end
		end
	end

	if count == 0 then
		lines[#lines+1] = label..": table "..safe_tostring(value).." (no matching keys)"
	end
end

local function log_mission_scoreboard_diagnostic(kind, lines)
	if mod.info then
		mod:info("[Scores mission scoreboard diagnostics] "..kind.."\n"..table.concat(lines, "\n"))
	end
end

local function maybe_log_attack_result_diagnostic(damage_profile, attacked_unit, attacking_unit, attack_result, attack_type, damage_efficiency)
	if not diagnostic_enabled() then
		return
	end

	mod.attack_result_diagnostic_count = (mod.attack_result_diagnostic_count or 0) + 1
	if mod.attack_result_diagnostic_count > 25 then
		return
	end

	local lines = {
		"attack_result = "..value_summary(attack_result),
		"attack_type = "..value_summary(attack_type),
		"attacking_unit = "..value_summary(attacking_unit),
		"attacked_unit = "..value_summary(attacked_unit),
	}
	append_matching_table_fields(lines, "damage_profile", damage_profile, 16)
	append_matching_table_fields(lines, "damage_efficiency", damage_efficiency, 16)
	log_mission_scoreboard_diagnostic("AttackReportManager.add_attack_result", lines)
end

local function extension_number(extension, method_name)
	local method = extension and extension[method_name]
	if type(method) ~= "function" then
		return nil
	end

	local ok, value = pcall(method, extension)
	return ok and tonumber(value) or nil
end

local function seed_current_health(unit, health)
	health = tonumber(health)
	if unit and health and health > 0 and not mod.current_health[unit] then
		mod.current_health[unit] = health
	end
end

mod.damage_score_value = function(self, raw_damage, actual_damage)
	if self.overkill_damage_mode == 1 then
		return raw_damage or 0
	end
	return actual_damage or 0
end

local function row_score(row_name, account_id)
	local row = mod:get_scoreboard_row(row_name)
	local data = row and row.data and row.data[account_id]
	return data and data.score or 0
end

local function first_number(value)
	if type(value) == "table" then
		return tonumber(value[1])
	end
	return tonumber(value)
end

mod.accuracy_ammo_total_for_unit = function(self, unit)
	local wieldable_component = self:safe_component(unit, "slot_secondary")
	if not wieldable_component then
		return nil
	end

	local clip = first_number(self:safe_component_field(wieldable_component, "current_ammunition_clip"))
	local reserve = first_number(self:safe_component_field(wieldable_component, "current_ammunition_reserve"))
	if clip == nil or reserve == nil then
		return nil
	end

	return clip + reserve
end

mod.refresh_percent_row = function(self, row_name, numerator_row_name, denominator_row_name, account_id)
	if not account_id then
		return
	end

	local numerator = row_score(numerator_row_name, account_id)
	local denominator = row_score(denominator_row_name, account_id)
	local percentage = denominator > 0 and numerator / denominator * 100 or 0
	self:set_row_value(row_name, account_id, percentage)
end

mod.refresh_weakspot_hit_percent = function(self, account_id)
	self:refresh_percent_row("weakspot_hit_percent", "weakspot_damaging_hits", "damaging_hits", account_id)
end

mod.refresh_critical_hit_percent = function(self, account_id)
	self:refresh_percent_row("critical_hits", "critical_damaging_hits", "damaging_hits", account_id)
end

mod.refresh_accuracy = function(self, account_id)
	if not self:row_tracking_enabled("accuracy") then
		return
	end

	if not account_id then
		return
	end

	self:refresh_percent_row("accuracy", "ranged_shots_hit", "ranged_shots_fired", account_id)
end

mod.update_accuracy_shots_for_unit = function(self, unit, account_id)
	if not self:row_tracking_enabled("accuracy") then
		return
	end

	if not account_id then
		return
	end

	local shooting_status = self:safe_component(unit, "shooting_status")
	local use_num_shots = self:is_me(account_id)
	local current_shots = use_num_shots and tonumber(self:safe_component_field(shooting_status, "num_shots")) or nil
	if current_shots then
		self.accuracy_shot_snapshot_modes[account_id] = "num_shots"
		local previous_shots = self.accuracy_shot_snapshots[account_id]
		if previous_shots and current_shots > previous_shots then
			self:update_stat("ranged_shots_fired", account_id, current_shots - previous_shots)
			self:refresh_accuracy(account_id)
		end

		self.accuracy_shot_snapshots[account_id] = current_shots
		return
	end

	local current_ammo = self:accuracy_ammo_total_for_unit(unit)
	if current_ammo then
		self.accuracy_shot_snapshot_modes[account_id] = "ammo"
		local previous_ammo = self.accuracy_ammo_snapshots[account_id]
		if previous_ammo and current_ammo < previous_ammo then
			local shots_spent = previous_ammo - current_ammo
			local pending_skips = self.accuracy_pending_ammo_skips[account_id] or 0
			if pending_skips > 0 then
				local skipped = math.min(shots_spent, pending_skips)
				shots_spent = shots_spent - skipped
				pending_skips = pending_skips - skipped
				self.accuracy_pending_ammo_skips[account_id] = pending_skips > 0 and pending_skips or nil
			end
			if shots_spent > 0 then
				self:update_stat("ranged_shots_fired", account_id, shots_spent)
				self:refresh_accuracy(account_id)
			end
		end

		self.accuracy_ammo_snapshots[account_id] = current_ammo
		return
	end

	local current_end_time = tonumber(self:safe_component_field(shooting_status, "shooting_end_time"))
	if not current_end_time then
		return
	end

	self.accuracy_shot_snapshot_modes[account_id] = "end_time"
	local previous_end_time = self.accuracy_shot_snapshots[account_id]
	if current_end_time > 0 and current_end_time ~= previous_end_time then
		local pending_skips = self.accuracy_pending_end_time_skips[account_id] or 0
		if pending_skips > 0 then
			self.accuracy_pending_end_time_skips[account_id] = pending_skips > 1 and pending_skips - 1 or nil
		elseif previous_end_time ~= nil then
			self:update_stat("ranged_shots_fired", account_id, 1)
			self:refresh_accuracy(account_id)
		end
	end

	self.accuracy_shot_snapshots[account_id] = current_end_time
end

mod.credit_ranged_accuracy_hit = function(self, unit, account_id)
	if not self:row_tracking_enabled("accuracy") then
		return
	end

	self:update_accuracy_shots_for_unit(unit, account_id)

	local shots_fired = row_score("ranged_shots_fired", account_id)
	local last_hit_shot_count = self.accuracy_last_hit_shot_count[account_id] or 0
	if shots_fired <= last_hit_shot_count then
		local shooting_status = self:safe_component(unit, "shooting_status")
		local current_end_time = tonumber(self:safe_component_field(shooting_status, "shooting_end_time"))
		local current_ammo = self:accuracy_ammo_total_for_unit(unit)
		self:update_stat("ranged_shots_fired", account_id, 1)
		shots_fired = shots_fired + 1
		if current_ammo then
			self.accuracy_ammo_snapshots[account_id] = current_ammo
		elseif self.accuracy_ammo_snapshots[account_id] then
			self.accuracy_pending_ammo_skips[account_id] = (self.accuracy_pending_ammo_skips[account_id] or 0) + 1
		end
		if current_end_time then
			self.accuracy_pending_end_time_skips[account_id] = (self.accuracy_pending_end_time_skips[account_id] or 0) + 1
		end
	end

	self:update_stat("ranged_shots_hit", account_id, 1)
	self.accuracy_last_hit_shot_count[account_id] = shots_fired
	self:refresh_accuracy(account_id)
end

mod.update_accuracy_scores = function(self)
	if not self:row_tracking_enabled("accuracy") then
		if self.accuracy_shot_snapshots then table.clear(self.accuracy_shot_snapshots) end
		if self.accuracy_ammo_snapshots then table.clear(self.accuracy_ammo_snapshots) end
		if self.accuracy_shot_snapshot_modes then table.clear(self.accuracy_shot_snapshot_modes) end
		if self.accuracy_last_hit_shot_count then table.clear(self.accuracy_last_hit_shot_count) end
		if self.accuracy_pending_end_time_skips then table.clear(self.accuracy_pending_end_time_skips) end
		if self.accuracy_pending_ammo_skips then table.clear(self.accuracy_pending_ammo_skips) end
		return
	end

	if not Managers.player then
		return
	end

	local seen = {}
	for _, player in pairs(Managers.player:players()) do
		local unit = player.player_unit
		local account_id = unit and self:account_id_from_player(player)
		if account_id then
			seen[account_id] = true
			self:update_accuracy_shots_for_unit(unit, account_id)
		end
	end

	for account_id in pairs(self.accuracy_shot_snapshots) do
		if not seen[account_id] then
			self.accuracy_shot_snapshots[account_id] = nil
			self.accuracy_shot_snapshot_modes[account_id] = nil
			self.accuracy_last_hit_shot_count[account_id] = nil
			self.accuracy_pending_end_time_skips[account_id] = nil
			self.accuracy_pending_ammo_skips[account_id] = nil
		end
	end

	for account_id in pairs(self.accuracy_ammo_snapshots) do
		if not seen[account_id] then
			self.accuracy_ammo_snapshots[account_id] = nil
			self.accuracy_shot_snapshot_modes[account_id] = nil
			self.accuracy_last_hit_shot_count[account_id] = nil
			self.accuracy_pending_end_time_skips[account_id] = nil
			self.accuracy_pending_ammo_skips[account_id] = nil
		end
	end
end

mod:register_tracking_hook({
	name = "attack_result",
	hot_path = true,
	class = CLASS.AttackReportManager,
	method = "add_attack_result",
	handler = function(self, damage_profile, attacked_unit, attacking_unit, attack_direction, hit_world_position, hit_weakspot, damage,
	attack_result, attack_type, damage_efficiency, ...)
	maybe_log_attack_result_diagnostic(damage_profile, attacked_unit, attacking_unit, attack_result, attack_type, damage_efficiency)

	local account_id = attacking_unit and mod.player_account_ids_by_unit[attacking_unit]
	if not account_id and attacking_unit then
		local player = mod:player_from_unit(attacking_unit)
		account_id = player and mod:account_id_from_player(player)
		if account_id then
			mod.player_account_ids_by_unit[attacking_unit] = account_id
		end
	end
	if account_id then
		local track_accuracy = mod:row_tracking_enabled("accuracy")
		local track_critical_percent = mod:row_tracking_enabled("critical_hits")
		local track_weakspot_hits = mod:row_tracking_enabled("weakspot_hits")
		local track_weakspot_percent = mod:row_tracking_enabled("weakspot_hit_percent")
		local track_damaging_hit_percent = track_weakspot_percent or track_critical_percent
		local track_boss_damage = mod:row_tracking_enabled("boss_damage_dealt")
		local unit_data_extension = mod:safe_extension(attacked_unit, "unit_data_system")
		local breed_or_nil = unit_data_extension and unit_data_extension:breed()
		local target_is_minion = breed_or_nil and Breed.is_minion(breed_or_nil)
		local raw_damage = damage or 0
		local actual_damage = raw_damage
		local overkill_damage = 0

		local is_critical_strike = false
		if track_critical_percent then
			local critical_strike_component = mod:safe_component(attacking_unit, "critical_strike")
			is_critical_strike = mod:safe_component_field(critical_strike_component, "is_active")
		end

		if track_weakspot_hits and hit_weakspot then
			mod:update_stat("weakspot_hits", account_id, 1)
		end

		if target_is_minion then
			-- Get health extension
			local current_health = mod.current_health[attacked_unit]
			local unit_health_extension = mod:safe_extension(attacked_unit, "health_system")
			local new_health = extension_number(unit_health_extension, "current_health")
			local max_health = extension_number(unit_health_extension, "max_health")

			if attack_result == "damaged" or attack_result == "died" then
				if not current_health then
					if new_health then
						current_health = new_health + actual_damage
					elseif max_health then
						current_health = max_health
					else
						current_health = actual_damage
					end
					if max_health then
						current_health = math.min(current_health, max_health)
					end
				end

				actual_damage = math.min(raw_damage, current_health)
			end

			-- Attack result
			if attack_result == "damaged" then
				-- Update health
				mod.current_health[attacked_unit] = new_health or math.max(current_health - actual_damage, 0)

			elseif attack_result == "died" then
				-- Overkill damage
				overkill_damage = math.max(raw_damage - actual_damage, 0)
				-- Update health
				mod.current_health[attacked_unit] = nil
				-- Update scoreboard
				mod:update_stat(breed_or_nil.name, account_id, 1)
				if attack_type == "ranged" then
					mod:update_stat("ranged_kills", account_id, 1)
				else
					mod:update_stat("melee_kills", account_id, 1)
				end
			end

			if actual_damage > 0 and (attack_result == "damaged" or attack_result == "died") then
				if track_damaging_hit_percent then
					mod:update_stat("damaging_hits", account_id, 1)
				end
				if track_weakspot_percent and hit_weakspot then
					mod:update_stat("weakspot_damaging_hits", account_id, 1)
				end
				if track_weakspot_percent then
					mod:refresh_weakspot_hit_percent(account_id)
				end
				if track_critical_percent and is_critical_strike then
					mod:update_stat("critical_damaging_hits", account_id, 1)
				end
				if track_critical_percent then
					mod:refresh_critical_hit_percent(account_id)
				end

				if track_accuracy and attack_type == "ranged" then
					mod:credit_ranged_accuracy_hit(attacking_unit, account_id)
				end
			end

			local score_damage = mod:damage_score_value(raw_damage, actual_damage)

			-- Damage is the inclusive total. Boss damage is tracked in addition as
			-- a subset so it can never exceed Damage for the same scoring mode.
			mod:update_stat("actual_damage_dealt", account_id, score_damage)
			if overkill_damage > 0 then
				mod:update_stat("overkill_damage_dealt", account_id, overkill_damage)
			end

			if track_boss_damage and is_boss_breed(breed_or_nil) then
				mod:update_stat("boss_damage_dealt", account_id, score_damage)
			end
		end
	end
	end,
})

mod:register_tracking_hook({
	name = "health_init",
	class = "HealthExtension",
	method = "init",
	call_order = "after",
	handler = function(self, extension_init_context, unit, extension_init_data, game_object_data, ...)
		local health = extension_init_data and extension_init_data.health
		seed_current_health(unit, health)
	end,
})

mod:register_tracking_hook({
	name = "husk_health_init",
	class = CLASS.HuskHealthExtension,
	method = "init",
	call_order = "after",
	handler = function(self, extension_init_context, unit, extension_init_data, game_session, game_object_id, owner_id, ...)
		seed_current_health(unit, extension_number(self, "max_health"))
	end,
})


