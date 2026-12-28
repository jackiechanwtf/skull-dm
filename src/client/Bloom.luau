-- Bloom: a pair of copper galleries around a sunken blossom court.
-- Dimensions are in movement metres. Only solid architecture enters the shared World.
local M = require(script.Parent.Mathx)
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb, pi, sin, cos = Color3.fromRGB, math.pi, math.sin, math.cos
local stone, pearl, cap = rgb(201,195,181), rgb(231,225,209), rgb(248,238,215)
local ash, ink, bronze = rgb(126,127,129), rgb(54,48,53), rgb(122,62,43)
local copper, ember, glow = rgb(180,82,46), rgb(230,130,62), rgb(255,215,148)
local moss, bark, pool = rgb(117,123,78), rgb(78,55,59), rgb(74,135,138)
local petals = {rgb(174,77,114),rgb(206,112,144),rgb(241,159,184),rgb(255,208,218)}
local smooth, rock, metal, neon = Enum.Material.SmoothPlastic, Enum.Material.Concrete, Enum.Material.Metal, Enum.Material.Neon

-- Scale the footprint, keeping climb heights and pickup dimensions intact.
local SCALE = math.sqrt(1.5)
local function ground(v)
	return V(v.X*SCALE,v.Y,v.Z*SCALE)
end

