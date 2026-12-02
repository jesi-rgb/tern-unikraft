--!strict
-- `unikraft volume get`, `volume ls -o kv`.
local types = require("../types")
local ui = tern.ui

local spec: types.KvSpec = {
	noun = "Volume",
	tones = require("../tables/volumes").tones,
	stats = { "size", "free", "filesystem" },
	field = function(path, v, _doc)
		-- "5%   ⣦⣀⣀⣀⣀⣀⣀⣀⣀⣀": the CLI's braille bar becomes a meter, tinted like the table's.
		if path == "usage" then
			local pct = v:match("^(%d+%.?%d*)%%")
			local n = tonumber(pct)
			if pct and n then
				-- Built like the metro quota meters: the label as a span list (a lone span in a raw
				-- `ui.node` prop isn't drawn), `md` so a few percent still shows a fill.
				local m = ui.meter(n / 100, { ui.span(pct .. "%", "mono strong") })
				local p: { [string]: any } = m.p or {}
				p.thresholds = { warn = 0.8, bad = 0.95 }
				p.size = "md"
				m.p = p
				return m
			end
			return nil
		end
		local key = path:match("([^%.]+)$") or path
		if key == "size" or key == "free" or key == "uuid" then
			return ui.span(v, "mono")
		end
		return nil
	end,
}

return spec
