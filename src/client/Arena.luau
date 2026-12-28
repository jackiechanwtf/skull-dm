local M=require(script.Parent.Mathx)
local V=Vector3.new
local R={names={"CITY","FREIGHT","REACTOR"}}
local rgb=Color3.fromRGB
function R.build(world)
	world.rooms={}
	for i=2,4 do
		local y=(i-1)*100
		local model=Instance.new("Model")
		model.Name=R.names[i] or "FIRING RANGE"
		local room={model=model,spawns={},y=y,targets={}}
		world.rooms[i]=room
		local base=rgb(39,44,55)
		local light=rgb(138,151,162)
		local accent=if i==2 then rgb(244,111,46) elseif i==3 then rgb(39,206,190) else rgb(255,182,40)
		local function box(x,h,z,w,t,d,color,decor)
			local pos=V(x,y+h,z)
			local s=V(w,t,d)
			if not decor then world:add(CFrame.new(pos),s) end
			if game:GetService("RunService"):IsServer() then return end
			local p=Instance.new("Part")
			p.Anchored=true p.CanCollide=false p.CanTouch=false p.CanQuery=false
			p.Size=s*M.S p.Position=pos*M.S p.Color=color
			p.Material=if decor then Enum.Material.Neon else Enum.Material.SmoothPlastic
			p.Parent=model
			return p
		end
		local b=if i==4 then 13 else 31
		box(0,-.5,0,b*2+2,1,b*2+2,light)
		box(0,14,0,b*2+2,1,b*2+2,base)
		for _,k in {-1,1} do
			box(b*k,7,0,1,14,b*2,base)
			box(0,7,b*k,b*2+1,14,1,base)
			box((b-.53)*k,3,0,.045,.18,b*2,accent,true)
			box(0,3,(b-.53)*k,b*2,.18,.045,accent,true)
			for _,a in {-1,1} do
				table.insert(room.spawns,V(k*(b-4),y+1.05,a*(b-4)))
			end
		end
		for x=-b+3,b-3,6 do
			box(x,13.43,0,.28,.08,b*1.94,rgb(224,239,255),true)
			box(x,.014,0,.055,.02,b*1.9,base,true)
		end
		if i==2 then
			for r=-2,2 do
				for z=-2,2 do
					if (z+r)%2~=0 then continue end
					local h=if r==0 then 2.4 else 3.4
					local w,d=if z==0 then 4 else 10,if z==0 then 10 else 4
					box(r*10,h/2,z*10,w,h,d,if r%2==0 then accent else rgb(44,91,126))
					for side=-1,1,2 do
						for a=-w/2+.5,w/2-.4,.8 do box(r*10+a,h/2,z*10+side*(d/2+.04),.07,h-.2,.09,base,true) end
					end
				end
			end
		elseif i==3 then
			box(0,2,0,8,4,8,base)
			box(0,7,0,3,10,3,accent)
			for _,k in {-1,1} do
				for _,a in {-1,1} do
					box(13*k,1.3,13*a,7,2.6,7,base)
					box(13*k,2.62,13*a,6.8,.04,6.8,accent,true)
					box(20*k,2,6*a,2,4,7,base)
					box(5*k,1,21*a,7,2,2,base)
				end
				for n=1,8 do box(0,n*.25,k*(12.5-n),6,n*.5,1,base) end
			end
		else
			for n,z in {-1,-6,-10} do
				local x=(n-2)*5
				local pos=V(x,y+1,z)
				local target={pos=pos,id=-n,hp=150,shield=0,flags=0,parts={},boxes={},dummy=true,present=true,dead=false}
				local function piece(dy,w,h,color,zone)
					local part=box(x,1+dy,z,w,h,.42,color,true)
					if part then table.insert(target.parts,part) end
					local hit=require(script.Parent.World).makeBox(CFrame.new(pos+V(0,dy,0)),V(w,h,.42))
					hit.zone=zone table.insert(target.boxes,hit)
				end
				piece(.68,.46,.46,accent,"head") piece(-.02,.76,.92,base,"body") piece(-.72,.47,.54,base,"body")
				function target:take_damage(v)
					self.hp=math.max(0,self.hp-v)
					if self.hp==0 then
						for _,p in self.parts do p.Transparency=.9 end
						task.delay(1.2,function() self.hp=150 for _,p in self.parts do p.Transparency=0 end end)
					end
				end
				table.insert(room.targets,target)
			end
		end
	end
end
function R.show(world,n)
	for id,room in world.rooms do room.model.Parent=if id==n then workspace else nil end
end
function R.advance(world,g)
	local dt=1/60
	g.vel-=V(0,10.5*dt,0)
	local nextPos=g.pos+g.vel*dt
	local hit=world:raycast(g.pos,nextPos)
	if hit then
		local norm=hit.normal
		local dot=g.vel:Dot(norm)
		g.pos=hit.position+norm*.09
		if dot<0 then
			g.vel=(g.vel-norm*dot)*.82-norm*dot*.62
			g.bounces+=1
			if g.bounces>=2 then return norm end
		end
	else g.pos=nextPos end
end
function R.landing(world,pos,normal)
	for _,step in {0,.45,.95,1.45} do
		local p=pos+normal*.52+V(0,step,0)
		if math.abs(p.X)<79 and math.abs(p.Z)<79 and p.Y> -10 and world:fits(p,1.92,.41) and not world:raycast(pos,p) then return p end
	end
end
function R.blade(origin,look,center,reach,world)
	local side=Vector3.new(look.X,0,look.Z)
	if side.Magnitude<.01 then side=look else side=side.Unit end
	local hit=nil
	for _,dy in {.25,.63,-.23,-.61} do
		local point=center+V(0,dy,0)
		local v=point-origin
		local forward=v:Dot(side)
		local vertical=math.abs(v.Y-look.Y*math.max(0,forward))
		if forward>=-.1 and (v.Magnitude<.72 or v:Dot(side)>.42*Vector3.new(v.X,0,v.Z).Magnitude)
			and v.Magnitude<=reach+.31 and vertical<1.04 and not world:raycast(origin,point) then hit=point break end
	end
	return hit
end
return R
