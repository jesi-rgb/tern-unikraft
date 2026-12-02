--!strict
-- `unikraft volume ls`.
local types = require("../types")
local ui = tern.ui

local spec: types.TableSpec = {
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
	cell = function(h, v, _row)
		-- "27%  ⣿⣿⣶⣀⣀⣀⣀⣀⣀⣀": the CLI's braille bar becomes a meter; blank when unknown.
		if h == "USAGE" then
			local pct = tonumber(v:match("^(%d+%.?%d*)%%"))
			return if pct then ui.meter_cell(pct / 100, { 0.8, 0.95 }) else ""
		end
		return nil
	end,
}

return spec
