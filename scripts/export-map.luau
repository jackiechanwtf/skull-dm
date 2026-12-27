-- Переносит правки карты из сохранённого плейса в файлы map/<Район>.rbxmx
--   export-map.bat                  -> только показать, что отличается (ничего не пишет)
--   export-map.bat Bank Park        -> записать эти районы
--   export-map.bat --file X.rbxl    -> взять другой файл вместо build/SkullDM.rbxl
--   export-map.bat Bank --force     -> перезаписать район, даже если файл менял кто-то ещё
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local lib = require("./lib")

local file, force, wanted = "build/SkullDM.rbxl", false, {}
local i = 1
while i <= #process.args do
	local arg = process.args[i]
	if arg == "--file" then
		i += 1
		file = process.args[i]
	elseif arg == "--force" then
		force = true
	elseif arg ~= "--" then
		table.insert(wanted, arg)
	end
	i += 1
end
assert(file and fs.isFile(file), `no such place file: {file} (save your copy in Studio first)`)

local record_path = file:gsub("%.rbxlx?$", ".manifest.json")
local record = if fs.isFile(record_path) then serde.decode("json", fs.readFile(record_path)) else nil

local place = roblox.deserializePlace(fs.readFile(file))
local map = place:GetService("Workspace"):FindFirstChild("Map")
assert(map, "this place has no Workspace.Map")

local here, order = {}, {}
for _, district in map:GetChildren() do
	local name = district.Name
	assert(name:match("^[%w _%-]+$"), `district name "{name}": use latin letters, digits, spaces`)
	assert(not here[name], `two districts are called "{name}": rename one`)
	here[name] = district
	table.insert(order, name)
end
table.sort(order)

local files, file_names = lib.file_districts()
local state, now = {}, {}
for _, name in order do
	now[name] = lib.fingerprint(here[name])
	local saved = files[name] and lib.fingerprint(files[name])
	local built = record and record.districts[name]
	if not saved then
		state[name] = "new"
	elseif now[name] == saved then
		state[name] = "same"
	elseif not built then
		state[name] = "differs"
	elseif now[name] == built then
		state[name] = "stale"
	elseif saved == built then
		state[name] = "edited"
	else
		state[name] = "conflict"
	end
end

local explain = {
	new = "new district, has no file yet",
	differs = "differs from the file",
	stale = "you did not change it, the file is newer than your copy (run build.bat)",
	edited = "edited in your copy",
	conflict = "CONFLICT: you edited it and the file also changed",
}

if #wanted == 0 then
	local any = false
	for _, name in order do
		if state[name] ~= "same" then
			print(`  {name}: {explain[state[name]]}`)
			any = true
		end
	end
	for _, name in file_names do
		if not here[name] then
			print(`  {name}: is in map/ but not in this place (delete the file by hand if you meant it)`)
			any = true
		end
	end
	print(if any then "Nothing was written. To save districts: export-map.bat Name1 Name2" else "Map matches the files.")
else
	for _, name in wanted do
		local district = here[name]
		if not district then
			print(`  {name}: no such district in this place`)
		elseif state[name] == "same" then
			print(`  {name}: already up to date`)
		elseif state[name] == "stale" and not force then
			print(`  {name}: skipped, {explain.stale}`)
		elseif state[name] == "conflict" and not force then
			if not fs.isDir("build/conflicts") then
				fs.writeDir("build/conflicts")
			end
			fs.writeFile(`build/conflicts/{name}.rbxmx`, roblox.serializeModel({ district }, true))
			print(`  {name}: NOT written. Someone else changed this district.`)
			print(`      Your version is kept in build/conflicts/{name}.rbxmx. Run build.bat and redo your edit.`)
		else
			if state[name] == "differs" then
				print(`  {name}: no build record for this file - make sure nobody else changed this district`)
			end
			fs.writeFile(`map/{name}.rbxmx`, roblox.serializeModel({ district }, true))
			if record then
				record.districts[name] = now[name]
			end
			print(`  {name}: written to map/{name}.rbxmx`)
		end
	end
	if record then
		fs.writeFile(record_path, serde.encode("json", record, true))
	end
end

-- предупреждения о том, что этот экспорт НЕ переносит
local sources = lib.file_scripts()
for key, source in lib.place_scripts(place) do
	local edited = not record or record.scripts[key] ~= serde.hash("sha256", source)
	if source ~= sources[key] and edited then
		print(`WARNING: script {key} differs from src. Studio edits of scripts are NOT exported, copy them into src/.`)
	end
end
local allowed = {
	Workspace = { Map = true, Camera = true, Terrain = true },
	ReplicatedStorage = { SkullDM = true },
	ServerStorage = {},
	StarterGui = {},
	StarterPack = {},
	ReplicatedFirst = {},
}
for service_name, names in allowed do
	for _, child in place:GetService(service_name):GetChildren() do
		if not names[child.Name] then
			print(`WARNING: {service_name}.{child.Name} is outside Map and src, it is NOT saved anywhere.`)
		end
	end
end
local function lighting(root)
	local list = {}
	for _, child in root:GetService("Lighting"):GetChildren() do
		table.insert(list, lib.fingerprint(child))
	end
	table.sort(list)
	return table.concat(list)
end
if lighting(place) ~= lighting(roblox.deserializePlace(fs.readFile("place/base.rbxl"))) then
	print("WARNING: Lighting effects differ from place/base.rbxl, they are NOT exported.")
end
