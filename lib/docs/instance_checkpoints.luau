--!strict
-- `unikraft instance checkpoint get`.
local types = require("../types")

local spec: types.KvSpec = {
	noun = "Checkpoint",
	tones = { checkpoint = "accent", deleted = "muted" },
	stats = { "resources.memory", "resources.vcpus", "timing.checkpoint-time" },
	field = require("./instances").field,
}

return spec
