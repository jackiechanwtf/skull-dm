-- Прогрессия вне боя: уровни и звания, ежедневная награда, задания дня, подарки за время.
-- Читают и клиент (что показать), и сервер (что выдать). Боевых цифр здесь нет
local C = Color3.new

local Meta = {}

Meta.XP = { kill = 50, head = 25, skull = 20, minute = 15, streak = 15 }
Meta.LEVEL_SKULLS = 3 -- черепа за каждый новый уровень
Meta.FRIEND_BONUS = 0.25 -- прибавка опыта за друга на сервере
Meta.FRIEND_MAX = 2

-- сколько опыта нужно, чтобы перейти с этого уровня на следующий
function Meta.need(level: number): number
	return 100 + 50 * (level - 1)
end

-- уровень, сколько набрано внутри него и сколько нужно до следующего
function Meta.level(xp: number): (number, number, number)
	local level, rest = 1, math.max(math.floor(xp), 0)
	while level < 999 and rest >= Meta.need(level) do
		rest -= Meta.need(level)
		level += 1
	end
	return level, rest, Meta.need(level)
end

Meta.RANKS = {
	{ 1, "ROOKIE", C(0.72, 0.75, 0.82) },
	{ 5, "HUNTER", C(0.42, 0.9, 0.45) },
	{ 10, "REAPER", C(0.3, 0.72, 1.0) },
	{ 20, "WARLORD", C(0.74, 0.45, 1.0) },
	{ 30, "SKULL LORD", C(1.0, 0.64, 0.16) },
	{ 50, "DEATHLESS", C(1.0, 0.24, 0.2) },
}

function Meta.rank(level: number): (string, Color3)
	local name, color = Meta.RANKS[1][2], Meta.RANKS[1][3]
	for _, rank in Meta.RANKS do
		if level >= rank[1] then
			name, color = rank[2], rank[3]
		end
	end
	return name, color
end

-- семь дней подряд; на седьмой ещё и скин, потом круг заново
Meta.DAILY = {
	{ xp = 100, skulls = 10 },
	{ xp = 130, skulls = 15 },
	{ xp = 160, skulls = 20 },
	{ xp = 200, skulls = 25 },
	{ xp = 250, skulls = 30 },
	{ xp = 300, skulls = 40 },
	{ xp = 500, skulls = 60, skin = true },
}

-- подарки за сыгранное сегодня время (минуты в матче)
Meta.GIFTS = {
	{ minutes = 5, xp = 100, skulls = 5 },
	{ minutes = 10, xp = 150, skulls = 10 },
	{ minutes = 20, xp = 250, skulls = 15 },
	{ minutes = 30, xp = 350, skulls = 20 },
	{ minutes = 45, xp = 450, skulls = 30 },
	{ minutes = 60, xp = 700, skulls = 50 },
}

-- задания дня: по одному из каждой группы. stat копит сервер
Meta.QUESTS = {
	easy = {
		{ id = "kills", stat = "kills", goal = 10, text = "Get 10 eliminations", xp = 250, skulls = 10 },
		{ id = "skulls", stat = "skulls", goal = 8, text = "Pick up 8 dropped skulls", xp = 220, skulls = 10 },
		{ id = "minutes", stat = "minutes", goal = 15, text = "Play for 15 minutes", xp = 220, skulls = 10 },
		{ id = "crates", stat = "crates", goal = 4, text = "Break 4 skull crates", xp = 200, skulls = 8 },
	},
	aim = {
		{ id = "heads", stat = "heads", goal = 4, text = "Land 4 headshot kills", xp = 300, skulls = 12 },
		{ id = "streak", stat = "streaks", goal = 2, text = "Get a 3-kill streak twice", xp = 350, skulls = 15 },
		{ id = "shotgun", stat = "shotgun", goal = 3, text = "Get 3 shotgun kills", xp = 300, skulls = 12 },
		{ id = "rifle", stat = "rifle", goal = 5, text = "Get 5 assault rifle kills", xp = 300, skulls = 12 },
	},
	move = {
		{ id = "air", stat = "air", goal = 3, text = "Get 3 kills while in the air", xp = 350, skulls = 15 },
		{ id = "slide", stat = "slide", goal = 2, text = "Get 2 kills while sliding", xp = 350, skulls = 15 },
		{ id = "wall", stat = "wall", goal = 1, text = "Get a kill from a wall ride", xp = 400, skulls = 20 },
	},
}

local BY_ID = {}
for _, group in Meta.QUESTS do
	for _, quest in group do
		BY_ID[quest.id] = quest
	end
end

function Meta.quest(id: string)
	return BY_ID[id]
end

-- какие три задания сегодня у этого игрока
function Meta.quests_for(day: number, user_id: number): { string }
	local seed = (day * 7919 + user_id % 9973) % 2147483647
	local out = {}
	for i, name in { "easy", "aim", "move" } do
		local group = Meta.QUESTS[name]
		seed = (seed * 48271 + i) % 2147483647
		table.insert(out, group[1 + seed % #group].id)
	end
	return out
end

-- номер суток: по нему меняются награды и задания
function Meta.day(now: number): number
	return math.floor(now / 86400)
end

return Meta
