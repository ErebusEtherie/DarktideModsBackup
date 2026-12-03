Particle Picker / 粒子选择器
============================

A Darktide (DMF) mod that breaks the game's visual effects into 92
independent toggles across 20 groups. Turn a toggle off to hide that kind
of effect; everything else stays vanilla.
把游戏里的视觉特效拆成 92 个独立开关、分成 20 个分组。想隐藏哪一类就
关掉对应开关，其余一切保持原版。

作者 Author: josef0464（B站 / Bilibili @josef0464）


Features / 功能
---------------

Every group is a set of switches. All of them are on by default, which
means the vanilla picture. Turn one off to hide that kind of effect.
每个分组一组开关，默认全开（保持原版画面），关哪个就隐藏哪一类：

- Explosions - your grenades (frag / krak / ogryn box / stun), force staff
  blasts, plasma blasts, enemy death bursts, missile launcher booms.
- Fire - lingering ground fire, fire grenade burst flames, Renegade and
  Cultist flamers (spray and ground fire, four separate switches), your own
  flamer, force staff flames, burning damage glow.
- Foundry and carried flames - the flame VFX on the foundry-line maps, plus
  the servo-skull flamer and holy-light glow that follow units around.
- Toxic - gas grenade clouds, the Hive Scum chem grenade cloud, poison,
  tox, venom.
- Nurgle - nurgle effects, rotten armour.
- Sniper and lasers - sniper aim lines, laser sights.
- Psyker - staff charge, smite lightning, venting, souls, block aura,
  bubble shield VFX.
- Screen effects - corruption, stimm, rage, veteran, others.
- Blood - splatter, gibs, horde effects.
- Gunfire - muzzle flashes, beams, smoke trails, shell casings, shock maul
  arcs.
- Enemies - glowing eyes, enemy buffs, netgunner, charger streaks. Enemy
  tracers and gun lines can be kept even when beams are hidden.
- Player - netted effect, player buffs.
- Ambient - fog, dust mites, braziers, cooling snow, sparks, footstep dust.
- Impacts - surface impacts, penetration.
- Smoke grenade - replaced with a grey range circle the size of the real
  smoke. It disappears the moment the smoke does.
- Corpses - force-remove corpses the instant they die.
- Range circles and colours - liquid area circles (fire / gas / rotten /
  tox / corruption), daemonhost wake and aura circles, poxburster blast
  radius, explosive and fire barrels, flamer ground fire, psyker bubble
  shield, and a white circle showing where your charged Trauma staff shot
  will land and how big the blast is. Every colored circle has its own
  R/G/B sliders.
- Effect replacements - swap how an effect is DRAWN instead of hiding it.
  Enemy toxic gas can be drawn as a low ground-hugging cloud; ground fire
  can use a different flame material; the smoke grenade can get a low fog
  ring, on its own or together with the circle. Every option lists the
  switch it depends on.
- Player fire grenade (Zealot incendiary) - one switch that replaces every
  part of YOUR fire grenade: the detonation burst, the burning ground and
  the ring of flame around the pool. Enemy fire grenades, burning barrels
  and flamer ground fire are untouched by it.

Effect replacements, in detail: this group changes what an effect LOOKS
like, not whether it exists - the hidden-effect switches are a different
thing. Because the swapped effect is judged by its new name, an option may
need another switch to stay on (each one says which, in its tooltip).
特效替换，说清楚：这一组改的是特效「长什么样」，不是「显不显示」——那是隐藏类
开关的事。换上去的特效要按新名字过一遍隐藏判定，所以某个选项可能需要另一个开关
保持打开（每个选项的提示里都写明了是哪个）。

Fire, in detail: "Ground fire (lingering pools)" covers the residual fire
left behind by a fire source; "Fire grenade burst flames" covers the burst
animation of a fire grenade. Keep BOTH on if you want the complete fire
effect.
火焰细分：「持续地面火区」管火源留下的残留火，「燃烧弹爆开火焰动画」管
火雷爆开那一下。想要完整的火焰效果，两个都要保持打开。

Grenade explosions: that switch only covers grenades YOU throw. Enemy
incendiary bursts belong to the fire group.
手雷爆炸：该开关只覆盖你自己投掷的手雷；敌方燃烧弹的爆开火焰归火焰分组。

