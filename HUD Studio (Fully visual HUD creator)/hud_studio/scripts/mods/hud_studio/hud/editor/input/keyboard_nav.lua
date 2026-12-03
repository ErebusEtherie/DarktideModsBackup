

---@class mod : DL_Mod
local mod = get_mod("hud_studio")

if mod.hud_studio_keyboard_nav then
	return mod.hud_studio_keyboard_nav
end

local Session = mod:core(mod.hud_studio_session, "document/session")
local History = mod:core(mod.hud_studio_history, "document/history")

local Keyboard = rawget(_G, "Keyboard")

local ARROW_HOLD_DELAY = 0.35
local ARROW_REPEAT_INTERVAL = 0.01

---@class KeyNavCtx
---@field now number                                       self._t
---@field sel { canvas: boolean, block: number|nil, node: number|nil }
---@field peers table[]|nil                                 what moves with the anchor (MultiSelect.peers)
---@field save fun(block_index: number)                    write one block to disk

---@class KeyboardNav
local KeyboardNav = {}

local held = nil

local TREE_REPEAT_INTERVAL = 0.06
local tree_held = {}
local list_held = {}

local _key_idx = {}
local _key_idx_ready = false
local function ensure_key_indices()
	if _key_idx_ready then
		return
	end
	_key_idx_ready = true
	if Keyboard and Keyboard.button_index then
		for _, name in ipairs({
			"left",
			"right",
			"up",
			"down",
			"left ctrl",
			"right ctrl",
			"z",
			"y",
			"left shift",
			"right shift",
			"left alt",
			"right alt",
			"delete",
			"a",
			"w",
			"s",
			"d",
			"c",
			"v",
			"g",
			"l",
			"x",
			"e",
			"f",
			"tab",
			"enter",
			"numpad enter",
		}) do
			_key_idx[name] = Keyboard.button_index(name)
		end
	end
end

local function key_held(name)
	local i = _key_idx[name]
	return i ~= nil and Keyboard.button and Keyboard.button(i) > 0.5
end

---@return boolean
KeyboardNav.ctrl_held = function()
	ensure_key_indices()
	return key_held("left ctrl") or key_held("right ctrl")
end

---@return boolean
KeyboardNav.shift_held = function()
	ensure_key_indices()
	return key_held("left shift") or key_held("right shift")
end

---@return boolean
KeyboardNav.alt_held = function()
	ensure_key_indices()
	return key_held("left alt") or key_held("right alt")
end

local function key_pressed(name)
	local i = _key_idx[name]
	return i ~= nil and Keyboard.pressed and Keyboard.pressed(i) and true or false
end

---@return "undo"|"redo"|nil
KeyboardNav.history_key = function()
	ensure_key_indices()
	if not KeyboardNav.ctrl_held() then
		return nil
	end
	if key_pressed("y") then
		return "redo"
	end
	if key_pressed("z") then
		return KeyboardNav.shift_held() and "redo" or "undo"
	end
	return nil
end

---@return boolean
KeyboardNav.delete_pressed = function()
	ensure_key_indices()
	return key_pressed("delete")
end

---@return boolean
KeyboardNav.select_all_pressed = function()
	ensure_key_indices()
	return KeyboardNav.ctrl_held() and key_pressed("a")
end

---@return boolean
KeyboardNav.duplicate_pressed = function()
	ensure_key_indices()
	return KeyboardNav.ctrl_held() and key_pressed("d")
end

---@return boolean
KeyboardNav.save_pressed = function()
	ensure_key_indices()
	return KeyboardNav.ctrl_held() and key_pressed("s")
end

---@return boolean
KeyboardNav.tab_pressed = function()
	ensure_key_indices()
	return not KeyboardNav.ctrl_held() and key_pressed("tab")
end

---@return boolean
KeyboardNav.xray_mode_held = function()
	ensure_key_indices()
	return key_held("x")
end

---@return "group"|"lock"|nil
KeyboardNav.node_key = function()
	ensure_key_indices()
	if not KeyboardNav.ctrl_held() then
		return nil
	end
	if key_pressed("g") then
		return "group"
	end
	if key_pressed("l") then
		return "lock"
	end
	return nil
end

---@return "search"|"explorer"|nil
KeyboardNav.sidebar_key = function()
	ensure_key_indices()
	if not (KeyboardNav.ctrl_held() and KeyboardNav.shift_held()) then
		return nil
	end
	if key_pressed("f") then
		return "search"
	end
	if key_pressed("e") then
		return "explorer"
	end
	return nil
end

---@return "copy"|"paste"|nil
KeyboardNav.clipboard_key = function()
	ensure_key_indices()
	if not KeyboardNav.ctrl_held() then
		return nil
	end
	if key_pressed("c") then
		return "copy"
	end
	if key_pressed("v") then
		return "paste"
	end
	return nil
end

