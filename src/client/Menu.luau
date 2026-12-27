-- Хаб с кнопкой DEPLOY, меню матча на M, настройки и гардероб.
-- Мир общий, поэтому меню матча его не останавливает
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")

local Mathx = require(script.Parent.Mathx)
local Config = require(script.Parent.Config)
local Rules = require(script.Parent.Rules)
local Audio = require(script.Parent.Audio)
local Sounds = require(script.Parent.Sounds)
local Skins = require(script.Parent.Skins)
local Arsenal = require(script.Parent.Arsenal)
local Armory = require(script.Parent.Armory)
local Utility = require(script.Parent.Utility)
local Canvas = require(script.Parent.Canvas)
local Previews = require(script.Parent.Previews)
local Input = require(script.Parent.Input)
local Mods = require(script.Parent.Mods)

local V = Vector3.new
local C = Color3.new
local rotY = Mathx.rotY
local exp, floor, min, max, sin = math.exp, math.floor, math.min, math.max, math.sin

local ACCENT = C(1.0, 0.74, 0.16)
local ACCENT_LIGHT = C(1.0, 0.81, 0.37)
local TEXT = C(0.94, 0.95, 0.97)
local MUTED = C(0.64, 0.68, 0.76)
local PANEL = C(0.055, 0.065, 0.095)
local INK = C(0.08, 0.07, 0.05)
local WHITE = C(1, 1, 1)
local BLACK = C(0, 0, 0)

local INTRO_TIME = 0.6
-- где стоит камера меню и куда смотрит (от персонажа), угол обзора
local VIEWS = {
	main = { V(-0.3, 0.34, 3.9), V(-0.62, 0.12, 0), 40 },
	character = { V(-0.4, 0.28, 4.1), V(-0.72, 0.13, 0), 40 },
	weapon = { V(-0.1, 0.55, 2.5), V(-0.34, 0.2, 0), 38 },
}
-- на этих страницах хаба камера уходит в оружейную комнату
local IN_ARMORY = { gunsmith = true }
local SLOT_SHORT = { sight = "Optic", muzzle = "Muzzle", mag = "Mag", grip = "Grip", stock = "Stock" }
local GOOD = C(0.5, 0.92, 0.55)
local BAD = C(1.0, 0.45, 0.38)
local LIST_W = 340
local TAB_SHORT = { rifles = "RIFLE", small = "PISTOL", shotguns = "SHOTGUN", machine = "LMG", heavy = "HEAVY", special = "SPECIAL" }
local TABS = { { "game", "Game" }, { "aim", "Aim" }, { "camera", "Camera" }, { "keys", "Keys" }, { "video", "Video" }, { "sound", "Sound" } }
-- готовые положения камеры: название, расстояние, вбок, высота
local PRESETS = { { "Default", 2.1, 0.9, 0.05 }, { "Close", 1.6, 0.75, 0.05 }, { "Far", 4.6, 1.3, 0.2 }, { "Centered", 3.4, 0, 0.5 } }

local Menu = {}
Menu.__index = Menu

local function make(class: string, parent: Instance?, props)
	local object = Instance.new(class)
	for key, value in props do
		object[key] = value
	end
	object.Parent = parent
	return object
end

local function frame(parent, x, y, w, h, color: Color3?, transparency: number?)
	return make("Frame", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BorderSizePixel = 0,
		BackgroundColor3 = color or BLACK, BackgroundTransparency = transparency or (if color then 0 else 1),
	})
end

local function corner(object, radius: number)
	make("UICorner", object, { CornerRadius = UDim.new(0, radius) })
end

local function label(parent, text: string, size: number, color: Color3, x, y, w, h, align: string?)
	return make("TextLabel", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1,
		Font = Enum.Font.SourceSansSemibold, Text = text, TextSize = floor(size * 1.2 + 0.5), TextColor3 = color,
		TextXAlignment = if align == "center" then Enum.TextXAlignment.Center
			elseif align == "right" then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left,
	})
end

-- Значок черепа из рамок, центр в (x, y)
local function skull_icon(parent, x: number, y: number, k: number)
	local red = C(1.0, 0.12, 0.08)
	local black = C(0.04, 0.04, 0.05)
	local function block(dx, dy, w, h, color)
		frame(parent, floor(x + dx * k), floor(y + dy * k), floor(w * k + 0.5), floor(h * k + 0.5), color)
	end
	block(-11, -11, 22, 16, red)
	block(-7, 4, 14, 9, red)
	block(-10, -10, 20, 14, black)
	block(-6, 3, 12, 8, black)
	block(-7, -4, 5, 5, red)
	block(2, -4, 5, 5, red)
end

local function title(parent, text: string, size: number, x, y, w, h)
	local node = label(parent, text, size, WHITE, x, y, w, h)
	node.Font = Enum.Font.SourceSansBold
	make("UIStroke", node, { Color = BLACK, Thickness = 3, Transparency = 0.45 })
	return node
end

