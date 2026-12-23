-- VesperHub universal loader template. Build with npm run build:preview.
if game.GameId == 10066492989 or game.PlaceId == 135338626509366 or game.PlaceId == 128481325622882 then
	local function runEleons()
		-- VesperHub | Eleons

local function loadVesper()
	local url = "https://raw.githubusercontent.com/VesperUI/VesperUIV2/1e0cc7e0/dist/Vesper.luau"
	local chunk, reason = loadstring(game:HttpGet(url))
	assert(chunk, reason)
	local ui = chunk()
	assert(type(ui) == "table" and type(ui.CreateWindow) == "function", "Unexpected VesperUIV2 module")
	return ui
end

local loaded, VesperUI = pcall(loadVesper)
if not loaded then
	warn("[Vesper] UI unavailable: " .. tostring(VesperUI))
	return
end

local Players = game:GetService("Players")

local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer or not LocalPlayer:WaitForChild("PlayerGui", 15) then
	warn("[Vesper] PlayerGui unavailable.")
	return
end

local previous = shared.VesperEleonsWindow
if previous then pcall(previous.Destroy, previous) end

local Window = VesperUI:CreateWindow({
	Name = "VesperHub",
	Subtitle = "Eleons",
	Theme = "Eclipse",
	Size = Vector2.new(860, 620),
	Resizable = true,
	SnapToEdge = true,
	ConfirmClose = false,
	Sidebar = {
		Width = 204,
		Collapsible = true,
		UserProfile = true,
		Search = true,
		Reorder = false,
		RememberTab = false,
	},
	Features = {
		Spotlight = true,
		Favorites = true,
		Notifications = true,
	},
	Minimize = {
		Enabled = true,
		Keybind = Enum.KeyCode.RightControl,
		Logo = { Size = 48, Draggable = true, SnapToEdge = false, Glow = false, IdleTransparency = 0.08 },
	},
	Loading = { Enabled = false },
	Config = {
		Enabled = true,
		Storage = (type(writefile) == "function" and type(readfile) == "function") and "File" or "Memory",
		Folder = "Vesper/Eleons",
		Profile = "Eleons",
		AutoLoad = false,
		AutoSave = false,
	},
})

-- Match Forge VesperHub launcher, title bar, and sidebar
if Window._features and Window._features.launcher then
	local launcher = Window._features.launcher
	local btn = launcher:FindFirstChild("Restore")
	if btn and btn:IsA("GuiButton") then
		btn.BackgroundColor3 = Color3.fromRGB(10, 10, 12)
		btn.BackgroundTransparency = 0.05
		local corner = btn:FindFirstChildOfClass("UICorner")
		if corner then corner.CornerRadius = UDim.new(0, 13) end
		local stroke = btn:FindFirstChildOfClass("UIStroke")
		if stroke then
			local grad = stroke:FindFirstChildOfClass("UIGradient")
			if grad then grad:Destroy() end
			stroke.Color = Color3.fromRGB(36, 36, 42)
			stroke.Transparency = 0.45
			stroke.Thickness = 1
		end
	end
end

if Window._bar then
	for _, child in ipairs(Window._bar:GetChildren()) do
		if child:IsA("TextLabel") and child ~= Window._caption then
			child.TextSize = 15
			child.Font = Enum.Font.GothamBold
			break
		end
	end
	if Window._caption and Window._caption:IsA("TextLabel") then
		Window._caption.TextSize = 12
		Window._caption.Font = Enum.Font.GothamMedium
	end
	if Window._fitCaption then
		task.defer(Window._fitCaption)
	end
end
shared.VesperEleonsWindow = Window
local home = Window:Tab({ Name = "Dashboard", Icon = "layout-dashboard", Columns = 1 })
local exploration = Window:Tab({ Name = "Exploration", Icon = "compass" })
local collection = Window:Tab({ Name = "Eleons", Icon = "paw-print" })
local battle = Window:Tab({ Name = "Battle", Icon = "swords" })
local misc = Window:CreateSettingsTab({ Name = "Misc", Icon = "sliders-horizontal" })
local preferences = misc:Section({ Name = "Dashboard", Icon = "layout-dashboard", Side = "Right" })
local locations = {
	[135338626509366] = "Lobby",
	[128481325622882] = "Overworld",
}