Ogryn explosions (grenadier gauntlet, thumper, big box cluster) have their
own switches.
欧格林爆炸（榴弹枪 / 臂铠 / 大手雷集束雷）另有独立开关。

Probe mode: play a mission with the mod on, then open the newest log in
mods/ParticlePicker/logs/ - it lists every effect name seen that mission,
which is where new switches come from.
探针模式：开着玩一局，退出后在 mods/ParticlePicker/logs/ 的最新日志里可以
看到本局出现的全部特效名。

Debug export: entering a mission dumps the actual value of every switch to
the log, useful when a setting seems to have no effect.
调试导出：进局会把所有开关的实际值写进日志，排查「改了没生效」很方便。


What it does NOT do / 不做什么
------------------------------

- It does not change any game data. It only changes which effects you see.
- It does not touch FPS settings, damage or gameplay.
- It never touches the global particle multiplier - that would kill every
  particle in the game and permanently write itself into your config file.
- 不改任何游戏数据，只改你看得到哪些特效。
- 不调 FPS、不改伤害、不碰玩法。
- 绝不动全局粒子倍率——那会干掉所有粒子并永久写进你的配置文件。


Install / 安装
--------------

Extract into the game folder\mods\ and add a line "ParticlePicker" to
mod_load_order.txt. Requires DML + DMF.
解压到 游戏安装目录\mods\，在 mod_load_order.txt 里加一行 ParticlePicker。
需要 DML + DMF。


Changelog / 更新记录
--------------------

1.0.38
- Fixed power sword charge effects lingering after switching to a shotgun or plasma gun.
- 修复动力剑充能后切到狩猎霰弹枪或等离子枪时，电光还挂在枪上的问题。

1.0.37
- Mod page description shortened to one line, author line unified.
- 简介压成一句话，作者信息统一。

1.0.36
- Smoke range circle: fixed the circle disappearing when its last-5-second pulse starts.
- 烟雾范围圈：修复最后 5 秒脉冲开始时整圈消失的问题。

1.0.35
- New: "Hive Scum chem grenade cloud" in Toxic & Poison. Turn it off to hide
  the poison cloud a chem grenade leaves on the ground. The grenade in hand,
  its trail and the burst when it lands stay. On by default.
- Changed: "Carried flames" now also hides the burst on an Arbitrator at the
  end of their charge ability.
- Fixed: a fire that did not belong to a teammate could still get stuck on
  them. The mod already stopped this on your own character and now does the
  same for teammates.
- 新增：「毒气与毒素」里的「巢都渣滓化学手雷毒云」。关掉就隐藏化学手雷落地后
  留下的那摊毒云；手里的雷、飞行拖尾和落地爆开那一下照旧。默认开。
- 改动：「随身火焰」现在也会隐藏法务官冲锋技能撞到底时，身上炸开的那一下。
- 修复：队友身上偶尔还会粘上一团不属于他们的火。这种情况本 mod 之前只在你
  自己身上拦，现在队友身上也拦。

1.0.34
- Fixed: after an Ogryn, Veteran or Arbites used their combat ability, an
  unrelated effect, often a big fire, could get stuck on them. This came from
  the game's own shout effect; the mod now cleans up after it.
- Changed: "Daemonhost effects" now also hides the summoners' chant: the
  green lightning in their hands, the beam to the daemonhost and the
  distortion at its end.
- Changed: "Carried flames" now also hides the Zealot's relic prayer (the
  glow on the raised relic and the pulses rolling out of it) and the Ogryn's
  taunt shout shockwave.
- 修复：欧格林、老兵或法务官放完战斗技能后，身上偶尔会粘上一团不相干的特效，
  多半是一团大火。这是游戏自带的吼叫特效留下的问题，现在由本 mod 替它收拾干净。
- 改动：「恶魔宿主特效」现在也会隐藏召唤师念咒：手里的绿色闪电、
  连到恶魔宿主的那道光和那头的扭曲。
- 改动：「随身火焰」现在也会隐藏狂信徒举起圣物祈祷时，圣物上的光焰和一圈圈
  往外扩的脉冲，以及欧格林嘲讽吼的冲击波。

