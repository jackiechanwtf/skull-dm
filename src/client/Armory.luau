-- Оружейная в меню: комната со стеной, на которой висят все стволы, как в Ammu-Nation.
-- Камера подлетает к выбранному, он отъезжает от стены, и на нём видно каждый обвес.
-- Комната стоит высоко над картой и существует только пока открыта
local Arsenal = require(script.Parent.Arsenal)
local Config = require(script.Parent.Config)
local Guns = require(script.Parent.Guns)
local Mathx = require(script.Parent.Mathx)
local Node = require(script.Parent.Node)
local Skins = require(script.Parent.Skins)
local Skulls = require(script.Parent.Skulls)
local Stickman = require(script.Parent.Stickman)

local S = Mathx.S
local V = Vector3.new
local C = Color3.new
local abs, clamp, max, min, sin, tan, rad = math.abs, math.clamp, math.max, math.min, math.sin, math.tan, math.rad

local ORIGIN = V(0, 420, 0) -- метры
local WALL_Z = 0.16 -- где висят стволы
-- стенд в свободном углу комнаты: выбранный ствол вылетает сюда и виден крупно,
-- без других пушек за спиной
local SHOW = V(-6.35, 1.75, 1.2)
local FOV = 38

local GOLD = C(1.0, 0.74, 0.16)
local WHITE = C(0.95, 0.96, 0.98)

-- места на стене (середина ствола): висят стволы одной вкладки
local PLACES = {
	V(-0.99, 2.34, 0), V(0.99, 2.34, 0), V(-0.99, 1.68, 0), V(0.99, 1.68, 0), V(-0.99, 1.02, 0), V(0.99, 1.02, 0),
}

local Armory = {}
Armory.__index = Armory
Armory.PLACES = PLACES

-- Габариты ствола без рук и луча
function Armory.bounds(node): (Vector3, Vector3)
	local low, high = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	node:walk(CFrame.identity, Vector3.one, true, function(block, cf, scale, visible)
		if not visible then
			return
		end
		local half = block.size * scale / 2
		local r, u, b = cf.XVector, cf.YVector, cf.ZVector
		local reach = V(
			abs(r.X) * half.X + abs(u.X) * half.Y + abs(b.X) * half.Z,
			abs(r.Y) * half.X + abs(u.Y) * half.Y + abs(b.Y) * half.Z,
			abs(r.Z) * half.X + abs(u.Z) * half.Y + abs(b.Z) * half.Z)
		low = low:Min(cf.Position - reach)
		high = high:Max(cf.Position + reach)
	end)
	return low, high
end

-- В витрине тёмный металл чуть светлее и по-разному для разных деталей: иначе всё сливается в пятно
local LIFT = { metal = 0.16, accent = 0.52, wood = 0.2, mod = 0.08 }
local STEEL = C(0.62, 0.66, 0.76)

local function polish(node)
	for _, child in node.children do
		if child.role == "hand" then
			child.visible = false
		end
		local lift = child.size and LIFT[child.role]
		if lift and child.material ~= Enum.Material.Neon then
			local c = child.color
			if c.R * 0.3 + c.G * 0.6 + c.B * 0.1 < 0.35 then
				child.color = c:Lerp(STEEL, lift)
			end
		end
		polish(child)
	end
end

-- Ствол без рук, с обвесами и раскраской: для стены и для картинок в меню
function Armory.model(gun: string, equipped: { [string]: string }, skin: number?)
	local root = Node.new()
	local parts = Guns[gun](root, Stickman.SKIN)
	Guns.attach(parts, gun, equipped)
	-- парные на витрине: второй чуть ниже и позади, иначе он целиком за первым
	if parts.guns then
		parts.guns[2].cf = CFrame.new(0, -0.075, 0.14) * parts.guns[2].cf
	end
	Skins.paint(parts.node, skin or Config.values.gun_skin)
	polish(parts.node)
	if parts.beam then
		parts.beam.visible = true
		parts.beam.size = V(0.004, 0.004, 0.25)
		parts.beam.cf = CFrame.new(parts.emitter + V(0, 0, -0.125))
	end
	return root, parts
end