-- ctx: gui, player, weapon, others, hud, online, reset (убрать всё своё перед хабом)
function Menu.new(ctx)
	local self = setmetatable({
		ctx = ctx, state = "game", page = "", tab = "game", closet = "character", waiting = nil,
		yaw = math.pi, dragging = false, drag_x = 0, slider = nil, intro = 0, intro_fov = 40, clock = 0,
		cam = CFrame.identity, fov = 40, previewing = false, intro_from = CFrame.identity, k = 1,
		deny_time = 0,
		mod_gun = "rifle", mod_slot = "sight", mod_pick = nil, slot_pick = 1, customizing = false,
		armory = Armory.new(ctx.folder), armory_gun = nil,
		previews = Previews.new(),
		live = {}, rtab = "daily", popup = nil, daily_offered = false,
	}, Menu)

	self.sounds = {
		hover = Audio.player(Sounds.clicks(0.05, { { 0.0, 0.25, 1900, 220 } }, 0.0), -18, "UI", 3),
		click = Audio.player(Sounds.clicks(0.12, { { 0.0, 0.55, 700, 70 }, { 0.025, 0.4, 1500, 110 } }, 0.0), -12, "UI", 3),
		vol_weapon = Audio.player(Sounds.shot(0.22, 1.1, 120, 0.8, 24), -8, "Weapon"),
		vol_hits = Audio.player(Sounds.shield_hit(), -4, "Hits"),
		vol_moves = Audio.player(Sounds.kickoff(), -9, "Moves"),
		bought = Audio.player(Sounds.perk_take(), -6, "UI", 2),
		deny = Audio.player(Sounds.clicks(0.12, { { 0.0, 0.55, 700, 70 }, { 0.025, 0.4, 1500, 110 } }, 0.0), -8, "UI", 2),
	}
	self.sounds.deny.pitch_scale = 0.55
	self.sounds.vol_ui = self.sounds.click
	self.sounds.vol_master = self.sounds.click

	local screen = make("ScreenGui", nil, {
		Name = "Menu", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 10,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	pcall(function()
		screen.ScreenInsets = Enum.ScreenInsets.None
	end)
	screen.Parent = ctx.gui
	self.root = frame(screen, 0, 0, 1152, 648)
	self.scale = make("UIScale", self.root, {})
	self.screens = {}
	self:resize(Vector2.new(1152, 648))

	UIS.InputBegan:Connect(function(input, processed)
		self:on_input(input, processed)
	end)
	UIS.InputChanged:Connect(function(input)
		local kind = input.UserInputType
		if kind ~= Enum.UserInputType.MouseMovement and kind ~= Enum.UserInputType.Touch then
			return
		end
		if self.slider then
			self.slider(input.Position.X)
		elseif self.dragging then
			if self.armory.shown then
				self.armory:drag((input.Position.X - self.drag_x) * 0.012)
			else
				self:turn(self.yaw + (input.Position.X - self.drag_x) * 0.01)
			end
			self.drag_x = input.Position.X
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			self.dragging = false
			self.slider = nil
			local released = self.released
			self.released = nil
			if released then
				released()
			end
		end
	end)
	-- Esc открывает меню Roblox: под ним сразу встаёт наша пауза
	GuiService.MenuOpened:Connect(function()
		self.waiting = nil
		if self.state == "intro" then
			self:enter_game()
		end
		if self.state == "game" then
			self:pause()
		end
	end)

	self:apply_video()
	Skins.apply(ctx.player.model, ctx.weapon)
	return self
end

-- Всё рисуется в «окне» 1152x648, как в Godot, и растягивается под экран
function Menu:resize(viewport: Vector2)
	local k = max(min(viewport.X / 1152, viewport.Y / 648), 0.2) * Canvas.UI
	local w, h = viewport.X / k, viewport.Y / k
	if k == self.k and w == self.w and h == self.h then
		return
	end
	self.k, self.w, self.h = k, w, h
	self.scale.Scale = k
	self.root.Size = UDim2.fromOffset(w, h)
	if next(self.screens) then
		self:rebuild()
	end
end

-- Заново строит открытый экран (после смены размера окна или настройки)
function Menu:rebuild()
	local name = self.visible_screen
	-- картинки гардероба переживают перестройку: забираем их до того, как сломаем экран
	self.previews:release()
	if self.keep_scroll then
		self:keep_scroll()
	end
	for _, screen in self.screens do
		screen:Destroy()
	end
	table.clear(self.screens)
	table.clear(self.live)
	self.slider = nil
	if name == "" or not name then
		return
	end
	local screen = frame(self.root, 0, 0, self.w, self.h)
	self.screens[name] = screen
	if name == "main" then
		self:build_main(screen)
	elseif name == "pause" then
		self:build_pause(screen)
	elseif name == "settings" then
		self:build_settings(screen)
	elseif name == "shop" then
		self:build_shop(screen)
	elseif name == "cases" then
		self:build_cases(screen)
	elseif name == "gunsmith" then
		self:build_gunsmith(screen)
	elseif name == "utility" then
		self:build_utility(screen)
	elseif name == "rewards" then
		self:build_rewards(screen)
	elseif name == "quests" then
		self:build_quests(screen)
	elseif name == "top" then
		self:build_top(screen)
	end
end

-- Сервер прислал банк, покупки и лодаут
function Menu:profile_changed()
	local profile = self.ctx.online.profile
	local wanted = self.wanted
	if wanted and profile.owned[wanted.id] then
		self.wanted = nil
		if wanted.slot then
			self:wear(wanted.slot, wanted.id)
		end
	end
	-- купленный в магазине скин сразу надевается
	local skin = self.wanted_skin
	if skin and profile.skins[Skins.key(skin.kind, skin.index)] then
		self.wanted_skin = nil
		self:wear_skin(skin.kind, skin.index)
	end
	if self.state == "main" then
		self.ctx.weapon:set_loadout(profile.loadout, profile.mods)
		if self.page == "gunsmith" then
			self:show_mods()
		elseif self.page == "shop" or self.page == "cases" then
			self:preview_skin()
		end
	end
	local name = self.visible_screen
	if name == "main" or name == "shop" or name == "cases" or name == "gunsmith" or name == "top" then
		self:rebuild()
	end
end

function Menu:bought(_id: string)
	self.sounds.bought:play()
end

-- что будет стоять на стволе, если взять то, на что смотрят
function Menu:picked_mods(): { [string]: string }
	local equipped = table.clone(self.ctx.online.profile.mods[self.mod_gun] or {})
	if self.mod_pick then
		equipped[self.mod_slot] = if self.mod_pick == "none" then nil else self.mod_pick
	end
	return equipped
end

-- примерка в хабе: ствол в руках с выбранным обвесом, ещё не купленным
function Menu:show_mods()
	if self.state ~= "main" then
		return
	end
	local weapon = self.ctx.weapon
	weapon.lobby = "show"
	weapon:set_mods(self.mod_gun, self:picked_mods())
	weapon:preview(self.mod_gun)
	Skins.apply(self.ctx.player.model, weapon)
	self.armory_gun = self.mod_gun
end

-- в оружейной персонажа в кадре нет
function Menu:hides_player(): boolean
	return self.armory.shown
end

-- Открыть ствол в мастерской: камера подлетает к нему
function Menu:select_gun(id: string)
	self:drop_preview()
	self.mod_gun = id
	if #Mods.options(id, self.mod_slot) == 0 then
		self.mod_slot = "muzzle"
	end
	self.armory_gun = id
	self.denied = nil
	self:show_mods()
	self:rebuild()
end

-- В какую ячейку пойдёт ствол: тяжёлое всегда в третью, остальное в выбранную из первых двух
function Menu:slot_for(id: string, slot: number?): number
	if Arsenal.is_heavy(id) then
		return 3
	end
	return if slot == 2 then 2 else 1
end

-- Купить ствол прямо со страницы и сразу взять в ячейку
function Menu:buy_gun(id: string, slot: number?)
	local profile = self.ctx.online.profile
	if profile.loaded and profile.skulls >= Arsenal.GUNS[id].price then
		self.wanted = { id = id, slot = slot }
		self.ctx.online:buy(id)
	else
		self.sounds.deny:play()
		self.denied = id
	end
end

-- Поставить ствол в ячейку (из другой он меняется местами)
function Menu:wear(slot: number, id: string)
	local profile = self.ctx.online.profile
	slot = self:slot_for(id, slot)
	if slot < 3 and profile.loadout[3 - slot] == id then
		profile.loadout[3 - slot] = profile.loadout[slot]
	end
	profile.loadout[slot] = id
	self.ctx.online:equip(slot, id)
	if self.state == "main" then
		self.ctx.weapon:set_loadout(profile.loadout)
	end
end

-- убрать примерку: на стволах снова то, что действительно стоит
function Menu:drop_preview()
	self.mod_pick = nil
	if self.state ~= "main" then
		return
	end
	local weapon, profile = self.ctx.weapon, self.ctx.online.profile
	for _, id in Arsenal.ORDER do
		weapon:set_mods(id, profile.mods[id])
	end
	Skins.apply(self.ctx.player.model, weapon)
end

function Menu:show(name: string)
	self.visible_screen = name
	self:rebuild()
end

-- Состояния -------------------------------------------------------------

function Menu:turn(angle: number)
	local player = self.ctx.player
	self.yaw = angle
	player.model_yaw = angle
	player.target_yaw = angle
	player.model_cf = rotY(angle)
end

function Menu:view_target(name: string): (CFrame, number)
	local view = VIEWS[name]
	local at_player = self.ctx.player.body.pos
	local sway = V(sin(self.clock * 0.4) * 0.035, sin(self.clock * 0.27) * 0.018, 0)
	return CFrame.lookAt(at_player + view[1] + sway, at_player + view[2]), view[3]
end

-- Хаб: персонаж стоит лицом к камере, матч идёт без нас
function Menu:open_main()
	self.state = "main"
	self.page = ""
	self.previewing = false
	self.deploying = false
	Config.locked = true
	self.ctx.weapon:preview(nil)
	self:turn(math.pi)
	self.ctx.hud:set_visible(false)
	self.ctx.weapon.lobby = "rest"
	self.ctx.weapon.lobby_blend = 1
	self.cam, self.fov = self:view_target("main")
	self:show("main")
end

function Menu:deploy()
	if self.deploying then
		return
	end
	self.deploying = true
	self.ctx.online:deploy()
	self:rebuild()
end

-- Сервер дал место: переносимся туда и заезжаем камерой за спину
function Menu:spawned(pos: Vector3, yaw: number)
	local ctx = self.ctx
	self.deploying = false
	self.state = "intro"
	self.page = ""
	self.previewing = false
	self.intro = 0
	ctx.weapon.lobby = ""
	ctx.weapon.lobby_blend = 0
	ctx.weapon:preview(nil)
	ctx.player:reset()
	ctx.weapon:reset()
	ctx.player:respawn(pos, yaw)
	self:show("")
end

function Menu:enter_game()
	self.state = "game"
	self.page = ""
	self.previewing = false
	Config.locked = false
	self.ctx.weapon.lobby = ""
	self.ctx.hud:set_visible(true)
	self:show("")
end

function Menu:pause()
	self.state = "pause"
	self.page = ""
	Config.locked = true
	self:show("pause")
end

function Menu:resume()
	self.state = "game"
	Config.locked = false
	self:show("")
end

-- катсцена финала важнее любых окон в матче
function Menu:interrupt()
	if self.state == "pause" then
		if self.page ~= "" then
			self:close_page()
		end
		self:resume()
	end
end

function Menu:to_main()
	self.ctx.online:leave()
	self.ctx.reset()
	self:open_main()
end

-- keep: в магазин пришли за конкретной пушкой, выбор не менять
function Menu:open_page(name: string, keep: boolean?)
	self.page = name
	self.waiting = nil
	if name == "settings" then
		if self.state == "pause" then
			self.ctx.hud:set_visible(false)
		end
		self:set_preview(self.tab == "camera")
	elseif name == "utility" then
		if self.state == "pause" then
			self.ctx.hud:set_visible(false)
		end
	elseif name == "gunsmith" then
		if self.state == "pause" then
			self.ctx.hud:set_visible(false)
		end
		-- сразу видно своё оружие: то, что в первом слоте
		self.slot_pick, self.customizing = 1, false
		self.mod_gun = self.ctx.online.profile.loadout[1]
		self.mod_slot, self.mod_pick, self.denied = "sight", nil, nil
		if #Mods.options(self.mod_gun, "sight") == 0 then
			self.mod_slot = "muzzle"
		end
		self.armory_gun = self.mod_gun
		if self.state == "main" then
			self:drop_preview()
			self:show_mods()
		end
	elseif name == "shop" then
		if self.state == "pause" then
			self.ctx.hud:set_visible(false)
		end
		self:set_closet(self.closet)
	elseif name == "cases" then
		self.case = { state = "idle" }
		if self.state == "main" then
			self.ctx.weapon:equip(1)
			self.ctx.weapon.lobby = "low"
		end
		self:face_closet()
		self:preview_skin()
	end
	self:show(name)
end

function Menu:close_page()
	if self.page == "gunsmith" then
		self:drop_preview()
	elseif self.page == "shop" or self.page == "cases" then
		-- примерка снята: на тебе то, что действительно надето
		self.item_pick, self.case = nil, nil
		Skins.apply(self.ctx.player.model, self.ctx.weapon)
		if self.state == "main" then
			self:turn(math.pi)
		end
	end
	self:set_preview(false)
	if self.state == "pause" then
		self.ctx.hud:set_visible(true)
	end
	self.armory_gun, self.wanted, self.wanted_skin = nil, nil, nil
	self.page = ""
	self.waiting = nil
	self.ctx.weapon:preview(nil)
	if self.state == "main" then
		self.ctx.weapon:equip(1)
		self.ctx.weapon.lobby = "rest"
	end
	self:show(if self.state == "main" then "main" else "pause")
end

-- Вкладка «Camera»: за настройками видно, как будет в игре
function Menu:set_preview(on: boolean)
	if on == self.previewing then
		return
	end
	self.previewing = on
	local weapon = self.ctx.weapon
	if on then
		if self.state == "main" then
			self:turn(0)
			weapon.lobby = ""
		else
			self.cam, self.fov = weapon:camera_cframe(), weapon.cam_fov
		end
	elseif self.state == "main" then
		self:turn(math.pi)
		weapon.lobby = "rest"
	end
end

-- что висит на стене: на стволах то, что стоит, на открытом в мастерской ещё и примерка
function Menu:hang_guns()
	local profile = self.ctx.online.profile
	local mods = {}
	for _, id in Arsenal.ORDER do
		mods[id] = profile.mods[id] or {}
	end
	if self.page == "gunsmith" and self.armory_gun then
		mods[self.mod_gun] = self:picked_mods()
	end
	self.armory:sync(profile, mods, Arsenal.category(self.armory_gun or self.mod_gun))
end

-- Где стоит камера в этом кадре (в метрах)
function Menu:camera(delta: number, game_view: CFrame, game_fov: number): (CFrame, number)
	self:tick_live(delta)
	self:case_step(delta)
	self.clock += delta
	local armory = self.state == "main" and IN_ARMORY[self.page] == true
	if not armory then
		self.armory:hide()
	end
	if self.previewing then
		local k = 1 - exp(-10 * delta)
		self.cam = self.cam:Lerp(self.ctx.weapon:rig_cframe(), k)
		self.fov = Mathx.lerp(self.fov, Config.values.fov, k)
	elseif armory then
		-- список слева, ствол крупно в свободной части экрана над кнопками
		local from, to = 396 / self.w, (self.w - 32) / self.w
		local middle = (floor((self.h - 648) / 2) + 250) / self.h
		local tall = 290 / self.h
		local fresh = not self.armory.shown
		self.armory:show()
		self:hang_guns()
		self.armory:focus(self.armory_gun)
		if fresh then
			-- в комнату входим склейкой: ствол на стенде виден сразу
			self.cam, self.fov = self.armory:view(self.w / self.h, from, to, middle, tall)
		end
		self.armory:step(delta, self.cam)
		local target, fov = self.armory:view(self.w / self.h, from, to, middle, tall)
		local k = 1 - exp(-6 * delta)
		self.cam = self.cam:Lerp(target, k)
		self.fov = Mathx.lerp(self.fov, fov, k)
	elseif self.state == "main" then
		if self.visible_screen == "main" and self.shown_count ~= self.ctx.online:count() then
			self:rebuild()
		end
		local target, fov = self:closet_view()
		if not target then
			target, fov = self:view_target(if self.page == "shop" then self.closet else "main")
		end
		-- из оружейной обратно к персонажу без пролёта сквозь всю карту
		local far = (self.cam.Position - target.Position).Magnitude > 30
		local k = if far then 1 else 1 - exp(-7 * delta)
		self.cam = self.cam:Lerp(target, k)
		self.fov = Mathx.lerp(self.fov, fov, k)
	elseif self.state == "intro" then
		self.intro = min(self.intro + delta / INTRO_TIME, 1)
		local back = 1 - Mathx.smoothstep(0, 1, self.intro)
		self.cam = game_view * CFrame.new(0, 0.7 * back, 2.6 * back)
		self.fov = game_fov + 14 * back
		if self.intro >= 1 then
			self:enter_game()
		end
	else
		return game_view, game_fov
	end
	return self.cam, self.fov
end

-- Ввод ------------------------------------------------------------------

-- На телефоне в левом верхнем углу сидит кнопка Roblox, поэтому заголовки там отъезжают вправо
function Menu:on_input(input, processed: boolean)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		-- в главном меню персонажа можно покрутить мышью
		if not processed and self.state == "main" and (self.page == "" or self.page == "shop" or self.page == "cases" or IN_ARMORY[self.page]) then
			self.dragging = true
			self.drag_x = input.Position.X
		end
		return
	end
	if input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end
	local code = input.KeyCode
	if self.waiting then
		if code ~= Enum.KeyCode.Escape then
			Config.bind(self.waiting, code)
		end
		self.waiting = nil
		self:rebuild()
		return
	end
	if UIS:GetFocusedTextBox() then
		return
	end
	if code == Enum.KeyCode.M or code == Enum.KeyCode.P then
		if self.page ~= "" then
			self:close_page()
		elseif self.state == "game" then
			self:pause()
		elseif self.state == "pause" then
			self:resume()
		end
	end
end

-- Заготовки -------------------------------------------------------------

function Menu:button(parent, x, y, w, h, text: string, action, size: number?, align: string?, on: boolean?)
	local button = make("TextButton", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BorderSizePixel = 0,
		AutoButtonColor = false, Text = "", BackgroundColor3 = if on then ACCENT else WHITE,
		BackgroundTransparency = if on then 0 else 0.92, Selectable = false,
	})
	corner(button, 4)
	local stripe = frame(button, 0, 0, 5, h, ACCENT)
	stripe.Visible = false
	local pad = if align == "left" then 16 else 0
	local words = label(button, text, size or 16, if on then INK else TEXT, pad, 0, w - pad, h, align or "center")
	words.Font = Enum.Font.SourceSansBold
	button.MouseEnter:Connect(function()
		self.sounds.hover:play()
		button.BackgroundColor3 = if on then ACCENT_LIGHT else WHITE
		button.BackgroundTransparency = if on then 0 else 0.82
		stripe.Visible = not on
	end)
	button.MouseLeave:Connect(function()
		button.BackgroundColor3 = if on then ACCENT else WHITE
		button.BackgroundTransparency = if on then 0 else 0.92
		stripe.Visible = false
	end)
	button.Activated:Connect(function()
		self.sounds.click:play()
		action()
	end)
	return button, words
end

-- затемнение слева, чтобы кнопки читались поверх игры. solid: за списком
-- стоит стена оружейной крупным планом, и её подписи не должны просвечивать
function Menu:shade(screen, width: number, solid: boolean?)
	local node = frame(screen, 0, 0, width, self.h, C(0.02, 0.03, 0.05))
	make("UIGradient", node, {
		Transparency = NumberSequence.new(if solid then {
			NumberSequenceKeypoint.new(0, 0.02), NumberSequenceKeypoint.new(0.84, 0.07), NumberSequenceKeypoint.new(1, 1),
		} else {
			NumberSequenceKeypoint.new(0, 0.12), NumberSequenceKeypoint.new(0.55, 0.38), NumberSequenceKeypoint.new(1, 1),
		}),
	})
end

-- окно по центру с затемнением вокруг
function Menu:window(screen, w: number, h: number, dim: number, center_x: number?)
	if dim > 0 then
		local back = frame(screen, 0, 0, self.w, self.h, C(0.01, 0.015, 0.03), 1 - dim)
		back.Active = true
	end
	local panel = frame(screen, floor((center_x or self.w / 2) - w / 2), floor((self.h - h) / 2), w, h, PANEL, 0.06)
	panel.Active = true
	corner(panel, 4)
	return panel
end

-- Экраны ----------------------------------------------------------------

-- Сколько черепов лежит в банке
function Menu:balance(parent, x: number, y: number, w: number)
	local profile = self.ctx.online.profile
	local box = frame(parent, x, y, w, 56, PANEL, 0.2)
	corner(box, 4)
	skull_icon(box, 34, 27, 1.5)
	-- в узкой плашке подпись уходит под число, иначе налезает на него
	local narrow = w < 280
	local amount = label(box, tostring(profile.skulls), if narrow then 24 else 28, WHITE, 66, if narrow then 2 else 6, w - 76, if narrow then 34 else 44)
	amount.Font = Enum.Font.SourceSansBold
	local note = if not profile.loaded then "loading..." elseif profile.persistent then "skulls" else "not saved in test"
	label(box, note, if narrow then 11 else 13, MUTED, if narrow then 66 else w - 122, if narrow then 35 else 18, 120, if narrow then 16 else 20,
		if narrow then "left" else "right")
end

function Menu:build_pause(screen)
	local panel = self:window(screen, 760, 470, 0.5)
	title(panel, "MENU", 34, 30, 22, 270, 46)
	local rows = {
		{ "RESUME", function() self:resume() end, true },
		{ "SETTINGS", function() self:open_page("settings") end },
		{ "BACK TO HUB", function() self:to_main() end },
	}
	for i, row in rows do
		self:button(panel, 30, 88 + (i - 1) * 56, 270, if row[3] then 50 else 44, row[1], row[2], if row[3] then 24 else 20, "left", row[3])
	end
	label(panel, "The match goes on while this is open", 13, MUTED, 30, 430, 280, 22)
	label(panel, "CONTROLS", 16, ACCENT, 344, 26, 300, 24)
	local key = Config.key_name
	local lines = {
		{ "Move", table.concat({ key("forward"), key("left"), key("back"), key("right") }, " ") },
		{ "Sprint", key("sprint") },
		{ "Jump, again in the air", key("jump") },
		{ "Crouch, slide while sprinting", key("crouch") },
		{ "Wall ride", "jump along it + " .. key("forward") },
		{ "Lean", key("lean_left") .. "  " .. key("lean_right") },
		{ "Reload", key("reload") },
		{ "Weapons", "1-4, mouse wheel" },
		{ "Heavy weapon", "3" },
		{ "Shield potion", "4, then LMB" },
		{ "Fire / aim", "LMB / RMB" },
		{ "Aim 1st / 3rd person", key("aim_view") },
		{ "Swap shoulder", key("shoulder") },
		{ "Skull perk", table.concat({ key("perk1"), key("perk2"), key("perk3") }, " ") },
		{ "Gadget", key("utility") },
		{ "Menu", "M  (or Esc)" },
	}
	-- на телефоне клавиш нет: рассказываем про пальцы
	if Input.touch then
		lines = {
			{ "Move", "left thumb" },
			{ "Sprint", "push the stick to the edge" },
			{ "Look", "drag the right side" },
			{ "Fire", "round button, drag to aim" },
			{ "Aim", "tap once, tap to stop" },
			{ "Jump, again in the air", "arrows" },
			{ "Slide", "SLIDE while sprinting" },
			{ "Wall ride", "jump along a wall" },
			{ "Reload", "circle arrow" },
			{ "Weapons", "tap the slot" },
			{ "Gadget", "tap its slot" },
			{ "Skull perk", "tap the card" },
			{ "Scores", "SCORE button" },
		}
	end
	for i, line in lines do
		label(panel, line[1], 15, MUTED, 344, 34 + i * 27, 230, 22)
		label(panel, line[2], 15, TEXT, 580, 34 + i * 27, 160, 22)
	end
end

function Menu:apply_video()
	Config.apply_colors()
	Lighting.GlobalShadows = Config.values.shadows
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect")
	if bloom then
		bloom.Enabled = Config.values.bloom
	end
	self.ctx.others:recolor()
end

-- настройку поменяли: картинка и обводка обновляются сразу
-- Картинка прицела в настройках: те же палки, что в бою
function Menu:draw_cross(box)
	if not box or not box.Parent then
		return
	end
	for _, old in self.cross_bars or {} do
		old:Destroy()
	end
	self.cross_bars = {}
	local values = Config.values
	local color = Config.CROSSHAIRS[values.crosshair][2]
	local length, width, gap = values.cross_size, values.cross_width, values.cross_gap
	local cx, cy, half = floor(box.Size.X.Offset / 2), floor(box.Size.Y.Offset / 2), floor(width / 2)
	local bars = {}
	if length > 0 then
		bars = { { gap, -half, length, width }, { -gap - length, -half, length, width },
			{ -half, gap, width, length }, { -half, -gap - length, width, length } }
	end
	if values.cross_dot then
		table.insert(bars, { -half, -half, width, width })
	end
	if values.cross_outline then
		for _, r in bars do
			table.insert(self.cross_bars, frame(box, cx + r[1] - 1, cy + r[2] - 1, r[3] + 2, r[4] + 2, C(0, 0, 0)))
		end
	end
	for _, r in bars do
		table.insert(self.cross_bars, frame(box, cx + r[1], cy + r[2], r[3], r[4], color))
	end
end

-- Сохранённые настройки пришли с сервера: переодеться и перерисовать меню
function Menu:settings_loaded()
	-- некупленный скин из старого сохранения не надеваем
	if not self:skin_owned("character", Config.values.skin) then
		Config.values.skin = 1
	end
	if not self:skin_owned("weapon", Config.values.gun_skin) then
		Config.values.gun_skin = 1
	end
	self:check_wear()
	self:apply_video()
	Skins.apply(self.ctx.player.model, self.ctx.weapon)
	self.ctx.online:look()
	self:rebuild()
end

function Menu:put(key: string, value)
	Config.values[key] = value
	self:draw_cross(self.cross_preview)
	self:apply_video()
	if key == "bots_fire" then
		self.ctx.online:bots_fire()
	end
end

function Menu:slider_row(panel, y: number, text: string, key: string, low: number, high: number, step: number, format: string, label_width: number)
	local width = panel.Size.X.Offset - 60
	label(panel, text, 17, TEXT, 30, y, label_width, 30)
	local x = 30 + label_width + 12
	local w = width - label_width - 12 - 82
	local hit = make("TextButton", panel, {
		Position = UDim2.fromOffset(x, y + 3), Size = UDim2.fromOffset(w, 24), Text = "",
		BackgroundTransparency = 1, AutoButtonColor = false, Selectable = false,
	})
	local track = frame(hit, 0, 9, w, 6, WHITE, 0.84)
	corner(track, 3)
	local fill = frame(track, 0, 0, 0, 6, ACCENT)
	corner(fill, 3)
	local knob = frame(hit, 0, 5, 14, 14, WHITE)
	corner(knob, 7)
	local amount = label(panel, "", 16, ACCENT, x + w + 12, y, 70, 30, "right")
	local function paint()
		local value = Config.values[key]
		local part = math.clamp((value - low) / (high - low), 0, 1)
		fill.Size = UDim2.fromOffset(floor(w * part + 0.5), 6)
		knob.Position = UDim2.fromOffset(floor(w * part - 7 + 0.5), 5)
		amount.Text = if format == "%" then ("%d%%"):format(floor(value * 100 + 0.5)) else format:format(value)
	end
	local function drag(mouse_x: number)
		local part = math.clamp((mouse_x - track.AbsolutePosition.X) / max(track.AbsoluteSize.X, 1), 0, 1)
		local value = low + floor(part * (high - low) / step + 0.5) * step
		self:put(key, math.clamp(value, low, high))
		paint()
	end
	hit.MouseButton1Down:Connect(function(mouse_x)
		self.slider = drag
		if string.sub(key, 1, 4) == "vol_" then
			self.released = function()
				self.sounds[key]:play()
			end
		end
		drag(mouse_x)
	end)
	paint()
end

function Menu:toggle_row(panel, y: number, text: string, key: string, label_width: number)
	label(panel, text, 17, TEXT, 30, y, label_width, 30)
	local on = Config.values[key]
	self:button(panel, 30 + label_width + 12, y + 2, 120, 26, if on then "On" else "Off", function()
		self:put(key, not Config.values[key])
		self:rebuild()
	end, 16, "center", on)
end

function Menu:choice_row(panel, y: number, text: string, key: string, options, names, label_width: number)
	label(panel, text, 17, TEXT, 30, y, label_width, 30)
	local index = table.find(options, Config.values[key]) or 1
	local x = 30 + label_width + 12
	local w = if self.previewing then 120 else 210
	local function switch(step: number)
		self:put(key, options[(index - 1 + step) % #options + 1])
		self:rebuild()
	end
	self:button(panel, x, y + 2, 44, 26, "<", function()
		switch(-1)
	end)
	label(panel, names[index], 17, ACCENT, x + 50, y, w, 30, "center")
	self:button(panel, x + 56 + w, y + 2, 44, 26, ">", function()
		switch(1)
	end)
end

function Menu:build_settings(screen)
	local side = self.previewing
	local center = self.w / 2
	if side then
		-- персонаж смещён от плеча камеры в другую сторону, панель уезжает от него
		center = self.w * (if Config.values.cam_shoulder > 0 then 0.76 else 0.24)
	end
	local w, h = if side then 500 else 760, 560
	local panel = self:window(screen, w, h, if side then 0 else 0.55, center)
	if side then
		local color = Config.crosshair
		local cx, cy = floor(self.w / 2), floor(self.h / 2)
		frame(screen, cx - 14, cy - 1, 9, 2, color)
		frame(screen, cx + 5, cy - 1, 9, 2, color)
		frame(screen, cx - 1, cy - 14, 2, 9, color)
		frame(screen, cx - 1, cy + 5, 2, 9, color)
	end
	title(panel, "SETTINGS", 30, 30, 18, 300, 40)
	local tab_w = floor((w - 60 - 5 * 6) / 6)
	for i, entry in TABS do
		self:button(panel, 30 + (i - 1) * (tab_w + 6), 70, tab_w, 34, entry[2], function()
			self.tab = entry[1]
			self.waiting = nil
			self:set_preview(entry[1] == "camera")
			self:rebuild()
		end, if side then 15 else 18, "center", self.tab == entry[1])
	end

	local top, gap = 122, 38
	local lw = if side then 170 else 320
	local values = Config.values
	if self.tab == "game" then
		self:slider_row(panel, top, "Mouse sensitivity", "sens", 0.2, 3.0, 0.05, "x%.2f", lw)
		self:slider_row(panel, top + gap, "Aim sensitivity", "aim_sens", 0.2, 1.5, 0.05, "x%.2f", lw)
		self:toggle_row(panel, top + gap * 2, "Invert mouse Y", "invert_y", lw)
		local outlines, numbers = {}, {}
		for i, entry in Config.OUTLINES do
			outlines[i], numbers[i] = entry[1], i
		end
		self:choice_row(panel, top + gap * 3, "Enemy outline", "outline", numbers, outlines, lw)
		if Rules.BOTS then
			self:toggle_row(panel, top + gap * 4, "Bots shoot", "bots_fire", lw)
		end
		label(panel, "Low input lag: Esc > Settings > Maximum Frame Rate > 240", 14, MUTED, 30, top + gap * (if Rules.BOTS then 5 else 4) + 12, w - 60, 22)
	elseif self.tab == "aim" then
		local colors, numbers = {}, {}
		for i, entry in Config.CROSSHAIRS do
			colors[i], numbers[i] = entry[1], i
		end
		self:choice_row(panel, top, "Aim view", "aim_view", { 1, 2 }, { "First person", "Third person" }, lw)
		self:choice_row(panel, top + gap, "Crosshair color", "crosshair", numbers, colors, lw)
		self:slider_row(panel, top + gap * 2, "Line length", "cross_size", 0, 20, 1, "%d", lw)
		self:slider_row(panel, top + gap * 3, "Center gap", "cross_gap", 0, 14, 1, "%d", lw)
		self:slider_row(panel, top + gap * 4, "Thickness", "cross_width", 1, 5, 1, "%d", lw)
		self:toggle_row(panel, top + gap * 5, "Center dot", "cross_dot", lw)
		self:toggle_row(panel, top + gap * 6, "Black outline", "cross_outline", lw)
		-- как прицел выглядит сейчас
		local box = frame(panel, 30, top + gap * 7 + 6, w - 60, 78, C(0.32, 0.36, 0.42), 0)
		self.cross_preview = box
		self:draw_cross(box)
		label(panel, ("%s switches the view in game"):format(Config.key_name("aim_view")), 13, MUTED, 8, 54, 300, 18).Parent = box
	elseif self.tab == "camera" then
		self:slider_row(panel, top, "Distance", "cam_distance", 1.5, 6.0, 0.1, "%.1f m", lw)
		self:slider_row(panel, top + gap, "Side offset", "cam_side", 0.0, 2.0, 0.05, "%.2f m", lw)
		self:slider_row(panel, top + gap * 2, "Height", "cam_height", -0.3, 1.0, 0.05, "%.2f m", lw)
		self:choice_row(panel, top + gap * 3, "Shoulder", "cam_shoulder", { -1, 1 }, { "Left", "Right" }, lw)
		self:slider_row(panel, top + gap * 4, "Field of view", "fov", 65, 100, 1, "%d", lw)
		self:slider_row(panel, top + gap * 5, "Camera shake", "shake", 0.0, 1.5, 0.05, "%", lw)
		label(panel, "Presets", 15, MUTED, 30, top + gap * 6 + 6, 200, 22)
		local preset_w = floor((w - 60 - 3 * 6) / 4)
		for i, preset in PRESETS do
			local chosen = math.abs(values.cam_distance - preset[2]) < 0.01 and math.abs(values.cam_side - preset[3]) < 0.01
				and math.abs(values.cam_height - preset[4]) < 0.01
			self:button(panel, 30 + (i - 1) * (preset_w + 6), top + gap * 6 + 32, preset_w, 28, preset[1], function()
				values.cam_distance, values.cam_side, values.cam_height = preset[2], preset[3], preset[4]
				self:rebuild()
			end, 16, "center", chosen)
		end
		label(panel, ("In game, %s moves the camera to the other shoulder"):format(Config.key_name("shoulder")), 14, MUTED,
			30, top + gap * 6 + 70, w - 60, 22)
	elseif self.tab == "keys" then
		for i, action in Config.ACTIONS do
			local column = (i - 1) // 8
			local row = (i - 1) % 8
			local x = 30 + column * 357
			label(panel, action[2], 16, TEXT, x, top + row * 40, 180, 30)
			local id = action[1]
			self:button(panel, x + 185, top + row * 40 + 2, 150, 28,
				if self.waiting == id then "Press a key..." else Config.key_name(id), function()
					self.waiting = id
					self:rebuild()
				end, 16, "center", self.waiting == id)
		end
		label(panel, "Ctrl also crouches  •  1-5 and wheel: weapons  •  M: menu", 14, MUTED, 30, top + 8 * 40 + 6, w - 60, 22)
	elseif self.tab == "video" then
		self:toggle_row(panel, top, "Shadows", "shadows", lw)
		self:toggle_row(panel, top + gap, "Glow", "bloom", lw)
		self:toggle_row(panel, top + gap * 2, "Show FPS", "show_fps", lw)
		label(panel, "Frame rate limit and graphics quality are in the Roblox menu:", 15, MUTED, 30, top + gap * 3 + 14, w - 60, 22)
		label(panel, "Esc > Settings > Maximum Frame Rate  (240 gives the least input lag)", 15, TEXT, 30, top + gap * 3 + 40, w - 60, 22)
	elseif self.tab == "sound" then
		self:slider_row(panel, top, "Master volume", "vol_master", 0, 1, 0.05, "%", lw)
		self:slider_row(panel, top + gap, "Gunshots and reload", "vol_weapon", 0, 1, 0.05, "%", lw)
		self:slider_row(panel, top + gap * 2, "Hits and shield", "vol_hits", 0, 1, 0.05, "%", lw)
		self:slider_row(panel, top + gap * 3, "Steps, slides, walls", "vol_moves", 0, 1, 0.05, "%", lw)
		self:slider_row(panel, top + gap * 4, "Menu", "vol_ui", 0, 1, 0.05, "%", lw)
		label(panel, "Release a slider to hear a sample", 14, MUTED, 30, top + gap * 5 + 8, w - 60, 22)
	end

	self:button(panel, 30, h - 62, 160, 38, "Reset tab", function()
		self:reset_tab()
	end, 16)
	self:button(panel, w - 210, h - 62, 180, 38, "BACK", function()
		self:close_page()
	end, 18, "center", true)
end

function Menu:reset_tab()
	local groups = {
		game = { "sens", "aim_sens", "invert_y", "outline", "bots_fire" },
		aim = { "aim_view", "crosshair", "cross_size", "cross_gap", "cross_width", "cross_dot", "cross_outline" },
		camera = { "cam_distance", "cam_side", "cam_height", "cam_shoulder", "fov", "shake" },
		video = { "shadows", "bloom", "show_fps" },
		sound = { "vol_master", "vol_weapon", "vol_hits", "vol_moves", "vol_ui" },
	}
	if self.tab == "keys" then
		Config.reset_keys()
	else
		Config.reset(groups[self.tab])
	end
	self:apply_video()
	if self.tab == "game" then
		self.ctx.online:bots_fire()
	end
	self:rebuild()
end

-- Картинка ствола сбоку (дулом влево) с обвесами и раскраской
function Menu:gun_icon(parent, id: string, mods, x: number, y: number, w: number, h: number)
	local view = make("ViewportFrame", parent, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1,
		Ambient = C(0.75, 0.75, 0.8), LightColor = C(1.0, 0.97, 0.92), LightDirection = V(1, -1.2, -0.4),
	})
	local world = make("WorldModel", view, {})
	local root = Armory.model(id, mods or {})
	local low, high = Armory.bounds(root)
	local center = (low + high) / 2
	root:walk(CFrame.identity, Vector3.one, true, function(node, cf, scale, visible)
		if not visible then
			return
		end
		make("Part", world, {
			Anchored = true, Size = node.size * scale * Mathx.S, Color = node.color, Material = node.material,
			Transparency = node.alpha, CFrame = Mathx.studs(cf - center),
		})
	end)
	local fov = 20
	local t = 2 * math.tan(math.rad(fov / 2))
	local distance = max((high.Z - low.Z) * 1.1 / (t * w / h), (high.Y - low.Y) * 1.2 / t)
	local camera = make("Camera", view, { FieldOfView = fov })
	camera.CFrame = Mathx.studs(CFrame.lookAt(V(-distance, 0, 0), Vector3.zero))
	view.CurrentCamera = camera
	return view
end

local function bold(node)
	node.Font = Enum.Font.SourceSansBold
	return node
end

-- Оружейная, как в обычных шутерах: слева два слота и список стволов,
-- справа крупно выбранный ствол и большая кнопка EQUIP
function Menu:build_gunsmith(screen)
	local profile = self.ctx.online.profile
	if not profile.owned[self.mod_gun] then
		self.customizing = false
	end
	if self.state == "main" then
		self:shade(screen, 520, true)
	else
		local back = frame(screen, 0, 0, self.w, self.h, C(0.03, 0.04, 0.07), 0.1)
		back.Active = true
	end
	local host = frame(screen, 0, floor((self.h - 648) / 2), self.w, 648)
	title(host, "ARMORY", 34, 32 + if Input.touch then 50 else 0, 14, 240, 46)
	label(host, "Pick a slot, pick a gun, press EQUIP", 14, MUTED, 32 + if Input.touch then 50 else 0, 58, LIST_W, 20)
	self:balance(host, self.w - 252, 18, 220)

	-- три слота: с чем идёшь в бой. В третьем только тяжёлое
	local target = self:slot_for(self.mod_gun, self.slot_pick)
	for slot = 1, 3 do
		local id = profile.loadout[slot]
		local chosen = target == slot
		local card = self:button(host, 32 + (slot - 1) * 115, 86, 110, 88, "", function()
			self.slot_pick = slot
			self:select_gun(profile.loadout[slot])
		end)
		if chosen then
			make("UIStroke", card, { Color = ACCENT, Thickness = 2 })
		end
		bold(label(card, if slot == 3 then "3 • HEAVY" else `SLOT {slot}`, 12, if chosen then ACCENT else MUTED, 8, 4, 98, 18))
		self:gun_icon(card, id, profile.mods[id], 5, 22, 100, 42)
		local name = bold(label(card, Arsenal.GUNS[id].title, 13, TEXT, 4, 65, 102, 20, "center"))
		name.TextScaled = true
		make("UITextSizeConstraint", name, { MaxTextSize = 14, MinTextSize = 8 })
	end

	if self.customizing then
		self:build_attachments(host)
	else
		self:build_gun_list(host)
	end
	self:button(host, 32, 588, LIST_W, 44, if self.customizing then "BACK TO GUNS" else "BACK", function()
		if self.customizing then
			self:customize(false)
		else
			self:close_page()
		end
	end, 20)
	self:build_showcase(host)
end

function Menu:build_gun_list(host)
	local profile = self.ctx.online.profile
	-- вкладки по видам оружия
	local open = Arsenal.category(self.mod_gun)
	local list = {}
	local wide = floor((LIST_W - (#Arsenal.CATEGORIES - 1) * 3) / #Arsenal.CATEGORIES)
	for i, group in Arsenal.CATEGORIES do
		local on = group.id == open
		if on then
			list = group.list
		end
		self:button(host, 32 + (i - 1) * (wide + 3), 182, wide, 32, TAB_SHORT[group.id], function()
			-- на вкладке сразу смотрим на своё, если что-то из неё взято
			local pick = group.list[1]
			for _, id in profile.loadout do
				if table.find(group.list, id) then
					pick = id
					break
				end
			end
			self:select_gun(pick)
		end, 11, "center", on)
	end
	for i, id in list do
		local gun = Arsenal.GUNS[id]
		local row = self:button(host, 32, 222 + (i - 1) * 63, LIST_W, 58, "", function()
			self:select_gun(id)
		end)
		if id == self.mod_gun then
			local mark = frame(row, 0, 0, LIST_W, 58, WHITE, 0.86)
			corner(mark, 4)
			make("UIStroke", mark, { Color = WHITE, Thickness = 2 })
		end
		self:gun_icon(row, id, profile.mods[id], 6, 5, 112, 48)
		bold(label(row, gun.title, 18, gun.color:Lerp(WHITE, 0.35), 126, 6, 208, 24))
		local at = table.find(profile.loadout, id)
		if at then
			bold(label(row, `EQUIPPED  •  SLOT {at}`, 13, ACCENT, 126, 31, 208, 20))
		elseif profile.owned[id] then
			label(row, "OWNED", 13, GOOD, 126, 31, 208, 20)
		else
			bold(label(row, tostring(gun.price), 17, WHITE, 126, 31, 26, 20, "right"))
			skull_icon(row, 168, 41, 0.62)
		end
	end
end

-- Обвесы выбранного ствола: щелчок по строке примеряет, кнопка справа ставит или покупает
function Menu:build_attachments(host)
	local online = self.ctx.online
	local profile = online.profile
	local gun = self.mod_gun
	local equipped = profile.mods[gun] or {}
	label(host, "ATTACHMENTS", 14, MUTED, 32, 182, 300, 20)
	for i, slot in Mods.SLOTS do
		local usable = #Mods.options(gun, slot.id) > 0
		local tab, word = self:button(host, 32 + (i - 1) * 69, 204, 64, 30, SLOT_SHORT[slot.id], function()
			if usable then
				self:drop_preview()
				self.mod_slot = slot.id
				self:show_mods()
				self:rebuild()
			end
		end, 14, "center", self.mod_slot == slot.id)
		if not usable then
			tab.BackgroundTransparency = 0.97
			word.TextTransparency = 0.7
		end
	end

	local rows = { "none" }
	for _, id in Mods.options(gun, self.mod_slot) do
		table.insert(rows, id)
	end
	local current = equipped[self.mod_slot] or "none"
	local pick = self.mod_pick or current
	local function put(id: string)
		local want = if id == "none" then nil else id
		local list = table.clone(profile.mods[gun] or {})
		list[self.mod_slot] = want
		profile.mods[gun] = list
		online:mod_equip(gun, self.mod_slot, want)
		self.mod_pick = nil
		self:show_mods()
		self:rebuild()
	end
	for i, id in rows do
		local mod = Mods.LIST[id]
		local y = 242 + (i - 1) * 58
		local owned = mod == nil or profile.mods_owned[Mods.key(gun, id)] == true
		local row = self:button(host, 32, y, 236, 54, "", function()
			self.mod_pick = id
			self:show_mods()
			self:rebuild()
		end)
		if pick == id then
			make("UIStroke", row, { Color = ACCENT, Thickness = 2 })
		end
		if mod then
			bold(label(row, mod.title, 17, WHITE, 10, 3, 220, 20))
			label(row, "+ " .. mod.pro, 12, GOOD, 10, 22, 220, 16)
			if mod.con ~= "" then
				label(row, "− " .. mod.con, 12, BAD, 10, 36, 220, 16)
			end
		else
			label(row, "Nothing", 17, TEXT, 10, 0, 200, 54)
		end
		if current == id then
			local box = frame(host, 274, y, 98, 54, WHITE, 0.88)
			corner(box, 4)
			bold(label(box, "EQUIPPED", 13, GOOD, 0, 0, 98, 54, "center"))
		elseif owned then
			self:button(host, 274, y, 98, 54, "EQUIP", function()
				put(id)
			end, 18, "center", true)
		else
			local can = profile.loaded and profile.skulls >= mod.price
			local key = Mods.key(gun, id)
			local buy = self:button(host, 274, y, 98, 54, "", function()
				self.mod_pick = id
				if profile.loaded and profile.skulls >= mod.price then
					online:mod_buy(gun, id)
					self.mod_pick = nil
				else
					self.sounds.deny:play()
					self.denied = key
				end
				self:show_mods()
				self:rebuild()
			end, 16, "center", can)
			bold(label(buy, if can then "BUY" elseif self.denied == key then "NOT ENOUGH" else "PRICE",
				if self.denied == key and not can then 12 else 14,
				if can then INK else (if self.denied == key then BAD else MUTED), 0, 5, 98, 20, "center"))
			bold(label(buy, tostring(mod.price), 19, if can then INK else WHITE, 18, 27, 36, 22, "right"))
			skull_icon(buy, 70, 39, 0.75)
		end
	end
end

-- Правая часть: сам ствол, его цифры и главная кнопка
function Menu:build_showcase(host)
	local profile = self.ctx.online.profile
	local gun = self.mod_gun
	local info = Arsenal.GUNS[gun]
	local left, right = 396, self.w - 32
	local mid = floor((left + right) / 2)
	if self.state ~= "main" then
		-- в матче комнаты оружейной нет: крупная картинка ствола
		local box = frame(host, mid - 270, 86, 540, 296, WHITE, 0.95)
		corner(box, 6)
		self:gun_icon(box, gun, self:picked_mods(), 10, 8, 520, 280)
		label(host, "Changes apply when you respawn", 14, ACCENT, left, 528, 420, 20)
	else
		label(host, "drag to rotate", 13, MUTED, mid - 100, 90, 200, 18, "center")
	end
	title(host, info.title, 34, left, 448, 430, 42).TextColor3 = info.color:Lerp(WHITE, 0.35)
	local about = label(host, info.about, 14, TEXT, left, 492, right - left - 290, 36)
	about.TextWrapped = true

	-- полоски: как сейчас и что изменится с примеркой
	local card = frame(host, right - 262, 390, 262, 160, PANEL, 0.2)
	corner(card, 6)
	local equipped = profile.mods[gun] or {}
	local now = Mods.stats(gun, Mods.spec(gun, equipped))
	local after = Mods.stats(gun, Mods.spec(gun, self:picked_mods()))
	local mag = Mods.spec(gun, self:picked_mods()).mag
	label(card, if info.fire == "melee" then "Melee" elseif mag == 1 then "1 shot, then reload" else `{mag} rounds`,
		13, TEXT, 12, 3, 238, 18)
	for i, stat in now do
		local y = 25 + (i - 1) * 19
		label(card, stat[1], 13, MUTED, 12, y - 5, 90, 18)
		local track = frame(card, 96, y + 1, 154, 7, WHITE, 0.86)
		corner(track, 3)
		local a, b = floor(154 * stat[2] + 0.5), floor(154 * after[i][2] + 0.5)
		corner(frame(track, 0, 0, math.min(a, b), 7, ACCENT), 3)
		if b > a then
			frame(track, a, 0, b - a, 7, GOOD)
		elseif a > b then
			frame(track, b, 0, a - b, 7, BAD, 0.2)
		end
	end

	local slot = self:slot_for(gun, self.slot_pick)
	if not profile.owned[gun] then
		local can = profile.loaded and profile.skulls >= info.price
		local buy = self:button(host, left, 566, 340, 64, "", function()
			self:buy_gun(gun, slot)
			self:rebuild()
		end, 18, "center", can)
		bold(label(buy, if can then "BUY & EQUIP" else "NOT ENOUGH SKULLS", if can then 26 else 20,
			if can then INK else (if self.denied == gun then BAD else MUTED), 18, 0, 240, 64))
		bold(label(buy, tostring(info.price), 30, if can then INK else WHITE, 244, 0, 50, 64, "right"))
		skull_icon(buy, 316, 31, 1.2)
		return
	end
	if profile.loadout[slot] == gun then
		local box = frame(host, left, 566, 340, 64, WHITE, 0.86)
		corner(box, 4)
		bold(label(box, `✓ EQUIPPED IN SLOT {slot}`, 22, GOOD, 0, 0, 340, 64, "center"))
	else
		self:button(host, left, 566, 340, 64, `EQUIP TO SLOT {slot}`, function()
			self:wear(slot, gun)
			self:show_mods()
			self:rebuild()
		end, 26, "center", true)
	end
	-- у катаны, лука и других обвесов нет
	for _, part in Mods.SLOTS do
		if #Mods.options(gun, part.id) > 0 then
			self:button(host, left + 352, 566, 190, 64, if self.customizing then "DONE" else "ATTACHMENTS", function()
				self:customize(not self.customizing)
			end, 20)
			break
		end
	end
end

-- Открыть или закрыть обвесы выбранного ствола
function Menu:customize(on: boolean)
	self:drop_preview()
	self.customizing = on
	self:show_mods()
	self:rebuild()
end

-- Вкладка UTILITY: одна приблуда на клавише, выбирается как оружие
function Menu:equip_utility(id: string)
	self.ctx.player.utility:cancel()
	Config.values.utility = id
	self.sounds.bought:play()
	self:rebuild()
end

function Menu:build_utility(screen)
	local host
	if self.state == "main" then
		self:shade(screen, 620)
		host = frame(screen, 56, floor((self.h - 604) / 2), 470, 604)
	else
		host = self:window(screen, 530, 640, 0.55)
		host = frame(host, 30, 20, 470, 604)
	end
	local gap = if Input.touch and self.state == "main" then 50 else 0
	title(host, "UTILITY", 34, gap, 0, 240, 46)
	local use = if Input.touch then "tap its slot in a match" else `on [{Config.key_name("utility")}]`
	label(host, `One gadget, always ready: {use}. Pick it and press EQUIP`, 14, MUTED, 0, 46, 470, 20)
	for i, id in Utility.ORDER do
		local info = Utility.LIST[id]
		local worn = Utility.equipped() == id
		local y = 74 + (i - 1) * 160
		local card = frame(host, 0, y, 470, 150, PANEL, 0.15)
		corner(card, 6)
		if worn then
			make("UIStroke", card, { Color = ACCENT, Thickness = 2 })
		end
		bold(label(card, info.title, 22, info.color, 16, 8, 320, 28))
		bold(label(card, `{info.cooldown} s`, 14, MUTED, 340, 10, 114, 26, "right"))
		local about = label(card, info.about, 14, TEXT, 16, 38, 438, 30)
		about.TextWrapped = true
		local how = label(card, info.how, 12, MUTED, 16, 68, 438, 30)
		how.TextWrapped = true
		if worn then
			local box = frame(card, 16, 104, 438, 36, WHITE, 0.88)
			corner(box, 4)
			bold(label(box, "✓ EQUIPPED", 18, GOOD, 0, 0, 438, 36, "center"))
		else
			self:button(card, 16, 104, 438, 36, "EQUIP", function()
				self:equip_utility(id)
			end, 20, "center", true)
		end
	end
	self:button(host, 0, 558, 470, 42, "BACK", function()
		self:close_page()
	end, 20)
end

local kit = {
	frame = frame, corner = corner, label = label, title = title, skull_icon = skull_icon, make = make,
}
require(script.Parent.MenuMeta)(Menu, kit)
require(script.Parent.MenuWardrobe)(Menu, kit)

return Menu
