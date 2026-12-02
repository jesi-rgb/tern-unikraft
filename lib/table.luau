--!strict
-- The unikraft CLI's fixed-width tables: an all-caps header whose column starts delimit every
-- row. Cells may be empty (FQDN, ARGS) or hold spaces ("2 months ago"), and columns are padded
-- with as little as one space, so rows are sliced at the header's offsets. Headers may repeat
-- (`metro ls -f +quotas` prints USED LIMIT per quota).
local types = require("./types")
local ui = tern.ui

local MAX_ROWS = 2000

--- `notes` holds whatever follows the table (the error box of a metro that failed).
export type Table = { head: { string }, starts: { number }, rows: { { string } }, notes: { string } }

-- Header columns and their 1-based character offsets; nil when `line` isn't a header.
local function header(line: string): ({ string }?, { number }?)
	if not line:match("^%u[%u%d%-%%_]*") or line:match("%l") then
		return nil, nil
	end
	local head, starts = {}, {}
	for pos, word in line:gmatch("()(%S+)") do
		table.insert(head, word)
		table.insert(starts, utf8.len(line:sub(1, pos - 1)) :: number + 1)
	end
	if #head < 2 then
		return nil, nil
	end
	return head, starts
end

-- Characters `from`..`to` (inclusive, 1-based; `to` nil = end) of `s`, trimmed.
local function slice(s: string, from: number, to: number?): string
	local n = utf8.len(s) or #s
	if from > n then
		return ""
	end
	local a = utf8.offset(s, from) :: number
	local b = if to and to < n then (utf8.offset(s, to + 1) :: number) - 1 else #s
	return (s:sub(a, b):match("^%s*(.-)%s*$")) :: string
end

-- Headers the shared cells know, for resolving shortened headers without a spec entry.
local SHARED = { "STATE", "NAME", "CREATED", "METRO" }

-- In a narrow terminal the CLI cuts headers to fit (`DESTINATI…`). Each cut header becomes the one
-- spec or shared header it is a prefix of, so column specs and `row` lookups still apply; cells
-- stay as cut as the CLI printed them.
local function resolve(head: { string }, specs: { [string]: types.ColSpec }): { string }
	local out = table.clone(head)
	for i, h in head do
		local prefix = h:match("^(.-)\u{2026}$")
		if prefix and prefix ~= "" then
			local found: string? = nil
			local many = false
			local function try(name: string)
				if name:sub(1, #prefix) == prefix and name ~= found then
					many = found ~= nil
					found = name
				end
			end
			for name in specs do
				try(name)
			end
			for _, name in SHARED do
				try(name)
			end
			if found and not many then
				out[i] = found
			end
		end
	end
	return out
end

local M = {}

--- The last table in `lines`, or nil when there is none.
function M.parse(lines: { string }): Table?
	local t: Table? = nil
	local ended = false
	for _, line in lines do
		local head, starts = header(line)
		if head and starts then
			-- `--watch` reprints the table; keep only the latest.
			t = { head = head, starts = starts, rows = {}, notes = {} }
			ended = false
		elseif t then
			-- A blank or box-drawn line ends the rows; the rest are notes.
			ended = ended or not line:match("^%S") or line:match("^\u{2502}") ~= nil
			if not ended then
				local row = {}
				for i, from in t.starts do
					local nxt = t.starts[i + 1]
					row[i] = slice(line, from, if nxt then nxt - 1 else nil)
				end
				table.insert(t.rows, row)
			else
				local note = (line:gsub("^\u{2502}%s?", "")):match("^(.-)%s*$") :: string
				if note ~= "" then
					table.insert(t.notes, note)
				end
			end
		end
	end
	return t
end

--- State counts, the table, and a card for the errors printed after it.
function M.view(t: Table, spec: types.TableSpec)
	local specs = spec.cols or {}
	local tones = spec.tones
	local head = resolve(t.head, specs)

	local shown: { number } = {}
	local cols = {}
	for i, h in head do
		local c = specs[h] or {}
		if not c.hide then
			table.insert(shown, i)
			table.insert(cols, {
				id = `c{i}`,
				head = c.head or h,
				align = c.align,
				grow = c.grow,
				priority = c.priority,
				mono = c.mono,
				truncate = c.truncate,
			})
		end
	end

	local counts: { [string]: number } = {}
	local rows = {}
	for r, raw in t.rows do
		local byhead: types.Row = {}
		for i, v in raw do
			local h = head[i]
			if byhead[h] == nil then
				byhead[h] = v
			end
			if h == "STATE" then
				counts[v] = (counts[v] or 0) + 1
			end
		end
		if r <= MAX_ROWS then
			-- Cells are positional: one per shown column, in order.
			local cells = {}
			for _, i in shown do
				local h, v = head[i], raw[i]
				local custom = if spec.cell then spec.cell(h, v, byhead) else nil
				if custom ~= nil then
					table.insert(cells, custom)
				elseif h == "STATE" and tones and v ~= "" then
					table.insert(cells, { text = v, dot = tones[v] or "warning" })
				elseif h == "NAME" then
					table.insert(cells, ui.span(v, "strong"))
				elseif h == "CREATED" or h == "METRO" then
					table.insert(cells, ui.span(v, "muted"))
				else
					table.insert(cells, v)
				end
			end
			table.insert(rows, { id = `r{r}`, cells = cells })
		end
	end

	local stats = { { label = spec.noun, value = tostring(#t.rows) } }
	for _, state in spec.summary or {} do
		if counts[state] then
			table.insert(stats, {
				label = state,
				value = tostring(counts[state]),
				tone = if tones then tones[state] else nil,
			})
		end
	end

	local parts = { ui.stats(stats), ui.table(cols, rows, { empty = `No {spec.noun:lower()}` }) }
	if #t.rows > MAX_ROWS then
		table.insert(parts, ui.overflow(#t.rows - MAX_ROWS))
	end
	if #t.notes > 0 then
		local body = {}
		for _, note in t.notes do
			table.insert(body, ui.text(note))
		end
		table.insert(parts, ui.card(ui.span("Some metros failed", "strong error"), { ui.lines(body) }, { tone = "error" }))
	end
	return ui.col(parts)
end

return M
