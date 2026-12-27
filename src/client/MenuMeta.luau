-- Хаб и всё, ради чего возвращаются: профиль с уровнем, панель «сегодня»,
-- ежедневная награда, задания, подарки за время, коды и топ игроков
local Players = game:GetService("Players")

local Config = require(script.Parent.Config)
local Input = require(script.Parent.Input)
local Meta = require(script.Parent.Meta)
local Skins = require(script.Parent.Skins)
local Cases = require(script.Parent.Cases)
local Arsenal = require(script.Parent.Arsenal)
local Utility = require(script.Parent.Utility)

local C = Color3.new
local floor, ceil, max = math.floor, math.ceil, math.max

local ACCENT = C(1.0, 0.74, 0.16)
local TEXT = C(0.94, 0.95, 0.97)
local MUTED = C(0.64, 0.68, 0.76)
local PANEL = C(0.055, 0.065, 0.095)
local INK = C(0.08, 0.07, 0.05)
local WHITE = C(1, 1, 1)
local BLACK = C(0, 0, 0)
local GOOD = C(0.5, 0.92, 0.55)
local RED = C(1.0, 0.2, 0.16)
local BLUE = C(0.25, 0.62, 1.0)

local function clock(seconds: number): string
	seconds = max(ceil(seconds), 0)
	if seconds >= 3600 then
		return ("%dh %02dm"):format(seconds // 3600, seconds % 3600 // 60)
	end
	return ("%d:%02d"):format(seconds // 60, seconds % 60)
end

return function(Menu, kit)
	local frame, corner, label, title, skull_icon, make = kit.frame, kit.corner, kit.label, kit.title, kit.skull_icon, kit.make

	local function bold(node)
		node.Font = Enum.Font.SourceSansBold
		return node
	end

	local function bar(parent, x, y, w, h, value: number, color: Color3)
		local back = frame(parent, x, y, w, h, BLACK, 0.45)
		corner(back, h // 2)
		local fill = frame(back, 0, 0, floor(w * math.clamp(value, 0, 1) + 0.5), h, color)
		fill.Visible = value > 0.005
		corner(fill, h // 2)
		return back, fill
	end

	local function card(parent, x, y, w, h, edge: Color3?, transparency: number?)
		local node = frame(parent, x, y, w, h, PANEL, transparency or 0.14)
		corner(node, 8)
		if edge then
			make("UIStroke", node, { Color = edge, Thickness = 2 })
		end
		return node
	end

	local function level_badge(parent, x, y, size: number, level: number)
		local _, color = Meta.rank(level)
		local node = frame(parent, x, y, size, size, color:Lerp(BLACK, 0.72))
		corner(node, 8)
		make("UIStroke", node, { Color = color, Thickness = 2 })
		label(node, "LVL", 10, color, 0, 4, size, 14, "center")
		bold(label(node, tostring(level), size * 0.42, WHITE, 0, 14, size, size - 16, "center"))
		return node
	end

	-- что в этой надписи меняется само по себе (таймеры)
	function Menu:ticking(node, text: () -> string)
		node.Text = text()
		table.insert(self.live, { node = node, text = text })
	end

	function Menu:tick_live(delta: number)
		self.live_left = (self.live_left or 0) - delta
		if self.live_left <= 0 then
			self.live_left = 0.25
			for _, item in self.live do
				item.node.Text = item.text()
			end
		end
		if self.toast_left and self.toast_left > 0 then
			self.toast_left -= delta
			if self.toast_left <= 0 and self.toast_node then
				self.toast_node.Visible = false
			end
		end
	end

	-- всплывающая плашка поверх хаба
	function Menu:toast(text: string)
		if self.state ~= "main" then
			return
		end
		if not self.toast_node then
			local node = frame(self.root, 0, 0, 520, 40, PANEL, 0.04)
			node.ZIndex = 60
			corner(node, 8)
			make("UIStroke", node, { Color = ACCENT, Thickness = 2 })
			self.toast_node = node
			self.toast_label = bold(label(node, "", 17, WHITE, 0, 0, 520, 40, "center"))
		end
		self.toast_node.Position = UDim2.fromOffset(floor(self.w / 2 - 260), 14)
		self.toast_node.Visible = true
		self.toast_label.Text = text
		self.toast_left = 3.2
	end

	function Menu:levelup(level: number, skulls: number, _given)
		self:toast(`LEVEL {level}!  +{skulls} skulls`)
		if self.state == "main" then
			self.sounds.bought:play()
		end
	end

	function Menu:meta_changed()
		local meta = self.ctx.online.meta
		if not meta or self.state ~= "main" then
			return
		end
		-- один раз за заход: награду дня сразу под руку
		if meta.daily.ready and not self.daily_offered and self.page == "" then
			self.daily_offered = true
			self.popup = "daily"
		elseif not meta.daily.ready and self.popup == "daily" then
			self.popup = nil
		end
		local name = self.visible_screen
		-- пока набирают код, страницу не перестраиваем: набранное бы пропало
		if name == "main" or name == "quests" or name == "top" or (name == "rewards" and self.rtab ~= "codes") then
			self:rebuild()
		end
	end

	function Menu:top_changed()
		if self.state == "main" and self.visible_screen == "top" then
			self:rebuild()
		end
	end

	function Menu:code_result(ok: boolean, message: string)
		self.code_ok, self.code_message = ok, message
		if ok then
			self.sounds.bought:play()
		else
			self.sounds.deny:play()
		end
		if self.visible_screen == "rewards" and self.rtab == "codes" then
			self:rebuild()
		end
	end

	function Menu:invite()
		local ok = pcall(function()
			game:GetService("SocialService"):PromptGameInvite(Players.LocalPlayer)
		end)
		if not ok then
			self:toast("Invites work in the published game")
		end
	end

	-- Плитка в хабе: крупное название, мелкая подпись и красная точка, если есть что забрать
	function Menu:tile(parent, x, y, w, h, name: string, note: string, dot: boolean, color: Color3, action)
		local button = self:button(parent, x, y, w, h, "", action, 16, "left")
		local edge = frame(button, 0, 8, 4, h - 16, color)
		corner(edge, 2)
		bold(label(button, name, 19, WHITE, 16, 8, w - 24, 24))
		local under = label(button, note, 12, MUTED, 16, h - 26, w - 24, 18)
		if dot then
			local mark = frame(button, w - 18, 7, 11, 11, RED)
			corner(mark, 6)
			make("UIStroke", mark, { Color = WHITE, Thickness = 1.5 })
		end
		return button, under
	end

	local function quests_done(meta): (number, number)
		local done = 0
		for _, quest in meta.quests do
			if quest.claimed then
				done += 1
			end
		end
		return done, #meta.quests
	end

	-- следующий подарок за время и сколько до него осталось
	local function next_gift(meta)
		for i, gift in Meta.GIFTS do
			if not meta.gifts[i] then
				return i, gift, max(gift.minutes * 60 - meta.seconds, 0)
			end
		end
		return nil
	end

	function Menu:profile_card(parent, x, y, w)
		local meta, profile = self.ctx.online.meta, self.ctx.online.profile
		local node = card(parent, x, y, w, 76)
		local level, into, need = Meta.level(meta and meta.xp or 0)
		local rank, color = Meta.rank(level)
		level_badge(node, 10, 11, 54, level)
		bold(label(node, rank, 17, color, 74, 8, 130, 22))
		bar(node, 74, 38, w - 86, 8, into / need, color)
		label(node, `{into} / {need} XP`, 12, MUTED, 74, 50, 140, 18)
		label(node, "to level " .. (level + 1), 12, MUTED, w - 112, 50, 100, 18, "right")
		-- черепа в банке справа сверху
		skull_icon(node, w - 24, 20, 0.85)
		bold(label(node, if profile.loaded then tostring(profile.skulls) else "...", 19, C(1.0, 0.82, 0.3), w - 120, 8, 80, 24, "right"))
		return node
	end

	function Menu:today(parent, x, y, w)
		local meta = self.ctx.online.meta
		local node = card(parent, x, y, w, 420)
		bold(label(node, "TODAY", 20, WHITE, 16, 10, 120, 26))
		if not meta then
			label(node, "Loading your progress...", 14, MUTED, 16, 48, w - 32, 22)
			return
		end
		label(node, "reasons to stay", 12, MUTED, w - 136, 14, 120, 18, "right")
		-- награда дня
		local daily = meta.daily
		bold(label(node, "DAILY REWARD", 14, ACCENT, 16, 48, 160, 20))
		label(node, `day {daily.day} of 7`, 12, MUTED, w - 116, 49, 100, 18, "right")
		local pip = floor((w - 32 - 6 * 5) / 7)
		for i = 1, 7 do
			local taken = i < daily.day or (i == daily.day and not daily.ready)
			local box = frame(node, 16 + (i - 1) * (pip + 5), 74, pip, 22, if taken then GOOD:Lerp(BLACK, 0.35) else WHITE,
				if taken then 0 else 0.9)
			corner(box, 4)
			if i == daily.day and daily.ready then
				make("UIStroke", box, { Color = ACCENT, Thickness = 2 })
			end
			label(box, tostring(i), 12, if taken then WHITE elseif i == 7 then C(0.85, 0.55, 1.0) else TEXT, 0, 0, pip, 22, "center")
		end
		if daily.ready then
			self:button(node, 16, 104, w - 32, 36, "CLAIM REWARD", function()
				self.ctx.online:claim_daily()
			end, 18, "center", true)
		else
			local box = frame(node, 16, 104, w - 32, 36, WHITE, 0.93)
			corner(box, 6)
			self:ticking(label(box, "", 13, MUTED, 0, 0, w - 32, 36, "center"), function()
				return "Claimed. Next one in " .. clock(86400 - os.time() % 86400)
			end)
		end
		-- подарок за время
		bold(label(node, "PLAYTIME GIFT", 14, ACCENT, 16, 154, 160, 20))
		local _, gift, left = next_gift(meta)
		if gift then
			label(node, `+{gift.xp} XP`, 12, MUTED, w - 116, 155, 100, 18, "right")
			bar(node, 16, 180, w - 32, 10, 1 - left / (gift.minutes * 60), BLUE)
			label(node, `{gift.minutes} min gift: {clock(left)} of play left`, 12, TEXT, 16, 194, w - 32, 18)
		else
			label(node, "All gifts collected. New ones tomorrow", 13, GOOD, 16, 180, w - 32, 22)
		end
		-- задания
		bold(label(node, "QUESTS", 14, ACCENT, 16, 224, 120, 20))
		self:ticking(label(node, "", 12, MUTED, w - 156, 225, 140, 18, "right"), function()
			return "new in " .. clock(86400 - os.time() % 86400)
		end)
		for i, entry in meta.quests do
			local quest = Meta.quest(entry.id)
			local at = 248 + (i - 1) * 50
			label(node, quest.text, 13, if entry.claimed then GOOD else TEXT, 16, at, w - 80, 18)
			label(node, if entry.claimed then "✓" else `{entry.progress}/{quest.goal}`, 13,
				if entry.claimed then GOOD else MUTED, w - 76, at, 60, 18, "right")
			bar(node, 16, at + 22, w - 32, 6, if entry.claimed then 1 else entry.progress / quest.goal, if entry.claimed then GOOD else ACCENT)
			label(node, `+{quest.xp} XP  +{quest.skulls} skulls`, 11, MUTED, 16, at + 30, w - 32, 14)
		end
	end

	function Menu:daily_popup(screen)
		local meta = self.ctx.online.meta
		if not meta or not meta.daily.ready then
			return
		end
		local back = frame(screen, 0, 0, self.w, self.h, C(0.01, 0.012, 0.025), 0.3)
		back.Active = true
		back.ZIndex = 5
		local w, h = 820, 330
		local node = card(back, floor((self.w - w) / 2), floor((self.h - h) / 2), w, h, ACCENT, 0.02)
		node.Active = true
		title(node, "DAILY REWARD", 36, 30, 18, 400, 46)
		label(node, "Come back every day: day 7 gives an exclusive skin. A missed day starts over", 14, MUTED, 30, 64, 700, 20)
		self:days(node, 30, 96, w - 60, meta)
		self:button(node, 30, 252, 560, 52, "CLAIM", function()
			self.popup = nil
			self.ctx.online:claim_daily()
			self.sounds.bought:play()
			self:rebuild()
		end, 26, "center", true)
		self:button(node, 602, 252, 188, 52, "LATER", function()
			self.popup = nil
			self:rebuild()
		end, 20)
	end

	-- семь дней карточками
	function Menu:days(parent, x, y, w, meta)
		local daily = meta.daily
		local each = floor((w - 6 * 8) / 7)
		for i, reward in Meta.DAILY do
			local taken = i < daily.day or (i == daily.day and not daily.ready)
			local now = i == daily.day and daily.ready
			local node = card(parent, x + (i - 1) * (each + 8), y, each, 138, if now then ACCENT else nil,
				if now then 0.02 else 0.3)
			if now then
				node.BackgroundColor3 = C(0.2, 0.15, 0.05)
			end
			bold(label(node, `DAY {i}`, 13, if now then ACCENT else MUTED, 0, 8, each, 18, "center"))
			skull_icon(node, each // 2, 46, 1.15)
			bold(label(node, `+{reward.skulls}`, 17, WHITE, 0, 64, each, 22, "center"))
			label(node, `+{reward.xp} XP`, 12, BLUE, 0, 86, each, 18, "center")
			if reward.skin then
				bold(label(node, "+ SKIN", 12, C(0.8, 0.45, 1.0), 0, 104, each, 16, "center"))
			end
			if taken then
				bold(label(node, "✓", 20, GOOD, 0, 114, each, 22, "center"))
			elseif now then
				bold(label(node, "TODAY", 11, ACCENT, 0, 118, each, 16, "center"))
			end
		end
	end

	-- Хаб -------------------------------------------------------------------

	function Menu:build_main(screen)
		self:shade(screen, 560)
		local top = max(floor((self.h - 648) / 2), 0)
		local x, w = 56, 332
		local online = self.ctx.online
		local meta = online.meta
		-- логотип
		-- на телефоне в углу кнопка Roblox, поэтому название чуть правее
		local gap = if Input.touch then 60 else 0
		skull_icon(screen, x + gap + 22, top + 46, 1.75)
		title(screen, "SKULL DM", 50, x + gap + 54, top + 14, 300, 62)
		local count = online:count()
		self.shown_count = count
		label(screen, `movement deathmatch  •  city, bank, club  •  {count} online`, 13, MUTED, x + gap + 2, top + 80, 420, 20)
		self:profile_card(screen, x, top + 106, w)

		local play = self:button(screen, x, top + 190, w, 68, "", function()
			self:deploy()
		end, 30, "center", true)
		bold(label(play, if self.deploying then "DEPLOYING..." else "DEPLOY", 32, INK, 0, 6, w, 40, "center"))
		label(play, "jump into the fight", 13, INK, 0, 44, w, 18, "center")

		local done, total = 0, 3
		if meta then
			done, total = quests_done(meta)
		end
		local tiles = {
			{ "ARMORY", "guns and attachments", false, C(1.0, 0.55, 0.2), function() self:open_page("gunsmith") end },
			{ "SHOP", "outfits and gun skins", false, C(0.75, 0.45, 1.0), function() self:open_page("shop") end },
			{ "UTILITY", "hook, flash, stim", false, BLUE, function() self:open_page("utility") end },
			{ "REWARDS", "daily, gifts, codes", meta ~= nil and meta.daily.ready, ACCENT, function() self:open_page("rewards") end },
			{ "QUESTS", `{done} of {total} done today`, false, GOOD, function() self:open_page("quests") end },
			{ "LEADERBOARD", "top killers", false, RED, function() self:open_page("top") end },
		}
		local half = (w - 8) // 2
		for i, entry in tiles do
			local at_x = x + ((i - 1) % 2) * (half + 8)
			local at_y = top + 268 + ((i - 1) // 2) * 66
			self:tile(screen, at_x, at_y, half, 58, entry[1], entry[2], entry[3], entry[4], entry[5])
		end
		-- кейсы отдельной широкой плиткой: ради них и копят черепа
		local crate = self:button(screen, x, top + 466, w, 44, "", function()
			self:open_page("cases")
		end, 18)
		local purple = Cases.style("unusual").color
		crate.BackgroundColor3, crate.BackgroundTransparency = purple, 0.45
		local gem = frame(crate, 18, 15, 14, 14, WHITE)
		gem.Rotation = 45
		bold(label(crate, "SKIN CASES", 19, WHITE, 44, 0, 200, 44))
		bold(label(crate, tostring(Cases.PRICE), 17, WHITE, w - 90, 0, 48, 44, "right"))
		skull_icon(crate, w - 26, 22, 0.75)
		self:button(screen, x, top + 516, half, 46, "SETTINGS", function()
			self:open_page("settings")
		end, 18)
		local invite = self:button(screen, x + half + 8, top + 516, half, 46, "", function()
			self:invite()
		end, 18)
		invite.BackgroundColor3, invite.BackgroundTransparency = BLUE, 0.35
		bold(label(invite, "INVITE", 18, WHITE, 16, 0, 90, 46))
		bold(label(invite, `+{floor(Meta.FRIEND_BONUS * 100)}% XP`, 14, C(0.85, 0.95, 1.0), half - 88, 0, 76, 46, "right"))

		-- с чем уйдёшь в бой
		local loadout = online.profile.loadout
		label(screen, "YOU DEPLOY WITH", 12, ACCENT, x, top + 574, w, 16)
		local gadget = if Input.touch then "+" else Config.key_name("utility")
		label(screen, `1  {Arsenal.GUNS[loadout[1]].title}    2  {Arsenal.GUNS[loadout[2]].title}    3  {Arsenal.GUNS[loadout[3]].title}    {gadget}  {Utility.info().title}`,
			13, TEXT, x, top + 592, 520, 18)

		self:today(screen, self.w - 356, top + 106, 300)
		label(screen, "Every kill is a skull and XP. Level up to unlock skins you can't buy", 13, MUTED, x, self.h - 28, 700, 20)

		if self.popup == "daily" then
			self:daily_popup(screen)
		end
	end

	-- Окно страницы с заголовком и крестиком
	function Menu:page_window(screen, name: string, w: number, h: number)
		local panel = self:window(screen, w, h, 0.45)
		title(panel, name, 34, 30, 16, 420, 46)
		self:button(panel, w - 142, 20, 112, 38, "BACK", function()
			self:close_page()
		end, 18)
		return panel
	end

	function Menu:build_rewards(screen)
		local w, h = 880, 520
		local panel = self:page_window(screen, "REWARDS", w, h)
		local meta = self.ctx.online.meta
		local tabs = { { "daily", "Daily" }, { "playtime", "Playtime" }, { "codes", "Codes" }, { "levels", "Level rewards" } }
		for i, tab in tabs do
			self:button(panel, 30 + (i - 1) * 154, 72, 146, 36, tab[2], function()
				self.rtab, self.code_message = tab[1], nil
				self:rebuild()
			end, 17, "center", self.rtab == tab[1])
		end
		if not meta then
			label(panel, "Loading your progress...", 16, MUTED, 30, 140, 400, 24)
			return
		end
		if self.rtab == "daily" then
			label(panel, "One reward a day. Seven days in a row gives the Nightshift skin; a missed day starts over", 14, MUTED, 30, 128, 800, 20)
			self:days(panel, 30, 164, w - 60, meta)
			if meta.daily.ready then
				self:button(panel, 30, 330, w - 60, 56, `CLAIM DAY {meta.daily.day}`, function()
					self.ctx.online:claim_daily()
					self.sounds.bought:play()
				end, 26, "center", true)
			else
				local box = card(panel, 30, 330, w - 60, 56)
				self:ticking(label(box, "", 18, MUTED, 0, 0, w - 60, 56, "center"), function()
					return "Claimed today. Next reward in " .. clock(86400 - os.time() % 86400)
				end)
			end
		elseif self.rtab == "playtime" then
			label(panel, "Gifts arrive by themselves while you are in a match. The clock resets every day", 14, MUTED, 30, 128, 800, 20)
			for i, gift in Meta.GIFTS do
				local cw = floor((w - 60 - 24) / 3)
				local node = card(panel, 30 + ((i - 1) % 3) * (cw + 12), 164 + ((i - 1) // 3) * 160, cw, 146,
					if meta.gifts[i] then GOOD else nil, 0.25)
				bold(label(node, `{gift.minutes} MINUTES`, 22, WHITE, 0, 14, cw, 28, "center"))
				bold(label(node, `+{gift.xp} XP`, 18, BLUE, 0, 48, cw, 24, "center"))
				label(node, `+{gift.skulls} skulls`, 15, ACCENT, 0, 72, cw, 20, "center")
				if meta.gifts[i] then
					bold(label(node, "✓ RECEIVED", 16, GOOD, 0, 108, cw, 24, "center"))
				else
					local left = max(gift.minutes * 60 - meta.seconds, 0)
					bar(node, 20, 106, cw - 40, 8, 1 - left / (gift.minutes * 60), BLUE)
					label(node, clock(left) .. " of play left", 12, MUTED, 0, 118, cw, 18, "center")
				end
			end
		elseif self.rtab == "codes" then
			label(panel, "Type a code and press REDEEM. New codes come with updates", 14, MUTED, 30, 128, 800, 20)
			local box = make("TextBox", panel, {
				Position = UDim2.fromOffset(30, 170), Size = UDim2.fromOffset(520, 56), BorderSizePixel = 0,
				BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, Font = Enum.Font.SourceSansBold,
				Text = "", PlaceholderText = "ENTER CODE HERE", PlaceholderColor3 = MUTED, TextColor3 = WHITE,
				TextSize = 26, ClearTextOnFocus = false,
			})
			corner(box, 8)
			self.code_box = box
			self:button(panel, 562, 170, 288, 56, "REDEEM", function()
				local text = self.code_box.Text
				if text ~= "" then
					self.ctx.online:code(text)
				end
			end, 24, "center", true)
			if self.code_message then
				bold(label(panel, self.code_message, 18, if self.code_ok then GOOD else RED, 30, 240, 700, 26))
			end
			local tip = card(panel, 30, 290, w - 60, 150, nil, 0.4)
			bold(label(tip, "FIRST CODE FOR EVERYONE", 14, ACCENT, 20, 16, 400, 20))
			bold(label(tip, "SKULLDM", 40, WHITE, 20, 46, 400, 48))
			label(tip, "300 XP and 25 skulls, once per player", 15, MUTED, 20, 102, 500, 22)
		else
			local level = Meta.level(meta.xp)
			label(panel, `You are level {level}. Every level gives {Meta.LEVEL_SKULLS} skulls, and these skins unlock only by playing`,
				14, MUTED, 30, 128, 800, 20)
			local rows = {}
			for _, kind in { "character", "weapon" } do
				for i, look in (if kind == "character" then Skins.CHARACTERS else Skins.GUNS) do
					if look.level or look.streak then
						table.insert(rows, { kind = kind, index = i, look = look, at = look.level or 0 })
					end
				end
			end
			table.sort(rows, function(a, b)
				return a.at < b.at
			end)
			for n, row in rows do
				local look = row.look
				local y = 160 + (n - 1) * 49
				local node = card(panel, 30, y, w - 60, 43, nil, 0.3)
				local outfit = if row.kind == "character" then Skins.look(row.index) else nil
				local colors = if outfit
					then { outfit.jacket, outfit.shirt, outfit.tie }
					else { look.metal, look.wood, look.accent }
				for k, color in colors do
					frame(node, 10 + (k - 1) * 12, 9, 10, 25, color)
				end
				bold(label(node, look.name, 18, WHITE, 56, 0, 200, 43))
				label(node, if row.kind == "character" then "character skin" else "gun skin", 13, MUTED, 250, 0, 160, 43)
				label(node, if look.streak then "7 days in a row" else `level {look.level}`, 15, ACCENT, 430, 0, 160, 43)
				local owned = self:skin_owned(row.kind, row.index)
				if owned then
					bold(label(node, "✓ UNLOCKED", 15, GOOD, w - 220, 0, 140, 43, "right"))
				elseif look.level then
					bar(node, w - 240, 18, 160, 8, level / look.level, BLUE)
				else
					label(node, `day {meta.daily.day} of 7`, 14, MUTED, w - 220, 0, 140, 43, "right")
				end
			end
		end
	end

	function Menu:build_quests(screen)
		local w, h = 760, 450
		local panel = self:page_window(screen, "QUESTS", w, h)
		self:ticking(label(panel, "", 14, MUTED, 30, 66, 600, 20), function()
			return "Three new quests every day. Next set in " .. clock(86400 - os.time() % 86400)
		end)
		local meta = self.ctx.online.meta
		if not meta then
			label(panel, "Loading your progress...", 16, MUTED, 30, 120, 400, 24)
			return
		end
		for i, entry in meta.quests do
			local quest = Meta.quest(entry.id)
			local node = card(panel, 30, 100 + (i - 1) * 112, w - 60, 102, if entry.claimed then GOOD else nil, 0.25)
			bold(label(node, quest.text, 22, WHITE, 20, 12, 460, 30))
			bold(label(node, `+{quest.xp} XP   +{quest.skulls} skulls`, 15, ACCENT, w - 320, 14, 240, 24, "right"))
			bar(node, 20, 56, w - 100, 14, if entry.claimed then 1 else entry.progress / quest.goal, if entry.claimed then GOOD else ACCENT)
			label(node, if entry.claimed then "✓ Done, reward received" else `{entry.progress} / {quest.goal}`, 14,
				if entry.claimed then GOOD else MUTED, 20, 74, 320, 20)
		end
	end

	function Menu:build_top(screen)
		local w, h = 900, 540
		local panel = self:page_window(screen, "LEADERBOARD", w, h)
		local online = self.ctx.online
		local meta = online.meta
		local left = card(panel, 30, 76, 400, 440, nil, 0.3)
		bold(label(left, "TOP KILLERS, ALL TIME", 15, ACCENT, 16, 10, 300, 22))
		for i = 1, 10 do
			local row = online.top[i]
			local y = 40 + (i - 1) * 39
			if i <= 3 then
				local medal = ({ C(1.0, 0.82, 0.25), C(0.8, 0.84, 0.9), C(0.85, 0.55, 0.3) })[i]
				local mark = frame(left, 10, y + 4, 4, 28, medal)
				corner(mark, 2)
			end
			label(left, tostring(i), 15, MUTED, 24, y, 30, 36)
			label(left, if row then row.name else "-", 17, if row then WHITE else MUTED, 56, y, 250, 36)
			if row then
				bold(label(left, tostring(row.kills), 17, WHITE, 290, y, 94, 36, "right"))
			end
		end
		local server = card(panel, 442, 76, 428, 260, nil, 0.3)
		bold(label(server, "THIS SERVER", 15, ACCENT, 16, 10, 300, 22))
		label(server, "kills", 12, MUTED, 300, 12, 50, 18, "right")
		label(server, "deaths", 12, MUTED, 356, 12, 56, 18, "right")
		if #online.scores == 0 then
			label(server, "Nobody is in the match yet. Press DEPLOY", 14, MUTED, 16, 46, 400, 22)
		end
		for i, row in online.scores do
			if i > 6 then
				break
			end
			local y = 36 + (i - 1) * 36
			level_badge(server, 14, y + 1, 32, online.levels[row[1]] or 1)
			label(server, if row[1] == online.me then "You" else (online.names[row[1]] or "?"), 16,
				if row[1] == online.me then ACCENT else WHITE, 56, y, 230, 34)
			bold(label(server, tostring(row[2]), 16, WHITE, 300, y, 50, 34, "right"))
			label(server, tostring(row[3] or 0), 16, MUTED, 356, y, 56, 34, "right")
		end
		local own = card(panel, 442, 346, 428, 170, nil, 0.3)
		bold(label(own, "YOUR CAREER", 15, ACCENT, 16, 10, 300, 22))
		local stats = meta and meta.stats or { kills = 0, deaths = 0, heads = 0, streak = 0, skulls = 0 }
		local cells = {
			{ "Kills", tostring(stats.kills) }, { "Deaths", tostring(stats.deaths) },
			{ "K / D", ("%.2f"):format(stats.kills / max(stats.deaths, 1)) },
			{ "Headshots", `{floor(100 * stats.heads / max(stats.kills, 1) + 0.5)}%` },
			{ "Best streak", tostring(stats.streak) }, { "Skulls picked", tostring(stats.skulls) },
		}
		for i, cell in cells do
			local x, y = 16 + ((i - 1) % 3) * 138, 42 + ((i - 1) // 3) * 60
			bold(label(own, cell[2], 24, WHITE, x, y, 130, 28))
			label(own, cell[1], 12, MUTED, x, y + 30, 130, 18)
		end
	end
end
