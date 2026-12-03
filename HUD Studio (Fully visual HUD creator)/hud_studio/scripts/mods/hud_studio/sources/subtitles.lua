---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_subtitles then
	return mod.hud_studio_subtitles
end

local Registry = mod:core(mod.hud_studio_source_registry, "engine/registry")
local DataTypes = mod:core(mod.hud_studio_data_types, "sources/data_types")
local Localize = mod:core(mod.hud_studio_source_localize, "sources/localize")

local Player = mod.dl.player

local LINE_COUNT = 2

local LINE_FIELDS = {
	active = DataTypes.boolean({ short = "Line playing in this slot?" }),
	text = DataTypes.string({
		short = "Localized line",
		long = '"" while nothing plays',
	}),
	speaker = DataTypes.string({
		short = "Speaker display name",
		long = 'Player name or character; "" if speakerless',
	}),
	speaker_slot = DataTypes.integer({
		short = "Speaking player's party slot",
		long = "Bots too; 0 for an NPC",
		range = "0 .. 4",
	}),
	speaker_is_player = DataTypes.boolean({ short = "Speaker is a human player?" }),
}

---@class SubtitleLine
---@field active boolean
---@field text string
---@field speaker string
---@field speaker_slot integer
---@field speaker_is_player boolean

local values = { count = 0 }
local fields = {
	count = DataTypes.integer({
		short = "Audible subtitled lines playing",
		long = "May exceed the 2 exposed",
	}),
}

---@type SubtitleLine[]
local lines = {}

local shown_dialogue, shown_subtitle = {}, {}

---@param line SubtitleLine
local function clear(line)
	line.active = false
	line.text = ""
	line.speaker = ""
	line.speaker_slot = 0
	line.speaker_is_player = false
end

for slot = 1, LINE_COUNT do
	local line = {}
	clear(line)
	lines[slot] = line
	values["line_" .. slot] = line
	fields["line_" .. slot] = LINE_FIELDS
end

---@param line SubtitleLine
---@param dialogue table  a DialogueSystem dialogue record
local function fill(line, dialogue)
	local text = Localize.game(dialogue.currently_playing_subtitle)
	if not text then

		clear(line)
		return
	end

	local unit = dialogue.currently_playing_unit
	local player = unit and Player.from_unit(unit) or nil
	local is_human = player ~= nil and player:is_human_controlled() == true
	local speaker
	if is_human then
		speaker = Player.name(player)
	else
		local cutscene_character = unit and _G.ScriptUnit.has_extension(unit, "cutscene_character_system")
		local cutscene_profile = cutscene_character and cutscene_character:player_profile()
		if cutscene_profile then
			speaker = cutscene_profile.name
		else
			local voice_settings =
				require("scripts/settings/dialogue/dialogue_speaker_voice_settings")[dialogue.speaker_name]
			speaker = voice_settings and Localize.game(voice_settings.short_name)
		end
	end

	line.active = true
	line.text = text
	line.speaker = speaker or ""
	line.speaker_slot = player and player.slot and player:slot() or 0
	line.speaker_is_player = is_human
end

local function active_dialogue_system()
	local Managers = _G.Managers
	local extension_manager = Managers.state and Managers.state.extension
	local world_system = extension_manager
			and extension_manager:has_system("dialogue_system")
			and extension_manager:system("dialogue_system")
		or nil

	local ui_manager = Managers.ui
	if ui_manager then
		local active_views = ui_manager:active_views()
		for i = 1, #active_views do
			local view = ui_manager:view_instance(active_views[i])
			local view_system = view and view.dialogue_system and view:dialogue_system()
			if view_system and view_system ~= world_system then
				return view_system
			end
		end
	end
	return world_system
end

local function sample()
	local dialogue_system = active_dialogue_system()
	local playing = dialogue_system
		and dialogue_system:dialogue_system_subtitle():playing_audible_localized_dialogues_array()
	local count = playing and #playing or 0
	values.count = count

	for slot = 1, LINE_COUNT do

		local dialogue = playing and playing[count - slot + 1] or nil
		local subtitle = dialogue and dialogue.currently_playing_subtitle
		if dialogue ~= shown_dialogue[slot] or subtitle ~= shown_subtitle[slot] then
			shown_dialogue[slot], shown_subtitle[slot] = dialogue, subtitle
			local line = lines[slot]

			if not (dialogue and pcall(fill, line, dialogue)) then
				clear(line)
			end
		end
	end
end

Registry.register({
	id = "subtitles",
	kind = "pull",
	category = "world",
	label = mod:localize("data_source_subtitles"),
	fields = fields,

	field_meta = { count = { label = mod:localize("subtitles_count") } },
	example = "return subtitles.line_1.text",
	resolve = function()

		if not pcall(sample) then
			values.count = 0
			for slot = 1, LINE_COUNT do
				shown_dialogue[slot], shown_subtitle[slot] = nil, nil
				clear(lines[slot])
			end
		end
		return values
	end,
})

mod.hud_studio_subtitles = values
return values
