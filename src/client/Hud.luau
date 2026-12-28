-- Прицел, инвентарь, щит и здоровье, патроны, карточки усилений (hud.gd)
local GuiService = game:GetService("GuiService")

local Mathx = require(script.Parent.Mathx)
local Theme = require(script.Parent.Theme)
local Config = require(script.Parent.Config)
local Input = require(script.Parent.Input)
local Utility = require(script.Parent.Utility)
local Perks = require(script.Parent.Perks)
local Canvas = require(script.Parent.Canvas)
local Weapon = require(script.Parent.Weapon)
local Meta = require(script.Parent.Meta)
local Rules = require(script.Parent.Rules)
local Skins = require(script.Parent.Skins)
local Previews = require(script.Parent.Previews)
local Arsenal = require(script.Parent.Arsenal)

local C = Color3.new
local S = Mathx.S
local PI, TAU = math.pi, math.pi * 2
local floor, ceil, max, min, sin, tan, rad = math.floor, math.ceil, math.max, math.min, math.sin, math.tan, math.rad

local VITAL_W, VITAL_H = 236, 88
local LOW_HP = 35
local SLOT = 76
local GAP = 8
local CARD_W, CARD_H = 202, 108
local PERK_KEYS = { "perk1", "perk2", "perk3" }
local CARD_TIME = 7 -- потом карточки сворачиваются, чтобы не мешать драться
local FEED_ROWS = 5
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
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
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
function Hud:start_round()
	if not self.goalUntil then self.goalUntil = os.clock() + 3 end
	self.lastSlot, self.creditUntil = nil, nil
end

function Hud:credit(amount)
	local now = os.clock()
	self.creditValue = amount + (if now < (self.creditUntil or 0) then self.creditValue else 0)
	self.creditUntil = now + 1.65
end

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
	g:text(0, y, text, size, color, alpha, "center", g.w, 2)
end

local function vignette(g, color: Color3, alpha: number, depth: number)
	g:edge("top", depth, color, alpha)
	g:edge("bottom", depth, color, alpha)
	g:edge("left", depth, color, alpha)
	g:edge("right", depth, color, alpha)
end

-- Значок черепа из квадратиков
local function skullIcon(g, x: number, y: number, k: number)
	local red = Theme.Text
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

-- Один вид на слот. Weapon:set_mods заменяет таблицу при смене обвесов.
-- Строки киллфида получают свой слот по кругу, даже если сдвинулись вверх.
local function gear(g, pool, kind, mods, x, y, w, h, fade)
	local item = g:rect(x, y, w, h, WHITE, 0, pool)
	local silhouette = fade ~= nil
	local skin = if silhouette then 1 else Config.values.gun_skin
	if item.kind ~= kind or item.mods ~= mods or item.skin ~= skin then
		if item.view then
			item.view:Destroy()
		end
		local view = Previews.icon(kind, mods, w / h, silhouette)
		view.Size = UDim2.fromScale(1, 1)
		view.Parent = item.object
		item.view, item.kind, item.mods, item.skin = view, kind, mods, skin
	end
	if silhouette then
		item.view.ImageTransparency = 1 - fade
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

-- Знак над прицелом означает укрытие, ромб на поверхности — точку удара.
-- Оставляем центр чистым, чтобы не путать предупреждение с подтверждением попадания.
local function obstruction(c, camera, point, staminaY)
	local red = Theme.Critical
	local p = camera:WorldToViewportPoint(point * S)
	local x = (p.X - camera.ViewportSize.X / 2) / c.k
	local y = (p.Y - camera.ViewportSize.Y / 2) / c.k
	local mark = -max(38, staminaY - 5)
	c:circle(0, mark, 11, Theme.Navy, 0.9)
	c:circle(0, mark, 9, red)
	c:circle(0, mark, 6, Theme.Navy)
	c:line(-5, mark + 5, 5, mark - 5, red, 1, 3)
	if p.Z <= 0 or math.abs(x) > c.w / 2 - 12 or math.abs(y) > c.h / 2 - 12 then return end
	if x * x + y * y < 24^2 or x * x + (y - mark)^2 < 22^2 then return end
	if math.abs(x) < 103 and math.abs(y - staminaY) < 24 then return end
	-- Сначала замыкаем весь контур, затем рисуем цвет поверх него.
	for pass = 1, 2 do
		local ink = if pass == 1 then Theme.Navy else red
		local width = if pass == 1 then 5 else 2.5
		local extra = width * 0.35
		for side = -1, 1, 2 do
			for edge = -1, 1, 2 do
				c:line(x + side * (8 + extra), y - edge * extra,
					x - side * extra, y + edge * (8 + extra), ink, 1, width)
			end
		end
	end
end

