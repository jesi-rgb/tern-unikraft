--!strict
-- `unikraft instance template get`.
local types = require("../types")

local spec: types.KvSpec = {
	noun = "Template",
	tones = { template = "accent", deleted = "muted" },
	stats = { "resources.memory", "resources.vcpus", "timing.template-time" },
	field = require("./instances").field,
}

return spec
