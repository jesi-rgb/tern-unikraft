--!strict
-- One lens per resource, reading whichever shape the CLI printed: a header table (`ls`,
-- `get -o table`) or key/value documents (`get`, `ls -o kv`). Anything else (errors, `-o json`,
-- `--help`) stays raw.
local types = require("./types")
local tbl = require("./table")
local kv = require("./kv")

export type Spec = { table: types.TableSpec, kv: types.KvSpec }

type S = { lines: { string } }

local M = {}

function M.define(id: string, spec: Spec)
	tern.lens.define(id, {
		open = function(_run, _cx): S
			return { lines = {} }
		end,
		line = function(s: S, l)
			table.insert(s.lines, l.text)
		end,
		finish = function(_s: S, _status: number) end,
		view = function(s: S)
			local t = tbl.parse(s.lines)
			if t then
				return tbl.view(t, spec.table)
			end
			local docs, notes = kv.parse(s.lines)
			if docs then
				return kv.view(docs, spec.kv, notes)
			end
			return nil
		end,
	})
end

return M
