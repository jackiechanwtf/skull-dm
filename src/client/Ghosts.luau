-- Шлейф стимулятора и крюка: до четырёх затухающих силуэтов на персонажа.
local C = Color3.new
local clamp = math.clamp

local Ghosts = {}
Ghosts.__index = Ghosts

Ghosts.LIFE = 0.5 -- сколько живёт копия
local MAX_COPIES = 4
local GAP = Ghosts.LIFE / MAX_COPIES
local FADE_STEP = 1 / 24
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
	p.Transparency = 1
	p.Parent = folder
	return p
end

-- Снимок после Node:render. Берём уже рассчитанные позы без второго обхода дерева.
function Ghosts:stamp(model, pos: Vector3, colors)
	if #self.live >= MAX_COPIES then self:drop(1) end
	local copy = table.remove(self.spare) or { parts = {} }
	copy.age, copy.at, copy.colors, copy.nextFade = 0, pos, colors, 0
	copy.count, copy.hidden = 0, true
	for _, node in model.trailNodes do
		if not node.part or node.drawn.alpha > 0.9 then continue end
		copy.count += 1
		local p = copy.parts[copy.count]
		if not p then
			p = make(self.folder)
			copy.parts[copy.count] = p
		end
		p.Size = node.drawn.size
		p.CFrame = node.part.CFrame
	end
	table.insert(self.live, copy)
end

local function hide(copy)
	if copy.hidden then return end
	for j = 1, copy.count do copy.parts[j].Transparency = 1 end
	copy.hidden = true
end

function Ghosts:drop(index: number)
	local copy = table.remove(self.live, index)
	hide(copy)
	table.insert(self.spare, copy)
end

function Ghosts:update(delta: number, color: string?, model, pos: Vector3, eye: Vector3?)
	if not model.root.visible or model.bodiless then color = nil end
	self.wait = math.max(0, self.wait - delta)
	if not color then
		self.at = nil
		if #self.live == 0 then return end
	elseif not self.at then
		self.at = pos
	elseif self.wait <= 0 and (pos - self.at).Magnitude >= STEP then
		self.wait, self.at = GAP, pos
		self:stamp(model, pos, Ghosts.COLORS[color])
	end
	for i = #self.live, 1, -1 do
		local copy = self.live[i]
		copy.age += delta
		if copy.age >= Ghosts.LIFE then
			self:drop(i)
			continue
		end
		if copy.age < copy.nextFade then continue end
		copy.nextFade = copy.age + FADE_STEP
		local t = copy.age / Ghosts.LIFE
		local show = clamp((copy.at - pos).Magnitude / 1.1, 0, 1)
		if eye then
			show *= clamp((Vector2.new(copy.at.X - eye.X, copy.at.Z - eye.Z).Magnitude - 0.9) / 1.6, 0, 1)
		end
		local opacity = (1 - START) * (1 - t) * show
		if opacity < 0.01 then
			hide(copy)
			continue
		end
		copy.hidden = false
		local shade = copy.colors[1]:Lerp(copy.colors[2], t)
		for j = 1, copy.count do
			local p = copy.parts[j]
			p.Transparency = 1 - opacity
			p.Color = shade
		end
	end
end

function Ghosts:clear()
	while #self.live > 0 do
		self:drop(#self.live)
	end
	self.at, self.wait = nil, 0
end

function Ghosts:destroy()
	self.folder:Destroy()
	table.clear(self.live)
	table.clear(self.spare)
end

return Ghosts
