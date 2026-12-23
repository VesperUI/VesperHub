-- VesperHub Universal Multi-Game Loader
-- Auto-detects the active Roblox game by PlaceId / GameId.

local eleonsPreview = game.GameId == 10066492989 or game.PlaceId == 135338626509366 or game.PlaceId == 128481325622882
print("[Eleons UI] Preview build 2 loaded. Eleons selected=" .. tostring(eleonsPreview))
if eleonsPreview then
	local stage = "starting offline preview"
	local function trace(message)
		stage = message
		print("[Eleons UI] " .. message)
	end
	local function preview()
		trace("Loading VesperUI")
		local url = "https://raw.githubusercontent.com/VesperUI/VesperUIV2/1e0cc7e0/dist/Vesper.luau"
		local source = game:HttpGet(url)
		trace("Compiling VesperUI (" .. #source .. " bytes)")
		local chunk, reason = loadstring(source)
		assert(chunk, reason)
		trace("Initializing VesperUI")
		local ui = chunk()
		assert(type(ui) == "table" and type(ui.CreateWindow) == "function", "Invalid VesperUI module")
		local function loadPreview()
			-- Studio ModuleScript. Call require(path.eleons)(VesperUI) from a LocalScript.
local samples = {
	["Wild • Meadow"] = { hp = 100, wild = true, balls = 4, escapes = 1 },
	["Shiny • Grove"] = { hp = 65, wild = true, shiny = true, balls = 3, escapes = 0 },
	["Trainer • Ridge"] = { hp = 90, balls = 4 },
	["No balls • Meadow"] = { hp = 20, wild = true, balls = 0, escapes = 0 },
}

local function simulate(name, settings)
	local sample = samples[name]
	local hp, balls, throws = sample.hp, sample.balls, 0
	local log = {}
	local target = sample.wild and settings.catch and (sample.shiny or not settings.shinyOnly)
	local function finish(reason)
		return { hp = hp, balls = balls, log = log, reason = reason }
	end

	if sample.shiny and not target then return finish("Paused to protect shiny") end
	for turn = 1, 24 do
		if target and balls <= settings.reserve then
			return finish(if balls == 0 then "No balls left" else "Ball reserve reached")
		end
		-- Mock damage is fixed. Never knock out a capture target.
		local damage = if settings.power then 40 else 20
		if target and damage >= hp then damage = 10 end
		if target and (sample.shiny or hp <= settings.threshold or damage >= hp) then
			throws += 1
			balls -= 1
			local caught = throws > sample.escapes
			table.insert(log, if caught then "Caught" else "Escaped")
			if caught then return finish("Caught") end
		elseif settings.battle then
			hp = math.max(0, hp - damage)
			table.insert(log, ("Hit %d"):format(damage))
			if hp == 0 then return finish("Won") end
		else
			return finish(if target then "Waiting for lower HP" else "Battle off")
		end
	end
	return finish("Turn limit reached")
end

return function(VesperUI, trace)
	trace = trace or function(message) print("[Eleons UI] " .. message) end
	trace("Creating preview window")
	local window = VesperUI:CreateWindow({
		Name = "VesperHub", Subtitle = "Eleons • Offline preview",
		Theme = "Eclipse", Size = Vector2.new(860, 620), Resizable = true,
		DisplayOrder = 100,
		Minimize = { Enabled = true, Keybind = Enum.KeyCode.RightControl },
	})
	assert(window and window.Gui and window.Root, "Missing preview ScreenGui or window root")
	trace("Building Eleons tab")
	local tab = window:Tab({ Name = "Eleons", Icon = "target" })
	local battle = tab:Section({ Name = "Auto Battle", Side = "Left" })
	local catch = tab:Section({ Name = "Auto Catch", Side = "Left" })
	local preview = tab:Section({ Name = "Simulated encounter", Side = "Right" })
	local names = { "Wild • Meadow", "Shiny • Grove", "Trainer • Ridge", "No balls • Meadow" }
	local selected = names[1]
	local settings = { battle = false, power = true, catch = false, shinyOnly = false, threshold = 30, reserve = 1 }
	local result = preview:Label({ Text = "Battle off", Color = "Accent" })
	local summary = preview:Label({ Text = "" })
	local history = preview:Label({ Text = "No actions" })
	local remaining = preview:Label({ Text = "" })
	local function refresh()
		local run = simulate(selected, settings)
		result:SetText(run.reason)
		summary:SetText(("%d%% HP left  •  %d ball%s  •  %d turn%s"):format(
			run.hp, run.balls, if run.balls == 1 then "" else "s", #run.log, if #run.log == 1 then "" else "s"
		))
		history:SetText(if #run.log == 0 then "No actions" else table.concat(run.log, " → ", 1, math.min(4, #run.log)))
		remaining:SetText(if #run.log > 4 then table.concat(run.log, " → ", 5) else "")
	end
	local function toggle(section, key, title, hint)
		section:Toggle({
			Name = title, Description = hint, Flag = "EleonsPreview_" .. key, Default = settings[key],
			Callback = function(value)
				settings[key] = value == true
				refresh()
			end,
		})
	end
	local function slider(key, title, min, max, step, suffix)
		catch:Slider({
			Name = title, Flag = "EleonsPreview_" .. key, Default = settings[key],
			Min = min, Max = max, Step = step, Suffix = suffix,
			Callback = function(value)
				if type(value) ~= "number" or value ~= value then return end
				settings[key] = math.clamp(math.floor(value), min, max)
				refresh()
			end,
		})
	end
	toggle(battle, "battle", "Auto Battle", "Attack or weaken a catch target.")
	toggle(battle, "power", "Heavy hits", "Deal 40 instead of 20. Use 10 for a safer hit.")
	toggle(catch, "catch", "Auto Catch", "Throw immediately for shinies. Otherwise wait for low HP.")
	toggle(catch, "shinyOnly", "Shinies only", "Other wild encounters follow Auto Battle.")
	slider("threshold", "Throw at or below", 10, 100, 5, "% HP")
	slider("reserve", "Balls to keep", 0, 4, 1, "")
	preview:Dropdown({
		Name = "Scenario", Options = names, Default = selected, Flag = "EleonsPreview_Scenario",
		Callback = function(value)
			if samples[value] then
				selected = value
				refresh()
			end
		end,
	})
	preview:Label({ Text = "Fixed sample outcomes. Meadow escapes once." })
	preview:Label({ Text = "Shinies pause when Auto Catch is off." })
	trace("Showing Eleons tab")
	refresh()
	tab:Select()
	window.Gui.Enabled = true
	window:Show()
	task.delay(0.5, function()
		local gui, root = window.Gui, window.Root
		if window.Destroyed or not gui or not gui.Parent or not root or not root.Parent then
			warn("[Eleons UI] Preview was removed before the layout check")
			return
		end
		local size = root.AbsoluteSize
		local status = ("parent=%s enabled=%s visible=%s tab=%s size=%dx%d position=%s transparency=%.2f"):format(
			gui.Parent.ClassName, tostring(gui.Enabled), tostring(root.Visible), tostring(tab.Scroll.Visible),
			size.X, size.Y, tostring(root.AbsolutePosition), root.GroupTransparency
		)
		if not gui.Enabled or not root.Visible or not tab.Scroll.Visible or size.X < 1 or size.Y < 1 or root.GroupTransparency >= 1 then
			warn("[Eleons UI] Hidden or empty preview - " .. status)
		else
			trace("Layout check - " .. status)
		end
	end)
	return window
end

		end
		return loadPreview()(ui, trace)
	end
	local ok, window = pcall(preview)
	if ok then return window end
	warn("[Eleons UI] Failed at " .. stage .. " - " .. tostring(window))
	return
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
