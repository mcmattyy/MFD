-- Assetto Corsa MFD
-- Copyright (C) 2026 Matteo Coletti
-- SPDX-License-Identifier: GPL-3.0-or-later

local items = {}

local function clamp(v, lo, hi)
	return math.max(lo, math.min(hi, v))
end

local function wrap(v, lo, hi)
	if v > hi then return lo end
	if v < lo then return hi end
	return v
end

function items.number(v)
	return tostring(v)
end

function items.names(names, offset)
	return function (v)
		local name
		if type(names) == 'function' then
			name = names(v)
		else
			name = names[v]
		end
		if name == nil or name == '' then
			return tostring(v + (offset or 0))
		end
		return name
	end
end

items.level = items.names({ [0] = 'OFF' })

function items.percent(decimals, percentStep)
	local pattern = '%.' .. (decimals or 0) .. 'f %%'
	return function (v)
		return string.format(pattern, v * 100 / (percentStep or 1))
	end
end

function items.stepper(def)
	local step = def.step or 1
	local format = def.format or items.number
	local limit = def.cycle and wrap or clamp
	return {
		name = def.name,
		cycle = def.cycle,
		text = function ()
			return format(def.get())
		end,
		change = function (d)
			def.set(limit(def.get() + d * step, def.min, def.max))
		end
	}
end

function items.toggle(def)
	return {
		name = def.name,
		cycle = true,
		text = function ()
			return def.get() and 'ON' or 'OFF'
		end,
		change = function ()
			def.set(not def.get())
		end
	}
end

function items.label(def)
	local format = def.format or items.number
	return {
		name = def.name,
		readOnly = true,
		text = function ()
			return format(def.get())
		end,
		change = function () end
	}
end

return items