-- Прицел стоит намертво в центре экрана: не прыгает от стрельбы. От бедра расходится ровно
-- настолько, насколько могут разлететься пули
function Hud:crosshair(g, camera: Camera, delta: number)
	local weapon = self.weapon
	local player = weapon.player
	local c = self.cross
	if player.utility:holding() then return end
	if player.utility.state == "target" then
		local anchor = player.utility:find_anchor()
		if anchor then
			local x, y, front = project(g, camera, anchor)
			if front then
				g:circle(x, y, 5, Theme.Navy, 0.75)
				g:circle(x, y, 3.5, Theme.Highlight)
			end
		end
		return
	end
	local info = weapon.aim_info
	local blocked = info ~= nil and info.blocked and weapon.item.kind ~= "katana"
	local red = if blocked then Theme.Critical else Theme.Hot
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
		if first and not shotgun then
			-- от первого лица целятся самим оружием: тут только метка
			if optic == "reddot" then
				c:circle(0, 0, 2.4, red, 0.25)
				c:circle(0, 0, 1.3, red)
			elseif optic ~= "scope" then
				c:circle(0, 0, 2.6, BLACK, 0.8)
				c:circle(0, 0, 1.6, color)
			end
		elseif optic and not shotgun then
			-- в прицеле от третьего лица вместо перекрестия метка самого прицела
			if optic == "scope" then
				self.staminaY = 66
				c:arc(0, 0, 46, 0, TAU, 48, BLACK, 0.85, 7)
				c:rect(-44, -1, 30, 2, BLACK)
				c:rect(14, -1, 30, 2, BLACK)
				c:rect(-1, 14, 2, 30, BLACK)
				c:circle(0, 0, 2.5, red)
			else
				c:arc(0, 0, 9, 0, TAU, 32, red, 0.3, 1.5)
				c:circle(0, 0, 1.7, red)
			end
		elseif Config.values.cross_dynamic == false then
			self.staminaY = max(48, Config.values.cross_gap + Config.values.cross_size + 18)
			reticle(c, Config.values.cross_gap, color)
		elseif shotgun then
			-- круг показывает, куда разлетится дробь; меняется плавно
			local radius = tan(weapon:pellet_angle()) / tan(rad(camera.FieldOfView * 0.5)) * g.h * 0.5
			radius = max(radius, 10)
			self.ring = if self.ring == 0 then radius else self.ring + (radius - self.ring) * (1 - math.exp(-10 * delta))
			self.staminaY = max(48, min(self.ring + 16, 86))
			for i = 0, 3 do
				local from = i * PI / 2 + 0.35
				c:arc(0, 0, self.ring, from, from + PI / 2 - 0.7, 16, color, 1, 2)
			end
			c:circle(0, 0, 2, color)
		else
			local spread = tan(rad(weapon:hip_angle())) / tan(rad(camera.FieldOfView * 0.5)) * g.h * 0.5
			local want = Config.values.cross_gap * Mathx.lerp(1, 0.6, weapon.ads_k) + spread
			self.gap = if self.gap then self.gap + (want - self.gap) * (1 - math.exp(-20 * delta)) else want
			self.staminaY = math.clamp(self.gap + Config.values.cross_size + 18, 48, 86)
			reticle(c, floor(self.gap + 0.5), color)
		end
		if blocked then obstruction(c, camera, info.point, self.staminaY) end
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
		centered(g, "Drinking shield", self.feedbackY, 16, C(0.75, 0.92, 1.0))
	elseif weapon.full_hint > 0 and weapon.item.kind == "potion" and player.shield >= player:max_shield() then
		centered(g, "Shield is already full", self.feedbackY, 17, WHITE, min(weapon.full_hint * 2, 1))
	end
end

function Hud:rewards(g)
	local player = self.weapon.player
		-- щит минигана: сколько выдержит
	local held = self.weapon.item
	if held and held.kind == "minigun" then
		local k = math.clamp(player.guard / Rules.GUARD_HP, 0, 1)
		local gy, w = self.feedbackY + (if player.utility.deny > 0 or player.utility:busy() then 9 else -13), 120
		g:rect((g.w - w) / 2, gy, w, 6, C(0.05, 0.06, 0.08), 0.7)
		g:rect((g.w - w) / 2, gy, w * k, 6, C(0.3, 0.85, 1.0), if self.weapon:guarding() then 1 else 0.55)
		centered(g, if player.guard <= 0 then "SHIELD BROKEN" else `SHIELD {math.ceil(player.guard)}`, gy + 20, 12,
			if player.guard <= 0 then C(1.0, 0.45, 0.4) else C(0.7, 0.92, 1.0), 0.95)
	end
	-- События наград появляются у здоровья, вне зоны прицела.
	local note, alpha
	if player.perk_flash > 0 then
		note, alpha = Perks.info(player.perk_taken)[2], player.perk_flash
	elseif player.kill_flash > 0 then
		note, alpha = if player.kill_partly then "Partly restored" else "Health restored", player.kill_flash
	end
	if note then
		local x, a = self.vitalX + (VITAL_W - 128) / 2, min(alpha * 3, 1)
		local y = self.vitalY + (if self:fingers() then VITAL_H + 7 else -26)
		g:rect(x, y, 128, 19, Theme.Navy, 0.64 * a, "round")
		g:text(x, y + 14, note, 13, Theme.Highlight, a, "center", 128, 0, Theme.Bold, true)
	end