local function mountDashboard()
	local rgb, dim, px = Color3.fromHex, UDim2.new, UDim2.fromOffset
	local tint, emerald, gold = rgb("78D7FF"), rgb("38E89A"), rgb("F5C97B")
	local sec = home:Section({ Name = "", Collapsible = false })
	local container = assert(sec.Content, "Missing dashboard container")
	local root = Instance.new("Frame")
	root.Name = "VesperDashboard"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.LayoutOrder = 1
	root.Size = dim(1, 0, 0, 514)
	root.Parent = container

	local function make(kind, parent, props)
		local obj = Instance.new(kind)
		obj.Name = "Dash" .. kind
		for k, v in pairs(props) do obj[k] = v end
		obj.Parent = parent
		return obj
	end
	local function paint(obj, property, color)
		if type(color) == "string" then
			if Window.Paint then
				Window:Paint(obj, property, color)
			elseif Window.Theme and Window.Theme[color] then
				obj[property] = Window.Theme[color]
			end
		else
			obj[property] = color
		end
	end
	local function round(obj, r)
		make("UICorner", obj, { CornerRadius = UDim.new(0, r) })
	end
	local function card(x, y, w, h, offset, unpainted)
		local obj = make("Frame", root, {
			Position = dim(x, offset, 0, y),
			Size = dim(w, w == 1 and 0 or -6, 0, h),
			BorderSizePixel = 0,
			ZIndex = 5,
		})
		round(obj, 12)
		if not unpainted then
			paint(obj, "BackgroundColor3", "Surface")
		end
		paint(make("UIStroke", obj, { Thickness = 1, Transparency = 0.25 }), "Color", "Border")
		return obj
	end
	local function line(parent, x, y, width, size, color, bold)
		local obj = make("TextLabel", parent, {
			Position = dim(0, x, 0, y),
			Size = dim(1, width, 0, size + 6),
			Text = "",
			BackgroundTransparency = 1,
			TextSize = size,
			TextXAlignment = Enum.TextXAlignment.Left,
			Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 9,
		})
		paint(obj, "TextColor3", color)
		return obj
	end
	local function tileButton(parent, pos, size, iconName, title, fn)
		local obj = make("TextButton", parent, {
			Position = pos,
			Size = size,
			AutoButtonColor = false,
			BorderSizePixel = 0,
			Text = "",
			ZIndex = 10,
		})
		round(obj, 8)
		paint(obj, "BackgroundColor3", "Background")
		paint(make("UIStroke", obj, { ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Transparency = 0.35 }), "Color", "Border")
		local hasIcon = false
		if iconName and type(Window.Icon) == "function" then
			hasIcon = pcall(function()
				local ic = Window:Icon(obj, iconName, 14)
				if ic and typeof(ic) == "Instance" then
					ic.AnchorPoint = Vector2.new(0, 0.5)
					ic.Position = dim(0, 12, 0.5, 0)
					ic.ZIndex = 11
					paint(ic, "ImageColor3", "Accent")
				end
			end)
		end
		local lbl = make("TextLabel", obj, {
			Position = dim(0, hasIcon and 32 or 12, 0, 0),
			Size = dim(1, hasIcon and -40 or -24, 1, 0),
			BackgroundTransparency = 1,
			TextSize = 12,
			Font = Enum.Font.GothamBold,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 11,
		})
		paint(lbl, "TextColor3", "Text")
		local shine = make("Frame", obj, {
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = dim(1, 0, 1, 0),
			ZIndex = 12,
		})
		round(shine, 8)
		local function hover(alpha)
			TweenService:Create(shine, TweenInfo.new(0.14), { BackgroundTransparency = alpha }):Play()
		end
		obj.MouseEnter:Connect(function() hover(0.9) end)
		obj.MouseLeave:Connect(function() hover(1) end)
		obj.Activated:Connect(fn)
		lbl.Text = title
		obj.Text = ""
		return obj, lbl
	end
	local function formatClock(secs)
		local s = math.max(0, math.floor(secs))
		return string.format("%02d:%02d:%02d", math.floor(s / 3600), math.floor(s / 60) % 60, s % 60)
	end

	-- 1. Executive Hero Banner
	local hero = card(0, 0, 1, 128, 0, true)
	hero.BackgroundColor3 = Color3.new(1, 1, 1)
	hero.ClipsDescendants = true
	make("UIGradient", hero, {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, rgb("0A101D")),
			ColorSequenceKeypoint.new(0.55, rgb("112039")),
			ColorSequenceKeypoint.new(1, rgb("0D1628")),
		}),
		Rotation = 16,
	})
	make("Frame", hero, {
		Size = dim(1, 0, 0, 2),
		Position = px(0, 0),
		BorderSizePixel = 0,
		BackgroundColor3 = tint,
		BackgroundTransparency = 0.5,
		ZIndex = 7,
	})
	for i = 1, 2 do
		local d = 84 + i * 36
		local ring = make("Frame", hero, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = dim(1, -72, 0.5, 0),
			Size = px(d, d),
			BackgroundTransparency = 1,
			ZIndex = 6,
		})
		round(ring, 140)
		make("UIStroke", ring, { Color = tint, Transparency = 0.78 + i * 0.08, Thickness = 1 })
	end
	local badgeHost = make("Frame", hero, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = dim(1, -72, 0.5, 0),
		Size = px(60, 60),
		BackgroundColor3 = rgb("0F1A2E"),
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		ZIndex = 8,
	})
	round(badgeHost, 15)
	make("UIStroke", badgeHost, { Color = tint, Transparency = 0.6, Thickness = 1 })
	local markDrawn = false
	if type(Window.Logo) == "function" then
		markDrawn = pcall(function()
			local m = Window:Logo(badgeHost, 38)
			if m and typeof(m) == "Instance" then
				m.AnchorPoint = Vector2.new(0.5, 0.5)
				m.Position = dim(0.5, 0, 0.5, 0)
				m.ZIndex = 9
			end
		end)
	end
	if not markDrawn then
		make("TextLabel", badgeHost, {
			Size = dim(1, 0, 1, 0),
			BackgroundTransparency = 1,
			Text = "V",
			TextSize = 26,
			Font = Enum.Font.GothamBold,
			TextColor3 = tint,
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 9,
		})
	end
	local drift = TweenService:Create(
		badgeHost,
		TweenInfo.new(3.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ Position = dim(1, -72, 0.5, -4) }
	)
	drift:Play()

	-- Dashboard badges
	local pill = make("Frame", hero, {
		Position = px(20, 16),
		Size = px(140, 22),
		BackgroundColor3 = tint,
		BackgroundTransparency = 0.88,
		BorderSizePixel = 0,
		ZIndex = 8,
	})
	round(pill, 11)
	make("UIStroke", pill, { Color = tint, Transparency = 0.55, Thickness = 1 })
	make("TextLabel", pill, {
		Size = dim(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = "VESPER  /  ELEONS",
		TextSize = 10,
		Font = Enum.Font.GothamBold,
		TextColor3 = tint,
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 9,
	})

	local statusPill = make("Frame", hero, {
		Position = px(168, 16),
		Size = px(94, 22),
		BackgroundColor3 = tint,
		BackgroundTransparency = 0.9,
		BorderSizePixel = 0,
		ZIndex = 8,
	})
	round(statusPill, 11)
	make("UIStroke", statusPill, { Color = tint, Transparency = 0.55, Thickness = 1 })
	local statusDot = make("Frame", statusPill, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = dim(0, 11, 0.5, 0),
		Size = px(6, 6),
		BackgroundColor3 = tint,
		BorderSizePixel = 0,
		ZIndex = 9,
	})
	round(statusDot, 6)
	make("TextLabel", statusPill, {
		Position = px(22, 0),
		Size = dim(1, -26, 1, 0),
		BackgroundTransparency = 1,
		Text = "LIVE",
		TextSize = 10,
		Font = Enum.Font.GothamBold,
		TextColor3 = tint,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 9,
	})

	local welcome = line(hero, 20, 46, -155, 22, rgb("F4F8FF"), true)
	local displayName = LocalPlayer.DisplayName or LocalPlayer.Name
	local heroSub = line(hero, 21, 82, -155, 12, rgb("9AB3CE"))
	local startedAt = os.clock()
	local strip = card(0, 140, 1, 70, 0)
	local function stat(index, title, valueColor)
		local head = line(strip, 0, 11, -18, 10, "Muted", true)
		head.Text = title
		head.Position = dim(index / 4, 14, 0, 11)
		local value = line(strip, 0, 32, -18, 15, valueColor or "Text", true)
		value.Position = dim(index / 4, 14, 0, 32)
		for _, obj in ipairs({ head, value }) do
			obj.Size = dim(1 / 4, -18, 0, obj.Size.Y.Offset)
		end
		if index > 0 then
			paint(make("Frame", strip, {
				Size = px(1, 34),
				Position = dim(index / 4, 0, 0, 18),
				ZIndex = 7,
				BorderSizePixel = 0,
				BackgroundTransparency = 0.35,
			}), "BackgroundColor3", "Border")
		end
		return value
	end
	local location = stat(0, "LOCATION", tint)
	local players = stat(1, "PLAYERS")
	local fps = stat(2, "FPS", emerald)
	local ping = stat(3, "PING", gold)
	location.Text = locations[game.PlaceId] or "Unknown"

	local nav = card(0, 222, 0.5, 206, 0)
	local activity = card(0.5, 222, 0.5, 206, 6)
	local footer = card(0, 440, 1, 62, 0)
	line(nav, 16, 14, -32, 14, "Text", true).Text = "Quick Jump"
	line(activity, 16, 14, -32, 14, "Text", true).Text = "Session Activity"
	local storage = type(writefile) == "function" and type(readfile) == "function"
	line(footer, 16, 12, -32, 12, "Text", true).Text = storage and "Eleons  ·  File profiles" or "Eleons  ·  In-memory profiles"
	line(footer, 16, 32, -32, 11, "Muted").Text = "Right Ctrl to minimize or restore"

	local rows = {}
	for i = 1, 4 do
		rows[i] = line(activity, 16, 49 + (i - 1) * 37, -32, 12, i == 1 and "Text" or "Muted")
	end
	local function log(message)
		for i = #rows, 2, -1 do rows[i].Text = rows[i - 1].Text end
		rows[1].Text = formatClock(os.clock() - startedAt) .. "   " .. message
	end
	local function jump(name)
		for _, tab in ipairs(Window.Tabs or {}) do
			if tab.Name == name or (tab._title and tab._title.Text == name) then
				tab:Select()
				log("Opened " .. name)
				return
			end
		end
		Window:Notify({ Title = "Eleons", Content = name .. " unavailable", Duration = 3 })
	end
	local shortcuts = {
		{"Exploration", "compass"}, {"Eleons", "paw-print"}, {"Battle", "swords"},
		{"Misc", "sliders-horizontal"}, {"Appearance", "palette"}, {"Config", "save"},
	}
	for i, entry in ipairs(shortcuts) do
		local name = entry[1]
		local pos = dim((i - 1) % 2 * 0.5, i % 2 == 1 and 12 or 4, 0, 48 + math.floor((i - 1) / 2) * 49)
		tileButton(nav, pos, dim(0.5, -16, 0, 40), entry[2], name, function()
			jump(name)
		end)
	end

	local function layout()
		local width = root.AbsoluteSize.X
		local compact = width < 520
		badgeHost.Visible = not compact
		welcome.TextSize = compact and 17 or 22
		welcome.Size = dim(1, compact and -40 or -155, 0, 28)
		heroSub.Size = dim(1, compact and -40 or -155, 0, 18)
		statusPill.Visible = width >= 280
		nav.Size = dim(compact and 1 or 0.5, compact and 0 or -6, 0, 206)
		activity.Size = nav.Size
		activity.Position = compact and px(0, 440) or dim(0.5, 6, 0, 222)
		footer.Position = px(0, compact and 658 or 440)
		root.Size = dim(1, 0, 0, compact and 730 or 512)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
	layout()
	welcome.Text = "Welcome back, " .. displayName
	preferences:Toggle({
		Name = "Hide display name", Flag = "EleonsPrivacy", Default = false,
		Callback = function(hidden)
			welcome.Text = hidden and "Welcome back, Trainer" or "Welcome back, " .. displayName
		end,
	})
	preferences:Toggle({
		Name = "Animate logo", Flag = "EleonsMotion", Default = true,
		Callback = function(enabled)
			if enabled then drift:Play() else drift:Pause() end
		end,
	})

	local count = #Players:GetPlayers()
	local function update()
		heroSub.Text = "Eleons  ·  Session " .. formatClock(os.clock() - startedAt)
		local current = #Players:GetPlayers()
		if current ~= count then
			log(current > count and "Player joined" or "Player left")
			count = current
		end
		players.Text = tostring(current)
		local ok, latency = pcall(LocalPlayer.GetNetworkPing, LocalPlayer)
		ping.Text = ok and string.format("%.0f ms", latency * 1000) or "—"
	end
	log("Dashboard ready")
	update()
	fps.Text = "—"
	local elapsed, frames = 0, 0
	local render = game:GetService("RunService").RenderStepped:Connect(function(dt)
		elapsed += dt
		frames += 1
		if elapsed >= 1 then
			fps.Text = string.format("%.0f", frames / elapsed)
			elapsed, frames = 0, 0
			update()
		end
	end)
	root.Destroying:Connect(function()
		render:Disconnect()
		drift:Cancel()
		if shared.VesperEleonsWindow == Window then shared.VesperEleonsWindow = nil end
	end)
