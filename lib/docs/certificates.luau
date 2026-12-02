--!strict
-- `unikraft certificate get`.
local types = require("../types")
local ui = tern.ui

-- Expiry tone of a relative time ("in 2 months", "3 days ago", "just now"): error once past,
-- warning under 14 days out. Each unit rounds down, so "in 1 week" is 7 to 13 days.
local function expiry(v: string): string?
	if v == "just now" or string.sub(v, -4) == " ago" then
		return "error"
	end
	local n, unit = string.match(v, "^in (%d+) (%a+)$")
	if not n or not unit then
		return nil
	end
	local days = tonumber(n) or 0
	if string.find(unit, "^minute") or string.find(unit, "^hour") then
		days = 0
	elseif string.find(unit, "^week") then
		days *= 7
	elseif not string.find(unit, "^day") then
		return nil
	end
	return if days < 14 then "warning" else nil
end

local spec: types.KvSpec = {
	noun = "Certificate",
	-- pending: being issued or validated; error: issuing failed after several attempts.
	tones = {
		valid = "success",
		pending = "pending",
		error = "error",
	},
	field = function(path, v, _doc)
		if path == "common-name" then
			return ui.span(v, "strong")
		elseif path == "serial-number" then
			return ui.span(v, "mono")
		elseif path == "timestamps.not-after" then
			local tone = expiry(v)
			return if tone then ui.span(v, tone) else nil
		end
		return nil
	end,
}

return spec
