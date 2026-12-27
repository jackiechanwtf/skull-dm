-- Прицел, инвентарь, щит и здоровье, патроны, карточки усилений (hud.gd)
local GuiService = game:GetService("GuiService")

local Mathx = require(script.Parent.Mathx)
local Config = require(script.Parent.Config)
local Input = require(script.Parent.Input)
local Utility = require(script.Parent.Utility)
local Perks = require(script.Parent.Perks)
local Canvas = require(script.Parent.Canvas)
local Weapon = require(script.Parent.Weapon)
local Meta = require(script.Parent.Meta)
local Rules = require(script.Parent.Rules)
local Skins = require(script.Parent.Skins)

local C = Color3.new
local S = Mathx.S
local PI, TAU = math.pi, math.pi * 2
local floor, ceil, max, min, sin, tan, rad = math.floor, math.ceil, math.max, math.min, math.sin, math.tan, math.rad

local SLOT = 76
local GAP = 8
local CARD_W, CARD_H = 216, 108
local CARD_TIME = 7 -- потом карточки сворачиваются, чтобы не мешать драться
local KILL_SHOWN = 6 -- секунд висит строчка киллфида
local CONFIRM_SHOWN = 1.6 -- секунд горит череп после килла
local STREAK = 4.0 -- за сколько секунд следующий килл считается серией
local WHITE = C(1, 1, 1)
local BLACK = C(0, 0, 0)

local Hud = {}
Hud.__index = Hud

function Hud.new(parent: Instance, weapon)
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = parent
	-- слои снизу вверх: всё остальное, прицел
	local canvas = Canvas.new(gui)
	canvas.root.ZIndex = 2
	local cross = Canvas.new(gui, true)
	cross.root.ZIndex = 3
	return setmetatable({
		kills = {}, confirm = nil,
		canvas = canvas, cross = cross, weapon = weapon, shown = "", shown_at = 0,
		started = os.clock(), note = "", note_left = 0, hidden = false, ring = 0, fps = 60, lines = {},
		gains = {}, toasts = {}, banner = nil, board = false, touch = nil, zones = {},
	}, Hud)
end

function Hud:set_visible(on: boolean)
	self.hidden = not on
	self.canvas.root.Visible = on
	self.cross.root.Visible = on
end

-- Короткая подсказка (например, чувствительность)
function Hud:say(text: string)
	self.note = text
	self.note_left = 2
end

-- Строчка в ленте слева: кто кого убил, кто зашёл. mine: касается тебя
function Hud:feed(text: string, mine: boolean?)
	table.insert(self.lines, { text = text, mine = mine == true, left = 5 })
	while #self.lines > 5 do
		table.remove(self.lines, 1)
	end
end

local function centered(g, text: string, y: number, size: number, color: Color3, alpha: number?)
	g:text(0, y, text, size, color, alpha, "center", g.w, 7)
end

local function vignette(g, color: Color3, alpha: number, depth: number)
	g:edge("top", depth, color, alpha)
	g:edge("bottom", depth, color, alpha)
	g:edge("left", depth, color, alpha)
	g:edge("right", depth, color, alpha)
end

-- Значок черепа из квадратиков
local function skullIcon(g, x: number, y: number, k: number)
	local red = C(1.0, 0.12, 0.08)
	local black = C(0.04, 0.04, 0.05)
	for _, r in { { -10, -10, 20, 14 }, { -6, 4, 12, 7 } } do
		g:rect(x + r[1] * k - 2, y + r[2] * k - 2, r[3] * k + 4, r[4] * k + 4, red)
	end
	for _, r in { { -10, -10, 20, 14 }, { -6, 3, 12, 8 } } do
		g:rect(x + r[1] * k, y + r[2] * k, r[3] * k, r[4] * k, black)
	end
	for _, ex in { -7, 2 } do
		g:rect(x + ex * k, y - 4 * k, 5 * k, 5 * k, red)
	end
end

local function noise(n: number): number
	return (sin(n * 12.9898) * 43758.5453) % 1
end

local WOOD, TAN = C(1.0, 0.75, 0.45), C(0.82, 0.7, 0.48)
local CYAN, RED, ORANGE, GREEN = C(0.35, 0.92, 1.0), C(1.0, 0.22, 0.16), C(1.0, 0.55, 0.12), C(0.5, 0.75, 0.35)

-- { x, y, ширина, высота, цвет? } и { x1, y1, x2, y2, толщина, цвет? } от середины ячейки
local ICONS = {
	ak = {
		rects = { { -16, -7, 30, 9 }, { 14, -6, 18, 3 }, { 26, -12, 2, 6 }, { 2, -2, 14, 5, WOOD }, { -10, 2, 5, 9, WOOD } },
		lines = { { -16, -3, -32, 4, 9, WOOD }, { -2, 2, 4, 18, 7 } },
	},
	burst = {
		rects = { { -20, -7, 34, 12, TAN }, { 14, -5, 16, 4 }, { -14, -16, 24, 3 }, { -14, -13, 4, 6 }, { 6, -13, 4, 6 }, { -3, 5, 7, 14 },
			{ -32, -6, 12, 14, TAN }, { -16, 5, 6, 8 } },
	},
	railgun = {
		rects = { { -18, -8, 26, 14 }, { 8, -8, 26, 3 }, { 8, 3, 26, 3 }, { 10, -4, 4, 6, CYAN }, { 18, -4, 4, 6, CYAN }, { 26, -4, 4, 6, CYAN },
			{ -31, -6, 13, 9 }, { -12, 6, 7, 11 }, { -8, -14, 14, 4 } },
	},
	vector = {
		rects = { { -10, -10, 24, 14 }, { 14, -7, 9, 5 }, { -2, 4, 7, 18 }, { -12, 4, 6, 10 }, { -26, -9, 16, 4 }, { -26, -9, 4, 13 } },
		lines = { { 8, 3, 2, 14, 5 } },
	},
	duals = {
		rects = { { -30, -12, 24, 8 }, { 6, -6, 24, 8 }, { -28, -4, 8, 12 }, { 20, 2, 8, 12 } },
	},
	uzis = {
		rects = { { -30, -13, 22, 9 }, { -8, -11, 5, 4 }, { -23, -4, 6, 20 }, { 6, -6, 22, 9 }, { 28, -4, 5, 4 }, { 13, 3, 6, 18 } },
	},
	doublebarrel = {
		rects = { { -10, -8, 42, 4 }, { -10, -3, 42, 4 }, { 4, 1, 14, 5, WOOD } },
		lines = { { -31, 8, -12, -2, 11, WOOD }, { -16, 2, -12, 10, 4 } },
	},
	autoshotgun = {
		rects = { { -18, -9, 34, 12 }, { 16, -7, 16, 5 }, { -31, -7, 13, 14 }, { -14, 3, 6, 10 }, { -12, -15, 20, 3 }, { 22, -1, 8, 3 } },
		lines = { { 2, 10, 2, 10.5, 17 } },
	},
	minigun = {
		rects = { { -24, -9, 24, 20 }, { 0, -10, 34, 4 }, { 0, -3, 34, 4 }, { 0, 4, 34, 4 }, { 26, -12, 4, 22 }, { -20, -16, 16, 4 },
			{ -18, 11, 16, 9, RED }, { -32, -5, 8, 12 } },
	},
	rpg = {
		rects = { { -26, -6, 48, 9, GREEN }, { -33, -9, 7, 15, GREEN }, { -8, 3, 6, 11 }, { 6, 3, 6, 9 }, { -6, -13, 10, 5 } },
		lines = { { 22, -2, 26, -2, 15, GREEN }, { 26, -2, 33, -2, 7, ORANGE } },
	},
	launcher = {
		rects = { { -10, -10, 20, 20, GREEN }, { 10, -7, 22, 9 }, { -28, -7, 18, 6 }, { -32, -7, 5, 16 }, { -14, 8, 6, 11 }, { -4, -3, 7, 7 },
			{ 16, 2, 6, 9 } },
	},
	flamethrower = {
		rects = { { -24, -6, 36, 8 }, { -22, 2, 22, 12, ORANGE }, { 12, -5, 10, 6 }, { -14, 14, 7, 7 }, { -30, -4, 8, 12 } },
		lines = { { 24, -2, 33, -9, 5, ORANGE }, { 25, -2, 35, -1, 6, C(1.0, 0.82, 0.2) }, { 24, -2, 31, 7, 5, ORANGE } },
	},
	bow = {
		lines = { { -6, -21, 8, -10, 4, WOOD }, { 8, -10, 11, 0, 4, WOOD }, { 11, 0, 8, 10, 4, WOOD }, { 8, 10, -6, 21, 4, WOOD },
			{ -6, -21, -18, 0, 1.5 }, { -18, 0, -6, 21, 1.5 }, { -20, 0, 26, 0, 3 }, { 26, 0, 19, -6, 3, RED }, { 26, 0, 19, 6, 3, RED } },
	},
	crossbow = {
		rects = { { -24, -3, 46, 8 }, { -32, -3, 9, 14, WOOD }, { -12, 5, 6, 10 }, { -8, -12, 14, 5 } },
		lines = { { 18, 0, 12, -18, 5 }, { 18, 0, 12, 18, 5 }, { 12, -18, -6, -3, 1.5 }, { 12, 18, -6, 0, 1.5 }, { -4, -5, 30, -5, 2, RED } },
	},
	katana = {
		lines = { { -12, 8, 28, -16, 4 }, { 28, -16, 33, -20, 2.5 }, { -13, 8.6, 27, -15.4, 1.5, RED }, { -16, 3, -8, 15, 5, C(0.95, 0.68, 0.15) },
			{ -12, 9, -28, 19, 6, C(0.45, 0.06, 0.06) } },
	},
}

