-- Assetto Corsa MFD
-- Copyright (C) 2026 Matteo Coletti
-- SPDX-License-Identifier: GPL-3.0-or-later

local menu = require('src/menu')
local view = require('src/view')

if ac.onSessionStart then
	ac.onSessionStart(menu.onSessionStart)
end

function script.update(dt)
	menu.update(dt)
end

function script.windowMain(dt)
	view.draw(dt)
end