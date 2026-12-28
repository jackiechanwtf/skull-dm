-- Город из Workspace.Map: по нему строятся столкновения и на клиенте, и на сервере
local Mathx = require(script.Parent.Mathx)
local World = require(script.Parent.World)

local S = Mathx.S

local function meters(cf: CFrame): CFrame
	return cf.Rotation + cf.Position / S
end

return function(map: Instance)
	local world = World.new()
	world.limit = 79.6 -- карта 160 на 160 м, дальше стены по краю ничего нет
	local data = {
		pads = {}, bot_spawns = {}, spawn = Vector3.new(0, 0.95, 20), spawns = {},
		crates = {}, bushes = {},
	}
	-- всё, что лежит в Workspace.Map. Блоки с включённым CanCollide это стены и пол
	for _, item in map:GetDescendants() do
		if not item:IsA("BasePart") then
			continue
		end
		if item:GetAttribute("Power") then
			table.insert(data.pads, { pos = item.Position / S, half = item.Size / S / 2, power = item:GetAttribute("Power"), inside = false })
		elseif item:GetAttribute("Bot") then
			table.insert(data.bot_spawns, meters(item.CFrame))
		elseif item:GetAttribute("Spawn") then
			table.insert(data.spawns, item.Position / S)
		elseif item:GetAttribute("Mud") then
			table.insert(world.mud, World.makeBox(meters(item.CFrame), item.Size / S))
		elseif item:GetAttribute("Bush") then
			table.insert(world.bushes, World.makeBox(meters(item.CFrame), item.Size / S))
			table.insert(data.bushes, item)
		elseif item:GetAttribute("Crate") then
			-- ящик: твёрдый блок, пока его не разбили
			local box = world:add(meters(item.CFrame), item.Size / S)
			box.crate = item:GetAttribute("Crate")
			data.crates[box.crate] = { at = item.Position / S, box = box, reach = item.Size.Magnitude / S / 2 + 0.3, part = item }
		elseif item.CanCollide then
			world:add(meters(item.CFrame), item.Size / S)
		end
	end
	data.spawn = data.spawns[1] or data.spawn
	require(script.Parent.Arena).build(world,data.crates)
 return world, data
end
