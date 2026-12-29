-- Эффекты над головой, как Unusual в TF2: всё из мелких блоков, только для красоты.
-- anchor стоит в центре головы и не наклоняется вместе с ней: огонь и дождь идут прямо.
-- Каждый эффект строит свои блоки и возвращает функцию кадра от времени
local Node = require(script.Parent.Node)

local V = Vector3.new
local C = Color3.new
local sin, cos, pi, atan2 = math.sin, math.cos, math.pi, math.atan2
local TAU = pi * 2
local NEON = Enum.Material.Neon

local function block(parent, size: Vector3, color: Color3, neon: boolean?, alpha: number?)
	local node = Node.box(parent, size, Vector3.zero, color, "fx")
	if neon then
		node.material = NEON
	end
	node.alpha = alpha or 0
	return node
end

local function at(node, x: number, y: number, z: number)
	node.cf = CFrame.new(x, y, z)
end

-- Тучка из четырёх комков на высоте y
local function cloud(anchor, y: number, color: Color3, top: Color3)
	local puffs = {
		{ V(0.34, 0.085, 0.24), 0, 0, 0, color },
		{ V(0.17, 0.1, 0.17), -0.11, 0.035, 0.03, top },
		{ V(0.15, 0.09, 0.16), 0.11, 0.03, -0.03, color },
		{ V(0.18, 0.08, 0.15), 0.01, 0.07, 0, top },
	}
	local list = {}
	for i, puff in puffs do
		local node = block(anchor, puff[1], puff[5])
		at(node, puff[2], y + puff[3], puff[4])
		list[i] = { node = node, color = puff[5], x = puff[2], y = y + puff[3], z = puff[4] }
	end
	return list
end

local HeadFx = {}