local function icon(canvas, kind: string, x: number, y: number, k: number?, alpha: number?)
	-- значки нарисованы в своём размере: для киллфида их уменьшают
	local scale, shown = k or 1, alpha or 1
	local g = {
		rect = function(_, rx: number, ry: number, rw: number, rh: number, color: Color3)
			canvas:rect(x + (rx - x) * scale, y + (ry - y) * scale, max(rw * scale, 1), max(rh * scale, 1), color, shown)
		end,
		line = function(_, ax: number, ay: number, bx: number, by: number, color: Color3, _a, width: number)
			canvas:line(x + (ax - x) * scale, y + (ay - y) * scale, x + (bx - x) * scale, y + (by - y) * scale, color, shown, width * scale)
		end,
	}
	local metal = C(0.93, 0.93, 0.95)
	local shape = ICONS[kind]
	if shape then
		for _, r in shape.rects or {} do
			g:rect(x + r[1], y + r[2], r[3], r[4], r[5] or metal)
		end
		for _, r in shape.lines or {} do
			g:line(x + r[1], y + r[2], x + r[3], y + r[4], r[6] or metal, 1, r[5])
		end
	elseif kind == "rifle" then
		for _, r in { { -18, -7, 32, 10 }, { 14, -5, 17, 4 }, { -3, 3, 7, 15 }, { -31, -5, 13, 12 }, { -15, 3, 6, 9 } } do
			g:rect(x + r[1], y + r[2], r[3], r[4], metal)
		end
	elseif kind == "shotgun" then
		local wood = C(1.0, 0.75, 0.45)
		for _, r in { { -14, -7, 16, 11 }, { 2, -7, 31, 4 }, { 2, -1, 25, 3 } } do
			g:rect(x + r[1], y + r[2], r[3], r[4], metal)
		end
		g:rect(x + 9, y - 2, 13, 8, wood)
		g:line(x - 31, y + 6, x - 14, y - 1, wood, 1, 10)
	elseif kind == "smg" then
		for _, r in { { -12, -8, 26, 11 }, { 14, -5, 9, 4 }, { -2, 3, 6, 17 }, { -26, -5, 14, 4 }, { -26, -5, 4, 12 }, { -12, 3, 6, 9 } } do
			g:rect(x + r[1], y + r[2], r[3], r[4], metal)
		end
	elseif kind == "lmg" then
		for _, r in { { -16, -9, 30, 13 }, { 14, -6, 20, 5 }, { -4, 4, 16, 14 }, { -32, -6, 16, 13 }, { -15, 4, 6, 8 }, { 22, -1, 3, 14 }, { 29, -1, 3, 14 } } do
			g:rect(x + r[1], y + r[2], r[3], r[4], metal)
		end
	elseif kind == "revolver" then
		local wood = C(1.0, 0.82, 0.35)
		for _, r in { { -18, -11, 40, 12 }, { -2, -14, 22, 3 }, { 18, -18, 3, 4 }, { -17, -15, 4, 4 }, { -14, 1, 32, 4 }, { 4, 5, 2, 8 }, { -8, 11, 14, 2 } } do
			g:rect(x + r[1], y + r[2], r[3], r[4], metal)
		end
		g:line(x - 9, y + 3, x - 15, y + 19, wood, 1, 12)
	elseif kind == "sniper" then
		local wood = C(0.95, 0.66, 0.38)
		for _, r in { { -2, -5, 36, 3 }, { -8, -10, 3, 6 }, { -12, -11, 7, 3 }, { 31, -10, 2, 5 }, { -6, 3, 6, 4 } } do
			g:rect(x + r[1], y + r[2], r[3], r[4], metal)
		end
		g:rect(x - 14, y - 4, 34, 6, wood)
		g:line(x - 14, y - 1, x - 33, y + 6, wood, 1, 9)
	else
		g:rect(x - 13, y - 10, 26, 30, C(0.82, 0.93, 1.0))
		g:rect(x - 10, y - 3, 20, 20, C(0.08, 0.55, 1.0))
		g:rect(x - 6, y - 17, 12, 8, C(0.82, 0.93, 1.0))
		g:rect(x - 8, y - 23, 16, 7, C(0.95, 0.68, 0.15))
	end
end

-- Из черепа в интерфейсе вверх и в стороны летят красные квадратики
local function skullSparks(g, x: number, y: number, k: number, alpha: number)
	local now = os.clock()
	for i = 1, 22 do
		local life = now * (0.65 + (i % 5) * 0.12) + i * 0.618
		local p = life % 1
		local turn = floor(life)
		local side = noise(i * 31 + turn) * 2 - 1
		local lift = noise(i * 57 + turn * 3)
		local px = x + side * k * (10 + 16 * p)
		local py = y + k * ((lift * 16 - 9) - p * (18 + lift * 18))
		local size = max(floor((1 - p * 0.75) * k * (3 + 3 * noise(i * 7 + turn)) + 0.5), 2)
		local color = C(1.0, 0.22, 0.1):Lerp(C(0.6, 0.0, 0.02), p)
		g:rect(px - size / 2, py - size / 2, size, size, color, (1 - p * p) * alpha)
	end
end

local function project(g, camera: Camera, point: Vector3): (number, number, boolean)
	local at = camera:WorldToViewportPoint(point * S)
	return at.X / g.k, at.Y / g.k, at.Z > 0
end

