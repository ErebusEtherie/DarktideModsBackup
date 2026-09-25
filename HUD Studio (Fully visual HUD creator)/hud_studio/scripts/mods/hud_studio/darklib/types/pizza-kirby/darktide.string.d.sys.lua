---@meta

---@class string : EditorDoc

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@return any
function string.chunk_from_right(arg0, arg1, arg2) end

---@param arg0 unknown
---@param arg1 unknown
---@return any
function string.ends_with(arg0, arg1) end

---@param arg0 unknown
---@param arg1 unknown
---@param arg2 unknown
---@param arg3 unknown
---@return any
function string.pad_right(arg0, arg1, arg2, arg3) end

---@param arg0 unknown
---@return any
function string.trim(arg0) end

---@param arg0 unknown
---@return any
function string.is_snake_case(arg0) end

---@param arg0 unknown
---@return any
function string.decode_base64(arg0) end

---@param arg0 unknown
---@return any
function string.encode_base64(arg0) end

---@param arg0 unknown
---@return any
function string.value_or_nil(arg0) end

---@param arg0 unknown
---@param arg1 unknown
---@return any
function string.split_by_chunk(arg0, arg1) end

---@param arg0 unknown
---@param arg1 unknown
---@return any
function string.split_and_trim(arg0, arg1) end

---@param arg0 unknown
---@return any
function string.double_dash_split(arg0) end

---@param arg0 unknown
---@param arg1 unknown
---@return any
function string.starts_with(arg0, arg1) end

---@param arg0 unknown
---@param arg1 unknown
---@return any
function string.split(arg0, arg1) end

---@param s  string|number
---@param i? integer
---@param j? integer
---@return integer ...
function string.byte(s, i, j) end

---@param byte integer
---@param ... integer
---@return string
function string.char(byte, ...) end

---@param f      async fun(...):...
---@param strip? boolean
---@return string
function string.dump(f, strip) end

---@param s       string|number
---@param pattern string|number
---@param init?   integer
---@param plain?  boolean
---@return integer|nil start
---@return integer|nil end
---@return any|nil ... captured
function string.find(s, pattern, init, plain) end

---@param s string|number
---@param ... any
---@return string
function string.format(s, ...) end

---@param s       string|number
---@param pattern string|number
---@param init?   integer
---@return fun():string, ...
function string.gmatch(s, pattern, init) end

---@param s       string|number
---@param pattern string|number
---@param repl    string|number|table|function
---@param n?      integer
---@return string
---@return integer count
function string.gsub(s, pattern, repl, n) end

---@param s string|number
---@return integer
function string.len(s) end

---@param s string|number
---@return string
function string.lower(s) end

---@param s       string|number
---@param pattern string|number
---@param init?   integer
---@return any ...
function string.match(s, pattern, init) end

---@param fmt string
---@param v1  string|number
---@param v2? string|number
---@param ... string|number
---@return string binary
function string.pack(fmt, v1, v2, ...) end

---@param fmt string
---@return integer
function string.packsize(fmt) end

---@param s    string|number
---@param n    integer
---@param sep? string|number
---@return string
function string.rep(s, n, sep) end

---@param s string|number
---@return string
function string.reverse(s) end

---@param s  string|number
---@param i  integer
---@param j? integer
---@return string
function string.sub(s, i, j) end

---@param fmt  string
---@param s    string
---@param pos? integer
---@return any ...
function string.unpack(fmt, s, pos) end

---@param s string|number
---@return string
function string.upper(s) end
