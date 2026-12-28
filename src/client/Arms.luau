-- Новый арсенал из блоков: модели, где их держат, обвесные крепления и прицельные точки.
-- Подключается из Guns и дописывает в него свои стволы
local Node = require(script.Parent.Node)
local Mathx = require(script.Parent.Mathx)

local V = Vector3.new
local C = Color3.new
local box = Node.box
local rotX, rotY, rotZ = Mathx.rotX, Mathx.rotY, Mathx.rotZ

local DARK = C(0.12, 0.12, 0.14)
local BLACK = C(0.07, 0.07, 0.08)
local STEEL = C(0.24, 0.25, 0.28)
local SILVER = C(0.66, 0.68, 0.73)
local WOOD = C(0.5, 0.26, 0.1)
local OLIVE = C(0.31, 0.36, 0.2)
local BRASS = C(0.85, 0.66, 0.26)
local GOLD = C(0.95, 0.68, 0.15)
local RED = C(0.85, 0.12, 0.1)
local CYAN = C(0.3, 0.95, 1.0)
local GREEN = C(0.3, 0.85, 0.4)
local PINK = C(1.0, 0.35, 0.6)
local PURPLE = C(0.7, 0.3, 1.0)
local ORANGE = C(1.0, 0.5, 0.08)
local WHITE = C(0.88, 0.9, 0.94)

