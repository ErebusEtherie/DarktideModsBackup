local localization = {
    mourningstar_always_run_group={en="Mourningstar Always Run"},
    mourningstar_always_run_enabled={en="Enable Mourningstar Always Run"},
    mourningstar_always_run_enabled_description={en="In the Mourningstar, request native sprint while you control movement, without holding your bound sprint button. Works with Always Run and Mourningstar Auto Run off; does not start forward movement or enable sprint in missions. Uses your current sprint binding and normal movement restrictions. Off by default."},
    startup_group={en="Game Startup"},
    startup_group_description={en="Choose automatic startup login and whether to rejoin a disconnected session without choosing at the reconnect prompt."},
    sprint_key_walks={en="Default sprint key causes walking"},
    sprint_key_walks_description={en="While Always Run or Mourningstar Always Run is active, hold your normal sprint key to move without sprinting; release it to resume automatic sprint. Uses your current sprint binding. Off keeps the usual automatic sprint behavior."},
    always_run_group={en="Always Run"},
    always_run_enabled={en="Always Run"},
    always_run_enabled_description={en="Act like holding the run key while active, in missions and the Mourningstar. You control movement. Normal stamina and action restrictions apply. Off by default."},
    always_run_key={en="Toggle Always Run On / Off"},
    always_run_key_description={en="Switch the Always Run menu setting on or off. Your choice is saved without chat messages. Assign any supported key or mouse button."},
    auto_rejoin_enabled={en="Automatically Rejoin Disconnected Session"},
    auto_rejoin_enabled_description={en="Off by default: leave the native Rejoin Session / Leave choice for you. On automatically chooses Rejoin when the game has confirmed an ongoing session and a valid reconnect ticket, and your character is ready. Independent of Automatically Enter the Mourningstar. Failed or unavailable reconnects remain manual; no repeated automatic retries. Uses the native reconnect action without a key binding."},
    auto_login_enabled={en="Automatically Enter the Mourningstar"},
    auto_login_enabled_description={en="On game startup, automatically continue past the title screen and enter with your last-played character, without opening the character-selection scene. Normal authentication, package and Mourningstar loading still apply. Runs once per launch; switching characters later stays manual. Waits for previous-session status before entering. Missing characters return to the normal menu. Reconnect prompts stay manual unless Automatically Rejoin Disconnected Session is On."},
    weapon_diagnostics_group={en="Weapon Diagnostics (developer only)"},
    weapon_diagnostics_enabled={en="Enable Weapon Diagnostics (developer only)"},
    weapon_diagnostics_enabled_description={en="Record weapon input and action snapshots to the game log while attacking. Limited to one snapshot per second; does not change attacks. Staffs only unless All Weapons is enabled."},
    weapon_diagnostics_all={en="All Weapons (developer only)"},
    weapon_diagnostics_all_description={en="Follow any equipped weapon, including melee, guns, and blitz weapons. Charge, peril, heat, and ammunition are recorded when available. Disable to capture staffs only."},
    autojog_group={en="Mourningstar Auto Run"},
    autojog_enabled={en="Enable Mourningstar Auto Run"},
    autojog_enabled_description={en="Allows the separate Auto Run key in the Mourningstar. Assign a Start / Stop key below; this switch does not start movement."},
    autojog_key={en="Start / Stop Mourningstar Auto Run"},
    autojog_key_description={en="Assign a key, then press it in the Mourningstar to sprint forward or stop. Manual forward/backward movement, interactions and menus stop it. Separate from mission Auto Run."},
    autorun_group={en="Mission Auto Run"},
    autorun_group_description={en="Toggle forward movement with an assignable key."},
    autorun_enabled={en="Enable Auto Run"},
    autorun_enabled_description={en="Allows the Auto Run key to start movement. Does not start automatically."},
    autorun_key={en="Start / Stop Auto Run"},
    autorun_key_description={en="Bind any supported key or mouse button. Press once to move forward, again to stop. Forward/backward input, crouch, dodge, interaction, menus, or becoming disabled also stop it. Mouse turning and strafing remain available."},
    autorun_sprint={en="Sprint While Auto Running"},
    autorun_sprint_description={en="Request normal sprint while Auto Run is active. The game's stamina and action restrictions still apply. Disable for normal forward running."},
	mod_name = { en = "Input Mod v1.7.3" },
	mod_description = { en = "Toggle light swings, hold to repeat single-shot fire, and prioritize weapon specials and combat abilities." },
    auto_swing_key={en="Start / Stop Auto Swing"},
    auto_swing_key_description={en="Silently equip melee and start light swings, or stop them if already active. A canceled or failed switch leaves Auto Swing off. Holding attack allows manual heavy attacks. Blocking pauses auto swing; changing weapons, requesting a blitz, or opening a menu stops it."},
    auto_fire_enabled={en="Enable Auto Shoot"},
    auto_fire_enabled_description={en="Repeat primary-fire presses while holding attack with compatible ranged weapons. Held ranged primary and secondary fire continue through combat-ability use, subject to native action locks and enabled peril/heat protection. Does not increase the weapon's firing rate."},
    auto_fire_key={en="Toggle Auto Shoot"},
    auto_fire_key_description={en="Optional key to toggle Auto Shoot and show its resulting ON/OFF state in your local chat. Off by default; firing still requires holding the attack button when enabled. Ignores menus, chat input and loading; uses your assigned binding."},
    plasma_group={en="Plasma Charged Attacks"},
    plasma_heat_protection={en="Protect charged fire from overheating"},
    plasma_heat_protection_description={en="Fire early near maximum heat when a safe firing window is available. Otherwise cancel charging and wait for heat to fall to 90%%. Uses ordinary inputs; does not alter weapon heat or damage."},
    plasma_group_description={en="Secondary charge-and-fire controls for plasma rifles."},
    plasma_auto_charge={en="Enable Plasma Auto Charge and Fire"},
    plasma_auto_charge_description={en="With Auto Shoot enabled, hold secondary attack to repeatedly charge and fire. Release to stop. Weapon specials remain manual."},
    plasma_charge_percent={en="Fire at Charge"},
    plasma_charge_percent_description={en="Charge target in whole percentages. 100%% waits for full charge; 0%% requests a shot at the earliest legal firing window. Changes the firing threshold, not charging speed."},
    staff_group={en="Staff Charged Attacks"},
    staff_group_description={en="Secondary charge-and-fire controls shared by Psyker staffs. Primary attacks repeat while primary fire is held and Auto Shoot is enabled."},
    staff_auto_charge={en="Enable Staff Auto Charge and Fire"},
    staff_auto_charge_description={en="With Auto Shoot enabled, hold secondary attack to charge and fire repeatedly. Default target is full charge. Peril protection can fire early or interrupt a channel to quell. Release to stop."},
    staff_charge_percent={en="Fire at Charge"},
    staff_charge_percent_description={en="Charge target from 0 to 100%%, default 100%%. Peril protection can fire early near 99%% peril, or quell if firing is unsafe. Minimum weapon firing windows still apply."},
    staff_peril_protection={en="Enable Peril Protection"},
    staff_peril_protection_description={en="Staff attack protection works independently of Auto Shoot. While holding a staff attack, request an early charged shot near 99%% peril when safe and Auto Shoot is enabled, then briefly quell to 97%% or lower if the next charge needs more room. At 100%%, block attacks and quell instead. Manual quell and abilities take priority. Release attack to stop. If quell stalls, release attack and quell manually. Also covers enabled Assail and Brain Burst automation. Brain Burst quells between bursts to just below its native safe-start threshold, then allows the locked charge to finish."},
    shoot_assail={en="Auto Fire Assail"},
    shoot_assail_description={en="Hold primary attack to repeat Assail at its native firing rate. With Peril Protection enabled, micro quell near 99%% and resume. Requires Auto Shoot; available shards and native targeting still apply."},
    shoot_brain_burst={en="Auto Fire Brain Burst"},
    shoot_brain_burst_description={en="Hold primary attack and aim at enemies to repeat locked Brain Bursts as soon as the game allows. Peril Protection quells just below the native safe-start threshold between bursts. Release to stop; secondary pre-charge remains manual."},
    peril_extra_quell_seconds={en="Additional Quell Time"},
    peril_extra_quell_seconds_description={en="Extra seconds of quelling after the normal micro quell reaches its resume threshold. 0 keeps the default micro quell; choose up to 3 seconds. Releasing attack stops automation. Stops early at zero peril."},
    seconds_unit={en="s"},
    percent_unit={en="%%"},
    slide_group={en="Slide Movement"},
    slide_group_description={en="Enabled sideways/backward movement requests native dodge-slides. Require Sprint for Slide Movement restores sprint-dependent activation; it defaults Off. Forward movement stays native; Always Run is independent. Crouch is tapped once only after an accepted dodge reaches the native slide window."},
    slide_require_sprint={en="Require Sprint for Slide Movement"},
    slide_require_sprint_description={en="Off by default. On restores sprint-dependent Slide Movement from previous versions: an enabled direction must also have your native Sprint input active. Supports your current Sprint binding and hold/toggle mode; no specific key is required. Off allows enabled lateral, backward and backward-diagonal slides without Sprint. The Slide Movement master and any Keybind Only activation are still required."},
    slide_enabled={en="Enable Slide Movement"},
    slide_enabled_description={en="Master switch for automatic directional dodge-slides. Move in an enabled sideways/backward direction. Sprint is unnecessary unless Require Sprint for Slide Movement is On. Does not change bindings, dodge distance, speed or native dodge limits. Forward sprint is controlled by your run binding or separate Always Run setting."},
    slide_sideways={en="Sideways Dodge-Slides"},
    slide_sideways_description={en="Left or right strafe automatically requests a dodge-slide while Slide Movement is active. Sprint is required only when Require Sprint for Slide Movement is On. Forward diagonals are excluded."},
    slide_backwards={en="Backward Dodge-Slides"},
    slide_backwards_description={en="Backward movement, including backward diagonals, automatically requests a dodge-slide along your movement direction while Slide Movement is active. Sprint is required only when Require Sprint for Slide Movement is On."},
    slide_repeat={en="Repeat While Held"},
    slide_repeat_description={en="Repeat while holding an enabled direction after returning to standing, when an effective dodge is available. Wait for recovery when dodges are exhausted. Each accepted dodge gets at most one crouch tap. If Off, release movement or activation to rearm."},
    slide_stop_obstruction={en="Stop When Movement Is Blocked"},
    slide_stop_obstruction_description={en="When movement is requested but you remain nearly stationary, release automatic crouch and stop retries in that direction. Change direction or release movement to rearm. Manual movement stays available."},
    swing_group={en="Auto Swing"},
    swing_group_description={en="Enable this feature, then use your assigned toggle key to start or stop swinging. Enabling the checkbox alone does not start attacks."},
    auto_swing_enabled={en="Enable Auto Swing"},
    auto_swing_enabled_description={en="Master switch for automatic melee light attacks. Turn off to test other features separately. Manual heavy attacks and held block remain available."},
    swing_gauntlet={en="Include Grenadier Gauntlet Melee"},
    swing_gauntlet_description={en="Allow Auto Swing for the un-aimed Gauntlet. Turning this off does not disable its aimed Auto Shoot."},
    swing_stop_block={en="Block Tap When Toggling Off"},
    swing_stop_block_description={en="Request a brief native block/cancel input when Auto Swing is toggled off. If disabled, stop generating attacks and let the current swing finish."},
    shoot_group={en="Auto Shoot"},
    shoot_group_description={en="Master switch and optional toggle key for repeated primary shots and automatic charged shots. Both require holding the relevant attack button. Peril protection has its own independent master switch."},
    shoot_guns={en="Repeat Gun Primary Fire"},
    shoot_guns_description={en="Repeat compatible non-staff primary shots while holding attack. Native automatic behavior is preserved. Plasma charged shots have a separate switch."},
    shoot_staff_primary={en="Repeat Staff Primary Attacks"},
    shoot_staff_primary_description={en="Repeat staff light attacks while holding primary. Turn off to test staff heavy attacks alone. Requires Auto Shoot."},
    peril_group={en="Peril Protection"},
    peril_group_description={en="Independent of Auto Shoot. Disable the master to test without peril input protection, or disable sub-options to isolate blocking, early firing, and quelling."},
    peril_early_fire={en="Fire Charged Attack Before Quelling"},
    peril_early_fire_description={en="Near 99%% peril, request an early charged shot when safe and legal. If off, suppress attacks and proceed to quell without requesting a shot. Requires protection and Staff Auto Charge and Fire."},
    peril_auto_quell={en="Automatic Micro Quell"},
    peril_auto_quell_description={en="Use native quell input after reaching the peril threshold. If off, protection still blocks risky staff attacks, but you must quell manually or wait for peril to fall."},
    auto_ability_toggle_key={en="Toggle Automatic Special Ability Use"},
    auto_ability_toggle_key_description={en="Unassigned by default. Enable Automatic Special Ability Use in the menu first for this build. Once enabled, pause/resume Automatic ability active and show the resulting ON/OFF state in your local chat. The enable switch stays On while paused, so the key can resume it. If the enable switch is Off, the key reports OFF without enabling it. Both choices are saved per character/build; the key assignment is shared. Ignores menus, chat input and loading, and leaves other automation running."},
    auto_ability_active={en="Automatic ability active (this build)"},
    auto_ability_active_description={en="On runs automatic ability use while this build's enable switch is On. Off pauses it. The toggle key changes this active/paused choice, and cannot enable the master switch. Enabling the master in the menu starts automation; turning it Off stops it and makes the key inactive. Saved separately for this character/build."},
    auto_ability_group={en="Automatic Special Ability Use"},
    auto_ability_group_description={en="Automatic combat-ability use and its delay, saved separately for this character and build."},
    auto_weapon_special_group={en="Automatic Weapon Special Use"},
    auto_weapon_special_group_description={en="Automatic use of fully charged or cooled melee weapon specials. Each equipped melee weapon has its own On/Off choice within this character and build."},
    auto_ability_enabled={en="Enable Automatic Special Ability Use (this build)"},
    auto_ability_enabled_description={en="Off by default for each character and build. Off stops automation and makes the toggle key inactive. Enable this in the menu first; enabling starts Automatic ability active below. The key then pauses/resumes that active choice without changing this enable switch. Saves enable, active/paused and delay for the selected character/build. Automatically press and release your combat ability whenever it is ready, after the delay below. Works independently of Priority Assistance. Native charges and activation rules apply; abilities that need placement still need your aim and confirmation. Pauses in the Mourningstar, menus, while disabled, and during manual interactions or weapon switching. Saved separately for each character and build preset. Switching builds restores that build's saved choice."},
    auto_ability_delay_seconds={en="Special Ability Use Delay (this build, seconds)"},
    auto_ability_delay_seconds_description={en="Seconds to wait after your combat ability becomes ready. Saved separately for this character/build. Default 0 uses it immediately; choose up to 10 seconds. The wait restarts after using the ability or interrupting automation. Saved separately for each character and build preset. Switching builds restores that build's saved choice."},
    auto_weapon_special_enabled={en="Automatically Use Full Weapon Special (this weapon, this build)"},
    auto_weapon_special_enabled_description={en="Off by default for each equipped melee weapon in this character/build. Changing melee weapons restores that weapon's saved choice; a different weapon starts Off. Taps Weapon Special when fully charged or fully cooled and unlocked. Auto-swing briefly pauses to activate, then resumes. Power Sword and Arc Maul upkeep verifies powered mode after every attempt, with or without Auto Swing. Missed/interrupted activations and weapon returns recover after the weapon is inactive, the old action ends and the native queue clears. Automatic slides/running yield during activation; manual block/dodge still wins. Never automatically toggles an already-powered maul OFF. Block/dodge and manual Special take priority; native animation rules apply. With auto-swing off, waits for manual attack release. Other weapon families retain one-shot activation. Supports measurable charge/cooldown/heat resources and standard Power Sword energizing. Standard Power Swords reactivate after powered mode expires or is spent. Manual Special passes through, then automatic upkeep resumes after the input/action has settled. Ordinary rev or stance specials remain excluded. Saves by equipped melee weapon item, character and build preset. Old per-build choices are assigned to the equipped melee weapon once; they do not enable later weapons. When item identity is unavailable, native weapon family/mark identity is used."},
    priority_group={en="Manual Input Assistance"},
    priority_blitz={en="Prioritize Blitz / Grenades"},
    priority_swap={en="Prioritize Weapon Swaps"},
    priority_swap_description={en="Retry quick swap, mouse-wheel swap and weapon 1/2 selection for up to 0.8 seconds while releasing held attacks. Optional block tap cancels a melee windup first. Stops retrying when the wielded slot changes. Held staff primary fire resumes immediately when equipped; native equip and firing times still apply."},
    priority_blitz_description={en="Assist the Blitz button for grenades, Assail, Brain Burst, Smite, and other blitzes. Stops Auto Swing and briefly retries through blocked attack windows. Native charges, cooldowns, aiming and release controls still apply. Requires Priority Assistance."},
    priority_group_description={en="Control assistance for manual special and combat-ability inputs. These settings never trigger an ability without your input."},
    priority_enabled={en="Enable Priority Assistance"},
    priority_enabled_description={en="Master switch for bounded input retries, optional block taps, and protection of accepted specials/abilities. If off, those controls use native input; automation pauses around them."},
    priority_special={en="Prioritize Weapon Special"},
    priority_special_description={en="Assist your weapon-special request and keep automatic attacks from interrupting the accepted action. Requires Priority Assistance."},
    priority_ability={en="Prioritize Combat Ability"},
    priority_ability_description={en="Retry your combat-ability request when it is available, preserving targeting and release controls. With Auto Shoot enabled, held ranged primary and secondary fire continue alongside the ability. Cooldown taps do not interrupt firing. Native action locks and peril/heat protection still apply."},
    priority_block_tap={en="Block Tap Before Special or Ability"},
    priority_block_tap_description={en="Tap native block once before an assisted request during an ordinary melee attack. If off, submit the request directly without a block tap."},
    slide_sideways_delay={en="Additional Slide Delay"},
    slide_sideways_delay_description={en="Wait this many extra seconds after the native slide window first becomes available. Zero preserves timing. Longer delays may miss the window. Keep the enabled direction held."},
    slide_sideways_hold={en="Slide Hold Duration"},
    slide_sideways_hold_description={en="Keep automatic crouch held for this many seconds after the slide starts while the enabled direction remains held. Zero releases immediately. Native slide duration, speed and clearance still apply."},
    slide_backwards_delay={en="Additional Slide Delay"},
    slide_backwards_delay_description={en="Wait this many extra seconds after the native slide window first becomes available. Zero preserves timing. Longer delays may miss the window. Keep the enabled direction held."},
    slide_backwards_hold={en="Slide Hold Duration"},
    slide_backwards_hold_description={en="Keep automatic crouch held for this many seconds after the slide starts while the enabled direction remains held. Zero releases immediately. Native slide duration, speed and clearance still apply."},
    slide_repeat_interval={en="Minimum Repeat Interval"},
    slide_repeat_interval_description={en="Minimum seconds between automatic dodge requests while held. Default 0.15. Native dodge recovery and returning to standing can make the actual interval longer."},
    slide_hold_key={en="Slide Movement: Hold"},
    slide_hold_key_description={en="In Keybind Only mode, activate Slide Movement while held. Release to return to the toggle state. The master switch and an enabled direction are required; Require Sprint for Slide Movement also applies when On. Silent; unassigned by default."},
    slide_toggle_key={en="Slide Movement: Toggle"},
    slide_toggle_key_description={en="In Keybind Only mode, silently toggle Slide Movement activation. Does not change the main enable switch. Starts inactive when entering this mode or loading a mission. Unassigned by default."},
    slide_keybind_only={en="Slide Movement on Keybind Only"},
    slide_keybind_only_description={en="Off: Slide Movement is active whenever its main switch is enabled. On: use Hold or Toggle to activate it; starts inactive. An enabled direction is required; Require Sprint for Slide Movement also applies when On. Forward running remains separate."},
}

