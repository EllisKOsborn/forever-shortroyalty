-- The real width of a text in one of our bundled fonts (v0.19.7). The stub's
-- 7 px a letter is only a rough guide; this reads the letter widths from the
-- font file itself (cmap format 4 + hmtx), so a test can say whether a word
-- fits its column.
local M = {}

local function u16(s, at) -- at = byte offset from 0
	local a, b = s:byte(at + 1, at + 2)
	return a * 256 + b
end
local function u32(s, at) return u16(s, at) * 65536 + u16(s, at + 2) end

-- "Healer" -> code points (UTF-8; three bytes are enough for "…" and "•").
local function codes(text)
	local out, i = {}, 1
	while i <= #text do
		local c = text:byte(i)
		if c < 0x80 then
			out[#out + 1], i = c, i + 1
		elseif c < 0xE0 then
			out[#out + 1], i = (c - 0xC0) * 64 + text:byte(i + 1) - 0x80, i + 2
		else
			out[#out + 1], i = (c - 0xE0) * 4096 + (text:byte(i + 1) - 0x80) * 64 + text:byte(i + 2) - 0x80, i + 3
		end
	end
	return out
end

-- Returns width(text, size) in px for a .ttf file.
function M.load(path)
	local f = assert(io.open(path, "rb"))
	local s = f:read("*a")
	f:close()
	local tables = {}
	for i = 0, u16(s, 4) - 1 do
		local rec = 12 + i * 16
		tables[s:sub(rec + 1, rec + 4)] = u32(s, rec + 8)
	end
	local unitsPerEm = u16(s, tables.head + 18)
	local metrics = u16(s, tables.hhea + 34)
	local cmap
	for i = 0, u16(s, tables.cmap + 2) - 1 do
		local at = tables.cmap + u32(s, tables.cmap + 4 + i * 8 + 4)
		if u16(s, at) == 4 then cmap = at break end
	end
	assert(cmap, "no format 4 cmap in " .. path)
	local segX2 = u16(s, cmap + 6)
	local function glyph(code)
		for seg = 0, segX2 - 2, 2 do
			if code <= u16(s, cmap + 14 + seg) then
				local start = u16(s, cmap + 16 + segX2 + seg)
				if code < start then return 0 end
				local delta = u16(s, cmap + 16 + segX2 * 2 + seg)
				local rangeAt = cmap + 16 + segX2 * 3 + seg
				local range = u16(s, rangeAt)
				if range == 0 then return (code + delta) % 65536 end
				local g = u16(s, rangeAt + range + (code - start) * 2)
				return g == 0 and 0 or (g + delta) % 65536
			end
		end
		return 0
	end
	return function(text, size)
		local units = 0
		for _, code in ipairs(codes(text)) do
			local g = glyph(code)
			assert(g ~= 0, "the font has no letter " .. code)
			units = units + u16(s, tables.hmtx + math.min(g, metrics - 1) * 4)
		end
		return units * size / unitsPerEm
	end
end

return M