local function key_of(gun: string, equipped: { [string]: string }): string
	local names = {}
	for slot, mod in equipped do
		table.insert(names, slot .. "=" .. mod)
	end
	table.sort(names)
	return `{gun} {table.concat(names, " ")} {Config.values.gun_skin}`
end

function Armory.new(parent: Instance)
	return setmetatable({
		parent = parent, room = nil, guns = {}, focused = nil, shown = false, fresh = false,
		clock = 0, spin = 0, lamp = nil, outline = nil, blur = nil,
	}, Armory)
end

-- Комната -------------------------------------------------------------------

local function block(folder: Instance, size: Vector3, at: Vector3, color: Color3, material: Enum.Material?, tilt: CFrame?)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = material or Enum.Material.SmoothPlastic
	part.Color = color
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size * S
	part.CFrame = Mathx.studs(CFrame.new(ORIGIN + at) * (tilt or CFrame.identity))
	part.Parent = folder
	return part
end

-- Надпись на лицевой (+Z) стороне таблички
local function print_on(part, text: string, color: Color3, align: Enum.TextXAlignment?)
	local face = Instance.new("SurfaceGui")
	face.Face = Enum.NormalId.Back
	face.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	face.PixelsPerStud = 90
	face.LightInfluence = 0
	face.Parent = part
	local words = Instance.new("TextLabel")
	words.BackgroundTransparency = 1
	words.Size = UDim2.new(1, -16, 1, 0)
	words.Position = UDim2.new(0, 8, 0, 0)
	words.Font = Enum.Font.SourceSansBold
	words.TextScaled = true
	words.TextColor3 = color
	words.TextXAlignment = align or Enum.TextXAlignment.Center
	words.Text = text
	words.Parent = face
	return words
end

local function glow(folder: Instance, size: Vector3, at: Vector3, color: Color3)
	local part = block(folder, size, at, color, Enum.Material.Neon)
	return part
end

local function lamp(folder: Instance, at: Vector3, range: number, brightness: number, color: Color3)
	local holder = block(folder, V(0.02, 0.02, 0.02), at, color)
	holder.Transparency = 1
	local light = Instance.new("PointLight")
	light.Range = range * S
	light.Brightness = brightness
	light.Color = color
	light.Shadows = false
	light.Parent = holder
	return holder
end

