--!strict
-- `unikraft instance history`, `instance template history`, `instance checkpoint history`:
-- the lineage of a target, one row per instance, template or checkpoint in it. 0.9.0 prints
-- METRO TARGET NAME CREATED (+UUID); later CLIs print GRAPH NAME STATE CREATED by default, with
-- METRO KIND UUID PARENT RELATION TARGET on request.
local types = require("../types")
local ui = tern.ui

-- Marks the requested target's node in the GRAPH column.
local TARGET_MARK = "\u{25C9}"

local spec: types.TableSpec = {
	noun = "History",
	cols = {
		GRAPH = { head = "", priority = 5, mono = true },
		METRO = { priority = 2 },
		TARGET = { priority = 1, truncate = "middle" },
		NAME = { priority = 5 },
		KIND = { priority = 3 },
		STATE = { priority = 4 },
		RELATION = { priority = 2 },
		PARENT = { priority = 2, truncate = "middle" },
		CREATED = { priority = 3 },
		UUID = { priority = 0, mono = true, truncate = "middle" },
	},
	tones = {
		running = "success",
		standby = "info",
		starting = "warning",
		stopping = "warning",
		draining = "warning",
		stopped = "muted",
		template = "accent",
		checkpoint = "info",
		deleted = "muted",
	},
	summary = { "running", "standby", "stopped", "template", "checkpoint", "deleted" },
	cell = function(h, v, row)
		if h == "GRAPH" then
			local a, b = v:find(TARGET_MARK, 1, true)
			if a and b then
				return { ui.span(v:sub(1, a - 1), "mono"), ui.span(TARGET_MARK, "mono accent"), ui.span(v:sub(b + 1), "mono") }
			end
		elseif h == "NAME" then
			-- A deleted instance has no name left.
			if v == "" then
				return ui.span("deleted", "muted")
			end
			if (row.GRAPH or ""):find(TARGET_MARK, 1, true) then
				return ui.span(v, "strong accent")
			end
		elseif h == "TARGET" or h == "KIND" or h == "UUID" then
			return ui.span(v, "muted")
		elseif h == "RELATION" then
			-- "forked-live-from" -> "forked live from".
			return ui.span((v:gsub("%-", " ")), "muted")
		end
		return nil
	end,
}

return spec
