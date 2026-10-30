local VoxCasterExpedition = {}

-- These match scanner_map_greek_01 through scanner_map_greek_24. Latin
-- lookalikes are intentional so the chat label resembles the scanner glyph.
local TARGET_GLYPHS = {
	"A", "B", "Γ", "Δ", "E", "Z", "H", "Θ",
	"I", "K", "Λ", "M", "N", "Ξ", "O", "Π",
	"P", "Σ", "T", "Y", "Φ", "X", "Ψ", "Ω",
}

local TARGET_MESSAGE_TEMPLATES = {
	"+!+ T4RGET : %s +!+",
	"::: T4RGET: %s :::",
	"~~ tARG3T : %s ~~",
	"[V0X] T4RGET // %s",
	"Σ:: T4RGET : %s ::Σ",
	"++ NAV-T4RGET [%s] ++",
}

function VoxCasterExpedition.glyph_for_level(level_index)
	if type(level_index) ~= "number" then
		return nil
	end

	return TARGET_GLYPHS[1 + level_index % #TARGET_GLYPHS]
end

function VoxCasterExpedition.target_label(registered_opportunities, selected_level_index)
	if type(registered_opportunities) ~= "table" then
		return nil
	end

	local location_index = 0
	for level_index in pairs(registered_opportunities) do
		location_index = location_index + 1
		if level_index == selected_level_index then
			local glyph = VoxCasterExpedition.glyph_for_level(level_index)
			return glyph and glyph .. tostring(location_index) or nil
		end
	end

	return nil
end

function VoxCasterExpedition.selected_target(handler, selected_level_index)
	if type(handler) ~= "table" or type(selected_level_index) ~= "number" then
		return nil
	end

	local opportunities = type(handler.get_registered_opportunities) == "function" and handler:get_registered_opportunities()
	local opportunity_label = VoxCasterExpedition.target_label(opportunities, selected_level_index)
	if opportunity_label then
		return opportunity_label
	end

	local extractions = type(handler.get_registered_extractions) == "function" and handler:get_registered_extractions()
	if type(extractions) == "table" and extractions[selected_level_index] then
		return "EXTRaCT"
	end

	local exits = type(handler.get_registered_exits) == "function" and handler:get_registered_exits()
	if type(exits) == "table" and exits[selected_level_index] then
		return "D00R"
	end

	return nil
end

function VoxCasterExpedition.target_message(target, random)
	if type(target) ~= "string" or target == "" then
		return nil
	end

	random = random or math.random
	local index = math.floor(random() * #TARGET_MESSAGE_TEMPLATES) + 1
	if index > #TARGET_MESSAGE_TEMPLATES then
		index = #TARGET_MESSAGE_TEMPLATES
	end

	return string.format(TARGET_MESSAGE_TEMPLATES[index], target)
end

VoxCasterExpedition.TARGET_MESSAGE_TEMPLATES = TARGET_MESSAGE_TEMPLATES

return VoxCasterExpedition
