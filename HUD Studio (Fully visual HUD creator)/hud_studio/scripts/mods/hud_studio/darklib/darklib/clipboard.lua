---@class DarkLib
---@field clipboard DL_Clipboard

local EngineClipboard = rawget(_G, "Clipboard")

---@param mod mod
return function(mod)
	---@class DL_Clipboard
	local Clipboard = {}

	---@param thing string?
	function Clipboard.notify_copied(thing)
		if thing then
			mod:notify("%s", mod:localize("darklib_clipboard_copied_thing", thing))
		else
			mod:notify("%s", mod:localize("darklib_clipboard_copied"))
		end
	end

	---@param text string
	---@param notify? "value" | "generic" | string
	---@return boolean copied
	function Clipboard.copy(text, notify)
		if not text or text == "" then
			return false
		end
		if not (EngineClipboard and EngineClipboard.put) then
			return false
		end
		EngineClipboard.put(text)
		if notify == "generic" then
			Clipboard.notify_copied(nil)
		elseif notify then
			Clipboard.notify_copied(notify == "value" and text or notify)
		end
		return true
	end

	---@return string
	function Clipboard.paste()
		if EngineClipboard and EngineClipboard.get then
			return EngineClipboard.get() or ""
		end
		return ""
	end

	return Clipboard,
		{
			darklib_clipboard_copied = {
				en = "Copied to Clipboard",
				ru = "Скопировано в буфер обмена",
				["zh-cn"] = "已复制到剪贴板",
				de = "In die Zwischenablage kopiert",
				fr = "Copié dans le presse-papiers",
				es = "Copiado al portapapeles",
				it = "Copiato negli appunti",
				pt = "Copiado para a área de transferência",
				pl = "Skopiowano do schowka",
				ko = "클립보드에 복사됨",
				ja = "クリップボードにコピーしました",
			},

			darklib_clipboard_copied_thing = {
				en = "Copied\n %s",
				ru = "Скопировано\n %s",
				["zh-cn"] = "已复制\n %s",
				de = "Kopiert\n %s",
				fr = "Copié\n %s",
				es = "Copiado\n %s",
				it = "Copiato\n %s",
				pt = "Copiado\n %s",
				pl = "Skopiowano\n %s",
				ko = "복사됨\n %s",
				ja = "コピーしました\n %s",
			},
		}
end
