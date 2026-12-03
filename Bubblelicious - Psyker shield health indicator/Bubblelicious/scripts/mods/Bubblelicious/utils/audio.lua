local mod = get_mod("Bubblelicious")

local Vo = require("scripts/utilities/vo")

-----------------------------------------------------------------------------------------------------------------
-- Psyker personality and voiceline data ------------------------------------------------------------------------
-----------------------------------------------------------------------------------------------------------------

-- I disabled voicelines that imply that the shield is already dead
-- You can disable any lines by commenting them out (these only affect the local playing of the voiceline)
local voicelines = {
	["psyker_female_a"] = { -- female loner
		"loc_psyker_female_a__ability_protectorate_stop_01", -- cannot, hold it
		"loc_psyker_female_a__ability_protectorate_stop_02", -- shield..failing
		"loc_psyker_female_a__ability_protectorate_stop_03", -- the shield is falling
		"loc_psyker_female_a__ability_protectorate_stop_04", -- cannot, keep going
		"loc_psyker_female_a__ability_protectorate_stop_05", -- I cannot do this all day
		"loc_psyker_female_a__ability_protectorate_stop_06", -- it's going! IT'S GOING!
		--"loc_psyker_female_a__ability_protectorate_stop_07", -- shield is down
		"loc_psyker_female_a__ability_protectorate_stop_08", -- I can't..(sigh)
	},
	["psyker_female_b"] = { -- female seer
		"loc_psyker_female_b__ability_protectorate_stop_01", -- can't go on!
		"loc_psyker_female_b__ability_protectorate_stop_02", -- oh no! it's coming apart
		"loc_psyker_female_b__ability_protectorate_stop_03", -- the shield's failing
		"loc_psyker_female_b__ability_protectorate_stop_04", -- the shield's going
		"loc_psyker_female_b__ability_protectorate_stop_05", -- I can't dream this shield forever
		"loc_psyker_female_b__ability_protectorate_stop_06", -- falling. falling. falling sorry!
		"loc_psyker_female_b__ability_protectorate_stop_07", -- oh no! my shield!
		--"loc_psyker_female_b__ability_protectorate_stop_08", -- shield's gone, don't yell at me!
	},
	["psyker_female_c"] = { -- female savant
		"loc_psyker_female_c__ability_protectorate_stop_01", -- shield..falling!
		"loc_psyker_female_c__ability_protectorate_stop_02", -- cannot..keep going! (sigh)
		"loc_psyker_female_c__ability_protectorate_stop_03", -- aegis faltering
		"loc_psyker_female_c__ability_protectorate_stop_04", -- aegis..failing!
		"loc_psyker_female_c__ability_protectorate_stop_05", -- collapse imminent
		"loc_psyker_female_c__ability_protectorate_stop_06", -- shield's going (sigh)
		"loc_psyker_female_c__ability_protectorate_stop_07", -- I cannot maintain this!
		--"loc_psyker_female_c__ability_protectorate_stop_08", -- Aegis cannot hold!
	},
	["psyker_male_a"] = { -- male loner
		"loc_psyker_male_a__ability_protectorate_stop_01", -- cannot hold it (sigh)
		"loc_psyker_male_a__ability_protectorate_stop_02", -- shield failing (sigh)
		"loc_psyker_male_a__ability_protectorate_stop_03", -- the shield is failing
		"loc_psyker_male_a__ability_protectorate_stop_04", -- cannot keep going (sigh)
		"loc_psyker_male_a__ability_protectorate_stop_05", -- I cannot do this all day!
		"loc_psyker_male_a__ability_protectorate_stop_06", -- it's going! IT'S GOING!
		--"loc_psyker_male_a__ability_protectorate_stop_07", -- shield is down!
		"loc_psyker_male_a__ability_protectorate_stop_08", -- I can't! (sigh)
	},
	["psyker_male_b"] = { -- male seer
		"loc_psyker_male_b__ability_protectorate_stop_01", -- can't go on!
		"loc_psyker_male_b__ability_protectorate_stop_02", -- oh no! it's coming apart!
		"loc_psyker_male_b__ability_protectorate_stop_03", -- the shield's failing!
		"loc_psyker_male_b__ability_protectorate_stop_04", -- the shield's going!
		"loc_psyker_male_b__ability_protectorate_stop_05", -- I can't dream this shield forever
		"loc_psyker_male_b__ability_protectorate_stop_06", -- falling. falling. falling. sorry
		"loc_psyker_male_b__ability_protectorate_stop_07", -- oh, no! my shield!
		--"loc_psyker_male_b__ability_protectorate_stop_08", -- shield's gone. don't yell at me!
	},
	["psyker_male_c"] = { -- male savant
		"loc_psyker_male_c__ability_protectorate_stop_01", -- (sigh) shield falling
		"loc_psyker_male_c__ability_protectorate_stop_02", -- cannot keep going
		"loc_psyker_male_c__ability_protectorate_stop_03", -- aegis faltering
		"loc_psyker_male_c__ability_protectorate_stop_04", -- aegis failing
		"loc_psyker_male_c__ability_protectorate_stop_05", -- collapse imminent
		"loc_psyker_male_c__ability_protectorate_stop_06", -- shield's going!
		"loc_psyker_male_c__ability_protectorate_stop_07", -- I cannot maintain this!
		--"loc_psyker_male_c__ability_protectorate_stop_08", -- aegis cannot hold
	},
}

