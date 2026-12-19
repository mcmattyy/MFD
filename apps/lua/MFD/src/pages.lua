-- Assetto Corsa MFD
-- Copyright (C) 2026 Matteo Coletti
-- SPDX-License-Identifier: GPL-3.0-or-later

local items = require('src/items')
local settings = require('src/settings')

local saved = ac.storage({ volume = -1, fov = -1 })
local savedCar = ac.storage({ ffb = -1, tc = -1, abs = -1}, ac.getCarID(0) .. ':')

local function getVolume()
	return ac.getAudioVolume(ac.AudioChannel.Main)
end

local function setVolume(v)
	ac.setAudioVolume(ac.AudioChannel.Main, v)
end

local function getFOV()
	return ac.getSim().firstPersonCameraFOV
end

local function carValue(key)
	local car = ac.getCar(0)
	return car and car[key] or nil
end

local function getFFB()
	return carValue('ffbMultiplier')
end

local function getTC()
	return carValue('tractionControlMode')
end

local function getABS()
	return carValue('absMode')
end

local function onChange(get, callback)
	local last = get()
	setInterval(function ()
		local value = get()
		if value ~= nil and value ~= last then
			last = value
			callback(value)
		end
	end, 0.5)
end

setTimeout(function ()
	local car = ac.getCar(0)

	if saved.volume >= 0 then
		setVolume(saved.volume)
	else
		saved.volume = getVolume()
	end

	if saved.fov >= 0 then
		ac.setFirstPersonCameraFOV(saved.fov)
	else
		saved.fov = getFOV()
	end

	if savedCar.ffb >= 0 then
		ac.setFFBMultiplier(savedCar.ffb)
	else
		savedCar.ffb = getFFB()
	end

	if savedCar.tc >= 0 and car.tractionControlModes > 0 then
		ac.setTC(math.min(savedCar.tc, car.tractionControlModes - 1))
	else
		savedCar.tc = car.tractionControlMode
	end

	if savedCar.abs >= 0 and car.absModes > 0 then
		ac.setABS(math.min(savedCar.abs, car.absModes - 1))
	else
		savedCar.abs = car.absMode
	end

	onChange(getVolume, function (v)
		saved.volume = v
	end)

	onChange(getFOV, function (v)
		saved.fov = v
	end)

	onChange(getFFB, function (v)
		savedCar.ffb = v
	end)

	onChange(getTC, function (v)
		savedCar.tc = v
	end)

	onChange(getABS, function (v)
		savedCar.abs = v
	end)
end, 1)

local GRIP_LEVELS = {
	{ min = 0.995, name = 'Optimum' },
	{ min = 0.975, name = 'Fast' },
	{ min = 0.955, name = 'Slow' },
	{ min = 0.92, name = 'Green' },
	{ min = 0.875, name = 'Old' },
	{ min = 0, name = 'Dusty' }
}

local function gripText(grip)
	for _, level in ipairs(GRIP_LEVELS) do
		if grip >= level.min then
			return string.format('%s (%.1f %%)', level.name, grip * 100)
		end
	end
	return '-'
end

local HEADLIGHT_PATTERNS = { 'FRONT', 'HEAD', '^LIGHT_F' }

local function detectHeadlights()
	local ok, ini = pcall(ac.INIConfig.carData, 0, 'lights.ini')
	if not ok then return false end
	for section in pairs(ini.sections) do
		if section:match('^LIGHT_%d+$') then
			local node = tostring(ini:get(section, 'NAME', '')):upper()
			for _, pattern in ipairs(HEADLIGHT_PATTERNS) do
				if node:find(pattern) then return true end
			end
		end
	end
	return false
end

local hasHeadlights = detectHeadlights()

