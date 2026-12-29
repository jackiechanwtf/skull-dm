-- Flat-shaded conversion of the supplied source/2.fbx. Coordinates are
-- centred on the layout, with FBX Z rotated onto the game's vertical axis.
local S = require(script.Parent.Mathx).S
local chunks = {require(script.Parent.SiroccoWest),require(script.Parent.SiroccoEast)}
local boundary = require(script.Parent.SiroccoBounds)
local V, CF, rgb = Vector3.new, CFrame.new, Color3.fromRGB
local unit = 1/35.5
local palette = {
	rgb(226,202,165),rgb(155,160,161),rgb(197,164,119),rgb(96,83,79),
	rgb(199,131,86),rgb(245,215,173),rgb(228,164,101),rgb(85,65,56),
	rgb(155,91,47),rgb(178,113,61),rgb(61,52,48),rgb(81,59,48),
	rgb(238,218,182),rgb(208,181,155),rgb(229,201,158),rgb(192,168,143),
	rgb(15,100,111),rgb(197,57,34),rgb(255,232,177),rgb(235,162,43),
	rgb(35,63,73),rgb(76,154,151),rgb(160,77,52),rgb(253,243,210),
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
		p.Material = if color == 19 then Enum.Material.Neon elseif color == 9 or color == 10 or color == 12 then Enum.Material.Wood
			elseif color == 2 or color == 3 then Enum.Material.Slate
			elseif color >= 17 then Enum.Material.SmoothPlastic else Enum.Material.Sandstone
		p.Color = palette[color]
		p.CastShadow = math.min(size.X,size.Y,size.Z) > .035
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
	-- Ceramic bands and inset shutters follow the local axes of intact façades.
	local function facade(cf,w,h,x,z)
		local cool = x < 0
		local ink = if cool then 17 else 23
		local rim = if cool then 22 else 20
		local top = cf*CF(0,h/2-.16,0)
		trim(top,w-.06,.24,ink)
		trim(top*CF(0,-.17,0),w-.06,.055,24)
		draw(1,top*CF(0,.1,.049),V(w-.05,.075,.105),13)
		local seed = math.floor(math.abs(x/16+z/32))
		local siteWall = (z < -1100 and math.abs(x)>820)
		if siteWall or seed%4==0 then
			local foot = cf*CF(0,-h/2+.24,0)
			trim(foot,w-.05,.42,ink)
			trim(foot*CF(0,.27,0),w-.05,.064,rim)
			-- A small painted ceramic rosette breaks up the long solid walls.
			local badge = cf*CF(w*.35,0,.03)*CFrame.Angles(0,0,math.pi/4)
			trim(badge,.6,.6,ink)
			trim(badge*CF(0,0,.021),.47,.47,24)
			trim(badge*CF(0,0,.042)*CFrame.Angles(0,0,math.pi/4),.31,.31,rim)
			trim(badge*CF(0,0,.063),.19,.19,ink)
		end
		if h < 4.4 or w < 4.6 or (not siteWall and seed%3 == 1) then return end
		local panel = cf*CF(0,h/2-1.47,.012)
		trim(panel,1.56,1.73,21)
		for _,s in {-1,1} do
			local wing = panel*CF(s*.36,0,.022)
			trim(wing,.65,1.57,ink)
			for j=-2,2 do
				trim(wing*CF(0,j*.26,.023),.55,.073,rim)
			end
			draw(1,panel*CF(.83*s,0,.05),V(.11,1.83,.14),13)
		end
		draw(1,panel*CF(0,-.93,.077),V(1.95,.13,.22),13)
		if siteWall then
			local lamp = panel*CF(-1.32,-.53,0)
			draw(1,lamp*CF(0,.25,.13),V(.08,.08,.28),11)
			draw(1,lamp*CF(0,0,.235),V(.16,.37,.16),19)
			for _,side in {-1,1} do draw(1,lamp*CF(0,side*.2,.235),V(.215,.054,.215),11) end
			draw(1,lamp*CF(0,0,.32),V(.025,.35,.025),11)
		end
		local awning = panel*CF(0,.94,.18)*CFrame.Angles(.28,0,0)
		for j=-3,3 do
			local cloth = if j%2==0 then 24 else ink
			draw(1,awning*CF(j*.28,0,0),V(.279,.05,.52),cloth)
			draw(1,awning*CF(j*.28,-.076,.24),V(.279,.106,.039),cloth)
		end
	end

	-- Block lettering on each site stays legible without external textures.
	local function site(x,y,z,letter,color)
		local base=CF(origin+V(x,y,z)*unit)*CFrame.Angles(-math.pi/2,0,0)
		for _,s in {-1,1} do
			trim(base*CF(0,s*1.67,0),3.48,.14,color)
			trim(base*CF(s*1.67,0,0),.14,3.2,color)
		end
		for i=0,3 do
			local corner = base*CFrame.Angles(0,0,i*math.pi/2)*CF(2.03,2.03,0)
			trim(corner*CF(-.35,0,0),.78,.08,24)
			trim(corner*CF(0,-.39,0),.08,.7,24)
			trim(corner*CF(-.22,-.22,0)*CFrame.Angles(0,0,.785),.15,.15,20)
		end
		for i=0,3 do
			local stripe = base*CFrame.Angles(0,0,i*math.pi/2)*CF(0,2.25,0)
			trim(stripe,2.12,.044,24)
			for _,side in {-1,1} do
				trim(stripe*CF(.11*side,.087,0)*CFrame.Angles(0,0,side*.53),.252,.054,color)
			end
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
				if b.Y > .99 and w>3.1 and h>3.2 and ((color>=5 and color<=7) or color==13 or color==14) then
					facade(cf*CF(0,0,thick/2),w,h,x,z)
				end
				local door=color==12
				if door or ((color==9 or color==10) and w<3.7 and h<3.7) then
					local plane = cf*CF(0,0,thick/2)
					frame(plane,w,h,door)
					if door and b.Y>.99 then
						trim(plane*CF(0,0,.02),.055,h-.2,8)
						for _,s in {-1,1} do
							trim(plane*CF(s*.13,-.1,.035),.066,.2,20)
						end
					end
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