1.0.33
- New: "Trauma staff blast circle" in Range Circles & Colors. While you
  charge the Trauma force staff, a white circle shows where the blast will
  land and how far it reaches. It grows as the charge builds and goes away
  when you release, fire or switch weapons. Only your own staff gets one.
  On by default.
- Fixed: turning off "Force staff explosions" also hid the small marker
  that shows where a charged Trauma staff shot will land. The marker now
  always stays; only the blast itself is hidden.
- Works with the September 29 game update.
- 新增：「范围圈与圈颜色」里的「地板杖打击范围圈」。创伤力场法杖右键蓄力时，
  在落点画一个白圈，就是这一下能打到的范围，蓄得越久圈越大；松手、放出或
  切武器时圈就撤掉。只画你自己的杖，默认开。
- 修复：关掉「力杖爆炸」时，蓄力落点那个小标记也跟着没了。现在标记一直保留，
  只隐藏爆炸本身。
- 适配 9 月 29 日的游戏更新。

1.0.32
- Fixed: a huge fire you had hidden could come back and stick to you, mostly
  in boss fights and right after an enemy hit you, grabbed you or knocked you
  down.
- Fixed: other effects could get stuck to a weapon muzzle or a servo skull.
- Changed: most hidden effects are now moved out of sight instead of being
  swapped for something else. This is what fixes the two problems above.
- Changed: the smoke grenade circle and the low fog ring now use the smoke's
  real size, so they line up with each other and with the actual smoke.
- Changed: the low fog ring is drawn as a full circle again, the part behind
  walls included. Smoke in this game works through walls, so a ring cut off at
  a wall was misleading. It still sits on steps and slopes.
- Changed: the low fog ring now has two rings. The inner one is the part that
  blocks enemy sight, the outer one is where the smoke ends.
- Fixed: "Low Gas Cloud" also redrew the Hive Scum's Chem Grenade as enemy
  gas. Your own grenade now always keeps its original look; the option only
  changes enemy gas.
- Fixed: the descriptions of "Low Fog Ring" and "Carried flames" still
  described the old behaviour.
- 修复：已经隐藏的那团巨大火焰可能又回来、贴在你身上，多见于打 boss，
  以及被怪打中、抓住或击倒的那一下。
- 修复：别的特效可能粘在枪口或伺服颅骨上。
- 改动：大部分被隐藏的特效现在是移到视野之外，而不是换成别的东西。
  上面两个问题就是这样修好的。
- 改动：烟雾弹范围圈和低矮雾环现在按烟雾的真实大小画，两者互相对齐，
  也和实际烟雾对齐。
- 改动：低矮雾环重新画成完整的一圈，墙后那半边也画。
  这个游戏里烟雾隔着墙照样生效，截掉一半反而误导人。台阶和斜坡上照样贴地。
- 改动：低矮雾环分成内外两圈：内圈是挡住敌人视线的部分，外圈是烟雾的边缘。
- 修复：「低矮毒气」会把巢都渣滓的化学手雷也画成敌人的毒气。
  现在你自己的毒雷永远保持原样，这个选项只改敌人的毒气。
- 修复：「低矮雾环」和「随身火焰」的说明还在描述旧的效果。

1.0.31
- Fixed: a big fire that followed players around: the fire ring the Havoc fire
  build leaves under a player, the fire trail behind an Ogryn or Zealot
  charge, and the stream from your own flamer.
- The first two are hidden by "Carried flames", the flamer keeps its own
  switch. Both work on every class, whatever your other switches are set to.
- 修复：跟着玩家跑的大火：浩劫模式火焰构建在玩家脚下反复炸开的火环、
  欧格林或狂信徒冲锋时身后的火尾，以及你自己喷火枪的火流。
- 前两个由「随身火焰」开关管，喷火枪仍用它自己的开关。对所有职业都生效，
  不受其它开关影响。

1.0.30
- Removed: the three troubleshooting switches under Diagnostics (load
  confirmation toast, fire trace, deep trace). If you had one of them on,
  nothing breaks. Probe mode stays.
- The "Hide ALL flames" description no longer mentions the removed fire trace.
- 移除：「诊断」里的三个排查用开关（加载确认弹窗、火焰追踪、深度取证）。
  之前开着其中哪个都不会出问题。「探针模式」保留。
- 「隐藏所有火焰」的说明不再提已经移除的火焰追踪。

