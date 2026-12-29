local load = require("./test-runtime")
local roblox = require("@lune/roblox")
local V, CF = roblox.Vector3, roblox.CFrame
local Weapon, Guns, Stance = load("Weapon"),load("Guns"),load("Stance")
local model = load("Stickman").new()
local values = load("Config").values
values.aim_view,values.cam_distance,values.cam_side,values.cam_shoulder = 2,2.1,.9,1
values.cam_height,values.fov,values.shake = .05,80,0
local player = {
	model=model, body={pos=V.zero,on_floor=true}, wall={blend=0,side=1},
	world=load("World").new(), utility={boost=0}, pivot_y=.78,
	pitch=0,yaw=0,slide_blend=0,lean_x=0,lean=0,land=0,
}
local spec = {fov=50}
local weapon=setmetatable({
	player=player,specs={rifle=spec},item={kind="rifle"},lobby="",ads_k=1,
	walk=0,fov_wide=80,side_now=.9,reload_blend=0,reload_t=0,
	cam_kick=V.zero,shake=0,punch=0,roll=0,
},Weapon)
for _,side in {-1,1} do
	values.cam_shoulder=side
	weapon.side_now=.9*side
	weapon:shake_camera(1/60)
	local camera=weapon:camera_cframe()
	assert(math.abs(camera.X*side-.774)<.001 and math.abs(camera.Z-1.386)<.001 and math.abs(camera.Y-.725)<.001)
	assert(camera.LookVector:Dot(V.new(0,0,-1))>.999)
	weapon.ads_k=0
	weapon:shake_camera(1/60)
	local hip=weapon:camera_cframe()
	assert(math.abs(hip.X*side-.9)<.001 and math.abs(hip.Z-2.1)<.001)
	weapon.ads_k=1
	player.world:add(CF.new(.75*side,.7,0),V.new(.1,2,3))
	player.world:add(CF.new(0,.7,1.1),V.new(3,2,.1))
	weapon:shake_camera(1/60)
	local blocked=weapon:camera_cframe()
	assert(math.abs(blocked.X*side-.5)<.001 and math.abs(blocked.Z-.85)<.001)
	player.world=load("World").new()
end
spec.sight="scope"
weapon:shake_camera(1/60)
assert(weapon.fp==1 and weapon:camera_cframe().Z==0)
spec.sight=nil
values.aim_view=1
weapon:shake_camera(1/60)
assert(weapon.fp==1)
for _,fps in {30,60,120} do
	model:acrobat("flip")
	local last=CF.identity
	for frame=1,fps do
		model:animate(1/fps,V.new(0,0,-9),0,0,1)
		local _,angle=last:ToObjectSpace(model.root.cf):ToAxisAngle()
		assert(math.abs(angle)<18/fps)
		last=model.root.cf
		if frame==math.floor(.28*fps) then
			assert(model.flipFold>.99 and last.UpVector.Y<-.9)
			for _,leg in model.legs do
				assert(leg[1].cf.Y>.08 and leg[3].cf.Y>-.4)
			end
		end
		if not model.trick then
			assert(frame/fps>=.559 and frame/fps<.56+1.01/fps)
			break
		end
	end
	assert(model.root.cf==CF.identity and model.flipFold==0)
end
print("Shoulder camera, scope, first person and flip timing passed")
local rifle=Guns.rifle(model.upper,roblox.Color3.new(1,1,1))
for _,sprinting in {true,false} do
	local _,poles=Stance.body("rifle",{t=0,sprint=sprinting,ready=1})
	model.poles=poles
	for i=1,60 do
		model:animate(1/60,V.new(0,0,if sprinting then -10 else 0),0)
		local pos,angles=Guns.sprint_pose(model.phase)
		rifle.node.cf=if sprinting then load("Mathx").euler(angles.X,angles.Y,angles.Z)+pos
			else model.upper.cf.Rotation:Inverse()+Guns.shoulder("rifle")
		Guns.keep_out(rifle,model,if sprinting then 0 else 1)
		model:hold(rifle.node,rifle.left_rest,rifle.right_rest)
		local upper,lower=model.arms[2][1].cf,model.arms[2][2].cf
		local support=Stance.support(sprinting,1,if sprinting then 0 else 1,if sprinting then 0 else 1)
		model:hold(rifle.node,rifle.left_rest,rifle.right_rest,support)
		assert(model.arms[2][1].cf==upper and model.arms[2][2].cf==lower)
		if sprinting then
			local left=model.arms[1]
			assert(left[1].cf.LookVector:Dot(left[2].cf.LookVector)<.8)
		end
		for _,arm in model.arms do
			local limit = if i<=8 then .41 else .35
			assert(arm[1].size.Z<limit and arm[2].size.Z<limit)
		end
	end
end
print("Rifle sprint and shoulder grip passed")
