-- Модели из блоков: дерево узлов, как Node3D в Godot. Размеры и позы в метрах
local Mathx = require(script.Parent.Mathx)
local S = Mathx.S

local Node = {}
Node.__index = Node

function Node.new(parent)
	local node = setmetatable({ cf = CFrame.identity, scale = nil, visible = true, children = {} }, Node)
	if parent then
		table.insert(parent.children, node)
		node.parent = parent
	end
	return node
end

-- Блок: size в метрах, at: позиция относительно родителя
function Node.box(parent, size: Vector3, at: Vector3, color: Color3, role: string?)
	local node = Node.new(parent)
	node.size = size
	node.cf = CFrame.new(at)
	node.color = color
	node.base = color
	node.role = role or "metal"
	node.alpha = 0
	node.material = Enum.Material.SmoothPlastic
	return node
end

function Node:add(child)
	table.insert(self.children, child)
	child.parent = self
end

function Node:remove()
	local list = self.parent.children
	local at = table.find(list, self)
	if at then
		table.remove(list, at)
	end
	self:destroy()
end

function Node:destroy()
	if self.part then
		self.part:Destroy()
		self.part = nil
	end
	for _, child in self.children do
		child:destroy()
	end
end

-- Где узел в мире, если корень стоит в root
function Node:world(root: CFrame): CFrame
	local chain = {}
	local node = self
	while node do
		table.insert(chain, node)
		node = node.parent
	end
	local cf = root
	local scale = Vector3.one
	for i = #chain, 1, -1 do
		local n = chain[i]
		cf = cf * (n.cf.Rotation + n.cf.Position * scale)
		if n.scale then
			scale *= n.scale
		end
	end
	return cf
end

-- Обходит все блоки: fn(node, мировой CFrame, масштаб, виден ли)
function Node:walk(parent_cf: CFrame, scale: Vector3, shown: boolean, fn)
	local cf = parent_cf * (self.cf.Rotation + self.cf.Position * scale)
	local visible = shown and self.visible
	if self.size then
		fn(self, cf, scale, visible)
	end
	if #self.children > 0 then
		local inner = if self.scale then scale * self.scale else scale
		for _, child in self.children do
			child:walk(cf, inner, visible, fn)
		end
	end
end

local function makePart(node, folder)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = node.material
	part.Color = node.color
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.CastShadow = node.size.X * node.size.Y > 0.004
	part.Parent = folder
	return part
end

local parts, frames = {}, {}

-- Ставит все части модели на место
function Node:render(root: CFrame, folder: Instance)
	table.clear(parts)
	table.clear(frames)
	self:walk(root, Vector3.one, true, function(node, cf, scale, visible)
		local part = node.part
		if not part then
			part = makePart(node, folder)
			node.part = part
			node.drawn = {}
		end
		local drawn = node.drawn
		local alpha = if visible then node.alpha else 1
		if drawn.alpha ~= alpha then
			drawn.alpha = alpha
			part.Transparency = alpha
		end
		if drawn.color ~= node.color then
			drawn.color = node.color
			part.Color = node.color
		end
		if drawn.material ~= node.material then
			drawn.material = node.material
			part.Material = node.material
		end
		if drawn.reflect ~= node.reflect then
			drawn.reflect = node.reflect
			part.Reflectance = node.reflect or 0
		end
		if not visible then
			return
		end
		local size = node.size * scale * S
		if drawn.size ~= size then
			drawn.size = size
			part.Size = size
		end
		table.insert(parts, part)
		table.insert(frames, Mathx.studs(cf))
	end)
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return Node
