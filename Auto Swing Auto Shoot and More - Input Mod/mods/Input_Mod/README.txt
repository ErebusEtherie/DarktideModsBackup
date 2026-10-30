INPUT MOD 1.7.3 - DOG MARK RETRIES AND RANGE
Author: joERodman

1.7.3
I stopped repeated dog marks after acknowledgement and extended automatic target selection to 30 metres, or 45 with Ranged Focus. Dog retries run only while no living target is marked; an accepted enemy remains selected until death or manual redirection. Dog automation remains off by default.
INPUT MOD 1.7.2 - HELD FIRE THROUGH COMBAT ABILITIES

October 23, 2026. Keep holding the ranged trigger while using a combat ability:
primary repeat fire and automatic secondary charge-and-fire stay engaged.
This includes staff primary bolts, electro-staff secondary stagger, other
staff charged shots and enabled gun alternate-fire automation. Ordinary
automatic guns retain their held trigger. Native action locks and weapon
cadence remain authoritative; no firing-rate, resource or action bypass.

Manual ability taps on cooldown no longer start/reset a firing pause. Ready
ability requests retain bounded retries and normal release/acknowledgement.
Already-held secondary is preserved; no fresh secondary press is manufactured.
Peril/heat protection can still stop unsafe fire. Releasing the held attack
stops automation; target-confirmation abilities, specials, Blitz, melee block,
menus and temporary equipment retain their separate native/assisted behavior.

Reported case: Psyker electro staff primary fire stopped under ability spam;
user also requests uninterrupted held secondary staggering through ability use.
Offline production-input regression reproduced the prior interruption.
Accepted for upload on October 23, 2026. Creator: joERodman.
We're attempting to preserve settings, keybindings and build choices in
future updates. Earlier release notes below are historical, including earlier
testing status. This acceptance is not an exhaustive weapon/mission test record.

INPUT MOD 1.7.1 - PREPARED FOR USER UPLOAD
Author: joERodman

1.7.1
I made Noospheric Command's Nearest mode hold its chosen target until death or loss of line of sight, with manual redirection retained. Ordinary automatic commands pause below 25% capacitance and can resume after recharge. Native rapid-fire boost refreshes and their tag sounds remain while enough charge is available.
1.7.0
I kept enabled staff Peril Protection and Automatic Micro Quell active when Auto Shoot is off. Auto Shoot still controls repeat fire and automatic charged-shot requests.

Native skull rapid-fire boost refreshes and their tag sounds remain while
charged. New target-hold and low-charge behavior has offline verification;
ordinary mission/teammate sound confirmation remains pending.
Earlier notes below are historical.

INPUT MOD 1.7.1 - STABLE SKITARII NEAREST TARGET

Noospheric Command with Priority List Off now selects the nearest eligible
target once and holds its automatic mark while that target lives and confirmed
geometry line of sight remains clear. A nearer crossing enemy does not replace
it. Death/blocked or unavailable LOS releases the automatic lock; manual marks
retain priority and native control. Native aim/tag/resource validation remains.
Lost/expired automatic marks can be restored on their held target when native
aim and resources permit. Explicit cancellation retains the15-second pause.

Keep the native rapid-fire boost while capacitance is available. Same-target
commands retain the1.5-second refresh cadence and native sounds/charge cost.
Below25% capacitance, ordinary automatic Nearest marking pauses, including new
marks that cannot activate the boost; the skull's native firing remains native.
When capacitance returns, held-target boosting can resume. Native rescue takes
precedence. Manual commands stay under the player's/native control.

This reduces target-switch churn and charge-starved commands, not every tag
sound. There is no silent RPC, audio suppression on teammates, free boost or
extended native buff. Priority List behavior, dog range/locks, Focus Target,
staff Peril Protection1.7.0 fix, bindings/defaults and saved settings retained.
36 modeled production targeting checks pass; actual mission review pending.
Creator: joERodman. No Mission tested or confirmed crash/orange-fix claim.

Earlier release notes retained below.

INPUT MOD 1.6.9 - DOG OPTIONS DEFAULT OFF

All dog option switches default Off for a fresh installation: automatic
targeting, manual mark retry, priority list, Ignore Pox Bursters and automatic
Remote Detonation at two charges. Manual mark retry and Ignore Pox Bursters
previously defaulted On; the other three already defaulted Off. A missing dog
Ignore Pox Bursters setting also falls back to Off. Saved choices and stable
Input_Mod settings ID are preserved. Skull and Focus defaults are unchanged.
Joe's preferred setup belongs only in mod-description preference notes:
priority Off, remark/retry On, automatic dog grenade at two charges On.
Those personal preferences must not become public defaults.

