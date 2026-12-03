-- All user-facing texts are DRAFTS for the author to polish before release.
-- House localization format (shadow_bot baseline): key -> { en = "...", ["zh-cn"] = "..." }.

return {
	mod_name = {
		en = "Havoc Tally",
		["zh-cn"] = "浩劫场次",
	},
	mod_description = {
		-- EN: DRAFT for Nexus release, awaiting author's final wording.
		en = "Displays each player's completed Havoc mission count as an extra number extending True Level's level display. Counts of other Havoc Tally users are shared through the game's own presence channel. Requires True Level.",
		-- zh-cn: finalized by the author on 2026-11-11.
		["zh-cn"] = "在等级后面显示每名玩家已完成的浩劫任务场数，在TrueLevel后扩展显示数字。与其他装了本mod的玩家浩劫场数通过游戏在线状态通道互通。需要 True Level。",
	},
	settings_group = {
		en = "Havoc Tally",
		["zh-cn"] = "浩劫场次",
	},
	settings_group_description = {
		en = "Display and sharing of completed Havoc mission counts.",
		["zh-cn"] = "浩劫完成场次的显示与分享。",
	},
	show_tally = {
		en = "Show tally",
		["zh-cn"] = "显示场次",
	},
	show_tally_description = {
		en = "Append the completed Havoc mission count after the level text, as part of True Level's suffix.",
		["zh-cn"] = "在等级文本后面追加已完成的浩劫任务场数。",
	},
	share_tally = {
		en = "Share my count",
		["zh-cn"] = "分享我的场数",
	},
	share_tally_description = {
		en = "Publish your own count through the game's presence channel so other Havoc Tally users can see it.",
		["zh-cn"] = "通过游戏自带的在线状态通道发布你自己的场数，供其他装了本 mod 的玩家查看。",
	},
	hide_zero = {
		en = "Hide zero counts",
		["zh-cn"] = "隐藏零场",
	},
	hide_zero_description = {
		en = "Do not show a tally for players with 0 completed Havoc missions.",
		["zh-cn"] = "对完成 0 场浩劫的玩家不显示场次。",
	},
	tally_symbol = {
		en = "Symbol",
		["zh-cn"] = "符号",
	},
	tally_symbol_description = {
		en = "Symbol shown after the number.",
		["zh-cn"] = "显示在数字后面的符号。",
	},
	tally_symbol_times = {
		en = "x (87x)",
		["zh-cn"] = "x（87x）",
	},
	tally_symbol_none = {
		en = "None (87)",
		["zh-cn"] = "无（87）",
	},
	tally_color = {
		en = "Color",
		["zh-cn"] = "颜色",
	},
	tally_color_description = {
		en = "Color of the tally number. Default follows the surrounding text.",
		["zh-cn"] = "场次片段的颜色。默认跟随周围文字。",
	},
	tally_color_default = {
		en = "Default",
		["zh-cn"] = "默认",
	},
	tally_color_pale_golden_rod = {
		en = "Pale gold",
		["zh-cn"] = "淡金色",
	},
	tally_color_white = {
		en = "White",
		["zh-cn"] = "白色",
	},
}
