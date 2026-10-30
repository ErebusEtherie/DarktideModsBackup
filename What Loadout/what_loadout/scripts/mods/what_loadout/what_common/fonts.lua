-- Shared What-mod helpers for validated font settings and widget styles.
-- Font choices, setting ids, and per-view defaults stay with each mod.
local Fonts = {
	API_VERSION = 1,
}

function Fonts.selected(mod, setting_id, allowed, fallback)
	if type(allowed) ~= "table" then return fallback end
	local get = mod and mod.get
	if type(get) ~= "function" then return fallback end

	local ok, value = pcall(get, mod, setting_id)
	return ok and allowed[value] and value or fallback
end

function Fonts.resolve(mod, setting_id, allowed, fallback, default_font)
	local selected = Fonts.selected(mod, setting_id, allowed, fallback)
	if selected == fallback and default_font ~= nil then return default_font end
	return selected
end

function Fonts.apply(widget, style_id, font_type)
	local style = widget and widget.style and widget.style[style_id]
	if not style or font_type == nil then return false end
	style.font_type = font_type
	return true
end

return Fonts