1.0.29
- New: two fires that no switch could hide before now have their own switches:
  exploding barrels in the level, and a bolter round going off inside its
  target. Both are on by default (vanilla).
- 新增：两团此前任何开关都关不掉的火，现在各有一个开关：场景里被打爆的油桶，
  以及爆弹枪弹头打进目标后的延迟引爆。默认都开着（原版画面）。

1.0.28
- Fixed: some hidden effects that last the whole mission (foundry embers,
  cooling snow, soul effects) could come back after a while and follow a
  player around.
- 修复：一些持续整局的被隐藏特效（铸造厂余烬、冷却雪、灵魂特效）
  过一会儿会重新出现，并跟着玩家走。

1.0.27
- Fixed: "Hide ALL flames" missed flamer fire and lingering ground fire
  whenever their own switches were left on. It now hides every fire.
- Fixed: some effects attached to units stayed visible after being hidden.
- 修复：只要火兵火焰或持续地面火各自的开关还开着，「隐藏所有火焰」
  就管不到它们。现在它会隐藏全部火焰。
- 修复：一些挂在单位上的特效隐藏之后仍然可见。

1.0.26
- New: "Foundry map flames" hides the fire effects on the foundry maps (Forge,
  Cargo, Cooling): blazes, backdrop fires, ember-weather fireballs, rising
  embers and flame jets.
- New: "Carried flames" hides flames attached to units: the Skitarii Purgator
  servo-skull flamer and the Zealot preacher's holy-light glow. These could
  not be hidden before.
- Both new switches are on by default (vanilla).
- Changed: the low fog ring now follows steps and slopes and stops at walls.
- 新增：「铸造厂地图火焰」，隐藏铸造厂系列地图（锻炉、货运、冷却）上的火：
  成簇烈焰、远景大火、余烬火球、上升火星和喷火装置。
- 新增：「随身火焰」，隐藏挂在单位上跟着走的火：护教军「净化者」
  伺服颅骨的喷火，以及狂信传教士的「神圣之光」。这两样此前关不掉。
- 两个新开关默认都开着（原版画面）。
- 改动：低矮雾环现在会贴着台阶和斜坡，碰到墙就停。

1.0.25
- Changed: "Low Gas Cloud" now also covers the gas pool left by enemies that
  die under the Rotten Armour Havoc modifier. The option is off by default;
  you find it under Effect Replacement.
- 改动：「低矮毒气」现在也覆盖浩劫词条「腐化装甲」的敌人死后留下的那摊毒气。
  这个选项默认关闭，在「特效替换」里打开。

1.0.24
- Fixed: 1.0.22 and 1.0.23 filled the console with the same error every frame.
  It also kept range circles from being cleaned up or following their targets,
  and let ground fire outlast its damage. 1.0.21 and earlier were not
  affected.
- 修复：1.0.22 和 1.0.23 每一帧都在控制台里报同一个错误，还会让范围圈不清理、
  不再跟着目标走，地面火也比伤害持续得久。1.0.21 及更早的版本不受影响。

1.0.23
- Fixed: the grey smoke circle stayed on the ground after the smoke was gone.
  It now disappears together with the smoke.
- 修复：烟雾散了之后，地上的灰白圈还留着。现在圈和烟雾一起消失。

1.0.22
- New: an "Effect Replacement" group. These options change how an effect looks
  instead of hiding it.
- New: toxic gas can be drawn as a low cloud that hugs the ground, so you can
  see where the damage is instead of a tall cloud cut off by walls.
- New: ground fire can use a different flame material.
- New: the smoke grenade can be drawn as a low fog ring. It is separate from
  the grey circle and you can use both.
- New: "Player Fire Grenade" changes every part of your own Zealot fire
  grenade: the burst, the burning ground and the ring of flame around it. The
  default keeps the original look.
- Changed: the smoke circle is 15% smaller.
- Note: some replacement options need a hide switch to stay on. Each option's
  description says which one.
- 新增：「特效替换」分组，这里的选项改的是特效的样子，而不是隐藏它。
- 新增：毒气可以画成贴地的一层低矮毒气，看得清伤害范围，
  不再是一团被墙截断的高云。
