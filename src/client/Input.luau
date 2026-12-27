-- Клавиши и мышь. Короткий тычок между двумя шагами симуляции не теряется
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Config = require(script.Parent.Config)

-- virtual: «нажатые клавиши» от пальцев на телефоне, touch: играем пальцами
local I = { latched = {}, virtual = {}, touch = false, wheel = 0, focused = true }

function I.start()
	UIS.InputBegan:Connect(function(input, processed)
		I.focused = true
		if processed then
			return
		end
		if input.UserInputType == Enum.UserInputType.Keyboard then
			I.latched[input.KeyCode] = true
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.MouseButton2 then
			I.latched[input.UserInputType] = true
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseWheel then
			I.wheel += input.Position.Z
		end
	end)
	UIS.WindowFocused:Connect(function()
		I.focused = true
	end)
	UIS.WindowFocusReleased:Connect(function()
		I.focused = false
	end)
end

-- Игра сейчас принимает управление (не открыто меню Roblox и не набирают в чат)
function I.captured(): boolean
	return not Config.locked and I.focused and not GuiService.MenuIsOpen and UIS:GetFocusedTextBox() == nil
end

local function down(code): boolean
	return I.latched[code] == true or UIS:IsKeyDown(code)
end

-- Сырая клавиша: работает и когда персонаж убит
function I.raw(action: string): boolean
	return I.captured() and down(Config.keys[action])
end

function I.held(action: string): boolean
	if Config.frozen or not I.captured() then
		return false
	end
	if down(Config.keys[action]) or I.virtual[action] == true or I.latched[action] == true then
		return true
	end
	-- буква «б» в русской раскладке стоит на клавише запятой
	if action == "aim_view" and Config.keys.aim_view == Enum.KeyCode.B then
		return down(Enum.KeyCode.Comma)
	end
	return action == "crouch" and down(Config.keys.crouch2)
end

function I.number(i: number): boolean
	if Config.frozen or not I.captured() then
		return false
	end
	local codes = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five }
	return down(codes[i]) or I.latched["slot" .. i] == true
end

local function button(kind): boolean
	if not I.captured() then
		return false
	end
	return I.latched[kind] == true or UIS:IsMouseButtonPressed(kind)
end

function I.fire(): boolean
	-- на телефоне касание не должно считаться мышью
	if I.touch then
		return I.captured() and (I.virtual.fire == true or I.latched.fire == true)
	end
	return button(Enum.UserInputType.MouseButton1)
end

function I.aim(): boolean
	if I.touch then
		return I.captured() and I.virtual.aim == true
	end
	return button(Enum.UserInputType.MouseButton2)
end

function I.take_wheel(): number
	local w = I.wheel
	I.wheel = 0
	return w
end

-- таблица сервера, пока держишь Tab
function I.scores(): boolean
	return I.captured() and UIS:IsKeyDown(Enum.KeyCode.Tab)
end

function I.after_step()
	table.clear(I.latched)
end

return I
