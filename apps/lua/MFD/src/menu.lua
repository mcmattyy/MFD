-- Assetto Corsa MFD
-- Copyright (C) 2026 Matteo Coletti
-- SPDX-License-Identifier: GPL-3.0-or-later

local pages = require('src/pages')

local menu = { pages = pages, page = 1, row = 1 }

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
	menu.page, menu.row = page, 0
	menu.move(1)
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
	{ name = '-', action = function () menu.change(-1) end },
	{ name = '+', action = function () menu.change(1) end },
	{ name = 'Previous Page', action = menu.previousPage },
	{ name = 'Next Page', action = menu.nextPage }
}

for _, control in ipairs(menu.controls) do
	control.button = ac.ControlButton('MatteoColetti.MFD/' .. control.name)
	control.button:onPressed(control.action)
end

return menu