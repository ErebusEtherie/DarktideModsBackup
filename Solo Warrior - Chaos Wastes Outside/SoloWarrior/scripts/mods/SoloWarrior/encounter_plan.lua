-- Data-only design for finite encounter packets. The trigger is route progress;
-- living enemy count is deliberately not consulted to start a route stage.
local Plan = {}

Plan.captain_wave_weight = { 1, 2, 3 }

Plan.tiers = {
	{ name = "Ash Walker", base = { shooters = 8, armored = 4, specialists = 2, trappers = 5, captains = 1, ogryns = 4, mutants = 5, plague = 4, fire = 5, radio = 2, plasma_gunners = 6, ragers = 8, gunners = 8, shields = 5, hounds = 2, rotten = 9, demonhosts = 5, monsters = 2, mega_ogryn = 1, plague_ogryn_prime = 1, beast_of_nurgle_prime = 1, prophet_of_decay = 1 } },
	-- Medium now uses the former top-tier baseline; the top tier doubles it.
	{ name = "Oathsworn", base = { shooters = 32, armored = 16, specialists = 9, trappers = 12, captains = 1, ogryns = 13, mutants = 18, plague = 12, fire = 15, radio = 3, plasma_gunners = 12, ragers = 24, gunners = 24, shields = 14, hounds = 7, rotten = 27, demonhosts = 10, monsters = 2, mega_ogryn = 1, plague_ogryn_prime = 1, beast_of_nurgle_prime = 1, prophet_of_decay = 1 } },
	{ name = "The Last Warrior", base = { shooters = 64, armored = 32, specialists = 18, trappers = 24, captains = 2, ogryns = 26, mutants = 36, plague = 24, fire = 30, radio = 5, plasma_gunners = 20, ragers = 48, gunners = 48, shields = 28, hounds = 14, rotten = 54, demonhosts = 15, monsters = 4, mega_ogryn = 1, plague_ogryn_prime = 1, beast_of_nurgle_prime = 1, prophet_of_decay = 1 } },
}

-- Every profile is a finite packet. The native Darktide Horde is layered on
-- combat profiles; the demonic profile is a quiet field of dormant hosts.
Plan.wave_profiles = {
	{ id = "shooters", primary = "shooters", multipliers = { shooters = 1.45, armored = 0.10 } },
	{ id = "armored", primary = "armored", multipliers = { shooters = 0.10, armored = 1.45 } },
	{ id = "specialists", primary = "specialists", multipliers = { armored = 0.28, shooters = 0.12, specialists = 1.85 } },
	{ id = "trappers", primary = "trappers", multipliers = { trappers = 1.35, shooters = 0.18, armored = 0.16, specialists = 0.35 } },
	{ id = "captains", primary = "captains", multipliers = { captains = 1 } },
	{ id = "ogryns", primary = "ogryns", multipliers = { ogryns = 1.55, armored = 0.25 } },
	{ id = "mutants", primary = "mutants", multipliers = { mutants = 1.55, specialists = 0.25 } },
	{ id = "plague", primary = "plague", multipliers = { plague = 1.35 } },
	{ id = "fire", primary = "fire", multipliers = { fire = 2.0 } },
	{ id = "ragers_gunners", primary = "ragers", multipliers = { ragers = 1.35, gunners = 1.35 } },
	{ id = "radio", primary = "radio", multipliers = { radio = 1.0, plasma_gunners = 1.0, shooters = 0.2 } },
	{ id = "shields", primary = "shields", multipliers = { shields = 1.75, armored = 0.2 } },
	{ id = "hounds", primary = "hounds", multipliers = { hounds = 2.0 } },
	{ id = "rotten", primary = "rotten", multipliers = { rotten = 1.5 } },
	{ id = "demonic", primary = "demonhosts", multipliers = { demonhosts = 1.0 } },
	{ id = "monsters", primary = "monsters", multipliers = { monsters = 1.0 } },
	{ id = "mega_ogryn", primary = "mega_ogryn", multipliers = { mega_ogryn = 1.0 } },
	{ id = "plague_ogryn_prime", primary = "plague_ogryn_prime", multipliers = { plague_ogryn_prime = 1.0 } },
	{ id = "beast_of_nurgle_prime", primary = "beast_of_nurgle_prime", multipliers = { beast_of_nurgle_prime = 1.0 } },
	{ id = "prophet_of_decay", primary = "prophet_of_decay", multipliers = { prophet_of_decay = 1.0 } },
}

-- PacingManager._mission_progression is the furthest main-path travel distance
-- in metres on standard operations. Marks are randomized per mission.
Plan.route_interval_min_metres = 90
Plan.route_interval_max_metres = 150
Plan.captain_limit_max = 1
Plan.temporary_wizard_lifetime = 80
Plan.prime_wave_support = {
	{ shooters = 2, armored = 1, specialists = 1 },
	{ shooters = 3, armored = 1, specialists = 1 },
	{ shooters = 4, armored = 2, specialists = 2 },
}
Plan.captain_wave_support = {
	{ shooters = 2, armored = 1, specialists = 0 },
	{ shooters = 3, armored = 1, specialists = 1 },
	{ shooters = 4, armored = 2, specialists = 1 },
}

function Plan.random_route_interval_metres()
	return math.random(Plan.route_interval_min_metres, Plan.route_interval_max_metres)
end

