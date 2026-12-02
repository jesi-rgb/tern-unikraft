--!strict
-- `unikraft cert ls`.
local types = require("../types")
local ui = tern.ui

-- Hours per unit of the CLI's relative times ("in 5 days", "2 weeks ago").
local HOURS: { [string]: number } = {
	minute = 1 / 60,
	hour = 1,
	day = 24,
	week = 24 * 7,
	month = 24 * 30,
	year = 24 * 365,
}

-- NOT-AFTER tinted by how soon it comes: past (or "just now") is error, under 14 days warning.
local function expiry(v: string): any
	if v == "" or v == "never" then
		return ui.span(v, "muted")
	end
	if v == "just now" or v:match(" ago$") then
		return ui.span(v, "error")
	end
	local n, unit = v:match("^in (%d+) (%a-)s?$")
	local hours = if n and unit and HOURS[unit] then tonumber(n) :: number * HOURS[unit] else nil
	if hours and hours < 14 * 24 then
		return ui.span(v, "warning")
	end
	return v
end

local spec: types.TableSpec = {
	noun = "Certificates",
	cols = {
		METRO = { priority = 2 },
		NAME = { priority = 5, grow = 1, truncate = "middle" },
		["COMMON-NAME"] = { priority = 3, grow = 1, truncate = "middle" },
		STATE = { priority = 5 },
		CREATED = { priority = 1 },
		["NOT-AFTER"] = { priority = 4 },
	},
	tones = {
		valid = "success",
		pending = "warning",
		error = "error",
	},
	summary = { "valid", "pending", "error" },
	cell = function(h, v, _row)
		if h == "NOT-AFTER" then
			return expiry(v)
		end
		return nil
	end,
}

return spec