Earlier release notes retained below.

INPUT MOD 1.6.7 - DOG AUTOMATIC TARGET RANGE AND WALL CHECKS

Automatic dog commands require confirmed owner line of sight and the native
owner-to-target range:16 metres, or45 with Ranged Focus. Both aimed and ranked
automatic choices obey these checks. Missing physics/failed visibility checks
cannot authorize a dog command. Automatic marks that become blocked or leave
range are released, allowing an eligible nearby target immediately. A living
automatic mark remains held only while those checks keep passing.
Explicit manual marks and hound/mutant self-rescue retain native authority.
Skull/Focus Target rules and saved user settings/bindings are preserved.
Includes the earlier uninstalled1.6.6 reconnect toggle and startup timing fix.
This is a local testing candidate, not an installed or published release.

INPUT MOD 1.6.6 - RECONNECT CHOICE

Game Startup now has Automatically Rejoin Disconnected Session, default Off.
Off leaves the native Rejoin Session / Leave choice for the player.
On accepts the native reconnect choice once a valid ticket is confirmed,
the character has finished syncing and the session is still available.
Independent of Automatically Enter the Mourningstar. Failed reconnects
return to a manual choice without repeated automatic retries.
Auto-login waits for the party's first game-state response before continuing,
so a disconnected session cannot be mistaken for a normal hub login.
No key binding is required. Existing settings and gameplay inputs retained.

INPUT MOD 1.6.5 - TOGGLE CHAT FEEDBACK AND INPUT OWNERSHIP

The automatic ability and Auto Shoot keys ignore menus, chat/other consumed UI inputs,
loading without a game mode, and absent/dead local player units. The native
framework's non-global key flag alone does not provide that protection.
This prevents typing or binding the key from silently saving a pause.
Deliberate gameplay key pauses remain saved per character/build. Enable Off
still prevents activation; menu Enable On resumes as before. No settings reset
or new public default. All Input 1.6.4 auto-swing fixes are retained.
The configured automatic ability key reports Automatic ability use: ON or OFF
in local chat after each accepted toggle. OFF refers to the active/paused state,
even when this build's Enable switch stays On. With Enable Off, pressing the key
reports OFF and reminds you to enable this build in Mod Options; it does not
enable automation. Auto Shoot retains its Auto shoot: ON/OFF feedback. Messages
appear once per accepted key press, without polling or profile-restore spam.
Both bindings remain shared user-configured keys/buttons, with no hardcoded key.
This fixes a reproduced key-ownership defect; it does not yet prove the cause
of the user's Psykhanium-to-live-mission incident. Offline checks pass; new gameplay review remains pending.
Creator: joERodman.

INPUT MOD 1.6.4 - AUTO SWING RECOVERY

Auto swing pauses while native combat-ability equipment (including Hive Scum
stim-field deployment) or the Hive Scum syringe owns the weapon slot, then
resumes when the original melee weapon returns. Stagger/knockback preserves
an already enabled swing and a pending swing-start request. A bounded native
weapon-template gap after these interruptions no longer discards the latch.
The game still owns ability/stun timing. Manual weapon switches, swing Off,
menus, interactions, incapacitation and character changes cancel as before.
Existing settings, keys and build choices retained; public defaults unchanged.
Offline regressions pass; new gameplay confirmation remains pending.
Creator: joERodman.

Ability key collapses under its menu master; paused ability hides its delay while leaving the resume key visible. Extra quell time collapses under Auto quell. All saved settings and build/weapon choices retained.

INPUT MOD 1.6.4 - AUTOMATION PERMISSIONS AND WEAPON SAVING

Automatic combat ability is saved per character/build, including its delay.
Off now stops automatic input immediately, including silent settings changes
and cached input in the same frame. Manual combat ability still works.
Weapon special saves separately for the equipped melee weapon in each build.
New weapons start Off; switching back restores the weapon's saved choice.
The previous per-build weapon-special choice is assigned to the equipped
melee weapon once. It is not applied to every subsequently equipped weapon.
Native item ID is preferred; native weapon family/mark is the fallback.
No identified weapon means no automatic weapon-special permission.
Enable automatic combat ability in the menu before its key can work. With
Enable Off, the key does nothing. With Enable On, the key pauses/resumes
Automatic ability active for this build without changing the enable switch.
Keys and saved choices are retained. This package contains no personal data.
Offline Point-Blank Barrage input-gate and weapon-scope tests pass; gameplay
review pending. HUD 1.4.8 and Field Awareness 1.5.1 are unchanged.

