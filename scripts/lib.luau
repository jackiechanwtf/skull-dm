-- Общие функции для build.luau и export-map.luau
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local fs = require("@lune/fs")

local lib = {}

-- куда Rojo кладёт каждую папку из src (как в default.project.json)
lib.CODE = {
	{ dir = "shared", path = { "ReplicatedStorage" } },
	{ dir = "server", path = { "ServerScriptService" } },
	{ dir = "client", path = { "StarterPlayer", "StarterPlayerScripts" } },
}

-- служебные свойства: Studio меняет их сама, это не правка
local SKIP = {
	Name = true, ClassName = true, Parent = true, Archivable = true, UniqueId = true,
	HistoryId = true, SourceAssetId = true, Capabilities = true, Sandboxed = true,
	-- вычисляются из других свойств или не хранятся в файле
	Position = true, Orientation = true, Rotation = true, WorldPivot = true, BrickColor = true,
	brickColor = true, formFactor = true, FormFactor = true, Elasticity = true, Friction = true,
	AssemblyLinearVelocity = true, AssemblyAngularVelocity = true, Velocity = true, RotVelocity = true,
	LocalTransparencyModifier = true, CollisionGroupId = true, RobloxLocked = true, archivable = true,
	Localize = true, BackgroundColor = true, BorderColor = true, Font = true, FontSize = true,
	TextColor = true, TextWrap = true,
}

local db = roblox.getReflectionDatabase()
local cache = {}

local function properties(class_name)
	if cache[class_name] then
		return cache[class_name]
	end
	local list, name = {}, class_name
	while name do
		local class = db:GetClass(name)
		if not class then
			break
		end
		for prop, info in class.Properties do
			if not SKIP[prop] and info.Scriptability == "ReadWrite" then
				table.insert(list, prop)
			end
		end
		name = class.Superclass
	end
	table.sort(list)
	cache[class_name] = list
	return list
end

local function text(value)
	local kind = typeof(value)
	if kind == "number" then
		return string.format("%.6g", value)
	elseif kind == "Vector3" then
		return string.format("%.4f,%.4f,%.4f", value.X, value.Y, value.Z)
	elseif kind == "CFrame" then
		local parts = { value:GetComponents() }
		for i, n in parts do
			parts[i] = string.format("%.4f", n)
		end
		return table.concat(parts, ",")
	elseif kind == "Instance" then
		return "->" .. value.Name
	end
	return tostring(value)
end

-- отпечаток объекта со всем содержимым: порядок детей не важен
function lib.fingerprint(inst)
	local out = { inst.ClassName, inst.Name }
	for _, prop in properties(inst.ClassName) do
		local ok, value = pcall(function()
			return inst[prop]
		end)
		if ok and value ~= nil then
			table.insert(out, prop .. "=" .. text(value))
		end
	end
	local attributes = {}
	for name, value in inst:GetAttributes() do
		table.insert(attributes, "@" .. name .. "=" .. text(value))
	end
	table.sort(attributes)
	table.move(attributes, 1, #attributes, #out + 1, out)
	local tags = inst:GetTags()
	table.sort(tags)
	table.insert(out, "#" .. table.concat(tags, ","))
	if inst:IsA("LuaSourceContainer") then
		table.insert(out, (inst.Source:gsub("\r\n", "\n")))
	end
	local children = {}
	for _, child in inst:GetChildren() do
		table.insert(children, lib.fingerprint(child))
	end
	table.sort(children)
	table.move(children, 1, #children, #out + 1, out)
	return serde.hash("sha256", table.concat(out, "\n"))
end

function lib.find(root, path)
	local node = root:GetService(path[1])
	for i = 2, #path do
		node = node:FindFirstChild(path[i])
	end
	return node
end

-- все скрипты плейса из папок SkullDM: { ["client/Hud"] = исходник }
function lib.place_scripts(place)
	local found = {}
	local function walk(node, prefix)
		for _, child in node:GetChildren() do
			local key = prefix .. "/" .. child.Name
			if child:IsA("LuaSourceContainer") then
				found[key] = (child.Source:gsub("\r\n", "\n"))
			end
			walk(child, key)
		end
	end
	for _, code in lib.CODE do
		local parent = lib.find(place, code.path)
		local folder = parent and parent:FindFirstChild("SkullDM")
		if folder then
			walk(folder, code.dir)
		end
	end
	return found
end

-- то же самое из файлов src
function lib.file_scripts()
	local found = {}
	local function walk(dir, prefix)
		for _, name in fs.readDir(dir) do
			local path = dir .. "/" .. name
			if fs.isDir(path) then
				walk(path, prefix .. "/" .. name)
			else
				local stem = name:match("^(.-)%.server%.luau$") or name:match("^(.-)%.client%.luau$")
					or name:match("^(.-)%.luau$")
				if stem then
					found[prefix .. "/" .. stem] = (fs.readFile(path):gsub("\r\n", "\n"))
				end
			end
		end
	end
	for _, code in lib.CODE do
		walk("src/" .. code.dir, code.dir)
	end
	return found
end

-- районы из папки map: { Bank = объект }
function lib.file_districts()
	local found, names = {}, {}
	for _, file in fs.readDir("map") do
		local name = file:match("^(.-)%.rbxmx$")
		if name then
			local ok, roots = pcall(roblox.deserializeModel, fs.readFile("map/" .. file))
			if not ok then
				error(`map/{file} is broken (merge conflict or bad edit): {roots}`, 0)
			end
			assert(#roots == 1, `map/{file} must contain exactly one root object`)
			roots[1].Name = name
			found[name] = roots[1]
			table.insert(names, name)
		end
	end
	table.sort(names)
	return found, names
end

return lib