end

-- Подробности прогресса видны вместе с таблицей матча.
function Hud:collected(g, top: number)
	local player = self.weapon.player
	local perks = player.perks
	local online = self.ctx.online
	local profile = online.profile
	local x, y = 24, top + 50
	local count = 0
	for _, entry in Perks.LIST do
		if perks:level(entry[1]) > 0 then
			count += 1
		end
	end
	local step = min(19, (g.h - y - 215) / max(count, 1))
	g:rect(x, y, 224, 107 + step * count, Theme.Navy, 0.83, "tile")
	g:text(x + 15, y + 28, `{if profile then profile.skulls else 0} skulls`, 19, Theme.Gold)
	g:text(x + 15, y + 50, `{self:my_kills()} kills   ·   {player.looted} looted`, 14, WHITE)
	g:text(x + 15, y + 80, `Next perk   {perks.charge} / {perks:cost()}`, 14, Theme.Muted)
	y += 102
	for _, entry in Perks.LIST do
		local level = perks:level(entry[1])
		if level > 0 then
			g:circle(x + 19, y - 5, 3, Perks.color(entry[1]))
			g:text(x + 31, y, entry[2], 14, WHITE)
			g:text(x + 206, y, `×{level}`, 13, Theme.Muted, 1, "right", 35)
			y += step
		end
	end
end

-- Обе формы выбора начинаются под последней строкой счёта.
function Hud:offer(g, scoreBottom: number): (number, number)
	local perks = self.weapon.player.perks
	local count = #perks.offer
	if count == 0 then
		self.shown = ""
		return scoreBottom, g.w / 2 - 130
	end
	local signature = table.concat(perks.offer, ",") .. perks.total
	local now = os.clock()
	if self.shown ~= signature then
		self.shown, self.shown_at = signature, now
	end
	local age = now - self.shown_at
	local compact = age > CARD_TIME or scoreBottom + 10 + CARD_H > g.h / 2 - 16
	local alpha = 1 - (1 - min(age / 0.18, 1)) ^ 3
	local touch = self:fingers()
	local w = if compact then 170 else CARD_W
	local h = if compact then (if touch then 58 else 34) else CARD_H
	local gap = 8
	local left = (g.w - w * count - gap * (count - 1)) / 2
	-- На низком экране оставляем центр кадра открытым даже при предупреждении о финале.
	local limit = g.h / 2 - 16
	local top = scoreBottom + 10
	top += (1 - alpha) * math.clamp(limit - top - h, 0, 8)
	if not compact and scoreBottom + 10 + 8 + 30 + h <= limit then
		local cx = g.w / 2
		g:rect(cx - 72, top, 144, 24, Theme.Navy, 0.68 * alpha, "round")
		g:text(cx - 72, top + 17, "Choose a perk", 15, WHITE, alpha, "center", 144, 0, Theme.Display)
		top += 30
	end
	for i, id in perks.offer do
		local entry = Perks.info(id)
		local rarity = Perks.RARITY[entry[4]]
		local color = rarity.color:Lerp(WHITE, 0.38)
		local x = left + (i - 1) * (w + gap)
		local key = if touch then "TAP" else Config.key_name(PERK_KEYS[i])
		local keyW = if touch or #key > 1 then 36 else 24
		local middle = top + (if compact then h / 2 else 22)
		self:zone(PERK_KEYS[i], x, top, w, h)
		g:rect(x, top, w, h, Theme.Navy, 0.81 * alpha, "tile")
		g:rect(x + 11, middle - 11, keyW, 22, color, 0.2 * alpha, "round")
		g:text(x + 11, middle + 5, key, if keyW > 24 then 11 else 15, WHITE, alpha, "center", keyW, 0, Theme.Heavy)
		g:text(x + 20 + keyW, middle + 6, entry[2], if compact then 15 else 18, WHITE, alpha,
			"left", w - keyW - 26, 0, Theme.Heavy)
		if compact then
			continue
		end
		for line, words in perks:lines(id) do
			local downside = entry[4] == "killtacular" and line == 2
			g:text(x + 13, top + 53 + (line - 1) * 17, words, 14,
				if downside then Theme.Hot else Theme.Muted, alpha, "left", w - 24, 0, Theme.Body)
		end
		g:text(x + 13, top + 98, rarity.name, 11, color, alpha, "left", 106, 0, Theme.Bold)
		local nextLevel = perks:level(id) + 1
		g:text(x + w - 13, top + 98, `Lv. {nextLevel}/{entry[5]}`, 12, Theme.Muted, alpha, "right", 72)
	end
	return top + h, left
end

function Hud:hurt(g, camera: Camera)
	local player = self.weapon.player
	if player.hurt > 0 then
		local color = if player.hurt_hp then C(0.9, 0.04, 0.04) else C(0.15, 0.55, 1.0)
		vignette(g, color, 0.6 * player.hurt, min(g.w, g.h) * 0.24)
	end
	if not player.dead and player.hp <= LOW_HP then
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