-- Оптика от первого лица: всё вокруг линзы чёрное, в центре сетка
function Hud:scope(g)
	local weapon = self.weapon
	local spec = weapon:spec()
	if weapon.fp <= 0.85 or weapon.player.dead or not spec or spec.sight ~= "scope" then
		return
	end
	local cx, cy, radius = g.w / 2, g.h / 2, g.h * 0.42
	local strips = 48
	local step = radius * 2 / strips
	g:rect(0, 0, g.w, cy - radius, BLACK)
	g:rect(0, cy + radius, g.w, g.h - cy - radius, BLACK)
	for i = 0, strips - 1 do
		local top = cy - radius + i * step
		local near = min(math.abs(top - cy), math.abs(top + step - cy))
		local half = math.sqrt(max(radius * radius - near * near, 0))
		g:rect(0, top, cx - half, step + 1, BLACK)
		g:rect(cx + half, top, g.w - cx - half, step + 1, BLACK)
	end
	-- кольцо прячет ступеньки маски
	g:arc(cx, cy, radius, 0, TAU, 96, BLACK, 1, step * 2)
	g:arc(cx, cy, radius - step - 3, 0, TAU, 96, BLACK, 0.35, 6)
	g:rect(cx - radius, cy - 2, radius * 0.72, 4, BLACK)
	g:rect(cx + radius * 0.28, cy - 2, radius * 0.72, 4, BLACK)
	g:rect(cx - 2, cy + radius * 0.28, 4, radius * 0.72, BLACK)
	g:rect(cx - radius * 0.28, cy - 0.5, radius * 0.56, 1, BLACK)
	g:rect(cx - 0.5, cy, 1, radius * 0.28, BLACK)
	g:circle(cx, cy, 2.5, C(1.0, 0.18, 0.12))
end

-- Палки прицела по настройкам игрока: длина, отступ, толщина, точка, окантовка
local function reticle(c, gap: number, color: Color3)
	local values = Config.values
	local length, width = values.cross_size, values.cross_width
	local half = width / 2
	local bars = {}
	if length > 0 then
		bars = { { gap, -half, length, width }, { -gap - length, -half, length, width },
			{ -half, gap, width, length }, { -half, -gap - length, width, length } }
	end
	if values.cross_dot then
		table.insert(bars, { -half, -half, width, width })
	end
	if values.cross_outline then
		for _, r in bars do
			c:rect(r[1] - 1, r[2] - 1, r[3] + 2, r[4] + 2, BLACK, 0.8)
		end
	end
	for _, r in bars do
		c:rect(r[1], r[2], r[3], r[4], color)
	end
end

-- Прицел стоит намертво в центре экрана: не прыгает от стрельбы. От бедра расходится ровно
-- настолько, насколько могут разлететься пули
function Hud:crosshair(g, camera: Camera, delta: number)
	local weapon = self.weapon
	local player = weapon.player
	local c = self.cross
	local info = weapon.aim_info
	local blocked = info ~= nil and info.blocked
	local red = C(1.0, 0.22, 0.15)
	local color = if blocked then red else Config.crosshair
	if weapon.item.kind == "potion" then
		c:circle(0, 0, 3, Config.crosshair)
		return
	end
	local spec = weapon:spec()
	local shotgun = spec ~= nil and spec.fire == "pellets"
	local first = weapon.fp > 0.6
	-- метка прицела появляется, когда ствол уже вскинут
	local optic = if (first or weapon.ads > 0.8) and spec then spec.sight else nil
	if not player.sprinting then
		if first and not shotgun and not blocked then
			-- от первого лица целятся самим оружием: тут только метка
			if optic == "reddot" then
				c:circle(0, 0, 2.4, red, 0.25)
				c:circle(0, 0, 1.3, red)
			elseif optic ~= "scope" then
				c:circle(0, 0, 2.6, BLACK, 0.8)
				c:circle(0, 0, 1.6, color)
			end
		elseif optic and not shotgun and not blocked then
			-- в прицеле от третьего лица вместо перекрестия метка самого прицела
			if optic == "scope" then
				c:arc(0, 0, 46, 0, TAU, 48, BLACK, 0.85, 7)
				c:rect(-44, -1, 30, 2, BLACK)
				c:rect(14, -1, 30, 2, BLACK)
				c:rect(-1, 14, 2, 30, BLACK)
				c:circle(0, 0, 2.5, red)
			else
				c:arc(0, 0, 9, 0, TAU, 32, red, 0.3, 1.5)
				c:circle(0, 0, 1.7, red)
			end
		elseif shotgun then
			-- круг показывает, куда разлетится дробь; меняется плавно
			local radius = tan(weapon:pellet_angle()) / tan(rad(camera.FieldOfView * 0.5)) * g.h * 0.5
			radius = max(radius, 10)
			self.ring = if self.ring == 0 then radius else self.ring + (radius - self.ring) * (1 - math.exp(-10 * delta))
			for i = 0, 3 do
				local from = i * PI / 2 + 0.35
				c:arc(0, 0, self.ring, from, from + PI / 2 - 0.7, 16, color, 1, 2)
			end
			c:circle(0, 0, 2, color)
		else
			local spread = tan(rad(weapon:hip_angle())) / tan(rad(camera.FieldOfView * 0.5)) * g.h * 0.5
			local want = if blocked then 12 else Config.values.cross_gap * Mathx.lerp(1, 0.6, weapon.ads_k) + spread
			self.gap = if self.gap then self.gap + (want - self.gap) * (1 - math.exp(-20 * delta)) else want
			reticle(c, floor(self.gap + 0.5), color)
		end
		if blocked then
			local ox, oy = 7.07, -7.07
			c:arc(0, 0, 10, 0, TAU, 24, red, 1, 3)
			c:line(-ox, -oy, ox, oy, red, 1, 3)
			local ix, iy, front = project(g, camera, info.point)
			if front then
				for _, d in { { 7, 7 }, { 7, -7 } } do
					g:line(ix - d[1], iy - d[2], ix + d[1], iy + d[2], BLACK, 1, 6)
					g:line(ix - d[1], iy - d[2], ix + d[1], iy + d[2], red, 1, 3)
				end
			end
		end
	end
	if weapon.reload_left > 0 then
		c:arc(0, 0, 22, -PI / 2, -PI / 2 + TAU * weapon.reload_t, 48, WHITE, 0.85, 3)
	end
	-- дуга под прицелом: натяжение лука, заряд рельсы, раскрутка стволов
	local amount, full = 0, C(1.0, 0.85, 0.3)
	if spec and spec.trigger == "draw" then
		amount = weapon.draw
	elseif spec and spec.trigger == "charge" then
		amount, full = weapon.charge, C(0.35, 0.92, 1.0)
	elseif spec and spec.trigger == "spin" then
		amount, full = weapon.spin, C(1.0, 0.45, 0.2)
	end
	if amount > 0.02 and weapon.reload_left <= 0 then
		local from, sweep = PI * 0.22, PI * 0.56
		c:arc(0, 0, 30, from, from + sweep, 24, BLACK, 0.55, 5)
		c:arc(0, 0, 30, from + sweep * (1 - amount), from + sweep, 24, if amount >= 0.99 then full else WHITE, 1, 3)
	end
	if weapon.hit_time > 0 then
		local mark = WHITE
		if weapon.hit_kill then
			mark = C(1, 0, 0)
		elseif weapon.hit_head then
			mark = C(1, 1, 0)
		elseif weapon.hit_shield then
			mark = C(0.3, 0.75, 1.0)
		end
		for _, d in { { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } } do
			c:line(d[1] * 7, d[2] * 7, d[1] * 15, d[2] * 15, mark, 1, 3)
		end
	end
end

function Hud:potion_status(g)
	local weapon = self.weapon
	local player = weapon.player
	local x, y = g.w * 0.5, g.h * 0.5
	if weapon:drinking() then
		local done = 1 - weapon.drink_left / Weapon.DRINK_TIME
		g:arc(x, y, 26, 0, TAU, 36, BLACK, 0.45, 6)
		g:arc(x, y, 26, -PI / 2, -PI / 2 + TAU * done, 36, C(0.3, 0.75, 1.0), 1, 4)
		centered(g, "Drinking shield", y + 58, 16, C(0.75, 0.92, 1.0))
	elseif weapon.full_hint > 0 and weapon.item.kind == "potion" and player.shield >= player:max_shield() then
		centered(g, "Shield is already full", y + 44, 17, WHITE, min(weapon.full_hint * 2, 1))
	end
end

