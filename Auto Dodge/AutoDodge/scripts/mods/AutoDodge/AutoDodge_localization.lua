return {
	mod_name = {
		en = "Auto Dodge",
	},
	mod_description = {
		en = "Dodges trapper nets, mutant charges, hound pounces, Beast of Nurgle and Chaos Spawn attacks, heavy melee attacks, charges, sniper and captain plasma shots, the Karnak twins' dash and Poxbursters.",
	},
	toggle_keybind = {
		en = "Toggle Auto Dodge",
	},
	toggle_keybind_description = {
		en = "Turns auto dodge on or off without opening the mod menu.",
	},
	attacks_group = {
		en = "Special attacks",
	},
	dodge_trapper = {
		en = "Trapper and captain nets",
	},
	dodge_mutant = {
		en = "Mutant charge",
	},
	dodge_hound = {
		en = "Hound pounce",
	},
	dodge_beast_of_nurgle = {
		en = "Beast of Nurgle swallow",
	},
	dodge_beast_of_nurgle_description = {
		en = "The swallow ignores dodge invulnerability, so this dodges straight away from it and keeps you moving away until the swallow is over (about half a second).",
	},
	dodge_beast_vomit = {
		en = "Beast of Nurgle vomit",
	},
	dodge_beast_vomit_description = {
		en = "Dodges across the vomit stream once the Beast has aimed and keeps you moving on until it has passed (about a second). Off by default because it takes over your movement for that long.",
	},
	dodge_chaos_spawn = {
		en = "Chaos Spawn grab",
	},
	dodge_crusher_overhead = {
		en = "Crusher overhead",
	},
	dodge_crusher_overhead_description = {
		en = "Dodges sideways just before the overhead slam lands, when the Crusher is facing you.",
	},
	dodge_chaos_spawn_leap = {
		en = "Chaos Spawn leap",
	},
	dodge_chaos_spawn_leap_description = {
		en = "The leap lands just in front of you and knocks back everyone close by, so this dodges straight away from the Chaos Spawn once it has aimed.",
	},
	dodge_mauler = {
		en = "Scab Mauler",
	},
	dodge_mauler_description = {
		en = "Overheads and swings, when the Mauler is facing you.",
	},
	dodge_bulwark = {
		en = "Bulwark",
	},
	dodge_bulwark_description = {
		en = "Its swings (not the shield push, which can't be dodged). Off by default: they can be blocked.",
	},
	dodge_pack_master = {
		en = "Pack Master",
	},
	dodge_pack_master_description = {
		en = "The Ogryn with the hounds: its swings and combos, one dodge per hit. Not its charge.",
	},
	dodge_daemonhost = {
		en = "Daemonhost",
	},
	dodge_daemonhost_description = {
		en = "Its swipes and combos, one dodge per hit.",
	},
	dodge_charges = {
		en = "Pack Master charge",
	},
	dodge_charges_description = {
		en = "Dodges once it is close enough (about 10 m) for the dodge to stop it turning, against the way you're walking, then keeps you moving out of its path. The Plague Ogryn's charge keeps turning even then, and captains' charges ignore dodges, so they aren't included.",
	},
	dodge_plague_ogryn = {
		en = "Plague Ogryn stomp, slam and scythe",
	},
	dodge_plague_ogryn_description = {
		en = "Its stomp (dodges straight back: the stomp reaches 4.25 m, 3.5 m while you're dodging), its slam and its scythe combo. Not its charge or uppercut: they can't be dodged reliably, but they can be parried.",
	},
	dodge_sniper = {
		en = "Sniper shot",
	},
	dodge_sniper_description = {
		en = "Dodges when a sniper's scope flashes at you (it shoots about half a second later).",
	},
	dodge_captain_plasma = {
		en = "Captain plasma shot",
	},
	dodge_captain_plasma_description = {
		en = "Scab and Dreg captains and Rodin Karnak: dodges just before each plasma pistol shot, timed from the charge-up glow.",
	},
	dodge_karnak_dash = {
		en = "Karnak twin dash",
	},
	dodge_karnak_dash_description = {
		en = "Dodges out of the way when the sword twin dashes at you.",
	},
	dodge_poxburster = {
		en = "Poxburster lunge",
	},
	dodge_poxburster_description = {
		en = "When a Poxburster lunges at you, backs off once it has stopped following you, to take less of the blast.",
	},
	min_windup = {
		en = "Heavy attacks: leave quick hits to me (s)",
	},
	min_windup_description = {
		en = "0 dodges every hit. Above 0, melee hits that land sooner than this after the enemy starts swinging are left to you (for example 1.0 leaves the Mauler's normal swings, most Daemonhost swipes and several Pack Master attacks to you).",
	},
	behaviour_group = {
		en = "Dodging mechanics",
	},
	dodge_direction = {
		en = "Dodge direction",
	},
	dodge_direction_description = {
		en = "Which side to dodge to when both work. \"The way I'm moving\" picks the side closest to the keys you're pressing (backwards first when you stand still). The Beast of Nurgle is always dodged straight away from it.",
	},
	dodge_direction_movement = {
		en = "The way I'm moving",
	},
	dodge_direction_backward = {
		en = "Backwards first",
	},
	no_walk_back = {
		en = "Don't let me walk back in",
	},
	no_walk_back_description = {
		en = "After a dodge, ignores the part of your movement that would take you back where you dodged from, until the attack is over (under a second, up to 1.4 s for a hound leap). Other directions still work.",
	},
	ledge_check = {
		en = "Don't dodge off ledges",
	},
	ledge_check_description = {
		en = "Checks the ground along the dodge and skips a side with a bigger drop than the setting below. If every side has one, it doesn't dodge.",
	},
	ledge_max_drop = {
		en = "Biggest safe drop (m)",
	},
	ledge_max_drop_description = {
		en = "A drop deeper than this counts as a ledge. The game plays its falling sound from 4 m and falls hurt from 7 m.",
	},
	unseen_angle = {
		en = "Leave attacks I can see to me (deg)",
	},
	unseen_angle_description = {
		en = "Only dodges attacks from enemies outside this angle around where you're looking (90 = 45 degrees to each side). 0 dodges everything.",
	},
	save_dodges = {
		en = "Save dodges",
	},
	save_dodges_description = {
		en = "Leaves this many of your full-length dodges (the dodge counter) for you: auto dodge won't dodge when you have this many or fewer left. 0 always dodges.",
	},
	timing_group = {
		en = "Timing adjustments (ms)",
	},
	timing_nets = {
		en = "Nets",
	},
	timing_mutant = {
		en = "Mutant charge",
	},
	timing_hounds = {
		en = "Hound pounce",
	},
	timing_beast = {
		en = "Beast of Nurgle",
	},
	timing_chaos_spawn = {
		en = "Chaos Spawn",
	},
	timing_heavy_melee = {
		en = "Heavy melee",
	},
	timing_shots = {
		en = "Sniper and plasma shots",
	},
	timing_karnak_dash = {
		en = "Karnak twin dash",
	},
	timing_poxburster = {
		en = "Poxburster",
	},
	only_when_targeted = {
		en = "Only when I'm the target",
	},
	only_when_targeted_description = {
		en = "Only dodge attacks aimed at you. Turn off to also dodge attacks aimed at a teammate when you're close to the enemy.",
	},
	timing_offset_ms = {
		en = "Universal timing adjustment",
	},
	timing_offset_ms_description = {
		en = "Shifts every dodge later (positive) or earlier (negative). Your ping is already accounted for.",
	},
	debug_log = {
		en = "Debug messages",
	},
	debug_log_description = {
		en = "Prints each detected attack and dodge in chat. For testing in the Psykhanium.",
	},
	notify_on = {
		en = "Auto dodge: on",
	},
	notify_off = {
		en = "Auto dodge: off",
	},
	
	-- mogistink adds
	--[
	timing_mundane = {
		en = "Mundane attacks"
	},
	
	mundane_dodge_group = {
		en = "Mundane attacks"
	},
	
	dodge_mundane = {
		en = "Dodge mundane, non-devastating melee attacks",
	},
	
	save_mundane_dodges = {
		en = "Save dodges (mundane)",
	},
	save_mundane_dodges_description = {
		en = "Will not activate if you have this many dodges. Recommend 1.",
	},
	
	mundane_dodge_min_time = {
		en = "Minimum time between dodging mundane attacks (milliseconds)",
	},	
	
	mundane_active_Veteran = {
		en = "Attempt dodges against mundane strikes as Veteran"
	},
	mundane_active_Zealot = {
		en = "Attempt dodges against mundane strikes as Zealot"
	},
	mundane_active_Ogryn = {
		en = "Attempt dodges against mundane strikes as Ogryn"
	},
	mundane_active_Psyker = {
		en = "Attempt dodges against mundane strikes as Psyker"
	},
	mundane_active_HiveScum = {
		en = "Attempt dodges against mundane strikes as Hive Scum"
	},
	mundane_active_Arbiter = {
		en = "Attempt dodges against mundane strikes as Arbiter"
	},
	mundane_active_Skitarius = {
		en = "Attempt dodges against mundane strikes as Skitarius"
	},
	--]]

}
