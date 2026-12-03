---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_sound_logger_rows then
	return mod.hud_studio_sound_logger_rows
end

local SimpleAudio = mod:core(mod.hud_studio_simple_audio, "blocks/simple_audio")
local Clipboard = mod.dl.clipboard
local Toggles = mod:core(mod.hud_studio_toggles_component, "hud/editor/elements/field/toggles")
local Control = mod:core(mod.hud_studio_form_control, "hud/editor/forms/control")
local Chip = mod:core(mod.hud_studio_chip_component, "hud/editor/elements/chip/chip")

local PLAY_GLYPH = mod.dl.icons.icons.caret_right

local LOGGER_W = 100
local LOGGER_GAP = 4 
---@type ButtonOpts
local LOGGER_OFF_OPTS = { styles = Toggles.OFF_STYLES }
---@type ButtonOpts
local LOGGER_ON_OPTS = { styles = Toggles.ON_STYLES }

local LOG_LINE_H = 20
local LOG_STRIPE = { 255, 76, 76, 76 }
local LOG_NAME_WEIGHT = 90
local LOG_PLAY_WEIGHT = 10
local LOG_TEXT = { 255, 205, 209, 214 }
---@type ButtonOpts
local LOG_LINE_OPTS = {
	styles = {
		text = {
			neutral = { size = 12, align = "left", color = LOG_TEXT },
			hover = { color = { 255, 255, 255, 255 } },
			disabled = { color = LOG_TEXT },
		},
		backing = {
			neutral = { color = { 0, 0, 0, 0 } },
			hover = { color = { 255, 56, 56, 56 } },
			disabled = { color = { 0, 0, 0, 0 } },
		},
		outline = { neutral = false },
	},
}
local LOG_PLAY_OPTS = table.clone(LOG_LINE_OPTS)
LOG_PLAY_OPTS.styles.text.neutral.align = "center"

local LOOP_TAG = mod.dl.str.rich_text("[LOOP?] ", { color = Chip.COLOR.OFF_BRIGHT })

local LOOP_END_TAG = mod.dl.str.rich_text("[LOOP END?] ", { color = Chip.COLOR.OFF_BRIGHT })

---@class SoundLoggerRows
local SoundLoggerRows = {}

---@param rows table[]
function SoundLoggerRows.append(rows)
	rows[#rows + 1] = {
		Control.button({
			field = "events/sound_logger/clear",
			width = LOGGER_W,
			align_left = true,
			height = Toggles.H,
			gap = LOGGER_GAP,
			button_opts = LOGGER_OFF_OPTS,
			text = function()
				return mod:localize("event_sound_logger_clear")
			end,
			tooltip = { id = "event_sound_logger_clear_tooltip" },
			hidden = function()
				return not SimpleAudio.logging()
			end,
			on_click = SimpleAudio.clear_logged,
		}),
		Control.button({
			field = "events/sound_logger",
			width = LOGGER_W,
			height = Toggles.H,
			gap = LOGGER_GAP,
			button_opts = function()
				return SimpleAudio.logging() and LOGGER_ON_OPTS or LOGGER_OFF_OPTS
			end,
			text = function()
				return mod:localize("event_sound_logger")
			end,

			tooltip = { id = "event_sound_logger_tooltip" },
			disabled = function()
				return not SimpleAudio.available()
			end,
			on_click = function()
				SimpleAudio.set_logging(not SimpleAudio.logging())
			end,
		}),
	}

	local logged = SimpleAudio.logged_sounds()

	local loop_labels = {}
	local loop_end_labels = {}
	for line = 1, SimpleAudio.LOG_MAX do

		local line_gap = 0

		local function blank()
			return logged[line] == nil
		end
		local play = Control.button({
			field = "events/sound_logger/" .. line .. "/play",
			weight = LOG_PLAY_WEIGHT,
			height = LOG_LINE_H,
			gap = line_gap,
			text = PLAY_GLYPH,
			button_opts = LOG_PLAY_OPTS,
			tooltip = { id = "event_sound_logger_play_tooltip" },
			hidden = blank,
			on_click = function()
				SimpleAudio.test_sound(logged[line])
			end,
		})
		local name = Control.button({
			field = "events/sound_logger/" .. line,
			weight = LOG_NAME_WEIGHT,
			height = LOG_LINE_H,
			gap = line_gap,
			button_opts = LOG_LINE_OPTS,
			disabled = blank,
			text = function()
				local sound = logged[line]
				if not sound then
					return mod:localize("event_sound_logger_empty")
				end
				local labels, tag
				if SimpleAudio.is_loop(sound) then
					labels, tag = loop_labels, LOOP_TAG
				elseif SimpleAudio.is_loop_end(sound) then
					labels, tag = loop_end_labels, LOOP_END_TAG
				else
					return sound
				end
				local label = labels[sound]
				if not label then
					label = tag .. sound
					labels[sound] = label
				end
				return label
			end,
			tooltip = function()
				return logged[line] and mod:localize("event_sound_logger_copy_tooltip") or nil
			end,
			on_click = function()
				Clipboard.copy(logged[line], "value")
			end,
		})

		local row = { name, play }
		row.backing = line % 2 == 0 and LOG_STRIPE or nil
		row.hidden = function()
			return not SimpleAudio.logging() or (line > 1 and logged[line] == nil)
		end
		rows[#rows + 1] = row
	end

	rows[#rows + 1] = Control.rule({

		gap = 0,
		hidden = function()
			return not SimpleAudio.logging()
		end,
	})
end

mod.hud_studio_sound_logger_rows = SoundLoggerRows

return SoundLoggerRows
