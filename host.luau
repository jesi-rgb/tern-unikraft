--!strict
local ui = tern.ui

-- A fixed-width table as the unikraft CLI prints it: an all-caps header whose column starts
-- delimit every row. Cells may be empty (FQDN, ARGS) or hold spaces ("2 months ago"), and on a
-- TTY columns are padded with a single space, so rows are sliced at the header's offsets.
-- `notes` holds whatever follows the table (the error box of a metro that failed).
type Table = { head: { string }, starts: { number }, rows: { { string } }, notes: { string } }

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

local function parse(lines: { string }): Table?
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

type ColSpec = { align: string?, grow: number?, priority: number?, mono: boolean?, truncate: string? }

type LensSpec = {
	-- Stat label of the row count ("Instances").
	noun: string,
	-- Column layout by header.
	cols: { [string]: ColSpec },
	-- Dot tone of each STATE value; unknown states get "warning".
	tones: { [string]: string },
	-- States counted in the stats, in order.
	summary: { string },
	-- Lens-specific cell for header `h` and text `v`; nil falls back to the shared cells.
	cell: ((h: string, v: string) -> any)?,
}

type S = { lines: { string } }

-- Defines lens `id` over a unikraft `ls` table: state counts, the table, and a card for the errors
-- printed after it. Output with no table (errors, -o json/yaml, --help) stays raw.
local function table_lens(id: string, spec: LensSpec)
	tern.lens.define(id, {
		open = function(_run, _cx): S
			return { lines = {} }
		end,
		line = function(s: S, l)
			table.insert(s.lines, l.text)
		end,
		finish = function(_s: S, _status: number) end,
		view = function(s: S)
			local t = parse(s.lines)
			if not t then
				return nil
			end

			local cols = {}
			for _, h in t.head do
				local c = spec.cols[h] or {}
				table.insert(cols, {
					id = h:lower(),
					head = h,
					align = c.align,
					grow = c.grow,
					priority = c.priority,
					mono = c.mono,
					truncate = c.truncate,
				})
			end

			local counts: { [string]: number } = {}
			local rows = {}
			for r, raw in t.rows do
				local cells = {}
				for i, v in raw do
					local h = t.head[i]
					local custom = if spec.cell then spec.cell(h, v) else nil
					if custom ~= nil then
						cells[i] = custom
					elseif h == "STATE" then
						counts[v] = (counts[v] or 0) + 1
						cells[i] = { text = v, dot = spec.tones[v] or "warning" }
					elseif h == "NAME" then
						cells[i] = ui.span(v, "strong")
					elseif h == "CREATED" or h == "METRO" then
						cells[i] = ui.span(v, "muted")
					else
						cells[i] = v
					end
				end
				table.insert(rows, { id = `r{r}`, cells = cells })
			end

			local stats = { { label = spec.noun, value = tostring(#t.rows) } }
			for _, state in spec.summary do
				if counts[state] then
					table.insert(stats, { label = state, value = tostring(counts[state]), tone = spec.tones[state] })
				end
			end

			local parts = { ui.stats(stats), ui.table(cols, rows, { empty = `No {spec.noun:lower()}` }) }
			if #t.notes > 0 then
				local body = {}
				for _, note in t.notes do
					table.insert(body, ui.text(note))
				end
				table.insert(parts, ui.card(ui.span("Some metros failed", "strong error"), { ui.lines(body) }, { tone = "error" }))
			end
			return ui.col(parts)
		end,
	})
end

table_lens("instances", {
	noun = "Instances",
	cols = {
		METRO = { priority = 3 },
		NAME = { priority = 5 },
		STATE = { priority = 5 },
		IMAGE = { priority = 2, truncate = "middle" },
		ARGS = { priority = 0, mono = true, grow = 1 },
		MEMORY = { align = "end", priority = 3, mono = true },
		VCPUS = { align = "end", priority = 2, mono = true },
		FQDN = { priority = 4, grow = 1, truncate = "middle" },
		CREATED = { priority = 1 },
	},
	tones = {
		running = "success",
		standby = "info",
		starting = "warning",
		stopping = "warning",
		draining = "warning",
		stopped = "muted",
	},
	summary = { "running", "standby", "stopped" },
	cell = function(h, v)
		if h == "FQDN" and v ~= "" then
			return ui.link(v, "https://" .. v)
		end
		return nil
	end,
})

table_lens("volumes", {
	noun = "Volumes",
	cols = {
		METRO = { priority = 3 },
		NAME = { priority = 5, grow = 1 },
		STATE = { priority = 5 },
		USAGE = { priority = 4, grow = 1 },
		FREE = { align = "end", priority = 2, mono = true },
		SIZE = { align = "end", priority = 4, mono = true },
		CREATED = { priority = 1 },
	},
	tones = {
		mounted = "success",
		available = "info",
		idle = "muted",
		busy = "warning",
		deleting = "warning",
		error = "error",
	},
	summary = { "mounted", "available", "idle" },
	cell = function(h, v)
		-- "27%  ⣿⣿⣶⣀⣀⣀⣀⣀⣀⣀": the CLI's braille bar becomes a meter; blank when unknown.
		if h == "USAGE" then
			local pct = tonumber(v:match("^(%d+%.?%d*)%%"))
			return if pct then ui.meter_cell(pct / 100, { 0.8, 0.95 }) else ""
		end
		return nil
	end,
})
