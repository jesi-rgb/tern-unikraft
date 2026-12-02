--!strict
-- `unikraft metro ls`, with `-f +status` (IP PING ONLINE) and `-f +quotas` (a USED LIMIT pair per
-- usage quota, then a MIN MAX pair per size limit; the repeated headers share one ColSpec).
local types = require("../types")
local ui = tern.ui

local QUOTA: types.ColSpec = { align = "end", priority = 1, mono = true }

-- The CLI's ping colors: under 100ms good, under 250ms slow, else bad ("93ms", "1.204s").
local function pingTone(v: string): string
	if v:match("µs$") then
		return "success"
	end
	local ms = tonumber(v:match("^(%d+)ms$"))
	if not ms then
		return "error"
	end
	return if ms < 100 then "success" elseif ms < 250 then "warning" else "error"
end

local spec: types.TableSpec = {
	noun = "Metros",
	cols = {
		NAME = { priority = 5 },
		LOCATION = { priority = 2 },
		ENDPOINT = { priority = 4, grow = 1, truncate = "middle" },
		IP = { priority = 2, mono = true },
		PING = { align = "end", priority = 3, mono = true },
		ONLINE = { priority = 4 },
		USED = QUOTA,
		LIMIT = QUOTA,
		MIN = QUOTA,
		MAX = QUOTA,
	},
	cell = function(h, v, _row)
		if v == "" then
			return nil
		elseif h == "ENDPOINT" then
			-- A cell cut to fit ("https://api.fra…") is no longer a usable URL.
			if v:find("…", 1, true) then
				return v
			end
			return ui.link(v, v)
		elseif h == "LOCATION" then
			return ui.span(v, "muted")
		elseif h == "IP" then
			-- `["178.63.21.33", "…"]` -> `178.63.21.33, …`
			return (v:gsub('[%[%]"]', ""))
		elseif h == "PING" then
			return ui.span(v, pingTone(v))
		elseif h == "ONLINE" then
			return { text = v, dot = if v == "online" then "success" elseif v == "offline" then "error" else "warning" }
		end
		return nil
	end,
}

return spec