function Hud:rewards(g)
	local player = self.weapon.player
	if player.kill_flash > 0.6 then
		vignette(g, C(0.25, 1.0, 0.55), (player.kill_flash - 0.6) * 0.8, min(g.w, g.h) * 0.14)
	end
	-- щит минигана: сколько выдержит
	local held = self.weapon.item
	if held and held.kind == "minigun" then
		local k = math.clamp(player.guard / Rules.GUARD_HP, 0, 1)
		local gy, w = g.h * 0.5 + 64, 120
		g:rect((g.w - w) / 2, gy, w, 6, C(0.05, 0.06, 0.08), 0.7)
		g:rect((g.w - w) / 2, gy, w * k, 6, C(0.3, 0.85, 1.0), if self.weapon:guarding() then 1 else 0.55)
		centered(g, if player.guard <= 0 then "SHIELD BROKEN" else `SHIELD {math.ceil(player.guard)}`, gy + 20, 12,
			if player.guard <= 0 then C(1.0, 0.45, 0.4) else C(0.7, 0.92, 1.0), 0.95)
	end
	local y = g.h * 0.5 + 158
	if player.kill_flash > 0 then
		centered(g, if player.kill_partly then "HP and shield: partly restored" else "HP and shield restored", y, 17, C(0.5, 1.0, 0.65), min(player.kill_flash * 3, 1))
	end
	if player.skull_flash > 0 then
		local pop = max(player.skull_flash - 0.8, 0) * 5
		centered(g, `+{player.skull_gain or 1} {if (player.skull_gain or 1) > 1 then "SKULLS" else "SKULL"}`, y + 30, 24 + floor(10 * pop), C(1.0, 0.25, 0.2), min(player.skull_flash * 3, 1))
	end
	if player.perk_flash > 0 then
		local entry = Perks.info(player.perk_taken)
		local color = Perks.color(player.perk_taken)
		local light = color:Lerp(WHITE, if entry[4] == "killtacular" then 0.15 else 0.3)
		centered(g, "Picked: " .. entry[2], y + 58, 19, light, min(player.perk_flash * 2.5, 1))
	end
end

function Hud:collected(g, top: number)
	local perks = self.weapon.player.perks
	local ctx = self.ctx
	local profile = ctx and ctx.online.profile
	-- большое число: черепа на балансе, это деньги. Рядом счёт этого матча
	local skulls = profile and profile.skulls or 0
	if perks.pending > 0 then
		skullSparks(g, 44, top + 36, 1.5, 1)
	end
	skullIcon(g, 44, top + 36, 1.5)
	g:text(66, top + 46, tostring(skulls), 28, C(1.0, 0.82, 0.3), 1, "left", 90, 6)
	local x = 76 + #tostring(skulls) * 15
	g:text(x, top + 35, "SKULLS", 12, C(0.8, 0.82, 0.88), 0.9, "left", 100, 4)
	g:text(x, top + 49, ("KILLS %d"):format(self:my_kills()), 13, WHITE, 1, "left", 140, 4)
	-- сколько черепов подобрано с земли и из ящиков за этот выход
	local player = self.weapon.player
	local pop = player.loot_flash
	g:text(x, top + 66, ("LOOTED %d"):format(player.looted), 13 + floor(5 * pop), C(1.0, 0.36, 0.3):Lerp(WHITE, pop * 0.6), 1, "left", 160, 4)
	local y = top + 92
	-- когда усиления дорожают, видно, сколько черепов осталось
	local cost = perks:cost()
	if cost > 1 then
		g:text(30, y - 2, `NEXT UPGRADE {perks.charge}/{cost} SKULLS`, 12, C(0.8, 0.82, 0.88), 0.9, "left", 260, 4)
		y += 18
	end
	for _, entry in Perks.LIST do
		local level = perks:level(entry[1])
		if level == 0 then
			continue
		end
		local text = entry[2] .. (if level > 1 then ("  ×%d"):format(level) else "")
		local color = Perks.color(entry[1])
		g:rect(30, y - 10, 8, 8, color)
		if entry[4] == "killtacular" then
			g:rect(29, y - 11, 10, 10, color)
			g:rect(32, y - 8, 4, 4, C(0.04, 0.04, 0.05))
		end
		g:text(46, y, text, 15, WHITE, 1, "left", 320, 4)
		y += 20
	end
end

function Hud:offer(g, top_inset: number)
	local player = self.weapon.player
	local perks = player.perks
	if #perks.offer == 0 then
		self.shown = ""
		return
	end
	local signature = table.concat(perks.offer, ",") .. perks.total
	if self.shown ~= signature then
		self.shown = signature
		self.shown_at = os.clock()
	end
	local appear = min((os.clock() - self.shown_at) / 0.18, 1)
	appear = 1 - (1 - appear) ^ 2.5
	local count = #perks.offer
	local left = (g.w - CARD_W * count - 12 * (count - 1)) / 2
	local top = max(40 + top_inset * 0.5, top_inset + 72) - 24 * (1 - appear)
	local keys = { "perk1", "perk2", "perk3" }
	if os.clock() - self.shown_at > CARD_TIME then
		-- свёрнутый вид: одна строчка с названиями
		local w = 200
		local x = (g.w - w * count - 8 * (count - 1)) / 2
		local y = top_inset + 14
		for i = 1, count do
			local entry = Perks.info(perks.offer[i])
			local color = Perks.color(entry[1])
			self:zone(keys[i], x, y, w, 34)
			g:rect(x, y, w, 26, C(0.05, 0.05, 0.07), 0.6)
			g:rect(x, y, 4, 26, color)
			local key = if self:fingers() then "" else Config.key_name(keys[i]) .. "  "
			g:text(x + 12, y + 18, key .. entry[2], 14, WHITE, 0.95, "left", w - 14)
			x += w + 8
		end
		return
	end
	centered(g, "SKULL PICKED UP: CHOOSE AN UPGRADE", top - 10, 16, C(1.0, 0.35, 0.3), appear)
	for i = 1, count do
		local entry = Perks.info(perks.offer[i])
		local color = Perks.color(entry[1])
		local killtacular = entry[4] == "killtacular"
		local x = left + (i - 1) * (CARD_W + 12)
		self:zone(keys[i], x, top, CARD_W, CARD_H)
		if killtacular then
			-- как сам череп: чёрное тело, красный контур и пульсирующее свечение
			local beat = 0.75 + 0.25 * sin(os.clock() * 7)
			for ring = 6, 1, -1 do
				local grow = ring * 2.3
				g:frame(x - grow, top - grow, CARD_W + grow * 2, CARD_H + grow * 2, color, 0.075 * (7 - ring) * beat * appear, 2.3)
			end
			g:rect(x, top, CARD_W, CARD_H, C(0.015, 0.01, 0.012), 0.95 * appear)
			g:frame(x, top, CARD_W, CARD_H, color, appear, 3)
			if appear > 0.9 then
				skullSparks(g, x + CARD_W - 20, top + CARD_H - 34, 1, appear)
				skullIcon(g, x + CARD_W - 20, top + CARD_H - 34, 1)
			end
		else
			g:rect(x, top, CARD_W, CARD_H, C(0.05, 0.05, 0.07):Lerp(color, 0.13), 0.86 * appear)
			g:rect(x, top, CARD_W, 5, color, appear)
			g:frame(x, top, CARD_W, CARD_H, color, 0.7 * appear, 1.5)
		end
		g:text(x + CARD_W - 9, top + CARD_H - 6, Perks.RARITY[entry[4]].name, 12, color, appear, "right", 140)
		g:rect(x + 10, top + 15, 32, 30, WHITE, 0.95 * appear)
		local key = if self:fingers() then "TAP" else Config.key_name(keys[i])
		g:text(x + 10, top + 37, key, if self:fingers() then 13 else 20, C(0.05, 0.05, 0.07), appear, "center", 32)
		g:text(x + 50, top + 35, entry[2], 16, WHITE, appear, "left", CARD_W - 56)
		for line, words in perks:lines(entry[1]) do
			local text_color = C(0.78, 0.8, 0.86)
			if killtacular then
				text_color = if line == 2 then C(1.0, 0.42, 0.36) else WHITE
			end
			g:text(x + 12, top + 64 + (line - 1) * 17, words, 14, text_color, appear, "left", CARD_W - 20)
		end
		local level = perks:level(entry[1])
		for step = 0, entry[5] - 1 do
			if step < level then
				g:rect(x + 12 + step * 17, top + CARD_H - 11, 13, 5, color, appear)
			else
				g:rect(x + 12 + step * 17, top + CARD_H - 11, 13, 5, WHITE, (if step == level then 0.55 else 0.18) * appear)
			end
		end
	end