end

local function mountJournal()
	local http = game:GetService("HttpService")
	local path = "VesperEleons-" .. tostring(LocalPlayer.UserId) .. ".json"
	local persistent = type(isfile) == "function" and type(readfile) == "function" and type(writefile) == "function"
	local data = { records = {}, counts = {}, secrets = {}, favorites = {}, nextId = 1 }
	local routes = {"Bloombright Woods", "Vinetune Town", "Town Gym", "Graveyard", "Puppetear Route", "Pillow Fort", "Boss Cave", "Lobby", "Astral World", "Other"}
	local hints = {
		["Bloombright Woods"] = "Reach the R2 story checkpoint.",
		["Vinetune Town"] = "Complete the R2 reach objective.",
		["Town Gym"] = "Clear the flower gate, then solve the gym puzzle.",
		["Astral World"] = "Pantheon floors can appear after floor 3. Look for Aegyptos eggs.",
		Lobby = "Visit the incubator to hatch eggs.",
	}
	local fields = {"Species", "Level", "Type", "Rarity", "Nature", "Passive", "SP", "TP", "Skills", "Equipment", "Evolution", "Team"}
	local function notify(message)
		Window:Notify({Title = "Eleons journal", Content = message, Duration = 4})
	end
	if persistent then
		local ok = pcall(function()
			if not isfile(path) then return end
			local saved = http:JSONDecode(readfile(path))
			for key, value in pairs(data) do assert(type(saved[key]) == type(value)) end
			for _, record in ipairs(saved.records) do
				assert(type(record.id) == "number" and record.id < saved.nextId)
				assert(type(record.route) == "string" and type(record.status) == "string")
				for _, key in ipairs(fields) do assert(type(record[key]) == "string") end
			end
			for _, count in pairs(saved.counts) do assert(type(count) == "number") end
			data = saved
		end)
		if not ok then
			persistent = false
			notify("Could not read the journal. The original file will be left untouched.")
		end
	end
	local storage
	local function save()
		if persistent then
			local ok = pcall(function() writefile(path, http:JSONEncode(data)) end)
			if not ok then
				persistent = false
				notify("Save failed. Changes will last for this session only.")
			end
		end
		storage:SetText(persistent and "Manual journal · Saved locally" or "Manual journal · Session only")
	end
	local function button(section, name, callback)
		section:Button({Name = name, Callback = callback})
	end
	local function pick(section, name, options, callback)
		return section:Dropdown({Name = name, Options = options, Default = options[1], Searchable = true,
			Callback = function(value)
				if table.find(options, value) then callback(value) end
			end})
	end
	local function input(section, name, hint, callback)
		return section:Input({Name = name, Placeholder = hint, Default = "", Callback = function(value)
			callback((tostring(value or ""):gsub("[%c<>]", " "):match("^%s*(.-)%s*$")))
		end})
	end

	local guide = exploration:Section({Name = "Encounter journal", Side = "Left", Icon = "compass"})
	local progress = exploration:Section({Name = "World progress", Side = "Right", Icon = "map"})
	local secrets = exploration:Section({Name = "Secrets", Side = "Right", Icon = "key"})
	local route, page = routes[1], 1
	local openArea
	local refresh = function() end
	storage = guide:Label(persistent and "Manual journal · Local file" or "Manual journal · Session only")
	pick(guide, "Area", routes, function(value)
		route, page = value, 1
		refresh()
	end)
	local hint = guide:Label("")
	local favorite = guide:Label("")
	button(guide, "Toggle favorite area", function()
		data.favorites[route] = not data.favorites[route]
		save()
		refresh()
	end)
	local summary = guide:Label("")
	local sightings = {}
	for i = 1, 5 do sightings[i] = guide:Label("") end
	button(guide, "Next page", function()
		page += 1
		refresh()
	end)
	button(guide, "Browse this area", function() openArea() end)

	progress:Label("Overworld totals from the audit")
	local limits = {Chests = 14, ["Apex sites"] = 6, Healers = 3, ["Gym flowers"] = 8, Gates = 18, Vines = 4}
	local objective = "Chests"
	local counts = {}
	for _, key in ipairs({"Chests", "Apex sites", "Healers", "Gym flowers", "Gates", "Vines"}) do
		counts[key] = progress:Label("")
	end
	pick(progress, "Track", {"Chests", "Apex sites", "Healers", "Gym flowers", "Gates", "Vines"}, function(value)
		objective = value
	end)
	local function adjust(delta)
		data.counts[objective] = math.clamp((data.counts[objective] or 0) + delta, 0, limits[objective])
		save()
		refresh()
	end
	button(progress, "Mark one found", function() adjust(1) end)
	button(progress, "Undo one", function() adjust(-1) end)
	for _, key in ipairs({"Graveyard gravestone", "Pillow Fort", "Puppetear gym room"}) do
		secrets:Toggle({Name = key, Default = data.secrets[key] == true, Callback = function(value)
			if value ~= (data.secrets[key] == true) then
				data.secrets[key] = value
				save()
			end
		end})
	end

	local browse = collection:Section({Name = "My journal", Side = "Left", Icon = "book-open"})
	local detail = collection:Section({Name = "Selected Eleon", Side = "Right", Icon = "paw-print"})
	local editor = collection:Section({Name = "Record an Eleon", Side = "Left", Icon = "pencil"})
	local query, filter, sort, area = "", "All", "Newest", "All areas"
	local selected, editing, updating
	local matches, details = {}, {}
	local function show(record)
		selected = record
		local lines = {}
		if record then
			local r = record
			lines = {r.Species .. (r.Level ~= "" and " · Lv. " .. r.Level or ""), r.status .. " · " .. r.route}
			local flags = {}
			for _, key in ipairs({"Shiny", "Hidden", "Favorite", "Protected"}) do
				if r[key] then table.insert(flags, key) end
			end
			if #flags > 0 then table.insert(lines, table.concat(flags, " · ")) end
			for i = 3, #fields do
				local key = fields[i]
				if r[key] ~= "" then table.insert(lines, key .. " · " .. r[key]) end
			end
			local copies = 0
			for _, other in ipairs(data.records) do
				if other.status == "Caught" and other.Species:lower() == r.Species:lower() then copies += 1 end
			end
			if copies > 1 then table.insert(lines, copies .. " copies recorded") end
		else
			lines[1] = "No matching entries"
		end
		for i, label in ipairs(details) do label:SetText(lines[i] or "") end
	end
	input(browse, "Search", "Species, type, nature, rarity, team…", function(value)
		query = value:lower()
		refresh()
	end)
	local areas = table.clone(routes)
	table.insert(areas, 1, area)
	local areaPicker = pick(browse, "Location", areas, function(value)
		area = value
		refresh()
	end)
	pick(browse, "Filter", {"All", "Caught", "Seen", "Wanted", "Shiny", "Hidden", "Favorite", "Protected"}, function(value)
		filter = value
		refresh()
	end)
	pick(browse, "Sort", {"Newest", "Species", "Level", "SP"}, function(value)
		sort = value
		refresh()
	end)
	local total = browse:Label("")
	local picker = browse:Dropdown({Name = "Eleon", Searchable = true, Options = {"No entries"}, Default = "No entries",
		Callback = function(value)
			if not updating and matches[value] then show(matches[value]) end
		end})
	for i = 1, #fields + 2 do details[i] = detail:Label("") end
	detail:Label("Protection applies to journal deletion only.")
	local controls, draft = {}, {}
	local mode = editor:Label("New entry")
	local function reset(record)
		editing = record
		mode:SetText(record and ("Editing #" .. record.id) or "New entry")
		for key, control in pairs(controls) do
			local value = record and record[key]
			if value == nil then
				if key == "route" then value = route
				elseif key == "status" then value = "Caught"
				elseif table.find(fields, key) then value = ""
				else value = false end
			end
			draft[key] = value
			control:Set(value, true)
		end
	end
	button(detail, "Edit selected entry", function()
		if selected then reset(selected) end
	end)
	local removed
	local redrawBattle
	button(detail, "Remove from journal", function()
		if not selected then return end
		if selected.Protected then return notify("Uncheck Protected and save the entry first.") end
		if editing == selected then reset() end
		removed = table.remove(data.records, table.find(data.records, selected))
		redrawBattle()
		save()
		refresh()
	end)
	button(detail, "Undo last removal", function()
		if not removed then return end
		table.insert(data.records, removed)
		selected, removed = removed, nil
		redrawBattle()
		save()
		refresh()
	end)
	draft.route, draft.status = routes[1], "Caught"
	controls.route = pick(editor, "Found in", routes, function(value) draft.route = value end)
	openArea = function()
		area = route
		areaPicker:Set(route, true)
		if not editing and draft.Species == "" then
			draft.route = route
			controls.route:Set(route, true)
		end
		refresh()
		collection:Select()
	end
	controls.status = pick(editor, "Record as", {"Caught", "Seen", "Wanted"}, function(value) draft.status = value end)
	for _, key in ipairs(fields) do
		draft[key] = ""
		controls[key] = input(editor, key, key == "Species" and "Required" or "Optional", function(value) draft[key] = value end)
	end
	for _, key in ipairs({"Shiny", "Hidden", "Favorite", "Protected"}) do
		draft[key] = false
		controls[key] = editor:Toggle({Name = key == "Hidden" and "Hidden passive" or key,
			Default = false, Callback = function(value) draft[key] = value end})
	end
	button(editor, "New entry in selected area", function() reset() end)
	button(editor, "Save entry", function()
		if draft.Species == "" then return notify("Enter a species first.") end
		if draft.Level ~= "" and not draft.Level:match("^[1-9]%d*$") then return notify("Use a positive whole level.") end
		local record = table.clone(draft)
		if editing then
			record.id = editing.id
			data.records[table.find(data.records, editing)] = record
		else
			record.id = data.nextId
			data.nextId += 1
			table.insert(data.records, record)
		end
		selected = record
		redrawBattle()
		save()
		reset()
		refresh()
		notify("Recorded " .. record.Species .. (selected ~= record and " · Outside current filters" or ""))
	end)

	local function mountBattle()
		local builder = battle:Section({Name = "Team builder", Side = "Left", Icon = "users"})
		local overview = battle:Section({Name = "Lineup", Side = "Right", Icon = "list"})
		local calc = battle:Section({Name = "Compare skills", Side = "Left", Icon = "swords"})
		local tracker = battle:Section({Name = "Battle log", Side = "Right", Icon = "history"})
		local chart = battle:Section({Name = "Type matchups", Side = "Left", Icon = "shield"})
		if type(data.matchups) ~= "table" then data.matchups = {} end
		local presets = {"Team 1", "Team 2", "Team 3"}
		if type(data.lineups) ~= "table" then data.lineups = {} end
		if type(data.history) ~= "table" then data.history = {} end
		for _, name in ipairs(presets) do
			if type(data.lineups[name]) ~= "table" then data.lineups[name] = {} end
		end
		local active = presets[1]
		local candidate, member, choices, roster = nil, nil, {}, {}
		local redraw = function() end
		local function selector(section, name, choose)
			return section:Dropdown({Name = name, Options = {"Empty"}, Default = "Empty", Searchable = true,
				Callback = choose})
		end
		local function fill(control, options, value)
			if #options == 0 then options[1] = "Empty" end
			control:SetOptions(options, false)
			control:Set(value or options[1], true)
		end
		builder:Label("Local plans · Uses caught journal entries")
		pick(builder, "Saved lineup", presets, function(name)
			active, member = name, nil
			redraw()
		end)
		local candidates = selector(builder, "Caught Eleon", function(name) candidate = choices[name] end)
		button(builder, "Add to lineup", function()
			if not candidate then return notify("Record a caught Eleon first.") end
			local ids = data.lineups[active]
			if table.find(ids, candidate.id) then return notify("Already in this lineup.") end
			table.insert(ids, candidate.id)
			member = candidate
			save()
			redraw()
		end)
		local function importTeam()
			if not candidate or candidate.Team == "" then return notify("Choose an entry with a Team name.") end
			local ids = data.lineups[active]
			for _, r in ipairs(data.records) do
				if r.status == "Caught" and r.Team:lower() == candidate.Team:lower() and not table.find(ids, r.id) then
					table.insert(ids, r.id)
				end
			end
			save()
			redraw()
		end
		button(builder, "Add same journal team", importTeam)
		local stats = overview:Label("")
		local types = overview:Label("")
		local warning = overview:Label("")
		local threats = overview:Label("")
		local attack, defense, factor = "", "", nil
		chart:Label("Record observed multipliers for each type combination.")
		local lookup = chart:Label("Enter both types")
		local function lookupType()
			local row = data.matchups[attack]
			local value = row and row[defense]
			lookup:SetText(value and (attack .. " → " .. defense .. " · " .. value .. "×") or "No recorded matchup")
		end
		input(chart, "Incoming type", "Attack type", function(value)
			attack = value:lower()
			lookupType()
			redraw()
		end)
		input(chart, "Defending type", "Exact type or combination", function(value)
			defense = value:lower()
			lookupType()
		end)
		input(chart, "Observed multiplier", "e.g. 1.5", function(value) factor = tonumber(value) end)
		button(chart, "Save matchup", function()
			if attack == "" or defense == "" or not factor or factor < 0 or factor >= math.huge then
				return notify("Enter two types and a nonnegative multiplier.")
			end
			data.matchups[attack] = data.matchups[attack] or {}
			data.matchups[attack][defense] = factor
			lookupType()
			redraw()
			save()
		end)
		local info = {}
		local function inspect(r)
			member = r
			for i, key in ipairs({"Type", "Skills", "Passive", "Equipment", "TP"}) do
				if info[i] then info[i]:SetText(key .. " · " .. (r and r[key] ~= "" and r[key] or "—")) end
			end
		end
		local members = selector(overview, "Member · first is lead", function(name) inspect(roster[name]) end)
		for i = 1, 5 do info[i] = overview:Label("") end
		local function change(lead)
			if not member then return end
			local ids = data.lineups[active]
			local index = table.find(ids, member.id)
			if not index then return end
			table.remove(ids, index)
			if lead then table.insert(ids, 1, member.id) else member = nil end
			save()
			redraw()
		end
		button(overview, "Make lead", function() change(true) end)
		button(overview, "Remove from lineup", function() change(false) end)
		redraw = function()
			local before, focus = candidate and candidate.id, member and member.id
			local byId, all, names, seen, coverage, duplicates = {}, {}, {}, {}, {}, {}
			local wanted, current
			table.clear(choices)
			table.clear(roster)
			for _, r in ipairs(data.records) do
				if r.status == "Caught" then
					local label = "#" .. r.id .. "  " .. r.Species
					choices[label], byId[r.id] = r, r
					if r.id == before then wanted = label end
					table.insert(all, label)
				end
			end
			fill(candidates, all, wanted)
			candidate = choices[wanted or all[1]]
			local sum, known = 0, 0
			local weak, unknown = {}, 0
			local row = data.matchups[attack] or {}
			for _, id in ipairs(data.lineups[active]) do
				local r = byId[id]
				if r then
					local multiplier = row[r.Type:lower()]
					if multiplier == nil then unknown += 1
					elseif multiplier > 1 then table.insert(weak, r.Species) end
					local label = (#names + 1) .. ". " .. r.Species .. "  #" .. id
					roster[label] = r
					table.insert(names, label)
					if id == focus then current = label end
					local species = r.Species:lower()
					if seen[species] == 1 then table.insert(duplicates, r.Species) end
					seen[species] = (seen[species] or 0) + 1
					local level = tonumber(r.Level)
					if level then sum += level known += 1 end
					for token in r.Type:gmatch("[^,/]+") do
						local kind = token:match("^%s*(.-)%s*$"):lower()
						if kind ~= "" and not table.find(coverage, kind) then table.insert(coverage, kind) end
					end
				end
			end
			stats:SetText(("%d members · Avg level %s"):format(#names, known > 0 and string.format("%.1f", sum / known) or "—"))
			types:SetText("Types · " .. (#coverage > 0 and table.concat(coverage, ", ") or "—"))
			threats:SetText(attack == "" and "Enter an incoming type to check weaknesses" or
				("Weak to %s · %s · %d unknown"):format(attack, #weak > 0 and table.concat(weak, ", ") or "—", unknown))
			warning:SetText(#duplicates > 0 and "Duplicates · " .. table.concat(duplicates, ", ") or "No duplicate species")
			fill(members, names, current)
			inspect(roster[current or names[1]])
		end

		local hp, moves = nil, {}
		local results = {calc:Label(""), calc:Label("")}
		local function compare()
			for i, move in ipairs(moves) do
				local damage = move.damage
				local scale = move.scale
				local text = "Enter damage and multiplier"
				if damage and scale and damage >= 0 and scale >= 0 and damage * scale < math.huge then
					local hit = damage * scale
					text = ("%.1f per hit"):format(hit)
					if hit == 0 then text = "No damage"
					elseif hp and hp > 0 then text ..= (" · %d hits"):format(math.ceil(hp / hit)) end
				end
				results[i]:SetText(move.name .. " · " .. text)
			end
		end
		calc:Label("Estimate = base damage × your multiplier")
		input(calc, "Opponent HP", "Remaining HP", function(v) hp = tonumber(v) compare() end)
		for i, name in ipairs({"Skill A", "Skill B"}) do
			local move = {name = name, scale = 1}
			moves[i] = move
			input(calc, name .. " damage", "Observed base hit", function(v) move.damage = tonumber(v) compare() end)
			input(calc, name .. " multiplier", "Blank = 1×", function(v) move.scale = v == "" and 1 or tonumber(v) compare() end)
		end
		compare()

		local foe, turn, outcome = "", 1, "Win"
		local turnLabel = tracker:Label("Turn 1")
		input(tracker, "Opponent", "Name or encounter", function(v) foe = v end)
		local function setTurn(n)
			turn = math.max(1, n)
			turnLabel:SetText("Turn " .. turn)
		end
		button(tracker, "Next turn", function() setTurn(turn + 1) end)
		button(tracker, "Previous turn", function() setTurn(turn - 1) end)
		pick(tracker, "Result", {"Win", "Loss", "Capture", "Fled"}, function(v) outcome = v end)
		local score = tracker:Label("")
		local recent = {}
		for i = 1, 5 do recent[i] = tracker:Label("") end
		local function history()
			local wins, losses, captures = 0, 0, 0
			for _, event in ipairs(data.history) do
				if event.result == "Win" then wins += 1
				elseif event.result == "Loss" then losses += 1
				elseif event.result == "Capture" then captures += 1 end
			end
			score:SetText(("%d wins · %d losses · %d captures"):format(wins, losses, captures))
			for i, label in ipairs(recent) do
				local event = data.history[i]
				label:SetText(event and event.summary or "")
			end
		end
		tracker:Label("Manual results · Last 100 battles")
		button(tracker, "Log result", function()
			if foe == "" then return notify("Enter an opponent first.") end
			table.insert(data.history, 1, {result = outcome, summary = ("%s · %s · T%d · %s"):format(outcome, foe, turn, active)})
			if #data.history > 100 then table.remove(data.history) end
			setTurn(1)
			history()
			save()
		end)
		button(tracker, "Undo latest result", function()
			if #data.history == 0 then return end
			table.remove(data.history, 1)
			history()
			save()
		end)
		history()
		return redraw
	end
	redrawBattle = mountBattle()
	redrawBattle()

	refresh = function()
		for key, label in pairs(counts) do
			label:SetText(("%s  ·  %d / %d"):format(key, data.counts[key] or 0, limits[key]))
		end
		hint:SetText(hints[route] or "Add sightings in the Eleons tab.")
		local stars = {}
		for _, name in ipairs(routes) do
			if data.favorites[name] then table.insert(stars, name) end
		end
		favorite:SetText(#stars > 0 and ("Favorites · " .. table.concat(stars, ", ")) or "No favorite areas yet")
		local visible, localEntries = {}, {}
		for _, r in ipairs(data.records) do
			if r.route == route then
				table.insert(localEntries, r.Species .. (r.Shiny and " ★" or "") .. " · " .. r.status .. (r.Rarity ~= "" and " · " .. r.Rarity or ""))
			end
			if (area == "All areas" or area == r.route) and (filter == "All" or r.status == filter or r[filter] == true) then
				for _, key in ipairs(fields) do
					if r[key]:lower():find(query, 1, true) then
						table.insert(visible, r)
						break
					end
				end
			end
		end
		local pages = math.max(1, math.ceil(#localEntries / 5))
		if page > pages then page = 1 end
		summary:SetText(("%d entries · Page %d / %d"):format(#localEntries, page, pages))
		for i, label in ipairs(sightings) do label:SetText(localEntries[(page - 1) * 5 + i] or "") end
		table.sort(visible, function(a, b)
			if sort == "Species" and a.Species:lower() ~= b.Species:lower() then return a.Species:lower() < b.Species:lower() end
			if sort == "Level" or sort == "SP" then
				local x, y = tonumber(a[sort]) or -1, tonumber(b[sort]) or -1
				if x ~= y then return x > y end
			end
			return a.id > b.id
		end)
		total:SetText(("%d matches · %d entries"):format(#visible, #data.records))
		local options, choice = {}, nil
		table.clear(matches)
		for _, record in ipairs(visible) do
			local name = ("#%d  %s%s"):format(record.id, record.Species, record.Shiny and " ★" or "")
			matches[name] = record
			table.insert(options, name)
			if record == selected then choice = name end
		end
		if #options == 0 then options[1] = "No entries" end
		choice = choice or options[1]
		updating = true
		picker:SetOptions(options, false)
		picker:Set(choice, true)
		updating = false
		show(matches[choice])
	end
	refresh()
end

local ok, reason = pcall(function()
	mountDashboard()
	mountJournal()
	Window:CreateThemeTab("Appearance")
	Window:CreateConfigTab("Config")
	home:Select()
end)
if not ok then
	Window:Destroy()
	warn("[Eleons] Interface failed: " .. tostring(reason))
end

	end
	return runEleons()
end

-- VesperHub Permanent Loader
local portal = "https://vesperhub.pages.dev"
local env = getgenv()
local reqFn = request or http_request or (http and http.request) or (syn and syn.request) or (fluxus and fluxus.request)
local supplied = env.script_key or script_key
env.script_key = nil
local file = "Vesper/access-" .. tostring(game:GetService("Players").LocalPlayer.UserId) .. ".txt"
local read, saved = pcall(readfile, file)
if not read or type(saved) ~= "string" then
    saved = nil
else
    saved = saved:match("^%s*(.-)%s*$")
    if saved == "" then saved = nil end
end

local function verify(key)
    local hasKey = type(key) == "string" and key ~= ""
    if hasKey then
        if #key ~= 32 or not key:match("^[%a%d]+$") then
            return false, "Enter a 32-character Vesper key."
        end
        key = string.upper(key)
    end
    if type(reqFn) ~= "function" then
        return nil, "HTTP request unavailable in this executor."
    end
    local found, device = pcall(gethwid)
    if hasKey and (not found or type(device) ~= "string" or #device < 8) then
        return nil, "Device ID unavailable. Open Vesper in Real."
    end
    local reqHeaders = { ["Content-Type"] = "application/json" }
    if hasKey then reqHeaders.Authorization = "Bearer " .. key end
    if found and type(device) == "string" and #device >= 8 then reqHeaders["X-Vesper-Device"] = device end
    local ok, response = pcall(reqFn, {
        Url = portal .. "/api/build",
        Method = "POST",
        Headers = reqHeaders,
        Body = "{}"
    })
    if not ok or type(response) ~= "table" then return nil, "Connection failed. Please retry." end
    if response.StatusCode == 401 then return false, hasKey and "Invalid, expired or revoked key." or "Enter your key or get a free one." end
    if response.StatusCode == 403 then return nil, "Device mismatch. Reset device in Discord." end
    if response.StatusCode == 429 then return nil, "Too many requests. Retry in one minute." end
    if response.StatusCode ~= 200 or type(response.Headers) ~= "table" then
        return nil, "Release unavailable. Please retry."
    end
    local headers = {}
    for name, value in pairs(response.Headers) do headers[string.lower(name)] = value end
    local plan, version = headers["x-vesper-plan"], headers["x-vesper-release"]
    if (plan ~= "free" and plan ~= "premium") or type(version) ~= "string"
        or #version ~= 64 or not version:match("^%x+$")
        or type(response.Body) ~= "string" or response.Body == "" then
        return nil, "Invalid release response. Please retry."
    end
    local run = loadstring(response.Body)
    if not run then return nil, "Could not load this release. Please retry." end
    local isFreeEvent = headers["x-vesper-free-access"] == "1"
    local freeUntil = tonumber(headers["x-vesper-free-until"])
    return function()
        local g = getgenv and getgenv()
        if type(g) == "table" then
            g.VesperFreeAccess = isFreeEvent or nil
            g.VesperFreeUntil = freeUntil
        end
        print("[Vesper] Release " .. version:sub(1, 12))
        return run(plan)
    end
end

local function prepare(key)
    local valid, reason = verify(key)
    if not valid then
        if valid == false and saved and key == saved then
            if not pcall(delfile, file) then pcall(writefile, file, "") end
            saved = nil
        end
        return nil, reason
    end
    if key ~= saved then
        if pcall(writefile, file, key) then
            saved = key
        else
            warn("[Vesper] Key verified but could not be saved.")
        end
    end
    return valid
end

local previous = env.VesperAccessPrompt
if previous then previous:Destroy() end
env.VesperAccessPrompt = nil
local initial = supplied or saved
local message = "Enter your key or get a free one."
if initial then
    local run, reason = prepare(initial)
    if run then return run() end
    -- If Free No-Key Access is ON, fall back to keyless launch even if a saved key was old/wiped
    local freeRun = verify(nil)
    if freeRun then return freeRun() end
    message = reason
else
    local freeRun = verify(nil)
    if freeRun then return freeRun() end
end

-- A small native prompt avoids downloading a UI dependency before verification.
local tween = game:GetService("TweenService")
local function make(class, parent, properties)
    local obj = Instance.new(class)
    for k, v in pairs(properties) do obj[k] = v end
    obj.Parent = parent
    return obj
end
local function round(obj, radius)
    make("UICorner",obj,{CornerRadius=UDim.new(0,radius)})
end
local function animate(obj, props)
    tween:Create(obj,TweenInfo.new(0.23,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),props):Play()
end
local rgb = Color3.fromRGB
local white, ice, muted = rgb(238,246,255), rgb(110,219,255), rgb(167,191,214)
local gui = make("ScreenGui", (gethui and gethui()) or game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui"), {
    Name="VesperAccess",ResetOnSpawn=false,DisplayOrder=100
})
env.VesperAccessPrompt = gui
local panel = make("Frame",gui,{
    Size=UDim2.new(0.92,0,0,308), AnchorPoint=Vector2.new(0.5,0.5),
    Position=UDim2.fromScale(0.5,0.54),BackgroundColor3=rgb(10,19,35),BorderSizePixel=0
})
round(panel,18)
make("UISizeConstraint",panel,{MaxSize=Vector2.new(420,308)})
make("UIStroke",panel,{Color=rgb(54,91,126),Thickness=1})
animate(panel,{Position=UDim2.fromScale(0.5,0.5)})
local function label(value,y,size,color)
    return make("TextLabel",panel,{
        Position=UDim2.fromOffset(22,y),Size=UDim2.new(1,-44,0,32),BackgroundTransparency=1,
        Font=Enum.Font.GothamMedium, TextSize=size,TextColor3=color,
        TextXAlignment=Enum.TextXAlignment.Left,Text=value,TextWrapped=true
    })
end
label("VESPER HUB",13,12,ice)
label("Unlock Vesper",45,24,white)
local status = label(message,80,14,muted)
local box = make("TextBox",panel,{
    Position=UDim2.fromOffset(22,121),Size=UDim2.new(1,-44,0,44),BackgroundColor3=rgb(20,35,54),
    Font=Enum.Font.Code,TextSize=14,TextColor3=white,Text="",ClearTextOnFocus=false,
    PlaceholderText="Paste your 32-character key",PlaceholderColor3=muted,TextTruncate=Enum.TextTruncate.AtEnd
})
round(box,10)
local function button(value,position,size,bg,fg)
    local obj = make("TextButton",panel,{
        Position=position,Size=size,BackgroundColor3=bg,TextColor3=fg,Text=value,
        Font=Enum.Font.GothamBold,TextSize=14,AutoButtonColor=false
    })
    round(obj,10)
    obj.MouseEnter:Connect(function() animate(obj,{BackgroundColor3=bg:Lerp(white,0.14)}) end)
    obj.MouseLeave:Connect(function() animate(obj,{BackgroundColor3=bg}) end)
    return obj
end
local close = button("×",UDim2.new(1,-48,0,14),UDim2.fromOffset(32,32),rgb(22,36,55),white)
local get = button("Get key",UDim2.fromOffset(22,181),UDim2.new(0.4,-25,0,44),rgb(25,47,72),white)
local submit = button("Verify key",UDim2.new(0.4,5,0,181),UDim2.new(0.6,-27,0,44),ice,rgb(5,26,44))
local discord = button("Join Discord  ↗",UDim2.fromOffset(22,233),UDim2.new(1,-44,0,34),rgb(44,50,96),white)
discord.Activated:Connect(function()
    local invite = "https://discord.gg/spWjxs3cZ7"
    status.Text = pcall(setclipboard,invite) and "Discord invite copied." or invite
end)
label("One device per key. Reset through Discord.",269,12,muted)
local busy = false
local function dismiss()
    if env.VesperAccessPrompt == gui then env.VesperAccessPrompt = nil end
    gui:Destroy()
end
close.Activated:Connect(dismiss)
get.Activated:Connect(function()
    status.Text = pcall(setclipboard,portal.."/") and "Link copied. Open it in your browser." or portal
end)
local function unlock()
    if busy then return end
    busy = true
    local key = box.Text:match("^%s*(.-)%s*$")
    if key == "" then key = initial or saved end
    status.Text = "Verifying…"
    submit.Text = "Please wait"
    local run, reason = prepare(key)
    if env.VesperAccessPrompt ~= gui then return end
    if run then
        dismiss()
        return run()
    end
    status.Text = reason
    submit.Text = "Try again"
    busy = false
end
submit.Activated:Connect(unlock)
box.FocusLost:Connect(function(enter) if enter then unlock() end end)
