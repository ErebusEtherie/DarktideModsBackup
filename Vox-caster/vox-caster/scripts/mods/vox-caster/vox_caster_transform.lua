local VoxCasterTransform = {}

local MAX_ARTIFACT_BYTES = 48
local MAX_CHAT_BYTES = 240

local LEET = {
	A = {"4", "Δ", "Λ"}, a = {"4", "Δ", "Λ"},
	B = "8", b = "8",
	E = {"3", "Σ"}, e = {"3", "Σ"},
	G = "6", g = "6",
	I = "1", i = "1",
	O = {"0", "Ω"}, o = {"0", "Ω"},
	S = "5", s = "5",
	T = "7", t = "7",
	Z = "2", z = "2",
}

local WRAPPERS = {
	{prefix = "++ ", suffix = " ++"},
	{prefix = "[V0X] ", suffix = ""},
	{prefix = "<<< ", suffix = " >>>"},
	{prefix = "[:: ", suffix = " ::]"},
	{prefix = "Σ ", suffix = " Σ"},
	{prefix = "Ω ", suffix = " Ω"},
	{prefix = "||| ", suffix = " |||"},
}

local STANDARD_WRAPPER_COUNT = 6
local GROUPED_PIPE_THRESHOLD = 75
local LOW_SLIDER_ANCHOR = 10
local SLIDER_MIDPOINT = 50
local LEET_LOW_INTENSITY = 10
local ARTIFACT_LOW_INTENSITY = 5
local LEET_MIDPOINT_INTENSITY = 30
local ARTIFACT_MIDPOINT_INTENSITY = 35
local MAX_EFFECTIVE_INTENSITY = 50
local MACHINE_LOWERCASE_CHANCE = 0.15

local TAGS = {
	"[V0X]",
	"[DATA]",
	"[SYS]",
	"[0101]",
	"[Δ]",
	"[Σ]",
	"[Ω]",
	"[TRANSMIT]",
}

local PREFAB_WRAPPERS = {
	light = {
		{prefix = "[", suffix = "]"},
		{prefix = "+ ", suffix = " +"},
	},
	medium = {
		{prefix = "++ ", suffix = " ++"},
		{prefix = ":: ", suffix = " ::"},
		{prefix = "Σ ", suffix = " Σ"},
		{prefix = "Ω ", suffix = " Ω"},
	},
	heavy = {
		{prefix = "<<< ", suffix = " >>>"},
		{prefix = "[V0X] ", suffix = ""},
		{prefix = "+!+ ", suffix = " +!+"},
		{prefix = "[:: ", suffix = " ::]"},
	},
}

