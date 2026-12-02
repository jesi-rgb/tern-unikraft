--!strict
-- `unikraft profile get`.
local types = require("../types")
local ui = tern.ui

local spec: types.KvSpec = {
	noun = "Profile",
	field = function(path, v, _doc)
		if path == "active" and v == "true" then
			return ui.badge("active", "success")
		elseif path == "active" then
			return ui.span(v, "muted")
		elseif path == "metros" then
			-- Metros print as a quoted list: `["fra0-fe-test"]`.
			local names = {}
			for name in string.gmatch(v, '"([^"]*)"') do
				table.insert(names, name)
			end
			return if #names == 0 then ui.span("none", "muted") else ui.span(table.concat(names, ", "))
		end
		return nil
	end,
}

return spec
