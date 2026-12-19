-- Assetto Corsa MFD
-- Copyright (C) 2026 Matteo Coletti
-- SPDX-License-Identifier: GPL-3.0-or-later

local settings = {}

local saved = ac.storage({ highlight = 1, unit = 1, opacity = 0.88 })

local COLORS = {
	{ name = 'Red', color = rgbm(1, 0.15, 0.1, 1) },
	{ name = 'Amber', color = rgbm(1, 0.75, 0, 1) },
	{ name = 'Green', color = rgbm(0.2, 0.9, 0.3, 1) },
	{ name = 'Cyan', color = rgbm(0, 0.8, 1, 1) },
	{ name = 'Blue', color = rgbm(0.3, 0.5, 1, 1) },
	{ name = 'Purple', color = rgbm(0.75, 0.4, 1, 1) }
}

local UNITS = { '°C', '°F' }

function settings.accent()
	return (COLORS[saved.highlight] or COLORS[1]).color
end

function settings.activeBg()
	local c = settings.accent()
	return rgbm(c.r * 0.6, c.g * 0.6, c.b * 0.6, 1)
end

function settings.opacity()
	return saved.opacity
end

function settings.temperature(celsius)
	if saved.unit == 2 then
		return string.format('%.1f °F', celsius * 9 / 5 + 32)
	end
	return string.format('%.1f °C', celsius)
end

settings.highlightOption = {
	name = 'Highlight', min = 1, max = #COLORS, cycle = true,
	format = function (v) return COLORS[v].name end,
	get = function () return saved.highlight end,
	set = function (v) saved.highlight = v end
}

settings.unitOption = {
	name = 'Temperature unit', min = 1, max = #UNITS, cycle = true,
	format = function (v) return UNITS[v] end,
	get = function () return saved.unit end,
	set = function (v) saved.unit = v end
}

settings.opacityOption = {
	name = 'Opacity', min = 0.3, max = 1, step = 0.05,
	format = function (v) return string.format('%d %%', math.floor(v * 100 + 0.5)) end,
	get = function () return saved.opacity end,
	set = function (v) saved.opacity = math.floor(v * 100 + 0.5) / 100 end
}

return settings