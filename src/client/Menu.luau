-- Хаб с кнопкой Play, меню матча на M, настройки и гардероб.
-- Мир общий, поэтому меню матча его не останавливает
local TweenService = game:GetService("TweenService")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")

local Mathx = require(script.Parent.Mathx)
local Theme = require(script.Parent.Theme)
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

local ACCENT = Theme.Highlight
local TEXT = Theme.Text
local MUTED = Theme.Muted
local PANEL = Theme.Panel
local WHITE = C(1, 1, 1)
local BLACK = C(0, 0, 0)

local INTRO_TIME = 0.6
-- где стоит камера меню и куда смотрит (от персонажа), угол обзора
local VIEWS = {
	main = { V(-0.3, 0.34, 4.24), V(0, 0.05, 0), 40 },
	character = { V(-0.4, 0.28, 4.1), V(-0.72, 0.13, 0), 40 },
	weapon = { V(-0.1, 0.55, 2.5), V(-0.34, 0.2, 0), 38 },
}
-- на этих страницах хаба камера уходит в оружейную комнату
local IN_ARMORY = { gunsmith = true }
local SLOT_SHORT = { sight = "Optic", muzzle = "Muzzle", mag = "Mag", grip = "Grip", stock = "Stock" }
local GOOD = C(0.5, 0.92, 0.55)
local BAD = C(1.0, 0.45, 0.38)
local LIST_W = 340
local TAB_SHORT = { rifles = "Rifles", small = "Sidearms", shotguns = "Shotguns", machine = "Machine", heavy = "Heavy", special = "Special" }
local TABS = { { "game", "General" }, { "aim", "Reticle" }, { "keys", "Controls" }, { "camera", "Camera" }, { "video", "Video" }, { "sound", "Audio" } }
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
		FontFace = Theme.Body, Text = text, TextSize = floor(size + 0.5), TextColor3 = color,
		TextXAlignment = if align == "center" then Enum.TextXAlignment.Center
			elseif align == "right" then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left,
	})
end

-- Один знак валюты во всех окнах.
local function skull_icon(parent, x: number, y: number, k: number)
	for _, pixel in Theme.Skull do
		local dx, dy, w, h = pixel[1], pixel[2], pixel[3], pixel[4]
		local x0, y0 = math.round(dx * k), math.round(dy * k)
		frame(parent, x + x0, y + y0, max(1, math.round((dx + w) * k) - x0),
			max(1, math.round((dy + h) * k) - y0), pixel[5])
	end
end

local function title(parent, text: string, size: number, x, y, w, h)
	local node = label(parent, text, size, WHITE, x, y, w, h)
	node.FontFace = Theme.Display
	return node
end

