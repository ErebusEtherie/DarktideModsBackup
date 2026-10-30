-- Keystone & Blitz Bars
-- Based on "Blitz Bar" by Tomohawk5 (https://www.nexusmods.com/warhammer40kdarktide/mods/180)
-- and its community Arbites/Hive Scum patches.
-- Fork changes: simultaneous Keystone + Blitz bars, per-bar orientation,
-- Arbitrator & Hive Scum keystone support, settings UX rework.

local mod = get_mod("keystone_blitz_bars")

local Definitions = mod:io_dofile("keystone_blitz_bars/scripts/mods/keystone_blitz_bars/UI/UI_definitions")
local HudElementKbbSettings = mod:io_dofile("keystone_blitz_bars/scripts/mods/keystone_blitz_bars/UI/UI_settings")
local UIWidget = mod:original_require("scripts/managers/ui/ui_widget")
local HudElementKbb = class("HudElementKbb", "HudElementBase")

-- True while the LOCAL player has no living unit: dead, or dead and spectating a
-- team mate. The "alive" visibility group these elements register with is not enough
-- on its own - while spectating it validates against the player being VIEWED, who is
-- alive, so the group stays true, the update finds no local unit and bails out via
-- its nil guards, and the bars keep drawing their last frame over the spectator view.
--
-- Deliberately a FILE-LOCAL rather than a field on `mod`: this file is re-required by
-- the engine on every HUD rebuild and captures whichever mod object existed at that
-- moment, so a helper added to the mod table afterwards (e.g. across a mods reload)
-- reads back nil here and calling it hard-errors the whole HUD.
local function local_player_dead()
	local pm = Managers.player
	if not pm then
		return true
	end

	-- No unsafe local_player fallback: when local_player_safe returns nil there is no
	-- player, and local_player() errors inside peer_id() in exactly that state. If the
	-- safe variant is missing entirely, treat it as "no player" and hide rather than risk it.
	local player = pm.local_player_safe and pm:local_player_safe(1)
	local unit = player and player.player_unit

	if not unit or not Unit.alive(unit) then
		return true
	end

	local health_extension = ScriptUnit.has_extension(unit, "health_system")
	if health_extension and health_extension.is_alive and not health_extension:is_alive() then
		return true
	end

	return false
end

-- NEW ABILITIES LOCATION
--"scripts/settings/ability/player_abilities/player_abilities"
--"scripts/settings/talent/talent_settings_new"

--TODO: Resource type enum
--TODO: Rename / Consolodate (damage_per_stack -> resource_buff?)

local resource_info_template = {
	display_name = nil,
	max_stacks = nil,
	max_duration = nil,
	decay = nil,                        -- STACKS FALL OFF 1 AT A TIME ?
	grenade_ability = nil,
    talent_resource = nil,              -- unit_data_extension:read_component("talent_resource")
	stack_buff = nil,                   -- BUFF THAT DETERMINES STACK COUNT
	stacks = 0,
	progress = 0,
	timed = nil,                        -- DOES THE BUFF HAVE A TIMER ?
	replenish = nil,                    -- DOES THE BUFF REFILL ITSELF ?
	replenish_buff = nil,               -- BUFF THAT DETEMINES REFILL
	damage_per_stack = nil,
	damage_boost = function (self)
		if not self.stacks then return nil end
		if not self.max_stacks then return nil end
		if not self.damage_per_stack then return nil end

		return math.min(self.stacks, self.max_stacks) * self.damage_per_stack
	end
}

-- Read a keystone talent's max-stack count live from its format_values (the game's defined display
-- max), so caps self-correct when Fatshark rebalances - instead of hardcoded literals that go stale
-- (e.g. Focus Target 5->4, bazooka 3->2). Falls back to the passed value if the node/key is absent,
-- so a wrong key is harmless (uses today's value). format_values keys verified against the talent
-- descriptions in the Enhanced_descriptions database.
local function fmt_max(talents, node, key, fallback)
	local t = talents and talents[node]
	local fv = t and t.format_values and t.format_values[key]
	local v = fv and fv.value
	return (type(v) == "number" and v) or fallback
end

-- profile.talents values: a number (tier) before 1.13, a { tier = N, ... } table from 1.13
-- (TalentLayoutParser.selected_talents_from_selected_nodes). Never compare or do math on the raw
-- value: `== 1` silently failed (Redline 5th stack) and arithmetic crashed (Hive Scum blitz ammo).
local function talent_tier(player_talents, node)
	local v = player_talents and player_talents[node]
	if type(v) == "table" then v = v.tier end
	return type(v) == "number" and v or 0
end

local function picked(player_talents, node)
	return talent_tier(player_talents, node) > 0
end

HudElementKbb.init = function (self, parent, draw_layer, start_scale)
	self._bar_kind = self._bar_kind or "keystone"
	local is_keystone_bar = self._bar_kind == "keystone"
	local is_blitz_bar = self._bar_kind == "blitz"

	self._bar_definitions = Definitions.build(self._bar_kind)

	HudElementKbb.super.init(self, parent, draw_layer, start_scale, self._bar_definitions)

	--mod:echo("HudElementKbb.init")

	self._shields = {}
	self._shield_width = 0
	self._shield_widget = self:_create_widget("shield", self._bar_definitions.shield_definition)

	self._player = Managers.player:local_player(1)
    self._archetype_name = self._player:archetype_name()
	local bar_toggle = mod:get(self._archetype_name .. (is_keystone_bar and "_show_keystone_bar" or "_show_blitz_bar"))
	if bar_toggle == nil then
		bar_toggle = true
	end

	self._enabled = mod:get(self._archetype_name .. "_show_gauge") and bar_toggle
	self._value_setting_id = self._archetype_name .. (is_keystone_bar and "_gauge_value" or "_blitz_gauge_value")

    local profile = self._player:profile()
	local player_talents = profile.talents
	local talents = profile.archetype.talents

    local talent_extension = ScriptUnit.extension(self._player.player_unit, "talent_system")
    local unit_data_extension = ScriptUnit.has_extension(self._player.player_unit, "unit_data_system")

	local resource_info = nil

	if self._archetype_name == "psyker" then
		local psionics_equipped = picked(player_talents, "psyker_empowered_ability")
		if is_keystone_bar and psionics_equipped then
			--mod:notify("PSIONICS EQUIPPED")

			local extra_stacks = picked(player_talents, "psyker_empowered_grenades_increased_max_stacks")

			--mod:echo("extra_stacks: " .. (extra_stacks and "true" or "false"))

			local psionics = {
				display_name = mod.text_options["text_option_psionics"],
				max_stacks = extra_stacks and fmt_max(talents, "psyker_empowered_grenades_increased_max_stacks", "max_stacks", 3) or 1,
				max_duration = nil,
				decay = true,
				grenade_ability = false,
				stack_buff = extra_stacks and "psyker_empowered_grenades_passive_visual_buff_increased" or "psyker_empowered_grenades_passive_visual_buff",
				stacks = 0,
				progress = 0,
				timed = false,
				replenish = nil,
				replenish_buff = nil,
				damage_per_stack = nil,
				damage_boost = nil
			}

			resource_info = table.clone(psionics)
		end

		local souls_equipped = picked(player_talents, "psyker_passive_souls_from_elite_kills")
		if is_keystone_bar and souls_equipped then
			--mod:notify("SOULS EQUIPPED")

			local extra_souls = player_talents.psyker_increased_max_souls
			local souls_amount = talents.psyker_increased_max_souls.format_values.soul_amount.value -- 6
			local souls_damage = player_talents.psyker_souls_increase_damage
			local souls_damage_increase = 0.04 --talents.psyker_souls_increased_damage.format_values.damage.value -- +0.04%

			local souls = {
				display_name = mod.text_options["text_option_warpcharges"],
				max_stacks = extra_souls and fmt_max(talents, "psyker_increased_max_souls", "soul_amount", 6) or 4,
				max_duration = 20,
				decay = true,
				grenade_ability = false,
				stack_buff = extra_souls and "psyker_souls_increased_max_stacks" or "psyker_souls",
				stacks = 0,
				progress = 0,
				timed = true,
				replenish = nil,
				replenish_buff = nil,
				damage_per_stack = souls_damage and souls_damage_increase or 0,
				damage_boost = resource_info_template.damage_boost
			}

			resource_info = table.clone(souls)
		end

		local destiny_equipped = player_talents.psyker_new_mark_passive
		if is_keystone_bar and destiny_equipped then
			--mod:notify("DESTINY EQUIPPED")

			local increased_duration = picked(player_talents, "psyker_mark_increased_duration")
			local increased_stacks = picked(player_talents, "psyker_mark_increased_max_stacks")
			local weakspot_bonus = picked(player_talents, "psyker_mark_weakspot_kills")

			local destiny = {
				display_name = mod.text_options["text_option_destiny"],
				-- Real caps live on the stacking buffs (base 15; "Perfectionism"/increased-max node 25),
				-- but the talent format_values are find_value buff refs with no literal .value, so fmt_max
				-- just returns these fallbacks. The old 30 over-counted - the buff's internal stack_count
				-- over-reports past the cap, and max_stacks (via math.min) is what clamps the shown count.
				max_stacks = increased_stacks and fmt_max(talents, "psyker_mark_increased_max_stacks", "stacks_after", 25) or fmt_max(talents, "psyker_new_mark_passive", "bonus_stacks", 15),
				max_duration = increased_duration and 30 or 15,
				decay = false,
				grenade_ability = false,
				stack_buff =	(increased_stacks and "psyker_marked_enemies_passive_bonus_stacking_increased_stacks") or
								(increased_duration and "psyker_marked_enemies_passive_bonus_stacking_increased_duration") or
								"psyker_marked_enemies_passive_bonus_stacking",
				stacks = 0,
				progress = 0,
				timed = true,
				replenish = nil,
				replenish_buff = nil,
				damage_per_stack = 0,
				damage_boost = resource_info_template.damage_boost
			}

			resource_info = table.clone(destiny)
		end

		local knives_equipped = player_talents.psyker_grenade_throwing_knives

		if is_blitz_bar and knives_equipped then
			local grenade_ability = talents.psyker_grenade_throwing_knives.player_ability.ability
			local assail_quicker = player_talents.psyker_reduced_throwing_knife_cooldown

			local assail = {
				display_name = mod.text_options["text_option_assail"],
				max_stacks = grenade_ability.max_charges,
				max_duration = grenade_ability.cooldown * (assail_quicker and 0.7 or 1),
				decay = true,
				grenade_ability = true,
				stack_buff = nil,
				stacks = 0,
				progress = 0,
				timed = true,
				replenish = true,
				replenish_buff = "psyker_knife_replenishment",
				damage_per_stack = 0,
				damage_boost = nil
			}

			resource_info = table.clone(assail)
		end

		-- Brain Burst itself has no charges to track, but the Kinetic Flayer talent
		-- (psyker_smite_on_hit) gates its free proc behind an internal cooldown. While on
		-- cooldown the game applies a "psyker_smite_on_hit" buff whose duration_progress runs
		-- 0 (just procced) -> 1 (ready again), so we model it as a single-charge bar that empties
		-- on proc and refills over the cooldown. (See cooldown_buff handling in update().)
		local kinetic_flayer_equipped = player_talents.psyker_smite_on_hit

		if is_blitz_bar and kinetic_flayer_equipped then
			local kinetic_flayer = {
				display_name = mod.text_options["text_option_kinetic_flayer"],
				max_stacks = 1,
				max_duration = 12, -- cooldown seconds per the in-game tooltip; only used for the optional Time (s) readout
				decay = true,
				grenade_ability = false,
				cooldown_buff = "psyker_smite_on_hit",
				stack_buff = nil,
				stacks = 0,
				progress = 0,
				timed = true,
				replenish = true,
				replenish_buff = nil,
				damage_per_stack = nil,
				damage_boost = nil
			}

			resource_info = table.clone(kinetic_flayer)
		end
	end

	if self._archetype_name == "zealot" then
		local martyrdom_equipped = player_talents.zealot_martyrdom
		if is_keystone_bar and martyrdom_equipped then
			--mod:notify("MARTYRDOM EQUIPPED")
            local health_extension = ScriptUnit.extension(self._player.player_unit, "health_system")
			-- The game caps Martyrdom at a fixed constant regardless of wounds:
			-- _martyrdom_missing_health_segments = min(missing, martyrdom_max_stacks) in
			-- zealot_buff_templates. Wounds-1 alone over-counts on high-wound builds (7 wounds
			-- drew 6 segments while the buff caps at 5).
			local martyrdom_cap = 5
			pcall(function()
				martyrdom_cap = require("scripts/settings/talent/talent_settings").zealot_2.passive_1.martyrdom_max_stacks or 5
			end)
			local wound_stacks = health_extension and (health_extension:max_wounds() - 1)
				or talents.zealot_martyrdom.format_values.max_wounds.value
			local martyrdom = {
				display_name = mod.text_options["text_option_martyrdom"],
				max_stacks = math.min(wound_stacks, martyrdom_cap),
				max_duration = nil,
				decay = true,
				grenade_ability = false,
				stack_buff = "zealot_martyrdom_base", --"zealot_martyrdom_attack_speed", "zealot_martyrdom_toughness",
				stacks = 0,
				progress = 0,
				timed = false,
				replenish = false,
				replenish_buff = nil,
				damage_per_stack = talents.zealot_martyrdom.format_values.damage.value, --0.08,
				damage_boost = resource_info_template.damage_boost
			}
			resource_info = table.clone(martyrdom)
		end
		local piety_equipped = player_talents.zealot_fanatic_rage
		if is_keystone_bar and piety_equipped then
			--mod:notify("PIETY EQUIPPED")
			local piety = {
				display_name = mod.text_options["text_option_piety"],
				max_stacks = talents.zealot_fanatic_rage.format_values.max_stacks.value,
				max_duration = talents.zealot_fanatic_rage.format_values.duration.value,
				decay = true,
				grenade_ability = false,
				stack_buff = "zealot_fanatic_rage",
				stacks = 0,
				progress = 0,
				timed = false,
				replenish = false,
				replenish_buff = nil,
				damage_per_stack = nil,
				damage_boost = nil
			}
			resource_info = table.clone(piety)
		end

		local inexorable_equipped = player_talents.zealot_quickness_passive
		if is_keystone_bar and inexorable_equipped then
			--mod:notify("INEXORABLE EQUIPPED")
			local inexorable = {
				display_name = mod.text_options["text_option_inexorable"],
				max_stacks = talents.zealot_quickness_passive.format_values.max_stacks.value, -- 20
				max_duration = nil,
				decay = true,
				grenade_ability = false,
				stack_buff = "zealot_quickness_passive", -- "zealot_quickness_active"
				stacks = 0,
				progress = 0,
				timed = false,
				replenish = false,
				replenish_buff = nil,
				damage_per_stack = nil,
				damage_boost = nil
			}
			resource_info = table.clone(inexorable)
		end

		if is_blitz_bar then
			local stun_equipped = player_talents.zealot_shock_grenade or player_talents.zealot_improved_stun_grenade
			if stun_equipped then
				--mod:notify("STUN EQUIPPED")
				local stun_grenade = {
					display_name = mod.text_options["text_option_stun"],
					max_stacks = talents.zealot_shock_grenade.player_ability.ability.max_charges,
					max_duration = nil,
					decay = true,
					grenade_ability = true,
					stack_buff = nil,
					stacks = 0,
					progress = 0,
					timed = false,
					replenish = false,
					replenish_buff = nil,
					damage_per_stack = nil,
					damage_boost = nil
				}
				resource_info = table.clone(stun_grenade)
			end

			local flame_equipped = player_talents.zealot_flame_grenade
			if flame_equipped then
				--mod:notify("FLAME EQUIPPED")
				local flame_grenade = {
					display_name = mod.text_options["text_option_flame"],
					max_stacks = talents.zealot_flame_grenade.player_ability.ability.max_charges,
					max_duration = nil,
					decay = true,
					grenade_ability = true,
					stack_buff = nil,
					stacks = 0,
					progress = 0,
					timed = false,
					replenish = false,
					replenish_buff = nil,
					damage_per_stack = nil,
					damage_boost = nil
				}
				resource_info = table.clone(flame_grenade)
			end

			local knife_equipped = player_talents.zealot_throwing_knives
			if knife_equipped then
				--mod:notify("KNIFE EQUIPPED")
				local knife_grenade = {
					display_name = mod.text_options["text_option_knife"],
					max_stacks = talents.zealot_throwing_knives.player_ability.ability.max_charges,
					max_duration = nil,
					decay = true,
					grenade_ability = true,
					stack_buff = nil,
					stacks = 0,
					progress = 0,
					timed = false,
					replenish = false,
					replenish_buff = nil,
					damage_per_stack = nil,
					damage_boost = nil
				}
				resource_info = table.clone(knife_grenade)
			end
		end
	end

	if self._archetype_name == "veteran" then

        local snipers_focus_equipped = player_talents.veteran_snipers_focus
        if is_keystone_bar and snipers_focus_equipped then
            --mod:notify("MARKSMAN EQUIPPED")

            local stacks_on_still = talent_extension and talent_extension:has_special_rule("veteran_snipers_focus_stacks_on_still")
            local max_stacks = (talent_extension and talent_extension:has_special_rule("veteran_snipers_focus_increased_stacks"))
                                and talents.veteran_snipers_focus_increased_stacks.format_values.new_stacks.value   -- 15
                                or talents.veteran_snipers_focus_increased_stacks.format_values.stacks.value        -- 10

			resource_info = {
				display_name = mod.text_options["text_option_snipers_focus"],
				max_stacks = max_stacks, -- 10 or 15
				max_duration = nil,
				decay = not (talent_extension and talent_extension:has_special_rule("veteran_snipers_focus_stacks_on_still")),
				grenade_ability = false,
				stack_buff = "veteran_snipers_focus_stat_buff",
				stack_buff_2 = "veteran_snipers_focus_stat_buff_increased_stacks",
				stacks = 0,
				progress = 0,
				timed = false, --talent_extension:has_special_rule("veteran_snipers_focus_stacks_on_still"),
				replenish = false, --talent_extension:has_special_rule("veteran_snipers_focus_stacks_on_still"),    --TODO: Get progress working? Not essential
				replenish_buff = "", --"veteran_snipers_focus",
				damage_per_stack = 0.075, -- 7.5% ranged finesse
				damage_boost = resource_info_template.damage_boost
			}
        end

        local improved_tag_equipped = player_talents.veteran_improved_tag
        if is_keystone_bar and improved_tag_equipped then
            --mod:notify("FOCUS EQUIPPED")
            local extra_stacks = picked(player_talents, "veteran_improved_tag_more_damage")
            -- Pull the real cap from the talent data: base "Focus Target!" maxes at 4 stacks,
            -- and the more-damage upgrade node raises it to 6. (The old hardcoded 5/8 was wrong.)
            local tag_talent = (extra_stacks and talents.veteran_improved_tag_more_damage) or talents.veteran_improved_tag
            local tag_max_stacks = tag_talent and tag_talent.format_values
                and tag_talent.format_values.max_stacks and tag_talent.format_values.max_stacks.value
			resource_info = {
				display_name = mod.text_options["text_option_improved_tag"],
				max_stacks = tag_max_stacks or (extra_stacks and 6 or 4),
				max_duration = 2,
				decay = true,
				grenade_ability = false,
                talent_resource = unit_data_extension and unit_data_extension:read_component("talent_resource"),
				stack_buff = "veteran_improved_tag_effect",
				stacks = 0,
				progress = 0,
				timed = true,
				replenish = true,
				replenish_buff = "veteran_improved_tag",
				damage_per_stack = 15, -- 15%
				damage_boost = resource_info_template.damage_boost
			}
        end

        local weapon_switch_equipped = player_talents.veteran_weapon_switch_passive
        if is_keystone_bar and weapon_switch_equipped then
            --mod:notify("WEAPONS EQUIPPED")
            local more_damage_talent = talent_extension and talent_extension:has_special_rule("veteran_improved_tag_more_damage")
            local extra_stacks = picked(player_talents, "veteran_improved_tag_more_damage")
			resource_info = {
				display_name = mod.text_options["text_option_weapon_switch"],
				max_stacks = fmt_max(talents, "veteran_weapon_switch_passive", "ranged_stacks", 10),
				max_duration = 2,
				decay = true,
				grenade_ability = false,
				stack_buff = "veteran_weapon_switch_melee_visual",
				stack_buff_2 = "veteran_weapon_switch_ranged_visual",
				use_visual_stacks = true, -- these visual buffs mirror the talent resource via visual_stack_count
				stacks = 0,
				progress = 0,
				timed = true,
				replenish = true,
				replenish_buff = "",
				damage_per_stack = 15, -- 15%
				damage_boost = resource_info_template.damage_boost
			}
        end

        if is_blitz_bar then
        
            local replenish_grenade = picked(player_talents, "veteran_replenish_grenades")
        
            if player_talents.veteran_frag_grenade or player_talents.veteran_frag_grenade_bleed then
                --mod:notify("FRAG EQUIPPED")
                resource_info = {
                    display_name =	mod.text_options["text_option_frag"],
                    max_stacks = talents.veteran_frag_grenade.player_ability.ability.max_charges + talent_tier(player_talents, "veteran_extra_grenade"),
                    -- Grenade regen is now per-grenade (Frag/Smoke 60s, Krak 90s). Read the grenade's own
                    -- time, not the legacy generic `time` (75s), so the countdown ticks once per second.
                    max_duration = replenish_grenade and fmt_max(talents, "veteran_replenish_grenades", "frag_time", 60) or nil,
                    decay = true,
                    grenade_ability = true,
                    stack_buff = nil,
                    stacks = 0,
                    progress = 0,
                    timed = replenish_grenade,
                    replenish = replenish_grenade,
                    replenish_buff = replenish_grenade and "veteran_grenade_replenishment" or nil,
                    damage_per_stack = nil,
                    damage_boost = nil
                }
            end

            if player_talents.veteran_krak_grenade then
                --mod:notify("KRAK EQUIPPED")
                resource_info = {
                    display_name =	mod.text_options["text_option_krak"],
                    max_stacks = talents.veteran_krak_grenade.player_ability.ability.max_charges + talent_tier(player_talents, "veteran_extra_grenade"),
                    max_duration = replenish_grenade and fmt_max(talents, "veteran_replenish_grenades", "krak_time", 90) or nil,
                    decay = true,
                    grenade_ability = true,
                    stack_buff = nil,
                    stacks = 0,
                    progress = 0,
                    timed = replenish_grenade,
                    replenish = replenish_grenade,
                    replenish_buff = replenish_grenade and "veteran_grenade_replenishment" or nil,
                    damage_per_stack = nil,
                    damage_boost = nil
                }
            end

            if player_talents.veteran_smoke_grenade then
                --mod:notify("SMOKE EQUIPPED")
                resource_info = {
                    display_name =	mod.text_options["text_option_smoke"],
                    max_stacks = talents.veteran_smoke_grenade.player_ability.ability.max_charges + talent_tier(player_talents, "veteran_extra_grenade"),
                    max_duration = replenish_grenade and fmt_max(talents, "veteran_replenish_grenades", "smoke_time", 60) or nil,
                    decay = true,
                    grenade_ability = true,
                    stack_buff = nil,
                    stacks = 0,
                    progress = 0,
                    timed = replenish_grenade,
                    replenish = replenish_grenade,
                    replenish_buff = replenish_grenade and "veteran_grenade_replenishment" or nil,
                    damage_per_stack = nil,
                    damage_boost = nil
                }
            end
        end
	end

	-- TODO: Fix grenade charge bars not being empty
	if self._archetype_name == "ogryn" then
		local ogryn_armour = player_talents.ogryn_carapace_armor
		if is_keystone_bar and ogryn_armour then
			--mod:notify("ARMOUR EQUIPPED")
			local feel_no_pain = {
				display_name = mod.text_options["text_option_armour"],
				max_stacks = fmt_max(talents, "ogryn_carapace_armor", "stacks", 10),
				max_duration = 6,
				decay = true,
				grenade_ability = false,
				stack_buff = "ogryn_carapace_armor_child",
				stacks = 0,
				progress = 0,
				timed = true,
				replenish = true,
				replenish_buff = "ogryn_carapace_armor_parent",
				damage_per_stack = 0.025,
				damage_boost = resource_info_template.damage_boost
			}
			resource_info = table.clone(feel_no_pain)
		end

		local heavy_hitter_equipped = player_talents.ogryn_passive_heavy_hitter
		if is_keystone_bar and heavy_hitter_equipped then
			--mod:notify("HEAVY HITTER EQUIPPED")
			local heavy_hitter = {
				display_name = mod.text_options["text_option_heavy_hitter"],
				max_stacks = fmt_max(talents, "ogryn_passive_heavy_hitter", "stacks", 8),
				max_duration = 7.5,
				decay = true,
				grenade_ability = false,
				stack_buff = "ogryn_heavy_hitter_damage_effect",
				stacks = 0,
				progress = 0,
				timed = true,
				replenish = false,
				replenish_buff = nil,
				damage_per_stack = 0.03, -- melee damage per stack
				damage_boost = resource_info_template.damage_boost
			}
			resource_info = table.clone(heavy_hitter)
		end

		local leadbelcher_equipped = player_talents.ogryn_leadbelcher_no_ammo_chance
		if is_keystone_bar and leadbelcher_equipped then
			--mod:notify("LEADBELCHER EQUIPPED")
			local leadbelcher = {
				display_name = mod.text_options["text_option_leadbelcher"],
				max_stacks = fmt_max(talents, "ogryn_leadbelcher_no_ammo_chance", "stacks", 10),
				max_duration = 10,
				decay = true,
				grenade_ability = false,
				stack_buff = "ogryn_blo_stacking_buff",
				stacks = 0,
				progress = 0,
				timed = true,
				replenish = false,
				replenish_buff = nil,
				damage_per_stack = nil,
				damage_boost = nil
			}
			resource_info = table.clone(leadbelcher)
		end

		if is_blitz_bar then
			-- 1.13: ogryn_grenade_box is a slot-filling base talent; the cluster upgrade
			-- (ogryn_box_explodes) carries its own grenade ability and replaces it in
			-- profile.talents, so accept either. Max charges come from the live ability below.
			local box = player_talents.ogryn_grenade_box or player_talents.ogryn_box_explodes
			if box then
				--mod:notify("BOX EQUIPPED")
				local box_grenade = {
					display_name = mod.text_options["text_option_box"],
					max_stacks = talents.ogryn_grenade_box.player_ability.ability.max_charges, --2,
					max_duration = nil,
					decay = true,
					grenade_ability = true,
					stack_buff = nil,
					stacks = 0,
					progress = 0,
					timed = false,
					replenish = false,
					replenish_buff = nil,
					damage_per_stack = nil,
					damage_boost = nil
				}
				resource_info = table.clone(box_grenade)
			end

			-- Checked after Box so Big Friendly Rock wins if a profile somehow has both nodes set
			local rock = player_talents.ogryn_grenade_friend_rock
			if rock then
				--mod:notify("ROCK EQUIPPED")
				local rock_grenade = {
					display_name = mod.text_options["text_option_rock"],
					max_stacks = talents.ogryn_grenade_friend_rock.player_ability.ability.max_charges,
					max_duration = talents.ogryn_grenade_friend_rock.format_values.recharge.value,
					decay = true,
					grenade_ability = true,
					stack_buff = nil,
					stacks = 0,
					progress = 0,
					timed = true,
					replenish = true,
					replenish_buff = "ogryn_friend_grenade_replenishment",
					damage_per_stack = nil,
					damage_boost = nil
				}
				resource_info = table.clone(rock_grenade)
			end

			local frag = player_talents.ogryn_grenade_frag
			if frag then
				--mod:notify("NUKE EQUIPPED")
				local frag_grenade = {
					display_name = mod.text_options["text_option_nuke"],
					max_stacks = talents.ogryn_grenade_frag.player_ability.ability.max_charges, --1,
					max_duration = nil,
					decay = true,
					grenade_ability = true,
					stack_buff = nil,
					stacks = 0,
					progress = 0,
					timed = false,
					replenish = false,
					replenish_buff = nil,
					damage_per_stack = nil,
					damage_boost = nil
				}
				resource_info = table.clone(frag_grenade)
			end
		end
	end

	-- Arbitrator
	if self._archetype_name == "adamant" then
		if is_keystone_bar then
			local forceful_equipped = player_talents.adamant_forceful
			if forceful_equipped then
				--mod:notify("FORCEFUL EQUIPPED")
				local forceful = {
					display_name = mod.text_options["text_option_forceful"],
					max_stacks = fmt_max(talents, "adamant_forceful", "stacks", 10),
					max_duration = 5, -- talent_settings.forceful.stack_duration
					decay = true,
					grenade_ability = false,
					stack_buff = "adamant_forceful_stacks",
					stacks = 0,
					progress = 0,
					timed = true,
					replenish = false,
					replenish_buff = nil,
					damage_per_stack = nil,
					damage_boost = nil
				}
				resource_info = table.clone(forceful)
			end

			local terminus_equipped = player_talents.adamant_terminus_warrant
			if terminus_equipped then
				--mod:notify("TERMINUS WARRANT EQUIPPED")
				local more_stacks = picked(player_talents, "adamant_terminus_warrant_improved")
				local terminus = {
					display_name = mod.text_options["text_option_terminus_warrant"],
					max_stacks = more_stacks and fmt_max(talents, "adamant_terminus_warrant_improved", "melee_stacks", 30) or fmt_max(talents, "adamant_terminus_warrant", "max_stacks", 20),
					max_duration = nil,
					decay = true,
					grenade_ability = false,
					stack_buff = "adamant_terminus_warrant_melee",
					stack_buff_2 = "adamant_terminus_warrant_ranged",
					stacks = 0,
					progress = 0,
					timed = false,
					replenish = false,
					replenish_buff = nil,
					damage_per_stack = nil,
					damage_boost = nil
				}
				resource_info = table.clone(terminus)
			end

			-- Base Execution Order marks targets (nothing stack-based to show);
			-- only the Persistent Anger / permastack modifier gives a trackable stack count
			local execution_permastack_equipped = player_talents.adamant_execution_order_permastack
			if execution_permastack_equipped then
				--mod:notify("EXECUTION ORDER (PERMASTACK) EQUIPPED")
				local execution_order = {
					display_name = mod.text_options["text_option_execution_order"],
					max_stacks = fmt_max(talents, "adamant_execution_order_permastack", "max_stacks", 30),
					max_duration = nil,
					decay = false,
					grenade_ability = false,
					stack_buff = "adamant_execution_order_permastack",
					stacks = 0,
					progress = 0,
					timed = false,
					replenish = false,
					replenish_buff = nil,
					damage_per_stack = nil,
					damage_boost = nil
				}
				resource_info = table.clone(execution_order)
			end
		end

		-- Dog shock explosion
		local whistle = player_talents.adamant_whistle
		local mine = player_talents.adamant_shock_mine
		local impact = player_talents.adamant_grenade_improved or player_talents.adamant_grenade

		local grenade = (whistle	and talents.adamant_whistle) or
						(mine		and talents.adamant_shock_mine) or
						(impact		and (talents.adamant_grenade_improved or talents.adamant_grenade))

		if is_blitz_bar and grenade then
			local grenade_ability = grenade.player_ability.ability
			-- Shock mine replenishes naturally. Lone Wolf "keystone" gives grenade regen to all
			local replenish_grenade = (picked(player_talents, "adamant_whistle")) or (picked(player_talents, "adamant_disable_companion"))
			local grenades_to_add = 0
			local replenish_time = 0
			local replenish_buff_logic = nil -- AND will accept any string, so I need this if/else up here to choose the correct replenish buff to check. otherwise it will always take the first one
			if player_talents.adamant_disable_companion then
				grenades_to_add = talents.adamant_disable_companion.format_values.charges.value
				replenish_time = talents.adamant_disable_companion.format_values.time.value
				replenish_buff_logic = replenish_grenade and "adamant_grenade_replenishment"
			elseif whistle then
				replenish_time = talents.adamant_whistle.format_values.cooldown.value
				replenish_buff_logic = replenish_grenade and "adamant_whistle_replenishment"
			end

			local adamant_grenade = {
				display_name =	(whistle and 	mod.text_options["text_option_whistle"]) or
								(mine and 		mod.text_options["text_option_mine"]) or
												mod.text_options["text_option_adamant_grenade"],
				max_stacks = grenade_ability.max_charges + grenades_to_add,
				max_duration = (replenish_grenade and replenish_time) or nil,
				decay = true,
				grenade_ability = true,
				stack_buff = nil,
				stacks = 0,
				progress = 0,
				timed = replenish_grenade,
				replenish = replenish_grenade,
				replenish_buff = replenish_buff_logic or nil,
				damage_per_stack = nil,
				damage_boost = nil
			}
			resource_info = table.clone(adamant_grenade)
		end
	end

	-- Hive Scum
	if self._archetype_name == "broker" then
		if is_keystone_bar then
			local adrenaline_equipped = player_talents.broker_keystone_adrenaline_junkie
			if adrenaline_equipped then
				--mod:notify("ADRENALINE JUNKIE EQUIPPED")
				local adrenaline = {
					display_name = mod.text_options["text_option_adrenaline_junkie"],
					max_stacks = fmt_max(talents, "broker_keystone_adrenaline_junkie", "max_stacks", 30),
					max_duration = 2,
					decay = true,
					grenade_ability = false,
					stack_buff = "broker_keystone_adrenaline_junkie_stack",
					stacks = 0,
					progress = 0,
					timed = true,
					replenish = false,
					replenish_buff = nil,
					damage_per_stack = nil,
					damage_boost = nil
				}
				resource_info = table.clone(adrenaline)
			end

			local chemical_equipped = player_talents.broker_keystone_chemical_dependency
			if chemical_equipped then
				--mod:notify("CHEMICAL DEPENDENCY EQUIPPED")
				local extra_stacks = talent_extension and talent_extension:has_special_rule("broker_keystone_chemical_dependency_sub_3_duration")
				local chemical = {
					display_name = mod.text_options["text_option_chemical_dependency"],
					max_stacks = extra_stacks and 4 or fmt_max(talents, "broker_keystone_chemical_dependency", "max_stacks", 3),
					max_duration = extra_stacks and 60 or 90,
					decay = true,
					grenade_ability = false,
					stack_buff = "broker_keystone_chemical_dependency_stack",
					stacks = 0,
					progress = 0,
					timed = true,
					replenish = false,
					replenish_buff = nil,
					damage_per_stack = nil,
					damage_boost = nil
				}
				resource_info = table.clone(chemical)
			end

			local vultures_equipped = player_talents.broker_keystone_vultures_mark_on_kill
			if vultures_equipped then
				--mod:notify("VULTURES MARK EQUIPPED")
				local increased_duration = talent_extension and talent_extension:has_special_rule("broker_keystone_vultures_mark_increased_duration")
				local vultures = {
					display_name = mod.text_options["text_option_vultures_mark"],
					max_stacks = fmt_max(talents, "broker_keystone_vultures_mark_on_kill", "max_stacks", 3),
					max_duration = increased_duration and 12 or 8,
					decay = true,
					grenade_ability = false,
					stack_buff = "vultures_mark", -- player-side buff (shares its name with the enemy mark)
					stacks = 0,
					progress = 0,
					timed = true,
					replenish = false,
					replenish_buff = nil,
					damage_per_stack = nil,
					damage_boost = nil
				}
				resource_info = table.clone(vultures)
			end
		end

		local blinder = player_talents.broker_blitz_flash_grenade_improved or player_talents.broker_blitz_flash_grenade
		local bazooka = player_talents.broker_blitz_missile_launcher
		local chem_grenade = player_talents.broker_blitz_tox_grenade

		local grenade = (blinder		and (
											(player_talents.broker_blitz_flash_grenade_improved and talents.broker_blitz_flash_grenade_improved) or 
											(player_talents.broker_blitz_flash_grenade and talents.broker_blitz_flash_grenade)
										)) or
						(bazooka		and talents.broker_blitz_missile_launcher) or
						(chem_grenade	and talents.broker_blitz_tox_grenade)

		if is_blitz_bar and grenade then
			local grenade_ability = grenade.player_ability.ability
			local replenish_grenade = blinder
			local replenish_buff_logic = replenish_grenade and "broker_passive_blitz_charge_on_kill"
			-- blinder max stacks is always internally +1
			-- max charges is the correct value
			-- removing the +blitz section doesnt change anything
			-- this is a stupid solution
			local broker_grenade = {
				display_name =	(chem_grenade and 	mod.text_options["text_option_chem_grenade"]) or
								(bazooka and 	mod.text_options["text_option_missile_launcher"]) or
												mod.text_options["text_option_blinder"],
				max_stacks = grenade_ability.max_charges + talent_tier(player_talents, "broker_passive_increased_blitz_ammo"),
				max_duration = nil,
				decay = true,
				grenade_ability = true,
				stack_buff = nil,
				stacks = 0,
				progress = 0,
				timed = false,
				replenish = replenish_grenade,
				replenish_buff = replenish_buff_logic or nil,
				damage_per_stack = nil,
				damage_boost = nil
			}
			resource_info = table.clone(broker_grenade)
		end
	end

	-- Skitarii
	if self._archetype_name == "cryptic" then
		if is_keystone_bar then
			-- Power Generation (the "redline" line): a short-lived stacking buff - 4 stacks, 12s,
			-- refreshed on each new stack. The Capacitance upgrade raises the cap to 5.
			local redline_equipped = player_talents.cryptic_redline
			if redline_equipped then
				--mod:notify("POWER GENERATION EQUIPPED")
				local redline_extra = picked(player_talents, "cryptic_redline_extra_max_stacks")
				local redline = {
					display_name = mod.text_options["text_option_power_gen"],
					max_stacks = fmt_max(talents, "cryptic_redline", "max_stacks", 4) + (redline_extra and 1 or 0),
					max_duration = 12,
					decay = true,
					grenade_ability = false,
					stack_buff = "cryptic_redline_stack",
					stacks = 0,
					progress = 0,
					timed = true,
					replenish = false,
					replenish_buff = nil,
					damage_per_stack = nil,
					damage_boost = nil
				}
				resource_info = table.clone(redline)
			end

			-- Overload keystone: the headline resource - permanent stacks (up to 30) spent by the
			-- keystone's discharge. Checked after redline so it wins if a build has both.
			local overload_equipped = player_talents.cryptic_overload_keystone
			if overload_equipped then
				--mod:notify("OVERLOAD EQUIPPED")
				local overload = {
					display_name = mod.text_options["text_option_overload"],
					max_stacks = fmt_max(talents, "cryptic_overload_keystone", "max_stacks", 30),
					max_duration = nil,
					decay = true,
					grenade_ability = false,
					stack_buff = "cryptic_overload_keystone_stack",
					stacks = 0,
					progress = 0,
					timed = false,
					replenish = false,
					replenish_buff = nil,
					damage_per_stack = nil,
					damage_boost = nil
				}
				resource_info = table.clone(overload)
			end

			-- Flensing Protocols (internal codename "dissector"): a melee-route keystone that STARTS
			-- at full stacks and bleeds one per hit taken (once/sec), refunded by elite/special kills
			-- and - with the Chordclaw upgrade - the combat ability. Its stack buff carries a permanent
			-- baseline instance, so the raw stack_count is one higher than the shown count (the -1 is
			-- applied in update(), same as Ogryn carapace). 6 stacks base, +2 with the Augmetics node.
			local dissector_equipped = player_talents.cryptic_dissector
			if dissector_equipped then
				--mod:notify("FLENSING PROTOCOLS EQUIPPED")
				local dissector_extra = picked(player_talents, "cryptic_dissector_max_stacks")
				local dissector = {
					display_name = mod.text_options["text_option_flensing"],
					max_stacks = fmt_max(talents, "cryptic_dissector", "max_stacks", 6) + (dissector_extra and 2 or 0),
					max_duration = nil,
					decay = true,
					grenade_ability = false,
					stack_buff = "cryptic_dissector_stack",
					stacks = 0,
					progress = 0,
					timed = false,
					replenish = false,
					replenish_buff = nil,
					damage_per_stack = nil,
					damage_boost = nil
				}
				resource_info = table.clone(dissector)
			end
		end

		if is_blitz_bar then
			-- All blitz options sit in the grenade_ability slot; the live charge count is read from
			-- the ability system in update(), so the template max_charges here is only a starting value.
			-- (The node `name` field on these is placeholder text in the source - key off the node id.)

			-- Servo skull orders became a real grenade_ability with per-charge counts in the
			-- companion rework (cryptic_servo_skull_order, max_charges 3). The Medicae/Purgator
			-- upgrade nodes carry the 3-charge ability; the bare base node is a single charge
			-- gated by a cooldown that pauses while an order is running - still readable live,
			-- it just presents as a 1-segment bar. Checked first so Arc/Force Field win below
			-- if a profile somehow has those set too.
			-- 1.13: the skull order is a slot-filling BASE talent (base_talents, target_slot =
			-- slot_grenade_ability) and no longer appears in profile.talents, so don't require it
			-- there - it's the Skitarii's default blitz. Arc Grenade / Force Field override below.
			local skull_node = talents.cryptic_servo_skull_order
			if skull_node then
				-- The 3-charge ability hangs off whichever upgrade node is selected;
				-- the bare base node carries the 1-charge cooldown variant.
				local upgrade_node = (player_talents.cryptic_servo_skull_inject_ally and talents.cryptic_servo_skull_inject_ally)
					or (player_talents.cryptic_flamethrower and talents.cryptic_flamethrower)
				local upgraded = upgrade_node ~= nil
				local ability_node = upgrade_node or skull_node
				local skull_ability = ability_node.player_ability and ability_node.player_ability.ability
				local servo_skull = {
					display_name = mod.text_options["text_option_servo_skull"],
					max_stacks = (skull_ability and skull_ability.max_charges) or (upgraded and 3 or 1),
					max_duration = nil,
					decay = true,
					grenade_ability = true,
					-- Skull orders recharge on their own (unlike thrown grenades), so an empty
					-- bar is a meaningful state: keep it on screen and let it read EMPTY.
					show_when_empty = true,
					stack_buff = nil,
					stacks = 0,
					progress = 0,
					timed = false,
					replenish = false,
					replenish_buff = nil,
					damage_per_stack = nil,
					damage_boost = nil
				}
				resource_info = table.clone(servo_skull)
			end

			local arc_node = talents.cryptic_grenade_ability_arc_grenade
			if player_talents.cryptic_grenade_ability_arc_grenade and arc_node then
				--mod:notify("ARC GRENADE EQUIPPED")
				local arc_ability = arc_node.player_ability and arc_node.player_ability.ability
				local arc_grenade = {
					display_name = mod.text_options["text_option_arc_grenade"],
					max_stacks = (arc_ability and arc_ability.max_charges) or 3,
					max_duration = nil,
					decay = true,
					grenade_ability = true,
					stack_buff = nil,
					stacks = 0,
					progress = 0,
					timed = false,
					replenish = false,
					replenish_buff = nil,
					damage_per_stack = nil,
					damage_boost = nil
				}
				resource_info = table.clone(arc_grenade)
			end

			-- Checked after Arc so Force Field wins if a profile somehow has both nodes set
			local field_node = talents.cryptic_grenade_ability_force_field
			if player_talents.cryptic_grenade_ability_force_field and field_node then
				--mod:notify("FORCE FIELD EQUIPPED")
				local field_ability = field_node.player_ability and field_node.player_ability.ability
				local force_field = {
					display_name = mod.text_options["text_option_force_field"],
					max_stacks = (field_ability and field_ability.max_charges) or 3,
					max_duration = nil,
					decay = true,
					grenade_ability = true,
					stack_buff = nil,
					stacks = 0,
					progress = 0,
					timed = false,
					replenish = false,
					replenish_buff = nil,
					damage_per_stack = nil,
					damage_boost = nil
				}
				resource_info = table.clone(force_field)
			end
		end
	end

	self._resource_info = resource_info

	-- Nothing of this kind equipped (e.g. no keystone on this build): hide this bar.
	if resource_info == nil then
		self._enabled = false
		return
	end

	--mod:echo("> RESOURCE INFO")
	--mod:echo("max_stacks: " .. (resource_info.max_stacks or "[x]"))
	--mod:echo("max_duration: " .. (resource_info.max_duration or "[x]"))
	--mod:echo("decay: " .. (resource_info.decay and (resource_info.decay and "true" or "false") or "[x]"))
	--mod:echo("stack_buff: " .. (resource_info.stack_buff or "[x]"))
	--mod:echo("timed: " .. (resource_info.timed and (resource_info.timed and "true" or "false") or "[x]"))
	--mod:echo("replenish: " .. (resource_info.replenish and (resource_info.replenish and "true" or "false") or "[x]"))
	--mod:echo("replenish_buff: " .. (resource_info.replenish_buff or "[x]"))
	--mod:echo("damage_per_stack: " .. (resource_info.damage_per_stack or "[x]"))
	--mod:echo("damage_boost: " .. (resource_info.damage_boost  and "<Function>" or "[x]"))
	--mod:echo("< RESOURCE INFO")

	local gauge_widget = self._widgets_by_name.gauge
	if gauge_widget then
		gauge_widget.content.name_text = Utf8.upper(mod:localize(resource_info.display_name or "text_option_blitz"))
	end
end

HudElementKbb.destroy = function (self, ui_renderer)
	-- The shield widget is created via _create_widget (registered by name only),
	-- so the base destroy loop over self._widgets never releases it - do it here.
	if ui_renderer and self._shield_widget then
		UIWidget.destroy(ui_renderer, self._shield_widget)

		self._shield_widget = nil
	end

	-- Forward ui_renderer so HudElementBase releases all gauge widgets.
	-- (The original mod dropped this argument, leaking renderer references and
	-- causing "Trying to unload resource that's used elsewhere" engine crashes.)
	HudElementKbb.super.destroy(self, ui_renderer)
end

HudElementKbb._add_shield = function (self)
	self._shields[#self._shields + 1] = {}
end

HudElementKbb._remove_shield = function (self)
	self._shields[#self._shields] = nil
end

HudElementKbb._is_resource_buff = function (self, buff)
	return	self._archetype_name == "psyker" and (buff == "psyker_biomancer_souls" or buff == "psyker_biomancer_souls_increased_max_stacks")	or
			self._veteran_replenish and (buff == "veteran_ranger_grenade_replenishment")														or
			self._zealot_martyrdom and (buff == "zealot_maniac_martyrdom_base")
end

HudElementKbb.update = function (self, dt, t, ui_renderer, render_settings, input_service)
	HudElementKbb.super.update(self, dt, t, ui_renderer, render_settings, input_service)
	if not self._enabled then return end

	local resource_info = self._resource_info
	if not resource_info then return end

    local widget = self._widgets_by_name.gauge
    if not widget then return end

	local parent = self._parent
	local player_extensions = parent:player_extensions()

	if player_extensions then
		local buff_extension = player_extensions.buff
		if buff_extension then
			local found_buff = false
			local buffs = buff_extension:buffs()
			for i = 1, #buffs do
				local buff = buffs[i]
				local buff_name = buff:template_name()

				if buff_name == resource_info.replenish_buff then
					resource_info.progress = buff:duration_progress()
					found_buff = true
				end


				if buff_name == resource_info.stack_buff or (resource_info.stack_buff_2 and buff_name == resource_info.stack_buff_2) then
					local stack_count = buff:stack_count()

					if resource_info.use_visual_stacks then stack_count = buff:visual_stack_count() end
					if resource_info.stack_buff == "ogryn_carapace_armor_child" then stack_count = stack_count - 1 end
					-- Flensing Protocols' stack buff keeps a permanent baseline instance, so its raw
					-- stack_count reads one higher than the count the game shows (same as carapace).
					if resource_info.stack_buff == "cryptic_dissector_stack"   then stack_count = stack_count - 1 end
					if resource_info.stack_buff == "zealot_martyrdom_base"		then stack_count = buff:visual_stack_count() end
					if resource_info.stack_buff == "zealot_quickness_passive"	then stack_count = buff:visual_stack_count() end
					if resource_info.stack_buff == "zealot_fanatic_rage"		then stack_count = buff:visual_stack_count()
						if stack_count == 1 then stack_count = 0 end
					end

					-- Martyrdom: the segment cap (max_wounds-1) is captured once at HUD-init and can be
					-- stale (built before wounds/corruption settled), intermittently capping the count
					-- too low (e.g. 1x with corrupted wounds). Re-derive it live and floor at the real
					-- buff stacks. SCOPED to Martyrdom on purpose: a blanket floor breaks buffs whose
					-- internal stack_count over-reports and is meant to be clamped by max_stacks - e.g.
					-- Psyker Warp Charges, where psyker_souls:stack_count() reads ~17 but the real cap
					-- is 4/6, so the math.min below must stay authoritative for everything else.
					if resource_info.stack_buff == "zealot_martyrdom_base" then
						local unit = self._player and self._player.player_unit
						local health_ext = unit and ScriptUnit.has_extension(unit, "health_system")
						local live_max = health_ext and (health_ext:max_wounds() - 1) or 0
						resource_info.max_stacks = math.max(resource_info.max_stacks or 0, live_max, stack_count)
					end

					local capped_stacks = math.min(stack_count, resource_info.max_stacks)

					-- With two stack buffs (e.g. Weapons Specialist melee/ranged), show the higher count
					if not found_buff or capped_stacks > resource_info.stacks then
						resource_info.stacks = capped_stacks

						if not resource_info.replenish then
							resource_info.progress = buff:duration_progress()
						end
					end

					found_buff = true
				end
			end

			if not found_buff then
				resource_info.progress = nil
				resource_info.stacks = 0
			end
		end

		if resource_info.grenade_ability then
			local ability_extension = player_extensions.ability
			if ability_extension and ability_extension:ability_is_equipped("grenade_ability") then
				resource_info.stacks = ability_extension:remaining_ability_charges("grenade_ability")

				-- Read the max straight from the ability system (not the static talent template):
				-- reflects balance changes (bazooka nerf), charge talents, AND mission modifiers like
				-- the Maelstrom "enhanced blitz" circumstance. Floor at the current charge count so an
				-- overflow beyond the computed max still gets enough segments.
				local live_max = ability_extension:max_ability_charges("grenade_ability")
				if live_max and live_max > 0 then
					resource_info.max_stacks = math.max(live_max, resource_info.stacks or 0)
				end
			end

			if not resource_info.replenish then
				resource_info.progress = nil
			end
		end

        if resource_info.talent_resource then
            resource_info.stacks = resource_info.talent_resource.current_resource
            resource_info.progress = 0
        end

		-- Cooldown-style resources (e.g. Psyker Kinetic Flayer): the cooldown_buff is a persistent
		-- passive buff whose duration_progress encodes the cooldown - 0 just after a proc, climbing
		-- to 1 when ready again (it idles at 1 between procs). progress drives the segment filling
		-- back up; stacks flips to full only once ready, so the readout can show ready vs recharging.
		if resource_info.cooldown_buff and buff_extension then
			local prog = 1 -- if the buff isn't present, treat as ready
			local buffs = buff_extension:buffs()
			for i = 1, #buffs do
				if buffs[i]:template_name() == resource_info.cooldown_buff then
					prog = buffs[i]:duration_progress() or 1
					break
				end
			end
			resource_info.progress = prog
			resource_info.stacks = (prog >= 0.999) and resource_info.max_stacks or 0
		end
	end

    self:_update_shield_amount()

	if mod:get("show_gauge") then
		widget.content.visible = true
		-- "Always show" forces full opacity; set it explicitly instead of leaving _alpha_multiplier
		-- unset (a nil alpha_multiplier is fragile in the renderer and skips the fade bookkeeping).
		self._alpha_multiplier = 1
	else
		self:_update_visibility(dt)
	end
end

-- TODO: need to trigger when talents change or exit inventory
HudElementKbb._resize_shield = function (self)
	local resource_info = self._resource_info
	local shield_amount = resource_info.max_stacks or 0
	local bar_size = HudElementKbbSettings.bar_size
	local segment_spacing = HudElementKbbSettings.spacing
	local total_segment_spacing = segment_spacing * math.max(shield_amount - 1, 0)
	local total_bar_length = bar_size[1] - total_segment_spacing

	self._shield_width = math.round(shield_amount > 0 and total_bar_length / shield_amount or total_bar_length)
	local shield_height = 9

	-- Each bar has its own orientation setting; fall back to the old global one, then vertical
	local orientation = mod:get(self._bar_kind .. "_gauge_orientation")
		or mod:get("gauge_orientation")
		or mod.orientation_options["orientation_option_vertical"]

	local horizontal =	orientation == mod.orientation_options["orientation_option_horizontal"] or
						orientation == mod.orientation_options["orientation_option_horizontal_flipped"]
	self._horizontal = horizontal

	local flipped = orientation == mod.orientation_options["orientation_option_horizontal_flipped"] or
					orientation == mod.orientation_options["orientation_option_vertical_flipped"]
	self._flipped = flipped

	local width  = horizontal and self._shield_width or shield_height
	local height = horizontal and shield_height or self._shield_width

	self:_set_scenegraph_size("shield", width, height)

	local widget = self._widgets_by_name.gauge
	if not widget then return end

	local gauge_style		= widget.style
	local value_text_style	= gauge_style.value_text
	local name_text_style	= gauge_style.name_text
	local warning_style		= gauge_style.warning

	local styles = {
		orientation_option_horizontal = {
			value_horizontal_alignment		= "right",
			value_text_horizontal_alignment = "right",
			value_offset = {
				0,
				10,
				3
			},
			name_horizontal_alignment		= "left",
			name_text_horizontal_alignment	= "left",
			name_offset = {
				0,
				10,
				3
			},
			angle = 0
		},
		orientation_option_horizontal_flipped = {
			value_horizontal_alignment		= "right",
			value_text_horizontal_alignment = "right",
			value_offset = {
				0,
				-30,
				3
			},
			name_horizontal_alignment		= "left",
			name_text_horizontal_alignment	= "left",
			name_offset = {
				0,
				-30,
				3
			},
			angle = math.pi
		},
		orientation_option_vertical = {
			value_horizontal_alignment = "right",
			value_text_horizontal_alignment = "right",
			value_offset = {
				-118,
				-86,
				3
			},
			name_horizontal_alignment =	"right",
			name_text_horizontal_alignment = "right",
			name_offset = {
				-118,
				-104,
				3
			},
			angle = (math.pi * 3) / 2
		},
		orientation_option_vertical_flipped = {
			value_horizontal_alignment = "left",
			value_text_horizontal_alignment = "left",
			value_offset = {
				118,
				-86,
				3
			},
			name_horizontal_alignment =	"left",
			name_text_horizontal_alignment = "left",
			name_offset = {
				118,
				-104,
				3
			},
			angle = math.pi / 2
		}
	}

	value_text_style.horizontal_alignment = styles[orientation].value_horizontal_alignment
	value_text_style.text_horizontal_alignment = styles[orientation].value_text_horizontal_alignment
	value_text_style.offset = styles[orientation].value_offset

	name_text_style.horizontal_alignment = styles[orientation].name_horizontal_alignment
	name_text_style.text_horizontal_alignment = styles[orientation].name_text_horizontal_alignment
	name_text_style.offset = styles[orientation].name_offset

	warning_style.angle = styles[orientation].angle
end

HudElementKbb._update_shield_amount = function (self)
	local resource_info = self._resource_info
	local shield_amount = resource_info.max_stacks or 0
	if shield_amount ~= self._shield_amount then
		local amount_difference = (self._shield_amount or 0) - shield_amount
		self._shield_amount = shield_amount

		self:_resize_shield()

		local add_shields = amount_difference < 0

		for i = 1, math.abs(amount_difference) do
			if add_shields then
				self:_add_shield()
			else
				self:_remove_shield()
			end
		end
	end
end

HudElementKbb._update_visibility = function (self, dt)
	local resource_info = self._resource_info
	-- Keystone resources are build-up gauges (Power Generation, Martyrdom, Souls, ...): keep the
	-- empty bar on screen from mission start like a vanilla resource bar, instead of hiding it until
	-- the first stack lands. Grenade/blitz bars still fade out when no charges remain (they're just
	-- clutter while the ability is on cooldown).
	local draw = resource_info.stacks > 0 or resource_info.replenish or resource_info.show_when_empty or not resource_info.grenade_ability

	local alpha_speed = 1 --3
	local alpha_multiplier = self._alpha_multiplier or 0

	if draw then
		alpha_multiplier = math.min(alpha_multiplier + dt * alpha_speed, 1)
	else
		alpha_multiplier = math.max(alpha_multiplier - dt * alpha_speed, 0)
	end

	self._alpha_multiplier = alpha_multiplier
end

HudElementKbb._draw_widgets = function (self, dt, t, input_service, ui_renderer, render_settings)
	if not self._enabled or mod._is_in_hub() or local_player_dead() then return end

	if self._alpha_multiplier ~= 0 then
		local previous_alpha_multiplier = render_settings.alpha_multiplier
		render_settings.alpha_multiplier = self._alpha_multiplier

		HudElementKbb.super._draw_widgets(self, dt, t, input_service, ui_renderer, render_settings)

		local gauge_widget = self._widgets_by_name.gauge
		gauge_widget.content.value_text = self:_get_value_text()

		self:_draw_shields(dt, t, ui_renderer)

		render_settings.alpha_multiplier = previous_alpha_multiplier
	end
end
local function y_offset(resource_info)
	local Y_OFFSETS = {}
	Y_OFFSETS[30]	= 100.5
	Y_OFFSETS[25]	= 96
	Y_OFFSETS[20]	= 98
	Y_OFFSETS[15]	= 107
	Y_OFFSETS[12]	= 106.5
	Y_OFFSETS[11]	= 107
	Y_OFFSETS[10]	= 108
	Y_OFFSETS[9]	= 114.5
	Y_OFFSETS[8]	= 118
	Y_OFFSETS[7]	= 120.5
	Y_OFFSETS[6]	= 123.5
	Y_OFFSETS[5]	= 131
	Y_OFFSETS[4]	= 140.5
	Y_OFFSETS[3]	= 158
	Y_OFFSETS[2]	= 192
	Y_OFFSETS[1]	= 294
	return Y_OFFSETS[resource_info.max_stacks] or 0
end

HudElementKbb._get_value_text = function (self)
	local resource_info = self._resource_info
	if not resource_info then return "" end

	local format = ""
	local value = nil

	-- Per-resource override first, class setting second. resource_info.display_name is the
	-- resource's own text_options key (e.g. "text_option_assail"), so the override follows the
	-- RESOURCE rather than the class - a Psyker can keep Brain Burst on a cooldown readout and
	-- Assail on stacks+cooldown at the same time, and swapping build changes nothing.
	local value_option
	local display_name = resource_info.display_name

	if display_name then
		local override = mod:get("value_override_" .. display_name)
		if override and override ~= mod.value_override_options["inherit"] then
			value_option = override
		end
	end

	value_option = value_option or mod:get(self._value_setting_id)
	if value_option == mod.value_options["none"] then return "" end

	local progress = resource_info.progress
	local max_duration = resource_info.max_duration
	local stacks = resource_info.stacks
	local max_stacks = resource_info.max_stacks

	-- Cooldown-style resources (Kinetic Flayer): show a clear "READY" instead of idling at 0s / 0x.
	-- While recharging, fall through to the player's chosen value (Time (s) gives a nice countdown).
	if resource_info.cooldown_buff and (stacks or 0) >= (max_stacks or 1) then
		return mod:localize("ready")
	end

	if value_option == mod.value_options["value_option_damage"] and resource_info.damage_boost then
		format = "%." .. (mod:get("value_decimals") and "1" or "0") .. "f%%"
		value = resource_info:damage_boost() * 100
	elseif value_option == mod.value_options["value_option_stacks"] and stacks then
		format = "%.0fx"
		value = resource_info.stacks
	elseif value_option == mod.value_options["value_option_time_percent"] and resource_info.timed and progress then
		format = "%." .. (mod:get("value_decimals") and "1" or "0") .. "f%%"
		value = progress * 100
	elseif value_option == mod.value_options["value_option_time_seconds"] and resource_info.timed and progress and max_duration then
		format = "%." .. (mod:get("value_decimals") and "1" or "0") .. "fs"
		value = progress * max_duration
		if resource_info.replenish then
			value = max_duration - value -- countdown for refill
		end
	end

	-- Stacks + time: the two readouts people actually want together (Assail's charges and
	-- its recharge, Warp Siphon's stacks and their duration). Falls back to whichever half
	-- is available, so a resource with no timer still shows its stacks and vice versa.
	if value_option == mod.value_options["value_option_stacks_and_time"] then
		local decimals = mod:get("value_decimals") and "1" or "0"
		local parts = {}

		if stacks then
			parts[#parts + 1] = string.format("%.0fx", stacks)
		end

		if resource_info.timed and progress and max_duration then
			local seconds = progress * max_duration
			if resource_info.replenish then
				seconds = max_duration - seconds
			end
			parts[#parts + 1] = string.format("%." .. decimals .. "fs", seconds)
		elseif resource_info.timed and progress then
			parts[#parts + 1] = string.format("%." .. decimals .. "f%%%%", progress * 100)
		end

		-- Bypass the shared format/value path below: this branch builds its own string.
		format = table.concat(parts, " ")
		value = nil
	end

    -- TODO: grenade_ability -> isKeystone?
	-- Stacks+Time builds its own complete string, and the whole point of it is keeping the
	-- countdown visible at 0 stacks - which is exactly when this block would replace it with
	-- EMPTY. Leave the combined readout alone.
	if mod:get("value_time_full_empty") and value_option ~= mod.value_options["value_option_stacks_and_time"] then
		if (progress == nil and stacks == 0) or (progress == 0 and stacks == 0) then
			-- Grenade bars too: with "Always show" on they sit visible at zero, so the
			-- readout applies to every bar type. (With "Always show" off, grenade bars
			-- are hidden at zero anyway, so the text costs nothing there.)
			format = "{#color(249, 69, 69)}" .. mod:localize("empty")
		elseif (progress == nil and stacks == max_stacks) or (progress == 1 and stacks == max_stacks) then
			format = (resource_info.grenade_ability) and ("{#color(249, 69, 69)}" .. mod:localize("max")) or mod:localize("full")
		end
	end

	local value_text = string.format(format, value)

	return value_text
end

HudElementKbb._draw_shields = function (self, dt, t, ui_renderer)
	local resource_info = self._resource_info
	if not resource_info then return end

	local num_shields = self._shield_amount

    if not num_shields then return end

	if num_shields < 1 then return end

	local widget = self._shield_widget
	local widget_offset = widget.offset
	local shield_width = self._shield_width

	local step_fraction = 1 / num_shields
	local spacing = HudElementKbbSettings.spacing
	local shield_offset
	if self._horizontal then
		shield_offset = (shield_width + spacing) * (num_shields - 1) * 0.5
	else
		shield_offset = y_offset(resource_info)
	end

	local shields = self._shields

	local progress = (resource_info.timed and resource_info.progress) or 0.99

	local souls_progress
	if resource_info.grenade_ability then
		-- Grenade charges are discrete: only ever colour FULL charges, never a partially-shaded
		-- "currently recharging" segment. A half-filled next box reads as an extra grenade at a
		-- glance (e.g. 2 charges + a recharging 3rd looking like 3); the recharge is conveyed by
		-- the Time (s) value text instead. This also keeps non-replenishing grenades exact.
		souls_progress = resource_info.stacks / resource_info.max_stacks
	else
		-- Non-grenade resources (cooldown bars like Kinetic Flayer, stacking buffs) keep the
		-- gradual fill - the top segment fills via progress as the buff/charge builds. The extra
		-- "next segment" only applies to genuinely timed + replenishing resources; otherwise we
		-- fall back to the 0.99 progress sentinel so the top held stack still reads as full.
		local fills_next_segment = resource_info.replenish and resource_info.timed
		local stacks = resource_info.stacks - (fills_next_segment and 0 or 1)
		souls_progress = ( progress + ( stacks ) ) / resource_info.max_stacks
	end

	local decay = resource_info.decay

	for i = num_shields, 1, -1 do
		local shield = shields[i]

		if not shield then return end

		local end_value = i * step_fraction
		local start_value = end_value - step_fraction

		local color_full_name	= mod:get(self._archetype_name .. "_color_full")	or "ui_hud_yellow_super_light"
		local color_empty_name	= mod:get(self._archetype_name .. "_color_empty")	or "ui_hud_yellow_medium"

		local value
		if resource_info.grenade_ability then
			-- Discrete charges: fill EXACTLY the held count via an integer compare. The fractional
			-- souls_progress path below is subject to float error (i*step_fraction vs stacks/max),
			-- which let the partial branch light a phantom "next" segment at 0.99 - reading as an
			-- extra grenade (e.g. 11 filled with 10 knives). Integer compare is exact at every count.
			value = (i <= resource_info.stacks) and 1 or 0
		elseif souls_progress >= end_value	then	value = decay and 1 or progress
		elseif start_value < souls_progress then	value = progress
		else										value = 0
		end

		local color_full	= Color[color_full_name](255, true)
		local color_empty	= Color[color_empty_name](value == 1 and 255 or 100, true)

		local widget_style = widget.style
		local widget_color = widget_style.full.color

		for e = 1, 4 do
			widget_color[e] = math.lerp(color_empty[e], color_full[e], value)
		end

		if  self._horizontal then
			widget_offset[1] = shield_offset
			widget_offset[2] = self._flipped and 2 or 1
		else
			local scenegraph_size = self:scenegraph_size("shield")
			local height = scenegraph_size.y

			widget_offset[1] = 0
			widget_offset[2] = height - shield_offset
		end

		UIWidget.draw(widget, ui_renderer) -- TODO: Add dirty checks for performance

		shield_offset = shield_offset - shield_width - spacing
	end
end

return HudElementKbb
