--!strict
-- `unikraft instance template ls`.
local types = require("../types")

local spec: types.TableSpec = {
	noun = "Templates",
	cols = {
		METRO = { priority = 3 },
		NAME = { priority = 5 },
		STATE = { priority = 4 },
		IMAGE = { priority = 2, truncate = "middle" },
		ARGS = { priority = 0, mono = true, grow = 1 },
		MEMORY = { align = "end", priority = 3, mono = true },
		VCPUS = { align = "end", priority = 2, mono = true },
		CREATED = { priority = 1 },
	},
	-- A ready template reads "template"; one still being made from a running instance shows
	-- that instance's state until its snapshot lands.
	tones = {
		template = "accent",
		running = "success",
		standby = "info",
		starting = "warning",
		stopping = "warning",
		draining = "warning",
		stopped = "muted",
		deleted = "muted",
	},
}

return spec
