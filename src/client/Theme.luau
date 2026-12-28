-- Общие цвета и шрифты экранов и боевого интерфейса.
local Theme = {
	Edition = 3,
	GameTitle = "SKULL-DM",
	Navy = Color3.fromRGB(22,19,22),
	Panel = Color3.fromRGB(22,19,22),
	Raised = Color3.fromRGB(48,43,43),
	Accent = Color3.fromRGB(255,185,52),
	Highlight = Color3.fromRGB(255,202,79),
	Gold = Color3.fromRGB(255,202,79),
	Hot = Color3.fromRGB(255, 114, 100),
	Text = Color3.new(0.94, 0.95, 0.97),
	Muted = Color3.new(0.74, 0.73, 0.72),
	Health = Color3.fromRGB(82, 222, 113),
	Shield = Color3.fromRGB(78, 175, 255),
	Critical = Color3.fromRGB(255, 84, 76),
	Track = Color3.fromRGB(49, 59, 78),
}

-- Силуэт валюты в сетке 24×24. Одинаковая геометрия для меню и боевого HUD.
local gold, ink = Color3.fromRGB(255,47,58), Color3.fromRGB(39,6,12)
Theme.Skull=table.freeze({
	{-6,-12,12,1,gold},{-9,-11,18,2,gold},{-11,-9,22,3,gold},
	{-12,-6,24,8,gold},{-11,2,22,2,gold},{-8,4,16,2,gold},
	{-7,6,14,5,gold},{-6,11,12,1,gold},
	{-9,-4,4,1,ink},{5,-4,4,1,ink},
	{-9,-3,6,1,ink},{3,-3,6,1,ink},
	{-9,-2,7,3,ink},{2,-2,7,3,ink},
	{-8,1,5,1,ink},{3,1,5,1,ink},
	{-1,2,2,2,ink},{-2,4,4,1,ink},
	{-4,8,1,4,ink},{-1,8,2,4,ink},{3,8,1,4,ink},
})

local family = "rbxasset://fonts/families/Roboto.json"
Theme.Body = Font.new(family, Enum.FontWeight.Medium)
Theme.Bold = Font.new(family, Enum.FontWeight.Bold)
Theme.Heavy = Font.new(family, Enum.FontWeight.Heavy)
Theme.Display = Font.new(family,Enum.FontWeight.Heavy,Enum.FontStyle.Italic)

function Theme.glass(node,radius)
	local corner=Instance.new("UICorner")
	corner.CornerRadius=UDim.new(0,math.min(9,radius))
	corner.Parent=node
	node.BackgroundColor3=Theme.Panel
	node.BackgroundTransparency=math.min(.055,node.BackgroundTransparency)
	return node
end
return table.freeze(Theme)
