-- Шлейф копий, как Сандевистан в Edgerunners: модель раз в несколько сотых секунды
-- оставляет на месте свой цветной отпечаток, который быстро гаснет
local Mathx = require(script.Parent.Mathx)

local S = Mathx.S
local C = Color3.new
local clamp, lerp = math.clamp, Mathx.lerp

local Ghosts = {}
Ghosts.__index = Ghosts

Ghosts.LIFE = 0.5 -- сколько живёт копия
local GAP = 0.075 -- не чаще этого
local STEP = 0.85 -- и не ближе этого к прошлой, метров
local START = 0.45 -- прозрачность свежей копии

-- свежая копия светлая, старая уходит в глубокий цвет
Ghosts.COLORS = {
	blue = { C(0.15, 0.7, 1.0), C(0.02, 0.1, 0.9) },
	purple = { C(0.55, 0.15, 1.0), C(0.2, 0.0, 0.8) },
}

function Ghosts.new(parent: Instance)
	local folder = Instance.new("Model")
	folder.Name = "Ghosts"
	folder.Parent = parent
	return setmetatable({ folder = folder, live = {}, spare = {}, wait = 0, at = nil }, Ghosts)
end

local function make(folder: Instance)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Parent = folder
	return p
end

-- Отпечаток модели, какой она стоит сейчас
function Ghosts:stamp(model_root, root: CFrame, colors)
	local copy = { age = 0, at = root.Position, colors = colors, parts = {} }
	model_root:walk(root, Vector3.one, true, function(node, cf, scale, visible)
		if not visible or (node.alpha or 0) > 0.9 then
			return
		end
		local size = node.size * scale
		-- мелочь вроде пуговиц копировать незачем
		if math.max(size.X, size.Y, size.Z) < 0.07 then
			return
		end
		local p = table.remove(self.spare) or make(self.folder)
		p.Size = size * S
		p.CFrame = Mathx.studs(cf)
		p.Color = colors[1]
		p.Transparency = 1
		table.insert(copy.parts, p)
	end)
	table.insert(self.live, copy)
end

function Ghosts:drop(index: number)
	local copy = table.remove(self.live, index)
	for _, p in copy.parts do
		p.Transparency = 1
		table.insert(self.spare, p)
	end
end

-- color: "blue" | "purple" | nil (новых не делать, старые догорают). eye: камера, метры
function Ghosts:update(delta: number, color: string?, model_root, root: CFrame, eye: Vector3?)
	self.wait -= delta
	if color then
		if self.at == nil then
			self.at = root.Position
		elseif self.wait <= 0 and (root.Position - self.at).Magnitude >= STEP then
			self.wait = GAP
			self.at = root.Position
			self:stamp(model_root, root, Ghosts.COLORS[color])
		end
	else
		self.at = nil
	end
	for i = #self.live, 1, -1 do
		local copy = self.live[i]
		copy.age += delta
		local t = copy.age / Ghosts.LIFE
		if t >= 1 then
			self:drop(i)
			continue
		end
		-- прямо под персонажем копию не видно, у самой камеры она тает, чтобы не застить
		local show = clamp((copy.at - root.Position).Magnitude / 1.1, 0, 1)
		if eye then
			show *= clamp((Vector2.new(copy.at.X - eye.X, copy.at.Z - eye.Z).Magnitude - 0.9) / 1.6, 0, 1)
		end
		local alpha = 1 - (1 - lerp(START, 1, t)) * show
		local shade = copy.colors[1]:Lerp(copy.colors[2], t)
		for _, p in copy.parts do
			p.Transparency = alpha
			p.Color = shade
		end
	end
end

function Ghosts:clear()
	while #self.live > 0 do
		self:drop(#self.live)
	end
	self.at = nil
end

function Ghosts:destroy()
	self.folder:Destroy()
	table.clear(self.live)
	table.clear(self.spare)
end

return Ghosts