return function(Guns, kit)
	local ANCHORS, FLOURISH = kit.ANCHORS, kit.FLOURISH
	local receiver, vents = kit.receiver, kit.vents

	local function group(parent, at: Vector3)
		local node = Node.new(parent)
		node.cf = CFrame.new(at)
		return node
	end

	local function turn(node, cf: CFrame)
		node.cf = node.cf * cf
		return node
	end

	-- светящийся блок: роль glass, чтобы раскраска оружия его не трогала
	local function neon(parent, size: Vector3, at: Vector3, color: Color3)
		local block = box(parent, size, at, color, "glass")
		block.material = Enum.Material.Neon
		return block
	end

	-- Общая сборка: руки на местах, магазин и рукоятка затвора (пустышки, если своих нет)
	local function done(parts, node, skin: Color3, hands)
		parts.node = node
		parts.mag_pos = parts.mag_pos or (if parts.mag then parts.mag.cf.Position else Vector3.zero)
		parts.mag = parts.mag or group(node, parts.mag_pos)
		parts.mag_size_block = parts.mag_size_block or V(0.06, 0.16, 0.09)
		parts.handle_pos = parts.handle_pos or V(-0.06, 0.03, 0.06)
		parts.handle = parts.handle or group(node, parts.handle_pos)
		parts.right_rest = parts.right_rest or Guns.RIGHT_HAND
		parts.left_rest = parts.left_rest or Guns.LEFT_HAND
		if hands.left then
			parts.left_style = hands.left
			parts.left_hand = Guns.hand(node, parts.left_rest, skin, table.unpack(hands.left))
		end
		if hands.right then
			parts.right_hand = Guns.hand(node, parts.right_rest, skin, table.unpack(hands.right))
		end
		parts.stock = parts.stock or {}
		parts.nose = parts.nose or {}
		return parts
	end

	local function pistol_grip(node, at: Vector3, color: Color3, lean: number?)
		turn(box(node, V(0.048, 0.118, 0.06), at, color, "wood"), rotX(lean or -0.3))
		box(node, V(0.018, 0.012, 0.085), at + V(0, 0.022, -0.075), color)
		box(node, V(0.018, 0.038, 0.012), at + V(0, 0.038, -0.115), color)
		box(node, V(0.012, 0.03, 0.012), at + V(0, 0.042, -0.065), color, "accent")
	end

	-- Штурмовые -------------------------------------------------------------

	function Guns.ak(parent, skin: Color3)
		local node = Node.new(parent)
		receiver(node, 0.09, 0.11, 0.42, 0, 0.02, DARK)
		vents(node, 0.088, 0.005, -0.35, 0.045, 0.035, 3)
		box(node, V(0.078, 0.03, 0.3), V(0, 0.068, 0.07), STEEL)
		local barrel = box(node, V(0.034, 0.034, 0.4), V(0, 0.02, -0.52), DARK)
		box(node, V(0.03, 0.03, 0.24), V(0, 0.062, -0.32), STEEL)
		box(node, V(0.084, 0.072, 0.2), V(0, -0.004, -0.3), WOOD, "wood")
		box(node, V(0.062, 0.036, 0.17), V(0, 0.06, -0.3), WOOD, "wood")
		box(node, V(0.068, 0.018, 0.18), V(0, 0.036, -0.29), DARK, "trim")
		box(node, V(0.052, 0.034, 0.076), V(0, 0.067, -0.14), STEEL)
		local nose = {
			box(node, V(0.012, 0.072, 0.016), V(0, 0.072, -0.7), DARK),
			box(node, V(0.046, 0.046, 0.04), V(0, 0.022, -0.7), DARK, "accent"),
			turn(box(node, V(0.05, 0.05, 0.055), V(0, 0.022, -0.755), STEEL, "accent"), rotZ(0.78)),
		}
		box(node, V(0.04, 0.032, 0.03), V(0, 0.096, -0.14), DARK, "accent")
		local stock = turn(box(node, V(0.07, 0.1, 0.25), V(0, -0.035, 0.36), WOOD, "wood"), rotX(-0.1))
		local plate = box(node, V(0.076, 0.135, 0.025), V(0, -0.052, 0.49), BLACK)
		pistol_grip(node, V(0, -0.115, 0.155), WOOD, -0.36)
		-- изогнутый рожок
		local mag = group(node, V(0, -0.075, -0.07))
		box(mag, V(0.058, 0.09, 0.1), V(0, -0.03, 0), C(0.55, 0.27, 0.1), "mod")
		turn(box(mag, V(0.058, 0.09, 0.1), V(0, -0.105, -0.022), C(0.55, 0.27, 0.1), "mod"), rotX(0.32))
		turn(box(mag, V(0.062, 0.08, 0.1), V(0, -0.172, -0.066), C(0.55, 0.27, 0.1), "mod"), rotX(0.66))
		return done({ mag = mag, mag_size_block = V(0.058, 0.24, 0.1), barrel = barrel, nose = nose, stock = { stock, plate },
			port = V(0.055, 0.035, 0.0), muzzle = V(0, 0.022, -0.8), handle_pos = V(0.055, 0.02, 0.02),
			left_rest = V(0, -0.07, -0.3), ext = { at = V(0, -0.23, -0.12), size = V(0.06, 0.09, 0.1) } },
			node, skin, { left = { "under", 0.042, 0.03 }, right = { "trigger", 0.025, -0.038 } })
	end

	function Guns.burst(parent, skin: Color3)
		local node = Node.new(parent)
		local body = C(.235,.26,.215)
		box(node,V(.096,.048,.185),V(0,.01,.062),DARK)
		box(node,V(.061,.053,.18),V(0,.042,.314),BLACK,"mod")
		for _,side in {-1,1} do
			box(node,V(.012,.019,.119),V(side*.044,.044,.058),BLACK)
			turn(box(node,V(.011,.037,.037),V(side*.046,-.016,.113),STEEL),rotX(.785))
		end
		receiver(node, 0.085, 0.11, 0.36, 0, 0.03, body)
		-- ручка для переноски с целиком
		box(node, V(.046,.023,.23), V(0,.128,.02), BLACK)
		for _, z in { -0.075, 0.115 } do
			box(node, V(0.028, 0.065, 0.03), V(0, 0.09, z), body)
		end
		box(node, V(0.04, 0.024, 0.022), V(0, 0.148, 0.11), BLACK, "accent")
		box(node,V(.084,.08,.252),V(0,.009,-.269),body,"mod")
		box(node,V(.074,.022,.23),V(0,-.035,-.265),DARK,"mod")
		box(node,V(.087,.012,.174),V(0,.019,-.27),STEEL,"mod")
		box(node,V(.086,.082,.016),V(0,.009,-.39),DARK,"mod")
		local barrel = box(node, V(0.03, 0.03, 0.3), V(0, 0.02, -0.53), DARK)
		local nose = {
			box(node, V(0.014, 0.09, 0.028), V(0, 0.075, -0.55), DARK),
			turn(box(node, V(0.012, 0.07, 0.02), V(0, 0.056, -0.515), DARK), rotX(0.7)),
			box(node, V(0.046, 0.046, 0.055), V(0, 0.02, -0.7), DARK, "accent"),
		}
		local stock = box(node, V(0.07, 0.11, 0.25), V(0, -0.018, 0.33), body, "mod")
		local plate = box(node, V(0.075, 0.145, 0.025), V(0, -0.036, 0.465), BLACK)
		box(node, V(.101,.008,.093), V(0,.023,.053), BRASS, "accent")
		pistol_grip(node, V(0, -0.11, 0.15), BLACK)
		local mag = group(node, V(0, -0.155, -0.065))
		turn(box(mag, V(0.056, 0.2, 0.088), Vector3.zero, STEEL), rotX(0.12))
		return done({ mag = mag, mag_size_block = V(0.056, 0.2, 0.088), barrel = barrel, nose = nose, stock = { stock, plate },
			port = V(0.055, 0.03, 0.0), muzzle = V(0, 0.02, -0.73), handle_pos = V(0, 0.072, 0.17),
			left_rest = V(0, -0.068, -0.27), ext = { at = V(0, -0.14, -0.018), size = V(0.058, 0.08, 0.09) } },
			node, skin, { left = { "under", 0.045, 0.026 }, right = { "trigger", 0.025, -0.038 } })
	end

	function Guns.vector(parent, skin: Color3)
		local node = Node.new(parent)
		local sand, edge = C(.68,.57,.405), C(.47,.385,.27)
		local graphite, iron = C(.145,.16,.18), C(.255,.275,.29)
		local rake = -.39
		local function panel(w,h,d,y,z,color,angle,role)
			return turn(box(node,V(w,h,d),V(0,y,z),color,role),rotX(angle or 0))
		end

		-- Continuous dark upper, recessed charging track and low rail.
		panel(.092,.066,.462,.045,-.07,graphite)
		panel(.095,.018,.158,.044,-.145,BLACK)
		panel(.098,.007,.084,.043,-.119,iron)
		panel(.061,.012,.444,.083,-.07,BLACK)
		for j=0,12 do
			panel(.062,.008,.019,.092,.127-j*.032,graphite)
		end
		panel(.014,.028,.016,.105,-.267,BLACK)
		panel(.048,.028,.019,.105,.119,BLACK)
		local barrel=panel(.043,.043,.115,.042,-.35,BLACK)
		local nose={
			panel(.057,.057,.032,.042,-.315,iron),
			panel(.052,.052,.074,.042,-.378,graphite),
			panel(.038,.038,.006,.042,-.418,BLACK),
		}

		-- The lower housing and magazine share the same rake.
		panel(.091,.058,.29,-.017,-.155,sand,0,"wood")
		panel(.084,.079,.055,-.0275,-.011,sand,0,"wood")
		panel(.084,.059,.049,-.102,-.135,sand,rake,"wood")
		panel(.089,.122,.119,-.094,-.067,sand,0,"wood")
		panel(.088,.112,.054,-.083,-.137,sand,rake,"wood")
		panel(.088,.155,.045,-.069,.006,sand,rake,"wood")
		panel(.09,.016,.164,-.15,-.047,edge,0,"wood")
		panel(.092,.079,.014,-.086,-.121,edge,rake)
		panel(.092,.049,.012,-.11,.002,graphite,rake)
		panel(.094,.021,.044,-.012,-.163,edge)
		for _,pos in {V(0,-.015,-.276),V(0,-.02,-.067),V(0,-.136,-.078),V(0,-.136,-.043)} do
			turn(box(node,V(.094,.009,.009),pos,STEEL),rotX(.785))
		end
		local mag = group(node,V(0,-.212,-.065))
		local insert = group(mag,Vector3.zero)
		insert.cf=rotX(rake)
		box(insert,V(.046,.203,.062),Vector3.zero,graphite)
		box(insert,V(.049,.116,.012),V(0,.01,-.013),DARK)
		box(insert,V(.053,.016,.069),V(0,-.102,0),BLACK)

		-- Front grip, open trigger guard and swept rear grip.
		panel(.071,.021,.091,-.057,-.252,DARK)
		local fore=group(node,V(0,-.067,-.252))
		box(fore,V(.043,.139,.046),V(0,-.066,0),graphite)
		box(fore,V(.051,.018,.052),V(0,-.132,0),DARK)
		panel(.057,.154,.055,-.059,.121,graphite,rake,"mod")
		panel(.061,.107,.035,-.065,.124,DARK,rake)
		panel(.059,.017,.058,-.133,.15,BLACK,rake)
		panel(.024,.012,.129,-.14,.093,DARK,-.15)
		panel(.038,.013,.112,.008,.038,DARK)
		panel(.014,.046,.011,-.01,.044,BLACK,.28)

		local stock={
			panel(.073,.064,.036,.044,.17,DARK),
			panel(.061,.049,.17,.047,.263,graphite,0,"mod"),
			panel(.055,.122,.036,-.02,.332,DARK,rake),
			panel(.047,.021,.094,-.073,.371,graphite),
			panel(.049,.021,.081,.013,.37,graphite),
			panel(.07,.158,.036,-.029,.412,BLACK),
			panel(.073,.014,.014,.011,.399,iron),
			panel(.064,.037,.009,.049,.248,DARK,rake),
			panel(.064,.037,.009,.049,.28,DARK,rake),
		}
		return done({
			mag=mag, mag_size_block=V(.046,.21,.062), magInsert=insert, fore=fore,
			ext={at=V(0,-.148,0),size=V(.046,.083,.062)},
			barrel=barrel,nose=nose,stock=stock,
			port=V(.05,.045,.02),muzzle=V(0,.042,-.421),handle_pos=V(-.059,.045,-.176),
			left_rest=V(0,-.133,-.252),right_rest=V(0,-.083,.132),
		},node,skin,{left={"grip",.022,-.024},right={"trigger",.028,-.028}})
	end

	-- Два ствола сразу -------------------------------------------------------

	local HALF = 0.27 -- от середины до каждого пистолета

	local function handgun(node, x: number, skin: Color3, uzi: boolean)
		local gun = group(node, V(x, 0, 0))
		local slide, mag
		if uzi then
			local blue, shell = C(.28,.36,.5), C(.195,.206,.266)
			box(gun,V(.079,.091,.212),V(0,.026,-.018),shell)
			turn(box(gun,V(.074,.042,.076),V(0,.036,.078),shell),rotX(.55))
			box(gun,V(.085,.096,.018),V(0,.027,-.13),blue,"accent")
			box(gun,V(.057,.014,.194),V(0,.075,-.02),DARK)
			slide = group(gun,V(0,.078,-.02))
			box(slide,V(.038,.03,.044),Vector3.zero,STEEL)
			box(slide,V(.046,.008,.046),V(0,.016,0),blue)
			for _,side in {-1,1} do
				box(gun,V(.004,.033,.162),V(.04*side,.026,-.024),BLACK)
				box(gun,V(.005,.023,.149),V(.041*side,.026,-.024),STEEL)
				box(gun,V(.005,.006,.136),V(.04*side,.055,-.023),BLACK)
				turn(box(gun,V(.01,.015,.015),V(.043*side,.054,.018),blue),rotX(.785))
				box(gun,V(.009,.027,.02),V(.023*side,.087,.06),DARK)
			end
			box(gun,V(.049,.049,.03),V(0,.032,-.15),STEEL)
			box(gun,V(.034,.034,.052),V(0,.032,-.174),blue)
			box(gun,V(.021,.021,.005),V(0,.032,-.2),BLACK)
			box(gun,V(.012,.026,.015),V(0,.088,-.109),BLACK)
			turn(box(gun,V(.053,.108,.063),V(0,-.05,.03),BLACK,"wood"),rotX(-.1))
			mag = group(gun,V(0,-.14,.04))
			box(mag,V(.036,.17,.047),Vector3.zero,STEEL)
			box(mag,V(.039,.112,.009),V(0,-.025,0),DARK)
			box(mag,V(.049,.018,.058),V(0,-.09,0),blue,"accent")
		else
			box(gun,V(.054,.039,.19),V(0,.009,-.035),BLACK)
			box(gun,V(.046,.019,.082),V(0,-.014,-.094),STEEL)
			slide = group(gun,V(0,.05,-.035))
			box(slide,V(.062,.042,.234),Vector3.zero,STEEL)
			box(slide,V(.043,.014,.225),V(0,.024,0),SILVER)
			for _,side in {-1,1} do
				turn(box(slide,V(.014,.014,.226),V(.022*side,.021,0),SILVER),rotZ(.785))
				box(slide,V(.012,.018,.02),V(.018*side,.037,.096),BLACK)
			end
			vents(slide,.065,.003,.042,.017,.031,4)
			vents(slide,.065,.003,-.094,.018,.022,3)
			box(slide,V(.011,.013,.012),V(0,.036,-.104),GOLD,"accent")
			box(gun,V(.039,.039,.025),V(0,.052,-.157),GOLD,"accent")
			box(gun,V(.027,.027,.004),V(0,.052,-.171),BLACK)
			turn(box(gun,V(.051,.122,.063),V(0,-.052,.035),DARK,"wood"),rotX(-.25))
			mag = group(gun,V(0,-.11,.05))
			turn(box(mag,V(.034,.074,.044),V(0,.01,0),STEEL),rotX(-.25))
			box(mag,V(.057,.022,.069),V(0,-.025,.008),GOLD,"accent")
		end
		box(gun,V(.019,.011,.072),V(0,-.047,-.034),BLACK)
		turn(box(gun,V(.019,.04,.01),V(0,-.03,-.069),BLACK),rotX(.18))
		turn(box(gun,V(.012,.024,.009),V(0,-.026,-.022),STEEL),rotX(.32))
		local hand = Guns.hand(gun, V(0, -0.062, 0.042), skin, "trigger", 0.023, -0.042)
		return gun, slide, mag, hand
	end

	local function akimbo(parent, skin: Color3, uzi: boolean)
		local node = Node.new(parent)
		local right, right_slide, right_mag, right_hand = handgun(node, HALF, skin, uzi)
		local left, left_slide, left_mag, left_hand = handgun(node, -HALF, skin, uzi)
		local reach = if uzi then -0.2 else -0.17
		local height = if uzi then 0.03 else 0.052
		return {
			node = node, guns = { right, left }, gun_x = { HALF, -HALF }, slides = { right_slide, left_slide },
			slide_pos = right_slide.cf.Position, mags = { right_mag, left_mag }, mag = right_mag, mag_pos = right_mag.cf.Position,
			mag_size_block = if uzi then V(0.028, 0.17, 0.038) else V(0.036, 0.09, 0.05),
			left_hand = left_hand, right_hand = right_hand, grip = V(0, -0.062, 0.042),
			left_rest = V(-HALF, -0.062, 0.042), right_rest = V(HALF, -0.062, 0.042),
			handle = Node.new(node), handle_pos = Vector3.zero, port = V(HALF + 0.04, height, 0),
			muzzle = V(HALF, height, reach), muzzles = { V(HALF, height, reach), V(-HALF, height, reach) },
			stock = {}, nose = {}, ext = { at = V(0, if uzi then -0.13 else -0.06, 0), size = if uzi then V(0.03, 0.08, 0.04) else V(0.032, 0.06, 0.042) },
		}
	end

	function Guns.duals(parent, skin: Color3)
		return akimbo(parent, skin, false)
	end

	function Guns.uzis(parent, skin: Color3)
		return akimbo(parent, skin, true)
	end

	-- Дробовики ---------------------------------------------------------------

	function Guns.doublebarrel(parent, skin: Color3)
		local node = Node.new(parent)
		box(node, V(0.1, 0.1, 0.15), V(0, 0.006, 0.035), SILVER)
		box(node, V(0.104, 0.056, 0.105), V(0, 0.0, 0.035), DARK, "trim")
		for _, z in { 0.012, 0.058 } do
			turn(box(node, V(0.109, 0.029, 0.029), V(0, 0, z), BRASS, "accent"), rotX(0.785))
		end
		-- стволы с цевьём переламываются вокруг оси под коробкой
		local barrels = group(node, V(0, -0.035, -0.035))
		for _, x in { -0.025, 0.025 } do
			for _,z in {-.485,-.455,-.321} do box(barrels,V(.049,.049,.015),V(x,.058,z),DARK,"trim") end
 box(barrels, V(0.044, 0.044, 0.54), V(x, 0.058, -0.27), STEEL)
			box(barrels, V(0.052, 0.052, 0.022), V(x, 0.058, -0.53), GOLD, "accent")
			box(barrels, V(0.028, 0.028, 0.004), V(x, 0.058, -0.543), BLACK)
			box(barrels, V(0.03, 0.03, 0.008), V(x, 0.058, 0.002), BRASS, "shell")
		end
		box(barrels, V(0.018, 0.012, 0.52), V(0, 0.087, -0.27), DARK)
		box(barrels, V(0.012, 0.016, 0.012), V(0, 0.099, -0.52), GOLD, "accent")
		box(barrels, V(0.098, 0.05, 0.22), V(0, 0.012, -0.15), WOOD, "wood")
		for _, x in { -0.022, 0.022 } do
			turn(box(node, V(0.01, 0.026, 0.014), V(x, 0.056, 0.095), DARK), rotX(0.4))
		end
		local neck = turn(box(node, V(0.066, 0.085, 0.14), V(0, -0.038, 0.16), WOOD, "wood"), rotX(-0.28))
		local butt = turn(box(node, V(0.074, 0.14, 0.2), V(0, -0.088, 0.31), WOOD, "wood"), rotX(-0.1))
		box(node, V(0.018, 0.012, 0.09), V(0, -0.07, 0.07), DARK)
		box(node, V(0.012, 0.034, 0.012), V(0, -0.05, 0.075), GOLD, "accent")
		local shells = group(node, Vector3.zero)
		for _, x in { -0.025, 0.025 } do
			box(shells, V(0.038, 0.038, 0.085), V(x, 0, 0), RED, "shell")
			box(shells, V(0.042, 0.042, 0.022), V(x, 0, 0.05), BRASS, "shell")
		end
		shells.visible = false
		return done({ barrels = barrels, barrels_pos = barrels.cf.Position, shells = shells, stock = { neck, butt },
			muzzle = V(0, 0.022, -0.6), port = V(0, 0.05, 0.05), left_rest = V(0, -0.066, -0.19),
			barrel = barrels.children[1] },
			node, skin, { left = { "under", 0.052, 0.043 }, right = { "trigger", 0.033, -0.066 } })
	end

	function Guns.autoshotgun(parent, skin: Color3)
		local node = Node.new(parent)
		local body = C(0.14, 0.14, 0.15)
		receiver(node, 0.108, 0.135, 0.42, 0.008, 0.02, STEEL)
		box(node, V(0.03, 0.022, 0.3), V(0, 0.132, -0.02), body)
		for _, z in { -0.14, 0.1 } do
			box(node, V(0.026, 0.05, 0.03), V(0, 0.1, z), body)
		end
		local barrel = box(node, V(0.05, 0.05, 0.3), V(0, 0.028, -0.37), DARK)
		box(node, V(0.082, 0.082, 0.2), V(0, 0.028, -0.29), body, "mod")
		for i = 0, 2 do
			box(node, V(0.088, 0.03, 0.024), V(0, 0.028, -0.23 - i * 0.055), BLACK, "mod")
		end
		local nose = { box(node, V(0.066, 0.066, 0.036), V(0, 0.028, -0.52), RED, "accent") }
		box(node, V(0.112, 0.016, 0.3), V(0, 0.05, 0.03), RED, "accent")
		local stock = box(node, V(0.082, 0.12, 0.2), V(0, -0.006, 0.32), body, "mod")
		local plate = box(node, V(0.092, 0.165, 0.03), V(0, -0.022, 0.43), BLACK)
		pistol_grip(node, V(0, -0.118, 0.155), BLACK)
		-- барабан
		local mag = group(node, V(0, -0.145, -0.055))
		for i=0,3 do
			turn(box(mag,V(.109,.181,.076),Vector3.zero,BLACK),rotX(i*math.pi/4))
			turn(box(mag,V(.118,.142,.06),Vector3.zero,STEEL),rotX(i*math.pi/4))
		end
		turn(box(mag,V(.129,.058,.058),Vector3.zero,DARK),rotX(.785))
		box(mag,V(.132,.031,.031),Vector3.zero,RED,"accent")
		box(node,V(.079,.04,.18),V(0,-.031,-.289),BLACK,"mod")
		box(node,V(.046,.046,.15),V(0,-.033,-.44),STEEL)
		box(node,V(.087,.043,.135),V(0,.054,.322),DARK,"mod")
		box(mag, V(0.06, 0.05, 0.075), V(0, 0.085, 0), body)
		return done({ mag = mag, mag_size_block = V(0.095, 0.17, 0.15), barrel = barrel, nose = nose, stock = { stock, plate },
			port = V(0.065, 0.04, 0.0), muzzle = V(0, 0.028, -0.55), handle_pos = V(-0.066, 0.05, 0.0),
			left_rest = V(0, -0.06, -0.28), ext = { at = V(0, -0.105, 0), size = V(0.11, 0.07, 0.12) } },
			node, skin, { left = { "under", 0.042, 0.047 }, right = { "trigger", 0.026, -0.04 } })
	end

	-- Тяжёлое -----------------------------------------------------------------

	function Guns.minigun(parent, skin: Color3)
		local node = Node.new(parent)
		box(node, V(0.15, 0.15, 0.24), V(0, 0, 0.04), STEEL)
		box(node, V(0.162, 0.091, 0.2), V(0, 0, 0.04), RED, "accent")
		vents(node, 0.166, 0, -0.025, 0.035, 0.065, 5)
		box(node, V(0.12, 0.12, 0.06), V(0, 0, 0.19), DARK)
		box(node, V(0.11, 0.11, 0.05), V(0, 0, -0.1), DARK, "mod")
		-- блок стволов крутится целиком
		local spin = group(node, V(0, 0, -0.12))
		box(spin, V(0.036, 0.036, 0.52), V(0, 0, -0.26), DARK)
		for i = 0, 5 do
			local a = math.pi * 2 * i / 6
			local at = V(math.cos(a) * 0.056, math.sin(a) * 0.056, -0.3)
			turn(box(spin, V(0.03, 0.03, 0.6), at, SILVER), rotZ(a))
			turn(box(spin, V(0.02, 0.02, 0.004), at + V(0, 0, -0.302), BLACK), rotZ(a))
		end
		for _, z in { -0.2, -0.54 } do
			box(spin, V(0.15, 0.15, 0.024), V(0, 0, z), DARK, "accent")
			turn(box(spin, V(0.15, 0.15, 0.022), V(0, 0, z), DARK, "accent"), rotZ(0.785))
		end
		box(node, V(0.03, 0.03, 0.19), V(0, 0.14, -0.01), BLACK, "wood")
		for _, z in { -0.09, 0.075 } do
			box(node, V(0.026, 0.068, 0.026), V(0, 0.105, z), DARK)
		end
		turn(box(node, V(0.05, 0.11, 0.055), V(0, -0.115, 0.14), BLACK, "wood"), rotX(-0.2))
		box(node, V(0.018, 0.012, 0.08), V(0, -0.098, 0.07), DARK)
		box(node, V(0.012, 0.16, 0.012), V(0, 0.15, 0.11), DARK)
		for _, x in { -0.028, 0.028 } do
			box(node, V(0.007, 0.052, 0.01), V(x, 0.262, 0.11), DARK)
		end
		for _, y in { 0.234, 0.29 } do
			box(node, V(0.063, 0.007, 0.01), V(0, y, 0.11), DARK)
		end
		neon(node, V(0.004, 0.004, 0.004), V(0, 0.262, 0.11), RED)
		local mag = group(node, V(-0.135, -0.11, 0.02))
		box(mag, V(0.11, 0.16, 0.18), Vector3.zero, OLIVE, "mod")
		box(mag, V(0.118, 0.028, 0.188), V(0, 0.03, 0), GOLD, "accent")
		box(mag, V(0.09, 0.02, 0.15), V(0, 0.09, 0), DARK)
		local belt = group(node, V(-0.11, -0.02, 0.02))
		for i = 0, 3 do
			box(belt, V(0.028, 0.02, 0.09), V(0.008 * i, -0.012 + 0.019 * i, 0), BRASS, "shell")
		end
		-- выдвижной щит: прозрачная пластина перед стрелком, ниже линии прицела, чтобы не закрывать обзор
		local guard = group(node, V(-0.1, -0.1, -0.56))
		local GLOW, EDGE = C(0.3, 0.85, 1.0), C(0.09, 0.1, 0.13)
		local pane = box(guard, V(0.66, 0.5, 0.008), Vector3.zero, GLOW, "guard")
		pane.material, pane.alpha = Enum.Material.Neon, 0.8
		for _, side in { -1, 1 } do
			box(guard, V(0.7, 0.024, 0.024), V(0, 0.25 * side, 0), EDGE, "guard")
			box(guard, V(0.024, 0.5, 0.024), V(0.34 * side, 0, 0), EDGE, "guard")
			local bar = box(guard, V(0.66, 0.008, 0.01), V(0, 0.084 * side, 0), GLOW, "guard")
			bar.material, bar.alpha = Enum.Material.Neon, 0.5
		end
		guard.visible = false
		return done({ guard = guard, spin = spin, spin_pos = spin.cf.Position, belt = belt, mag = mag, mag_size_block = V(0.11, 0.16, 0.18), port = V(0.085, 0.01, 0.02),
			muzzle = V(0, 0, -0.73), handle_pos = V(0.085, 0.03, 0.08), left_rest = V(0, 0.14, -0.01),
			ext = { at = V(0, -0.105, 0), size = V(0.1, 0.06, 0.17) } },
			node, skin, { left = { "grip", 0.018, -0.02 }, right = { "trigger", 0.028, -0.045 } })
	end

	function Guns.rpg(parent, skin: Color3)
		local node = Node.new(parent)
		box(node, V(0.085, 0.085, 0.7), V(0, 0, 0.0), OLIVE)
		box(node, V(0.102, 0.102, 0.22), V(0, 0, 0.02), WOOD, "wood")
		turn(box(node, V(0.087, 0.087, 0.18), V(0, 0, 0.02), WOOD, "wood"), rotZ(0.785))
		turn(box(node, V(0.074, 0.074, 0.24), V(0, 0, -0.216), OLIVE), rotZ(0.785))
		for _, z in { -0.075, 0.115 } do
			box(node, V(0.108, 0.108, 0.02), V(0, 0, z), DARK, "accent")
		end
		box(node, V(0.112, 0.112, 0.1), V(0, 0, 0.38), OLIVE)
		box(node, V(0.145, 0.145, 0.06), V(0, 0, 0.455), DARK)
		box(node, V(0.1, 0.1, 0.004), V(0, 0, 0.488), BLACK)
		box(node, V(0.096, 0.096, 0.03), V(0, 0, -0.35), DARK, "accent")
		turn(box(node, V(0.045, 0.1, 0.05), V(0, -0.09, 0.05), BLACK, "wood"), rotX(-0.2))
		box(node, V(0.042, 0.1, 0.045), V(0, -0.09, -0.17), BLACK, "wood")
		box(node, V(0.018, 0.012, 0.09), V(0, -0.07, -0.0), DARK)
		box(node, V(0.012, 0.07, 0.012), V(0, 0.075, -0.22), DARK)
		box(node, V(0.04, 0.02, 0.06), V(-0.064, 0.045, -0.06), DARK, "mod")
		for _, x in { -0.022, 0.022 } do
			box(node, V(0.006, 0.058, 0.01), V(-0.064 + x, 0.084, -0.06), DARK, "mod")
		end
		box(node, V(0.05, 0.006, 0.01), V(-0.064, 0.116, -0.06), DARK, "mod")
		neon(node, V(0.004, 0.004, 0.004), V(-0.064, 0.085, -0.056), RED)
		-- граната в стволе: после выстрела пропадает, на перезарядке вставляют новую
		local mag = group(node, V(0, 0, -0.36))
		box(mag, V(0.052, 0.052, 0.12), V(0, 0, -0.05), DARK)
		box(mag, V(0.11, 0.11, 0.14), V(0, 0, -0.17), C(0.38, 0.46, 0.22), "mod")
		turn(box(mag, V(0.1, 0.1, 0.13), V(0, 0, -0.17), C(0.38, 0.46, 0.22), "mod"), rotZ(0.785))
		box(mag, V(0.122, 0.122, 0.022), V(0, 0, -0.205), RED, "accent")
		box(mag, V(0.075, 0.075, 0.07), V(0, 0, -0.27), C(0.38, 0.46, 0.22), "mod")
		box(mag, V(0.04, 0.04, 0.05), V(0, 0, -0.325), SILVER)
		return done({ mag = mag, mag_size_block = V(0.1, 0.1, 0.32), muzzle = V(0, 0, -0.72), back = V(0, 0, 0.52),
			ext = { at = V(0, 0, -0.03), size = V(0.058, 0.058, 0.03) },
			left_rest = V(0, -0.1, -0.17), right_rest = V(0, -0.1, 0.055) },
			node, skin, { left = { "grip", 0.023, -0.025 }, right = { "trigger", 0.025, -0.038 } })
	end

	function Guns.launcher(parent, skin: Color3)
		local node = Node.new(parent)
		local body = C(0.17, 0.19, 0.17)
		box(node, V(0.092, 0.092, 0.24), V(0, 0.02, -0.33), body)
		turn(box(node, V(0.078, 0.078, 0.22), V(0, 0.02, -0.33), STEEL), rotZ(0.785))
		vents(node, 0.113, 0.02, -0.401, 0.042, 0.04, 4)
		box(node, V(0.11, 0.11, 0.032), V(0, 0.02, -0.46), GREEN, "accent")
		box(node, V(0.066, 0.066, 0.004), V(0, 0.02, -0.478), BLACK)
		box(node, V(0.09, 0.105, 0.17), V(0, 0.005, 0.085), body)
		box(node, V(0.032, 0.022, 0.4), V(0, 0.118, -0.06), DARK)
		box(node, V(0.012, 0.038, 0.012), V(0, 0.145, -0.24), DARK)
		for _, z in { -0.19, 0.02 } do
			box(node, V(0.026, 0.04, 0.03), V(0, 0.094, z), DARK)
		end
		turn(box(node, V(0.044, 0.1, 0.048), V(0, -0.075, -0.3), BLACK, "wood"), rotX(0.1))
		pistol_grip(node, V(0, -0.11, 0.14), BLACK)
		local rods = {
			box(node, V(0.022, 0.022, 0.2), V(0, 0.03, 0.26), STEEL),
			box(node, V(0.066, 0.14, 0.03), V(0, -0.012, 0.37), BLACK),
		}
		-- барабан на шесть гранат
		local drum = group(node, V(0, -0.005, -0.11))
		box(drum, V(0.17, 0.11, 0.17), Vector3.zero, STEEL)
		box(drum, V(0.11, 0.17, 0.17), Vector3.zero, STEEL)
		turn(box(drum, V(0.128, 0.128, 0.168), Vector3.zero, STEEL), rotZ(0.785))
		for i = 0, 5 do
			local a = math.pi * 2 * i / 6
			local at = V(math.cos(a) * 0.056, math.sin(a) * 0.056, -0.088)
			box(drum, V(0.038, 0.038, 0.012), at, GREEN, "shell")
			box(drum, V(0.014, 0.014, 0.01), at + V(0, 0, -0.009), GOLD, "shell")
		end
		return done({ drum = drum, drum_pos = drum.cf.Position, mag = drum, mag_size_block = V(0.17, 0.17, 0.17), stock = rods, muzzle = V(0, 0.02, -0.52),
			left_rest = V(0, -0.085, -0.3), handle_pos = V(-0.06, 0.02, 0.08),
			ext = { at = V(0, 0, 0.1), size = V(0.15, 0.15, 0.05) } },
			node, skin, { left = { "grip", 0.024, -0.025 }, right = { "trigger", 0.025, -0.038 } })
	end

	function Guns.flamethrower(parent, skin: Color3)
		local node = Node.new(parent)
		receiver(node, 0.092, 0.1, 0.32, 0, 0.04, STEEL)
		box(node, V(0.052, 0.052, 0.34), V(0, 0.022, -0.29), STEEL)
		for i = 0, 3 do
			box(node, V(0.07, 0.07, 0.014), V(0, 0.022, -0.2 - i * 0.05), DARK, "accent")
		end
		box(node, V(0.084, 0.084, 0.06), V(0, 0.022, -0.47), ORANGE, "accent")
		box(node, V(0.05, 0.05, 0.004), V(0, 0.022, -0.502), BLACK)
		box(node, V(0.012, 0.012, 0.09), V(0, -0.04, -0.47), BRASS)
		local pilot = neon(node, V(0.02, 0.026, 0.02), V(0, -0.03, -0.518), C(1.0, 0.55, 0.1))
		box(node, V(0.04, 0.09, 0.044), V(0, -0.055, -0.27), BLACK, "wood")
		pistol_grip(node, V(0, -0.11, 0.15), BLACK)
		box(node, V(0.07, 0.08, 0.12), V(0, -0.012, 0.25), DARK, "mod")
		-- баллон сверху и сменный бак снизу
		box(node, V(0.066, 0.066, 0.22), V(0, 0.096, 0.08), RED, "accent")
		for _, z in { -0.045, 0.205 } do
			box(node, V(0.046, 0.046, 0.03), V(0, 0.096, z), SILVER)
		end
		local mag = group(node, V(0, -0.105, -0.04))
		box(mag, V(0.092, 0.092, 0.24), Vector3.zero, RED, "mod")
		turn(box(mag, V(0.09, 0.09, 0.238), Vector3.zero, RED, "mod"), rotZ(0.785))
		box(mag, V(0.104, 0.104, 0.03), V(0, 0, 0.06), GOLD, "accent")
		box(mag, V(0.06, 0.06, 0.03), V(0, 0, -0.13), SILVER)
		box(node, V(0.018, 0.018, 0.14), V(0.052, -0.04, -0.2), BLACK, "mod")
		turn(box(node, V(0.018, 0.09, 0.018), V(0.052, -0.066, -0.12), BLACK, "mod"), rotX(-0.5))
		return done({ pilot = pilot, mag = mag, mag_size_block = V(0.092, 0.092, 0.26), muzzle = V(0, 0.022, -0.52),
			left_rest = V(0, -0.062, -0.27), ext = { at = V(0, 0, -0.17), size = V(0.08, 0.08, 0.07) } },
			node, skin, { left = { "grip", 0.022, -0.022 }, right = { "trigger", 0.025, -0.038 } })
	end

	function Guns.railgun(parent, skin: Color3)
		local node = Node.new(parent)
		box(node, V(0.1, 0.12, 0.34), V(0, 0, 0.04), WHITE, "mod")
		box(node, V(0.106, 0.03, 0.3), V(0, 0.02, 0.04), DARK, "accent")
		for i = 0, 2 do
			turn(box(node, V(0.111, 0.055, 0.021), V(0, 0.009, 0.035 + i * 0.052), STEEL, "mod"), rotX(-0.5))
		end
		box(node, V(0.032, 0.036, 0.62), V(0, 0.062, -0.43), DARK)
		box(node, V(0.032, 0.036, 0.62), V(0, -0.028, -0.43), DARK)
		local coils = {}
		for i = 0, 4 do
			local z = -0.2 - i * 0.115
			box(node, V(0.07, 0.13, 0.026), V(0, 0.017, z), STEEL)
			for _, x in { -0.037, 0.037 } do
				table.insert(coils, neon(node, V(0.008, 0.09, 0.03), V(x, 0.017, z), C(0.1, 0.3, 0.36)))
			end
		end
		local core = neon(node, V(0.012, 0.012, 0.6), V(0, 0.017, -0.45), C(0.1, 0.3, 0.36))
		box(node, V(0.05, 0.13, 0.03), V(0, 0.017, -0.765), WHITE, "accent")
		box(node, V(0.04, 0.016, 0.09), V(0, 0.083, 0.02), DARK)
		for _, x in { -0.019, 0.019 } do
			box(node, V(0.007, 0.046, 0.012), V(x, 0.112, 0.06), DARK)
		end
		neon(node, V(0.026, 0.004, 0.004), V(0, 0.094, 0.067), CYAN)
		local stock = box(node, V(0.078, 0.11, 0.2), V(0, -0.02, 0.31), WHITE, "mod")
		local plate = box(node, V(0.084, 0.15, 0.028), V(0, -0.03, 0.42), DARK)
		pistol_grip(node, V(0, -0.11, 0.155), DARK)
		local mag = group(node, V(0, -0.105, -0.05))
		box(mag, V(0.084, 0.09, 0.13), Vector3.zero, DARK)
		neon(mag, V(0.088, 0.016, 0.09), V(0, -0.01, 0), CYAN)
		return done({ coils = coils, core = core, mag = mag, mag_size_block = V(0.084, 0.09, 0.13), stock = { stock, plate },
			muzzle = V(0, 0.017, -0.79), handle_pos = V(-0.06, 0.02, 0.06), left_rest = V(0, -0.072, -0.26),
			ext = { at = V(0, -0.06, 0), size = V(0.08, 0.04, 0.12) } },
			node, skin, { left = { "under", 0.018, 0.028 }, right = { "trigger", 0.025, -0.038 } })
	end

	-- Лук, арбалет и катана -----------------------------------------------------

	local BOW_TIP = V(0, 0.39, 0.1)

	function Guns.bow(parent, skin: Color3)
		local node = Node.new(parent)
		box(node, V(0.046, 0.13, 0.052), Vector3.zero, DARK, "wood")
		for _, s in { -1, 1 } do
			turn(box(node, V(0.038, 0.13, 0.036), V(0, 0.122 * s, 0.012), WOOD, "wood"), rotX(0.18 * s))
			turn(box(node, V(0.042, 0.116, 0.024), V(0, 0.105 * s, -0.009), STEEL), rotX(0.36 * s))
			turn(box(node, V(0.052, 0.024, 0.024), V(0, 0.124 * s, 0.004), BRASS, "accent"), rotX(0.785))
			turn(box(node, V(0.032, 0.13, 0.03), V(0, 0.243 * s, 0.05), WOOD, "wood"), rotX(0.38 * s))
			turn(box(node, V(0.025, 0.11, 0.024), V(0, 0.34 * s, 0.095), WOOD, "wood"), rotX(0.28 * s))
			turn(box(node, V(0.022, 0.06, 0.02), V(0, 0.405 * s, 0.092), GOLD, "accent"), rotX(-0.38 * s))
			box(node, V(0.048, 0.02, 0.054), V(0, 0.07 * s, 0.002), GOLD, "accent")
		end
		local strings = { neon(node, V(0.006, 0.006, 0.4), Vector3.zero, C(0.85, 0.85, 0.8)), neon(node, V(0.006, 0.006, 0.4), Vector3.zero, C(0.85, 0.85, 0.8)) }
		for _, string_part in strings do
			string_part.material = Enum.Material.SmoothPlastic
		end
		local arrow = group(node, V(0.026, 0, 0.1))
 neon(arrow,V(.034,.034,.032),V(0,0,-.012),ORANGE)
 neon(arrow,V(.031,.031,.023),V(0,0,-.468),ORANGE)
		box(arrow, V(.023,.023,.52), V(0, 0, -0.25), C(0.72, 0.55, 0.32), "shell")
		local head = turn(box(arrow, V(.049,.049,.07), V(0, 0, -0.525), SILVER, "shell"), rotZ(0.785))
		box(arrow, V(0.004, 0.05, 0.085), V(0, 0, -0.04), RED, "shell")
		box(arrow, V(0.05, 0.004, 0.085), V(0, 0, -0.04), RED, "shell")
		local glow = neon(arrow, V(0.034, 0.034, 0.06), V(0, 0, -0.525), ORANGE)
		glow.alpha = 1
		local parts = done({ strings = strings, string_tip = BOW_TIP, arrow = arrow, head = head, glow = glow,
			muzzle = V(0.026, 0, -0.45), left_rest = Vector3.zero, right_rest = V(0.026, 0, 0.1) },
			node, skin, { left = { "grip", 0.024, -0.026 }, right = { "fist" } })
		Guns.string(parts, 0)
		return parts
	end

	-- тетива идёт от концов плеч к хвосту стрелы
	local function segment(node, from: Vector3, to: Vector3)
		local length = (to - from).Magnitude
		node.size = V(node.size.X, node.size.Y, length)
		local back = (from - to).Unit
		local right = (if math.abs(back.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis):Cross(back).Unit
		node.cf = CFrame.fromMatrix((from + to) / 2, right, back:Cross(right), back)
	end

	-- pull 0..1: насколько натянута тетива (лук) или взведена (арбалет)
	function Guns.string(parts, pull: number)
		if parts.strings == nil then
			return
		end
		if parts.cocked then
			local nock = V(0, 0.048, parts.loose + (parts.cocked - parts.loose) * pull)
			segment(parts.strings[1], parts.string_tip, nock)
			segment(parts.strings[2], V(-parts.string_tip.X, parts.string_tip.Y, parts.string_tip.Z), nock)
			return
		end
		local z = 0.1 + 0.34 * pull
		local nock = V(0, 0, z)
		segment(parts.strings[1], parts.string_tip, nock)
		segment(parts.strings[2], V(0, -parts.string_tip.Y, parts.string_tip.Z), nock)
		parts.arrow.cf = CFrame.new(0.026, 0, z)
		parts.right_rest = V(0.026, 0, z + 0.012)
	end

	function Guns.crossbow(parent, skin: Color3)
		local node = Node.new(parent)
		box(node, V(0.062, 0.08, 0.5), V(0, -0.012, -0.02), WOOD, "wood")
		box(node, V(0.068, 0.03, 0.37), V(0, -0.026, -0.045), STEEL)
		vents(node, 0.073, -0.026, -0.19, 0.05, 0.022, 4)
		local butt = turn(box(node, V(0.066, 0.13, 0.15), V(0, -0.046, 0.3), WOOD, "wood"), rotX(-0.08))
		box(node, V(0.032, 0.02, 0.44), V(0, 0.036, -0.08), DARK)
		for _, s in { -1, 1 } do
			turn(box(node, V(0.14, 0.032, 0.034), V(0.074 * s, 0.022, -0.305), STEEL), rotY(-0.16 * s))
			turn(box(node, V(0.12, 0.026, 0.026), V(0.19 * s, 0.022, -0.27), STEEL), rotY(-0.46 * s))
			box(node, V(0.028, 0.036, 0.036), V(0.246 * s, 0.022, -0.24), GREEN, "accent")
		end
		box(node, V(0.08, 0.014, 0.014), V(0, 0.01, -0.37), DARK)
		box(node, V(0.068, 0.05, 0.035), V(0, 0.01, -0.315), DARK, "accent")
		local strings = { box(node, V(0.006, 0.006, 0.26), Vector3.zero, WHITE, "glass"), box(node, V(0.006, 0.006, 0.26), Vector3.zero, WHITE, "glass") }
		for _, z in { 0.045, 0.14 } do
			box(node, V(0.03, 0.045, 0.02), V(0, 0.064, z), DARK)
		end
		for _, x in { -0.017, 0.017 } do
			box(node, V(0.008, 0.028, 0.012), V(x, 0.098, 0.13), DARK, "mod")
		end
		box(node, V(0.005, 0.04, 0.005), V(0, 0.076, -0.19), DARK)
		neon(node, V(0.006, 0.006, 0.006), V(0, 0.096, -0.19), GREEN)
		pistol_grip(node, V(0, -0.11, 0.15), BLACK)
		local mag = group(node, V(0, 0.056, -0.17))
 neon(mag,V(.029,.029,.026),V(0,0,.14),C(.13,.85,1))
 neon(mag,V(.028,.028,.021),V(0,0,-.126),C(.13,.85,1))
		box(mag, V(.021,.021,.3), Vector3.zero, C(0.72, 0.55, 0.32), "shell")
		turn(box(mag, V(.042,.042,.058), V(0, 0, -0.165), SILVER, "shell"), rotZ(0.785))
		box(mag, V(0.004, 0.036, 0.06), V(0, 0, 0.12), C(.13,.85,1), "shell")
		box(mag, V(0.036, 0.004, 0.06), V(0, 0, 0.12), C(.13,.85,1), "shell")
		local parts = done({ strings = strings, string_tip = V(0.246, 0.034, -0.238), cocked = -0.01, loose = -0.245,
			mag = mag, mag_size_block = V(0.02, 0.02, 0.3), stock = { butt }, muzzle = V(0, 0.056, -0.37),
			ext = { at = V(0, 0, 0.08), size = V(0.02, 0.02, 0.04) },
			left_rest = V(0, -0.078, -0.15) },
			node, skin, { left = { "under", 0.031, 0.026 }, right = { "trigger", 0.025, -0.038 } })
		Guns.string(parts, 1)
		return parts
	end

	function Guns.katana(parent, skin: Color3)
		local node = Node.new(parent)
		box(node, V(0.032, 0.04, 0.25), V(0, 0, 0.055), BLACK, "wood")
		for i = 0, 4 do
			turn(box(node, V(0.034, 0.028, 0.028), V(0, 0, -0.035 + i * 0.044), RED, "accent"), rotX(0.785))
		end
		box(node, V(0.04, 0.048, 0.022), V(0, 0, 0.188), GOLD, "accent")
		for _,k in {-1,1} do
 turn(box(node,V(.016,.09,.019),V(k*.052,0,-.082),GOLD,"accent"),rotZ(k*.34))
 box(node,V(.018,.014,.026),V(k*.067,-.043,-.082),RED,"accent")
 end
 box(node, V(0.081, 0.096, 0.018), V(0, 0, -0.082), DARK, "mod")
		turn(box(node, V(0.084, 0.084, 0.0185), V(0, 0, -0.082), DARK, "mod"), rotZ(0.785))
		turn(box(node, V(0.076, 0.076, 0.02), V(0, 0, -0.082), GOLD, "accent"), rotZ(0.785))
		box(node, V(0.024, 0.05, 0.035), V(0, 0, -0.108), GOLD, "accent")
		-- клинок чуть изогнут, по лезвию идёт красное свечение
		local blade = {
			{ V(0, 0.0, -0.245), 0.0, 0.25, 0.046 },
			{ V(0, 0.009, -0.48), 0.07, 0.24, 0.043 },
			{ V(0, 0.034, -0.69), 0.14, 0.2, 0.039 },
		}
		for _, piece in blade do
			local at, lean, length, height = piece[1] :: Vector3, piece[2] :: number, piece[3] :: number, piece[4] :: number
			turn(box(node, V(0.012, height, length), at, C(0.82, 0.85, 0.92)), rotX(lean))
			turn(box(node, V(0.015, 0.012, length), at + V(0, height * 0.32, 0), C(0.45, 0.48, 0.56), "accent"), rotX(lean))
			turn(box(node, V(0.014, 0.006, length), at - V(0, 0.004, 0), STEEL, "trim"), rotX(lean))
			turn(neon(node, V(0.007, 0.009, length), at - V(0, height * 0.52, 0), C(1.0, 0.1, 0.08)), rotX(lean))
		end
		turn(box(node, V(0.011, 0.028, 0.08), V(0, 0.064, -0.815), C(0.82, 0.85, 0.92)), rotX(0.34))
		return done({ muzzle = V(0, 0.05, -0.84), tip = V(0, 0.06, -0.85), hilt = V(0, 0, -0.2), left_rest = V(0, 0, 0.13),
			right_rest = V(0, 0, -0.02) },
			node, skin, { left = { "grip", 0.018, -0.02 }, right = { "grip", 0.018, -0.02 } })
	end

	-- Где держат, куда целятся и как отдают -----------------------------------------

	local function places(table_of, list)
		for id, value in list do
			table_of[id] = value
		end
	end

	Guns.AKIMBO = { duals = true, uzis = true }
	places(Guns.REST, {
		ak = V(0.26, 0.31, -0.24), burst = V(0.26, 0.31, -0.25), vector = V(0.24, 0.34, -0.26), duals = V(0.0, 0.46, -0.55),
		uzis = V(0.0, 0.43, -0.53), doublebarrel = V(0.24, 0.31, -0.2), autoshotgun = V(0.25, 0.3, -0.22),
		minigun = V(0.27, 0.16, -0.3), rpg = V(0.315, 0.535, -0.09), launcher = V(0.26, 0.29, -0.23),
		flamethrower = V(0.26, 0.24, -0.24), railgun = V(0.26, 0.3, -0.25), bow = V(0.2, 0.5, -0.56),
		crossbow = V(0.25, 0.32, -0.25), katana = V(0.2, 0.2, -0.3),
	})
	places(Guns.AIMED, {
		ak = V(0.2, 0.46, -0.3), burst = V(0.2, 0.44, -0.3), vector = V(0.19, 0.47, -0.32), duals = V(0.0, 0.57, -0.55),
		uzis = V(0.0, 0.54, -0.53), doublebarrel = V(0.19, 0.46, -0.26), autoshotgun = V(0.2, 0.44, -0.27),
		minigun = V(0.24, 0.27, -0.33), rpg = V(0.29, 0.57, -0.11), launcher = V(0.2, 0.44, -0.28),
		flamethrower = V(0.22, 0.34, -0.28), railgun = V(0.2, 0.45, -0.3), bow = V(0.2, 0.55, -0.56),
		crossbow = V(0.19, 0.47, -0.3), katana = V(0.2, 0.3, -0.3),
	})
	places(Guns.SIGHTS, {
		ak = { iron = V(0, 0.112, -0.14), optic = V(0, 0.125, 0.01), near = 0.36, far = 0.3 },
		burst = { iron = V(0, 0.155, 0.11), optic = V(0, 0.18, 0.0), near = 0.26, far = 0.3 },
		vector = { iron = V(0, 0.122, 0.1), optic = V(0, 0.132, -0.04), near = 0.26, far = 0.3 },
		duals = { iron = V(0, 0.13, 0), optic = V(0, 0.13, 0), near = 0.56, far = 0.56 },
		uzis = { iron = V(0, 0.14, 0), optic = V(0, 0.14, 0), near = 0.56, far = 0.56 },
		doublebarrel = { iron = V(0, 0.092, -0.3), optic = V(0, 0.092, -0.3), near = 0.72, far = 0.72 },
		autoshotgun = { iron = V(0, 0.158, 0.1), optic = V(0, 0.182, -0.04), near = 0.28, far = 0.32 },
		minigun = { iron = V(0, 0.262, 0.11), optic = V(0, 0.262, 0.11), near = 0.42, far = 0.42 },
		rpg = { iron = V(-0.064, 0.085, -0.06), optic = V(-0.064, 0.085, -0.06), near = 0.2, far = 0.2 },
		launcher = { iron = V(0, 0.16, 0.02), optic = V(0, 0.162, -0.02), near = 0.3, far = 0.32 },
		flamethrower = { iron = V(0, 0.16, 0), optic = V(0, 0.16, 0), near = 0.45, far = 0.45 },
		railgun = { iron = V(0, 0.115, 0.02), optic = V(0, 0.148, -0.02), near = 0.28, far = 0.3 },
		bow = { iron = V(0.1, 0.13, 0), optic = V(0.1, 0.13, 0), near = 0.62, far = 0.62 },
		crossbow = { iron = V(0, 0.098, 0.1), optic = V(0, 0.1265, 0.05), near = 0.3, far = 0.3 },
		katana = { iron = V(0, 0.05, 0), optic = V(0, 0.05, 0), near = 0.4, far = 0.4 },
	})
	places(Guns.BODY_KICK, {
		ak = 1.5, burst = 0.9, vector = 0.45, duals = 0.9, uzis = 0.5, doublebarrel = 3.4, autoshotgun = 1.9, minigun = 0.55,
		rpg = 3.6, launcher = 2.4, flamethrower = 0.15, railgun = 3.2, bow = 0.6, crossbow = 1.2, katana = 0.0,
	})
	places(ANCHORS, {
		ak = { top = V(0, 0.085, 0.03), tip = V(0, 0.022, -0.785), grip = V(0, -0.04, -0.3), hand = V(0, -0.09, -0.3),
			stock = { 0.26, 0.5, 0.0, -0.085 } },
		burst = { top = V(0, 0.14, 0.02), tip = V(0, 0.02, -0.728), grip = V(0, -0.042, -0.27), hand = V(0, -0.09, -0.27),
			stock = { 0.22, 0.47, 0.02, -0.08 } },
		vector = { top = V(0, 0.092, -0.02), tip = V(0,.042,-.421), grip = V(0,-.12,-.252), hand = V(0,-.14,-.252), stock = {.16,.412,.044,-.066} },
		autoshotgun = { top = V(0, 0.143, -0.02), tip = V(0, 0.028, -0.54), laser = V(-0.068, 0.0, -0.22),
			stock = { 0.23, 0.44, 0.02, -0.07 } },
		doublebarrel = { tip = V(0, 0.022, -0.578) },
		minigun = { top = V(0, 0.222, 0.13) },
		railgun = { top = V(0, 0.108, 0.02) },
		launcher = { top = V(0, 0.13, -0.02) },
		crossbow = { top = V(0, 0.0865, 0.09) },
		rpg = { laser = V(-0.07, -0.02, -0.26) },
	})
	-- перезарядка у новых стволов крутится теми же приёмами, что у старых
	FLOURISH.ak, FLOURISH.burst, FLOURISH.autoshotgun = FLOURISH.rifle, FLOURISH.rifle, FLOURISH.rifle
	FLOURISH.railgun, FLOURISH.flamethrower, FLOURISH.launcher = FLOURISH.rifle, FLOURISH.rifle, FLOURISH.rifle
	FLOURISH.vector = FLOURISH.smg
	FLOURISH.minigun = FLOURISH.lmg
	local rifle_toss, rifle_at = Guns.TOSS.rifle, Guns.DROP_AT.rifle
	for _, id in { "ak", "burst", "autoshotgun", "railgun", "flamethrower", "launcher", "minigun" } do
		Guns.TOSS[id], Guns.DROP_AT[id] = rifle_toss, rifle_at
	end
	Guns.TOSS.vector, Guns.DROP_AT.vector = Guns.TOSS.smg, Guns.DROP_AT.smg
end
