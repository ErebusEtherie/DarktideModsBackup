CrypticForceFieldAuto v1.0.5，作者：B站、抖音 josef0464

力场护盾自动开启

护教军的闪击「集成式折射发射器」只挡远程。被一群远程怪压着打时，手按往往来不及。这个 mod 会在你已经被打掉足够多血的时候替你按闪击，把护盾开起来。

判据是三条一起满足：韧性与生命值合起来掉到阈值或更低、最近 1.5 秒内合起来掉得够多、这段时间确实挨了远程攻击。零星一枪不会触发，纯近战也不会。

开过一次以后会上锁，必须等韧性与生命值合起来重新回满，才会允许下一次自动开，免得短时间内连着烧掉几层充能。


装法

1. 解压，把 CrypticForceFieldAuto 文件夹放进 <游戏目录>\mods\
2. 在 <游戏目录>\mods\mod_load_order.txt 最下面加一行：CrypticForceFieldAuto
3. 重启游戏。


设置

自动开盾：默认开。
合计阈值：默认 50。把韧性条和生命值当成一条总量，合计掉到这个百分比或更低才会开盾。
合计损失门槛：默认 15。最近 1.5 秒内合起来被打掉这么多才算火力猛。
至少保留充能：默认 0 层，可选留 1 层或 2 层。
写诊断日志：默认关。打开后每次开盾都会记录到 mods\CrypticForceFieldAuto\logs\。


出问题了怎么看

在设置里勾上「写诊断日志」，再打几局。游戏目录 mods\CrypticForceFieldAuto\logs\ 里会有日志，每次开盾记一行，还有护盾什么时候开始、什么时候结束。反馈的时候把最新那份发过来。


联机

全部在本机输入层完成，按的是游戏原版闪击键，走原版技能流程。官方服务器的任务里也能用，队友不用装。它不改游戏数据。


更新日志

1.0.4
改成韧性和生命值合起来算一个总量，不再只看韧性。阈值和损失门槛都按这个总量算。

1.0.0
首发。


English

CrypticForceFieldAuto v1.0.5, author: Bilibili, Douyin: josef0464

Auto Force Field

The Adeptus Mechanicus force field blitz only stops ranged attacks. When a group of ranged enemies is pouring fire into you, pressing it in time is hard. This mod presses the blitz for you once you have already lost enough toughness and health.

Three things must all be true: toughness plus health added together are at or below your threshold, that combined pool has dropped enough within the last 1.5 seconds, and you were actually hit by ranged fire in that window. A stray shot will not trigger it, and neither will melee only.

After the shield is raised once, it locks and will not fire again until toughness plus health are back to full, so it cannot burn several charges in a row.


Install

1. Unzip and put the CrypticForceFieldAuto folder into your game's mods folder.
2. Add a line CrypticForceFieldAuto at the bottom of mods\mod_load_order.txt.
3. Restart the game.


Settings

Auto raise the shield: on by default.
Combined threshold: 50 by default. Toughness and health are treated as one pool; the shield may be raised at or below this percentage of that pool.
Combined loss threshold: 15 by default. How much of that pool must be lost within 1.5 seconds to count as heavy fire.
Charges to keep: 0 by default; you can keep 1 or 2 charges instead.
Write diagnostic log: off by default. When on, every activation is written to mods\CrypticForceFieldAuto\logs\.


If something goes wrong

Turn on Write diagnostic log and play a few missions. Log files appear in mods\CrypticForceFieldAuto\logs\ in your game folder, one line per activation plus when the shield started and ended. Send the newest file when you report a problem.


Online

Everything happens in your own input layer: it presses the vanilla blitz key and goes through the normal ability flow. It works in missions on the official servers, teammates need nothing, and it does not change game data.


Changelog

1.0.4
Toughness and health are now counted as one combined pool instead of toughness alone. Both the threshold and the loss threshold use that pool.

1.0.0
First release.


反馈 Feedback

Discord: https://discord.gg/XQHduCapd
QQ 群 QQ group: 611624374