end

function Hud:hurt(g, camera: Camera)
	local player = self.weapon.player
	if player.hurt > 0 then
		local color = if player.hurt_hp then C(0.9, 0.04, 0.04) else C(0.15, 0.55, 1.0)
		vignette(g, color, 0.6 * player.hurt, min(g.w, g.h) * 0.24)
	end
	if not player.dead and player.hp <= 35 then
		vignette(g, C(0.7, 0, 0), 0.3 + 0.1 * sin(os.clock() * 6), min(g.w, g.h) * 0.18)
	end
	if player.hit_from_time > 0 and not player.dead then
		local way = camera.CFrame:VectorToObjectSpace(player.hit_from - player.body.pos)
		local angle = math.atan2(way.X, -way.Z) - PI / 2
		local alpha = min(player.hit_from_time * 1.6, 1)
		g:arc(g.w * 0.5, g.h * 0.5, 130, angle - 0.34, angle + 0.34, 40, BLACK, 0.5 * alpha, 11)
		g:arc(g.w * 0.5, g.h * 0.5, 130, angle - 0.32, angle + 0.32, 40, C(1.0, 0.22, 0.12), alpha, 7)
	end
end

local function bar(g, x, y, w, h, value: number, most: number, color: Color3)
	g:rect(x, y, w, h, BLACK, 0.55)
	g:rect(x, y, w * math.clamp(value / most, 0, 1), h, color)
	g:frame(x, y, w, h, WHITE, 0.75, 1.5)
	g:text(x + 7, y + h * 0.5 + 5.5, tostring(value), 15, WHITE, 1, "left", 80, 4)
end

function Hud:health_left(g): number
	return if self:fingers() then (g.w - SLOT * 5 - GAP * 4) / 2 - 240 else 30
end

function Hud:health(g)
	local player = self.weapon.player
	local left = self:health_left(g)
	bar(g, left, g.h - 68, 220, 18, player.shield, player:max_shield(), C(0.18, 0.55, 1.0))
	if player.shield_glow > 0 then
		local grow = 2 + 5 * player.shield_glow
		g:frame(left - grow, g.h - 68 - grow, 220 + grow * 2, 18 + grow * 2, C(0.45, 0.85, 1.0), player.shield_glow, 3)
	end
	bar(g, left, g.h - 44, 220, 22, player.hp, player:max_hp(), C(0.25, 0.75, 0.25))
	self:stamina(g)
end

-- Стамина: по делению на толчок от стены и на прыжок в воздухе. Красная вспышка: не хватило
function Hud:stamina(g)
	local player = self.weapon.player
	local parts = player:max_stamina()
	local denied = min(player.stamina_denied * 4, 1)
	local gap, x, y, height = 4, self:health_left(g), g.h - 88, 12
	local width = (220 - gap * (parts - 1)) / parts
	for i = 1, parts do
		local fill = math.clamp(player.stamina - (i - 1), 0, 1)
		local at = x + (i - 1) * (width + gap)
		g:rect(at, y, width, height, BLACK:Lerp(C(0.8, 0.08, 0.05), denied), 0.6)
		if fill > 0 then
			-- полное деление яркое, восстанавливающееся тусклее
			g:rect(at, y, width * fill, height, if fill >= 0.999 then C(1.0, 0.82, 0.2) else C(0.6, 0.5, 0.2))
		end
		g:frame(at, y, width, height, WHITE:Lerp(C(1.0, 0.2, 0.1), denied), 0.75, 1.5)
	end
	-- подкат перезаряжается: полоска заполняется, потом пропадает
	local wait = player:slide_wait()
	if wait > 0 and not player.sliding then
		g:rect(x, y - 10, 220, 5, BLACK, 0.55)
		g:rect(x, y - 10, 220 * (1 - wait), 5, C(0.45, 0.8, 1.0), 0.9)
		g:text(x + 226, y - 3, "SLIDE", 12, C(0.6, 0.85, 1.0), 0.9, "left", 60, 3)
	end
end

-- то, что на телефоне нажимается пальцем прямо на экране
function Hud:zone(action: string, x: number, y: number, w: number, h: number)
	table.insert(self.zones, { action = action, x = x, y = y, w = w, h = h })
end

function Hud:fingers(): boolean
	return self.touch ~= nil and self.touch.on
end

function Hud:inventory(g)
	local weapon = self.weapon
	local left = (g.w - SLOT * 5 - GAP * 4) / 2
	for i = 1, 5 do
		local item = weapon.slots[i]
		local selected = i == weapon.slot
		local x = left + (i - 1) * (SLOT + GAP)
		local y = g.h - SLOT - (if selected then 26 else 18)
		if item and item.kind then
			self:zone("slot" .. i, x, y, SLOT, SLOT)
			g:rect(x, y, SLOT, SLOT, item.rarity:Lerp(BLACK, 0.55), 0.85)
			g:rect(x, y + SLOT - 6, SLOT, 6, item.rarity)
			icon(g, item.kind, x + SLOT / 2, y + SLOT / 2 - 2)
			if item.kind ~= "katana" then
				-- у тяжёлого важно, сколько осталось до конца жизни; у огнемёта это секунды
				local spec = weapon.specs[item.kind]
				local total = spec and spec.total
				local rounds = item.ammo + (if total then item.reserve else 0)
				local count = if total and spec.fire == "flame" then ("%.1fs"):format(rounds * spec.delay) else tostring(rounds)
				g:text(x + SLOT - 6, y + SLOT - 11, count, 17, if total and rounds == 0 then C(1, 0.4, 0.35) else WHITE, 1, "right", 60, 4)
			end
		else
			g:rect(x, y, SLOT, SLOT, BLACK, 0.35)
		end
		if selected then
			g:frame(x, y, SLOT, SLOT, WHITE, 1, 3)
		end
		g:text(x + 6, y + 17, tostring(i), 15, WHITE, 0.8, "left", 20)
	end
end

-- Приблуда справа от ячеек: клавиша, что стоит и перезарядка. Под прицелом метка,
-- если крюку есть за что зацепиться
function Hud:utility(g)
	local player = self.weapon.player
	local utility = player.utility
	local info = Utility.info()
	local x = (g.w + SLOT * 5 + GAP * 4) / 2 + 14
	local y = g.h - SLOT - 18
	local wait = if utility.cooldown > 0 then math.clamp(utility.cooldown / utility.total, 0, 1) else 0
	g:rect(x, y, SLOT, SLOT, BLACK, 0.45)
	g:rect(x, y + SLOT - 6, SLOT, 6, info.color, if wait > 0 then 0.3 else 1)
	self:zone("utility", x, y - 6, SLOT, SLOT + 12)
	if not self:fingers() then
		g:text(x + 6, y + 17, Config.key_name("utility"), 15, WHITE, 0.8, "left", 40)
	end
	g:text(x, y + SLOT / 2 + 8, info.tag, 16, if wait > 0 then C(0.6, 0.62, 0.68) else info.color, 1, "center", SLOT, 4)
	if utility.boost > 0 then
		g:rect(x, y - 9, SLOT * utility.boost / Utility.STIM_TIME, 5, info.color)
	end
	if wait > 0 then
		g:rect(x, y, SLOT, SLOT * wait, BLACK, 0.55)
		g:text(x, y + SLOT - 12, ("%.1f"):format(utility.cooldown), 15, WHITE, 1, "center", SLOT, 4)
	end
	if utility.deny > 0 then
		local word = if utility.cooldown > 0 then "NOT READY" else "NOTHING TO HOOK"
		centered(g, word, g.h / 2 + 62, 14, C(1.0, 0.45, 0.38), min(utility.deny * 3, 1))
	elseif Utility.equipped() == "grapple" and wait == 0 and not utility:holding() and utility:find_anchor() then
		g:circle(g.w / 2, g.h / 2 + 30, 3.5, info.color, 0.9)
	end
