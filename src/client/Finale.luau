local Theme=require(script.Parent.Theme)
-- Финал матча: кто-то набрал тридцать убийств. Все в матче видят одно и то же: победитель
-- поднимает красный череп, сжимает его в кулаке, наливается силой и бьёт кулаком в землю,
-- от удара разлетается весь город. Карта двигается только у себя на экране и потом
-- встаёт на место, поэтому сервер и физика об этом не знают
local Mathx = require(script.Parent.Mathx)
local Config = require(script.Parent.Config)
local Node = require(script.Parent.Node)
local Stickman = require(script.Parent.Stickman)
local Skins = require(script.Parent.Skins)
local Skulls = require(script.Parent.Skulls)
local Rules = require(script.Parent.Rules)
local Audio = require(script.Parent.Audio)
local Sounds = require(script.Parent.Sounds)
local Fx = require(script.Parent.Fx)

local S = Mathx.S
local V = Vector3.new
local C = Color3.new
local sin, cos, min, max, floor, ceil, sqrt, clamp = math.sin, math.cos, math.min, math.max, math.floor,
	math.ceil, math.sqrt, math.clamp
local PI, TAU = math.pi, math.pi * 2
local lerp, smoothstep = Mathx.lerp, Mathx.smoothstep
local rand = Mathx.randf_range
local rotX, rotY = Mathx.rotX, Mathx.rotY

local RED = Skulls.RED
local DARK = C(0.28, 0.0, 0.01)
local HOT = C(1.0, 0.45, 0.2)

-- по секундам катсцены
local T = { hold = 1.5, squeeze = 2.3, crush = 3.05, charged = 3.45, windup = 5.45, top = 5.8, slam = 6.1,
	rise = 8.3, out = 9.8, stop = 10.6 }
local WAVE = 46.0 -- скорость взрывной волны, м/с
local GRAVITY = 17.0
local GROUND = -0.95 -- пол в координатах персонажа
local BODY = 0.95

-- сцена на открытом месте перед монументом, победитель лицом к камере (+Z)
local STAGE = V(0, 0, 14)
local FACE = PI

local DEFAULT_RIGHT, DEFAULT_LEFT = V(0.14, -0.96, 0.09), V(-0.28, -0.65, 0.12)

local Finale = {}
Finale.__index = Finale
Finale.TIMES = T
Finale.STAGE = STAGE

-- ctx: map, world, others, skulls (папка), hud
function Finale.new(ctx)
	local self = setmetatable({ ctx = ctx, active = false, t = 0, name = "", mine = false, white = 0, shake = 0 }, Finale)
	local function voice(part: number, volume: number)
		return Audio.player(Sounds.finale(part), volume, "Hits", 2)
	end
	self.sounds = { sting = voice(1, -3), crush = voice(2, 0), riser = voice(3, -4), slam = voice(4, 2), boom = voice(5, 0) }
	return self
end

local function part_in(folder: Instance, color: Color3, neon: boolean?, shape: string?): BasePart
	local part = Instance.new("Part")
	if shape then
		part.Shape = Enum.PartType[shape]
	end
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	part.Color = color
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Transparency = 1
	part.Parent = folder
	return part
end

-- Победитель --------------------------------------------------------------

function Finale:build_actor(skin: number, wear)
	local model = Stickman.new()
	model.idle_stance = false
	model.carry = 1
	Skins.dress(model, {}, skin, 1, wear)
	local look = Skins.look(skin, wear)
	local hand = look.gloves or look.skin or Stickman.SKIN
	self.model = model
	self.hands = {}
	for i = 1, 2 do
		self.hands[i] = Node.box(model.upper, V(0.11, 0.11, 0.11), Vector3.zero, hand, "cloth")
	end
	-- глаза загораются, когда череп раздавлен
	self.eyes = {}
	for _, side in { -1, 1 } do
		local eye = Node.box(model.head, V(0.055, 0.026, 0.012), V(0.052 * side, 0.146, -0.138), RED, "fx")
		eye.material = Enum.Material.Neon
		eye.visible = false
		table.insert(self.eyes, eye)
	end
	local skull = Skulls.build()
	self.skull = skull
 local holder=Instance.new("Model")
 holder.Name="HeldSkull"
 holder.Parent=self.folder
 self.held={holder=holder,line=Skulls.outline(holder)}
 self.held.core,self.held.circles,self.held.lamp=Skulls.glow(holder,.56/1.15)
 Skulls.pulse(self.held,Vector3.zero,0,0)
	self.cracks = {}
	for i, line in { { -0.06, 0.16, 0.6 }, { 0.05, 0.1, -0.8 }, { 0.0, 0.2, 0.15 }, { -0.1, 0.02, -0.4 }, { 0.11, 0.0, 0.9 }, { 0.02, -0.1, -0.2 } } do
		local crack = Node.box(skull, V(0.016, 0.11, 0.016), V(line[1], line[2], -0.19), C(1.0, 0.5, 0.35))
		crack.material = Enum.Material.Neon
		crack.cf = crack.cf * CFrame.Angles(0, 0, line[3])
		crack.visible = false
		self.cracks[i] = crack
	end
