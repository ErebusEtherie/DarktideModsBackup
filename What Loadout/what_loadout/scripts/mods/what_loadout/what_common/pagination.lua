-- Stateless list paging. Selection and row formatting belong to each browser.
local Pagination = {}

local function normalized_size(page_size)
	return math.max(1, math.floor(tonumber(page_size) or 1))
end

function Pagination.page_count(total, page_size)
	return math.max(1, math.ceil((tonumber(total) or 0) / normalized_size(page_size)))
end

function Pagination.clamp_page(page, total, page_size)
	return math.max(1, math.min(Pagination.page_count(total, page_size),
		math.floor(tonumber(page) or 1)))
end

function Pagination.page_for_index(index, page_size)
	return math.floor((index - 1) / normalized_size(page_size)) + 1
end

function Pagination.index(page, slot, page_size)
	return (page - 1) * normalized_size(page_size) + slot
end

function Pagination.paginate(list, page, page_size)
	list = list or {}
	page_size = normalized_size(page_size)
	local total = #list
	local pages = Pagination.page_count(total, page_size)
	page = Pagination.clamp_page(page, total, page_size)
	local first = Pagination.index(page, 1, page_size)
	local rows = {}
	for i = first, math.min(total, first + page_size - 1) do
		rows[#rows + 1] = list[i]
	end
	return {
		rows = rows, page = page, pages = pages, total = total,
		has_prev = page > 1, has_next = page < pages,
	}
end

return Pagination