- 新增：地面火可以换一种火焰素材。
- 新增：烟雾弹可以画成一圈贴地的雾，和灰白圈互相独立，可以同时用。
- 新增：「玩家火雷特效」，改掉你自己那颗狂信徒燃烧弹的全部特效：爆开、
  地面燃烧和火池边那一圈火。默认档保持原样。
- 改动：烟雾范围圈缩小 15%。
- 提醒：部分替换选项需要某个隐藏开关保持打开，每个选项的说明里都写了是哪个。

1.0.21
- Fixed: the charge effect on the Veteran power sword stayed stuck to your
  hand after you put the sword away.
- New: "Daemonhost effects", one switch for the fog at its ritual site, its
  glow, the screen distortion and frost when you get close, and its attack
  trails.
- 修复：老兵动力剑的充能特效在收刀之后还粘在手上。
- 新增：「恶魔宿主特效」，一个开关管住仪式点的雾、它身上的光罩、
  靠近时的屏幕扭曲和霜冻，以及它攻击时的拖尾。

1.0.20
- Fixed: the "Smite / lightning" switch also hid the ball your force staff
  fires on left click. The ball now has its own switch, "Force staff
  projectile".
- Fixed: "Force staff explosions" could not be turned off completely. It now
  hides the whole blast.
- New: "Force staff projectile impact" hides the burst where that ball lands.
- 修复：「电击与闪电」开关会把法杖左键打出的那颗球一起藏掉。
  现在这颗球有自己的开关「灵能法杖飞弹」。
- 修复：「力杖爆炸」关不干净，现在能把整个爆炸隐藏。
- 新增：「法杖飞弹命中特效」，隐藏那颗球落地时炸开的那一下。

1.0.19
- New: separate switches for three effects on enemies: psyker warp fire,
  ordinary burning and bleeding. Burning had no switch before. "Enemy buff
  glows" still covers warp fire and bleeding as well. Requested by
  VicariouslyHuman.
- 新增：敌人身上三种持续特效各有一个开关：灵能亚空间火、普通燃烧、流血。
  燃烧此前没有开关。「敌人增益光效」仍然同时管亚空间火和流血。由 VicariouslyHu
  man 提出。

1.0.18
- Fixed: a warning at startup, and the problem behind it: "Force-remove
  corpses" could leave some bodies behind. Thanks to VicariouslyHuman.
- Fixed: the smoke grenade and gas mine circles could all disappear at once.
- 修复：启动时的一条警告，以及它背后的问题：「尸体强制秒消失」
  可能漏掉一些尸体。感谢 VicariouslyHuman。
- 修复：烟雾弹和毒雷的圈偶尔会一次性全部消失。

1.0.17
- Fixed: the Remote Detonation lightning was still visible with the
  cyber-mastiff switch off. The switch now covers it and the crackle it leaves
  on enemies. The shout ability is not affected.
- 修复：关掉电狗开关后，「远程引爆」的闪电还看得见。
  现在这团闪电和它在敌人身上留下的电花都归电狗开关管。职业吼叫技能不受影响。

1.0.16
- Fixed: the cyber-mastiff switch now really removes the Remote Detonation
  blast.
- Changed: arc grenade and shock mine are now two separate switches. If you
  had the old combined switch off, check the new shock mine switch.
- 修复：电狗开关现在能真正去掉「远程引爆」的电爆。
- 改动：电弧手雷和电弧地雷拆成两个开关。之前关掉了旧的二合一开关的话，
  请检查一下新的电弧地雷开关。

1.0.15
- Fixed: the cyber-mastiff switch did not remove the electric crackle on the
  target it pounced. It does now, and the same crackle on enemies stunned by
  arc grenades or shock mines goes too. "Enemy buff glows" covers it as well.
- Changed: the arc grenade and shock mine switch no longer has a class tag in
  its name.
- 修复：电狗开关去不掉被扑目标身上的电花，现在可以了；
  被电弧雷或电弧地雷电晕的敌人身上的同一种电花也一并去掉。「敌人增益光效」
  开关也管它。
- 改动：电弧手雷与电弧地雷开关的名字不再带职业标注。

1.0.14
- Fixed: the immolation grenade switch did nothing to its burning patch while
  ground fire was set to show. The patch now follows the immolation grenade
  switch.