-- Подписи и числа всегда на тёмном фоне, даже при пустой шкале.
local function meter(g, x, y, shield, value, limit, color)
	local cx, cy = x + 20, y + 18
	local amount = max(0, ceil(value))
	local low = not shield and value > 0 and value <= LOW_HP
	local icon = if amount == 0 and shield then Theme.Muted else color
	if shield then
		g:rect(cx - 5, cy - 10, 10, 2, icon)
		g:rect(cx - 9, cy - 8, 18, 10, icon)
		g:rect(cx - 7, cy + 2, 14, 3, icon)
		g:rect(cx - 5, cy + 5, 10, 2, icon)
		g:rect(cx - 2, cy + 7, 4, 2, icon)
		g:rect(cx, cy - 6, 7, 7, Theme.Navy, 0.3)
		g:rect(cx, cy + 1, 5, 3, Theme.Navy, 0.3)
	else
		g:rect(cx - 9, cy - 3, 18, 6, icon)
		g:rect(cx - 3, cy - 9, 6, 18, icon)
	end
	local label = if shield then "SHIELD" elseif low then "LOW HP" else "HP"
	g:text(x + 38, y + 18, label, 15, if low then Theme.Hot else Theme.Text, 1, "left", 82, 0, Theme.Bold)
	g:text(x + 176, y + 19, tostring(amount), 23, WHITE, 1, "right", 56, 0, Theme.Heavy)
	g:text(x + 181, y + 18, `/ {limit}`, 15, Theme.Muted, 1, "left", 52)
	local w, h = VITAL_W - 50, if shield then 8 else 11
	local fill = w * math.clamp(value / max(limit, 1), 0, 1)
	g:rect(x + 38, y + 24, w, h, Theme.Track, 1, "round")
	if fill > 0 then
		g:rect(x + 38, y + 24, max(2, fill), h, color, 1, "round")
	end
end

function Hud:health(g)
	local player = self.weapon.player
	local x, y = self.vitalX, self.vitalY
	g:rect(x, y, VITAL_W, VITAL_H, Theme.Navy, 0.91, "tile")
	local shield = Theme.Shield:Lerp(WHITE, 0.35 * math.clamp(player.shield_glow, 0, 1))
	meter(g, x, y + 5, true, player.shield, player:max_shield(), shield)
	meter(g, x, y + 44, false, player.hp, player:max_hp(), if player.hp <= LOW_HP then Theme.Critical else Theme.Health)
end

-- Один сегмент — один расход стамины. Восстановление читается по заполнению.
function Hud:stamina(c)
	local player = self.weapon.player
	local count = player:max_stamina()
	local denied = math.clamp(player.stamina_denied * 4, 0, 1)
	local wait = if player.sliding then 0 else player:slide_wait()
	local k = if self:fingers() then 1.22 else 1
	local y = self.staminaY
	local step = min(19, 110 / count) * k
	local left = -(step * count - 3 * k) / 2
	local idle = player.stamina >= count and wait == 0 and not player.sliding
	local alpha = if idle then 0.53 else 1
	local back = Theme.Navy:Lerp(Theme.Critical, denied)
	for i = 1, count do
		local x = left + (i - 1) * step
		local fill = math.clamp(player.stamina - (i - 1), 0, 1)
		c:rect(x, y - 4 * k, step - 3 * k, 8 * k, back, alpha * 0.88, "round")
		if fill > 0 then
			local tint = if fill >= 0.999 then Theme.Text else Theme.Highlight
			c:rect(x + k, y - 2.5 * k, (step - 5 * k) * fill, 5 * k, tint, alpha, "round")
		end
	end

	-- Силуэт подката. Красный только между концом подката и готовностью.
	local x = -left + 17 * k
	local tint = if wait > 0 then Theme.Critical elseif player.sliding then Theme.Shield else Theme.Muted
	local a = if wait > 0 or player.sliding then 1 else 0.58
	c:circle(x, y, 13 * k, Theme.Navy, 0.86 * a)
	c:circle(x - 6 * k, y - 5 * k, 2.6 * k, tint, a)
	c:line(x - 5 * k, y - 2 * k, x, y + 3 * k, tint, a, 3.5 * k)
	c:line(x - k, y + 3 * k, x + 8 * k, y + 2 * k, tint, a, 2 * k)
	c:line(x, y + 3 * k, x + 5 * k, y - 2 * k, tint, a, 2.5 * k)
	c:line(x + 5 * k, y - 2 * k, x + 8 * k, y + 3 * k, tint, a, 2.5 * k)
	c:rect(x - 8 * k, y + 5 * k, 16 * k, 2 * k, tint, a, "round")
	if wait > 0 then
		c:arc(x, y, 12 * k, -PI / 2, TAU * wait - PI / 2, 20, tint, 1, 2 * k)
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
	local touch = self:fingers()
	-- На телефоне это сами кнопки выбора, на ПК достаточно короткой подсказки.
	if not touch then
		if self.lastSlot ~= weapon.slot or self.lastItem ~= weapon.item or self.lastPickup ~= weapon.slots[5] then
			self.lastSlot, self.lastItem, self.lastPickup = weapon.slot, weapon.item, weapon.slots[5]
			self.slotUntil = os.clock() + 1.65
		end
		if os.clock() >= (self.slotUntil or 0) then
			return
		end
	end
	local count = if weapon.slots[5] then 5 else 4
	-- На сенсорном экране гаджет входит в общую ширину ряда.
	local slots = if touch then count + 1 else count
	local left = (g.w - SLOT * slots - GAP * (slots - 1)) / 2
	for i = 1, 5 do
		local item = weapon.slots[i]
		if not item or not item.kind then
			continue
		end
		local selected = i == weapon.slot and weapon.player.utility.state ~= "target" and not weapon.player.utility:holding()
		local x = left + (i - 1) * (SLOT + GAP)
		local y = g.h - SLOT - 18
		self:zone("slot" .. i, x, y, SLOT, SLOT)
		g:slot(x, y, SLOT, selected, item.rarity or Theme.Accent)
		gear(g, "gear" .. i, item.kind, weapon.mods[item.kind], x + 3, y + 17, SLOT - 6, 38)
		g:text(x + 8, y + 16, tostring(i), 13, if selected then WHITE else Theme.Muted, 1, "left", 22)
		if item.kind ~= "katana" then
			local spec = weapon.specs[item.kind]
			local total = spec and spec.total
			local rounds = item.ammo + (if total then item.reserve else 0)
			local count = if total and spec.fire == "flame" then ("%.1fs"):format(rounds * spec.delay) else tostring(rounds)
			g:text(x + SLOT - 9, y + SLOT - 8, count, 15, if rounds == 0 then Theme.Hot else WHITE, 1, "right", 60)
		end
	end