end

local function stand()
	return { lift = 0, hip = 0.05, shift = 0, lean = 0, twist = 0, head = 0, look = 0, pump = 1,
		rh = V(0.33, -0.09, -0.03), lh = V(-0.33, -0.09, -0.03), rp = DEFAULT_RIGHT, lp = DEFAULT_LEFT,
		lf = V(-0.16, GROUND, -0.05), rf = V(0.16, GROUND, 0.05) }
end

local function with(base, change)
	local out = table.clone(base)
	for k, v in change do
		out[k] = v
	end
	return out
end

local STAND = stand()
-- череп держит сбоку от лица, чтобы видно было и его, и глаза
local HOLD = with(STAND, { rh = V(0.4, 0.34, -0.32), rp = V(0.8, -0.65, 0.15), lh = V(-0.35, -0.05, -0.08), head = -0.1,
	look = -0.42 })
local CLENCH = with(HOLD, { rh = V(0.4, 0.44, -0.28), lh = V(-0.3, 0.06, -0.16), head = 0.02, lean = 0.05, look = -0.2 })
local CHARGE = with(STAND, { look = 0, hip = -0.08, lean = -0.13, head = 0.42, pump = 1.14, rh = V(0.45, 0.1, -0.16),
	lh = V(-0.45, 0.1, -0.16), rp = V(1, -0.15, 0.4), lp = V(-1, -0.15, 0.4), lf = V(-0.36, GROUND, -0.02),
	rf = V(0.36, GROUND, 0.08) })
local WINDUP = with(CHARGE, { lift = 0.66, hip = 0.02, lean = -0.2, head = -0.15, rh = V(0.3, 0.98, 0.12),
	rp = V(1, 0.1, 0.35), lh = V(-0.2, 0.36, -0.44), lp = V(-0.6, -0.8, 0), lf = V(-0.2, GROUND + 0.42, -0.2),
	rf = V(0.2, GROUND + 0.3, 0.3) })
local SLAM = with(CHARGE, { lift = 0, hip = -0.6, shift = 0.06, lean = 1.02, head = 0.66, twist = -0.1,
	rh = V(0.1, -0.2, -0.3), rp = V(1, -0.2, 0.3), lh = V(-0.5, 0.3, 0.24), lp = V(-0.4, 0, 1),
	lf = V(-0.27, GROUND, -0.38), rf = V(0.19, GROUND + 0.1, 0.62), rk = V(0.16, GROUND + 0.09, 0.14) })
local RISE = with(STAND, { head = 0.2, pump = 1.14, lean = -0.08, rh = V(0.52, 0.05, -0.07), lh = V(-0.52, 0.05, -0.07),
	rp = V(0.7, -0.6, 0.4), lp = V(-0.7, -0.6, 0.4), lf = V(-0.3, GROUND, -0.02), rf = V(0.3, GROUND, 0.06) })

-- куда бьёт кулак: точка на земле перед победителем
local FIST = V(0.1, GROUND + 0.07, -0.6)

local KEYS = {
	{ 0, STAND }, { 0.55, STAND }, { T.hold, HOLD }, { T.squeeze, HOLD }, { T.crush, CLENCH }, { T.crush + 0.04, CLENCH },
	{ T.charged, CHARGE }, { T.windup, CHARGE }, { T.top, WINDUP }, { T.slam - 0.14, WINDUP }, { T.slam, SLAM },
	{ T.rise, SLAM }, { T.rise + 0.8, RISE }, { T.stop + 1, RISE },
}

local function mix(a, b, k: number)
	local out = {}
	for key, value in a do
		local other = b[key]
		if other == nil then
			out[key] = value
		elseif type(value) == "number" then
			out[key] = value + (other - value) * k
		else
			out[key] = value:Lerp(other, k)
		end
	end
	-- колено на земле есть не во всех позах: появляется в конце перехода
	if b.rk and not a.rk and k > 0.6 then
		out.rk = b.rk
	end
	return out