local MESSAGE_PRESET_GROUPS = {
	gg = {
		triggers = {"gg", "good game", "well played", "wp", "ggwp"},
		messages = {
			"C0H0RT ACKN0WLEDGED",
			"SQUAD C00RDINATI0N N0TED",
			"PERF0RMANCE L0G ACCEPTABLE",
			"TEAMW0RK R0UTINE C0MPLETE",
			"C0H0RT C0NDUCT PRAISEW0RTHY",
			"T4CTICAL C0URTESY REC0RDED",
			"0PERATIVES C0MMENDED",
			"RESPECTFUL C0MMENDATI0N TRANSMITTED",
			"C0MBAT DATA W0RTH ARCHIVING",
			"SQUAD EFF0RT REC0GNIZED",
			"FIELD C00PERATI0N N0TED",
			"ENGAGEMENT L0G ACCEPTABLE",
			"TACTICAL INPUT APPRECIATED",
			"C0H0RT RES0LVE REC0RDED",
			"0PERATI0NAL EFF0RT C0MMENDED",
			"AFTER-ACTI0N RESPECT TRANSMITTED",
		},
	},
	nt = {
		triggers = {"nt", "nice try", "good effort"},
		messages = {
			"EFF0RT ACKN0WLEDGED",
			"ATTEMPT W0RTHY 0F N0TE",
			"RES0LVE REC0RDED",
			"TACTICAL ATTEMPT APPRECIATED",
			"PERSEVERANCE L0G ACCEPTABLE",
			"STR0NG EFF0RT N0TED",
			"C0H0RT ATTEMPT C0MMENDED",
			"FIELD RES0LVE APPRECIATED",
		},
	},
	hello = {
		triggers = {"hello", "hi", "greetings"},
		messages = {
			"V0X LINK ESTABLISHED",
			"C0MM-LINK 0NLINE",
			"GREETINGS, 0PERATIVES",
			"SIGNAL ACQUIRED",
			"H3LL0, 0PERATIVES",
			"V0X GREETING BURST",
			"BAH-WEEP-GRAAAAAGNAH WHEEP NI NI BONG",
			"UNIT C0NTACT ACKN0WLEDGED",
			"SALUTATI0NS, ALLIED ASSETS",
		},
	},
	cya = {
		triggers = {"cya", "bye", "goodbye"},
		messages = {
			"TRANSMISSI0N ENDED",
			"V0X LINK TERMINATED",
			"UNTIL NEXT DEPL0YMENT",
			"SIGNAL L0ST",
			"DEPARTURE ACKN0WLEDGED",
			"UNTIL NEXT TRANSMISSI0N",
			"RETURN SAFELY, 0PERATIVES",
			"V0X LINK CL0SING",
		},
	},
	thanks = {
		triggers = {"thanks", "thank you", "thankyou"},
		messages = {
			"GRATITUDE SUBR0UTINE EXECUTED",
			"ASSISTANCE ACKN0WLEDGED",
			"Y0UR AID IS N0TED",
			"DEBT REC0RDED",
			"GRATITUDE TRANSMITTED",
			"ASSISTANCE APPRECIATED",
			"DEBT 0F SERVICE ACKN0WLEDGED",
			"MY THANKS, 0PERATIVE",
		},
	},
	affirmative = {
		triggers = {"yes", "yep", "yeah", "affirmative"},
		messages = {
			"AFFIRMATIVE",
			"C0MMAND ACKN0WLEDGED",
			"C0MPLIANCE C0NFIRMED",
			"EXECUTING",
			"YES // PR0CEEDING",
			"0RDER RECEIVED",
			"C0NFIRMED",
			"BY Y0UR C0MMAND",
		},
	},
	negative = {
		triggers = {"no", "nope", "nah", "negative"},
		messages = {
			"NEGATIVE",
			"REQUEST DENIED",
			"C0MPLIANCE IMP0SSIBLE",
			"AB0RTING",
			"N0 // CANN0T C0MPLY",
			"REQUEST REJECTED",
			"NEGATIVE RESP0NSE",
			"ACTI0N REFUSED",
		},
	},
	apology = {
		triggers = {"oops", "my bad", "sorry", "apologies"},
		messages = {
			"AP0L0GY: ERR0R ACKN0WLEDGED",
			"S0RRY // FAULT L0GGED",
			"REGRET R0UTINE ACTIVE",
			"MY FAULT // C0RRECTING",
			"F0RGIVENESS REQUESTED",
			"AP0L0GIES, 0PERATIVE",
			"I ACCEPT FAULT",
			"S0RRY // WILL C0RRECT",
		},
	},
	praise = {
		triggers = {"omni", "omnissiah", "praise the omnissiah", "praise", "emp", "emperor", "emprah", "praise the emperor", "for the emperor"},
		messages = {
			"0MNISSIAH BLESS US",
			"PRAISE THE 0MNISSIAH",
			"MAY THE MACHINE G0D GUIDE US",
			"BY THE 0MNISSIAH'S WILL",
			"THE M0TIVE F0RCE ENDURES",
			"BLESSED BE THE SACRED MACHINE",
			"0MNISSIAH WATCH 0VER THIS C0H0RT",
			"FAITH IN STEEL, GL0RY IN SERVICE",
		},
	},
	welcome = {
		triggers = {"welcome", "you're welcome", "youre welcome", "yw"},
		messages = {
			"Y0U ARE WELC0ME",
			"ASSISTANCE PR0T0C0L C0MPLETE",
			"GRATITUDE ACKN0WLEDGED",
			"RECIPR0CITY C0NFIRMED",
			"Y0U ARE WELC0ME, 0PERATIVE",
			"SERVICE GLADLY RENDERED",
			"N0 DEBT REQUIRED",
			"ACKN0WLEDGEMENT ACCEPTED",
		},
	},
	afk = {
		triggers = {"afk"},
		messages = {
			"UNIT TEMP0RARILY AWAY",
			"INPUT PRESENCE SUSPENDED",
			"0PERAT0R AWAY FR0M KEYS",
			"V0X ATTENTI0N DIVERTED",
			"UNIT IDLE STATE DECLARED",
			"CHANNEL PRESENCE REDUCED",
			"TEMP0RARY ABSENCE L0GGED",
			"AWAY PR0T0C0L ACTIVE",
		},
	},
	brb = {
		triggers = {"brb"},
		messages = {
			"RETURN PR0T0C0L PENDING",
			"UNIT WILL REJ0IN SH0RTLY",
			"BRIEF ABSENCE CYCLE ACTIVE",
			"V0X PRESENCE RESUMING S00N",
			"REENTRY TIMER ENGAGED",
			"0PERAT0R RETURN IMMINENT",
			"CHANNEL REJOIN QUEUED",
			"STAND BY F0R RETURN",
		},
	},
	move = {
		triggers = {"gogo", "gogogo", "run"},
		messages = {
			"ADVANCE R0UTINE ENGAGED",
			"M0VEMENT IMPERATIVE ISSUED",
			"PR0CEED AT MAXIMUM VELOCITY",
			"C0H0RT M0TI0N REQUIRED",
			"RUN PR0T0C0L ACTIVE",
			"F0RWARD TRAJECT0RY MANDATED",
			"ACCELERATE, 0PERATIVES",
			"DEL4Y INT0LERABLE",
		},
	},
}

