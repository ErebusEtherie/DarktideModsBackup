local S = {}

local MAX_DEPTH = 12
local IDENT = "^[%a_][%w_]*$"
local RESERVED = {
	["and"] = true, ["break"] = true, ["do"] = true, ["else"] = true, ["elseif"] = true,
	["end"] = true, ["false"] = true, ["for"] = true, ["function"] = true, ["goto"] = true,
	["if"] = true, ["in"] = true, ["local"] = true, ["nil"] = true, ["not"] = true,
	["or"] = true, ["repeat"] = true, ["return"] = true, ["then"] = true, ["true"] = true,
	["until"] = true, ["while"] = true,
}

local format = string.format
local concat = table.concat
local find, sub, byte, char = string.find, string.sub, string.byte, string.char

local ESCAPES = { a = "\a", b = "\b", f = "\f", n = "\n", r = "\r", t = "\t", v = "\v", ["\\"] = "\\", ['"'] = '"', ["'"] = "'", ["\n"] = "\n" }
local MAX_LEVELS = 200

local function number_literal(v)
	if v ~= v then
		return "0"
	end

	if v == math.huge then
		return "1e308"
	end

	if v == -math.huge then
		return "-1e308"
	end

	if v % 1 == 0 and v >= -9007199254740992 and v <= 9007199254740992 then
		return format("%d", v)
	end

	return format("%.17g", v)
end

