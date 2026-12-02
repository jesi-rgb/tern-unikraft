--!strict
-- `unikraft instance history -o kv` (also templates, checkpoints): one document per snapshot,
-- `target` naming the metro/instance it was taken from.
local types = require("../types")
local ui = tern.ui

local spec: types.KvSpec = {
	noun = "Snapshot",
	field = function(path, v, _doc)
		if path == "uuid" or path == "target" then
			return ui.span(v, "mono")
		end
		return nil
	end,
}

return spec
