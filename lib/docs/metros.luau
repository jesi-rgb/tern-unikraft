--!strict
-- `unikraft metro get NAME`: quotas print `used/limit` (counts or sizes), limits print `min...max`.
local types = require("../types")
local ui = tern.ui

local online: { [string]: string } = { online = "success", offline = "error" }

local function amount(s: string): number?
	return tonumber(s) or tern.parse.size(s)
end

-- A meter of `used/limit`; nil when either side isn't a number or a size.
local function quota(value: string): any
	local used, limit = value:match("^(.-)/(.+)$")
	if not used or not limit then
		return nil
	end
	local a, b = amount(used), amount(limit)
	if not a or not b or b <= 0 then
		return nil
	end
	-- Labels go in as span lists: a lone span in a raw prop (as `total` was) isn't drawn.
	local m = ui.meter(math.min(a / b, 1), { ui.span(used, "mono strong"), ui.span(` / {limit}`, "mono muted") })
	local p: { [string]: any } = m.p or {}
	p.thresholds = { warn = 0.75, bad = 0.9 }
	p.size = "md"
	m.p = p
	return m
end

local spec: types.KvSpec = {
	noun = "Metro",
	stats = { "status.ping", "quotas.instances.active", "quotas.vcpus.active", "quotas.memory.active" },
	field = function(path, value, _doc)
		if path == "endpoint" then
			return ui.link(value, value)
		elseif path == "status.online" then
			return ui.badge(value, online[value] or "warning")
		elseif path == "status.ip" then
			-- A JSON array of strings: `["178.63.21.33"]`.
			local ips = {}
			for ip in value:gmatch('"([^"]*)"') do
				table.insert(ips, ip)
			end
			return if #ips > 0 then table.concat(ips, ", ") else nil
		elseif path:match("^quotas%.limits%.") then
			return ui.span(value, "mono")
		elseif path:match("^quotas%.") then
			return quota(value)
		elseif path == "status.ping" then
			return ui.span(value, "mono")
		end
		return nil
	end,
}

return spec
