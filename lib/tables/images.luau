--!strict
-- `unikraft image ls`.
local types = require("../types")
local ui = tern.ui

local spec: types.TableSpec = {
	noun = "Images",
	cols = {
		REF = { priority = 5, grow = 1, truncate = "middle" },
		DIGEST = { priority = 1, mono = true, truncate = "middle" },
	},
	cell = function(h, v, _row)
		if h == "REF" then
			return ui.span(v, "strong")
		end
		return nil
	end,
}

return spec