-----------------------------------------------------------------------------------------------------------------
-- Voiceline Functions ------------------------------------------------------------------------------------------
-----------------------------------------------------------------------------------------------------------------

mod.voicelines = {}
local last_indices = {}

--pick a random voiceline matching the psyker's personality
local get_random_voiceline = function(player_unit)
	local player = mod.helper.get_player_from_player_unit(player_unit)

	if not player then return nil end

	local personality = player:profile().selected_voice
	local vlines = voicelines[personality]
	local num_vlines = vlines and #vlines or 0

	--shield owner is not a psyker (likely mortis trials 'void-touched grenades')
	if not vlines or num_vlines == 0 then return nil end

	--guard against math.random(0) error in case only one voiceline is enabled
	if num_vlines == 1 then return vlines[1] end

	local last_index = last_indices[personality] or 0

	--pseudo-shuffle (avoid replaying the previous line)
	local offset = math.random(num_vlines - 1)
	local index = (last_index + offset - 1) % num_vlines + 1

	last_indices[personality] = index
	return vlines[index]
end

local play_shield_failing_global = function()
	local player_unit = mod.helper.get_player_unit()
	if not player_unit then return end

	Vo.play_combat_ability_event(player_unit, "ability_protectorate_stop")
end

mod.voicelines.play_shield_failing_voiceline = function(bubble)
	local player_is_psyker = mod.helper.player_is_psyker()

	if not player_is_psyker and not bubble.vline_universal then return end

	if mod.settings.play_vline_globally and bubble.is_my_bubble then
		play_shield_failing_global()
		return
	end

	local world = Managers.ui:world()
	local wwise_world = Managers.world:wwise_world(world)
	local player_unit = mod.helper.get_player_unit()
	local owner_unit = bubble.owner_unit --owner of the shield (used to get the psyker's personality)

	if player_unit and owner_unit then
		local voiceline = get_random_voiceline(owner_unit)
		if not voiceline then return end --avoid errors from non-psyker shields (mortis trials)

		--voiceline will be played as if it was coming from us (player_unit) regardless of personality or class
		local source_id = wwise_world:make_auto_source(player_unit, 1)
		local soundfile = "wwise/externals/" .. voiceline
		local sfx = "wwise/events/vo/play_sfx_es_player_vo"
		local priority = "es_vo_prio_1"

		wwise_world:trigger_resource_external_event(sfx, priority, soundfile, 4, source_id)
	end
end