-- ctx: gui, player, weapon, others, hud, online, reset (убрать всё своё перед хабом)
function Menu.new(ctx)
	local self = setmetatable({
		ctx = ctx, state = "game", page = "", tab = "game", closet = "character", waiting = nil,
		yaw = math.pi, dragging = false, drag_x = 0, slider = nil, intro = 0, intro_fov = 40, clock = 0,
		cam = CFrame.identity, fov = 40, previewing = false, intro_from = CFrame.identity, k = 1,
		deny_time = 0,
		mod_gun = "rifle", mod_slot = "sight", mod_pick = nil, customizing = false,
		armory = Armory.new(ctx.folder),
		previews = Previews.new(),
		live = {}, rtab = "daily", popup = nil,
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
		screen.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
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

	-- В лобби дальний план мягче, а персонаж и оружие остаются резкими.
	local focus = Instance.new("DepthOfFieldEffect")
	focus.Name = "LobbyFocus"
	focus.Enabled = false
	focus.FocusDistance = (VIEWS.main[1] - VIEWS.main[2]).Magnitude * Mathx.S
	focus.InFocusRadius = 1.15 * Mathx.S
	focus.NearIntensity, focus.FarIntensity = 0, 0.42
	focus.Parent = workspace.CurrentCamera
	self.lobbyFocus = focus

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

-- Центрированные окна используют свободное место над заголовком под системную панель.
local PAGE_HEIGHT = { pause = 478, settings = 560, utility = 540, quests = 450, rewards = 504, top = 540, cases = 592 }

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
	self.slider, self.cross_preview = nil, nil
	if name == "" or not name then
		self.transitionKey = nil
		return
	end
	local screen = frame(self.root, 0, 0, self.w, self.h)
	self.screens[name] = screen
	-- На телефоне и низком экране уводим верх страницы из-под кнопок Roblox.
	local top = 0
	if name ~= "main" then
		local inset = GuiService:GetGuiInset()
		local space = if name == "shop" then 24 else max(0, (self.h - (PAGE_HEIGHT[name] or 648)) / 2)
		top = max(0, math.ceil(inset.Y / self.k) + 4 - space) / (1 - space / self.h)
		if top > 0 then
			make("UIScale", screen, { Scale = 1 - top / self.h })
		end
	end
	self.pageScale = 1 - top / self.h
	local offset = UDim2.fromOffset(self.w * top / self.h / 2, top)
	screen.Position = offset
	local tab = if name == "settings" then self.tab elseif name == "shop" then self.closet
		elseif name == "rewards" then self.rtab elseif name == "gunsmith" then Arsenal.category(self.mod_gun) else ""
	local key = name .. "/" .. tostring(tab)
	if self.transitionKey ~= key then
		self.transitionKey = key
		screen.Position = offset + UDim2.fromOffset(0, 9)
		TweenService:Create(screen, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ Position = offset }):Play()
	end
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
		self.armoryDirty = true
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
	self.lobbyFocus.Enabled = name == "main"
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
	self.ctx.hud:start_round()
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
		self.customizing = false
		self.mod_gun = self.ctx.online.profile.loadout[1]
		self.mod_slot, self.mod_pick, self.denied = "sight", nil, nil
		if #Mods.options(self.mod_gun, "sight") == 0 then
			self.mod_slot = "muzzle"
		end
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
	self.wanted, self.wanted_skin = nil, nil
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
		local scale = self.pageScale or 1
		local margin = (1 - scale) / 2
		local from, to = margin + 396 / self.w * scale, 1 - margin - 32 / self.w * scale
		local middle = 1 - scale + (floor((self.h - 648) / 2) + 250) / self.h * scale
		local tall = 290 / self.h * scale
		local fresh = not self.armory.shown
		self.armory:show()
		if fresh or self.armoryDirty then
			self.armory:focus(self.mod_gun, self:picked_mods())
			self.armoryDirty = false
		end
		local target, fov = self.armory:view(self.w / self.h, from, to, middle, tall)
		if fresh then
			self.cam, self.fov = target, fov
		end
		self.armory:step(delta, self.cam)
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

local FADE = TweenInfo.new(0.13, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

function Menu:button(parent, x, y, w, h, text: string, action, size: number?, align: string?, on: boolean?, style: string?)
	local tab, deploy = style == "tab", style == "deploy"
	local base = if deploy then Theme.Accent elseif tab or style == "soft" then WHITE
		elseif on then Theme.Panel:Lerp(Theme.Accent, 0.22) else Theme.Raised
	local alpha = if tab then 1 elseif style == "soft" then 0.88 elseif deploy then 0.04 else 0.16
	local button = make("TextButton", parent, {
		Name = if text ~= "" then text else "Card", Text = "",
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BorderSizePixel = 0,
		AutoButtonColor = false, Selectable = false, BackgroundColor3 = base, BackgroundTransparency = alpha,
	})
	corner(button, if tab or deploy or style == "switch" then h / 2 else min(12, h / 3))
	if deploy then
		make("UIGradient", button, { Color = ColorSequence.new(WHITE, C(1, 0.91, 0.74)), Rotation = 90 })
	elseif on and style ~= "switch" then
		make("UIStroke", button, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
			Color = Theme.Accent, Thickness = 1.5, Transparency = 0.25 })
	end
	local pad = if align == "left" then 16 else 0
	local words = label(button, text, size or 16, if deploy then Theme.Navy elseif on then Theme.Highlight else Theme.Text,
		pad, 0, w - pad, h, align or "center")
	words.FontFace = if deploy then Theme.Display else Theme.Bold
	local function hover(active)
		local hoverColor = if deploy then Theme.Highlight else base:Lerp(WHITE, 0.09)
		TweenService:Create(button, FADE, {
			BackgroundColor3 = if active then hoverColor else base,
			BackgroundTransparency = if active then (if tab or style == "soft" then 0.82 else 0) else alpha,
		}):Play()
	end
	button.MouseButton1Down:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.065), {
			BackgroundColor3 = base:Lerp(Theme.Navy, 0.22),
			BackgroundTransparency = math.max(0, alpha - 0.22),
		}):Play()
	end)
	button.MouseButton1Up:Connect(function() hover(not Input.touch) end)
	button.MouseEnter:Connect(function()
		self.sounds.hover:play()
		hover(true)
	end)
	button.MouseLeave:Connect(function() hover(false) end)
	button.Activated:Connect(function()
		self.sounds.click:play()
		action()
	end)
	return button, words
