--!strict
-- The unikraft CLI's key/value documents (`get`, `ls -o kv`): `key:` padded to a shared column,
-- then the value. A `key:` with no value opens a block (keys two spaces deeper) or a list (`- key:`
-- lines, each starting an item whose other keys sit under the first). A value can run over more
-- lines (PEM blocks in `runtime.env`), from column 0 and with blank lines after it, so a blank
-- line ends a document only when a top-level key, the error box or the end follows.
local types = require("./types")
local ui = tern.ui

local MAX_DOCS = 200
-- More documents than this fold into their heads.
local OPEN_DOCS = 3

type Frame = { indent: number, entries: { types.Entry } }

-- `line` without terminal control sequences (the OSC color queries a TTY run leaves behind).
local function clean(line: string): string
	if not line:find("%c") then
		return line
	end
	return (
		line:gsub("\27%][^\7\27]*\7", "")
			:gsub("\27%][^\7\27]*\27\\", "")
			:gsub("\27%[[%d;?]*%a", "")
			:gsub("[\1-\8\11-\31\127]", "")
	)
end

local M = {}

-- Puts `entry` (key column `n`, after a dash when `dash`) under the block or list it belongs to;
-- false when the indent fits no open block (the line is then part of the previous value).
local function place(frames: { Frame }, n: number, dash: boolean, entry: types.Entry): boolean
	local depth = #frames
	while depth > 1 and frames[depth].indent > n do
		depth -= 1
	end
	local top = frames[depth]
	local owner = top.entries[#top.entries]
	if dash then
		-- An item of the list `owner` opened (or keeps open).
		if not owner or owner.children or (not owner.items and owner.value ~= "") then
			return false
		end
		local items = owner.items
		if not items then
			owner.value = nil
			items = {}
			owner.items = items
		end
		local item: { types.Entry } = { entry }
		table.insert(items, item)
		while #frames > depth do
			table.remove(frames)
		end
		table.insert(frames, { indent = n + 2, entries = item })
		return true
	end
	if n > top.indent then
		-- The first key of `owner`'s block.
		if not owner or owner.value ~= "" or owner.children or owner.items then
			return false
		end
		owner.value = nil
		local children: { types.Entry } = { entry }
		owner.children = children
		while #frames > depth do
			table.remove(frames)
		end
		table.insert(frames, { indent = n, entries = children })
		return true
	end
	while #frames > depth do
		table.remove(frames)
	end
	table.insert(top.entries, entry)
	return true
end

--- The documents in `lines` (nil unless the first line is a top-level `key:`: `-o json`, `--help`,
--- a lone error box) and the lines of the error box printed after them (metros that failed),
--- without its rule.
function M.parse(lines: { string }): ({ types.Doc }?, { string })
	local docs: { types.Doc } = {}
	local notes: { string } = {}
	local frames: { Frame } = {}
	-- The entry the last line wrote, which a line that isn't a `key:` continues.
	local last: types.Entry? = nil
	local gap = false
	for i, raw in lines do
		local line = clean(raw)
		if line:find("^\u{2502}") then
			for j = i, #lines do
				local l = clean(lines[j])
				if l:find("^\u{2502}") then
					local note = (l:gsub("^\u{2502}%s?", "")):match("^(.-)%s*$")
					if note and note ~= "" then
						table.insert(notes, note)
					end
				end
			end
			break
		end
		local ind, rest = line:match("^( *)(.-)%s*$")
		if not ind or not rest or rest == "" then
			gap = true
			continue
		end
		local n = #ind
		local dash = rest:sub(1, 2) == "- "
		local key, after = (if dash then rest:sub(3) else rest):match("^([^%s:]+):(.*)$")
		local entry: types.Entry? = nil
		if key and after and (after == "" or after:find("^%s")) then
			entry = { key = key, value = after:match("^%s*(.*)$") }
		end
		local topKey = entry ~= nil and key ~= nil and n == 0 and not dash and key:match("^[a-z][a-z0-9%-]*$") ~= nil
		if topKey and (gap or #docs == 0) then
			local doc: types.Doc = {}
			table.insert(docs, doc)
			frames = { { indent = 0, entries = doc } }
		elseif #docs == 0 then
			return nil, notes
		end
		gap = false
		if entry and (topKey or n > 0 or dash) and place(frames, n, dash, entry) then
			last = entry
		elseif last then
			local v = last.value
			last.value = if v and v ~= "" then `{v}\n{rest}` else rest
		end
	end
	return (if #docs > 0 then docs else nil), notes
end

-- A document's rows under construction: kv pairs, block nodes after their key, and sections.
type Group = { pairs: { { any } }, rows: { { any } }, subs: { any } }

type Cx = {
	spec: types.KvSpec,
	doc: types.Doc,
	hidden: { [string]: boolean },
	-- Paths the stats already show in full.
	shown: { [string]: boolean },
}

local function group(): Group
	return { pairs = {}, rows = {}, subs = {} }
end

local function isNode(v: any): boolean
	return type(v) == "table" and v.k ~= nil
end

-- The spec's rendering of the scalar at `path`: spans, or a block node.
local function render(cx: Cx, path: string, value: string): any
	local field = cx.spec.field
	local custom = if field then field(path, value, cx.doc) else nil
	if custom ~= nil then
		return custom
	end
	if value == "" then
		return ui.span("—", "muted")
	end
	-- A multi-line value (a PEM block): its first line.
	local first = value:match("^([^\n]*)\n")
	if first then
		return { ui.span(first, "mono"), ui.span(" …", "muted") }
	end
	return value
end

-- Spans `s` appended to the span list `out`.
local function append(out: { any }, s: any)
	if type(s) == "table" and s.t == nil then
		for _, x in s do
			table.insert(out, x)
		end
	else
		table.insert(out, s)
	end
end

local function nodes(g: Group, inline: boolean?): { any }
	local out = {}
	if #g.pairs > 0 then
		local kv = ui.kv(g.pairs)
		if inline then
			local p: { [string]: any } = kv.p or {}
			p.layout = "inline"
			kv.p = p
		end
		table.insert(out, kv)
	end
	if #g.rows > 0 then
		local w = 0
		for _, r in g.rows do
			w = math.max(w, utf8.len(r[1]) or #r[1])
		end
		for _, r in g.rows do
			local key = ui.node("text", { spans = { ui.span(r[1], "muted") }, min = { w = `{w + 2}ch` } })
			table.insert(out, ui.row({ key, r[2] }))
		end
	end
	for _, s in g.subs do
		table.insert(out, s)
	end
	return out
end

local fill: (g: Group, entries: { types.Entry }, prefix: string, cx: Cx) -> ()

local function scalar(g: Group, path: string, key: string, value: string, cx: Cx)
	local v = render(cx, path, value)
	if isNode(v) then
		table.insert(g.rows, { key, v })
	elseif not cx.shown[path] then
		table.insert(g.pairs, { key, v })
	end
end

local function list(g: Group, items: { { types.Entry } }, path: string, key: string, cx: Cx)
	-- One scalar per item (`domains: - fqdn: …`): one row of comma-separated values.
	local only = items[1][1].key
	local simple = true
	for _, item in items do
		local e = item[1]
		if #item ~= 1 or e.key ~= only or e.value == nil then
			simple = false
			break
		end
	end
	if simple then
		local sub = `{path}.{only}`
		if cx.hidden[sub] then
			return
		end
		local joined = {}
		for _, item in items do
			local v = render(cx, sub, item[1].value or "")
			if isNode(v) then
				table.insert(g.rows, { key, v })
			else
				if #joined > 0 then
					table.insert(joined, ui.span(", ", "muted"))
				end
				append(joined, v)
			end
		end
		if #joined > 0 then
			table.insert(g.pairs, { key, joined })
		end
		return
	end
	-- One line per item, its first value strong.
	local body = {}
	for _, item in items do
		local ig = group()
		fill(ig, item, path .. ".", cx)
		local first = ig.pairs[1]
		if first and type(first[2]) == "string" then
			first[2] = ui.span(first[2], "strong")
		end
		for _, node in nodes(ig, true) do
			table.insert(body, node)
		end
	end
	if #body > 0 then
		table.insert(g.subs, ui.section({ ui.span(key), ui.span(` {#items}`, "muted") }, body))
	end
end

-- Every block is a section of its own, nested under its parent's, so one long key only widens
-- its own block's key column.
function fill(g: Group, entries: { types.Entry }, prefix: string, cx: Cx)
	for _, e in entries do
		local path = prefix .. e.key
		if cx.hidden[path] then
			continue
		end
		if e.children then
			local sg = group()
			fill(sg, e.children, path .. ".", cx)
			local body = nodes(sg)
			if #body > 0 then
				table.insert(g.subs, ui.section(e.key, body))
			end
		elseif e.items then
			list(g, e.items, path, e.key, cx)
		else
			scalar(g, path, e.key, e.value or "", cx)
		end
	end
end

-- The scalar at dotted `path`; list keys step into their first item.
local function lookup(doc: types.Doc, path: string): string?
	local cur: { types.Entry }? = doc
	local parts = path:split(".")
	for i, part in parts do
		if not cur then
			return nil
		end
		local found: types.Entry? = nil
		for _, e in cur do
			if e.key == part then
				found = e
				break
			end
		end
		if not found then
			return nil
		end
		if i == #parts then
			return found.value
		end
		cur = found.children or (if found.items then found.items[1] else nil)
	end
	return nil
end

-- "quotas.instances.active" -> "Instances active", "resources.memory" -> "Memory".
local function statLabel(path: string): string
	local parts = path:split(".")
	local n = #parts
	local words = if n >= 3 then `{parts[n - 1]} {parts[n]}` else parts[n]
	words = words:gsub("%-", " ")
	return words:sub(1, 1):upper() .. words:sub(2)
end

--- One card per document (title and state in its head, top-level scalars, a section per block or
--- list); a single document gets its stats as a strip above the card, several get them inline.
--- `notes` (the error box after the documents) closes the view as an error card.
function M.view(docs: { types.Doc }, spec: types.KvSpec, notes: { string }?): any
	local hidden: { [string]: boolean } = {}
	for _, path in spec.hide or {} do
		hidden[path] = true
	end
	local titleKey = spec.title or "name"
	local single = #docs == 1
	local parts = {}
	for i, doc in docs do
		if i > MAX_DOCS then
			break
		end
		local cx: Cx = { spec = spec, doc = doc, hidden = hidden, shown = {} }

		local stats = {}
		for _, path in spec.stats or {} do
			local value = lookup(doc, path)
			if value and #stats < 4 then
				local v = render(cx, path, value)
				if isNode(v) then
					v = value
				else
					cx.shown[path] = true
				end
				table.insert(stats, { label = statLabel(path), value = v })
			end
		end

		local title: string?, state: string? = nil, nil
		local rest: { types.Entry } = {}
		for _, e in doc do
			if e.key == titleKey and e.value then
				title = e.value
			elseif e.key == "state" and e.value then
				state = e.value
			else
				table.insert(rest, e)
			end
		end

		local g = group()
		fill(g, rest, "", cx)
		local body = nodes(g)
		if not single and #stats > 0 then
			local items = {}
			for _, s in stats do
				table.insert(items, { s.label, s.value })
			end
			local line = ui.kv(items)
			local p: { [string]: any } = line.p or {}
			p.layout = "inline"
			line.p = p
			table.insert(body, 1, line)
		end

		local props: { [string]: any } = {}
		if state and state ~= "" then
			local tones = spec.tones
			props.meta = { ui.span(state, if tones then tones[state] or "warning" else "muted") }
		end
		if not single then
			props.key = `d{i}`
			props.collapsible = true
			props.collapsed = #docs > OPEN_DOCS
		end
		local card = ui.card(ui.span(title or spec.noun, "strong"), body, props)
		if single and #stats > 0 then
			table.insert(parts, ui.stats(stats))
		end
		table.insert(parts, card)
	end
	if #docs > MAX_DOCS then
		table.insert(parts, ui.overflow(#docs - MAX_DOCS))
	end
	if notes and #notes > 0 then
		local body = {}
		for _, note in notes do
			table.insert(body, ui.text(note))
		end
		table.insert(parts, ui.card(ui.span("Some metros failed", "strong error"), { ui.lines(body) }, { tone = "error" }))
	end
	return ui.col(parts)
end

return M
