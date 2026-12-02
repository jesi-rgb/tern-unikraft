--!strict
-- Contracts shared by the lens modules. A resource's lens takes a TableSpec (`ls`, `-o table`)
-- and a KvSpec (`get`, `-o kv`); lib/lens.luau picks one by the shape of the output.

--- Layout of one table column, keyed by its header in TableSpec.cols.
export type ColSpec = {
	-- Header label shown instead of the CLI's ("PORTS" for SOURCE).
	head: string?,
	align: string?,
	grow: number?,
	priority: number?,
	mono: boolean?,
	truncate: string?,
	-- Leave the column out (its values stay readable through `row` in TableSpec.cell).
	hide: boolean?,
}

--- One table row: header -> trimmed cell text. A header printed twice keeps its first value.
export type Row = { [string]: string }

export type TableSpec = {
	-- Plural noun: the row-count stat label and the empty-table text ("Instances").
	noun: string,
	cols: { [string]: ColSpec }?,
	-- Dot tone of each STATE value; unknown states get "warning". Nil: STATE is plain text.
	tones: { [string]: string }?,
	-- STATE values counted in the stats, in order.
	summary: { string }?,
	-- Cell for header `h`, text `v` in `row`; nil falls back to the shared cells
	-- (STATE dot, NAME strong, CREATED/METRO muted, else text).
	cell: ((h: string, v: string, row: Row) -> any)?,
}

--- One `key: value` line of a key/value document and what nests under it.
export type Entry = {
	key: string,
	-- Scalar text; nil when the key opens a block (`resources:`) or a list (`roms:`).
	value: string?,
	-- Nested keys (`resources:` -> memory, vcpus).
	children: { Entry }?,
	-- List items (`- name: ...` blocks), each a list of entries.
	items: { { Entry } }?,
}

--- One document: the top-level entries of one resource, in printed order. `get a b` prints one
--- document per resource, separated by a blank line.
export type Doc = { Entry }

export type KvSpec = {
	-- Singular noun ("Instance").
	noun: string,
	-- Top-level key naming the document; default "name".
	title: string?,
	-- Dot tone of each `state` value; unknown states get "warning".
	tones: { [string]: string }?,
	-- Dotted paths shown as headline stats, in order ("resources.memory").
	stats: { string }?,
	-- Dotted paths left out. List items' keys are addressed through the list: "roms.image".
	hide: { string }?,
	-- Value node for the entry at dotted `path` with text `value` in `doc`; nil = default text.
	field: ((path: string, value: string, doc: Doc) -> any)?,
}

return {}
