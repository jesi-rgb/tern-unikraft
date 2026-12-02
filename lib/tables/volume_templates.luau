--!strict
-- `unikraft volume template ls`.
local types = require("../types")
local ui = tern.ui

local spec: types.TableSpec = {
	noun = "Templates",
	cols = {
		METRO = { priority = 3 },
		NAME = { priority = 5, grow = 1 },
		STATE = { priority = 4 },
		SIZE = { align = "end", priority = 4, mono = true },
		CREATED = { priority = 1 },
	},
	-- Always "template" for a volume template.
	tones = {
		template = "accent",
	},
	cell = function(h, v, _row)
		-- Volume templates need no name.
		if h == "NAME" and v == "" then
			return ui.span("unnamed", "muted")
		end
		return nil
	end,
}

return spec
