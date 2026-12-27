-- Звуки игры. Они синтезированы заранее (build/synth.luau) и лежат одним загруженным
-- файлом, а здесь только метка, по которой Audio находит в нём нужный отрезок
local Sounds = {}
local seen: { [string]: number } = {}

local function serial(value: any): string
	if type(value) == "table" then
		local out = {}
		for _, item in ipairs(value) do
			table.insert(out, serial(item))
		end
		return "{" .. table.concat(out, ",") .. "}"
	end
	return string.format("%g", value)
end

local function define(name: string, loop: boolean?)
	Sounds[name] = function(...)
		local args = {}
		for i = 1, select("#", ...) do
			args[i] = serial((select(i, ...)))
		end
		local key = name .. "|" .. table.concat(args, "|")
		-- у дробовика, мяса и шагов несколько вариантов с одними и теми же числами
		seen[key] = (seen[key] or 0) + 1
		return { key = key, variant = seen[key], loop = loop == true }
	end
end

for _, name in { "shot", "shotgun", "meat", "clicks", "hit", "shield_hit", "shield_break", "kickoff", "gulp",
	"shield_up", "whiz", "skull_drop", "skull_take", "perk_take", "slide", "step", "thud", "whoosh",
	"deagle", "kar", "smg", "lmg", "foley", "bolt", "brass", "finale",
	"ak", "burst", "vector", "pistol", "uzi", "minigun", "rail", "flame", "rocket", "thump", "bow", "crossbow", "swing",
	"explosion", "bounce", "arrow_hit", "blade_hit", "charge", "whirr", "creak" } do
	define(name)
end
define("wall_scrape", true)

return Sounds
