-- CrypticForceFieldAuto v1.0.5 力场护盾自动开启
-- 作者：B站、抖音 josef0464
-- 反馈：Discord https://discord.gg/XQHduCapd  QQ 群 611624374
return {
	mod_name = { en = "Auto Force Field", ["zh-cn"] = "力场护盾自动开启" },
	mod_description = {
		en = "Raises the force field automatically when you run low.\nAuthor: Bilibili / Douyin josef0464",
		["zh-cn"] = "见底时自动开力场护盾。\n作者：B站、抖音 josef0464",
	},

	auto_cast_enabled = { en = "Auto raise the shield", ["zh-cn"] = "自动开盾" },
	auto_cast_enabled_description = {
		en = "When toughness plus health are at or below the threshold, enough of it has been lost in the last 1.5 seconds, and you were hit by ranged fire in that time, the blitz is pressed for you.",
		["zh-cn"] = "韧性条和生命值合起来掉到阈值或更低、最近 1.5 秒掉得够多、并且这段时间确实挨了远程攻击时，替你按闪击键开盾。",
	},

	combined_threshold = { en = "Combined threshold", ["zh-cn"] = "合计阈值" },
	combined_threshold_description = {
		en = "Toughness and health are added up as one pool. This is the percentage of that pool (the number itself, 5 to 95) at or below which the shield may be raised. 50 means half of toughness plus health is gone.",
		["zh-cn"] = "把韧性条和生命值当成一条总量来算。合计掉到这个数值或更低才会开盾。填的是百分比数字（5 到 95），比如 50 就是韧性和生命加起来已经掉掉一半。",
	},

	combined_drop_threshold = { en = "Combined loss threshold", ["zh-cn"] = "合计损失门槛" },
	combined_drop_threshold_description = {
		en = "How much of that combined pool must be lost within 1.5 seconds before it counts as heavy fire. A stray shot will not reach it.",
		["zh-cn"] = "最近 1.5 秒内韧性和生命合起来被打掉多少才算「大量持续射击」。零星一枪达不到这个数。",
	},

	keep_charges = { en = "Charges to keep", ["zh-cn"] = "至少保留充能" },
	keep_charges_description = {
		en = "The shield will not be spent down past this many charges.",
		["zh-cn"] = "开盾后至少还留这么多层充能，不会被自动用光。",
	},
	keep_charges_0 = { en = "0 (use all three)", ["zh-cn"] = "0 层（用光为止）" },
	keep_charges_1 = { en = "1", ["zh-cn"] = "1 层" },
	keep_charges_2 = { en = "2", ["zh-cn"] = "2 层" },

	debug_log = { en = "Write diagnostic log", ["zh-cn"] = "写诊断日志" },
	debug_log_description = {
		en = "Writes every shield activation and the shield start and end into mods\\CrypticForceFieldAuto\\logs. Send the newest file to the author if something goes wrong.",
		["zh-cn"] = "把每次开盾、护盾起止写到 mods\\CrypticForceFieldAuto\\logs，出问题时把最新那份发给作者。",
	},
}
