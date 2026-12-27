-- Общие цвета и шрифты экранов и боевого интерфейса.
local Theme = {
	GameTitle = "EXTRACTION",
	Navy = Color3.fromRGB(15, 20, 25),
	Panel = Color3.fromRGB(25, 33, 40),
	Raised = Color3.fromRGB(51, 64, 73),
	Accent = Color3.fromRGB(123, 177, 174),
	Gold = Color3.fromRGB(255, 219, 144),
	Hot = Color3.fromRGB(248, 135, 117),
	Highlight = Color3.fromRGB(174, 231, 219),
	Text = Color3.fromRGB(246, 248, 249),
	Muted = Color3.fromRGB(192, 204, 211),
	Shield = Color3.fromRGB(153, 205, 232),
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
		ColorSequenceKeypoint.new(0, Color3.fromRGB(80, 97, 105)),
		ColorSequenceKeypoint.new(0.23, Color3.fromRGB(40, 52, 61)),
		ColorSequenceKeypoint.new(0.68, Theme.Navy),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(42, 55, 62)),
	})
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.13),
		NumberSequenceKeypoint.new(0.46, 0),
		NumberSequenceKeypoint.new(1, 0.09),
	})
	gradient.Parent = node
	return node
end

return table.freeze(Theme)
