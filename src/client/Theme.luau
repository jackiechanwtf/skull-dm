-- Общие цвета и шрифты экранов и боевого интерфейса.
local Theme = {
	GameTitle = "EXTRACTION",
	Navy = Color3.fromRGB(9, 12, 21),
	Panel = Color3.new(0.055, 0.065, 0.095),
	Raised = Color3.fromRGB(43, 51, 72),
	Accent = Color3.new(1, 0.74, 0.16),
	Highlight = Color3.new(1, 0.81, 0.37),
	Gold = Color3.fromRGB(255, 195, 59),
	Hot = Color3.fromRGB(255, 114, 100),
	Text = Color3.new(0.94, 0.95, 0.97),
	Muted = Color3.new(0.64, 0.68, 0.76),
	Health = Color3.fromRGB(82, 222, 113),
	Shield = Color3.fromRGB(78, 175, 255),
	Critical = Color3.fromRGB(255, 84, 76),
	Track = Color3.fromRGB(49, 59, 78),
}

-- Силуэт валюты в сетке 24×24. Одинаковая геометрия для меню и боевого HUD.
local red, ink, light = Color3.fromRGB(255, 67, 63), Color3.fromRGB(21, 17, 24), Color3.fromRGB(255, 123, 98)
Theme.Skull = table.freeze({
	{ -9, -12, 18, 2, light },
	{ -12, -10, 24, 14, red },
	{ -10, 4, 20, 2, red },
	{ -8, 6, 16, 6, red },
	{ -9, -9, 18, 12, ink },
	{ -6, 2, 12, 7, ink },
	{ -7, -5, 5, 5, red },
	{ 2, -5, 5, 5, red },
	{ -1, 2, 2, 2, red },
	{ -4, 7, 2, 4, red },
	{ 2, 7, 2, 4, red },
})

local family = "rbxasset://fonts/families/Roboto.json"
Theme.Body = Font.new(family, Enum.FontWeight.Medium)
Theme.Bold = Font.new(family, Enum.FontWeight.Bold)
Theme.Heavy = Font.new(family, Enum.FontWeight.Heavy)
Theme.Display = Font.fromEnum(Enum.Font.FredokaOne)

-- Полупрозрачное стекло с мягким диагональным бликом. Градиент применяется
-- только к поверхности, текст и модели сохраняют свои цвета.
function Theme.glass(node, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = node
	node.BackgroundColor3 = Color3.new(1, 1, 1)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 112
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(54, 64, 90)),
		ColorSequenceKeypoint.new(0.23, Color3.fromRGB(26, 32, 49)),
		ColorSequenceKeypoint.new(0.68, Theme.Navy),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(24, 29, 46)),
	})
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.13),
		NumberSequenceKeypoint.new(0.46, 0),
		NumberSequenceKeypoint.new(1, 0.09),
	})
	gradient.Parent = node
	local edge = Instance.new("UIStroke")
	edge.Color = Theme.Muted
	edge.Transparency = 0.76
	edge.Parent = node
	return node
end

return table.freeze(Theme)