end

-- окно по центру с затемнением вокруг
function Menu:window(screen, w: number, h: number, dim: number, center_x: number?)
	if dim > 0 then
		local back = frame(screen, 0, 0, self.w, self.h, C(0.01, 0.015, 0.03), 1 - dim)
		back.Active = true
	end
	local panel = frame(screen, floor((center_x or self.w / 2) - w / 2), floor((self.h - h) / 2), w, h, PANEL, 0.06)
	panel.Active = true
	Theme.glass(panel, 24)
	return panel
end

-- Экраны ----------------------------------------------------------------

-- Сколько черепов лежит в банке
function Menu:balance(parent, x: number, y: number, w: number)
	local profile = self.ctx.online.profile
	local box = frame(parent, x, y, w, 56, PANEL, 0.2)
	Theme.glass(box, 16)
	skull_icon(box, 34, 27, 1.5)
	-- в узкой плашке подпись уходит под число, иначе налезает на него
	local narrow = w < 280
	local amount = label(box, tostring(profile.skulls), if narrow then 24 else 28, WHITE, 66, if narrow then 2 else 6, w - 76, if narrow then 34 else 44)
	amount.FontFace = Theme.Display
	local note = if not profile.loaded then "loading..." elseif profile.persistent then "skulls" else "not saved in test"
	label(box, note, if narrow then 11 else 13, MUTED, if narrow then 66 else w - 122, if narrow then 35 else 18, 120, if narrow then 16 else 20,
		if narrow then "left" else "right")
end

local TOUCH_HELP = {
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
	{ "Restore shield", "slot 4, then tap fire" },
	{ "Gadget", "tap its slot" },
	{ "Skull perk", "tap the card" },
	{ "Scores", "SCORE button" },
}

function Menu:build_pause(screen)
	local panel = self:window(screen, 820, 478, 0.23)
	title(panel, "Match menu", 34, 30, 22, 270, 46)
	local rows = {
		{ "RESUME", function() self:resume() end, true },
		{ "SETTINGS", function() self:open_page("settings") end },
		{ "BACK TO HUB", function() self:to_main() end },
	}
	for i, row in rows do
		self:button(panel, 30, 88 + (i - 1) * 56, 270, if row[3] then 50 else 44, row[1], row[2], if row[3] then 24 else 20, "left", row[3])
	end
	label(panel, "HEALTH & SHIELD", 16, ACCENT, 30, 278, 270, 24)
	label(panel, "Shield absorbs damage first", 16, Theme.Shield, 30, 312, 270, 24)
	label(panel, "At 0 HP you respawn", 16, Theme.Health, 30, 342, 270, 24)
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
		{ "Gadget", if Utility.equipped() == "grapple" then key("utility") .. " then LMB" else key("utility") },
		{ "Menu", "M  (or Esc)" },
	}
	-- на телефоне клавиш нет: рассказываем про пальцы
	if Input.touch then
		lines = TOUCH_HELP
	end
	local step = math.min(29, math.floor(408 / #lines))
	for i, line in lines do
		local y = 60 + (i - 1) * step
		label(panel, line[1], 14, MUTED, 344, y, 208, 22).TextTruncate = Enum.TextTruncate.AtEnd
		label(panel, line[2], 14, TEXT, 558, y, 232, 22, "right").TextTruncate = Enum.TextTruncate.AtEnd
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
		Position = UDim2.fromOffset(x, y - 2), Size = UDim2.fromOffset(w, 34), Text = "",
		BackgroundTransparency = 1, AutoButtonColor = false, Selectable = false,
	})
	local track = frame(hit, 0, 14, w, 6, WHITE, 0.84)
	corner(track, 3)
	local fill = frame(track, 0, 0, 0, 6, Theme.Accent)
	corner(fill, 3)
	local knob = frame(hit, 0, 8, 18, 18, WHITE)
	corner(knob, 9)
	local amount = label(panel, "", 16, ACCENT, x + w + 12, y, 70, 30, "right")
	local function paint()
		local value = Config.values[key]
		local part = math.clamp((value - low) / (high - low), 0, 1)
		fill.Size = UDim2.fromOffset(floor(w * part + 0.5), 6)
		knob.Position = UDim2.fromOffset(floor(w * part - 9 + 0.5), 8)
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
	local toggle = self:button(panel, panel.Size.X.Offset - 82, y + 2, 50, 26, "", function()
		self:put(key, not Config.values[key])
		self:rebuild()
	end, 16, "center", on, "switch")
	corner(frame(toggle, if on then 27 else 3, 3, 20, 20, if on then Theme.Highlight else Theme.Muted), 10)