local targets = {
    none="None / use native choice", disablers="Disablers", specialists="Specialists",
    elites="Elites", gunners="Gunners", reapers="Reapers", shotgunners="Shotgunners", bosses="Bosses", monstrosities="Monstrosities",
    attacking_daemonhosts="Attacking Daemonhosts", human_bosses="Human-size Bosses",
    crushers="Crushers",
    trappers="Trappers", hounds="Hounds", mutants="Mutants", flamers="Flamers",
    bombers="Bombers", snipers="Snipers", ragers="Ragers", maulers="Maulers",
    bulwarks="Bulwarks", pox_bursters="Pox Bursters",
}
for id, label in pairs(targets) do localization["target_"..id] = {en=label} end
localization.dog_remote_group = {en="Remote Detonation"}
localization.daemonhost_look_group = {en="Daemonhost Warning"}
localization.daemonhost_auto_look = {en="Automatically Mark Dormant Daemonhosts with the Eye"}
localization.daemonhost_auto_look_description = {en="On by default. Looking at a dormant Daemonhost places the game's passive eye warning without pressing Mark. Companion and Focus Target attack marks cannot be placed on a dormant Daemonhost. Once it attacks, ordinary marks work normally."}
localization.dog_auto_remote = {en="Automatically Use Remote Detonation at Two Charges"}
localization.dog_auto_remote_description = {en="Off by default. When Remote Detonation has at least two Blitz charges, send its ordinary input once and leave one charge available. Requires a living Cyber-Mastiff and obeys native input and action rules. Independent of automatic dog targeting."}