end

function Hud:utility(g)
	local utility = self.weapon.player.utility
	local info = Utility.info()
	local touch = self:fingers()
	local w, h = if touch then SLOT else 98, if touch then SLOT else 42
	local count = if self.weapon.slots[5] then 5 else 4
	local x = if touch then (g.w + (SLOT + GAP) * count - SLOT) / 2 else g.w - w - 22
	local y = if touch then g.h - SLOT - 18 else g.h - 142
	local wait = if utility.cooldown > 0 then math.clamp(utility.cooldown / utility.total, 0, 1) else 0
	g:rect(x, y, w, h, if utility.state == "target" then Theme.Panel:Lerp(Theme.Accent, 0.35) else Theme.Navy, 0.74, "tile")
	self:zone("utility", x, y - 6, w, h + 12)
	if touch then
		gear(g, "utilityTouch", Utility.equipped(), nil, x + 6, y + 8, w - 12, 42)
		g:text(x, y + h - 12, if wait > 0 then ("%.1f"):format(utility.cooldown) else info.tag,
			13, if wait > 0 then WHITE else Theme.Text, 1, "center", w)
	else
		gear(g, "utility", Utility.equipped(), nil, x + 6, y + 5, 48, 32)
		g:text(x + 53, y + 26, if wait > 0 then ("%.1f"):format(utility.cooldown) else Config.key_name("utility"),
			14, if wait > 0 then Theme.Gold else Theme.Text, 1, "center", 38, 0, Theme.Bold, true)
	end
	if utility.boost > 0 or wait > 0 then
		local fraction = if utility.boost > 0 then utility.boost / Utility.STIM_TIME else 1 - wait
		g:rect(x + 10, y + h - 5, (w - 20) * fraction, 3, Theme.Highlight, 1, "round")
	end
	if utility.deny > 0 then
		local word = if utility.cooldown > 0 then "NOT READY" else "NOTHING TO HOOK"
		centered(g, word, self.feedbackY, 14, C(1.0, 0.45, 0.38), min(utility.deny * 3, 1))
	elseif utility.state == "target" and not touch then
		g:text(x - 10, y + 26, "LMB  Launch", 14, WHITE, 1, "right", 115, 2)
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
			text = if item.ammo > 0 then `Fire to drink   +{Weapon.POTION_SHIELD} shield` else "No potions"
		end
		g:rect(g.w / 2 - 132, g.h - 140, 264, 34, Theme.Navy, 0.65, "round")
		g:text(g.w / 2 - 132, g.h - 116, text, if item.kind == "potion" then 17 else 21, WHITE, 1, "center", 264, 0, Theme.Display)
		return
	end
	local x, y = g.w - 252, g.h - 92
	g:rect(x, y, 230, 70, Theme.Navy, 0.76, "ammo")
	gear(g, "equipped", item.kind, weapon.mods[item.kind], x + 6, y + 3, 134, 64)
	if item.kind == "potion" and item.ammo > 0 then
		g:text(x + 134, y + 30, `Drink  ×{item.ammo}`, 16, WHITE, 1, "center", 88)
		g:text(x + 134, y + 52, `LMB  +{Weapon.POTION_SHIELD}`, 15, Theme.Shield, 1, "center", 88)
	elseif item.kind == "katana" or weapon.reload_left > 0 or text == "EMPTY" or (spec and spec.fire == "flame") then
		local state = if weapon.reload_left > 0 then (if item.kind == "shotgun" then `Load {item.ammo}/{item.mag_size}` else "Reload")
			elseif item.kind == "katana" and weapon.dash_left <= 0 then "RMB dash"
			elseif spec and spec.fire == "flame" and text ~= "EMPTY" then ("%.1f s"):format((item.ammo + item.reserve) * spec.delay)
			else text
		g:text(x + 134, y + 40, state, 14, if text == "EMPTY" then Theme.Hot else WHITE, 1, "center", 92)
	else
		local capacity = if spec and spec.total then item.reserve else item.mag_size
		g:text(x + 134, y + 37, tostring(item.ammo), 32, if item.ammo == 0 then Theme.Hot else WHITE, 1, "center", 88, 0, Theme.Display)
		g:text(x + 134, y + 57, if item.kind == "potion" then "Empty" else "/ " .. capacity, 15, Theme.Gold, 1, "center", 88)
	end