end

function Hud:ammo(g)
	local weapon = self.weapon
	local item = weapon.item
	local text = ("%d / %d"):format(item.ammo, item.mag_size)
	local spec = weapon.specs[item.kind]
	if spec and spec.total then
		-- в стволе / в запасе: запас кончился, значит до смерти всё
		local left = item.ammo + item.reserve
		text = if left == 0 then "EMPTY"
			elseif spec.fire == "flame" then ("%.1f s of fire"):format(left * spec.delay)
			else ("%d / %d"):format(item.ammo, item.reserve)
	end
	if weapon.reload_left > 0 then
		text = if item.kind == "shotgun" then ("Loading %d / %d"):format(item.ammo, item.mag_size) else "Reloading..."
	end
	if item.kind == "katana" then
		text = if weapon.dash_left > 0 then ("Dash in %.1f"):format(weapon.dash_left)
			elseif self:fingers() then "AIM: dash" else "RMB: dash"
	end
	if self:fingers() then
		if item.kind == "potion" then
			text = ("FIRE: drink, +%d shield"):format(Weapon.POTION_SHIELD)
		end
		g:text(g.w / 2, g.h - 112, text, if item.kind == "potion" then 17 else 24, WHITE, 1, "center", 320, 5)
		return
	end
	if item.kind == "potion" then
		g:text(g.w - 30, g.h - 88, ("LMB: drink, +%d shield"):format(Weapon.POTION_SHIELD), 15, C(0.85, 0.9, 1.0), 1, "right", 320, 5)
	end
	g:text(g.w - 30, g.h - 62, item.title, 18, item.rarity:Lerp(WHITE, 0.25), 1, "right", 320, 5)
	g:text(g.w - 30, g.h - 28, text, 30, WHITE, 1, "right", 320, 5)
end

function Hud:death(g)
	local player = self.weapon.player
	g:rect(0, 0, g.w, g.h, C(0.18, 0, 0), 0.42 * player.fall_amount)
	centered(g, "YOU DIED", g.h * 0.4, 54, C(1.0, 0.3, 0.25))
	centered(g, ("Respawn in %d"):format(max(ceil(player.dead_left), 1)), g.h * 0.4 + 40, 22, WHITE)
end

-- Вывеска «M MENU», как в других режимах Roblox
function Hud:menu_tag(g, top: number)
	local x, y = 24, top + 12
	self:zone("menu", x, y, 118, 40)
	if self:fingers() then
		g:rect(x, y, 118, 40, BLACK, 0.45)
		for i = 0, 2 do
			g:rect(x + 12, y + 12 + i * 7, 20, 3, WHITE)
		end
		g:text(x + 42, y + 27, "MENU", 19, WHITE, 1, "left", 76, 4)
		self:zone("board", x + 126, y, 86, 40)
		g:rect(x + 126, y, 86, 40, BLACK, 0.45)
		g:text(x + 126, y + 26, "SCORE", 16, WHITE, 1, "center", 86, 4)
		return
	end
	g:rect(x, y, 118, 36, BLACK, 0.45)
	g:rect(x + 6, y + 6, 24, 24, WHITE, 0.95)
	g:text(x + 6, y + 25, "M", 19, C(0.08, 0.07, 0.05), 1, "center", 24, 0)
	g:text(x + 40, y + 25, "MENU", 19, WHITE, 1, "left", 76, 4)
end

-- Строчка киллфида: кто, чем, в голову ли, и кого. mine: ты убил, died: убили тебя
function Hud:kill_line(killer: string, victim: string, gun: string?, head: boolean, mine: boolean, died: boolean,
	killer_level: number?, victim_level: number?)
	table.insert(self.kills, { killer = killer, victim = victim, gun = gun, head = head, mine = mine, died = died, left = KILL_SHOWN,
		killer_level = killer_level or 1, victim_level = victim_level or 1 })
	while #self.kills > 5 do
		table.remove(self.kills, 1)
	end
end

-- Ты убил: у прицела вспыхивает красный череп, как в Overwatch
function Hud:kill_confirm(victim: string, head: boolean)
	local now = os.clock()
	local count = if self.confirm and now - self.confirm.at < STREAK then self.confirm.count + 1 else 1
	self.confirm = { at = now, victim = victim, head = head, count = count }
end