---@param hold table   the pair's hold record (tree_held / list_held)
---@return -1|1|nil direction
local function step_pair(hold, back, forward, now)
	local direction = 0
	if key_held(forward) then
		direction = direction + 1
	end
	if key_held(back) then
		direction = direction - 1
	end
	if direction == 0 then
		hold.direction = nil
		return nil
	end
	if hold.direction ~= direction then
		hold.direction, hold.next_at = direction, now + ARROW_HOLD_DELAY
		return direction
	end
	if now >= hold.next_at then
		hold.next_at = now + TREE_REPEAT_INTERVAL
		return direction
	end
	return nil
end

---@param now number
---@return -1|1|nil direction
---@return boolean skip
KeyboardNav.tree_step = function(now)
	ensure_key_indices()
	local ctrl = KeyboardNav.ctrl_held()
	local direction = step_pair(tree_held, "w", ctrl and "" or "s", now)
	return direction, direction ~= nil and ctrl
end

---@param now number
---@return -1|1|nil direction
KeyboardNav.list_step = function(now)
	ensure_key_indices()
	return step_pair(list_held, "up", "down", now)
end

---@return "collapse"|"open"|"pick"|nil
KeyboardNav.list_key = function()
	ensure_key_indices()
	if key_pressed("left") then
		return "collapse"
	end
	if key_pressed("right") then
		return "open"
	end
	if key_pressed("enter") or key_pressed("numpad enter") then
		return "pick"
	end
	return nil
end

---@return "collapse"|"open"|nil
KeyboardNav.fold_key = function()
	ensure_key_indices()
	if KeyboardNav.ctrl_held() then
		return nil
	end
	if key_pressed("a") then
		return "collapse"
	end
	if key_pressed("d") then
		return "open"
	end
	return nil
end

---@param ctx KeyNavCtx
---@return number[]|nil, Block|nil
local function target_offset(ctx)
	local sel = ctx.sel
	if sel.canvas then
		return nil
	end
	local block = sel.block and Session.block_at(sel.block)
	if not block then
		return nil
	end
	if sel.node then
		local node = block.nodes[sel.node]
		if not node then
			return nil
		end

		if Session.is_mod_block(block) then
			return nil
		end
		node.offset = node.offset or { 0, 0 }
		return node.offset, block
	end
	block.offset = block.offset or { 0, 0 }
	return block.offset, block
end

local function move(starts, block, off, dx, dy)
	if not starts[off] then
		starts[off] = { block = block, x = off[1] or 0, y = off[2] or 0 }
	end
	off[1] = (off[1] or 0) + dx
	off[2] = (off[2] or 0) + dy
end

---@param peers table[]|nil
local function step(starts, block, off, peers, dx, dy)
	move(starts, block, off, dx, dy)
	for i = 1, peers and #peers or 0 do
		move(starts, peers[i].block, peers[i].off, dx, dy)
	end
end

---@param ctx KeyNavCtx
local function save_touched(ctx, starts)
	local saved = {}
	for _, start in pairs(starts) do
		local block_index = Session.index_of(start.block)
		if block_index and not saved[block_index] then
			saved[block_index] = true
			ctx.save(block_index)
		end
	end
end

---@param ctx KeyNavCtx
KeyboardNav.release = function(ctx)
	if not held then
		return
	end
	local starts = held.starts
	if held.dirty then
		save_touched(ctx, starts)
	end
	History.begin()
	for off, start in pairs(starts) do
		if off[1] ~= start.x or off[2] ~= start.y then
			History.record(
				History.call("set_xy", start.block, off, start.x, start.y),
				History.call("set_xy", start.block, off, off[1], off[2])
			)
		end
	end
	History.commit()
	held = nil
end

---@param ctx KeyNavCtx
KeyboardNav.update = function(ctx)
	ensure_key_indices()

	local dx, dy = 0, 0
	if key_held("left") then
		dx = dx - 1
	end
	if key_held("right") then
		dx = dx + 1
	end
	if key_held("up") then
		dy = dy - 1
	end
	if key_held("down") then
		dy = dy + 1
	end

	local off, block = nil, nil
	if dx ~= 0 or dy ~= 0 then
		off, block = target_offset(ctx)
	end
	if not off then
		KeyboardNav.release(ctx)
		return
	end

	local t = ctx.now
	if not held or held.dx ~= dx or held.dy ~= dy or held.off ~= off then

		KeyboardNav.release(ctx)
		held = { dx = dx, dy = dy, next_at = t + ARROW_HOLD_DELAY, dirty = false, off = off, starts = {} }
		step(held.starts, block, off, ctx.peers, dx, dy)
		save_touched(ctx, held.starts)
	elseif t >= held.next_at then

		repeat
			step(held.starts, block, off, ctx.peers, dx, dy)
			held.next_at = held.next_at + ARROW_REPEAT_INTERVAL
		until t < held.next_at
		held.dirty = true
	end
end

mod.hud_studio_keyboard_nav = KeyboardNav

return KeyboardNav