local function write_value(out, v, depth, seen)
	local t = type(v)

	if t == "number" then
		out[#out + 1] = number_literal(v)

		return true
	elseif t == "string" then
		out[#out + 1] = format("%q", v)

		return true
	elseif t == "boolean" then
		out[#out + 1] = v and "true" or "false"

		return true
	elseif t == "table" then
		if depth >= MAX_DEPTH or seen[v] then
			out[#out + 1] = "nil"

			return true
		end

		seen[v] = true
		out[#out + 1] = "{"

		local n = #v

		for i = 1, n do
			if i > 1 then
				out[#out + 1] = ","
			end

			if not write_value(out, v[i], depth + 1, seen) then
				out[#out + 1] = "nil"
			end
		end

		local first_hash = n == 0

		for k, item in pairs(v) do
			local kt = type(k)
			local skip = kt == "number" and k >= 1 and k <= n and k % 1 == 0

			if not skip then
				local key_str

				if kt == "string" then
					if string.match(k, IDENT) and not RESERVED[k] then
						key_str = k .. "="
					else
						key_str = "[" .. format("%q", k) .. "]="
					end
				elseif kt == "number" then
					key_str = "[" .. number_literal(k) .. "]="
				end

				if key_str then
					local vt = type(item)

					if vt == "number" or vt == "string" or vt == "boolean" or vt == "table" then
						if not first_hash then
							out[#out + 1] = ","
						else
							first_hash = false
						end

						out[#out + 1] = key_str

						if not write_value(out, item, depth + 1, seen) then
							out[#out + 1] = "nil"
						end
					end
				end
			end
		end

		out[#out + 1] = "}"
		seen[v] = nil

		return true
	end

	return false
end

local function long_bracket(s, i)
	local _, e, eq = find(s, "^%[(=*)%[", i)

	if not e then
		return nil
	end

	local close = "]" .. eq .. "]"
	local a, b = find(s, close, e + 1, true)

	if not a then
		return nil
	end

	local first = e + 1

	if byte(s, first) == 13 then
		first = first + 1
	end

	if byte(s, first) == 10 then
		first = first + 1
	end

	return sub(s, first, a - 1), b + 1
end

local function skip(s, i)
	while true do
		local c = byte(s, i)

		if c ~= 32 and c ~= 45 and (c == nil or c > 13 or c < 9) then
			return i
		end

		local _, e = find(s, "^%s+", i)

		if e then
			i = e + 1
		end

		if not find(s, "^%-%-", i) then
			return i
		end

		local _, after = long_bracket(s, i + 2)

		if after then
			i = after
		else
			local nl = find(s, "\n", i + 2, true)

			if not nl then
				return #s + 1
			end

			i = nl + 1
		end
	end
end

local function read_string(s, i, quote)
	local stop = quote == 34 and "[\"\\\n]" or "['\\\n]"
	local j = i + 1
	local first = find(s, stop, j)

	if first and byte(s, first) == quote then
		return sub(s, j, first - 1), first + 1
	end

	local parts, n = {}, 0

	while true do
		local a = find(s, stop, j)

		if not a then
			return nil
		end

		if a > j then
			n = n + 1
			parts[n] = sub(s, j, a - 1)
		end

		local c = byte(s, a)

		if c == quote then
			return concat(parts), a + 1
		end

		if c == 10 then
			return nil
		end

		local e = sub(s, a + 1, a + 1)
		local plain = ESCAPES[e]

		if plain then
			n = n + 1
			parts[n] = plain
			j = a + 2

			if e == "\n" and byte(s, j) == 13 then
				j = j + 1
			end
		elseif e == "\r" then
			n = n + 1
			parts[n] = "\n"
			j = a + 2

			if byte(s, j) == 10 then
				j = j + 1
			end
		elseif e == "x" then
			local hex = find(s, "^%x%x", a + 2) and tonumber(sub(s, a + 2, a + 3), 16)

			if not hex then
				return nil
			end

			n = n + 1
			parts[n] = char(hex)
			j = a + 4
		elseif e == "z" then
			local _, ws = find(s, "^%s*", a + 2)
			j = ws + 1
		else
			local _, de = find(s, "^%d%d?%d?", a + 1)
			local code = de and tonumber(sub(s, a + 1, de))

			if not code or code > 255 then
				return nil
			end

			n = n + 1
			parts[n] = char(code)
			j = de + 1
		end
	end
end

local read_value

local function read_table(s, i, level)
	if level > MAX_LEVELS then
		return nil
	end

	local t, n = {}, 0

	i = skip(s, i + 1)

	while byte(s, i) ~= 125 do
		local key, value
		local c = byte(s, i)

		if c == 91 and not find(s, "^%[=*%[", i) then
			key, i = read_value(s, skip(s, i + 1), level)

			if key == nil then
				return nil
			end

			i = skip(s, i)

			if byte(s, i) ~= 93 then
				return nil
			end

			i = skip(s, i + 1)

			if byte(s, i) ~= 61 then
				return nil
			end

			value, i = read_value(s, skip(s, i + 1), level)
		else
			local _, e = find(s, "^[%a_][%w_]*", i)
			local j = e and skip(s, e + 1)

			if j and byte(s, j) == 61 and byte(s, j + 1) ~= 61 then
				key = sub(s, i, e)
				value, i = read_value(s, skip(s, j + 1), level)
			else
				n = n + 1
				key = n
				value, i = read_value(s, i, level)
			end
		end

		if not i then
			return nil
		end

		t[key] = value
		i = skip(s, i)

		local sep = byte(s, i)

		if sep == 44 or sep == 59 then
			i = skip(s, i + 1)
		elseif sep ~= 125 then
			return nil
		end
	end

	return t, i + 1
end

read_value = function(s, i, level)
	local c = byte(s, i)

	if c == 123 then
		return read_table(s, i, level + 1)
	elseif c == 34 or c == 39 then
		return read_string(s, i, c)
	elseif c == 91 then
		return long_bracket(s, i)
	end

	local _, e = find(s, "^%-?%.?%d[%w%.]*", i)

	if e then
		local x = find(s, "^0[xX]", c == 45 and i + 1 or i)

		if not x and find(s, "^[eE]", e) and find(s, "^[%+%-]%d", e + 1) then
			_, e = find(s, "^[%+%-]%d+", e + 1)
		end

		local v = tonumber(sub(s, i, e))

		if v == nil then
			return nil
		end

		return v, e + 1
	end

	_, e = find(s, "^[%a_][%w_]*", i)

	local word = e and sub(s, i, e)

	if word == "true" then
		return true, e + 1
	elseif word == "false" then
		return false, e + 1
	elseif word == "nil" then
		return nil, e + 1
	end

	return nil
end

function S.encode(value)
	local out = {}

	out[#out + 1] = "return "

	if not write_value(out, value, 0, {}) then
		out[#out + 1] = "nil"
	end

	return concat(out)
end

function S.decode(src)
	if type(src) ~= "string" then
		return nil
	end

	local _, e = find(src, "^return[^%w_]", skip(src, 1))

	if not e then
		return nil
	end

	local value, j = read_value(src, skip(src, e), 0)

	if not j then
		return nil
	end

	j = skip(src, j)

	if byte(src, j) == 59 then
		j = skip(src, j + 1)
	end

	if j <= #src then
		return nil
	end

	return value
end

return S
