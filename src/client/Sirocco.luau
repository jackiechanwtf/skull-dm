-- Flat-shaded conversion of the supplied source/2.fbx. Coordinates are
-- centred on the layout, with FBX Z rotated onto the game's vertical axis.
local S = require(script.Parent.Mathx).S
local chunks = {require(script.Parent.SiroccoWest),require(script.Parent.SiroccoEast)}
local boundary = require(script.Parent.SiroccoBounds)
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local unit = 1/35.5
local palette = {
	rgb(226,202,165),rgb(155,160,161),rgb(197,164,119),rgb(96,83,79),
	rgb(213,152,99),rgb(239,204,150),rgb(233,176,112),rgb(85,65,56),
	rgb(155,91,47),rgb(178,113,61),rgb(61,52,48),rgb(81,59,48),
	rgb(232,211,178),rgb(232,211,178),rgb(226,202,165),rgb(226,202,165),
	rgb(22,91,111),rgb(183,54,33),rgb(255,230,174),rgb(233,165,49),
}
-- Source X, floor height, source -Y, all relative to the map centre.
local starts = {
	{-1590,0,-1110},{-1690,32,-2170},{-2000,32,-2380},{-1180,0,-1210},
	{360,-128,-1080},{930,96,-1440},{1550,96,-1640},{1760,0,-870},
	{1740,0,-270},{1330,0,180},{990,0,800},{720,0,1340},
	{380,0,1910},{-100,0,1190},{-260,0,740},{-1180,128,1730},
	{-1600,0,880},{-1330,32,-80},{-50,-128,-740},
}

return function(world,room)
	local server = game:GetService("RunService"):IsServer()
	local origin = V(0,room.y,0)
	local thick = .065
	local function draw(kind,cf,size,color)
		if server then return end
		local p = Instance.new(if kind==1 then "Part" else "WedgePart")
		p.Anchored,p.CanCollide,p.CanTouch,p.CanQuery = true,false,false,false
		p.Material,p.Color = Enum.Material.SmoothPlastic,palette[color]
		p.Size,p.CFrame = size*S, cf.Rotation + cf.Position*S
		p.Parent = room.model
	end
	-- Painted details are client-only. Stand the trim clear of the face.
	local function trim(cf,w,h,color)
		draw(1,cf*CF(0,0,.014),V(w,h,.018),color)
	end
	local function frame(cf,w,h,door)
		local line = if door then .10 else .074
		for _,s in {-1,1} do
			trim(cf*CF(0,s*(h-line)/2,0),w,line,11)
			trim(cf*CF(s*(w-line)/2,0,0),line,h-2*line,11)
		end
		if door then
			for _,s in {-1,1} do trim(cf*CF(0,s*h*.21,0),w-2*line,line,8) end
		else
			local dx,dy=w-.25,h-.25
			trim(cf*CFrame.Angles(0,0,math.atan2(dy,dx)),math.sqrt(dx*dx+dy*dy),line,11)
		end
	end
	-- Block lettering on each site stays legible without external textures.
	local function site(x,y,z,letter,color)
		local base=CF(origin+V(x,y,z)*unit)*CFrame.Angles(-math.pi/2,0,0)
		for _,s in {-1,1} do
			trim(base*CF(0,s*1.67,0),3.48,.14,color)
			trim(base*CF(s*1.67,0,0),.14,3.2,color)
		end
		local glyph=if letter=="A" then {"01110","10001","10001","11111","10001","10001","10001"}
			else {"11110","10001","10001","11110","10001","10001","11110"}
		for i,row in glyph do
			for a,run in row:gmatch("()(1+)") do
				trim(base*CF((a-3+(#run-1)/2)*.32,(4-i)*.32,0),#run*.32,.32,color)
			end
		end
	end
	-- The B window has a continuous sill, clear jambs and a crate run-up.
	local function block(x,y,z,w,h,d,color)
		local cf=CF(origin+V(x,y,z)*unit)
		local size=V(w,h,d)*unit
		world:add(cf,size)
		draw(1,cf,size,color)
	end
	block(-991,121,-1520,66,14,160,13)
	block(-991,238,-1520,66,8,160,13)
	for _,s in {-1,1} do
		block(-991,181,-1520+s*79,65.9,105.8,3,13)
	end
	-- Step heights stay below one standard jump (43 source units).
	for i=1,3 do
		block(-1248+(i-.5)*53,i*16,-1568,52.9,32*i,62,if i==2 then 10 else 9)
	end
	block(-900,120,-1510,115.9,16,148,13)
	block(-786,18,-1408,60,36,82,9)
	if not server then
		site(1216,96,-1510,"A",18)
		site(-1585,32,-1580,"B",17)
	end

	-- Each record is a rectangle or right triangle: material, centre,
	-- two local axes and the lengths of its two perpendicular sides.
	local function face(kind,color,x,y,z,ax,ay,az,bx,by,bz,w,h)
		local centre = origin+V(x,y,z)*unit
		local a,b = V(ax,ay,az).Unit,V(bx,by,bz).Unit
		local normal = a:Cross(b).Unit
		b = normal:Cross(a)
		w,h = w*unit,h*unit
		if kind==1 then
			local cf = CFrame.fromMatrix(centre-normal*(thick/2),a,b,normal)
			local size = V(w,h,thick)
			world:add(cf,size)
			draw(kind,cf,size,color)
			if not server and math.abs(normal.Y)<.01 and w>1.15 and h>1.15 then
				local door=color==12
				if door or ((color==9 or color==10) and w<3.7 and h<3.7) then
					frame(cf*CF(0,0,thick/2),w,h,door)
				end
			end
			return
		end
		-- The high edge of a Roblox wedge is at local +Z.
		-- Keep the exposed side flush with the neighbouring rectangles.
		-- Kind 3 is wound in the opposite direction to kind 2.
		local cf = CFrame.fromMatrix(centre,normal,a,b)*CF(if kind==2 then -thick/2 else thick/2,0,0)
		draw(kind,cf,V(thick,h,w),color)
		-- The shared capsule solver uses oriented boxes. Approximate just
		-- the triangle's diagonal in thin strips along its shorter side.
		local count = math.ceil(math.min(w,h)/.20)
		for j=1,count do
			local t = (j-.5)/count
			local height = if h<=w then h/count else h*t
			local width = if h<=w then w*(1-t) else w/count
			local dy = if h<=w then h*(t-.5) else (height-h)*.5
			local dz = if h<=w then (w-width)*.5 else w*(t-.5)
			world:add(cf*CF(0,dy,dz),V(thick,height,width))
		end
	end
	local values = table.create(13)
	for _,chunk in chunks do
		for row in chunk:gmatch("[^\r\n]+") do
			local i=0
			for n in row:gmatch("%S+") do i+=1 values[i]=tonumber(n) end
			face(table.unpack(values,1,13))
		end
	end
	-- Guard the outer contour where the source has open sky above the walls.
	for x,z,x2,z2 in boundary:gmatch("([%d%.%-]+) ([%d%.%-]+) ([%d%.%-]+) ([%d%.%-]+)") do
		local a=origin+V(tonumber(x),0,tonumber(z))*unit
		local b=origin+V(tonumber(x2),0,tonumber(z2))*unit
		world:add(CFrame.lookAt((a+b)*.5,b),V(.08,38,(b-a).Magnitude+.05))
	end
	world:add(CF(origin+V(0,19,0)),V(130,1,154))
	for _,p in starts do
		table.insert(room.spawns,origin+V(p[1],p[2],p[3])*unit+V(0,1.05,0))
	end
end
