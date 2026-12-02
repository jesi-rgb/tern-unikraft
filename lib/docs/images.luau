--!strict
-- `unikraft image get`.
local types = require("../types")
local ui = tern.ui

-- The items of a quoted list (`["/usr/bin/nginx", "-c", "/etc/nginx/nginx.conf"]`), unescaped.
local function items(v: string): { string }
	local out = {}
	local i = 1
	while true do
		local s = string.find(v, '"', i, true)
		if not s then
			break
		end
		local buf = {}
		local j = s + 1
		while j <= #v do
			local c = string.sub(v, j, j)
			if c == '"' then
				break
			elseif c == "\\" then
				local e = string.sub(v, j + 1, j + 1)
				table.insert(buf, if e == "n" then "\n" elseif e == "t" then "\t" else e)
				j += 2
			else
				table.insert(buf, c)
				j += 1
			end
		end
		table.insert(out, table.concat(buf))
		i = j + 1
	end
	return out
end

-- One argument as a shell word: quoted when empty or holding spaces, quotes or shell syntax.
local function word(a: string): string
	if a ~= "" and not string.find(a, "[%s'\"\\$`|&;<>()*?#~]") then
		return a
	end
	return "'" .. string.gsub(a, "'", "'\\''") .. "'"
end

-- `sha256:<64 hex>` cut to its first 12 hex digits.
local function digest(v: string)
	local algo, hex = string.match(v, "^([%w+._-]+):(%x+)$")
	if not algo or not hex or #hex <= 12 then
		return ui.span(v, "mono")
	end
	return ui.span(algo .. ":" .. string.sub(hex, 1, 12) .. "…", "mono")
end

local spec: types.KvSpec = {
	noun = "Image",
	title = "ref",
	field = function(path, v, _doc)
		-- Image files nest one level: kernel.digest, kernel-dbg.size, roms.digest.
		if path == "digest" or string.find(path, "^[%w-]+%.digest$") then
			return digest(v)
		elseif string.find(path, "^[%w-]+%.size$") then
			return ui.span(v, "mono")
		elseif path == "config.cmd" then
			local args = items(v)
			if #args == 0 then
				return ui.span("none", "muted")
			end
			local words = table.create(#args)
			for _, a in args do
				table.insert(words, word(a))
			end
			return ui.span(table.concat(words, " "), "mono")
		end
		return nil
	end,
}

return spec