- New: the Arbites arc grenade switch also covers the deployed shock mine, and
  is renamed "Arc grenade & shock mine (Arbites)".
- New: "Cyber-mastiff pounce blast (Arbites)" in the Explosions group.
- Fixed: the explosion summary in the mod's log could mark an explosion as
  hidden when it was shown.
- 修复：地面火设为显示时，灼热手雷开关对它的燃烧区不起作用。
  现在燃烧区跟着灼热手雷开关走。
- 新增：法务官的电弧手雷开关也覆盖布设的电弧地雷，改名为「电弧手雷与电弧地雷（
  法务官）」。
- 新增：「爆炸」分组的「电狗扑击电爆（法务官）」。
- 修复：mod 日志里的爆炸汇总可能把实际显示了的爆炸标成已隐藏。

1.0.13
- New: "Arc grenade explosion (Arbites)" hides the flash when an arc grenade
  goes off. Damage, stagger and sound are unchanged. Requested on Nexus.
- New: "Immolation grenade fire (Zealot)" hides the immolation grenade's burst
  and the fire it leaves on the ground, without touching other fire. That fire
  could not be hidden before. Requested on Nexus.
- Fixed: "Player grenade explosions" missed the flash of the Veteran stun
  grenade.
- 新增：「电弧手雷爆炸（法务官）」，隐藏电弧手雷起爆时的电光。伤害、硬直、
  声音照旧。来自 N 网玩家请求。
- 新增：「灼热手雷火焰（狂信徒）」，隐藏灼热手雷的爆开和它留在地上的火，
  不影响别的火。那片火此前关不掉。来自 N 网玩家请求。
- 修复：「玩家手雷爆炸」漏掉了老兵眩晕雷的爆炸闪光。

1.0.12
- Fixed: a crash to desktop after a mission when loading back into the
  Mourningstar, most often after fire-heavy Havoc games.
- Fixed: an error on startup or on some levels saying a particle effect was
  not loaded. The original effect is shown instead.
- 修复：任务结束回晨星号时可能闪退，火焰多的浩劫局最常见。
- 修复：启动时或部分关卡报「粒子特效未加载」。现在会直接显示原版特效。

1.0.11
- Fixed: "Fire staff palm charge" now really removes the flame in your palm.
- Fixed: with Psyker Flame Tint installed, neither mod could remove the palm
  flame. The two no longer get in each other's way.
- 修复：「火杖手心充能」现在能真正去掉手心那团火。
- 修复：和灵能火焰调色 mod 一起装时，两边都去不掉手心火。
  现在两个 mod 不再互相干扰。

1.0.10
- Cleaned up the wording of several option descriptions. No behaviour changes.
- 整理了若干设置说明的措辞，行为没有变化。

1.0.9
- Fixed: the psyker bubble shield dome was never actually hidden. It is now
  (visual only).
- Changed: the switch is renamed "Bubble shield VFX" and works like every
  other switch: ON shows the effect, OFF hides it.
- Changed: the ground circle is now its own switch, "Bubble shield range
  circle", under Range circles and colours.
- Note: your old bubble shield setting is back to default. Set it again if you
  had it off.
- 修复：灵能圆盾的护罩泡其实一直没被隐藏，现在可以了（只改视觉）。
- 改动：开关改名为「圆盾特效」，和其它开关同一个方向：开 = 显示，关 = 隐藏。
- 改动：地面范围圈拆成独立开关「圆盾范围圈」，放在「范围圈与圈颜色」里。
- 注意：原来的圆盾设置回到默认，之前关掉过的需要重新设一次。

1.0.8
- Fixed: a crash that could happen during a mission while ground fire was
  being cleaned up.
- New: leaking scenery tanks (drug lab and filtration tanks) now get a range
  circle, using the Tox range circle switch and colour.
- 修复：任务中清理地面火时可能出现的崩溃。
- 新增：场景里泄漏的毒罐（毒品实验室罐、过滤罐）现在会画范围圈，
  沿用「毒素范围圈」的开关和颜色。

1.0.7
- Fixed: the Arbites shock maul left a trail of stuck arcs and lights while
  moving, with harsh black flickering when you stood in them.
- New: "Shock maul electric arcs" (Gunfire group, on by default) hides the
  arcs on the weapon, the special attack shock, the push follow-up and the
  impact flash. Damage and sound are unchanged.