function Armory:build()
	local room = Instance.new("Model")
	room.Name = "Armory"
	self.room = room

	local concrete = C(0.17, 0.18, 0.2)
	local steel = C(0.11, 0.12, 0.14)
	local board = C(0.44, 0.46, 0.5)
	local slat = C(0.32, 0.33, 0.37)
	local wood = C(0.36, 0.22, 0.12)
	local olive = C(0.27, 0.32, 0.17)

	-- стены, пол и потолок
	block(room, V(16, 7, 0.2), V(0, 2.6, -0.14), concrete, Enum.Material.Concrete)
	block(room, V(0.2, 7, 10), V(-8.0, 2.6, 4.8), concrete, Enum.Material.Concrete)
	block(room, V(0.2, 7, 10), V(8.0, 2.6, 4.8), concrete, Enum.Material.Concrete)
	block(room, V(16, 0.2, 10), V(0, -0.1, 4.8), steel, Enum.Material.DiamondPlate)
	block(room, V(16, 0.2, 10), V(0, 6.1, 4.8), steel, Enum.Material.Metal)
	block(room, V(16, 7, 0.2), V(0, 2.6, 9.9), concrete, Enum.Material.Concrete)

	-- перфорированный щит с рейками и золотой рамкой
	block(room, V(4.3, 2.16, 0.06), V(0, 1.7, -0.01), board, Enum.Material.Metal)
	for row = 0, 12 do
		block(room, V(4.2, 0.012, 0.012), V(0, 0.74 + row * 0.16, 0.025), slat)
	end
	for _, y in { 0.6, 2.8 } do
		block(room, V(4.4, 0.035, 0.07), V(0, y, 0), GOLD, Enum.Material.Metal)
	end
	for _, x in { -2.2, 2.2 } do
		block(room, V(0.035, 2.24, 0.07), V(x, 1.7, 0), GOLD, Enum.Material.Metal)
	end

	-- вывеска и лампы
	local sign = block(room, V(1.5, 0.28, 0.04), V(0, 3.04, 0), steel)
	print_on(sign, "ARMORY", GOLD)
	for _, x in { -1.5, 1.5 } do
		glow(room, V(1.2, 0.045, 0.06), V(x, 2.98, 0.06), C(1.0, 0.95, 0.85))
		lamp(room, V(x, 2.8, 0.7), 4.2, 0.45, C(1.0, 0.94, 0.84))
	end
	for _, x in { -3.0, 0, 3.0 } do
		glow(room, V(0.9, 0.04, 0.3), V(x, 5.98, 1.8), C(0.9, 0.93, 1.0))
		lamp(room, V(x, 4.2, 1.8), 6.5, 0.3, C(0.82, 0.88, 1.0))
	end
	for _, x in { -7.85, 7.85 } do
		glow(room, V(0.04, 0.05, 3.0), V(x, 3.1, 2.0), GOLD)
		lamp(room, V(x * 0.55, 3.0, 1.4), 4.0, 0.4, C(1.0, 0.72, 0.35))
	end

	-- верстак под щитом: ящики, магазины, патроны и пара черепов
	block(room, V(4.6, 0.07, 0.62), V(0, 0.37, 0.34), wood, Enum.Material.Wood)
	for _, x in { -2.2, -0.75, 0.75, 2.2 } do
		block(room, V(0.08, 0.36, 0.5), V(x, 0.17, 0.34), steel, Enum.Material.Metal)
	end
	for i, x in { -1.75, -1.3, 1.45 } do
		local height = if i == 2 then 0.14 else 0.2
		block(room, V(0.36, height, 0.24), V(x, 0.41 + height / 2, 0.3), olive, Enum.Material.Metal)
		block(room, V(0.37, 0.035, 0.25), V(x, 0.41 + height * 0.65, 0.3), GOLD)
	end
	for i = 0, 3 do
		block(room, V(0.07, 0.025, 0.19), V(-0.55 + i * 0.11, 0.42, 0.42), steel, Enum.Material.Metal,
			CFrame.Angles(0, 0.2 * i - 0.3, 0))
	end
	for i = 0, 8 do
		block(room, V(0.018, 0.06, 0.018), V(0.35 + (i % 5) * 0.04, 0.44, 0.42 + (i // 5) * 0.045), C(0.83, 0.64, 0.24), Enum.Material.Metal)
	end
	for _, at in { V(0.95, 0.5, 0.34), V(1.88, 0.5, 0.38) } do
		local skull = Skulls.build()
		skull.scale = V(0.55, 0.55, 0.55)
		local holder = Instance.new("Model")
		holder.Parent = room
		skull:render(CFrame.new(ORIGIN + at) * CFrame.Angles(0, math.pi + (at.X - 1.4) * 0.5, 0), holder)
	end
	-- шкафы по бокам
	for _, x in { 3.6 } do -- слева стенд, шкаф там лез бы в кадр
		for i = -1, 0 do
			local at = V(x + i * 0.62, 1.15, 0.22)
			block(room, V(0.58, 2.3, 0.44), at, olive, Enum.Material.Metal)
			block(room, V(0.03, 0.22, 0.03), at + V(0.2, 0.05, 0.23), GOLD, Enum.Material.Metal)
			for k = 0, 3 do
				block(room, V(0.34, 0.02, 0.02), at + V(0, 0.8 - k * 0.07, 0.225), steel)
			end
		end
	end

	-- стенд выбранного ствола: светлый щит с рейками на весь кадр и свой свет,
	-- без рамок и пушек, чтобы за кнопками ничего не мелькало
	block(room, V(3.3, 4.4, 0.06), V(SHOW.X, SHOW.Y, -0.01), board, Enum.Material.Metal)
	for row = -12, 13 do
		block(room, V(3.2, 0.012, 0.012), V(SHOW.X, SHOW.Y + row * 0.16 - 0.08, 0.025), slat)
	end
	glow(room, V(1.6, 0.045, 0.06), V(SHOW.X, SHOW.Y + 1.2, 0.06), C(1.0, 0.95, 0.85))
	lamp(room, SHOW + V(0, 1.0, 0.2), 4.5, 0.45, C(1.0, 0.94, 0.84))

	-- крючья и таблички под каждым местом: кто на нём висит, решает вкладка
	self.plates = {}
	for i, at in PLACES do
		for _, x in { -0.16, 0.3 } do
			block(room, V(0.035, 0.035, 0.16), at + V(x, -0.11, 0.07), steel, Enum.Material.Metal)
		end
		local plate = block(room, V(0.82, 0.13, 0.03), at + V(-0.22, -0.305, 0.045), steel)
		local tag = block(room, V(0.42, 0.13, 0.03), at + V(0.42, -0.305, 0.045), steel)
		self.plates[i] = { name = print_on(plate, "", WHITE, Enum.TextXAlignment.Left),
			state = print_on(tag, "", GOLD, Enum.TextXAlignment.Right) }
	end
	for _, group in Arsenal.CATEGORIES do
		for i, id in group.list do
			self.guns[id] = { place = { at = PLACES[i], scale = 1 }, group = group.id, slot = i, pull = 0, key = nil,
				root = nil, holder = nil, center = Vector3.zero, length = 1, height = 0.3, parts = nil }
		end
	end

	local outline = Instance.new("Highlight")
	outline.FillTransparency = 1
	outline.OutlineColor = C(1, 1, 1)
	outline.OutlineTransparency = 0.35
	outline.DepthMode = Enum.HighlightDepthMode.Occluded
	outline.Enabled = false
	outline.Parent = room
	self.outline = outline
	self.lamp = lamp(room, V(0, 2, 1.5), 3.2, 0.65, C(1.0, 0.95, 0.88))

	-- пока смотришь на один ствол, стена за ним слегка размыта
	local blur = Instance.new("DepthOfFieldEffect")
	blur.FarIntensity = 0.6
	blur.NearIntensity = 0
	blur.InFocusRadius = 2.5
	blur.Enabled = false
	blur.Parent = workspace.CurrentCamera
	self.blur = blur
end

function Armory:show()
	if not self.room then
		self:build()
	end
	self.fresh = self.fresh or not self.shown
	self.shown = true
	self.room.Parent = self.parent
end

function Armory:hide()
	if not self.shown then
		return
	end
	self.shown = false
	self.focused, self.spin = nil, 0
	self.outline.Enabled, self.blur.Enabled = false, false
	self.room.Parent = nil
end

-- Перевесить стволы, если поменялись обвесы, раскраска или покупки.
-- mods: что сейчас должно быть на каждом (с примеркой)
function Armory:sync(profile, mods: { [string]: { [string]: string } }, group: string?)
	group = group or self.group or Arsenal.CATEGORIES[1].id
	if group ~= self.group then
		self.group, self.fresh = group, true
		for _, gun in self.guns do
			if gun.holder then
				gun.holder.Parent = if gun.group == group then self.room else nil
				gun.drawn = nil
			end
		end
		for i, plate in self.plates do
			plate.name.Text, plate.state.Text = "", ""
		end
	end
	for id, gun in self.guns do
		-- стволы других вкладок не строим, пока на них не посмотрят
		if gun.group ~= group then
			continue
		end
		local equipped = mods[id] or {}
		local key = key_of(id, equipped)
		if key ~= gun.key then
			gun.key = key
			if gun.root then
				gun.root:destroy()
				gun.holder:Destroy()
			end
			gun.holder = Instance.new("Model")
			gun.holder.Name = id
			gun.holder.Parent = self.room
			gun.root, gun.parts = Armory.model(id, equipped)
			local low, high = Armory.bounds(gun.root)
			gun.center = (low + high) / 2
			gun.length = high.Z - low.Z
			gun.height = high.Y - low.Y
			-- мелкое крупнее, чтобы не терялось, длинное помещалось в свою половину щита
			gun.place.scale = clamp(min(1.6 / gun.length, 0.46 / gun.height), 0.75, 1.3)
			gun.drawn = nil
			if self.focused == id then
				self.outline.Adornee = gun.holder
			end
		end
		local owned = profile.owned[id] == true
		local text = if owned then "OWNED" else `{Arsenal.GUNS[id].price} SKULLS`
		local plate = self.plates[gun.slot]
		local name = Arsenal.GUNS[id].title:upper()
		if plate.name.Text ~= name then
			plate.name.Text = name
		end
		if plate.state.Text ~= text then
			plate.state.Text = text
			plate.state.TextColor3 = if owned then C(0.5, 0.92, 0.55) else GOLD
		end
	end
end

-- Какой ствол сейчас вынут из стены (nil: общий вид)
function Armory:focus(id: string?)
	if id == self.focused then
		return
	end
	self.focused = id
	self.spin = 0
	local gun = id and self.guns[id]
	self.outline.Adornee = if gun then gun.holder else nil
	self.outline.Enabled = gun ~= nil
end

function Armory:drag(amount: number)
	self.spin += amount
end

function Armory:step(delta: number, camera: CFrame)
	if not self.shown then
		return
	end
	self.clock += delta
	for id, gun in self.guns do
		if gun.group ~= self.group then
			continue
		end
		local want = if self.focused == id then 1 else 0
		if self.fresh and want == 1 then
			-- вошёл в оружейную: ствол уже на стенде
			gun.pull = 1
		end
		gun.pull += (want - gun.pull) * (1 - math.exp(-10 * delta))
		if abs(want - gun.pull) < 0.002 then
			gun.pull = want
		end
		if not gun.root then
			continue
		end
		local chosen = self.focused == id
		-- неподвижные не переставляем каждый кадр
		if gun.drawn == gun.pull and not chosen then
			continue
		end
		gun.drawn = gun.pull
		local k = gun.place.scale
		-- боком, дулом влево; вынутый покачивается, чтобы был виден объём
		local yaw = math.pi / 2 + (if chosen then (sin(self.clock * 0.6) * 0.3 + self.spin) * gun.pull else 0)
		local at = ORIGIN + (gun.place.at + V(0, 0, WALL_Z)):Lerp(SHOW, gun.pull)
		local base = CFrame.new(at) * CFrame.Angles(0.12 * gun.pull, 0, 0) * CFrame.Angles(0, yaw, 0)
		gun.root.scale = V(k, k, k)
		gun.root:render(base * CFrame.new(-gun.center * k), gun.holder)
	end
	self.fresh = false
	local chosen = self.focused and self.guns[self.focused]
	local at = if chosen then ORIGIN + SHOW + V(-0.5, 0.45, 0.8) else ORIGIN + V(0, 1.9, 2.6)
	self.lamp.CFrame = Mathx.studs(CFrame.new(at))
	self.blur.Enabled = chosen ~= nil
	if chosen then
		self.blur.FocusDistance = (camera.Position - (ORIGIN + SHOW)).Magnitude * S
	end
end

-- Где стоит камера: from..to доли ширины экрана под ствол, middle и tall:
-- где по высоте его середина и сколько высоты ему отдано
function Armory:view(aspect: number, from: number, to: number, middle: number, tall: number): (CFrame, number)
	local t = 2 * tan(rad(FOV / 2))
	local span = max(to - from, 0.2)
	local width, height, cx, cy, z = 4.6, 2.75, 0, 1.78, 0
	local gun = self.focused and self.guns[self.focused]
	if not gun then
		local distance = clamp(max(width / (t * aspect * span), height / t), 0.8, 7.4)
		local shift = ((from + to) / 2 - 0.5) * t * distance * aspect
		return CFrame.new(ORIGIN + V(cx - shift, cy + 0.02, z + distance)), FOV
	end
	local k = gun.place.scale
	width = max(gun.length * k / 0.85, 0.8)
	height = max(gun.height * k * 1.25, 0.45)
	local distance = clamp(max(width / (t * aspect * span), height / (t * tall)), 0.8, 7.4)
	local shift = ((from + to) / 2 - 0.5) * t * distance * aspect
	local lift = (middle - 0.5) * t * distance
	return CFrame.new(ORIGIN + SHOW + V(-shift, lift, distance)), FOV
end

return Armory