end

local function pose_at(t: number)
	for i = 2, #KEYS do
		if t <= KEYS[i][1] then
			local from, to = KEYS[i - 1], KEYS[i]
			local k = smoothstep(from[1], to[1], t)
			-- удар не плавный: разгоняется до самой земли
			if to[2] == SLAM then
				k = clamp((t - from[1]) / (to[1] - from[1]), 0, 1) ^ 2.2
			end
			return mix(from[2], to[2], k)
		end
	end
	return KEYS[#KEYS][2]
end

function Finale:pose(delta: number)
	local model, t = self.model, self.t
	local p = pose_at(t)
	local grow = 1 + 0.1 * smoothstep(T.crush, T.charged + 0.4, t)
	model.carry = 1
	model:animate(delta, Vector3.zero, 0)
	-- дрожь от переполняющей силы
	local charged = if t > T.crush and t < T.windup then 1 else 0
	local shiver = V(sin(t * 71) * 0.006, sin(t * 93) * 0.004, 0) * charged
	local squeeze = smoothstep(T.squeeze, T.crush, t) * (if t < T.crush then 1 else 0)
	shiver += V(sin(t * 97) * 0.012, sin(t * 121) * 0.01, 0) * squeeze

	local upper = CFrame.new(V(0, p.hip, p.shift) + shiver) * rotY(p.twist) * rotX(-p.lean)
	model.upper.cf = upper
	model.head.cf = CFrame.new(0, 0.525, 0) * rotY(p.look) * rotX(p.head)
	model.chest.cf = CFrame.identity
	model.waist.cf = CFrame.identity
	model.chest.scale = model.chest.scale * V(p.pump, lerp(1, p.pump, 0.4), p.pump)

	local rh = p.rh
	if t >= T.slam then
		-- кулак стоит на земле, пока он не начнёт вставать
		rh = upper:PointToObjectSpace(FIST):Lerp(p.rh, smoothstep(T.rise, T.rise + 0.5, t))
	elseif t > T.slam - 0.14 and t < T.slam then
		rh = rh:Lerp(upper:PointToObjectSpace(FIST), ((t - T.slam + 0.14) / 0.14) ^ 2)
	end
	rh += V(sin(t * 83) * 0.012, sin(t * 101) * 0.012, 0) * squeeze
	model:reach_arm(1, p.lh, p.lp)
	model:reach_arm(2, rh, p.rp)
	-- раскрытая ладонь под черепом, потом кулак
	local open = t < T.crush - 0.25
	local palm = self.hands[2]
	palm.size = if open then V(0.12, 0.045, 0.13) else V(0.135, 0.135, 0.135)
	palm.cf = CFrame.new(rh)
	self.hands[1].size = V(0.115, 0.115, 0.115)
	self.hands[1].cf = CFrame.new(p.lh)
	model:pose_leg(1, V(-0.112, p.hip, p.shift), p.lf)
	model:pose_leg(2, V(0.112, p.hip, p.shift), p.rf, p.rk)

	-- плащи и хвосты развеваются от ауры
	if t > T.crush then
		model.motion.lift = 0.42 + sin(t * 11) * 0.1
		model.motion.sway = sin(t * 7) * 0.14
		model:animate_fx(0)
	end
	for _, eye in self.eyes do
		eye.visible = t >= T.crush
	end

	model.root.scale = V(grow, grow, grow)
	local root = CFrame.new(self.stage + V(0, BODY * grow + p.lift, 0)) * rotY(FACE)
	self.root_cf = root
	model.root:render(root, self.actor_folder)
	self.hand_at = model.upper:world(root) * rh
	return root, rh
end

-- Череп в руке ------------------------------------------------------------

function Finale:pose_skull()
	local t = self.t
	local skull = self.skull
	if t >= T.crush then
		if skull.visible then
			skull.visible = false
			skull:render(CFrame.identity,self.held.holder)
   self.held.line.Enabled=false
   Skulls.pulse(self.held,self.hand_at,t,0)
		end
		return
	end
	local appear = smoothstep(0.55, 1.0, t)
	skull.visible = appear > 0.01
	local squeeze = smoothstep(T.squeeze, T.crush, t)
	local k = 0.56 * appear
	skull.scale = V(k * (1 - 0.3 * squeeze), k * (1 - 0.08 * squeeze), k * (1 - 0.22 * squeeze))
	for i, crack in self.cracks do
		crack.visible = squeeze > i * 0.13
	end
	local jitter = V(sin(t * 113), sin(t * 89), 0) * 0.012 * squeeze
	local at = self.hand_at + V(0, 0.15 - 0.07 * squeeze, 0) + jitter
	self.skull_at = at
 self.held.line.Enabled=skull.visible
 Skulls.pulse(self.held,at,t,appear)
	skull:render(CFrame.new(at) * rotY(FACE + sin(t * 1.7) * 0.1) * CFrame.Angles(0, 0, sin(t * 67) * 0.1 * squeeze),
		self.held.holder)
end

-- Раздавил: куски черепа во все стороны, вспышка
function Finale:crush()
	local at = self.skull_at or self.hand_at
	for i = 1, 70 do
		local dir = V(rand(-1, 1), rand(-0.6, 1.2), rand(-1, 1)).Unit
		local red = i % 3 ~= 0
		local color = if red then RED else C(0.03, 0.03, 0.04)
		Fx.bit({
			pos = at + dir * 0.05, vel = dir * rand(1.2, 4.5), gravity = V(0, -5, 0),
			size = Vector3.one * rand(0.025, 0.07), life = rand(0.5, 1.2), shrink = true,
			colors = { color, color, if red then DARK else color },
		})
	end
	Fx.flash(at, 0.22, C(1.0, 0.55, 0.45), 0.07)
	self.shake = 0.55
	self.white = 0.35
	self.sounds.crush:play()
	self.sounds.riser:play()
end

-- Аура --------------------------------------------------------------------

function Finale:build_aura()
	local flames, ring = {}, {}
	for i = 1, 18 do
		flames[i] = { part = part_in(self.folder, RED, true), angle = i * TAU / 18 + rand(-0.1, 0.1), r = rand(0.42, 0.68),
			tall = rand(0.7, 1.5), speed = rand(5, 11), phase = rand(0, TAU) }
	end
	for i = 1, 36 do
		ring[i] = part_in(self.folder, RED, true)
	end
	self.flames, self.ring = flames, ring
	local holder = part_in(self.folder, RED, false)
	holder.Size = Vector3.one * 0.2
	local light = Instance.new("PointLight")
	light.Color = RED
	light.Range = 16 * S
	light.Brightness = 0
	light.Parent = holder
	self.light_part, self.light = holder, light
	local line = Instance.new("Highlight")
	line.FillColor = RED
	line.OutlineColor = RED
	line.FillTransparency = 1
	line.OutlineTransparency = 1
	line.DepthMode = Enum.HighlightDepthMode.Occluded
	-- обводка только на нём самом, не на летящем городе
	line.Adornee = self.actor_folder
	line.Parent = self.folder
	self.outline = line
end

function Finale:step_aura(delta: number, view_eye: Vector3)
	local t = self.t
	local power = smoothstep(T.crush, T.charged + 0.6, t) * (1 - smoothstep(T.stop - 0.8, T.stop, t))
	local feet = self.stage
	local body = feet + V(0, pose_at(t).lift, 0)
	for _, f in self.flames do
		local part = f.part
		if power <= 0.01 then
			part.Transparency = 1
			continue
		end
		local wave = 0.6 + 0.4 * sin(t * f.speed + f.phase)
		local tall = f.tall * wave * power
		local r = f.r * (1 + 0.12 * sin(t * 4 + f.phase))
		local at = body + V(cos(f.angle + t * 0.8) * r, tall / 2 + 0.02 + 0.2 * (1 - wave), sin(f.angle + t * 0.8) * r)
		part.Size = V(0.05 + 0.05 * wave, max(tall, 0.05), 0.02) * S
		part.CFrame = CFrame.lookAt(at * S, V(view_eye.X, at.Y, view_eye.Z) * S)
		part.Transparency = 0.58 + 0.32 * (1 - wave)
	end
	local radius = 1.15 + 0.06 * sin(t * 9)
	for i, part in self.ring do
		local a = i * TAU / #self.ring + t * 1.4
		if power <= 0.01 or t >= T.slam then
			part.Transparency = 1
			continue
		end
		part.Size = V(radius * TAU / #self.ring * 0.7, 0.03, 0.09) * S
		part.CFrame = CFrame.new((feet + V(cos(a) * radius, 0.03, sin(a) * radius)) * S) * rotY(-a + PI / 2)
		part.Transparency = 1 - power * 0.85
	end
	-- искры силы вверх
	self.spark_left = (self.spark_left or 0) - delta
	while power > 0.3 and self.spark_left <= 0 do
		self.spark_left += 0.018
		local a, r = rand(0, TAU), rand(0.25, 0.95)
		Fx.bit({
			pos = body + V(cos(a) * r, rand(0, 0.5), sin(a) * r), vel = V(0, rand(1.4, 3.6), 0), gravity = V(0, 1.5, 0),
			size = V(0.028, rand(0.07, 0.2), 0.028), life = rand(0.4, 0.8), shrink = true,
			colors = { HOT, RED, DARK },
		})
	end
	if self.spark_left < -0.5 then
		self.spark_left = 0
	end
	self.light.Brightness = power * (2.4 + 0.8 * sin(t * 17))
	self.light_part.CFrame = CFrame.new((body + V(0, 1.1, 0.5)) * S)
	self.outline.OutlineTransparency = 1 - power
	self.outline.FillTransparency = 1 - power * (0.14 + 0.08 * sin(t * 13))
end

-- Город -------------------------------------------------------------------

-- Что полетит. Пол режется на плиты, высокие стены на ярусы; под ногами победителя
-- остаётся пятачок
function Finale:prepare_map()
	local pieces, chunks = {}, {}
	local holder = Instance.new("Folder")
	holder.Name = "Debris"
	holder.Parent = self.folder
	self.debris_folder = holder
	local stage = self.stage
	local function fly(part, home: CFrame, at: Vector3, size: Vector3, chunk: boolean?, slab: boolean?)
		local flat = V(at.X - stage.X, 0, at.Z - stage.Z)
		local far = flat.Magnitude
		local away = if far > 0.1 then flat / far else V(1, 0, 0)
		local heavy = clamp(3.0 / max(size.X, size.Y, size.Z), 0.4, 1)
		local velocity = away * rand(5, 17) * heavy + V(rand(-2, 2), rand(5, 21) * heavy + 2, rand(-2, 2))
		local turn = 6 * heavy
		local delay = far / WAVE
		-- земля не взлетает, а проваливается в пустоту, оставляя победителю островок
		if slab then
			velocity = away * rand(1, 6) + V(0, if far < 16 then rand(-3, 2) else rand(0, 9), 0)
			turn = 1.6
		end
		-- вплотную к нему всё стоит, пока камера не отъехала: удар видно целиком
		if far < 9 then
			delay += 0.42
		end
		table.insert(pieces, {
			part = part, home = home, at = at, velocity = velocity, delay = delay,
			spin = V(rand(-turn, turn), rand(-turn, turn), rand(-turn, turn)), chunk = chunk,
		})
	end
	for _, part in self.ctx.map:GetDescendants() do
		if not part:IsA("BasePart") or part.Transparency >= 0.99 then
			continue
		end
		local size = part.Size / S
		local home = part.CFrame
		local at = home.Position / S
		local flat = V(at.X - stage.X, 0, at.Z - stage.Z).Magnitude
		local slab = size.Y <= 2 and size.X * size.Z > 300
		local tower = size.Y > 11 and (size.X > 3 or size.Z > 3)
		if slab or tower then
			local nx = ceil(size.X / (if slab then 7 else 16))
			local ny = if slab then 1 else ceil(size.Y / 6)
			local nz = ceil(size.Z / (if slab then 7 else 16))
			local cell = V(size.X / nx, size.Y / ny, size.Z / nz)
			for ix = 1, nx do
				for iy = 1, ny do
					for iz = 1, nz do
						local offset = V((ix - 0.5) * cell.X - size.X / 2, (iy - 0.5) * cell.Y - size.Y / 2,
							(iz - 0.5) * cell.Z - size.Z / 2)
						local cf = home * CFrame.new(offset * S)
						local where = cf.Position / S
						local piece = part_in(holder, part.Color, false)
						piece.Material = part.Material or piece.Material
						piece.Size = cell * S
						piece.CFrame = cf
						local near = slab and V(where.X - stage.X, 0, where.Z - stage.Z).Magnitude < 4.5
						table.insert(chunks, piece)
						if not near then
							fly(piece, cf, where, cell, true, slab)
						end
					end
				end
			end
			table.insert(chunks, part)
		elseif not (flat < 2.6 and at.Y + size.Y / 2 < stage.Y + 0.12) then
			fly(part, home, at, size)
		end
	end
	self.pieces, self.chunks = pieces, chunks
end

-- В миг удара большие куски меняются на свои плиты
function Finale:break_slabs()
	for _, part in self.chunks do
		if part.Parent == self.debris_folder then
			part.Transparency = 0
		else
			part.LocalTransparencyModifier = 1
		end
	end
end

local moving, frames = {}, {}

function Finale:step_map()
	local since = self.t - T.slam
	if since < 0 then
		return
	end
	table.clear(moving)
	table.clear(frames)
	for _, p in self.pieces do
		local age = since - p.delay
		if age <= 0 or p.gone then
			continue
		end
		local at = p.at + p.velocity * age + V(0, -0.5 * GRAVITY * age * age, 0)
		if at.Y < -22 then
			p.gone = true
			p.part.LocalTransparencyModifier = 1
			continue
		end
		local rot = CFrame.Angles(p.spin.X * age, p.spin.Y * age, p.spin.Z * age)
		table.insert(moving, p.part)
		table.insert(frames, rot * p.home.Rotation + at * S)
	end
	if #moving > 0 then
		workspace:BulkMoveTo(moving, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Finale:restore_map()
	if not self.pieces then
		return
	end
	table.clear(moving)
	table.clear(frames)
	for _, p in self.pieces do
		if not p.chunk then
			p.part.LocalTransparencyModifier = 0
			table.insert(moving, p.part)
			table.insert(frames, p.home)
		end
	end
	if #moving > 0 then
		workspace:BulkMoveTo(moving, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
	for _, part in self.chunks do
		if part.Parent ~= self.debris_folder then
			part.LocalTransparencyModifier = 0
		end
	end
	self.pieces, self.chunks = nil, nil
end

-- Взрывы ------------------------------------------------------------------

function Finale:fireball(at: Vector3, radius: number, life: number, color: Color3)
	local part = part_in(self.folder, color, true, "Ball")
	table.insert(self.balls, { part = part, at = at, radius = radius, life = life, age = 0 })
end

function Finale:slam()
	local at = self.stage + V(-0.1, 0.05, 0.6)
 Fx.lightning(at,RED,12)
 self.echoAt=T.slam+.34
	self.shake = 1.3
	self.white = 0.95
	self.sounds.slam:play()
	self.sounds.boom:play()
	self:break_slabs()
	self:fireball(at, 0.75, 0.22, C(1.0, 0.7, 0.55))
	for i = 1, 110 do
		local a = rand(0, TAU)
		local out = V(cos(a), 0, sin(a))
		Fx.bit({
			pos = at + out * rand(0.2, 0.9), vel = out * rand(2, 9) + V(0, rand(1, 7), 0), gravity = V(0, -11, 0),
			size = Vector3.one * rand(0.025, 0.08), life = rand(0.6, 1.5), shrink = true,
			colors = { HOT, RED, DARK },
		})
	end
	self.shock = {}
	for i = 1, 72 do
		self.shock[i] = part_in(self.folder, RED, true)
	end
end

function Finale:step_blast(delta: number)
	local since = self.t - T.slam
	if since < 0 then
		return
	end
	-- кольцо волны по земле
	local radius = since * WAVE
	local fade = clamp(since / 1.4, 0, 1)
	for i, part in self.shock do
		local a = i * TAU / #self.shock
		if fade >= 1 then
			part.Transparency = 1
			continue
		end
		local tall = 0.07 + 0.9 * smoothstep(4, 14, radius) * (1 - fade)
		part.Size = V(radius * TAU / #self.shock * 0.95, tall, 0.25 + fade) * S
		part.CFrame = CFrame.new((self.stage + V(cos(a) * radius, tall / 2, sin(a) * radius)) * S) * rotY(-a + PI / 2)
		part.Transparency = 0.25 + 0.75 * fade
	end
	-- по всему городу рвётся там, где прошла волна
	self.boom_left = (self.boom_left or 0) - delta
	while since > 0.18 and since < 2.6 and self.boom_left <= 0 do
		self.boom_left += 0.05
		local a = rand(0, TAU)
		-- не ближе десяти метров: иначе шар закрывает камеру
		local reach = 10 + max(min(radius, 78) - 10, 0) * sqrt(rand(0.02, 1))
		local at = self.stage + V(cos(a) * reach, rand(0.5, 9), sin(a) * reach)
		at = V(clamp(at.X, -76, 76), at.Y, clamp(at.Z, -76, 76))
		self:fireball(at, rand(1.6, 5.2), rand(0.35, 0.8), if rand(0, 1) < 0.6 then HOT else RED)
		for _ = 1, 4 do
			local dir = V(rand(-1, 1), rand(0, 1.4), rand(-1, 1)).Unit
			Fx.bit({
				pos = at, vel = dir * rand(6, 16), gravity = V(0, -13, 0), size = Vector3.one * rand(0.15, 0.45),
				life = rand(0.5, 1.1), shrink = true, colors = { HOT, RED, DARK },
			})
		end
	end
	for i = #self.balls, 1, -1 do
		local b = self.balls[i]
		b.age += delta
		local k = b.age / b.life
		if k >= 1 then
			b.part:Destroy()
			table.remove(self.balls, i)
			continue
		end
		local grown = b.radius * (0.25 + 0.75 * (1 - (1 - k) ^ 2))
		b.part.Size = Vector3.one * grown * 2 * S
		b.part.CFrame = CFrame.new(b.at * S)
		b.part.Transparency = 0.15 + 0.85 * k * k
	end
end

-- Камера ------------------------------------------------------------------

function Finale:view(): (Vector3, Vector3, number)
	local t, P = self.t, self.stage
	local head_up = self.hand_at or (P + V(0, 1.4, 0))
	if t < T.squeeze then
		local k = smoothstep(0, T.squeeze, t)
		return P + V(-1.5, 1.35, 3.3):Lerp(V(-0.75, 1.55, 2.15), k), P + V(0, 1.12, 0):Lerp(V(-0.16, 1.36, 0.15), k), 48
	elseif t < T.crush + 0.12 then
		-- крупно кулак с черепом
		local k = smoothstep(T.squeeze, T.crush, t)
		local at = (head_up + V(0, 0.08, 0)):Lerp(P + V(0, 1.55, 0), 0.34)
		return at + V(-0.3 + 0.06 * k, 0.05, 1.45 - 0.25 * k), at, 40
	elseif t < T.windup then
		-- снизу вокруг: он растёт над камерой
		local k = smoothstep(T.crush, T.windup, t)
		local a, r = lerp(-0.75, 0.5, k), lerp(2.55, 3.3, k)
		return P + V(sin(a) * r, lerp(0.3, 0.55, k), cos(a) * r), P + V(0, lerp(1.2, 1.28, k), 0), lerp(54, 63, k)
	elseif t < T.slam - 0.02 then
		local up = pose_at(t).lift
		return P + V(3.0, 0.7, 2.0), P + V(0, 1.3 + up * 0.75, 0), 57
	elseif t < T.slam + 0.42 then
		return P + V(-1.6, 0.4, 2.25), P + V(0, 0.55, 0.45), 62
	end
	-- отъезд: весь город разлетается вокруг него, а в конце наезд обратно на победителя
	local k = smoothstep(T.slam + 0.42, T.rise, t)
	local eye = P + V(1.4, 2.4, 6.0):Lerp(V(8, 21, 33), k)
	local target = P + V(0, 0.9, 0):Lerp(V(0, 1.2, -4), k)
	local back = smoothstep(T.rise + 0.1, T.out - 0.1, t)
	return eye:Lerp(P + V(-0.9, 0.55, 3.1), back), target:Lerp(P + V(0, 1.3, 0), back), lerp(lerp(62, 72, k), 52, back)
end

-- Жизнь катсцены ----------------------------------------------------------

function Finale:start(name: string, mine: boolean, skin: number, wear)
	if self.active then
		self:stop()
	end
	self.active = true
	self.t, self.white, self.shake, self.name, self.mine = 0, 0, 0, name, mine
	self.spark_left, self.boom_left = 0, 0
	self.balls, self.shock = {}, {}
	self.crushed, self.slammed = false, false
	local down = self.ctx.world:raycast(STAGE + V(0, 12, 0), STAGE - V(0, 3, 0))
	self.stage = V(STAGE.X, if down then down.position.Y else 0, STAGE.Z)
	local folder = Instance.new("Model")
	folder.Name = "Finale"
	folder.Parent = workspace
	self.folder = folder
	local actor_folder = Instance.new("Model")
	actor_folder.Name = "Winner"
	actor_folder.Parent = folder
	self.actor_folder = actor_folder
	Fx.clear()
	self.ctx.others:set_hidden(true)
	local skulls = self.ctx.skulls
	if skulls then
		self.skulls_parent = skulls.Parent
		skulls.Parent = nil
	end
	self:build_actor(skin, wear)
	self:build_aura()
	self:prepare_map()
	Config.locked = true
	self.ctx.hud:set_visible(true)
	self.sounds.sting:play()
end

function Finale:stop()
	if not self.active then
		return
	end
	self.active = false
	self:restore_map()
	self.model.root:destroy()
	self.skull:destroy()
	self.folder:Destroy()
 self.held=nil
	self.folder, self.actor_folder, self.model, self.skull = nil, nil, nil, nil
	Fx.clear()
	self.ctx.others:set_hidden(false)
	if self.ctx.skulls then
		self.ctx.skulls.Parent = self.skulls_parent
	end
	Config.locked = false
end

-- Кадр катсцены: камера в метрах и угол обзора
function Finale:step(delta: number): (CFrame, number)
	self.t += delta
	local t = self.t
	Config.locked = true
	self.shake *= math.exp(-4.5 * delta)
	self.white *= math.exp(-6 * delta)
	self:pose(delta)
	self:pose_skull()
	if not self.crushed and t >= T.crush then
		self.crushed = true
		self:crush()
	end
	if self.echoAt and t>=self.echoAt then
 self.echoAt=nil
 for i=1,5 do Fx.lightning(self.stage+V(cos(i*1.257)*9,.1,sin(i*1.257)*9),RED,3) end
 end
 if not self.slammed and t >= T.slam then
		self.slammed = true
		self:slam()
	end
	local eye, target, fov = self:view()
	-- пока бушует сила и рвётся город, камеру потряхивает
	local rumble = smoothstep(T.crush, T.windup, t) * 0.12 * (if t < T.slam then 1 else 0)
		+ (if t > T.slam then 0.3 * (1 - smoothstep(T.slam, T.out, t)) else 0)
	local amount = (self.shake + rumble) * 0.09 * min((eye - target).Magnitude / 3, 4)
	local offset = V(sin(t * 61) + sin(t * 37), sin(t * 53) + sin(t * 43), sin(t * 47)) * amount * 0.5
	local view = CFrame.lookAt(eye + offset, target + offset * 0.6)
	self:step_aura(delta, view.Position)
	self:step_map()
	self:step_blast(delta)
	if t >= T.stop then
		-- сервер вот-вот пришлёт новый матч; если нет, всё равно возвращаемся
		if t >= Rules.FINALE_TIME + 1.5 then
			self:stop()
		end
	end
	return view, fov
end

-- Надписи поверх: чёрные поля, имя победителя и вспышки
function Finale:draw(g)
	local t = self.t
	local bar = g.h * 0.09 * smoothstep(0, 0.4, t)
	local black = C(0, 0, 0)
	if t > T.crush and t < T.slam then
		local k = smoothstep(T.crush, T.charged + 0.4, t)
		for _, side in { "left", "right", "bottom", "top" } do
			g:edge(side, 120, C(0.75, 0.0, 0.02), 0.55 * k)
		end
	end
	if self.white > 0.01 then
		g:rect(0, 0, g.w, g.h, C(1.0, 0.9, 0.86), min(self.white, 1))
	end
	g:rect(0, 0, g.w, bar, black, 1)
	g:rect(0, g.h - bar, g.w, bar, black, 1)
	local head = smoothstep(0.2, 0.55, t) * (1 - smoothstep(T.slam - 0.25, T.slam, t))
	if head > 0.01 then
		local pop = floor(26 * (1 - smoothstep(0.2, 0.5, t)))
		g:text(0, bar + 62, `{Rules.FINALE_KILLS} KILLS`, 54 + pop, RED, head, "center", g.w, 7)
		g:text(0, bar + 92, if self.mine then "YOU ENDED THE MATCH" else `{self.name} IS UNSTOPPABLE`, 22, C(1, 1, 1),
			head, "center", g.w, 7)
	end
	local name = if self.mine then "YOU" else self.name
	g:text(0, g.h - bar * 0.5 + 9, name, 26, C(1, 1, 1), smoothstep(0.3, 0.7, t), "center", g.w, 5)
	local out = smoothstep(T.out, T.stop - 0.25, t)
	if out > 0.001 then
		g:rect(0, 0, g.w, g.h, black, out)
		for _,p in Theme.Skull do g:rect(g.w/2+3*p[1],g.h/2-88+3*p[2],3*p[3],3*p[4],p[5],out) end
 g:text(0,g.h/2+44,"NEXT  /  MAP VOTE",18,Theme.Accent,out,"center",g.w,0,Theme.Display)
 g:text(0, g.h / 2 + 4, if self.mine then "VICTORY" else self.name.." WINS", 46, C(1, 1, 1), smoothstep(T.out + 0.3, T.stop - 0.15, t), "center", g.w, 7)
		

	end
end

return Finale