Slide Movement and Require Sprint for Slide Movement both default Off. Users of previous versions can turn Require Sprint for Slide Movement On to restore sprint-dependent slides; native Sprint hold/toggle bindings are respected. Enable Slide Movement separately.

Mourningstar Always Run: a separate default-Off hub-only option directly below Mourningstar Auto Run. Move normally to request sprint without holding your bound sprint button, even with Always Run Off. Does not start forward movement or enable mission sprinting.

UPDATING INPUT MOD - KEEPING YOUR SETTINGS

1. Close Darktide before replacing mod files.
2. Extract the downloaded ZIP. Open its mods folder.
3. Copy the Input_Mod folder into your Darktide game's mods folder.
4. When Windows asks about existing files, choose Replace the files in the destination.
5. Keep the existing Input_Mod entry in mod_load_order.txt. Start the game normally.

We are attempting to preserve your settings for future updates. The current
packages use the same mod ID, and preservation checks for existing choices have
passed. DMF stores saved settings separately from the mod folder, in Darktide's
user_settings.config. These downloads contain mod files only, without personal
settings or a settings-reset installer. Existing settings, keybinds and
character/build choices are intended to remain; defaults initialize only missing
or newly introduced settings. Updating menu/code files does not itself reset them.
You do not need a separate update-only download: this ZIP also supports updates.

FIRST INSTALL
Close the game, extract the ZIP, and copy its mods folder into the Darktide game
root. With the usual DML/DMF prerequisites installed, add Input_Mod once to
mods/mod_load_order.txt if it is not already there. New settings receive defaults.

These instructions apply to the stable public folder Input_Mod. A versioned
cross-computer transfer package has its own HANDOFF.txt and load-order instructions.

PREVIOUS MOD NOTES

Persistent Power Sword/Arc Maul upkeep: verify actual powered state, recover safely from lost/interrupted taps and switches, and temporarily yield automatic movement during activation. Native charge requirements and manual defense remain authoritative.

Standard Power Sword activation added: its native activation-count class was previously excluded. Whitelisted powersword_p1_m1/m2 use inactive powered state instead of a nonexistent charge meter, then reactivate after native expiration/consumption. Already active weapons are not retapped. Manual Special passes through; automatic powered upkeep resumes after the native action/input settles. Falchion/cooldown and heat variants retain their resource-based behavior.

Slide Movement automatically requests enabled sideways/backward dodge-slides without holding the bound run button. Forward movement remains native unless Always Run is selected. Existing timings, toggles/keybind mode and native dodge restrictions retained.

Added unassigned Toggle Automatic Special Ability Use keybind. Silent, updates the current build only, resets the ability wait and retains other automation states and saved settings.

INPUT MOD 1.6.4 - AUTOMATIC DIRECTIONAL SLIDES
Auto login/run/slide/swing/shoot/ability/weapon-special/targeting/remote detonation Off.
Every mod keybind starts unassigned. Side/back dodge values 0; repeat interval 0.15s.
Automatic charging uses 100%; heat/peril protection, microquell and manual input assist On.
These shooting helpers are inactive when Auto Shoot is Off. All their controls hide beneath it.
Dog and Noospheric priority-list modes Off; Focus Target priority-list mode On.
Dog and Noospheric manual retries On; Focus Target manual retry Off.
Each retry requires its automatic-targeting master switch; its options hide when Off.
Retries keep the player's exact target and native alternate command; at most three attempts
within 1.8s, stopping on acknowledgement, cancellation, aim departure or invalid context.
All native target/aim/resource validation remains active. Stored choices are not erased.
Automatic ability, ability delay (0 seconds), and full weapon special save per character/build.
Diagnostics Off. Existing saved choices survive normal updates.
Extract the individual ZIP's lowercase mods folder into the Darktide game root.
Independent of HUD/Field; requires standard DML/DMF. Live gameplay validation pending.

