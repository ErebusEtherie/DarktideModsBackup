local mod = get_mod("strategium")

--[[
	What the Strategium's own drawing reads from the theme (strategium_theme).

	The accent: everything that marks "something here" is painted in it, every
	frame: the edge on rooms where something waits, the click flash, contract
	marks, gold status lines, the event's numbers, next reward and bar, the
	Maelstrom pop-up's modifiers, the focused room. It is the game's gold
	edge, gold text and gold bar carried over to the theme's highlight, so a
	silver theme paints silver where the game would paint gold. With the
	highlight set to the operative's class, it follows the operative shown.

	The scan line: off, faint or normal, from the theme.
--]]

local Look = {}

local Theme

Look.set_deps = function (deps)
	Theme = deps.theme
end

local GOLD = {
	edge = {
		255,
		250,
		189,
		73,
	},
	text = {
		255,
		226,
		199,
		126,
	},
	bar = {
		255,
		218,
		165,
		32,
	},
}

-- The live accent. Passes copy from these tables every frame; apply() copies
-- into them, never replaces them.
Look.accent = {
	edge = table.clone(GOLD.edge),
	text = table.clone(GOLD.text),
	bar = table.clone(GOLD.bar),
}

-- Gradient and leading-edge alpha of the scan line; nil is off.
local SCANS = {
	faint = {
		12,
		24,
	},
	normal = {
		26,
		52,
	},
}

Look.SCANS = SCANS

-- gradient alpha, line alpha; nil when the scan line is off.
Look.scan = function ()
	local choice = Theme and Theme.current and Theme.current.scan_line or "faint"

	if choice == "off" then
		return nil
	end

	local alphas = SCANS[choice] or SCANS.faint

	return alphas[1], alphas[2]
end

-- The accent for the theme now in force (Theme.update keeps it current,
-- class highlight included).
Look.apply = function ()
	local source = Theme and Theme.current and Theme.accent() or GOLD

	for kind, color in pairs(source) do
		local target = Look.accent[kind]

		if target then
			for i = 1, 4 do
				target[i] = color[i]
			end
		end
	end
end

return Look
