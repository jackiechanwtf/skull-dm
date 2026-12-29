-- Что клиент и сервер передают друг другу: флаги позы и плотный снимок всех бойцов
local Net = {}
Net.MANTLE = 2048
Net.FLIP, Net.ROLL = 4096, 8192

Net.SLIDE, Net.CROUCH, Net.AIR, Net.WALL, Net.WALL_RIGHT = 1, 2, 4, 8, 16
Net.SPRINT, Net.ENGAGED, Net.RELOAD, Net.GUARD, Net.DEAD, Net.SAFE = 32, 64, 128, 256, 512, 1024

local HEADER = 9 -- число бойцов и время сервера
local ENTRY = 32
-- ненадёжные пакеты Roblox ограничены примерно 900 байтами
Net.PER_PACKET = 28

local TAU = math.pi * 2

local function short(value: number): number
	return math.clamp(math.floor(value + 0.5), -32767, 32767)
end

local function angle(value: number): number
	return short(((value + math.pi) % TAU - math.pi) * 10000)
end

local function count16(value: number): number
	return math.clamp(math.ceil(value), 0, 65535)
end

function Net.pack(list, first: number, last: number, time: number): buffer
	local data = buffer.create(HEADER + (last - first + 1) * ENTRY)
	buffer.writeu8(data, 0, last - first + 1)
	buffer.writef64(data, 1, time)
	local at = HEADER
	for i = first, last do
		local a = list[i]
		buffer.writef64(data, at, a.id)
		buffer.writei16(data, at + 8, short(a.pos.X * 50))
		buffer.writei16(data, at + 10, short(a.pos.Y * 50))
		buffer.writei16(data, at + 12, short(a.pos.Z * 50))
		buffer.writei16(data, at + 14, angle(a.yaw))
		buffer.writei8(data, at + 16, math.clamp(math.floor(a.pitch * 80 + 0.5), -127, 127))
		buffer.writei16(data, at + 17, angle(a.model_yaw))
		buffer.writeu16(data, at + 19, a.flags)
		buffer.writeu8(data, at + 21, a.slot + 8 * math.clamp((a.run or 0) // 5, 0, 31))
		buffer.writei8(data, at + 22, math.clamp(math.floor(a.lean * 100 + 0.5), -127, 127))
		buffer.writeu16(data, at + 23, count16(a.hp))
		buffer.writeu16(data, at + 25, count16(a.shield))
		buffer.writeu16(data, at + 27, count16(a.max_hp))
		buffer.writeu16(data, at + 29, count16(a.max_shield))
		buffer.writeu8(data, at + 31, math.clamp(math.ceil(a.guard or 0), 0, 255))
		at += ENTRY
	end
	return data
end

function Net.unpack(data: buffer)
	local out = {}
	local at = HEADER
	for i = 1, buffer.readu8(data, 0) do
		out[i] = {
			id = buffer.readf64(data, at),
			pos = Vector3.new(buffer.readi16(data, at + 8) / 50, buffer.readi16(data, at + 10) / 50, buffer.readi16(data, at + 12) / 50),
			yaw = buffer.readi16(data, at + 14) / 10000,
			pitch = buffer.readi8(data, at + 16) / 80,
			model_yaw = buffer.readi16(data, at + 17) / 10000,
			flags = buffer.readu16(data, at + 19),
			slot = buffer.readu8(data, at + 21) % 8,
			spree = buffer.readu8(data, at + 21) // 8,
			lean = buffer.readi8(data, at + 22) / 100,
			hp = buffer.readu16(data, at + 23),
			shield = buffer.readu16(data, at + 25),
			max_hp = buffer.readu16(data, at + 27),
			max_shield = buffer.readu16(data, at + 29),
			guard = buffer.readu8(data, at + 31),
		}
		at += ENTRY
	end
	return out, buffer.readf64(data, 1)
end

return Net
