--!strict
-- `unikraft service get`.
local types = require("../types")
local ui = tern.ui

-- Handlers print as a quoted list: `["tls", "http"]`.
local function handlers(v: string): string
	local names = {}
	for name in string.gmatch(v, '"([^"]*)"') do
		table.insert(names, name)
	end
	return table.concat(names, ", ")
end

local spec: types.KvSpec = {
	noun = "Service",
	stats = { "limits.soft", "limits.hard" },
	field = function(path, v, _doc)
		if path == "domains.fqdn" and v ~= "" then
			return ui.link(v, "https://" .. v)
		elseif path == "services.handlers" then
			local text = handlers(v)
			return if text == "" then ui.span("none", "muted") else ui.span(text)
		elseif path == "services.source" or path == "services.destination" or path == "services.ip" then
			return ui.span(v, "mono")
		end
		return nil
	end,
}

return spec
