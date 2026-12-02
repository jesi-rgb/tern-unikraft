--!strict
-- `unikraft instance ls`.
local types = require("../types")
local ui = tern.ui

local spec: types.TableSpec = {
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
	cell = function(h, v, _row)
		if h == "FQDN" and v ~= "" then
			return ui.link(v, "https://" .. v)
		end
		return nil
	end,
}

return spec
