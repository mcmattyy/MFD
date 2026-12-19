-- Assetto Corsa MFD
-- Copyright (C) 2026 Matteo Coletti
-- SPDX-License-Identifier: GPL-3.0-or-later

local menu = require('src/menu')
local items = require('src/items')
local settings = require('src/settings')

local view = {}

local FONT_NAME = 'Bahnschrift;Weight=Bold'

local ROW_H = 26
local GAP = 8
local SPACING_Y = 1
local ARROW_W = 20
local MIN_NAME_W = 120
local MIN_VALUE_W = 90
local CONTROL_W = 180
local HEADER_H = 40
local TAB_H = 28
local TAB_PAD = 12
local GEAR_W = 28
local GEAR_R = 7
local SEPARATOR_H = 7
local BOTTOM_PAD = 4
local PAD = 12
local FONT = 16
local HEAD_FONT = 16
local FADE_IN = 0.15
local FADE_OUT = 0.3

local COL = {
	text = rgbm(1, 1, 1, 1),
	name = rgbm(0.62, 0.65, 0.7, 1),
	dim = rgbm(0.42, 0.45, 0.5, 1),
	line = rgbm(1, 1, 1, 0.12),
	hover = rgbm(1, 1, 1, 0.05),
	select = rgbm(1, 1, 1, 0.10),
	clear = rgbm(0, 0, 0, 0)
}

local settingsItems = {
	items.stepper(settings.highlightOption),
	items.stepper(settings.unitOption),
	items.stepper(settings.opacityOption)
}

local layout
local config = false
local frameDt = 0
local fade = 1
local hiddenArmed = false
local hold = { id = nil, time = 0, tick = 0, repeated = false }

local function tint(color)
	if fade >= 1 then return color end
	return rgbm(color.r, color.g, color.b, color.mult * fade)
end

local function fillRect(a, b, color)
	ui.drawRectFilled(a, b, tint(color))
end

local function line(a, b, color, width)
	ui.drawLine(a, b, tint(color), width)
end

local function measure(text, size)
	return ui.measureDWriteText(text, size)
end