RETAINED FEATURE NOTES (current download defaults are listed above)
TESTING UPDATE 1.5.6
Nuncio Aquila deployment now pauses and resumes Auto Swing when the original
melee weapon returns. The user confirmed the Aquila fix successful in-game
on September 30, 2026. Manual weapon switches still turn Auto Swing off.
Auto swing now pauses and resumes around Nuncio-Aquila placement and freeing netted teammates. Other interactions, switching, reload and disabling still stop it.

INPUT MOD v1.5.6

MANUAL DOG MARK RETRY
With Retry manual Dog Mark enabled, one accepted local command can retry that
same enemy up to three times while you keep the native Mark reticle on it.
It stops when the mark appears or you look away. The online server still
checks your aim. This helps distant small enemies whose first command fails
the server's aim check. The game's single-click Dog command setting is kept.
The dog's 16-meter unmarked target choice (45 meters with Ranged Focus) is
separate from manual Mark, whose native target range is up to 100 meters.

This release favors the enemy under the game's Mark reticle for automatic
Cyber-Mastiff commands, including human-sized elites and specialists. It
retries a command when an online server has not acknowledged it. Elite,
specialist, disabler and boss marks stay until that target dies; an ordinary
trash mark can be replaced after a brief manual-command delay. Nearest mode
does not automatically mark trash enemies.
Looking at a dormant Daemonhost now automatically places the native passive
eye warning. Dormant Daemonhosts cannot receive companion attack marks.
Turn this behavior off under Daemonhost Warning if desired.

MENU LAYOUT
Game Startup and Automatic Weapon Special Use now have their own sections.
Automatic Special Ability Use remains separate, as do Cyber-Mastiff,
Noospheric Command, Focus Target! and Remote Detonation. Manual Input
Assistance identifies the manual input controls. Saved setting IDs and
defaults are unchanged.

This update keeps an automatically marked Cyber-Mastiff target until it dies,
then chooses another look-eligible enemy. Dog, Noospheric Command / Servo Skull
and Veteran Focus Target! each have their own automatic-tagging and priority-
list switches. Each priority switch expands only its own ranks; off chooses
that ability's nearest eligible enemy. Automatic
Remote Detonation is default off; with
two or more charges and a living dog, it sends the ordinary Blitz input and
leaves one charge available. Automatic dog targeting remains default off.

Requires Darktide Mod Loader and Darktide Mod Framework (DMF).
Works by itself. HUD Mod, Field Awareness, True Level and Scoreboard are not required.

INSTALL / UPDATE
Close Darktide. Copy Input_Mod into the game's mods folder.
Add Input_Mod to mod_load_order.txt, replacing an older Input Mod entry.
Move the older Input Mod folder outside the game's mods folder.
The stable internal ID Input_Mod preserves existing saved settings.

NEW: AUTO ABILITY USE
In the Input Mod menu, open Automatic Special Ability Use and enable the
feature for the current character/build. This is its own titled section.
It is off by default separately for every character and native build preset.
Special Ability Use Delay in seconds is also saved per character/build:
0-10 seconds, default 0.
Zero requests the normal combat ability as soon as it is ready. The feature
presses and releases the native ability button; charges and action rules apply.
Abilities requiring placement still use your own aim and confirmation.
Automation pauses in the hub, menus, while disabled, and during manual
interactions or weapon switching. It does not automatically use Blitz/grenades.
Priority Assistance and the other Input Mod features keep their own settings.

NEW: AUTO WEAPON SPECIAL WHEN FULL
Under Automatic Special Ability Use, Automatically Use Full Weapon Special is
off by default and saved independently for every character and native build
preset. When enabled, it taps the native Weapon Special input after the wielded
melee weapon's measurable charge pool becomes completely full, or after a Heat
special has fully cooled and unlocked. This covers Arc Maul, Mechanicus Power
Sword, Force Greatsword, Arbites shield, cooldown Power Maul, stored finisher
charges, Relic Blade and Power Falchion resource mechanics.

The feature deliberately excludes ordinary rev, stance and toggle specials
that have no full/cooldown resource, so it cannot continuously spam every melee
special. It pauses for menus, disabling effects, interactions, weapon switching,
Blitz and combat-ability input. HUD Mod is not required.

RETAINED: ONE TAP AT A TIME
The old 0.25-second retry loop could queue repeated Arc Maul toggle inputs
during its longer activation animation. Automatic weapon-special use now
presses once and releases on the next sample. It never repeatedly taps an
activation that is still running or a weapon that is already powered.
Full -> activate once -> use powered swings -> spend/refill -> activate once.
Menus, unrelated settings, other input handlers and switching to a ranged
weapon do not erase the one-shot latch. Manual Special takes priority.