- 修复：法务官震慑锤移动时会拖出一串卡住的电弧和光源，站进去还会刺眼地黑闪。
- 新增：「震慑锤电弧特效」（枪口火光分组，默认开），隐藏武器上的电弧、
  特殊攻击电击、推击跟进和命中闪光。伤害与声音不变。

1.0.6
- Note: the flamer switches were reorganised and your old flamer settings are
  reset. There are now four: spray and ground fire, each for Renegade and for
  Cultist flamers.
- New: "Keep enemy tracers / gun lines" (Enemies group, on by default). Enemy
  laser beams and tracers stay visible even with beams or muzzle flashes
  hidden, because they tell you when to dodge.
- Fixed: a crash when leaving a mission or switching menus.
- Fixed: warnings spamming the chat.
- Fixed: immolation grenade and flamer backpack pools could not be hidden.
- Fixed: poxburster circles did not show in online games.
- Fixed: circles did not show on stairs and slopes.
- Fixed: standing in a circle lit up your own weapon.
- Fixed: Cultist flamer ground fire showed as red fire instead of green.
- Fixed: flamer ground fire kept showing after its switch was turned off.
- Fixed: fire and its circle now disappear together when the damage ends.
- Changed: flamer ground fire is drawn as low flat flames instead of a tall
  wall, so you can see through it.
- Changed: circles follow the fire and extend to cover the whole burning area.
- 注意：火兵相关开关重新整理过，旧的火兵设置会回到默认。现在是四个：
  喷火和地面火，各分普通火兵与毒火兵。
- 新增：「保留敌方弹道（枪线 / 曳光）」（敌人分组，默认开）。
  就算隐藏了光束和枪口火光，敌人的激光枪线和曳光也保留，那是躲避的主要提示。
- 修复：退出任务或切换界面时崩溃。
- 修复：聊天框刷屏的警告。
- 修复：灼热手雷和火兵背包火池关不掉。
- 修复：联机局里自爆怪范围圈不显示。
- 修复：圈在台阶和斜坡上不显示。
- 修复：站在圈里时自己的武器被照亮。
- 修复：毒火兵的地面火显示成红火而不是绿火。
- 修复：关掉开关后火兵地面火还在显示。
- 修复：火焰和它的圈现在在伤害结束时一起消失。
- 改动：火兵地面火画成低矮平铺的火焰，不再是一堵火墙，看得透。
- 改动：圈会跟着火走，自动补齐，整片燃烧区域都有标记。

1.0.5
- New: "Force-remove corpses" (Corpses group, off by default). Enemy bodies
  vanish the moment they die, whatever your corpse settings are. Beast of
  Nurgle and the Twins are left alone.
- New: "Helbore charge glow and smoke" hides the orb and smoke while charging
  a Helbore lasgun. Servo-skull lasguns are not affected.
- New: "Plasma gun hit flash and smoke" hides the impact flash, the
  charged-shot burst and the exit flash for both marks. Damage, sound and
  screen shake are unchanged. Enemy plasma gunners are not affected.
- 新增：「尸体强制秒消失」（尸体分组，默认关）。敌人一死尸体就消失，
  不管你其它尸体设置怎么设。纳垢兽和双子除外。
- 新增：「圣杯激光枪充能光球与烟」，隐藏圣杯充能时的光球和烟。
  伺服颅骨的激光枪不受影响。
- 新增：「等离子枪命中闪光与烟」，两个型号通用，隐藏命中闪光、
  充能弹命中和贯穿出口闪光。伤害、声音、屏幕震动不变，敌方等离子兵不受影响。

1.0.4
- Fixed: in multiplayer the daemonhost circle kept changing size and colour.
  The wake circle is now a steady violet ring until the daemonhost actually
  wakes.
- Fixed: the Veteran smoke grenade circle was about 25% too wide (10 m, now
  7.5 m).
- 修复：多人局里恶魔宿主的圈会不停变大变小、变色。现在唤醒圈是固定的紫色圈，
  直到宿主真正醒来。
- 修复：老兵烟雾弹的圈比实际烟雾大了约 25%（10 米改为 7.5 米）。

