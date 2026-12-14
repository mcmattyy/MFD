-- Assetto Corsa MFD
-- Copyright (C) 2026 Matteo Coletti
-- SPDX-License-Identifier: GPL-3.0-or-later

local menu = require('src/menu')
local items = require('src/items')
local settings = require('src/settings')

local ROW_H = 28
local GAP = 8
local SPACING_Y = 4
local BUTTON_W = 32
local VALUE_W = 100
local MIN_NAME_W = 130
local CONTROL_NAME_W = 80
local CONTROL_W = 180
local HEADER_H = 80

local LEFT = vec2(0, 0.5)
local CENTER = vec2(0.5, 0.5)
local RIGHT = vec2(1, 0.5)

local settingsItems = {
	items.stepper(settings.highlightOption),
	items.stepper(settings.unitOption)
}

local layout

local function buildLayout()
	local car = ac.getCar(0)
	if not car then return nil end

	local nameW, valueW, rows = MIN_NAME_W, VALUE_W, #menu.controls

	local function measure(list)
		rows = math.max(rows, #list)
		for _, item in ipairs(list) do
			nameW = math.max(nameW, ui.measureText(item.name).x + GAP)
			valueW = math.max(valueW, ui.measureText(item.text()).x + GAP)
		end
	end

	for _, page in ipairs(menu.pages) do
		measure(page.build(car))
	end
	measure(settingsItems)

	local total = nameW + valueW + BUTTON_W * 2 + GAP * 3

	return {
		nameW = nameW,
		valueW = valueW,
		total = total,
		size = vec2(total, HEADER_H + rows * (ROW_H + SPACING_Y))
	}
end

local function cell(text, align, width, color)
	if color then ui.pushStyleColor(ui.StyleColor.Text, color) end
	ui.textAligned(text, align, vec2(width, ROW_H))
	if color then ui.popStyleColor() end
end

local function drawPageSelector()
	local count = #menu.pages
	local width = (layout.total - GAP * (count - 1)) / count

	for i, page in ipairs(menu.pages) do
		if i > 1 then ui.sameLine(0, GAP) end

		local active = i == menu.page
		if active then ui.pushStyleColor(ui.StyleColor.Button, settings.activeBg()) end
		if ui.button(page.name, vec2(width, ROW_H)) then menu.setPage(i) end
		if active then ui.popStyleColor() end
	end
end

local function drawRow(id, item, color, press)
	local minus = ui.getCursorX() + layout.nameW + GAP
	local value = minus + BUTTON_W + GAP
	local plus = value + layout.valueW + GAP

	if item.readOnly then
		cell(item.name, LEFT, layout.nameW)
		ui.sameLine(value)
		cell(item.text(), RIGHT, layout.valueW + GAP + BUTTON_W)
		return
	end

	cell(item.name, LEFT, layout.nameW, color)

	ui.sameLine(minus)
	if ui.button('-##' .. id, vec2(BUTTON_W, ROW_H)) then press(-1) end

	ui.sameLine(value)
	cell(item.text(), CENTER, layout.valueW, color)

	ui.sameLine(plus)
	if ui.button('+##' .. id, vec2(BUTTON_W, ROW_H)) then press(1) end
end

local function drawItems()
	local list = menu.items()
	if #list == 0 then
		ui.text('Nessuna regolazione disponibile')
		return
	end

	menu.row = math.min(menu.row, #list)

	local separated = false

	for i, item in ipairs(list) do
		if not separated and item.readOnly then
			ui.separator()
			separated = true
		end

		local color = i == menu.row and settings.accent() or nil
		drawRow(i, item, color, function (d)
			menu.row = i
			item.change(d)
		end)
	end
end

local function drawControls()
	for _, control in ipairs(menu.controls) do
		local left = ui.getCursorX()
		cell(control.name, LEFT, CONTROL_NAME_W)
		ui.sameLine(left + CONTROL_NAME_W + GAP)
		control.button:control(vec2(CONTROL_W, ROW_H))
	end
end

local function drawSettings()
	for i, item in ipairs(settingsItems) do
		drawRow('settings' .. i, item, nil, item.change)
	end
end

local function drawMFD()
	drawPageSelector()
	ui.separator()
	drawItems()
end

local function drawTabs()
	ui.tabBar('config', function ()
		ui.tabItem('MFD', drawMFD)
		ui.tabItem('Keybinds', drawControls)
		ui.tabItem('Settings', drawSettings)
	end)
end

local function draw()
	layout = layout or buildLayout()
	if not layout then return end

	ui.pushStyleVar(ui.StyleVar.ItemSpacing, vec2(GAP, SPACING_Y))
	ui.childWindow('body', layout.size, drawTabs)
	ui.popStyleVar()
end

function script.windowMain(dt)
	local ok, err = pcall(draw)
	if not ok then
		print('Error: ' .. tostring(err))
	end
end