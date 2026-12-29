-- Shared collision and client scenery, in metres relative to the arena floor.
local V, rgb = Vector3.new, Color3.fromRGB
local sand, chalk, sun = rgb(218,158,103), rgb(253,226,181), rgb(239,188,128)
local clay, shade, blue = rgb(204,73,43), rgb(56,48,54), rgb(20,114,139)
local wood, gold = rgb(137,86,60), rgb(244,181,62)
return function(room,box)
	local function detail(x,y,z,w,h,d,c)
		return box(x,y,z,w,h,d,c,true)
	end
	local function house(x,z,w,d,h,c)
		box(x,h/2,z,w,h,d,c)
		detail(x,h-.24,z,w+.32,.29,d+.32,chalk)
		detail(x,.3,z,w+.05,.6,d+.05,wood)
		for _,s in {-1,1} do
			local face=z+s*(d/2+.03)
			for j=-math.floor(w/6),math.floor(w/6) do
				local a=x+j*2.6
				detail(a,h-1.95,face,1.14,1.6,.09,shade)
				detail(a,h-2.78,face,1.44,.14,.3,chalk)
				for _,k in {-1,1} do detail(a+k*.68,h-1.95,face,.24,1.6,.13,blue) end
			end
			for j=-math.floor(d/6),math.floor(d/6) do
				detail(x+s*(w/2+.03),h-1.95,z+j*2.6,.09,1.55,1.05,shade)
			end
		end
	end
	local function gate(x,z,c)
		for _,s in {-1,1} do
			box(x+s*3.7,3,z,2.4,6,1.6,c)
			detail(x+s*3.7,3.15,z,2.6,.22,1.9,chalk)
			for j=0,5 do
				local w=2.5-math.sqrt(6.25-(j*.4)^2)+.04
				box(x+s*(2.5-w/2),3.4+j*.4,z,w,.4,1.6,c)
			end
		end
		box(x,5.8,z,5,.4,1.6,c)
		detail(x,6,z,10,.26,1.95,chalk)
	end
	local function cargo(x,z,h)
		box(x,h/2,z,2.5,h,2.5,wood)
		for _,k in {-1,1} do
			detail(x,h/2+k*(h/2-.16),z,2.55,.18,2.55,shade)
			detail(x+k*.93,h/2,z,.12,h+.04,2.55,sand)
		end
	end
	box(0,-.5,0,84,1,72,chalk)
	for _,s in {-1,1} do
		box(41*s,9.5,0,2,19,72,sand)
		box(0,9.5,35*s,82,19,2,sun)
		for j=-3,3 do
			house(11*j,39*s,10,7,15+(j*s+3)%4*2,if j%2==0 then clay else chalk)
			house(45*s,10*j,7,9,15+(j+3)%3*3,sun)
		end
		-- Split mid, with staggered archways and a flanking route behind each block.
		gate(s*3,s*13,if s>0 then blue else clay)
		house(s*12,12*s,8,12,8,sun)
		house(-s*12,13*s,10,10,6,sand)
		house(s*17,0,6,7,10,chalk)
		house(-s*6,25*s,13,5,6,sun)
		cargo(s*6,s*5,1.5)
		cargo(-s*15,s*24,2.4)
		cargo(s*34,-s*22,2.5)
		for _,x in {-34,-19,18,35} do
			table.insert(room.spawns,V(x,room.y+1.05,30*s))
		end
	end
	-- Central tiled fountain and watchtower.
	box(0,.52,0,5,1.04,5,blue)
	detail(0,1.05,0,4.6,.03,4.6,rgb(89,190,192))
	box(0,2,0,1.45,4,1.45,chalk)
	box(0,4,0,2.4,.4,2.4,clay)
	-- A narrow gold band makes the central fountain visible from both lanes.
	detail(0,3.67,0,1.5,.18,1.5,gold)
	detail(0,.84,0,5.04,.12,5.04,chalk)
	house(12,-24,5,5,16,sand)
	box(12,16.7,-24,4,1.4,4,blue)
	for _,s in {-1,1} do
		-- West covered passage; east open arcade.
		local x=s*28
		for _,z in {-10,10} do gate(x,z,if s<0 then sand else clay) end
		for _,k in {-1,1} do
			if s<0 then
				box(x+k*4,3,0,1.8,6,15,sand)
			else
				for _,z in {-5,0,5} do box(x+k*4,3,z,1.4,6,1.4,sun) end
			end
		end
		if s<0 then
			box(x,6,0,10,.5,20,sand)
			for _,z in {-6,0,6} do
				detail(x,5.7,z,2,.08,.45,gold)
			end
		else
			for z=-8,8,2 do box(x,6,z,9,.26,.45,wood) end
		end
		local z=-s*19
		local color=if s>0 then clay else blue
		box(x,1,z,11,2,8,sand)
		-- Flat site colours wrap around the platform. Keep the walking surface clear.
		for _,edge in {-1,1} do
			detail(x,1.66,z+4.015*edge,11,.4,.03,color)
			detail(x+5.515*edge,1.66,z,.03,.4,8,color)
			detail(x+4.95*edge,2.008,z,.18,.016,7.2,color)
			detail(x,2.008,z+3.51*edge,9.72,.016,.18,color)
		end
		for n=1,8 do box(x-3*s,n*.125,z-s*(12.5-n),4,n*.25,1,sun) end
		box(x+3*s,4,z,3,4,4,color)
		detail(x+3*s,5.86,z,3.08,.14,4.08,chalk)
		for _,side in {-1,1} do
			local wall=detail(x+3*s,4,z+side*2.03,2.8,3.2,.06,color)
			if wall then
				local gui=Instance.new("SurfaceGui")
				gui.Face=if side>0 then Enum.NormalId.Back else Enum.NormalId.Front
				gui.Parent=wall
				local label=Instance.new("TextLabel")
				label.Size=UDim2.fromScale(1,1)
				label.BackgroundTransparency=1
				label.Font=Enum.Font.GothamBlack
				label.TextScaled=true
				label.TextColor3=chalk
				label.Text=if s>0 then "A" else "B"
				label.Parent=gui
			end
		end
		cargo(x-4*s,-z,1.5)
		cargo(x-1.4*s,-z,2.6)
		cargo(36*s,2*s,1.7)
	end
end