1.0.3
- New: daemonhost circles. A wake-range circle turns from yellow to orange to
  red as it gets angrier, and an aura circle follows it and switches to your
  danger colour when it wakes.
- New: a poxburster blast circle that follows the poxburster even when it is
  pushed or flung.
- New: explosive and fire barrels show their real blast radius once lit.
- New: lingering ground fire (fire grenades, enemy incendiaries, barrel fires)
  is drawn as low flat flames and disappears the moment its damage ends.
- Fixed: turning off "Fire grenade burst flames" no longer hides lingering
  ground fire.
- Fixed: the poxburster death burst now follows "Enemy death bursts" instead
  of the poxwalker switch.
- Fixed: the Havoc corruption puddle circle now sits on the puddle's edge. New
  circles for barrel fire pools, corruptor pools and Beast of Nurgle slime.
- 新增：恶魔宿主危险圈。唤醒范围圈随怒气从黄变橙再变红；光环圈跟着宿主走，
  它一醒就切成你设定的危险色。
- 新增：自爆怪爆炸范围圈，被推飞也跟着走。
- 新增：爆炸桶和燃烧桶点燃后显示真实爆炸范围。
- 新增：持续地面火（火雷、敌方燃烧弹、燃烧桶余火）画成低矮平铺的火焰，
  伤害一结束就消失。
- 修复：关掉「燃烧弹爆开火焰动画」不再连带隐藏持续地面火。
- 修复：自爆怪死亡爆裂改归「敌人死亡爆裂」管，不再跟着瘟疫行者开关走。
- 修复：浩劫腐化液的圈现在正好压在液体边缘。新增燃烧桶火池、
  腐化桶和纳垢兽黏液的圈。

1.0.2
- Fixed: turning off "Ground fire" no longer hides flamer ground fire, which
  now follows the flamer switches. It does hide the enemy fire grenade's
  ground fire.
- New: "Flamer ground fire circle", a red circle around flamer ground fire
  with adjustable colour.
- New: "Flamer path hint (fire cone)", on by default, keeps the fire cone
  visible so you can see where the spray goes.
- New: "Flamer ground liquid" hides the liquid layer under flamer ground fire.
- 修复：关掉「地面火焰」不再误关火兵的地面火，它现在跟着火兵开关走；
  敌方火雷的地面火会一起隐藏。
- 新增：「火兵地面火圈」，在火兵地面火周围画红圈，颜色可调。
- 新增：「火兵喷火路径提示」（默认开），关了火兵开关也保留喷火锥，
  看得到往哪喷。
- 新增：「火兵地面液体」，隐藏火兵地面火下面那层液体。

1.0.1
- New: "Missile launcher booms (Boom Bringer)" in the Explosions group hides
  the Hive Scum rocket launcher's explosion, muzzle flash and trail.
- 新增：「爆炸」分组的「导弹发射器爆炸（Boom Bringer）」，
  隐藏巢都渣滓火箭筒的爆炸、枪口闪光和尾迹。

1.0.0 (first release / 首发)
- 70+ toggles across 18 groups: explosions, fire, toxic gas, Nurgle, sniper
  lasers, psyker, screen effects, blood, gunfire, enemies, player, ambient,
  impacts, smoke grenade and range circles.
- Range circles with R/G/B colour sliders for liquid areas, the smoke grenade
  and the psyker bubble shield.
- Fire is split into "Ground fire" and "Fire grenade burst flames".
- Ogryn explosions have their own switches, and "Grenade explosions" covers
  only the grenades you throw.
- Probe mode lists the names of the effects seen in a mission; the debug
  export writes every switch value to the log.
- 70 多个开关、18 个分组：爆炸、火焰、毒气、纳垢、狙击红线、灵能、屏幕特效、
  血液、枪口、敌人、玩家、环境、撞击、烟雾弹、范围圈。
- 范围圈颜色可调（R/G/B）：液体区域、烟雾弹、灵能罩子。
- 火焰拆成「持续地面火区」和「燃烧弹爆开火焰动画」两个开关。
- 欧格林爆炸单独控制，「手雷爆炸」只管你自己丢的手雷。
- 探针模式列出一局里出现过的特效名，调试导出把所有开关的值写进日志。

Feedback / 反馈
---------------

Discord: https://discord.gg/XQHduCapd
QQ 群 / QQ group: 611624374
