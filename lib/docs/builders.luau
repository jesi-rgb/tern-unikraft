--!strict
-- `unikraft builder get`. Not sampled (it needs a build service): the fields follow the Builder
-- model in the CLI's internal/cmd/builder.go: name, metro, default, running, waiting, max-builds,
-- images (a quoted list), and instance (name, uuid).
local types = require("../types")
local ui = tern.ui

local spec: types.KvSpec = {
	noun = "Builder",
	-- Running can exceed max-builds: each replica of the build service runs up to max-builds.
	stats = { "running", "waiting", "max-builds" },
	field = function(path, v, _doc)
		if path == "default" and v == "true" then
			return ui.badge("default", "info")
		elseif path == "default" then
			return ui.span(v, "muted")
		elseif path == "waiting" and v ~= "0" then
			return ui.span(v, "mono pending")
		elseif path == "running" or path == "waiting" or path == "max-builds" then
			return ui.span(v, "mono")
		elseif path == "images" then
			local refs: { string } = {}
			for ref in string.gmatch(v, '"([^"]*)"') do
				table.insert(refs, ref)
			end
			if #refs == 0 then
				return ui.span("none", "muted")
			elseif #refs == 1 then
				return ui.span(refs[1], "mono")
			end
			local rows = table.create(#refs)
			for _, ref in refs do
				table.insert(rows, ui.text(ui.span(ref, "mono")))
			end
			return ui.lines(rows)
		end
		return nil
	end,
}

return spec