local function buildLayout()
	local car = ac.getCar(0)
	if not car then return nil end

	local nameW, valueW = MIN_NAME_W, MIN_VALUE_W
	local controlNameW = 0
	local pageRows = 1
	local configRows = #menu.controls + #settingsItems + 2

	local function scan(list)
		for _, item in ipairs(list) do
			nameW = math.max(nameW, measure(item.name:upper(), FONT).x + GAP)
			valueW = math.max(valueW, measure(item.text(), FONT).x + GAP)
		end
	end

	for _, page in ipairs(menu.pages) do
		local list = page.build(car)
		pageRows = math.max(pageRows, #list)
		scan(list)
	end
	scan(settingsItems)

	for _, control in ipairs(menu.controls) do
		controlNameW = math.max(controlNameW, measure(control.name:upper(), FONT).x + GAP)
	end

	local headerW = GEAR_W
	for _, page in ipairs(menu.pages) do
		headerW = headerW + measure(page.name:upper(), HEAD_FONT).x + TAB_PAD * 2
	end

	local total = math.max(
		PAD * 2 + nameW + GAP + ARROW_W * 2 + valueW,
		PAD * 2 + controlNameW + GAP + CONTROL_W,
		headerW + PAD
	)

	local rowStep = ROW_H + SPACING_Y
	local base = HEADER_H - 8 + SPACING_Y
	local height = math.max(
		base + pageRows * rowStep + SEPARATOR_H,
		base + configRows * rowStep
	) + BOTTOM_PAD

	return {
		nameW = nameW,
		valueW = valueW,
		controlNameW = controlNameW,
		total = total,
		size = vec2(total, height)
	}
end

local function textAt(text, size, x, y, width, h, align, color)
	local dims = measure(text, size)
	local px = x
	if align == 'center' then
		px = x + (width - dims.x) / 2
	elseif align == 'right' then
		px = x + width - dims.x
	end
	ui.dwriteDrawText(text, size, vec2(px, y + (h - dims.y) / 2), tint(color))
end

local function placeAt(x, y)
	ui.setCursorX(x)
	ui.setCursorY(y)
end

local function drawGear(center, radius, color)
	color = tint(color)
	local teeth = 8
	for i = 0, teeth - 1 do
		local a = i * math.pi * 2 / teeth
		local dir = vec2(math.cos(a), math.sin(a))
		ui.drawLine(center + dir * (radius * 0.7), center + dir * (radius * 1.15), color, 3)
	end
	ui.drawCircle(center, radius * 0.75, color, 24, 2.5)
	ui.drawCircle(center, radius * 0.3, color, 16, 2)
end

local function drawHeader()
	local screen = ui.getCursor()
	local lx, ly = ui.getCursorX(), ui.getCursorY()
	local accent = settings.accent()
	local x = 0
	local rightW = 0

	fillRect(vec2(screen.x, screen.y + TAB_H), vec2(screen.x + layout.total, screen.y + TAB_H + 1), COL.line)

	local function tab(id, label, active, right)
		local isIcon = label == nil
		local w = isIcon and GEAR_W or (measure(label, HEAD_FONT).x + TAB_PAD * 2)
		local dx
		if right then
			rightW = rightW + w
			dx = layout.total - rightW
		else
			dx = x
			x = x + w
		end
		placeAt(lx + dx, ly)
		local clicked = ui.invisibleButton(id, vec2(w, TAB_H))
		local hovered = ui.itemHovered()

		local min = screen + vec2(dx, 0)
		local color = active and COL.text or (hovered and COL.name or COL.dim)
		if isIcon then
			drawGear(min + vec2(w - GEAR_R * 1.15 - 4, TAB_H / 2), GEAR_R, color)
		else
			textAt(label, HEAD_FONT, min.x, min.y, w, TAB_H, 'center', color)
		end
		if active then
			fillRect(vec2(min.x, min.y + TAB_H - 1), vec2(min.x + w, min.y + TAB_H + 2), accent)
		end

		return clicked
	end

	for i, page in ipairs(menu.pages) do
		if not page.mouseOnly then
			if tab('page##' .. i, page.name:upper(), not config and i == menu.page, false) then
				config = false
				menu.setPage(i)
			end
		end
	end

	if tab('cfg##toggle', nil, config, true) then
		config = not config
	end

	for i = #menu.pages, 1, -1 do
		local page = menu.pages[i]
		if page.mouseOnly then
			if tab('page##' .. i, page.name:upper(), not config and i == menu.page, true) then
				config = false
				menu.setPage(i)
			end
		end
	end

	if rightW > GEAR_W then
		local sx = screen.x + layout.total - rightW
		line(vec2(sx, screen.y + 7), vec2(sx, screen.y + TAB_H - 7), COL.line, 1)
	end

	placeAt(lx, ly)
	ui.dummy(vec2(layout.total, HEADER_H - 8))
end

local function arrowAt(mx, valueX, width)
	if mx >= valueX and mx < valueX + ARROW_W then return -1 end
	if mx >= (width - PAD - ARROW_W) and mx < (width - PAD) then return 1 end
	return 0
end

local function drawRow(id, item, selected, press)
	local screen = ui.getCursor()
	local width = layout.total
	local accent = settings.accent()

	local clicked = ui.invisibleButton('row##' .. id, vec2(width, ROW_H))
	local hovered = ui.itemHovered()
	local active = ui.itemActive()
	local readOnly = item.readOnly

	local valueX = PAD + layout.nameW + GAP
	local valueCol = width - PAD - valueX
	local rightEdge = screen.x + width - PAD - ARROW_W

	if selected then
		fillRect(screen, screen + vec2(width, ROW_H), COL.select)
		fillRect(screen, screen + vec2(3, ROW_H), accent)
	elseif hovered and not readOnly then
		fillRect(screen, screen + vec2(width, ROW_H), COL.hover)
	end

	local nameColor = selected and COL.text or (readOnly and COL.dim or COL.name)
	textAt(item.name:upper(), FONT, screen.x + PAD, screen.y, layout.nameW, ROW_H, 'left', nameColor)

	local text = item.text()
	local valueColor = selected and accent or (readOnly and COL.name or COL.text)

	local textX, textW, textAlign
	if readOnly then
		textX, textW, textAlign = rightEdge - layout.valueW, layout.valueW, 'right'
	else
		textX = screen.x + valueX + ARROW_W
		textW = rightEdge - textX
		textAlign = 'center'
	end
	textAt(text, FONT, textX, screen.y, textW, ROW_H, textAlign, valueColor)

	if readOnly then return end

	if selected or hovered then
		local arrowColor = selected and accent or COL.name
		textAt('<', FONT, screen.x + valueX, screen.y, ARROW_W, ROW_H, 'center', arrowColor)
		textAt('>', FONT, rightEdge, screen.y, ARROW_W, ROW_H, 'center', arrowColor)
	end

	local mx = ui.mouseLocalPos().x - screen.x
	local dir = arrowAt(mx, valueX, width)
	local repeated = hold.id == id and hold.repeated

	if active and dir ~= 0 and not item.cycle then
		if hold.id ~= id then
			hold.id, hold.time, hold.tick, hold.repeated = id, 0, 0, false
		end
		hold.time = hold.time + frameDt
		if hold.time >= menu.holdDelay then
			hold.repeated = true
			hold.tick = hold.tick + frameDt
			local interval = menu.repeatInterval(hold.time)
			while hold.tick >= interval do
				hold.tick = hold.tick - interval
				press(dir)
			end
		end
	elseif hold.id == id then
		hold.id = nil
	end

	if clicked and not repeated and dir ~= 0 then
		press(dir)
	end
end

local function drawItems(list)
	if #list == 0 then
		local screen = ui.getCursor()
		textAt('No adjustments available', FONT, screen.x + PAD, screen.y, layout.total, ROW_H, 'left', COL.name)
		ui.dummy(vec2(layout.total, ROW_H))
		return
	end

	menu.row = math.min(menu.row, #list)

	local separated = false

	for i, item in ipairs(list) do
		if not separated and item.readOnly then
			local screen = ui.getCursor()
			ui.dummy(vec2(1, 6))
			fillRect(vec2(screen.x + PAD, screen.y + 5), vec2(screen.x + layout.total - PAD, screen.y + 6), COL.line)
			separated = true
		end

		drawRow(i, item, i == menu.row, function (d)
			menu.row = i
			if d ~= 0 then item.change(d) end
		end)
	end
end

local function heading(text)
	local screen = ui.getCursor()
	textAt(text, HEAD_FONT, screen.x + PAD, screen.y, layout.total, ROW_H, 'left', settings.accent())
	ui.dummy(vec2(layout.total, ROW_H))
end

local function drawControls()
	for _, control in ipairs(menu.controls) do
		local screen = ui.getCursor()
		local left = ui.getCursorX() + PAD
		textAt(control.name:upper(), FONT, screen.x + PAD, screen.y, layout.controlNameW, ROW_H, 'left', COL.name)
		ui.dummy(vec2(PAD + layout.controlNameW, ROW_H))
		ui.sameLine(left + layout.controlNameW + GAP)
		control.button:control(vec2(CONTROL_W, ROW_H))
	end
end

local function drawSettings()
	for i, item in ipairs(settingsItems) do
		drawRow('settings' .. i, item, false, function (d)
			if d ~= 0 then item.change(d) end
		end)
	end
end

local function drawConfig()
	heading('KEYBINDS')
	drawControls()
	heading('SETTINGS')
	drawSettings()
end

local function drawHiddenArea()
	ui.invisibleButton('hidden##area', layout.size)
	local hovered = ui.itemHovered()
	if hovered and hiddenArmed then
		menu.reveal()
	elseif not hovered then
		hiddenArmed = true
	end
end

local function currentList()
	if menu.pages[menu.page].hide then
		local car = ac.getCar(0)
		if not car then return {} end
		return menu.pages[menu.lastPage].build(car)
	end
	return menu.items()
end

local function drawWindow()
	layout = layout or buildLayout()
	if not layout then return end

	local hidden = menu.pages[menu.page].hide
	if hidden then
		fade = math.max(0, fade - frameDt / FADE_OUT)
		if fade <= 0 then
			config = false
			drawHiddenArea()
			return
		end
	else
		fade = math.min(1, fade + frameDt / FADE_IN)
		hiddenArmed = false
	end

	local list = currentList()
	local size = layout.size

	local screen = ui.getCursor()
	fillRect(screen, screen + size, rgbm(0.03, 0.03, 0.04, settings.opacity()))
	fillRect(screen, screen + vec2(size.x, 2), settings.accent())

	ui.pushStyleVar(ui.StyleVar.ItemSpacing, vec2(GAP, SPACING_Y))
	ui.pushStyleColor(ui.StyleColor.ChildBg, COL.clear)
	ui.childWindow('body', size, function ()
		drawHeader()
		if config then
			drawConfig()
		else
			drawItems(list)
		end
	end)
	ui.popStyleColor()
	ui.popStyleVar()
end

function view.draw(dt)
	frameDt = math.min(dt or 0, 0.1)

	ui.pushDWriteFont(FONT_NAME)
	local ok, err = pcall(drawWindow)
	ui.popDWriteFont()

	if not ok then
		print('Error: ' .. tostring(err))
	end
end

return view