local function text_width(text: string, size: number): number
	return (utf8.len(text) or #text) * size * 0.56
end

-- Уровень игрока цветом его звания
local function level_chip(g, x: number, y: number, level: number, alpha: number)
	local _, color = Meta.rank(level)
	g:rect(x, y, 22, 16, color, 0.9 * alpha)
	g:text(x, y + 13, tostring(level), 11, C(0.05, 0.05, 0.07), alpha, "center", 22, 0)
end

-- Киллфид справа вверху, как в Counter-Strike: тёмные плашки, твои обведены красным
function Hud:killfeed(g, delta: number, top: number)
	for i = #self.kills, 1, -1 do
		local line = self.kills[i]
		line.left -= delta
		if line.left <= 0 then
			table.remove(self.kills, i)
		end
	end
	local y = top + 14
	for _, line in self.kills do
		local alpha = math.min(line.left * 2, 1)
		local slide = max(line.left - (KILL_SHOWN - 0.15), 0) / 0.15 * 60
		local left_w, right_w = text_width(line.killer, 16), text_width(line.victim, 16)
		local icons = 52 + (if line.head then 24 else 0)
		local chip = 26 -- уровень перед каждым именем
		local width = 12 + chip * 2 + left_w + icons + right_w + 14
		local x = g.w - 20 - width + slide
		g:rect(x, y, width, 30, if line.died then C(0.32, 0.03, 0.03) else BLACK, 0.62 * alpha)
		if line.mine then
			g:frame(x, y, width, 30, C(0.95, 0.12, 0.08), alpha, 2)
		end
		local mine_name = C(1.0, 0.82, 0.3)
		level_chip(g, x + 8, y + 7, line.killer_level, alpha)
		g:text(x + 10 + chip, y + 21, line.killer, 16, if line.mine then mine_name else WHITE, alpha, "left", left_w + 20, 3)
		local at = x + 12 + chip + left_w + 28
		if line.gun and line.gun ~= "" then
			icon(g, line.gun, at, y + 15, 0.62, alpha)
		else
			skullIcon(g, at, y + 15, 0.8)
		end
		at += 28
		if line.head then
			-- значок выстрела в голову: мишень
			g:arc(at + 8, y + 15, 7, 0, TAU, 16, C(1.0, 0.55, 0.15), alpha, 2)
			g:circle(at + 8, y + 15, 2.5, C(1.0, 0.55, 0.15), alpha)
			at += 24
		end
		level_chip(g, at - 2, y + 7, line.victim_level, alpha)
		g:text(at + chip, y + 21, line.victim, 16, if line.died then mine_name else WHITE, alpha, "left", right_w + 20, 3)
		y += 36
	end
	-- кто вошёл и вышел: мелким под киллфидом
	for i = #self.lines, 1, -1 do
		local line = self.lines[i]
		line.left -= delta
		if line.left <= 0 then
			table.remove(self.lines, i)
		end
	end
	for _, line in self.lines do
		g:text(g.w - 24, y + 14, line.text, 14, if line.mine then C(1.0, 0.82, 0.3) else WHITE, math.min(line.left, 1), "right", 420, 4)
		y += 19
	end
end

-- Красный череп по клеткам: круглый купол, пустые глазницы и зубы
local SKULL = {
	"...#########...",
	".#############.",
	".#############.",
	"###############",
	"###..#####..###",
	"##....###....##",
	"##....###....##",
	"###..#####..###",
	"######...######",
	".#####.#.#####.",
	"...#########...",
	"...##.#.#.##...",
	"...##.#.#.##...",
}
local SKULL_RUNS = {}
for row, text in SKULL do
	local from = 1
	while true do
		local a, b = string.find(text, "#+", from)
		if not a then
			break
		end
		table.insert(SKULL_RUNS, { a - 1, row - 1, b - a + 1 })
		from = b + 1
	end
end

local function bigSkull(g, cx: number, cy: number, cell: number, alpha: number, flash: number)
	local x0, y0 = cx - #SKULL[1] * cell / 2, cy - #SKULL * cell / 2
	local edge = max(cell * 0.55, 1.5)
	for _, run in SKULL_RUNS do
		g:rect(x0 + run[1] * cell - edge, y0 + run[2] * cell - edge, run[3] * cell + edge * 2, cell + edge * 2, C(0.08, 0, 0), alpha)
	end
	local red = C(1.0, 0.14, 0.1):Lerp(WHITE, flash)
	for _, run in SKULL_RUNS do
		g:rect(x0 + run[1] * cell, y0 + run[2] * cell, run[3] * cell, cell + 0.5, red, alpha)
	end
end

function Hud:kill_skull(g)
	local confirm = self.confirm
	if not confirm then
		return
	end
	local t = os.clock() - confirm.at
	if t > CONFIRM_SHOWN then
		return
	end
	local alpha = math.clamp((CONFIRM_SHOWN - t) / 0.35, 0, 1)
	local cx, cy = g.w / 2, g.h / 2 + 76
	local pop = max(1 - t / 0.14, 0)
	-- расходящееся красное кольцо и искры в первый миг
	if t < 0.45 then
		g:arc(cx, cy, 20 + t * 170, 0, TAU, 40, C(1.0, 0.16, 0.1), (1 - t / 0.45) * 0.9, 5 * (1 - t / 0.45) + 1)
		skullSparks(g, cx, cy, 2.2, 1 - t / 0.45)
	end
	bigSkull(g, cx, cy, 3.6 * (1 + 1.3 * pop * pop), alpha, max(1 - t / 0.1, 0))
	-- серия: маленькие черепа по бокам за каждый следующий килл
	for i = 2, math.min(confirm.count, 5) do
		local side = if i % 2 == 0 then -1 else 1
		bigSkull(g, cx + side * (26 + 22 * floor(i / 2)), cy + 4, 1.4, alpha, 0)
	end
	local text_y = cy + 46
	g:text(0, text_y, "ELIMINATED  " .. confirm.victim, 20, C(1.0, 0.92, 0.9), alpha, "center", g.w, 7)
	local extra = if confirm.count >= 4 then "MULTI KILL" elseif confirm.count == 3 then "TRIPLE KILL" elseif confirm.count == 2 then "DOUBLE KILL" elseif confirm.head then "HEADSHOT" else ""
	if extra ~= "" then
		g:text(0, text_y + 22, extra, 17, C(1.0, 0.72, 0.2), alpha, "center", g.w, 6)
	end
end

-- Сколько киллов у тебя в этом матче
function Hud:my_kills(): number
	local online = self.ctx and self.ctx.online
	for _, row in online and online.scores or {} do
		if row[1] == online.me then
			return row[2]
		end
	end
	return 0
end

-- Кто лидирует по киллам (хотя бы один)
function Hud:leader(): (number?, number)
	local list = self.ctx and self.ctx.online.scores
	local first = list and list[1]
	if first and first[2] > 0 then
		return first[1], first[2]
	end
	return nil, 0
end

-- Счёт вверху по центру: лидер и твои киллы из тех, после которых матч кончается
function Hud:score(g, top: number)
	local leader, kills = self:leader()
	local goal = Rules.FINALE_KILLS
	local online = self.ctx and self.ctx.online
	if not leader then
		if online then
			centered(g, `FIRST TO {goal} KILLS`, top + 28, 14, WHITE, 0.6)
		end
		return
	end
	local mine = leader == online.me
	local name = if mine then "YOU LEAD" else "TOP: " .. (online.names[leader] or "?")
	local cx = g.w / 2
	self:zone("board", cx - 130, top + 10, 260, 30)
	g:rect(cx - 130, top + 10, 260, 30, BLACK, 0.5)
	g:text(cx - 118, top + 31, name, 16, if mine then C(1.0, 0.82, 0.3) else C(1.0, 0.5, 0.42), 1, "left", 180, 3)
	g:text(cx + 118, top + 31, if mine then `{kills} / {goal}` else `{kills}  :  {self:my_kills()}`, 17, WHITE, 1,
		"right", 90, 3)
	g:rect(cx - 130, top + 38, 260 * math.clamp(kills / goal, 0, 1), 2, C(1.0, 0.16, 0.1))
	-- последние убийства перед концом видят все: лидера пора останавливать
	local left = goal - kills
	if left > 0 and left <= 5 then
		local pulse = 0.65 + 0.35 * sin(os.clock() * 7)
		centered(g, if mine then `{left} MORE AND THE MATCH IS YOURS`
			else `STOP {string.upper(online.names[leader] or "THE LEADER")}: {left} KILLS LEFT`, top + 62, 17,
			C(1.0, 0.28, 0.2), pulse)
	end
end

-- Прогрессия ---------------------------------------------------------------

-- «+50 ELIMINATION» сбоку от прицела
function Hud:gain(amount: number, label: string)
	local first = self.gains[#self.gains]
	if first and first.label == label and first.left > 1.3 then
		first.amount += amount
		first.left = 1.9
		return
	end
	table.insert(self.gains, { amount = amount, label = label, left = 1.9 })
	while #self.gains > 5 do
		table.remove(self.gains, 1)
	end
end

function Hud:toast(text: string, kind: string?)
	table.insert(self.toasts, { text = text, kind = kind, left = 3.2 })
	while #self.toasts > 3 do
		table.remove(self.toasts, 1)
	end
end

function Hud:levelup(level: number, skulls: number, given)
	local names = {}
	for _, key in given or {} do
		local letter, index = string.match(key, "^([cg])(%d+)$")
		local list = if letter == "c" then Skins.CHARACTERS else Skins.GUNS
		local look = list[tonumber(index) or 0]
		if look then
			table.insert(names, look.name)
		end
	end
	self.banner = { level = level, skulls = skulls, skins = table.concat(names, ", "), left = 3.5 }
end

function Hud:gain_popups(g, delta: number, hidden: boolean?)
	local x, y = g.w / 2 + 96, g.h / 2 - 4
	for i = #self.gains, 1, -1 do
		local line = self.gains[i]
		line.left -= delta
		if line.left <= 0 then
			table.remove(self.gains, i)
		end
	end
	if hidden then
		return
	end
	for _, line in self.gains do
		local alpha = math.min(line.left * 2.5, 1)
		local pop = max(line.left - 1.75, 0) / 0.15
		g:text(x, y, `+{line.amount} XP`, 17 + floor(6 * pop), C(1.0, 0.82, 0.25), alpha, "left", 110, 6)
		g:text(x + 74, y, line.label, 13, WHITE, alpha, "left", 220, 5)
		y += 22
	end
end

function Hud:announcements(g, delta: number, top: number)
	local y = top + 52
	local waiting = self.banner ~= nil
	for i = #self.toasts, 1, -1 do
		if waiting then
			break
		end
		local line = self.toasts[i]
		line.left -= delta
		if line.left <= 0 then
			table.remove(self.toasts, i)
		end
	end
	for _, line in self.toasts do
		if waiting then
			break
		end
		local alpha = math.min(line.left * 3, 1)
		local w = text_width(line.text, 16) + 34
		g:rect(g.w / 2 - w / 2, y, w, 28, C(0.05, 0.07, 0.11), 0.85 * alpha)
		g:rect(g.w / 2 - w / 2, y, 4, 28, C(1.0, 0.74, 0.16), alpha)
		centered(g, line.text, y + 20, 16, WHITE, alpha)
		y += 32
	end
	local banner = self.banner
	if not banner then
		return
	end
	banner.left -= delta
	if banner.left <= 0 then
		self.banner = nil
		return
	end
	local alpha = math.min(banner.left * 2, 1)
	local pop = max(banner.left - 3.3, 0) / 0.2
	local mid = top + 96
	local rank, color = Meta.rank(banner.level)
	g:rect(g.w / 2 - 190, mid - 44, 380, 92, BLACK, 0.55 * alpha)
	g:rect(g.w / 2 - 190, mid - 44, 380, 4, color, alpha)
	centered(g, `LEVEL {banner.level}`, mid + 2, 38 + floor(14 * pop), color, alpha)
	centered(g, `{rank}   +{banner.skulls} skulls`, mid + 24, 15, WHITE, alpha)
	if banner.skins ~= "" then
		centered(g, "UNLOCKED: " .. banner.skins, mid + 42, 14, C(1.0, 0.82, 0.3), alpha)
	end
end

-- Тонкая полоса опыта под ячейками оружия
function Hud:experience(g)
	local online = self.ctx and self.ctx.online
	local meta = online and online.meta
	if not meta then
		return
	end
	local level, into, need = Meta.level(meta.xp)
	local _, color = Meta.rank(level)
	local w = SLOT * 5 + GAP * 4
	local x, y = (g.w - w) / 2, g.h - 12
	g:rect(x, y, w, 5, BLACK, 0.6)
	g:rect(x, y, w * math.clamp(into / need, 0, 1), 5, color)
	g:text(x - 8, y + 6, `LVL {level}`, 14, color, 1, "right", 90, 4)
	g:text(x + w + 8, y + 6, `{into} / {need}`, 11, C(0.8, 0.82, 0.9), 0.9, "left", 100, 3)
	if (meta.friends or 0) > 0 then
		local bonus = floor(Meta.FRIEND_BONUS * 100 * min(meta.friends, Meta.FRIEND_MAX))
		g:text(x - 8, y - 10, `FRIENDS +{bonus}% XP`, 11, C(0.45, 0.9, 1.0), 1, "right", 140, 3)
	end
end

-- Таблица сервера на Tab
function Hud:scoreboard(g)
	local online = self.ctx and self.ctx.online
	if not online then
		return
	end
	local rows = online.scores or {}
	local w = 520
	local h = 74 + max(#rows, 1) * 30
	local x, y = (g.w - w) / 2, max((g.h - h) / 2 - 40, 70)
	g:rect(x, y, w, h, C(0.04, 0.05, 0.08), 0.92)
	g:rect(x, y, w, 4, C(1.0, 0.74, 0.16))
	g:text(x + 18, y + 32, "SKULL DM", 22, WHITE, 1, "left", 200, 4)
	g:text(x + w - 18, y + 32, `{#rows} playing`, 13, C(0.64, 0.68, 0.76), 1, "right", 140)
	g:text(x + 70, y + 56, "PLAYER", 12, C(0.64, 0.68, 0.76), 1, "left", 100)
	g:text(x + 390, y + 56, "KILLS", 12, C(0.64, 0.68, 0.76), 1, "center", 60)
	g:text(x + 450, y + 56, "DEATHS", 12, C(0.64, 0.68, 0.76), 1, "center", 60)
	local at = y + 66
	for place, row in rows do
		local mine = row[1] == online.me
		if mine then
			g:rect(x + 8, at, w - 16, 28, C(1.0, 0.74, 0.16), 0.2)
		end
		g:text(x + 18, at + 20, tostring(place), 14, C(0.64, 0.68, 0.76), 1, "left", 30)
		level_chip(g, x + 40, at + 6, online.levels[row[1]] or 1, 1)
		local name = if mine then "You" else (online.names[row[1]] or "?")
		g:text(x + 70, at + 20, name, 16, if mine then C(1.0, 0.82, 0.3) else WHITE, 1, "left", 300, 3)
		g:text(x + 390, at + 20, tostring(row[2]), 16, WHITE, 1, "center", 60)
		g:text(x + 450, at + 20, tostring(row[3] or 0), 16, C(0.75, 0.78, 0.85), 1, "center", 60)
		at += 30
	end
end

function Hud:draw(delta: number, camera: Camera)
	local g = self.canvas
	if self.hidden then
		return
	end
	g:begin(camera.ViewportSize)
	self.cross:begin(camera.ViewportSize)
	table.clear(self.zones)
	-- идёт финал: на экране только кино
	if self.finale and self.finale.active then
		self.finale:draw(g)
		g:finish()
		self.cross:finish()
		return
	end
	local player = self.weapon.player
	local top = GuiService:GetGuiInset().Y / g.k
	-- ослепление: белое поверх мира, а сам интерфейс поверх белого
	if self.flash then
		if player.dead then
			self.flash:recover()
		end
		local white = self.flash:white()
		if white > 0 then
			g:rect(0, 0, g.w, g.h, C(1, 1, 0.98), white)
		end
	end
	local boost = player.utility.boost
	if boost > 0 and not player.dead then
		vignette(g, C(0.65, 0.2, 1.0), 0.45 * min(boost * 3, 1), 130)
	end
	-- миг укола
	local flashed = player.utility.flashed
	if flashed > 0 and not player.dead then
		g:rect(0, 0, g.w, g.h, C(0.72, 0.25, 1.0), 0.32 * flashed * flashed)
	end
	self:scope(g)
	self:hurt(g, camera)
	if player.dead then
		self:death(g)
		if player.perks.total > 0 and not Perks.KEEP_AFTER_DEATH then
			centered(g, "Your upgrades are lost. Your skulls are safe", g.h * 0.4 + 72, 18, C(1.0, 0.6, 0.55))
		end
		self:health(g)
		self:inventory(g)
	else
		self:crosshair(g, camera, delta)
		if player.utility:busy() and Input.fire() then
			centered(g, if player.utility:holding() then "NO SHOOTING ON THE HOOK" else "NO SHOOTING WHILE STIMMED",
				g.h / 2 + 62, 14, C(1.0, 0.45, 0.38))
		end
		self:potion_status(g)
		self:rewards(g)
		self:collected(g, top + 52)
		-- под открытым меню карточки перков только мешаются
		if not self.covered then
			self:offer(g, top)
		end
		self:health(g)
		self:inventory(g)
		self:utility(g)
		self:ammo(g)
	end
	self:experience(g)
	if self.weapon.view_hint > 0 then
		centered(g, if Config.values.aim_view == 1 then "AIM: FIRST PERSON" else "AIM: THIRD PERSON", g.h - 160, 18,
			C(1.0, 0.82, 0.3), min(self.weapon.view_hint * 2, 1))
	elseif not player.dead and self.weapon.ads_k > 0.6 and not self:fingers() then
		-- подсказка, пока целишься: чем переключается вид
		centered(g, `[{Config.key_name("aim_view")}]  1st / 3rd person`, g.h - 160, 14, WHITE, 0.55)
	end
	self:menu_tag(g, top)
	if self:fingers() and not player.dead and not self.covered then
		self.touch:draw(g)
	end
	if not player.dead then
		self:kill_skull(g)
	end
	self:score(g, top)
	self:killfeed(g, delta, top)
	local board = self.board or Input.scores()
	self:gain_popups(g, delta, board)
	self:announcements(g, delta, top)
	if board then
		self:scoreboard(g)
	end
	if Config.values.show_fps then
		self.fps += (1 / max(delta, 1e-4) - self.fps) * min(delta * 4, 1)
		g:text(156, top + 36, ("%d FPS"):format(floor(self.fps + 0.5)), 14, WHITE, 0.9, "left", 120, 4)
	end
	if self.note_left > 0 then
		self.note_left -= delta
		centered(g, self.note, g.h - 130, 18, WHITE, min(self.note_left * 2, 1))
	end
	g:finish()
	self.cross:finish()
end

return Hud
