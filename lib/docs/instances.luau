--!strict
-- `unikraft instance get`, `instance ls -o kv`. Templates and checkpoints print the same
-- document and reuse `field`.
local types = require("../types")
local ui = tern.ui

-- Annotation values (a CA cert) run to kilobytes; show their start.
local LONG = 64

-- `ref@sha256:<64 hex>` with the digest cut to 12 hex digits.
local function image(v: string): any
	local ref, hex = v:match("^(.-)@sha256:(%x+)$")
	if ref and hex then
		local short = if #hex > 12 then hex:sub(1, 12) .. "…" else hex
		return { ui.span(ref, "mono"), ui.span("@sha256:" .. short, "mono muted") }
	end
	return ui.span(v, "mono")
end

local MONO: { [string]: boolean } = {
	uuid = true,
	["private-fqdn"] = true,
	["private-ip"] = true,
	mac = true,
	memory = true,
	vcpus = true,
	config = true,
	["cooldown-time"] = true,
}

local spec: types.KvSpec = {
	noun = "Instance",
	tones = require("../tables/instances").tones,
	stats = { "resources.memory", "resources.vcpus", "type" },
	field = function(path, v, _doc)
		if v == "" then
			return nil
		end
		if path:sub(1, 12) == "annotations." then
			local cut = utf8.offset(v, LONG + 1)
			return ui.span(if cut and cut <= #v then v:sub(1, cut - 1) .. "…" else v, "mono muted")
		end
		local key = path:match("([^%.]+)$") or path
		if key == "fqdn" then
			return ui.link(v, "https://" .. v)
		elseif key == "image" then
			return image(v)
		elseif MONO[key] or path:sub(1, 7) == "timing." then
			return ui.span(v, "mono")
		end
		return nil
	end,
}

return spec