function Plan.eligible_wave_profiles(tier_index, mission_name)
	local tier_number = math.max(0, math.min(3, math.floor(tonumber(tier_index) or 1)))
	local source_tier_number = tier_number == 0 and 1 or tier_number
	local tier = Plan.tiers[source_tier_number]
	local eligible_profiles = {}
	local excluded_for_mission = Plan.excluded_wave_profiles[string.lower(tostring(mission_name or ""))] or {}
	for _, profile in ipairs(Plan.wave_profiles) do
		local is_prime = profile.id == "mega_ogryn" or profile.id == "plague_ogryn_prime"
			or profile.id == "beast_of_nurgle_prime" or profile.id == "prophet_of_decay"
		if (tier.base[profile.primary] or 0) > 0 and not excluded_for_mission[profile.id]
			and not (source_tier_number == 1 and is_prime) then
			eligible_profiles[#eligible_profiles + 1] = profile
		end
	end
	return eligible_profiles
end

function Plan.packet(tier_index, stage, selected_profile_id, mission_name)
	local tier_number = math.max(0, math.min(3, math.floor(tonumber(tier_index) or 1)))
	local source_tier_number = tier_number == 0 and 1 or tier_number
	local tier = Plan.tiers[source_tier_number]
	local stage_index = math.max(1, math.min(10, math.floor(tonumber(stage) or 1)))
	local progress_scale = 1 + math.min(stage_index - 1, 4) * 0.12 + math.max(stage_index - 5, 0) * 0.14
	local eligible_profiles = Plan.eligible_wave_profiles(source_tier_number, mission_name)
	local profile
	for _, candidate in ipairs(eligible_profiles) do
		if candidate.id == selected_profile_id then profile = candidate end
	end
	if not profile then
		profile = eligible_profiles[math.random(1, #eligible_profiles)]
	end
	local packet = {}
	for kind, count in pairs(tier.base) do
		local multiplier = profile.multipliers[kind] or 0
		local amount = count * progress_scale * multiplier * (0.75 + math.random() * 0.5)
		packet[kind] = math.floor(amount + 0.5)
		if kind == profile.primary and count > 0 then packet[kind] = math.max(1, packet[kind]) end
	end
	for _, kind in ipairs({ "ogryns", "mutants", "fire", "shields" }) do
		if profile.id == kind then packet[kind] = math.max(3, packet[kind] or 0) end
	end
	if profile.id == "hounds" then packet.hounds = math.max(5, packet.hounds or 0) end
	if profile.id == "demonic" then packet.demonhosts = ({ 5, 10, 15 })[source_tier_number] end
	if profile.id == "monsters" then
		packet.monsters = source_tier_number >= 3 and math.random(6, 10) or 4
	end
	if profile.id == "mega_ogryn" then packet.mega_ogryn = 1 end
	if profile.id == "plague_ogryn_prime" then packet.plague_ogryn_prime = 1 end
	if profile.id == "beast_of_nurgle_prime" then packet.beast_of_nurgle_prime = 1 end
	if profile.id == "prophet_of_decay" then packet.prophet_of_decay = 1 end
	if profile.id == "mega_ogryn" or profile.id == "plague_ogryn_prime"
		or profile.id == "beast_of_nurgle_prime" or profile.id == "prophet_of_decay" then
		local support = Plan.prime_wave_support[source_tier_number]
		packet.shooters = support.shooters
		packet.armored = support.armored
		packet.specialists = support.specialists
	end
	-- Radio operators call their own reinforcement groups. Keep lower tiers
	-- restrained, but make the highest-tier radio encounter a clear set piece.
	if profile.id == "radio" then
		local radio_base = ({ 2, 3, 5 })[source_tier_number]
		local plasma_base = ({ 6, 12, 20 })[source_tier_number]
		-- The packet was already scaled by route progress above. Keep late radio
		-- waves larger without letting operators grow without bound.
		packet.radio = math.min(radio_base + 2, math.max(radio_base, packet.radio or 0))
		packet.plasma_gunners = math.min(math.floor(plasma_base * 1.5), math.max(plasma_base, packet.plasma_gunners or 0))
	else
		packet.radio = 0
		packet.plasma_gunners = 0
	end
	packet.captains = math.min(packet.captains or 0, Plan.captain_limit_max)
	if profile.id == "captains" then
		packet.captains = 1
		local support = Plan.captain_wave_support[source_tier_number]
		packet.shooters = support.shooters
		packet.armored = support.armored
		packet.specialists = support.specialists
	end
	-- Late top-tier specialist encounters have a chance, never a guarantee, of
	-- gaining one extra monster. It is appended as a specific breed by the director.
	if source_tier_number >= 3 and stage_index >= 5 and profile.id == "ogryns" and math.random() < 0.24 then
		packet.bonus_monster = "chaos_plague_ogryn"
	elseif source_tier_number >= 3 and stage_index >= 5 and profile.id == "mutants" and math.random() < 0.24 then
		packet.bonus_monster = "chaos_spawn"
	end
	if tier_number == 0 then
		for kind, count in pairs(packet) do
			if type(count) == "number" then packet[kind] = math.floor(count / 3) end
		end
		packet[profile.primary] = math.max(1, packet[profile.primary] or 0)
	end
	return packet, profile.id
end

Plan.excluded_missions = {
}

-- The Orthus Offensive has its own staged Rinda/Rodin encounter and progression
-- gates. Keep Solo Warrior's captain encounter out of that authored sequence.
Plan.excluded_wave_profiles = {
	km_enforcer_twins = { captains = true },
}

Plan.trapper_breeds = {
	renegade_netgunner = true,
	cultist_netgunner = true,
}

return Plan
