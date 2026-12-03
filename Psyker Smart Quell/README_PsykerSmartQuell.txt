PsykerSmartQuell v1.0.14 使用说明 / Read Me

【中文】

本 mod 已把 Warp God（灵能者优化）与 SmartQuell（火杖智能散热）合并为一个包。
启用本 mod 时，请停用旧 Warp God 和 SmartQuell。

原作者：Kevinna（Warp God，与 CrazyMonkey 合作）
整合与优化：josef0464（B站、抖音）
反馈：Discord https://discord.gg/XQHduCapd ；QQ 611624374

安装
把 PsykerSmartQuell 文件夹放进 Darktide 的 mods 目录。
本 mod 会改输入层，请排在输入类 mod（例如 Skitarius）之后加载。
在 mods/mod_load_order.txt 中加入 PsykerSmartQuell 后重启游戏。

功能
防自爆：到防自爆线就停火并散热。
火杖智能散热：喷完才判断散热，减少散热打断喷火。
全武器自动散热：法杖、灵能剑、巨剑、决斗剑、闪击等，到线就散热。
火 / 毒气处理：火里不散热；毒气里散到下限为止。
凝视 / 亚空间解放：不会自爆期间不散热、不拦攻击；结束前可提前散热。
极限散热：可选无视下限，只保留 5% 硬安全线。
格挡切枪：按住右键格挡时按切枪键，临时松一格格挡让切枪通过。

本次更新
1.0.10：紧急散热改成危机降到安全线就停，不再固定按满一段时间，法杖右键不会一直起不来。
1.0.11：散热时身边出现自爆怪会先让位，停下来配合推击，不锁视角也不锁武器。
1.0.12：修正借闪击槽散热后切回时可能切错武器、导致武器来回切换的问题。
1.0.13：按住右键蓄力时，不会再突然打出一发普通火焰喷发。
1.0.14：简介压成一句话，作者信息统一。

默认设置
自动散热线 96%
防自爆线 97%
危机值不低于 84%
火杖上限 96%
散热时长 0.5 秒
极限散热 关
自动开启凝视大招 关
自动刺耳尖啸 关
写诊断日志 关



【English】

This mod merges Warp God (Psyker optimization) and SmartQuell (smart staff quelling) into one package.
Disable the old Warp God and SmartQuell entries when enabling this mod.

Original author: Kevinna (Warp God, with CrazyMonkey)
Integration and optimization: josef0464 (Bilibili, Douyin)
Feedback: Discord https://discord.gg/XQHduCapd ; QQ 611624374

Install
Put the PsykerSmartQuell folder into Darktide's mods directory.
This mod touches the input layer; load it after input mods such as Skitarius.
Add PsykerSmartQuell to mods/mod_load_order.txt and restart the game.

Features
Anti self-explosion: stops firing and quells at the emergency line.
Smart staff quelling: decides after a full burst, waits for the current flame burst to finish before normal quelling.
Auto quell for all weapons: staves, force swords, greatswords, duelling swords, blitz abilities, etc.
Fire / toxic gas handling: no quelling in fire; in toxic gas quell down to the floor.
Gaze / unbounded: does not auto-quell or suppress attacks during the no-explosion phase; optional pre-end quell.
Extreme quell: optional ignore floor, keeping only the 5% hard safety line.
Block + weapon swap: pressing a swap key while blocking briefly releases block so the swap goes through.

Changes
1.0.10: emergency vent now stops as soon as peril drops to the safe line instead of holding for a fixed time, so the staff right-click no longer stays unresponsive.
1.0.11: when a Poxburster shows up nearby during venting, the mod steps aside so you can push it, blocking neither your view nor your weapon.
1.0.12: fixed a case where borrowing the blitz slot for quelling could return you to the wrong weapon and make your weapon flip back and forth.
1.0.13: while charging with the right mouse button held, a normal flame burst no longer fires by itself.
1.0.14: mod page description shortened to one line, author line unified.

Defaults
Auto quell line 96%
Emergency line 97%
Peril floor 84%
Staff ceiling 96%
Vent hold 0.5 s
Extreme quell off
Auto gaze off
Auto shriek off
Debug log off