local ordinals = {"Top", "Second", "Third", "Fourth", "Fifth", "Sixth",
    "Seventh", "Eighth", "Ninth", "Tenth"}
for family, label in pairs({dog="Cyber-Mastiff", skull="Noospheric Command"}) do
    localization[family.."_companion_group"] = {en=label.." Automatic Targeting"}
    localization[family.."_companion_group_description"] = {en="Configure "..label.." automatic target marking independently. A hound pinning you or a mutant holding you still takes precedence; manual marks remain yours."}
    localization[family.."_auto_target"] = {en="Automatically Mark Targets"}
    if family == "dog" then
        localization.dog_manual_retry_enabled = {en="Retry manual Dog Mark if it does not appear"}
        localization.dog_manual_retry_enabled_description = {en="Off by default. After one manual Dog command, keep retrying that same enemy while no living Dog target is marked and it remains under the Mark reticle. Stops as soon as any living Dog mark appears, you cancel, the target dies or you look away. Native aim and target checks still apply."}
    end
    localization[family.."_auto_target_description"] = {en="Off by default. Automatically mark an eligible enemy you look toward with "..label..". The Priority List switch below chooses ranked or nearest selection. Manual marks take precedence."..(family == "dog" and " New automatic targets require confirmed line of sight within 30 metres, or 45 with Ranged Focus. Priority and Nearest choose only when no living target is selected. An accepted target stays selected until death or a new manual mark, including during a pounce or when you look away or move out of range. Existing marks are not reissued. If its marker disappears, only that same living enemy can be retried when native aim, visibility and range checks permit; an active pounce is left alone. Turning automation off releases its automatic command. Manual cancellation and native self-rescue remain authoritative." or " Nearest selects once and holds the automatic target until death or lost line of sight; a new manual mark redirects it. Automatic nearest commands pause below 25% capacitance and resume when the native boost is available. While charged, same-target commands preserve rapid fire and retain their native tag sounds. Native shooting and charge costs remain in control. Priority List keeps its ranked selection and low-charge slow-shot timing.")}
    localization[family.."_priority_mode"] = {en="Use "..label.." Priority List (Off = Nearest)"}
    localization[family.."_priority_mode_description"] = {en="Off by default. Expand "..label.."'s ten priority choices. Turn off to choose its nearest eligible enemy instead. Saved ranks remain when the list is closed."..(family=="skull" and " Nearest holds each automatic target until death or lost line of sight, with manual marks taking priority." or " Both dog modes keep an accepted living target until death or a new manual mark.")}
    localization[family.."_ignore_bursters"] = {en="Ignore Pox Bursters Unless Manually Marked"}
    localization[family.."_ignore_bursters_description"] = {en="Never choose a Pox Burster automatically. Your manual companion mark still takes priority when the game permits it."..(family == "dog" and " Off by default." or "")}
    for i = 1, 10 do
        localization[family.."_rank_"..i] = {en=ordinals[i].." Priority"}
        localization[family.."_rank_"..i.."_description"] = {en="Choose a broad enemy class, a specific enemy type, or None. Earlier rows override later rows when categories overlap."}
    end