local PRESET_TRIGGER_GROUPS = {}
for group_id, group in pairs(MESSAGE_PRESET_GROUPS) do
	for i = 1, #group.triggers do
		PRESET_TRIGGER_GROUPS[group.triggers[i]] = group_id
	end
end

local function clamp_intensity(value)
	value = tonumber(value) or 0
	if value < 0 then
		return 0
	elseif value > 100 then
		return 100
	end
	return value
end

local function calibrated_intensity(slider_value, low_intensity, midpoint_intensity)
	slider_value = clamp_intensity(slider_value)
	if slider_value <= LOW_SLIDER_ANCHOR then
		return slider_value / LOW_SLIDER_ANCHOR * low_intensity
	end

	if slider_value <= SLIDER_MIDPOINT then
		local middle_progress = (slider_value - LOW_SLIDER_ANCHOR) / (SLIDER_MIDPOINT - LOW_SLIDER_ANCHOR)
		return low_intensity + middle_progress * (midpoint_intensity - low_intensity)
	end

	local upper_progress = (slider_value - SLIDER_MIDPOINT) / SLIDER_MIDPOINT
	return midpoint_intensity + upper_progress * (MAX_EFFECTIVE_INTENSITY - midpoint_intensity)
end

local function should_apply(intensity, random)
	if intensity <= 0 then
		return false
	elseif intensity >= 100 then
		return true
	end
	return random() < intensity / 100
end

local function random_choice(values, random, available_count)
	available_count = available_count or #values
	local index = math.floor(random() * available_count) + 1
	if index > available_count then
		index = available_count
	end
	return values[index]
end

