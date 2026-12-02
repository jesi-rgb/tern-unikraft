--!strict
-- `unikraft profile ls`.
local types = require("../types")
local ui = tern.ui

local spec: types.TableSpec = {
	noun = "Profiles",
	cols = {
		NAME = { priority = 5 },
		ACTIVE = { priority = 4 },
		METROS = { priority = 3, grow = 1 },
	},
	cell = function(h, v, _row)
		if h == "ACTIVE" then
			if v == "true" then
				return { badge = { text = "active", tone = "success" } }
			end
			return ""
		elseif h == "METROS" then
			-- `["fra", "dal"]` -> `fra, dal`
			return ui.span((v:gsub('[%[%]"]', "")), "muted")
		end
		return nil
	end,
}

return spec
