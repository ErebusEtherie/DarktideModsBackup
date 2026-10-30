local mod = get_mod("keystone_blitz_bars")

-- Ensure the shared base class is defined first
require("keystone_blitz_bars/scripts/mods/keystone_blitz_bars/UI/UI_elements")

local HudElementKbbBlitz = class("HudElementKbbBlitz", "HudElementKbb")

HudElementKbbBlitz.init = function (self, parent, draw_layer, start_scale)
	self._bar_kind = "blitz"

	HudElementKbbBlitz.super.init(self, parent, draw_layer, start_scale)
end

return HudElementKbbBlitz