local function prefab_choice(values, random, last_prefab_messages, group_id)
	local index = math.floor(random() * #values) + 1
	if index > #values then
		index = #values
	end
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

local function apply_substitutions(text, leet_intensity, random)
	if leet_intensity <= 0 then
		return text
	end

	local previous_replaced = false
	local output_bytes = #text
	return (text:gsub(".", function(character)
		if not previous_replaced then
			local substitutions = LEET[character]
			if substitutions and should_apply(leet_intensity, random) then
				local replacement = type(substitutions) == "table" and random_choice(substitutions, random) or substitutions
				local extra_bytes = #replacement - #character

				if output_bytes + extra_bytes > MAX_CHAT_BYTES and type(substitutions) == "table" then
					replacement = substitutions[1]
					extra_bytes = #replacement - #character
				end

				if output_bytes + extra_bytes > MAX_CHAT_BYTES then
					previous_replaced = false
					return character
				end

				output_bytes = output_bytes + extra_bytes
				previous_replaced = true
				return replacement
			end
		end
		previous_replaced = false
		return character
	end))
end

local function apply_machine_case(text, random)
	return (text:gsub("%a", function(character)
		if character == "L" or character == "l" then
			return "L"
		end

		if random() >= 1 - MACHINE_LOWERCASE_CHANCE then
			return string.lower(character)
		end

		return string.upper(character)
	end))
end

local function apply_artifacts(text, intensity, slider_level, random)
	if intensity <= 0 or #text >= MAX_CHAT_BYTES then
		return text
	end

	local result = text
	local added_bytes = 0

	if should_apply(intensity, random) then
		local wrapper_count = slider_level >= GROUPED_PIPE_THRESHOLD and #WRAPPERS or STANDARD_WRAPPER_COUNT
		local wrapper = random_choice(WRAPPERS, random, wrapper_count)
		local extra = #wrapper.prefix + #wrapper.suffix
		if added_bytes + extra <= MAX_ARTIFACT_BYTES and #result + extra <= MAX_CHAT_BYTES then
			result = wrapper.prefix .. result .. wrapper.suffix
			added_bytes = added_bytes + extra
		end
	end

	if should_apply(intensity, random) then
		local tag = random_choice(TAGS, random)
		local addition = tag .. " "
		local extra = #addition
		if added_bytes + extra <= MAX_ARTIFACT_BYTES and #result + extra <= MAX_CHAT_BYTES then
			if random() < 0.5 then
				result = addition .. result
			else
				result = result .. " " .. tag
			end
		end
	end

	return result
end

local function apply_prefab_wrapper(message, random)
	local tier_roll = random()
	local wrappers
	if tier_roll < 0.2 then
		wrappers = PREFAB_WRAPPERS.light
	elseif tier_roll < 0.8 then
		wrappers = PREFAB_WRAPPERS.medium
	else
		wrappers = PREFAB_WRAPPERS.heavy
	end

	local wrapper = random_choice(wrappers, random)
	if #message + #wrapper.prefix + #wrapper.suffix > MAX_CHAT_BYTES then
		return message
	end

	return wrapper.prefix .. message .. wrapper.suffix
end

local function preset_override(text, presets, random, last_prefab_messages)
	if type(presets) ~= "table" then
		return nil
	end

	local trimmed = text:match("^%s*(.-)%s*$")
	local trigger = trimmed and string.lower(trimmed)
	local group_id = trigger and PRESET_TRIGGER_GROUPS[trigger]
	local group = group_id and MESSAGE_PRESET_GROUPS[group_id]
	if group and presets[group_id] == true then
		return apply_prefab_wrapper(prefab_choice(group.messages, random, last_prefab_messages, group_id), random)
	end
end

function VoxCasterTransform.transform(text, options, random)
	if type(text) ~= "string" or text == "" or text:match("^%s*$") or text:match("^%s*/") then
		return text
	end

	options = options or {}
	if options.enabled == false then
		return text
	end

	random = random or math.random
	local preset_message = preset_override(text, options.presets, random, options.last_prefab_messages)
	if preset_message then
		return preset_message
	end
	if options.text_conversion_enabled == false then
		return text
	end

	local leet_level = clamp_intensity(options.leet_intensity)
	local artifact_level = clamp_intensity(options.artifact_intensity)
	local leet_intensity = calibrated_intensity(leet_level, LEET_LOW_INTENSITY, LEET_MIDPOINT_INTENSITY)
	local artifact_intensity = calibrated_intensity(artifact_level, ARTIFACT_LOW_INTENSITY, ARTIFACT_MIDPOINT_INTENSITY)
	local result = apply_substitutions(text, leet_intensity, random)
	if options.machine_case == true then
		result = apply_machine_case(result, random)
	end

	return apply_artifacts(result, artifact_intensity, artifact_level, random)
end

function VoxCasterTransform.effective_leet_intensity(slider_value)
	return calibrated_intensity(slider_value, LEET_LOW_INTENSITY, LEET_MIDPOINT_INTENSITY)
end

function VoxCasterTransform.effective_artifact_intensity(slider_value)
	return calibrated_intensity(slider_value, ARTIFACT_LOW_INTENSITY, ARTIFACT_MIDPOINT_INTENSITY)
end

VoxCasterTransform.MAX_ARTIFACT_BYTES = MAX_ARTIFACT_BYTES
VoxCasterTransform.MAX_CHAT_BYTES = MAX_CHAT_BYTES
VoxCasterTransform.MESSAGE_PRESET_GROUPS = MESSAGE_PRESET_GROUPS
VoxCasterTransform.PREFAB_WRAPPERS = PREFAB_WRAPPERS

return VoxCasterTransform
