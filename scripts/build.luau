-- Собирает плейс из файлов репозитория: настройки (place/base.rbxl) + код (src) + карта (map)
--   build.bat              -> build/SkullDM.rbxl (старая копия уезжает в build/backup)
--   ... build.luau --check -> только проверка, твою копию не трогает
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local luau = require("@lune/luau")
local lib = require("./lib")

local check = table.find(process.args, "--check") ~= nil
local rojo = if process.os == "windows" then "tools/rojo.exe" else "tools/rojo"

local function make_dir(path)
	if not fs.isDir(path) then
		fs.writeDir(path)
	end
end
make_dir("build")

local result = process.exec(rojo, { "build", "default.project.json", "--output", "build/_code.rbxl" })
if not result.ok then
	error("rojo build failed:\n" .. result.stderr, 0)
end

local place = roblox.deserializePlace(fs.readFile("place/base.rbxl"))
local code = roblox.deserializePlace(fs.readFile("build/_code.rbxl"))
fs.removeFile("build/_code.rbxl")
for _, entry in lib.CODE do
	lib.find(code, entry.path):FindFirstChild("SkullDM").Parent = lib.find(place, entry.path)
end

local map = place:GetService("Workspace"):FindFirstChild("Map")
assert(map, "place/base.rbxl has no Workspace.Map folder")
local districts, names = lib.file_districts()
for _, name in names do
	districts[name].Parent = map
end

-- проверки: синтаксис всех скриптов и номера ящиков
local problems = {}
for key, source in lib.place_scripts(place) do
	local ok, message = pcall(luau.compile, source)
	if not ok then
		table.insert(problems, `syntax error in {key}: {message}`)
	end
end
local crates = {}
for _, item in map:GetDescendants() do
	local id = item:IsA("BasePart") and item:GetAttribute("Crate")
	if id then
		if crates[id] then
			table.insert(problems, `two crates share the number {id}: {crates[id]} and {item:GetFullName()}`)
		end
		crates[id] = item:GetFullName()
	end
end
if #problems > 0 then
	error("BUILD FAILED\n" .. table.concat(problems, "\n"), 0)
end

local out = if check then "build/check.rbxl" else "build/SkullDM.rbxl"
if not check and fs.isFile(out) then
	make_dir("build/backup")
	local stamp = os.date("%Y%m%d-%H%M%S")
	fs.copy(out, `build/backup/SkullDM-{stamp}.rbxl`)
	print(`Previous copy saved to build/backup/SkullDM-{stamp}.rbxl`)
end
fs.writeFile(out, roblox.serializePlace(place))

if not check then
	-- запоминаем, из чего собрана копия: export-map по этому поймёт, что ты менял сам
	local record = { districts = {}, scripts = {} }
	for _, name in names do
		record.districts[name] = lib.fingerprint(map:FindFirstChild(name))
	end
	for key, source in lib.place_scripts(place) do
		record.scripts[key] = serde.hash("sha256", source)
	end
	fs.writeFile("build/SkullDM.manifest.json", serde.encode("json", record, true))
end

print(`OK: {out} ({#names} map districts)`)