RETAINED FROM 1.3.9: AUTO-SWING HANDOFF AND DEFENSE PRIORITY
With auto-swing on, full charge briefly pauses generated attacks and drains
the queued attack buffer before tapping Special at a native chain window.
The game activation flag confirms acceptance; auto-swing resumes at the
native attack-chain window. Powered swings drain the resource, ordinary swings
refill it, and the cycle repeats without toggling Special repeatedly.
Manual block and dodge always pass through this weapon-special handoff and
pause generated attacks. Native animation/cancellation windows still apply.
If defense interrupts an unconfirmed activation, one fresh attempt is allowed
after defense ends and the previous special action has finished.
With auto-swing off, automatic Special still waits for manual attack release.
Turning auto-swing off is respected; this feature never switches it back on.

FIXED IN 1.4.1: ARC MAUL CONFIRMATION AND MISSED-ACTIVATION RECOVERY
With auto-swing ON, reaching full Arc Maul charge starts a desired-powered
cycle that lasts until the remaining energy cannot power another swing.
Actual special_active state is checked, not inferred from having sent a tap.
If the maul is already powered, no toggle is sent. If it unexpectedly turns
off mid-cycle, the controller can restore powered mode using the remaining
charge. An explicit manual Special remains authoritative; manual OFF is not
immediately countermanded. Normal full-charge cycling resumes after refill.

After a missed/cancelled tap, recovery requires an explicitly OFF weapon,
no running special action, expiry of the original special buffer interval,
and an empty native weapon-input queue observed for at least 0.25 seconds.
The next attempt drains attack input and waits for a native chain window.
Repeated rejection adds up to four seconds of backoff, allowing auto-swing
between attempts. No direct game-state writes or input-queue clearing occur.
Block/dodge, stuns and ability interruptions cannot permanently mark a failed
Arc Maul activation as completed. Unknown state or unavailable queue data
prevents recovery taps; the attack guard fails open so swinging is available.
This recovery is specific to Arc Maul auto-swing. Other weapon families and
manual-swing mode retain their existing one-shot policy.

Existing weapon diagnostics log concise tap, confirmation and recovery events
when enabled, without chat messages or per-frame logging.

VALIDATION
Automated Lua input, one-shot lifecycle, full-resource gating and character/build
persistence checks passed. The actual input hook and scheduler also pass a
source-timed Arc Maul model: repeated auto-swing cycles at three action speeds,
Priority Assistance on/off, block/dodge interruptions, and missing confirmation.
New Lua 5.5 and LuaJIT 2.1 fault-injection checks reproduce the stuck-full 1.3.9
case, recover dropped/cancelled taps, preserve powered state and manual OFF,
reject unsafe queued/slow/unknown-state retries, and pass 20 seeded chaotic
input runs without an automatic OFF toggle. The native toggle implementation
is executed within the model; the surrounding game engine is simulated.
This is offline model coverage, not a substitute for live game testing.
In-game confirmation is still needed.

EFFICIENCY UPDATE
Skips disabled companion discovery; retains the intended 10 Hz Focus Target check on characters without its talent; reuses fixed input-key arrays. Arc Maul and all combat input timing are unchanged.
Offline regressions passed. In-game performance and compatibility verification remain pending.

FIXED IN 1.4.4: ARC MAUL RE-WIELD
With Automatically Use Full Weapon Special enabled, returning to a full, inactive Arc Maul re-arms activation, including after ranged or Blitz. Native deactivation of a confirmed, unspent activation also re-arms it. On returning to a full, inactive maul, held/generated attacks briefly yield to the special even if auto-swing stopped during the swap. This does not enable auto-swing. Block/dodge and native actions retain priority. Never toggles a powered maul OFF; buffered special inputs must expire and the queue must be empty. A deliberate manual OFF is respected until spending charge or switching away and back. Offline regressions only; live validation pending.

DOG TARGETING
Automatic dog commands no longer stop scanning at 16 meters (or 45 with ranged focus). The scan now recognizes the same aimed unit as a manual Mark press when a second client aim probe disagrees. The server still requires the player to look toward the target. Living elite, specialist, disabler and boss marks remain locked until death or manual override; an ordinary trash mark can yield to a better target. Live verification is pending.