end

function Menu:choice_row(panel, y: number, text: string, key: string, options, names, label_width: number)
	label(panel, text, 17, TEXT, 30, y, label_width, 30)
	local index = table.find(options, Config.values[key]) or 1
	local x = 30 + label_width + 12
	local w = if self.previewing then 118 else 300
	local function switch(step: number)
		self:put(key, options[(index - 1 + step) % #options + 1])
		self:rebuild()
	end
	self:button(panel, x, y - 2, 44, 34, "<", function()
		switch(-1)
	end)
	label(panel, names[index], 17, ACCENT, x + 50, y, w, 30, "center")
	self:button(panel, x + 56 + w, y - 2, 44, 34, ">", function()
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
	local panel = self:window(screen, w, h, if side then 0 else 0.22, center)
	if side then
		local color = Config.crosshair
		local cx, cy = floor(self.w / 2), floor(self.h / 2)
		frame(screen, cx - 14, cy - 1, 9, 2, color)
		frame(screen, cx + 5, cy - 1, 9, 2, color)
		frame(screen, cx - 1, cy - 14, 2, 9, color)
		frame(screen, cx - 1, cy + 5, 2, 9, color)
	end
	title(panel, "Settings", 30, 30, 16, 230, 40)
	self:button(panel, w - 136, 16, 106, 36, "Back", function() self:close_page() end, 16, "center", false, "soft")
	local tab_w = floor((w - 60 - 5 * 6) / 6)
	for i, entry in TABS do
		self:button(panel, 30 + (i - 1) * (tab_w + 6), 70, tab_w, 34, entry[2], function()
			self.tab = entry[1]
			self.waiting = nil
			self:set_preview(entry[1] == "camera")
			self:rebuild()
		end, if side then 13 else 16, "center", self.tab == entry[1], if self.tab ~= entry[1] then "tab" else nil)
	end

	local top, gap = 122, 38
	local lw = if side then 162 else 256
	local values = Config.values
	if self.tab == "game" then
		self:slider_row(panel, top, if Input.touch then "Look sensitivity" else "Mouse sensitivity", "sens", 0.2, 3.0, 0.05, "x%.2f", lw)
		self:slider_row(panel, top + gap, "Aim sensitivity", "aim_sens", 0.2, 1.5, 0.05, "x%.2f", lw)
		self:toggle_row(panel, top + gap * 2, if Input.touch then "Invert vertical look" else "Invert mouse Y", "invert_y", lw)
		local outlines, numbers = {}, {}
		for i, entry in Config.OUTLINES do
			outlines[i], numbers[i] = entry[1], i
		end
		self:choice_row(panel, top + gap * 3, "Enemy outline", "outline", numbers, outlines, lw)
		if Rules.BOTS then
			self:toggle_row(panel, top + gap * 4, "Bots shoot", "bots_fire", lw)
		end
		self:choice_row(panel, top + gap * (if Rules.BOTS then 5 else 4), "Aim perspective", "aim_view", {1, 2}, {"First person", "Third person"}, lw)
		label(panel, if Input.touch then "While aiming, tap 1P/3P to switch perspective." else "Use " .. Config.key_name("aim_view") .. " during a match to switch perspective.", 14, MUTED, 30, top + 246, w - 60, 28)
	elseif self.tab == "aim" then
		local box = frame(panel, 30, top + 4, 206, 244, Theme.Navy, 0.25)
		corner(box, 18)
		self.cross_preview = box
		self:draw_cross(box)
		label(box, "Preview", 14, MUTED, 0, 14, 206, 20, "center")
		label(box, if values.cross_dynamic then "Expands with spread" else "Fixed gap", 14, MUTED, 0, 206, 206, 20, "center")
		local controls = frame(panel, 254, top, 476, 350)
		for i, mode in { "Dynamic", "Static" } do
			self:button(controls, 30 + (i - 1) * 211, 2, 204, 36, mode, function()
				self:put("cross_dynamic", i == 1)
				self:rebuild()
			end, 16, "center", values.cross_dynamic == (i == 1))
		end
		label(controls, "Colour", 16, TEXT, 30, 52, 118, 34)
		for i, entry in Config.CROSSHAIRS do
			local swatch = self:button(controls, 163 + (i - 1) * 57, 52, 48, 34, "", function()
				self:put("crosshair", i)
				self:rebuild()
			end, 14, "center", values.crosshair == i)
			corner(frame(swatch, 14, 7, 20, 20, entry[2]), 10)
			if values.crosshair == i then corner(frame(swatch, 21, 14, 6, 6, Theme.Navy), 3) end
		end
		self:slider_row(controls, 102, "Length", "cross_size", 0, 20, 1, "%d", 120)
		self:slider_row(controls, 145, "Gap", "cross_gap", 0, 14, 1, "%d", 120)
		self:slider_row(controls, 188, "Thickness", "cross_width", 1, 5, 1, "%d", 120)
		self:toggle_row(controls, 231, "Centre dot", "cross_dot", 120)
		self:toggle_row(controls, 274, "Outline", "cross_outline", 120)
		for i, preset in { { "Dot", 0, 0, 4, true }, { "Cross", 7, 4, 2, false }, { "Fine", 5, 3, 1, true } } do
			self:button(panel, 30 + (i - 1) * 70, top + 260, 66, 40, preset[1], function()
				values.cross_size, values.cross_gap, values.cross_width, values.cross_dot = preset[2], preset[3], preset[4], preset[5]
				self:rebuild()
			end, 14)
		end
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
		label(panel, if Input.touch then "Choose Left or Right to switch shoulders." else ("In game, %s moves the camera to the other shoulder"):format(Config.key_name("shoulder")), 14, MUTED,
			30, top + gap * 6 + 70, w - 60, 22)
	elseif self.tab == "keys" and Input.touch then
		for i, entry in TOUCH_HELP do
			local column = (i - 1) // 7
			local x, y = 30 + column * 358, top + (i - 1) % 7 * 54
			label(panel, entry[1], 17, ACCENT, x, y, 336, 22).FontFace = Theme.Bold
			label(panel, entry[2], 17, TEXT, x, y + 22, 336, 22)
		end
		return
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
		label(panel, "Ctrl   Crouch          1–4 / wheel   Weapons          M or Esc   Menu", 14, MUTED, 30, top + 8 * 40 + 6, w - 60, 22)
	elseif self.tab == "video" then
		self:toggle_row(panel, top, "Shadows", "shadows", lw)
		self:toggle_row(panel, top + gap, "Glow", "bloom", lw)
		self:toggle_row(panel, top + gap * 2, "Show FPS", "show_fps", lw)
		label(panel, if Input.touch then "For smoother play, open Roblox settings." else "Frame rate and graphics quality are in Roblox settings.", 15, MUTED, 30, top + gap * 3 + 14, w - 60, 22)
		label(panel, if Input.touch then "Set Graphics Mode to Manual and lower Graphics Quality." else "Esc > Settings > Maximum Frame Rate", 15, TEXT, 30, top + gap * 3 + 40, w - 60, 22)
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
	label(panel, "Changes apply immediately", 13, MUTED, w - 284, h - 62, 254, 38, "right")
end

function Menu:reset_tab()
	local groups = {
		game = { "aim_view", "sens", "aim_sens", "invert_y", "outline", "bots_fire" },
		aim = { "cross_dynamic", "crosshair", "cross_size", "cross_gap", "cross_width", "cross_dot", "cross_outline" },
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

-- Та же модель, что в боевом интерфейсе.
function Menu:gear_icon(parent, id: string, mods, x: number, y: number, w: number, h: number)
	local view = Previews.icon(id, mods, w / h)
	view.Position = UDim2.fromOffset(x, y)
	view.Size = UDim2.fromOffset(w, h)
	view.Parent = parent
	return view
end

local function bold(node)
	node.FontFace = Theme.Bold
	return node
end

-- Слева текущий набор и каталог, справа модель, характеристики и выбор слота.
function Menu:build_gunsmith(screen)
	local profile = self.ctx.online.profile
	if not profile.owned[self.mod_gun] then
		self.customizing = false
	end
	if self.state ~= "main" then
		local back = frame(screen, 0, 0, self.w, self.h, C(0.03, 0.04, 0.07), 0.1)
		back.Active = true
	end
	local host = frame(screen, 0, floor((self.h - 648) / 2), self.w, 648)
	Theme.glass(frame(host, 16, 10, 372, 628, PANEL, 0.12), 22)
	title(host, "Armory", 31, 34, 20, 198, 40)
	label(host, "Loadout", 13, MUTED, 274, 25, 96, 28, "right")
	self:balance(host, self.w - 252, 18, 220)
	for slot = 1, 3 do
		local id = profile.loadout[slot]
		local chosen = self.mod_gun == id
		local card = self:button(host, 32 + (slot - 1) * 115, 65, 110, 86, "", function()
			self:select_gun(profile.loadout[slot])
		end)
		if chosen then
			corner(frame(card, 0, 0, card.Size.X.Offset, card.Size.Y.Offset, Theme.Accent, 0.8), 12)
		end
		bold(label(card, if slot == 3 then "3 • HEAVY" else `SLOT {slot}`, 12, if chosen then ACCENT else MUTED, 8, 4, 98, 18))
		self:gear_icon(card, id, profile.mods[id], 5, 22, 100, 42)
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
	local wide = 110
	for i, group in Arsenal.CATEGORIES do
		local on = group.id == open
		if on then
			list = group.list
		end
		self:button(host, 32 + (i - 1) % 3 * 115, 162 + floor((i - 1) / 3) * 36, wide, 32, TAB_SHORT[group.id], function()
			-- на вкладке сразу смотрим на своё, если что-то из неё взято
			local pick = group.list[1]
			for _, id in profile.loadout do
				if table.find(group.list, id) then
					pick = id
					break
				end
			end
			self:select_gun(pick)
		end, 14, "center", on, if on then nil else "soft")
	end
	for i, id in list do
		local gun = Arsenal.GUNS[id]
		local row = self:button(host, 32, 245 + (i - 1) * 65, LIST_W, 58, "", function()
			self:select_gun(id)
		end)
		if id == self.mod_gun then
			corner(frame(row, 0, 0, LIST_W, 58, Theme.Accent, 0.74), 12)
		end
		self:gear_icon(row, id, profile.mods[id], 6, 5, 112, 48)
		bold(label(row, gun.title, 18, WHITE, 126, 6, 208, 24))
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
			corner(frame(row, 0, 0, 236, 54, Theme.Accent, 0.74), 12)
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
				if can then WHITE else (if self.denied == key then BAD else MUTED), 0, 5, 98, 20, "center"))
			bold(label(buy, tostring(mod.price), 19, WHITE, 18, 27, 36, 22, "right"))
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
		self:gear_icon(box, gun, self:picked_mods(), 10, 8, 520, 280)
		label(host, "Changes apply when you respawn", 14, ACCENT, left, 380, 420, 20)
	else
		label(host, "drag to rotate", 13, MUTED, mid - 100, 90, 200, 18, "center")
	end
	local w = math.min(right - left, 790)
	local pane = Theme.glass(frame(host, mid - w / 2, 410, w, 220, PANEL, 0.13), 22)
	title(pane, info.title, 28, 22, 12, w - 252, 40)
	local about = label(pane, info.about, 14, Theme.Muted, 22, 55, w - 260, 55)
	about.TextWrapped = true
	local spec = Mods.spec(gun, self:picked_mods())
	local current = Mods.stats(gun, Mods.spec(gun, profile.mods[gun] or {}))
	local stats = Mods.stats(gun, spec)
	local summary = if info.fire == "melee" then "Melee" elseif Arsenal.is_heavy(gun) then "Heavy weapon" else "Primary weapon"
	label(pane, summary, 14, ACCENT, 22, 112, 190, 24)
	for i, stat in stats do
		local y = 11 + (i - 1) * 19
		local value = floor(stat[2] * 100 + 0.5)
		local diff = value - floor(current[i][2] * 100 + 0.5)
		local actual = if i == 1 then ("%.1f"):format(spec.damage * (spec.pellets or 1))
			elseif i == 2 then (if info.fire == "melee" then "—" else tostring(spec.mag)) else tostring(value) .. "/100"
		local color = if diff > 0 then GOOD elseif diff < 0 then BAD else TEXT
		label(pane, stat[1], 13, MUTED, w - 221, y, 100, 19)
		bold(label(pane, actual, 14, color, w - 113, y, 91, 19, "right"))
	end
	local heavy = Arsenal.is_heavy(gun)
	local owned = profile.owned[gun]
	local can = profile.loaded and profile.skulls >= info.price
	if not owned then
		label(pane, if can then `Price   {info.price} skulls` else `Need {info.price} skulls`,
			15, if can then Theme.Gold else Theme.Hot, 180, 112, 204, 24, "right")
	end
	-- Слот выбирается после просмотра модели. Тяжёлое остаётся в третьем.
	for _, slot in (if heavy then { 3 } else { 1, 2 }) do
		local active = profile.loadout[slot] == gun
		local caption = if heavy then "Heavy  ·  Slot 3" else `Slot {slot}`
		local word = if active then caption .. "   ✓" elseif owned then caption else "Buy  ·  " .. caption
		self:button(pane, 18 + (if slot == 2 then 195 else 0), 157, if heavy then 380 else 185, 46, word, function()
			if active then return end
			if owned then
				self:wear(slot, gun)
				self:show_mods()
			else
				self:buy_gun(gun, slot)
			end
			self:rebuild()
		end, 17, "center", active or (not owned and can))
	end
	if not owned then return end
	-- у катаны, лука и других обвесов нет
	for _, part in Mods.SLOTS do
		if #Mods.options(gun, part.id) > 0 then
			self:button(pane, w - 202, 157, 184, 46, if self.customizing then "Done" else "Attachments", function()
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
	local host = self:window(screen, 568, 540, 0.15, if self.state == "main" then 320 else nil)
	title(host, "Gadgets", 32, 24, 16, 320, 40)
	self:button(host, 438, 18, 108, 36, "Back", function() self:close_page() end, 16, "center", false, "soft")
	local key = if Input.touch then "Tap gadget" else Config.key_name("utility")
	label(host, "One active gadget   ·   " .. key, 14, MUTED, 26, 58, 510, 22)
	for i, id in Utility.ORDER do
		local info = Utility.LIST[id]
		local worn = Utility.equipped() == id
		local card = self:button(host, 20, 94 + (i - 1) * 145, 528, 134, "", function()
			if not worn then self:equip_utility(id) end
		end, 16, "left", worn, if worn then nil else "soft")
		self:gear_icon(card, id, nil, 12, 14, 110, 77)
		label(card, `{info.cooldown}s`, 15, MUTED, 12, 94, 110, 24, "center")
		title(card, info.title, 21, 136, 10, 264, 31)
		bold(label(card, if worn then "Equipped" else "Equip", 15, if worn then ACCENT else WHITE, 404, 10, 104, 31, "right"))
		label(card, info.about, 14, TEXT, 136, 43, 372, 38).TextWrapped = true
		local how = info.how
		if Input.touch and id == "grapple" then
			how = "Tap the hook, aim at a surface, then fire. Jump or tap the hook again to release."
		elseif Input.touch and id == "stim" then
			how = "Tap the stim to close the gap, flank or escape."
		end
		label(card, how, 13, MUTED, 136, 81, 372, 43).TextWrapped = true
	end
end

local kit = {
	frame = frame, corner = corner, label = label, title = title, skull_icon = skull_icon, make = make,
}
require(script.Parent.MenuMeta)(Menu, kit)
require(script.Parent.MenuWardrobe)(Menu, kit)

return Menu