end

function Hud:death(g)
	local player = self.weapon.player
	g:rect(0, 0, g.w, g.h, C(0.18, 0, 0), 0.42 * player.fall_amount)
	centered(g, "YOU DIED", g.h * 0.4, 54, Theme.Hot)
	centered(g, ("Respawn in %d"):format(max(ceil(player.dead_left), 1)), g.h * 0.4 + 40, 22, WHITE)
end

-- Вывеска «M MENU», как в других режимах Roblox
function Hud:menu_tag(g, top: number)
	local touch = self:fingers()
	local w = if touch then 108 else 86
	local h = if touch then 56 else 34
	local x = if touch then g.w - w - 18 else self.vitalX + VITAL_W + 12
	local y = if touch then top + 12 else g.h - 54
	self:zone("menu", x, y, w, h)
	g:rect(x, y, w, h, Theme.Navy, 0.59, "round")
	g:text(x, y + h / 2 + 5, if touch then "Menu" else "M   Menu", if touch then 19 else 14, WHITE, 1, "center", w)
	if touch then
		self:zone("board", x - 116, y, w, h)
		g:rect(x - 116, y, w, h, Theme.Navy, 0.59, "round")
		g:text(x - 116, y + h / 2 + 5, "Score", 19, WHITE, 1, "center", w)
	end
end

-- Строчка киллфида: кто, чем, в голову ли, и кого. mine: ты убил, died: убили тебя
function Hud:kill_line(killer: string, victim: string, gun: string?, head: boolean, mine: boolean, died: boolean,
	killer_level: number?, victim_level: number?)
	self.feedSlot = (self.feedSlot or 0) % FEED_ROWS + 1
	table.insert(self.kills, { pool = "kill" .. self.feedSlot, killer = killer, victim = victim, gun = gun, head = head, mine = mine, died = died, left = KILL_SHOWN,
		killer_level = killer_level or 1, victim_level = victim_level or 1 })
	while #self.kills > FEED_ROWS do
		table.remove(self.kills, 1)
	end
end

-- Серия убийств, включая выстрелы в голову.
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
	g:rect(x, y, 22, 16, color, 0.9 * alpha, "round")
	g:text(x, y + 13, tostring(level), 11, C(0.05, 0.05, 0.07), alpha, "center", 22, 0)
end