end

local focus_ordinals = {"Top", "Second", "Third", "Fourth", "Fifth", "Sixth",
    "Seventh", "Eighth", "Ninth", "Tenth", "Eleventh", "Twelfth"}
localization.focus_group = {en="Focus Target! Automatic Marking"}
localization.focus_group_description = {en="Configure Focus Target! automatic marking independently. A living marked target remains selected until it dies; manual marks take over immediately."}
localization.focus_auto_target = {en="Automatically Mark Targets"}
localization.focus_auto_target_description = {en="Off by default. Works only with the Veteran Focus Target! keystone. Marks one visible enemy and keeps it until death. The Priority List switch below chooses ranked or nearest selection. Canceling your mark pauses automation for 15 seconds. The native 25-second mark is refreshed on the same target before it expires."}
localization.focus_priority_mode = {en="Use Focus Target! Priority List (Off = Nearest)"}
localization.focus_priority_mode_description = {en="On by default. Expand Focus Target!'s twelve priority choices. Turn off to mark the nearest eligible enemy instead. Saved ranks remain when the list is closed."}
for i = 1, #focus_ordinals do
    localization["focus_rank_"..i] = {en=focus_ordinals[i].." Priority"}
    localization["focus_rank_"..i.."_description"] = {en="Choose an enemy category or None. Within this row, the nearest visible enemy wins. Earlier rows take precedence when categories overlap."}
end

localization.skull_manual_retry_enabled = {en="Retry manual Noospheric Command Mark if it does not appear"}
localization.focus_manual_retry_enabled = {en="Retry manual Focus Target! Mark if it does not appear"}
for family, label in pairs({skull="Noospheric Command", focus="Focus Target!"}) do
    localization[family.."_manual_retry_enabled_description"] = {en="With automatic targeting enabled, retry the same manually selected enemy up to three times for 1.8 seconds while it remains under the Mark reticle. Stops after acknowledgement, cancellation or looking away. Native aim, target and resource checks still apply. "..(family=="focus" and "Off" or "On").." by default."}
end
return localization
