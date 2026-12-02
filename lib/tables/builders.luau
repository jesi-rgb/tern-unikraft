--!strict
-- `unikraft builder ls`: NAME METRO DEFAULT RUNNING WAITING MAX-BUILDS, plus IMAGES and INSTANCE
-- with `-f +images,+instance`. Builders have no state; RUNNING may exceed MAX-BUILDS (the limit is
-- per build-service replica).
local types = require("../types")
local ui = tern.ui

local COUNT: types.ColSpec = { align = "end", priority = 3, mono = true }

local spec: types.TableSpec = {
	noun = "Builders",
	cols = {
		NAME = { priority = 5 },
		METRO = { priority = 3 },
		DEFAULT = { priority = 4 },
		RUNNING = COUNT,
		WAITING = COUNT,
		["MAX-BUILDS"] = { head = "MAX BUILDS", align = "end", priority = 2, mono = true },
		IMAGES = { priority = 1, grow = 1, truncate = "middle" },
		INSTANCE = { priority = 2 },
	},
	cell = function(h, v, _row)
		if h == "DEFAULT" then
			if v == "true" then
				return { badge = { text = "default", tone = "accent" } }
			end
			return ""
		elseif h == "WAITING" and v ~= "" and v ~= "0" then
			return ui.span(v, "warning")
		end
		return nil
	end,
}

return spec
