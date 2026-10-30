local VoxCasterClassTransform = {}

local MAX_CHAT_BYTES = 240
local triggers = {
	gg = "gg", ["good game"] = "gg", ["well played"] = "gg", wp = "gg", ggwp = "gg",
	nt = "nt", ["nice try"] = "nt", ["good effort"] = "nt",
	hello = "hello", hi = "hello", greetings = "hello",
	cya = "cya", bye = "cya", goodbye = "cya",
	thanks = "thanks", ["thank you"] = "thanks", thankyou = "thanks",
	yes = "affirmative", yep = "affirmative", yeah = "affirmative", affirmative = "affirmative",
	no = "negative", nope = "negative", nah = "negative", negative = "negative",
	oops = "apology", ["my bad"] = "apology", sorry = "apology", apologies = "apology",
	omni = "praise", omnissiah = "praise", ["praise the omnissiah"] = "praise",
	praise = "praise", emp = "praise", emperor = "praise", emprah = "praise", ["praise the emperor"] = "praise", ["for the emperor"] = "praise",
	welcome = "welcome", ["you're welcome"] = "welcome", ["youre welcome"] = "welcome", yw = "welcome",
	afk = "afk",
	brb = "brb",
	gogo = "move", gogogo = "move", run = "move",
}

local function choice(values, random)
	local index = math.floor(random() * #values) + 1
	return values[math.min(index, #values)]
end

local function prefab_choice(values, random, last_prefab_messages, group_id)
	local index = math.floor(random() * #values) + 1
	index = math.min(index, #values)
	local message = values[index]
	if last_prefab_messages and #values > 1 and message == last_prefab_messages[group_id] then
		index = index % #values + 1
		message = values[index]
	end
	if last_prefab_messages then
		last_prefab_messages[group_id] = message
	end
	return message
end

local function apply_case(text, mode)
	if mode == "upper" then
		return string.upper(text)
	elseif mode == "lower" then
		return string.lower(text)
	elseif mode == "sentence" then
		return (text:gsub("^%s*%l", string.upper, 1))
	end
	return text
end

function VoxCasterClassTransform.transform(text, profile, options, random)
	if type(text) ~= "string" or text == "" or text:match("^%s*$") or text:match("^%s*/") then
		return text
	end

	options = options or {}
	random = random or math.random
	local trimmed = text:match("^%s*(.-)%s*$")
	local group_id = triggers[string.lower(trimmed)]
	if options.prefab_messages_enabled and group_id and options.presets and options.presets[group_id] then
		local messages = profile.presets and profile.presets[group_id]
		if messages then
			return prefab_choice(messages, random, options.last_prefab_messages, group_id)
		end
	end

	if not options.text_conversion_enabled or not profile.free_text_transform then
		return text
	end

	local result = apply_case(text, profile.case)
	if profile.terminal and not result:match("[.!?]%s*$") then
		result = result .. profile.terminal
	end
	local intensity = math.max(0, math.min(100, tonumber(options.artifact_intensity) or 0))
	if profile.wrappers and random() < intensity / 200 then
		local wrapper = choice(profile.wrappers, random)
		if #result + #wrapper[1] + #wrapper[2] <= MAX_CHAT_BYTES then
			result = wrapper[1] .. result .. wrapper[2]
		end
	end
	return result
end

function VoxCasterClassTransform.target_message(target, profile, random)
	if type(target) ~= "string" or target == "" or not profile or not profile.target_templates then
		return nil
	end

	random = random or math.random
	return string.format(choice(profile.target_templates, random), target)
end

return VoxCasterClassTransform