-- языки пламени поднимаются от макушки
function HeadFx.flames(anchor)
	local list = {}
	for i = 1, 22 do
		list[i] = block(anchor, V(0.08, 0.08, 0.08), C(1, 0.6, 0.1), true)
	end
	local hot, mid, cold = C(1, 0.92, 0.35), C(1, 0.42, 0.04), C(0.7, 0.05, 0.02)
	return function(t: number)
		for i, node in list do
			local seed = (i * 0.618) % 1
			local p = (t * (1.1 + 0.5 * seed) + i / #list) % 1
			local angle = i * 2.4 + sin(t * 3 + i) * 0.4
			local r = (0.05 + 0.12 * ((i * 0.37) % 1)) * (1 - p * 0.65)
			node.cf = CFrame.new(cos(angle) * r, 0.14 + p * 0.38, sin(angle) * r) * CFrame.Angles(t * 4 + i, t * 3, 0)
			local s = 0.1 * (1 - p) + 0.022
			node.size = V(s, s * 1.3, s)
			node.color = if p < 0.4 then hot:Lerp(mid, p / 0.4) else mid:Lerp(cold, (p - 0.4) / 0.6)
			node.alpha = p * p * 0.7
		end
	end
end

-- своя метель: тучка и хлопья снега
function HeadFx.blizzard(anchor)
	cloud(anchor, 0.42, C(0.82, 0.88, 0.96), C(0.95, 0.97, 1.0))
	local flakes = {}
	for i = 1, 22 do
		flakes[i] = block(anchor, V(0.026, 0.026, 0.026), C(0.96, 0.98, 1.0), i % 3 == 0)
	end
	return function(t: number)
		for i, node in flakes do
			local p = (t * (0.55 + 0.3 * ((i * 0.618) % 1)) + i / #flakes) % 1
			local angle = i * 2.399
			local r = 0.06 + 0.2 * ((i * 0.414) % 1)
			local sway = sin(t * 2.5 + i) * 0.04
			node.cf = CFrame.new(cos(angle) * r + sway, 0.37 - p * 0.5, sin(angle) * r) * CFrame.Angles(t * 2 + i, i, t)
			node.alpha = if p > 0.8 then (p - 0.8) * 5 else 0
		end
	end
end

-- грозовая туча: дождь и время от времени молния
function HeadFx.storm(anchor)
	local puffs = cloud(anchor, 0.43, C(0.2, 0.22, 0.29), C(0.32, 0.35, 0.44))
	local drops = {}
	for i = 1, 18 do
		drops[i] = block(anchor, V(0.012, 0.065, 0.012), C(0.3, 0.65, 1.0), true)
	end
	local bolt = {
		{ node = block(anchor, V(0.028, 0.14, 0.022), C(1, 0.95, 0.45), true), x = 0.045, y = 0.33, tilt = 0.55 },
		{ node = block(anchor, V(0.026, 0.13, 0.022), C(1, 0.95, 0.45), true), x = 0.0, y = 0.24, tilt = -0.7 },
		{ node = block(anchor, V(0.022, 0.13, 0.02), C(1, 1, 0.8), true), x = 0.04, y = 0.15, tilt = 0.5 },
	}
	return function(t: number)
		for i, node in drops do
			local p = (t * (1.7 + 0.6 * ((i * 0.618) % 1)) + i / #drops) % 1
			local angle = i * 2.399
			local r = 0.05 + 0.13 * ((i * 0.414) % 1)
			-- дождь идёт мимо лица
			node.cf = CFrame.new(cos(angle) * (r + 0.07), 0.37 - p * 0.36, sin(angle) * (r + 0.07))
			node.alpha = 0.15 + p * 0.6
		end
		local beat = t % 1.9
		local flash = beat < 0.09 or (beat > 0.16 and beat < 0.24)
		local side = if math.floor(t / 1.9) % 2 == 0 then 1 else -1
		for i, part in bolt do
			part.node.cf = CFrame.new((part.x + 0.12) * side, part.y, -0.06) * CFrame.Angles(0, 0, part.tilt * side)
			part.node.alpha = if flash then 0 else 1
		end
		for _, puff in puffs do
			puff.node.color = if flash then puff.color:Lerp(C(0.95, 0.97, 1), 0.6) else puff.color
		end
	end
end

-- дождь из денег и монет
function HeadFx.money(anchor)
	local bills = {}
	for i = 1, 18 do
		local coin = i % 4 == 0
		local node = if coin
			then block(anchor, V(0.052, 0.052, 0.016), C(1, 0.78, 0.15), true)
			else block(anchor, V(0.115, 0.007, 0.062), if i % 2 == 0 then C(0.3, 0.72, 0.36) else C(0.56, 0.86, 0.55))
		bills[i] = node
	end
	return function(t: number)
		for i, node in bills do
			local p = (t * (0.4 + 0.18 * ((i * 0.618) % 1)) + i / #bills) % 1
			local angle = i * 2.399 + t * 0.5
			local r = 0.2 + 0.2 * ((i * 0.53) % 1) * (0.4 + p)
			node.cf = CFrame.new(cos(angle) * r, 0.55 - p * 0.85, sin(angle) * r)
				* CFrame.Angles(sin(t * 3 + i) * 0.9, t * 2 + i, cos(t * 2.3 + i) * 0.7)
			node.alpha = if p > 0.82 then (p - 0.82) / 0.18 else 0
		end
	end
end

-- золотой нимб с лучами
function HeadFx.halo(anchor)
	local ring, rays = {}, {}
	local COUNT = 16
	for i = 1, COUNT do
		ring[i] = block(anchor, V(0.072, 0.03, 0.036), C(1, 0.82, 0.2), true)
	end
	for i = 1, 8 do
		rays[i] = block(anchor, V(0.016, 0.01, 0.14), C(1, 0.93, 0.55), true, 0.35)
	end
	return function(t: number)
		local y = 0.36 + sin(t * 2.2) * 0.015
		local tilt = CFrame.new(0, y, 0) * CFrame.Angles(0.16, 0, 0)
		for i, node in ring do
			local a = i / COUNT * TAU + t * 0.8
			node.cf = tilt * CFrame.new(cos(a) * 0.17, 0, sin(a) * 0.17) * CFrame.Angles(0, -a - pi / 2, 0)
		end
		for i, node in rays do
			local a = i / #rays * TAU - t * 0.5
			local len = 0.1 + 0.08 * (0.5 + 0.5 * sin(t * 5 + i * 1.7))
			local r = 0.21 + len / 2
			node.size = V(0.016, 0.01, len)
			node.cf = tilt * CFrame.new(cos(a) * r, 0, sin(a) * r) * CFrame.Angles(0, atan2(cos(a), sin(a)), 0)
		end
	end
end

-- планеты на орбитах вокруг шлема
function HeadFx.planets(anchor)
	local worlds = {}
	local function world(radius, speed, phase, tilt_x, tilt_z, pieces)
		local group = Node.new(anchor)
		for _, piece in pieces do
			local node = block(group, piece[1], piece[2], piece[3], piece[4])
			at(node, 0, piece[5] or 0, 0)
		end
		table.insert(worlds, { node = group, r = radius, speed = speed, phase = phase, tilt = CFrame.Angles(tilt_x, 0, tilt_z) })
	end
	world(0.37, 1.5, 0, 0.3, 0.18, { { V(0.1, 0.1, 0.1), C(0.95, 0.55, 0.2) }, { V(0.106, 0.022, 0.106), C(0.55, 0.28, 0.12), false, 0, 0.012 } })
	world(0.45, -1.0, 2.1, -0.22, 0.34, { { V(0.078, 0.078, 0.078), C(0.2, 0.55, 1.0), true }, { V(0.17, 0.008, 0.17), C(0.9, 0.85, 0.65), true, 0.45 } })
	world(0.31, 2.3, 4.2, 0.12, -0.36, { { V(0.056, 0.056, 0.056), C(1.0, 0.22, 0.15), true } })
	local stars = {}
	for i = 1, 10 do
		stars[i] = block(anchor, V(0.016, 0.016, 0.016), C(0.92, 0.95, 1.0), true)
	end
	return function(t: number)
		for _, w in worlds do
			local a = t * w.speed + w.phase
			local pos = w.tilt * V(cos(a) * w.r, 0, sin(a) * w.r)
			w.node.cf = CFrame.new(pos.X, pos.Y + 0.1, pos.Z) * CFrame.Angles(0, t * 2, 0)
		end
		for i, node in stars do
			local a = i * 2.399 + t * 0.25
			local r = 0.24 + 0.22 * ((i * 0.414) % 1)
			at(node, cos(a) * r, -0.02 + 0.5 * ((i * 0.618) % 1), sin(a) * r)
			node.alpha = 0.5 + 0.5 * sin(t * 4 + i * 2.1)
		end
	end
end

-- три черепа кружат у короны и тянут красный след
function HeadFx.skulls(anchor)
	local list = {}
	local bone, red = C(0.045, 0.045, 0.055), C(1.0, 0.09, 0.06)
	for i = 1, 3 do
		local group = Node.new(anchor)
		local function piece(size, x, y, z, color, neon, alpha)
			at(block(group, size, color, neon, alpha), x, y, z)
		end
		-- как выпадающий череп: чёрный, с красными глазами и свечением
		piece(V(0.13, 0.1, 0.115), 0, 0.008, 0, bone)
		piece(V(0.084, 0.05, 0.09), 0, -0.064, -0.01, bone)
		for _, side in { -1, 1 } do
			piece(V(0.04, 0.038, 0.012), 0.033 * side, -0.002, -0.061, red, true)
		end
		piece(V(0.016, 0.02, 0.012), 0, -0.033, -0.061, red, true)
		for _, x in { -0.024, 0, 0.024 } do
			piece(V(0.012, 0.026, 0.008), x, -0.07, -0.058, C(0.8, 0.78, 0.72))
		end
		piece(V(0.165, 0.17, 0.15), 0, -0.012, 0, red, true, 0.9)
		local tail = {}
		for k = 1, 3 do
			local s = 0.05 - k * 0.011
			tail[k] = block(anchor, V(s, s, s), red, true, 0.2 + k * 0.2)
		end
		list[i] = { node = group, tail = tail, phase = i * TAU / 3 }
	end
	return function(t: number)
		for i, skull in list do
			local a = t * 1.7 + skull.phase
			local y = 0.14 + sin(t * 2.4 + i * 2) * 0.05
			-- лицом наружу
			skull.node.cf = CFrame.new(cos(a) * 0.4, y, sin(a) * 0.4) * CFrame.Angles(0, atan2(-cos(a), -sin(a)), 0)
			for k, node in skull.tail do
				local back = a - k * 0.24
				at(node, cos(back) * 0.4, 0.14 + sin((t - k * 0.14) * 2.4 + i * 2) * 0.05, sin(back) * 0.4)
			end
		end
	end
end

-- Дальше эффекты только из кейсов ------------------------------------------

-- радуга по кругу: h от 0 до 1
local function hue(h: number, s: number, v: number): Color3
	h = (h % 1) * 6
	local i = math.floor(h)
	local f = h - i
	local p, q, t = v * (1 - s), v * (1 - s * f), v * (1 - s * (1 - f))
	local list = { { v, t, p }, { q, v, p }, { p, v, t }, { p, q, v }, { t, p, v }, { v, p, q } }
	local c = list[i + 1]
	return C(c[1], c[2], c[3])
end

-- случайное от 0 до 1, одинаковое для одних и тех же чисел
local function noise(a: number, b: number): number
	return (sin(a * 127.1 + b * 311.7) * 43758.5453) % 1
end

-- лепестки сакуры кружат широкой спиралью и опадают
function HeadFx.sakura(anchor)
	local petals = {}
	local tones = { C(1.0, 0.66, 0.8), C(1.0, 0.82, 0.9), C(0.96, 0.45, 0.66) }
	for i = 1, 26 do
		petals[i] = block(anchor, V(0.052, 0.008, 0.034), tones[i % 3 + 1], i % 3 == 0)
	end
	return function(t: number)
		for i, node in petals do
			local p = (t * (0.28 + 0.12 * noise(i, 1)) + i / #petals) % 1
			local a = i * 2.399 + t * 1.3 + p * 3
			local r = 0.19 + 0.2 * noise(i, 2) + p * 0.08
			node.cf = CFrame.new(cos(a) * r, 0.46 - p * 0.72, sin(a) * r) * CFrame.Angles(t * 2.2 + i, a, sin(t * 3 + i) * 0.9)
			node.alpha = if p < 0.1 then 1 - p * 10 elseif p > 0.82 then (p - 0.82) / 0.18 else 0
		end
	end
end

-- сердечки всплывают вокруг головы
function HeadFx.hearts(anchor)
	local list = {}
	for i = 1, 7 do
		local group = Node.new(anchor)
		local color = if i % 3 == 0 then C(1.0, 0.55, 0.72) else C(1.0, 0.12, 0.3)
		local parts = {}
		for k, spec in { { 0, -0.007, 0.062 }, { -0.022, 0.016, 0.044 }, { 0.022, 0.016, 0.044 } } do
			local node = block(group, V(spec[3], spec[3], 0.018 - k * 0.001), color, true)
			node.cf = CFrame.new(spec[1], spec[2], 0) * CFrame.Angles(0, 0, pi / 4)
			parts[k] = node
		end
		list[i] = { node = group, parts = parts }
	end
	return function(t: number)
		for i, heart in list do
			local p = (t * 0.42 + i / #list) % 1
			local a = i * 2.399 + t * 0.6
			local r = 0.23 + 0.06 * sin(p * TAU + i)
			local x, z = cos(a) * r, sin(a) * r
			-- плоской стороной наружу
			heart.node.cf = CFrame.new(x, -0.06 + p * 0.56, z) * CFrame.Angles(0, atan2(x, z), sin(t * 2 + i) * 0.25)
			for _, node in heart.parts do
				node.alpha = if p < 0.12 then 1 - p / 0.12 elseif p > 0.75 then (p - 0.75) * 4 else 0
			end
		end
	end
end

-- помехи: зелёные куски прыгают с места на место, поперёк бегут полосы
function HeadFx.glitch(anchor)
	local bits, lines = {}, {}
	for i = 1, 18 do
		bits[i] = block(anchor, V(0.04, 0.04, 0.02), C(0.2, 1.0, 0.4), true)
	end
	for i = 1, 3 do
		lines[i] = block(anchor, V(0.36, 0.009, 0.34), if i == 2 then C(1.0, 0.2, 0.8) else C(0.15, 0.95, 1.0), true, 0.7)
	end
	local tones = { C(0.2, 1.0, 0.4), C(0.15, 0.95, 1.0), C(1.0, 0.2, 0.8), C(0.92, 1.0, 0.95) }
	return function(t: number)
		local step = math.floor(t * 11)
		for i, node in bits do
			local seed = math.floor((step + i) / 3)
			local a = noise(seed, i) * TAU
			local r = 0.19 + 0.16 * noise(seed, i + 40)
			node.cf = CFrame.new(cos(a) * r, -0.1 + 0.52 * noise(seed, i + 80), sin(a) * r)
			node.size = V(0.015 + 0.075 * noise(seed, i + 7), 0.012 + 0.03 * noise(seed, i + 9), 0.02)
			node.color = tones[1 + math.floor(noise(seed, i + 3) * 1.6 ^ 2) % #tones]
			node.alpha = if noise(step, i) < 0.18 then 1 else 0
		end
		for i, node in lines do
			local p = (t * (0.5 + 0.23 * i) + i * 0.37) % 1
			at(node, (noise(step, i) - 0.5) * 0.05, -0.12 + p * 0.55, 0)
			node.alpha = if noise(step, i + 20) < 0.35 then 1 else 0.72
		end
	end
end

-- три призрака гоняются друг за другом
function HeadFx.spirits(anchor)
	local list = {}
	local pale, dark = C(0.82, 0.97, 1.0), C(0.05, 0.08, 0.12)
	for i = 1, 3 do
		local group = Node.new(anchor)
		local function piece(size, x, y, z, color, neon, alpha)
			at(block(group, size, color, neon, alpha), x, y, z)
		end
		piece(V(0.092, 0.068, 0.082), 0, 0.018, 0, pale, true, 0.15)
		piece(V(0.066, 0.028, 0.06), 0, 0.064, 0, pale, true, 0.15)
		piece(V(0.108, 0.04, 0.094), 0, -0.032, 0, pale, true, 0.25)
		for _, side in { -1, 1 } do
			piece(V(0.022, 0.03, 0.01), 0.022 * side, 0.026, -0.045, dark)
			piece(V(0.028, 0.026, 0.05), 0.035 * side, -0.064, 0, pale, true, 0.3)
		end
		piece(V(0.022, 0.016, 0.01), 0, -0.006, -0.045, dark)
		local tail = {}
		for k = 1, 4 do
			local s = 0.052 - k * 0.009
			tail[k] = block(anchor, V(s, s, s), pale, true, 0.3 + k * 0.15)
		end
		list[i] = { node = group, tail = tail, phase = i * TAU / 3 }
	end
	return function(t: number)
		local function path(a: number, i: number, when: number): (number, number, number)
			return cos(a) * 0.37, 0.18 + sin(when * 3 + i * 2) * 0.085, sin(a) * 0.37
		end
		for i, ghost in list do
			local a = -t * 1.45 + ghost.phase
			local x, y, z = path(a, i, t)
			-- лицом по ходу
			ghost.node.cf = CFrame.new(x, y, z) * CFrame.Angles(0, atan2(-sin(a), cos(a)), 0)
			for k, node in ghost.tail do
				local bx, by, bz = path(a + k * 0.2, i, t - k * 0.14)
				at(node, bx, by - 0.012 * k, bz)
			end
		end
	end
end

-- залпы салюта над головой
function HeadFx.fireworks(anchor)
	local bursts = {}
	for b = 1, 3 do
		local sparks = {}
		for i = 1, 14 do
			sparks[i] = block(anchor, V(0.031, 0.031, 0.031), C(1, 1, 1), true, 1)
		end
		bursts[b] = { sparks = sparks, trail = block(anchor, V(0.018, 0.075, 0.018), C(1.0, 0.85, 0.5), true, 1) }
	end
	return function(t: number)
		for b, burst in bursts do
			local clock = t * 0.72 + (b - 1) / 3
			local p, round = clock % 1, math.floor(clock)
			local x, z = (noise(round, b) - 0.5) * 0.5, (noise(round, b + 5) - 0.5) * 0.4
			local y = 0.46 + noise(round, b + 9) * 0.2
			local color = hue(noise(round, b + 13), 0.75, 1)
			local rise = math.min(p / 0.28, 1)
			at(burst.trail, x, 0.16 + (y - 0.16) * rise, z)
			burst.trail.alpha = if p < 0.28 then 0.1 else 1
			local open = math.clamp((p - 0.28) / 0.72, 0, 1)
			for i, node in burst.sparks do
				local a = i * 2.399
				local up = 1 - 2 * (i - 0.5) / #burst.sparks
				local flat = math.sqrt(1 - up * up)
				local r = 0.24 * (1 - (1 - open) ^ 3)
				node.cf = CFrame.new(x + cos(a) * flat * r, y + up * r - open * open * 0.1, z + sin(a) * flat * r)
					* CFrame.Angles(a, t * 4, 0)
				node.color = if i % 4 == 0 then C(1, 1, 0.92) else color
				node.alpha = if p < 0.28 then 1 else open * open
			end
		end
	end
end

-- зелёное пламя и кольцо изумрудных искр вокруг шеи
function HeadFx.emerald(anchor)
	local fire, ring = {}, {}
	for i = 1, 26 do
		fire[i] = block(anchor, V(0.08, 0.08, 0.08), C(0.3, 1, 0.3), true)
	end
	for i = 1, 12 do
		ring[i] = block(anchor, V(0.034, 0.06, 0.034), C(0.55, 1.0, 0.35), true)
	end
	local hot, mid, cold = C(0.88, 1.0, 0.6), C(0.1, 0.95, 0.25), C(0.0, 0.35, 0.22)
	return function(t: number)
		for i, node in fire do
			local seed = (i * 0.618) % 1
			local p = (t * (1.2 + 0.6 * seed) + i / #fire) % 1
			local angle = i * 2.4 + t * 2
			local r = (0.07 + 0.11 * ((i * 0.37) % 1)) * (1 - p * 0.6)
			node.cf = CFrame.new(cos(angle) * r, 0.27 + p * 0.46, sin(angle) * r) * CFrame.Angles(t * 4 + i, t * 3, 0)
			local s = 0.092 * (1 - p) + 0.018
			node.size = V(s, s * 1.6, s)
			node.color = if p < 0.35 then hot:Lerp(mid, p / 0.35) else mid:Lerp(cold, (p - 0.35) / 0.65)
			node.alpha = p * p * 0.75
		end
		for i, node in ring do
			local a = i / #ring * TAU - t * 2.6
			node.cf = CFrame.new(cos(a) * 0.3, -0.1 + sin(t * 5 + i) * 0.03, sin(a) * 0.3) * CFrame.Angles(t * 3 + i, a, pi / 4)
		end
	end
end

-- воронка пустоты: осколки по спирали втягиваются в ядро
function HeadFx.vortex(anchor)
	local shards = {}
	for i = 1, 30 do
		shards[i] = block(anchor, V(0.06, 0.02, 0.03), C(0.45, 0.1, 0.9), true)
	end
	local core = block(anchor, V(0.085, 0.085, 0.085), C(0.02, 0.0, 0.05))
	local glow = block(anchor, V(0.14, 0.14, 0.14), C(0.75, 0.35, 1.0), true, 0.75)
	local far, near = C(0.16, 0.0, 0.42), C(0.93, 0.66, 1.0)
	return function(t: number)
		local tilt = CFrame.new(0, 0.44 + sin(t * 1.6) * 0.02, 0) * CFrame.Angles(0.24, t * 0.4, 0.1)
		for i, node in shards do
			local p = (t * 0.55 + i / #shards) % 1
			local arm = (i % 3) / 3 * TAU
			local a = arm + p * 7 + t * 2.2
			local r = 0.34 * (1 - p) + 0.045
			node.cf = tilt * CFrame.new(cos(a) * r, (1 - p) * sin(i * 3 + t * 2) * 0.05, sin(a) * r) * CFrame.Angles(0, -a - pi / 2, 0)
			node.size = V(0.03 + 0.075 * (1 - p), 0.016, 0.014 + 0.028 * (1 - p))
			node.color = far:Lerp(near, p)
			node.alpha = if p < 0.12 then 1 - p / 0.12 else 0
		end
		core.cf = tilt * CFrame.Angles(t * 2, t * 3, 0)
		glow.cf = tilt * CFrame.Angles(-t * 1.5, t, pi / 4)
		local beat = 0.14 + 0.02 * sin(t * 6)
		glow.size = V(beat, beat, beat)
	end
end

-- корона северного сияния: занавес из лучей переливается всеми цветами
function HeadFx.aurora(anchor)
	local rays, stars = {}, {}
	local COUNT = 30
	for i = 1, COUNT do
		rays[i] = block(anchor, V(0.042, 0.14, 0.012), C(1, 1, 1), true, 0.3)
	end
	for i = 1, 8 do
		stars[i] = block(anchor, V(0.018, 0.018, 0.018), C(1, 1, 1), true)
	end
	return function(t: number)
		for i, node in rays do
			local k = i / COUNT
			local a = k * TAU + t * 0.45
			local wave = sin(k * TAU * 3 - t * 2.6)
			local h = 0.08 + 0.11 * (0.5 + 0.5 * sin(k * TAU * 5 + t * 3.4))
			local r = 0.26 + wave * 0.028
			node.size = V(0.044, h, 0.012)
			node.cf = CFrame.new(cos(a) * r, 0.25 + h / 2 + wave * 0.035, sin(a) * r) * CFrame.Angles(0, -a - pi / 2, 0)
			node.color = hue(0.56 + 0.22 * sin(k * TAU + t * 0.9), 0.82, 1)
		end
		for i, node in stars do
			local a = i * 2.399 - t * 0.7
			at(node, cos(a) * 0.34, 0.3 + 0.24 * noise(i, 3) + sin(t * 2 + i) * 0.03, sin(a) * 0.34)
			node.alpha = 0.5 + 0.5 * sin(t * 5 + i * 1.7)
		end
	end
end

function HeadFx.pulse(anchor)
	local bars = {}
	for i=1,20 do bars[i] = block(anchor,V(.012,.01,.012),C(.08,1,.79),true) end
	return function(t)
		for i,b in bars do
			local a = TAU*i/20
			local amp = .018+.17*math.max(0,cos(a*2-t*4))^10
			b.size = V(.015,amp,.015)
			at(b,.25*cos(a),.31+amp*.5,.25*sin(a))
		end
	end
end

function HeadFx.singularity(anchor)
	local core = block(anchor,V(.087,.087,.087),C(.025,0,.04))
	local sparks = {}
	for i=1,16 do sparks[i]=block(anchor,V(.011,.011,.085),C(1,.04,.16),true) end
	return function(t)
		local center = CFrame.new(0,.4+.022*sin(3*t),0)
		core.cf = center*CFrame.Angles(t,t*2,.7)
		for i,spark in sparks do
			local tilt = if i%2==0 then .51 else -.51
			spark.cf = center*CFrame.Angles(0,t,tilt)*CFrame.Angles(0,i*TAU/16+t*tilt*5,0)*CFrame.new(.196,0,0)
		end
	end
end

return HeadFx