return function(world, room, crates)
	room.lobby = ground(V(-4.2,room.y+4.96,17))
	local server = game:GetService("RunService"):IsServer()
	local origin = CF(0,room.y,0)
	local seed = 3759
	local function rand()
		seed = seed*16807%2147483647
		return seed/2147483647
	end
	local function place(cf,size,color,solid,material,name)
		local at = origin*cf
		local hit = if solid then world:add(at,size) else nil
		if server then return nil,hit end
		local p = Instance.new("Part")
		p.Name = name or (if solid then "Stone" else "Detail")
		p.Size, p.CFrame = size*M.S, M.studs(at)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true,false,false,false
		p.Color,p.Material = color,material or (if solid then rock else smooth)
		p.CastShadow = solid or name=="Blossom"
		p.Parent = room.model
		return p,hit
	end
	local function part(cf,size,color,solid,material,name)
		return place(cf.Rotation+ground(cf.Position),ground(size),color,solid,material,name)
	end
	local function block(x,y,z,w,h,d,c,rot)
		return part(CF(x,y,z)*A(0,rot or 0,0),V(w,h,d),c,true)
	end
	local function trim(x,y,z,w,h,d,c,mat)
		return part(CF(x,y,z),V(w,h,d),c,false,mat)
	end
	local function light(p)
		if not p then return end
		local bulb=Instance.new("PointLight")
		bulb.Color=glow bulb.Range=18 bulb.Brightness=1.5 bulb.Parent=p
	end
	local function tree(x,y,z,k)
		local near = math.max(math.abs(x),math.abs(z))<60
		local root=CF(ground(V(x,y,z)))*A(0,rand()*6.28,0)
		local function limb(a,b,r,solid)
			local axis=(b-a).Unit
			local side=axis:Cross(if math.abs(axis.Y)>.9 then V(0,0,1) else V(0,1,0)).Unit
			local branch=CFrame.fromMatrix((a+b)*(.5*k),side,axis:Cross(side),axis)
			place(root*branch,V(r*k,r*k,(a-b).Magnitude*k+.08),bark,solid and near,rock)
		end
		-- A bent trunk with a broad lower branch, an offset middle tier and a light crown.
		local bend, fork=V(-.46,1.4,.09),V(.23,2.77,.16)
		limb(V(0,0,0),bend,.51,true)
		limb(bend,fork,.37,true)
		if server then return end
		local function bloom(at,w,h,d,c,angle)
			local bud=place(root*CF(at*k)*A(.055,angle,.065*sin(angle)),V(w,h,d)*k,c,false,smooth,"Blossom")
			local mesh=Instance.new("SpecialMesh")
			mesh.MeshType=Enum.MeshType.Sphere
			mesh.Parent=bud
		end
		local function bough(elbow,tip,angle,width)
			limb(fork,elbow,.218,false)
			limb(elbow,tip,.125,false)
			local side=V(cos(angle),0,-sin(angle))
			local reach=V(sin(angle),0,cos(angle))
			bloom(tip,width,.89,width*.73,petals[2],angle)
			bloom(tip+V(0,.35,0)-side*.14,width*.93,1.04,width*.68,petals[3],angle)
			if not near then return end
			bloom(tip+side*(width*.31)+reach*.3+V(0,.22,0),width*.59,.85,width*.46,petals[3],angle-.27)
			bloom(tip-side*(width*.14)+V(0,.76,0),width*.62,.62,width*.5,petals[4],angle+.24)
		end
		if near then
			for i=1,3 do
				local a=i*2.094
				limb(V(-.125,.36,.025),V(cos(a)*.78,0,sin(a)*.78),.16,false)
			end
		end
		bough(V(-1.48,2.65,.62),V(-2.01,3.35,.95),-.35,3.54)
		bough(V(1.63,3.12,.28),V(2.24,3.86,.42),.34,3.29)
		bough(V(.06,3.3,-1.26),V(-.43,4.12,-1.79),1.18,3.33)
		bough(V(.49,4.04,.21),V(.11,4.98,.25),-.14,3.83)
	end
	local function arc(x,z,r,start,span,count,bottom,h)
		local step=span/count
		local w=2*(r+.64)*math.tan(math.abs(step)/2)+.015
		for i=1,count do
			local cf=CF(x,bottom,z)*A(0,start+(i-.5)*step,0)*CF(0,0,r)
			part(cf*CF(0,h/2,0),V(w,h,1.1),stone,true)
			part(cf*CF(0,h-.12,0),V(w+.03,.24,1.16),cap,false)
			for _,side in {-1,1} do
				part(cf*CF(0,h*.53,.56*side),V(w,h*.32,.085),copper,false,metal)
				part(cf*CF(0,h*.69,.612*side),V(w,.055,.045),glow,false,neon)
			end
		end
	end
	local function rampBetween(a,b,width)
		a,b,width=ground(a),ground(b),width*SCALE
		local u=(b-a).Unit
		local across=u:Cross(V(0,1,0)).Unit
		local up=across:Cross(u)
		local cf=CFrame.fromMatrix((a+b)/2,across,up,-u)
		local len=(b-a).Magnitude
		place(cf*CF(0,-.22,0),V(width,.44,len+.06),pearl,true)
		for _,side in {-1,1} do
			place(cf*CF(side*(width/2-.16),.006,0),V(.16,.02,len+.025),copper,false,metal)
		end
	end
	local function terrace(x,z,w,h,d)
		block(x,h/2,z,w,h,d,stone)
		trim(x,h-.16,z,w+.04,.29,d+.04,cap)
		trim(x,.25,z,w+.03,.48,d+.03,ash)
	end
	-- Record intended pads first. Some ramps and walls are built after these calls.
	local pads={}
	local function crate(x,y,z)
		table.insert(pads,ground(V(x,y,z)))
	end

	local function clearPad(foot)
		local at=foot+V(0,room.y,0)
		-- Conservative bounds include the glowing bands and the damage shake.
		for _,b in world.boxes do
			if b.maxy>at.Y+.002 and b.miny<at.Y+2.55 and b.minx<at.X+.84 and b.maxx>at.X-.84
				and b.minz<at.Z+.84 and b.maxz>at.Z-.84 then return false end
		end
		for i=-1,1 do
			for j=-1,1 do
				local probe=at+V(i*.72,.25,j*.72)
				local floor=world:raycast(probe,probe-V(0,.5,0))
				if not floor or floor.normal.Y<.999 or math.abs(floor.position.Y-at.Y)>.005 then return false end
			end
		end
		local sides=0
		for _,dir in {V(1,0,0),V(-1,0,0),V(0,0,1),V(0,0,-1)} do
			local near=at+dir*1.35+V(0,.99,0)
			if world:fits(near,1.92,.41) and world:raycast(near,near-V(0,1.25,0)) then sides+=1 end
		end
		return sides>=2
	end
	local function addCrate(pad)
		local foot=pad
		if not clearPad(foot) then
			local found=false
			for _,r in {1,2,3,4} do
				for i=0,7 do
					local angle=i*pi/4
					foot=pad+V(cos(angle)*r,0,sin(angle)*r)
					if clearPad(foot) then found=true break end
				end
				if found then break end
			end
			if not found then
				warn("BLOOM: blocked crate pad",pad)
				return
			end
		end
		local pos=foot+V(0,.66,0)
		local size=V(1.32,1.32,1.32)
		local p,hit=place(CF(pos),size,bronze,true,metal,"BloomCrate")
		local id=#crates+1
		hit.crate=id
		crates[id]={at=pos+V(0,room.y,0),box=hit,reach=size.Magnitude/2+.3,part=p}
		if server then return end
		for _,side in {-1,1} do
			place(CF(pos+V(0,.51*side,0)),V(1.36,.1,1.36),ink,false).Parent=p
			place(CF(pos+V(0,0,.67*side)),V(.32,.32,.032),ember,false,neon).Parent=p
			place(CF(pos+V(.67*side,0,0)),V(.032,.32,.32),ember,false,neon).Parent=p
		end
	end

	-- Open roof with a high play limit for grapples. The two sides rotate by 180 degrees.
	world:add(origin*CF(0,-.55,0),ground(V(127,1.1,127)))
	trim(0,-.555,0,127,1.1,127,stone,rock)
	for x=-6,6 do
		for z=-6,6 do
			local floorColor=if (x+z)%2==0 then stone else rgb(193,187,172)
			trim(x*9.75,-.05,z*9.75,9.75,.1,9.75,floorColor,rock)
		end
	end
	world:add(origin*CF(0,24,0),ground(V(128,1,128)))
	for _,s in {-1,1} do
		world:add(origin*CF(63*SCALE*s,12,0),ground(V(1,24,127)))
		world:add(origin*CF(0,12,63*SCALE*s),ground(V(125,24,1)))
	end
	for _,s in {-1,1} do
		for i=-5,5 do
			local h=6+((i+4)*7%5)
			terrace(61*s,i*11,3.2,h,11)
			terrace(i*11,61*s,11,h,3.2)
			trim(59.36*s,2.4,i*11,.12,2.1,11,bronze,metal)
			trim(i*11,2.4,59.36*s,11,2.1,.12,bronze,metal)
			trim(59.28*s,3.47,i*11,.04,.055,11,glow,neon)
			trim(i*11,3.47,59.28*s,11,.055,.04,glow,neon)
		end

		-- High galleries over low flanking lanes. The central tunnel stays clear.
		local z=17*s
		for _,side in {-1,1} do
			local x=side*12
			trim(x,2.24,z-2.835*s,3.54,1.43,.07,bronze,metal)
			trim(x,2.98,z-2.873*s,3.58,.069,.061,glow,neon)
			for _,dz in {-1,1} do
				trim(x+side*1.81,1.8,z+dz*2.18,.08,3.45,.11,ash,metal)
			end
		end
		block(0,3.66,z,33,.68,5.6,pearl)
		for _,side in {-1,1} do
			trim(0,4.006,z+side*2.55,33,.02,.16,copper,metal)
			trim(0,3.64,z+side*2.824,33,.47,.07,copper,metal)
			trim(0,3.9,z+side*2.87,33,.052,.04,glow,neon)
			local x=side*12
			terrace(x,z,3.6,4,5.6)
			terrace(x,z+3.8*s,3.6,9,2)
			trim(x,6.65,z+4.83*s,3.54,2.24,.08,bronze,metal)
			trim(x,5.51,z+4.88*s,3.54,.065,.05,glow,neon)
			trim(x,6.6,z+2.76*s,3.45,2.2,.12,bronze,metal)
			light(trim(x,5.47,z+2.71*s,3.5,.09,.09,glow,neon))
			rampBetween(V(28.5*side,0,z),V(16.5*side,4,z),5.6)
			-- Spawn screens, exit lanes and elevated blossom beds.
			terrace(22*side,27*s,9,4.6,3)
			trim(22*side,4.62,27*s,8.5,.07,2.65,moss)
			tree(22*side,4.66,27*s,1.04)
			terrace(5.5*side,25.8*s,6,3.45,1.4)
			for _,face in {-1,1} do
				trim(5.5*side,2.15,(25.8+face*.72)*s,5.82,.94,.06,copper)
				trim(5.5*side,1.65,(25.8+face*.76)*s,5.82,.08,.05,glow,neon)
			end
			crate(8.7*side,0,20.7*s)
			crate(31*side,0,22*s)
			table.insert(room.spawns,V(19*side,room.y+1.05,32*s))
			table.insert(room.spawns,V(10.3*side,room.y+1.05,30*s))
		end
		terrace(0,33.6*s,5,7.8,4)
		trim(0,4.1,31.54*s,3.4,6.1,.14,bronze,metal)
		for j=-1,1 do
			trim(j*.62,4.3,31.45*s,.18,2.6-.54*math.abs(j),.06,glow,neon)
		end
		-- The curved outer run and the straight inner run meet at a jump gap.
		arc(20*s,0,9,s*pi/2-1.23,2.46,14,0,6.6)
		terrace(11.9*s,0,2.2,5.15,18)
		for _,side in {-1,1} do
			trim(11.9*s,2.58,side*9.02,1.94,4.96,.06,bronze,metal)
			trim(11.9*s,3.64,side*9.06,2,.075,.05,glow,neon)
		end
		trim(10.77*s,2.45,0,.1,2.4,17.92,copper,metal)
		trim(10.69*s,3.68,0,.06,.065,17.92,glow,neon)
		trim(13.04*s,1,0,.1,.33,17.95,bronze)
		terrace(18.9*s,1.6*s,4.2,2.45,6.2)
		trim(18.9*s,2.46,1.6*s,4,.06,6,moss)
		tree(18.9*s,2.51,1.6*s,1.24)
		crate(16*s,0,-5*s)
		crate(31*s,0,4*s)
		crate(6*s,4,z+1.83*s)
		table.insert(room.spawns,V(33*s,room.y+1.05,-10*s))
		-- Wide takeoffs from the pool to the inner wall. Two short transfers
		-- let a runner reverse direction or drop onto the bridge.
		terrace(5.8*s,8.35*s,2.8,1.44,2.9)
		terrace(8.15*s,8.35*s,1.9,2.92,2.9)
		terrace(9.95*s,8.35*s,1.7,4.38,2.9)
		arc(0,0,6.4,(if s==1 then 0 else pi)-.98,1.13,7,0,2.55)
		crate(-4.2*s,0,8.4*s)
	end

	local function deck(x,y,z,w,d)
		block(x,y-.34,z,w,.68,d,pearl)
		for _,s in {-1,1} do
			trim(x,y-.36,z+s*(d/2+.015),w,.45,.05,bronze,metal)
			trim(x+s*(w/2+.015),y-.36,z,.05,.45,d,bronze,metal)
			trim(x,y-.14,z+s*(d/2+.046),w,.048,.03,glow,neon)
		end
	end
	-- Open-sided gatehouses. Roofs form a second transfer above the bridge runners.
	for _,s in {-1,1} do
		for _,t in {-1,1} do
			local x=12*t
			terrace(x,13.07*s,3.55,9,1.58)
			deck(x,9,16.98*s,5.25,9.7)
			deck(x,5.15,10.64*s,2.2,3.32)
			trim(x,6.45,12.24*s,3.39,1.35,.1,copper,metal)
			trim(x,5.75,12.19*s,3.41,.074,.04,glow,neon)
			block(x+2*t,10.26,18*s,1.15,2.52,3.8,pearl)
			trim(x+1.4*t,10.36,18*s,.08,1.03,3.78,bronze,metal)
			trim(x+1.36*t,10.90,18*s,.065,.074,3.8,glow,neon)
			-- Keep the low lane open under the roof shortcut.
			deck(9*t,4.56,11.67*s,2.6,3.48)
			block(9.23*t,1.94,11.67*s,1.55,3.88,2.1,stone)
			deck(15.7*t,9,20.87*s,2.15,1.92)
			deck(16.4*t,5.55,22.58*s,3.3,2.85)
			deck(19.2*t,7.23,22.58*s,2.3,2.85)
			block(19.2*t,3.275,22.58*s,1.35,6.55,1.95,stone)
			block(16.2*t,2.435,22.58*s,1.12,4.87,1.95,stone)
			trim(19.2*t,4.3,21.57*s,1.28,3.2,.09,bronze,metal)
			-- Two paths on the side viaduct: climb one edge and descend the other.
			rampBetween(V((43-2.65*s)*t,5,-4.8*s),V((43-2.65*s)*t,10,9*s),2.56)
			deck(43*t,10,12*s,13.6,6)
			block(48.9*t,5,12*s,1.7,10,6,stone)
			trim(48*t,7,12*s,.13,2.3,5.85,copper,metal)
			trim(47.93*t,8.17,12*s,.065,.078,5.87,glow,neon)
			-- A corner pavilion shelters the garden and screens long diagonal shots.
			deck(48*t,10.3,48*s,14,14)
			for _,side in {-1,1} do
				terrace((48+side*5.8)*t,48*s,1.6,9.62,5.7)
				trim((48+side*5.8)*t,6.1,45.12*s,1.48,5.6,.09,bronze,metal)
			end
			terrace(48*t,53.8*s,5,9.62,1.6)
			block(48*t,11.24,53.8*s,5,1.88,1.6,pearl)
		end
	end

	-- Four outer courtyards, connected by two-level routes along each cardinal axis.
	for _,s in {-1,1} do
		-- Twin sweeping walls face one another across a jump lane.
		local axis=if s==1 then 0 else pi
		arc(0,32*s,12,axis-1.17,2.34,14,0,7.3)
		arc(0,32*s,17.4,axis-.94,1.88,12,0,4.2)
		arc(20*s,0,14.4,axis+pi/2-.88,1.76,12,0,8.2)
		deck(43*s,5,0,8,26)
		for _,t in {-1,1} do
			terrace(43*s,10*t,6,5,3.4)
			rampBetween(V(43*s,0,28*t),V(43*s,5,13*t),5.6)
			terrace(37*s,16*t,2.2,9.5,12)
			trim(35.85*s,6.2,16*t,.11,2.3,11.8,copper,metal)
			trim(35.78*s,7.38,16*t,.08,.085,11.8,glow,neon)
			terrace(52*s,14*t,4.8,6,9)
			crate(43*s,5,6.8*t)
			table.insert(room.spawns,V(54*s,room.y+1.05,23*t))

			local a=math.atan2(s,t)
			arc(29*s,29*t,13,a-.86,1.72,11,0,if s==t then 6.4 else 9.2)
			arc(29*s,29*t,18.3,a-.72,1.44,10,0,5.2)
			-- A high pavilion and an open underpass reached from the inner court.
			local h=if s==t then 8 else 6
			terrace(28*s,34*t,6,h/2,7)
			rampBetween(V(28*s,0,20*t),V(28*s,h/2,30.5*t),4.6)
			rampBetween(V(25*s,h/2,34*t),V(18.5*s,h,34*t),4.6)
			deck(15*s,h,40*t,7,17)
			rampBetween(V(15.1*s,h,31.5*t),V(15.1*s,9,21.83*t),2.86)
			terrace(15*s,46*t,5,h,3.6)
			terrace(17.7*s,34*t,1.6,h-.68,3.6)
			terrace(12.4*s,39*t,1.4,h+3,4)
			trim(13.13*s,h+1.6,39*t,.084,1.6,3.9,copper,metal)
			crate(29*s,h/2,36*t)
			crate(16.7*s,h,44*t)
			-- Roof garden and offset corner gates.
			terrace(48*s,48*t,7,3.2,7)
			trim(48*s,3.23,48*t,6.9,.06,6.9,moss)
			tree(48*s,3.28,48*t,.94)
			terrace(55.4*s,36*t,7.8,5.4,2.2)
			terrace(36*s,55.4*t,2.2,5.4,7.8)
			terrace(26*s,49*t,9,3.2,3.4)
			crate(50*s,0,39*t)
			table.insert(room.spawns,V(53*s,room.y+1.05,52*t))
			table.insert(room.spawns,V(24*s,room.y+1.05,54*t))
		end
		terrace(43*s,0,2.4,7,4.3)
		terrace(54*s,0,4.6,3.8,8)
		tree(54*s,3.8,0,1.08)
		terrace(0,55*s,12,3,3.4)
		crate(3*s,0,51.7*s)
		table.insert(room.spawns,V(8*s,room.y+1.05,55*s))
	end
	-- Central pool and tree.
	for i=0,15 do
		local cf=A(0,pi*i/8,0)
		part(cf*CF(0,.012,3.46),V(1.84,.025,2.15),pool,false,Enum.Material.Glass)
		part(cf*CF(0,.03,4.53),V(1.85,.065,.11),bronze,false,metal)
		part(cf*CF(0,1.1,2.28),V(1.08,2.2,.67),pearl,true)
		part(cf*CF(0,1.88,2.624),V(1.08,.13,.06),glow,false,neon)
	end
	block(0,1.1,0,3.94,2.2,3.94,stone)
	trim(0,2.22,0,3.66,.08,3.66,moss)
	if not server then
		for j=0,17 do
			local theta=j*2.4
			local d=4.8+(j%8)*.21
			part(CF(cos(theta)*d,.012,sin(theta)*d)*A(0,theta,0),V(.14,.03,.095),petals[2+j%3],false)
		end
	end
	tree(0,2.27,0,1.62)
	for i=1,4 do
		local theta=i*pi/2
		light(trim(2.62*cos(theta),1.9,2.62*sin(theta),.14,.14,.14,glow,neon))
	end
	for i,pos in room.spawns do room.spawns[i]=ground(pos) end
	if crates then
		for _,pad in pads do addCrate(pad) end
	end
	if server then return end
	-- Distant split spires and drifting fragments, outside the playable footprint.
	for i=1,20 do
		local angle=i*pi/10
		local r=89+rand()*15
		local x,z=cos(angle)*r,sin(angle)*r
		local h=10+rand()*23
		for j=1,3 do
			local w=3+rand()*6
			part(CF(x+rand()*7,h/2+rand()*6,z+rand()*7)*A(0,angle+.3,0),V(w,h,w),if j==1 then ash else pearl,false,rock)
		end
		if i%2==0 then
			local bed=11+rand()*4
			trim(x,bed/2,z,7,bed,7,stone,rock)
			tree(x,bed,z,1.9)
		end
		for j=1,4 do
			local size=.42+rand()*1.75
			part(CF(x+rand()*13-5,h+rand()*13,z+rand()*11-5)*A(0,angle,0),V(size,size,size),stone,false,rock)
		end
	end
end
