local mod = get_mod("Replays")

local D = {}

D.errors = {}

local errors = D.errors

function D.reset()
	D.errors = {}
	errors = D.errors
end

function D.error(key, message, context)
	local entry = errors[key]

	if not entry then
		entry = { count = 0, first = tostring(message), context = context }
		errors[key] = entry

		mod:info(string.format("[error] %s: %s%s", tostring(key), tostring(message),
			context and (" (" .. tostring(context) .. ")") or ""))
	end

	entry.count = entry.count + 1
	entry.last = tostring(message)
end

return D
