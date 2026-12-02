--!strict
-- `unikraft service ls`.
local types = require("../types")
local ui = tern.ui

-- "443, 80" -> {"443", "80"}.
local function ports(v: string): { string }
	local out = {}
	for p in v:gmatch("[^,%s]+") do
		table.insert(out, p)
	end
	return out
end

-- HANDLERS holds one JSON list per port: `["tls", "http"], ["http", "redirect"]` -> {"tls,http", "http,redirect"}.
local function handlers(v: string): { string }
	local out = {}
	for group in v:gmatch("%[(.-)%]") do
		local names = {}
		for name in group:gmatch("[%w_%-]+") do
			table.insert(names, name)
		end
		table.insert(out, table.concat(names, ","))
	end
	return out
end

-- SOURCE, DESTINATION and HANDLERS zipped by index into `443 → 8080 tls,http · 80 → 443 http,redirect`;
-- lists of unequal length leave the missing parts out.
local function zip(row: types.Row): any
	local src = ports(row.SOURCE or "")
	local dst = ports(row.DESTINATION or "")
	local hs = handlers(row.HANDLERS or "")
	local n = math.max(#src, #dst, #hs)
	if n == 0 then
		return ""
	end
	local spans: { any } = {}
	for i = 1, n do
		if i > 1 then
			table.insert(spans, ui.span("  ·  ", "dim"))
		end
		if src[i] then
			table.insert(spans, src[i])
		end
		if dst[i] then
			table.insert(spans, ui.span(if src[i] then " → " else "→ ", "muted"))
			table.insert(spans, dst[i])
		end
		if hs[i] and hs[i] ~= "" then
			table.insert(spans, ui.span(" " .. hs[i], "muted"))
		end
	end
	return spans
end

local spec: types.TableSpec = {
	noun = "Services",
	cols = {
		METRO = { priority = 2 },
		NAME = { priority = 5, truncate = "middle" },
		AUTOSCALE = { priority = 1 },
		CREATED = { priority = 1 },
		FQDN = { priority = 4, grow = 1, truncate = "middle" },
		SOURCE = { head = "PORTS", priority = 3, mono = true },
		DESTINATION = { hide = true },
		HANDLERS = { hide = true },
	},
	cell = function(h, v, row)
		if h == "FQDN" and v ~= "" then
			return ui.link(v, "https://" .. v)
		elseif h == "SOURCE" then
			return zip(row)
		elseif h == "AUTOSCALE" then
			if v == "true" then
				return { text = "on", dot = "success" }
			elseif v == "false" then
				return { text = "off", dot = "muted" }
			end
		end
		return nil
	end,
}

return spec
