-- Assetto Corsa MFD
-- Copyright (C) 2026 Matteo Coletti
-- SPDX-License-Identifier: GPL-3.0-or-later

local pages = require('src/pages')

local menu = { pages = pages, page = 1, row = 1, lastPage = 1 }

local HOLD_DELAY = 0.4
local REPEAT_START = 0.12
local REPEAT_MIN = 0.03
local REPEAT_ACCEL = 0.06

menu.holdDelay = HOLD_DELAY

function menu.repeatInterval(held)
	return math.max(REPEAT_MIN, REPEAT_START - (held - HOLD_DELAY) * REPEAT_ACCEL)
end

function menu.items()
	local car = ac.getCar(0)
	if not car then return {} end
	return pages[menu.page].build(car)
end

function menu.move(d)
	local list = menu.items()
	local count = #list
	local row = menu.row
	for _ = 1, count do
		row = (row - 1 + d) % count + 1
		if not list[row].readOnly then
			menu.row = row
			return
		end
	end
end

function menu.setPage(page)
	if not pages[menu.page].hide then
		menu.lastPage = menu.page
	end
	menu.page, menu.row = page, 0
	menu.move(1)
end

function menu.reveal()
	menu.setPage(menu.lastPage)
end

function menu.onSessionStart()
	if pages[menu.page].hide then
		menu.reveal()
	end
end

local function stepPage(d)
	local count = #pages
	local page = menu.page
	for _ = 1, count do
		page = (page - 1 + d) % count + 1
		if not pages[page].mouseOnly then
			menu.setPage(page)
			return
		end
	end
end

function menu.nextPage()
	stepPage(1)
end

function menu.previousPage()
	stepPage(-1)
end

function menu.change(d)
	local item = menu.items()[menu.row]
	if item then item.change(d) end
end

menu.controls = {
	{ name = 'Up', action = function () menu.move(-1) end },
	{ name = 'Down', action = function () menu.move(1) end },
	{ name = '-', step = -1, action = function () menu.change(-1) end },
	{ name = '+', step = 1, action = function () menu.change(1) end },
	{ name = 'Previous Page', action = menu.previousPage },
	{ name = 'Next Page', action = menu.nextPage }
}

for _, control in ipairs(menu.controls) do
	control.button = ac.ControlButton('MatteoColetti.MFD/' .. control.name)
	control.button:onPressed(control.action)
end

function menu.update(dt)
	dt = math.min(dt or 0, 0.1)
	for _, control in ipairs(menu.controls) do
		if control.step then
			if control.button:down() then
				control.held = (control.held or 0) + dt
				if control.held >= HOLD_DELAY then
					control.tick = (control.tick or 0) + dt
					local interval = menu.repeatInterval(control.held)
					local item = menu.items()[menu.row]
					while control.tick >= interval do
						control.tick = control.tick - interval
						if item and not item.cycle then
							item.change(control.step)
						end
					end
				end
			else
				control.held, control.tick = 0, 0
			end
		end
	end
end

return menu