local function carPage(car)
	local list = {}

	local function add(item)
		list[#list + 1] = item
	end

	if car.tractionControlModes > 0 then
		add(items.stepper {
			name = 'TC', min = 0, max = car.tractionControlModes, format = items.level,
			get = function () return car.tractionControlMode end,
			set = ac.setTC
		})
	end

	if car.absModes > 0 then
		add(items.stepper {
			name = 'ABS', min = 0, max = car.absModes, format = items.level,
			get = function () return car.absMode end,
			set = ac.setABS
		})
	end

	add(items.stepper {
		name = 'Brake bias', min = 0, max = 1, step = 0.005, format = items.percent(1),
		get = function () return car.brakeBias end,
		set = ac.setBrakeBias
	})

	if car.engineBrakeSettingsCount > 1 then
		add(items.stepper {
			name = 'Engine Brake', min = 0, max = car.engineBrakeSettingsCount - 1,
			format = function (v) return tostring(v + 1) end,
			get = function () return car.currentEngineBrakeSetting end,
			set = ac.setEngineBrakeSetting
		})
	end

	if car.adjustableTurbo then
		add(items.stepper {
			name = 'Turbo', min = 0, max = 1, step = 0.1, format = items.percent(),
			get = function () return car.turboWastegates[0] end,
			set = ac.setTurboWastegate
		})
	end

	if car.hasCockpitERSDelivery then
		add(items.stepper {
			name = 'MGUK Delivery', min = 0, max = car.mgukDeliveryCount - 1,
			format = items.names(function (v) return ac.getMGUKDeliveryName(0, v) end),
			get = function () return car.mgukDelivery end,
			set = ac.setMGUKDelivery,
			cycle = true
		})
	end

	if car.hasCockpitERSRecovery then
		add(items.stepper {
			name = 'MGUK Recovery', min = 0, max = 10, format = items.percent(0, 10),
			get = function () return car.mgukRecovery end,
			set = ac.setMGUKRecovery,
			cycle = true
		})
	end

	if hasHeadlights then
		add(items.toggle {
			name = 'Lights',
			get = function () return car.headlightsActive end,
			set = ac.setHeadlights
		})
	end

	if car.wiperModes > 1 then
		add(items.stepper {
			name = 'Wipers', min = 0, max = car.wiperModes - 1, format = items.level,
			get = function () return car.wiperSelectedMode end,
			set = ac.setWiperMode,
			cycle = true
		})
	end

	add(items.label({
		name = 'Track temperature',
		get = function () return ac.getSim().roadTemperature end,
		format = settings.temperature
	}))

	add(items.label({
		name = 'Air temperature',
		get = function () return ac.getSim().ambientTemperature end,
		format = settings.temperature
	}))

	add(items.label({
		name = 'Grip level',
		get = function () return ac.getSim().roadGrip end,
		format = gripText
	}))

	return list
end

local function miscPage()
	local list = {}

	local function add(item)
		list[#list + 1] = item
	end

	add(items.stepper {
		name = 'FFB Multiplier', min = 0, max = 1, step = 0.05, format = items.percent(),
		get = getFFB,
		set = ac.setFFBMultiplier
	})

	add(items.stepper {
		name = 'Volume', min = 0, max = 1, step = 0.05, format = items.percent(),
		get = getVolume,
		set = setVolume
	})

	return list
end

local function round3(v)
	return math.floor(v * 1000 + 0.5) / 1000
end

local function meters(v)
	return string.format('%.3f m', round3(v))
end

local function degrees(v)
	return string.format('%.1f °', round3(v))
end

local function seatStepper(name, min, max, step, format, read, write)
	return items.stepper {
		name = name, min = min, max = max, step = step, format = format,
		get = function ()
			return round3(read(ac.getOnboardCameraParams(0)))
		end,
		set = function (v)
			local p = ac.getOnboardCameraParams(0)
			local position, pitch, yaw = write(p.position, p.pitch, p.yaw, round3(v))
			ac.setOnboardCameraParams(0, ac.SeatParams(position, pitch, yaw), true)
		end
	}
end

local function viewPage()
	local list = {}

	local function add(item)
		list[#list + 1] = item
	end

	add(items.stepper {
		name = 'FOV', min = 10, max = 120, step = 1, format = degrees,
		get = getFOV,
		set = ac.setFirstPersonCameraFOV
	})

	add(seatStepper('Seat left/right', -0.6, 0.6, 0.005, meters,
		function (p) return p.position.x end,
		function (pos, pitch, yaw, v) return vec3(v, pos.y, pos.z), pitch, yaw end))

	add(seatStepper('Seat height', 0, 2, 0.005, meters,
		function (p) return p.position.y end,
		function (pos, pitch, yaw, v) return vec3(pos.x, v, pos.z), pitch, yaw end))

	add(seatStepper('Seat forward/back', -2, 2, 0.005, meters,
		function (p) return p.position.z end,
		function (pos, pitch, yaw, v) return vec3(pos.x, pos.y, v), pitch, yaw end))

	add(seatStepper('Pitch', -45, 45, 0.5, degrees,
		function (p) return p.pitch end,
		function (pos, pitch, yaw, v) return pos, v, yaw end))

	add(seatStepper('Yaw', -45, 45, 0.5, degrees,
		function (p) return p.yaw end,
		function (pos, pitch, yaw, v) return pos, pitch, v end))

	return list
end

local function tyreName(v)
	if v < 0 then return 'No change' end
	return ac.getTyresName(0, v)
end

local function psi(v)
	return v .. ' psi'
end

local yesNo = items.names({ [0] = 'No', [1] = 'Yes' })

local pitInfo = {
	FUEL = { label = 'Fuel', format = function (v) return ' +'.. v .. ' L' end },
	COMPOUND = { label = 'Tyres', format = items.names(tyreName) },
	PRESSURE_LF = { label = 'LF pressure', format = psi },
	PRESSURE_RF = { label = 'RF pressure', format = psi },
	PRESSURE_LR = { label = 'LR pressure', format = psi },
	PRESSURE_RR = { label = 'RR pressure', format = psi },
	REPAIR_BODY = { label = 'Repair body', format = yesNo },
	REPAIR_SUSPENSION = { label = 'Repair suspension', format = yesNo },
	REPAIR_ENGINE = { label = 'Repair engine', format = yesNo }
}

local function pitPage()
	local list = {}
	for _, spinner in ipairs(ac.getPitstopSpinners()) do
		if not spinner.readOnly then
			local info = pitInfo[spinner.name] or {}
			list[#list + 1] = items.stepper {
				name = info.label or spinner.name,
				min = spinner.min, max = spinner.max,
				format = info.format,
				cycle = spinner.name ~= 'FUEL',
				get = function () return spinner.value end,
				set = function (v) ac.setPitstopSpinnerValue(spinner.name, v) end
			}
		end
	end
	return list
end

local function hidePage()
	return {}
end

return {
	{ name = 'General', build = carPage },
	{ name = 'Pit', build = pitPage },
	{ name = 'Misc', build = miscPage },
	{ name = 'View', build = viewPage, mouseOnly = true },
	{ name = 'Hide', build = hidePage, hide = true }
}