-- Original competitive outfits. IDs and order are persistent.
local rgb,V = Color3.fromRGB,Vector3.new
local coal,black,ice = rgb(27,30,37),rgb(9,10,14),rgb(232,242,251)
local function outfit(id,name,tier,shape,body,trim,signal,about)
	local function head(m,_,k)
		if shape=="runner" then
			k.box(m.head,V(.269,.092,.271),V(0,.222,0),body)
			k.box(m.head,V(.246,.013,.126),V(0,.195,-.139),trim,{rx=-.13})
		elseif shape=="helmet" then
			k.box(m.head,V(.297,.108,.303),V(0,.23,.012),body)
			k.box(m.head,V(.264,.034,.256),V(0,.298,.012),trim)
			k.box(m.head,V(.072,.057,.032),V(0,.243,-.153),black,{metal=true})
		elseif shape=="hood" then
			k.box(m.head,V(.294,.08,.29),V(0,.247,.009),body)
			k.box(m.head,V(.281,.218,.088),V(0,.122,.115),body)
			for _,s in {-1,1} do k.box(m.head,V(.047,.24,.247),V(s*.131,.11,.015),body,{rz=-s*.12}) end
		else
			k.box(m.head,V(.25,.041,.249),V(0,.238,0),body)
			k.box(m.head,V(.015,.006,.234),V(0,.261,0),signal)
		end
		for _,s in {-1,1} do
			k.box(m.head,V(.032,.086,.084),V(.143*s,.131,.018),trim)
			k.box(m.head,V(.009,.051,.041),V(.163*s,.131,.018),signal)
		end
	end
	local function face(m,_,k)
		k.box(m.head,V(.245,.112,.049),V(0,.064,-.107),trim)
		if shape=="runner" then
			k.eyes(signal,false,.061)
		elseif shape=="helmet" then
			for _,s in {-1,1} do
				k.box(m.head,V(.111,.062,.032),V(s*.063,.153,-.131),black)
				k.box(m.head,V(.085,.028,.009),V(s*.063,.154,-.151),signal,{metal=true})
			end
		elseif shape=="hood" then
			for _,s in {-1,1} do
				k.box(m.head,V(.084,.014,.009),V(s*.05,.146,-.125),signal,{rz=s*.26,neon=true})
				k.box(m.head,V(.014,.054,.009),V(s*.039,.071,-.135),body,{rz=s*.38})
			end
		else
			k.box(m.head,V(.251,.078,.024),V(0,.143,-.126),black)
			k.box(m.head,V(.206,.012,.008),V(0,.149,-.142),signal,{neon=true})
		end
	end
	local function top(m,_,k)
		if shape=="helmet" then
			k.box(m.chest,V(.33,.216,.063),V(0,.364,-.131),trim)
			for i=-1,1 do k.box(m.chest,V(.085,.108,.032),V(i*.098,.321,-.176),body) end
			k.box(m.chest,V(.117,.023,.012),V(.069,.43,-.17),signal)
		elseif shape=="runner" then
			for _,s in {-1,1} do
				k.stripes(m.arms[if s<0 then 1 else 2][1],signal)
				k.box(m.chest,V(.029,.233,.014),V(s*.102,.375,-.119),signal,{rz=-.37*s})
			end
		elseif shape=="hood" then
			k.box(m.chest,V(.38,.063,.272),V(0,.48,0),trim)
			k.box(m.chest,V(.075,.29,.04),V(.03,.347,-.129),trim,{rz=-.64})
			k.box(m.chest,V(.056,.05,.023),V(.034,.359,-.159),signal,{rz=-.64})
		else
			for i=1,3 do
				k.box(m.chest,V(.38,.049,.245),V(0,.276+i*.055,0),trim)
			end
			k.box(m.chest,V(.016,.14,.012),V(-.104,.391,-.129),signal,{neon=true})
		end
	end
	local function back(m,_,k)
		k.box(m.chest,V(.218,.254,.067),V(0,.347,.137),trim)
		for _,s in {-1,1} do
			k.box(m.chest,V(.02,.15,.014),V(.05*s,.345,.177),signal,{rz=s*.23})
		end
	end
	local function hands(m,_,k)
		for _,arm in m.arms do k.band(arm[2],.128,.128,0,0,.42,trim) end
	end
	local function legs(m,_,k)
		for i,leg in m.legs do
			if shape=="runner" then
				k.band(leg[1],.012,.045,if i==1 then -.106 else .106,0,.95,signal)
			else
				k.band(leg[1],.218,.238,0,0,.27,trim)
			end
		end
	end
	local function shoes(m,_,k)
		for _,leg in m.legs do k.box(leg[3],V(.201,.025,.173),V(0,0,.061),signal) end
	end
	return {id=id,name=name,case=tier,about=about,collection="sweat",parts={
		head={name.." / Headgear",{covers=true,swatch=body,build=head}},
		face={name.." / Mask",{skin=body,swatch=signal,build=face}},
		top={name.." / Shell",{jacket=body,sleeve=body,belt=trim,build=top}},
		back={name.." / Pack",{swatch=trim,build=back}},
		hands={name.." / Gloves",{hands=trim,build=hands}},
		legs={name.." / Pants",{pants=body,build=legs}},
		shoes={name.." / Shoes",{shoe=trim,build=shoes}},
	}}
end

local function silhouette(id,name,level,color)
	return {id=id,name=name,level=level,about=`Reach level {level}.`,parts={
		head={name.." / Head",{covers=true,reward=true,swatch=color}},
		face={name.." / Face",{skin=color,swatch=color,solid=true}},
		top={name.." / Body",{jacket=color,sleeve=color}},
		back={name.." / Back",{swatch=color}},
		hands={name.." / Gloves",{hands=color}},
		legs={name.." / Legs",{pants=color}},
		shoes={name.." / Shoes",{shoe=color,solid=true}},
	}}
end

return {
	outfit("laner","Lane Eight","rare","runner",coal,black,ice,"Track stripes and a low cap."),
	outfit("checkpoint","Checkpoint","rare","helmet",rgb(97,92,76),coal,rgb(246,180,69),"Sand helmet and amber goggles."),
	outfit("chill","Cold Queue","rare","hood",rgb(171,181,189),ice,coal,"Frost shell with a crossbody strap."),
	outfit("split","Split Time","rare","runner",rgb(42,43,69),coal,rgb(153,255,86),"Lime track kit and midnight gloves."),
	outfit("breach","Breach","epic","helmet",black,rgb(49,54,60),rgb(255,66,46),"Graphite plates and twin red lenses."),
	outfit("pacer","Pacer","epic","visor",ice,rgb(144,162,183),rgb(33,255,231),"Ceramic ribs and a cyan visor."),
	outfit("null","Zero Ping","legendary","visor",black,rgb(25,17,37),rgb(198,84,255),"Violet slit and segmented armor."),
	outfit("hush","Hush","legendary","hood",black,coal,rgb(255,33,66),"Crimson gaze under a fitted hood."),
	silhouette("whiteout","Whiteout",30,rgb(255,255,255)),
	silhouette("blackout","Blackout",50,rgb(0,0,0)),
}
