local ffi = Mods and Mods.lua and Mods.lua.ffi

if not ffi then
	return nil
end

local band, rshift = bit.band, bit.rshift
local byte, char, sub = string.byte, string.char, string.sub
local unpack, concat = unpack, table.concat
local F32 = ffi.new("union { float f; uint32_t u; }")

local CHUNK = 6144

local B = {}

function B.writer()
	return {
		t = {},
		n = 0,
		sealed = 0,
		chunks = {},
	}
end

function B.reset(w)
	local chunks = w.chunks

	for i = #chunks, 1, -1 do
		chunks[i] = nil
	end

	w.n = 0
	w.sealed = 0
end

function B.len(w)
	return w.n
end

function B.u8(w, v)
	local n = w.n

	w.t[n - w.sealed + 1] = band(v, 0xFF)
	w.n = n + 1
end

function B.u16(w, v)
	local n = w.n
	local t, i = w.t, n - w.sealed

	t[i + 1] = band(v, 0xFF)
	t[i + 2] = band(rshift(v, 8), 0xFF)
	w.n = n + 2
end

function B.u32(w, v)
	local n = w.n
	local t, i = w.t, n - w.sealed

	t[i + 1] = band(v, 0xFF)
	t[i + 2] = band(rshift(v, 8), 0xFF)
	t[i + 3] = band(rshift(v, 16), 0xFF)
	t[i + 4] = band(rshift(v, 24), 0xFF)
	w.n = n + 4
end

function B.i16(w, v)
	if v < -32768 then
		v = -32768
	elseif v > 32767 then
		v = 32767
	end

	if v < 0 then
		v = v + 65536
	end

	local n = w.n
	local t, i = w.t, n - w.sealed

	t[i + 1] = band(v, 0xFF)
	t[i + 2] = band(rshift(v, 8), 0xFF)
	w.n = n + 2
end

function B.i32(w, v)
	B.u32(w, v < 0 and (v + 4294967296) or v)
end

function B.f32(w, v)
	F32.f = v

	B.u32(w, F32.u)
end

local function put_string(w, s, len)
	local t, i = w.t, w.n - w.sealed

	for k = 1, len do
		t[i + k] = byte(s, k)
	end

	w.n = w.n + len
end

function B.str8(w, s)
	local len = #s

	if len > 255 then
		s = sub(s, 1, 255)
		len = 255
	end

	B.u8(w, len)
	put_string(w, s, len)
end

function B.str16(w, s)
	local len = #s

	if len > 65535 then
		s = sub(s, 1, 65535)
		len = 65535
	end

	B.u16(w, len)
	put_string(w, s, len)
end

local function tail_into(w, out)
	local t, count = w.t, w.n - w.sealed

	for i = 1, count, CHUNK do
		local j = i + CHUNK - 1

		if j > count then
			j = count
		end

		out[#out + 1] = char(unpack(t, i, j))
	end
end

function B.seal(w, at_least)
	if w.n - w.sealed < (at_least or 1) then
		return
	end

	tail_into(w, w.chunks)
	w.sealed = w.n
end

function B.tostring(w)
	local chunks = w.chunks
	local sealed = #chunks

	tail_into(w, chunks)

	local s = concat(chunks)

	for i = #chunks, sealed + 1, -1 do
		chunks[i] = nil
	end

	return s
end

function B.patch_u32(w, offset, v)
	local t, i = w.t, offset - w.sealed

	t[i + 1] = band(v, 0xFF)
	t[i + 2] = band(rshift(v, 8), 0xFF)
	t[i + 3] = band(rshift(v, 16), 0xFF)
	t[i + 4] = band(rshift(v, 24), 0xFF)
end

local floor, ldexp, huge = math.floor, math.ldexp, math.huge

function B.reader(str)
	return {
		s = str,
		n = 0,
		len = #str,
	}
end

function B.r_remaining(r)
	return r.len - r.n
end

function B.r_seek(r, pos)
	r.n = pos
end

local function u16(a, b)
	if not b then
		return a or 0
	end

	return a + b * 256
end

local function u32(a, b, c, d)
	if not d then
		return (a or 0) + (b or 0) * 256 + (c or 0) * 65536
	end

	return a + b * 256 + c * 65536 + d * 16777216
end

function B.r_peek_u8(r)
	return byte(r.s, r.n + 1) or 0
end

function B.r_peek_u16(r)
	return u16(byte(r.s, r.n + 1, r.n + 2))
end

function B.r_u8(r)
	local n = r.n

	r.n = n + 1

	return byte(r.s, n + 1) or 0
end

function B.r_u16(r)
	local n = r.n

	r.n = n + 2

	return u16(byte(r.s, n + 1, n + 2))
end

function B.r_u32(r)
	local n = r.n

	r.n = n + 4

	return u32(byte(r.s, n + 1, n + 4))
end

function B.r_i16(r)
	local n = r.n

	r.n = n + 2

	local v = u16(byte(r.s, n + 1, n + 2))

	return v >= 32768 and (v - 65536) or v
end

function B.r_i32(r)
	local n = r.n

	r.n = n + 4

	local v = u32(byte(r.s, n + 1, n + 4))

	return v >= 2147483648 and (v - 4294967296) or v
end

local function f32(a, b, c, d)
	if not d then
		return 0
	end

	local exponent = (d % 128) * 2 + floor(c / 128)
	local mantissa = ((c % 128) * 256 + b) * 256 + a
	local v

	if exponent == 0 then
		v = ldexp(mantissa, -149)
	elseif exponent == 255 then
		if mantissa ~= 0 then
			return 0 / 0
		end

		v = huge
	else
		v = ldexp(mantissa + 8388608, exponent - 150)
	end

	if d >= 128 then
		return -v
	end

	return v
end

function B.r_f32(r)
	local n = r.n

	r.n = n + 4

	return f32(byte(r.s, n + 1, n + 4))
end

function B.r_str8(r)
	local s, n = r.s, r.n
	local len = byte(s, n + 1) or 0

	r.n = n + 1 + len

	return len > 0 and sub(s, n + 2, n + 1 + len) or ""
end

function B.r_str16(r)
	local s, n = r.s, r.n
	local len = u16(byte(s, n + 1, n + 2))

	r.n = n + 2 + len

	return len > 0 and sub(s, n + 3, n + 2 + len) or ""
end

return B