-- Лента у левого края, с запасом места под выбор перков.
function Hud:killfeed(g, delta: number, top: number, sideWidth: number, hidden: boolean?)
	for i = #self.kills, 1, -1 do
		local line = self.kills[i]
		line.left -= delta
		if line.left <= 0 then
			table.remove(self.kills, i)
		end
	end
	for i = #self.lines, 1, -1 do
		local line = self.lines[i]
		line.left -= delta
		if line.left <= 0 then
			table.remove(self.lines, i)
		end
	end
	if hidden then return end
	local touch = self:fingers()
	local y = if touch then self.vitalY + VITAL_H + 32 else top + 14
	local bottom = if touch then g.h - 366 else g.h
	local rows = max(0, floor((bottom - y) / 36))
	for i, line in self.kills do
		if i <= #self.kills - rows then continue end
		local alpha = math.min(line.left * 2, 1)
		local slide = max(line.left - (KILL_SHOWN - 0.15), 0) / 0.15 * 60
		local icons = 56 + (if line.head then 24 else 0)
		local fixed = 12 + icons + 26
		local room = math.max(80, sideWidth - fixed - 30)
		local left_w = min(text_width(line.killer, 15) + 10, room / 2)
		local right_w = min(text_width(line.victim, 15) + 10, room - left_w)
		local width = fixed + left_w + right_w
		local x = 20 - slide
		g:rect(x, y, width, 30, Theme.Navy, 0.73 * alpha, "feed")
		g:text(x + 12, y + 20, line.killer, 15, if line.mine then Theme.Highlight else WHITE, alpha,
			"left", left_w, 0, Theme.Bold, true)
		local at = x + 12 + left_w + 28
		if line.gun and Arsenal.GUNS[line.gun] then
			gear(g, line.pool, line.gun, nil, at - 24, y + 3, 48, 24, alpha)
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
		g:text(at, y + 20, line.victim, 15, if line.died then Theme.Hot else WHITE, alpha, "left", right_w, 0, Theme.Bold, true)
		y += 36
	end
	for i, line in self.lines do
		if (#self.lines - i + 1) * 19 > bottom - y then continue end
		g:text(28, y + 14, line.text, 13, if line.mine then Theme.Highlight else WHITE, math.min(line.left, 1), "left", min(sideWidth - 38, 420), 2, Theme.Body, true)
		y += 19
	end
end

function Hud:elimination(g)
	local confirm = self.confirm
	if not confirm then return end
	local left = CONFIRM_SHOWN - (os.clock() - confirm.at)
	if left <= 0 then return end
	local alpha = min(left / 0.35, 1)
	local label = if confirm.count > 1 then `Streak ×{confirm.count}` elseif confirm.head then "Headshot" else "Eliminated"
	local x, y = g.w / 2 - 132, g.h - (if self:fingers() then 175 else 138)
	g:rect(x, y, 264, 28, Theme.Navy, 0.7 * alpha, "round")
	g:text(x + 6, y + 19, label, 14, Theme.Gold, alpha, "center", 94)
	g:text(x + 102, y + 19, confirm.victim, 14, WHITE, alpha, "left", 148, 0, Theme.Bold, true)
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
function Hud:score(g, top: number): number
	local leader, kills = self:leader()
	local goal = Rules.FINALE_KILLS
	local online = self.ctx and self.ctx.online
	local remaining = (self.goalUntil or 0) - os.clock()
	if remaining > 0 then
		local alpha = min(remaining * 4, 1)
		g:rect(g.w / 2 - 88, top + 10, 176, 28, Theme.Navy, 0.66 * alpha, "round")
		g:text(g.w / 2 - 88, top + 29, `First to {goal} kills`, 14, Theme.Text, alpha, "center", 176, 0, Theme.Heavy)
		return top + 38
	end
	if not leader then return top end
	local mine = leader == online.me
	local name = if mine then "You lead" else `{kills}  ·  ` .. (online.names[leader] or "?")
	local cx = g.w / 2
	self:zone("board", cx - 130, top + 10, 260, 30)
	g:rect(cx - 130, top + 10, 260, 30, Theme.Navy, 0.68, "round")
	g:text(cx - 118, top + 31, name, 16, if mine then Theme.Highlight else Theme.Text, 1, "left", 154, 0, Theme.Bold, true)
	g:text(cx + 118, top + 31, if mine then `{kills} / {goal}` else `You  {self:my_kills()}`, 17, WHITE, 1,
		"right", 90, 0)
	-- последние убийства перед концом видят все: лидера пора останавливать
	local left = goal - kills
	if left > 0 and left <= 5 then
		local pulse = 0.65 + 0.35 * sin(os.clock() * 7)
		centered(g, if mine then `{left} MORE AND THE MATCH IS YOURS`
			else `STOP {string.upper(online.names[leader] or "THE LEADER")}: {left} KILLS LEFT`, top + 62, 17,
			C(1.0, 0.28, 0.2), pulse)
		return top + 70
	end
	return top + 40
end

-- Прогрессия ---------------------------------------------------------------

-- Опыт за последние действия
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

function Hud:credit_popup(g)
	local left = (self.creditUntil or 0) - os.clock()
	if left <= 0 then return end
	local a = min(1, left * 3)
	local x, y = self.vitalX, self.vitalY - 66
	if self:fingers() then x, y = g.w - 135, self.vitalY + 68 end
	y += 6 * max(0, left - 1.5) / 0.15
	g:rect(x, y, 117, 24, Theme.Navy, 0.75 * a, "round")
	for _, pixel in Theme.Skull do
		g:rect(x + 14 + pixel[1] * 0.75, y + 12 + pixel[2] * 0.75,
			pixel[3] * 0.75, pixel[4] * 0.75, pixel[5], a)
	end
	g:text(x + 29, y + 18, "+" .. self.creditValue, 16, Theme.Gold, a, "left", 82)
end

function Hud:gain_popups(g, delta: number, hidden: boolean?)
	local x, y = self.vitalX, self.vitalY - (if (self.creditUntil or 0) > os.clock() then 93 else 65)
	if self:fingers() then x, y = g.w - 230, self.vitalY + 104 end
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
	local line = self.gains[#self.gains]
	if line then
		local alpha = min(line.left * 2.5, 1)
		g:rect(x, y, 212, 22, Theme.Navy, 0.64 * alpha, "round")
		g:text(x + 10, y + 16, `+{line.amount} XP`, 13, Theme.Gold, alpha, "left", 78)
		g:text(x + 88, y + 16, line.label, 12, WHITE, alpha, "left", 114, 0, Theme.Body, true)
	end
end

function Hud:announcements(g, delta: number, top: number)
	local y = top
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
		g:rect(g.w / 2 - w / 2, y, w, 28, Theme.Navy, 0.74 * alpha, "round")
		g:text(0, y + 20, line.text, 16, WHITE, alpha, "center", g.w)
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
	local mid = top + 44
	local rank, color = Meta.rank(banner.level)
	g:rect(g.w / 2 - 190, mid - 44, 380, 92, Theme.Navy, 0.82 * alpha, "tile")
	centered(g, `LEVEL {banner.level}`, mid + 2, 38 + floor(14 * pop), color, alpha)
	centered(g, `{rank}   +{banner.skulls} skulls`, mid + 24, 15, WHITE, alpha)
	if banner.skins ~= "" then
		centered(g, "UNLOCKED: " .. banner.skins, mid + 42, 14, Theme.Highlight, alpha)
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
	g:rect(x, y, w, h, Theme.Navy, 0.84, "tile")
	g:text(x + 18, y + 32, Theme.GameTitle, 22, WHITE, 1, "left", 200, 0, Theme.Display)
	g:text(x + w - 18, y + 32, `{#rows} playing`, 13, Theme.Muted, 1, "right", 140)
	g:text(x + 70, y + 56, "PLAYER", 12, Theme.Muted, 1, "left", 100)
	g:text(x + 390, y + 56, "KILLS", 12, Theme.Muted, 1, "center", 60)
	g:text(x + 450, y + 56, "DEATHS", 12, Theme.Muted, 1, "center", 60)
	local at = y + 66
	for place, row in rows do
		local mine = row[1] == online.me
		if mine then
			g:rect(x + 8, at, w - 16, 28, Theme.Accent, 0.2, "round")
		end
		g:text(x + 18, at + 20, tostring(place), 14, Theme.Muted, 1, "left", 30)
		level_chip(g, x + 40, at + 6, online.levels[row[1]] or 1, 1)
		local name = if mine then "You" else (online.names[row[1]] or "?")
		g:text(x + 70, at + 20, name, 16, if mine then Theme.Highlight else WHITE, 1, "left", 300, 3)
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
	local board = self.board or Input.scores()
	local touch = self:fingers()
	self.vitalX = if touch then 16 else 22
	self.vitalY = if touch then top + 12 else g.h - VITAL_H - 20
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
	if player.utility.state ~= "target" and not player.utility:holding() then self:scope(g) end
	self:hurt(g, camera)
	if player.dead then
		self:death(g)
		if player.perks.total > 0 and not Perks.KEEP_AFTER_DEATH then
			centered(g, "Your upgrades are lost. Your skulls are safe", g.h * 0.4 + 72, 18, C(1.0, 0.6, 0.55))
		end
		if not (touch and board) then self:health(g) end
		self:inventory(g)
	else
		self.staminaY = 48
		self:crosshair(g, camera, delta)
		self.feedbackY = g.h / 2 + self.staminaY * self.cross.k / g.k + 36
		if not board and not self.covered then self:stamina(self.cross) end
		if player.utility.state ~= "target" and not player.utility:holding() and player.utility:busy() and Input.fire() then
			centered(g, "NO SHOOTING WHILE STIMMED",
				self.feedbackY, 14, C(1.0, 0.45, 0.38))
		end
		self:potion_status(g)
		if not board then
			self:rewards(g)
			self:credit_popup(g)
		end
		if not (touch and board) then self:health(g) end
		self:inventory(g)
		self:utility(g)
		self:ammo(g)
	end
	if self.weapon.view_hint > 0 then
		centered(g, if Config.values.aim_view == 1 then "AIM: FIRST PERSON" else "AIM: THIRD PERSON", g.h - 160, 18,
			Theme.Highlight, min(self.weapon.view_hint * 2, 1))
	end
	self:menu_tag(g, top)
	if self:fingers() and not player.dead and not self.covered then
		self.touch:draw(g)
	end
	local scoreBottom = self:score(g, top)
	local bottom, sideWidth = scoreBottom, g.w / 2 - 130
	if not player.dead and not self.covered and not board then
		bottom, sideWidth = self:offer(g, scoreBottom)
	end
	self:killfeed(g, delta, top, sideWidth, board)
	self:gain_popups(g, delta, board)
	if board then
		self:scoreboard(g)
		self:experience(g)
		if self.ctx and self.ctx.online then
			self:collected(g, top)
		end
	else
		if not player.dead and self.weapon.view_hint <= 0 and self.note_left <= 0 then
			self:elimination(g)
		end
		-- Уведомления ждут, если из-за перков им пришлось бы закрыть прицел.
		if bottom + 110 < g.h / 2 - 32 then
			self:announcements(g, delta, bottom + 10)
		end
	end
	if Config.values.show_fps then
		self.fps += (1 / max(delta, 1e-4) - self.fps) * min(delta * 4, 1)
		g:text(g.w - (if self:fingers() then 318 else 190), top + 32, ("%d FPS"):format(floor(self.fps + 0.5)), 14, WHITE, 0.9, "left", 120, 4)
	end
	if self.note_left > 0 then
		self.note_left -= delta
		centered(g, self.note, g.h - (if self:fingers() then 164 else 130), 18, WHITE, min(self.note_left * 2, 1))
	end
	g:finish()
	self.cross:finish()
end

return Hud
