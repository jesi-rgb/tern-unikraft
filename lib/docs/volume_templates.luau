--!strict
-- `unikraft volume template get`.
local types = require("../types")
local ui = tern.ui

local spec: types.KvSpec = {
	noun = "Template",
	tones = { template = "accent", initializing = "warning", uninitialized = "warning", error = "error" },
	stats = { "size", "filesystem" },
	field = function(path, v, _doc)
		local key = path:match("([^%.]+)$") or path
		if key == "size" or key == "uuid" then
			return ui.span(v, "mono")
		end
		return nil
	end,
}

return spec
