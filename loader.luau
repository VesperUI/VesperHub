-- VeltaraHub Permanent Loader
local portal = "https://veltarahub.pages.dev"
local env = getgenv()
local reqFn = request or http_request or (http and http.request) or (syn and syn.request) or (fluxus and fluxus.request)
local supplied = env.script_key or script_key
env.script_key = nil
local file = "Veltara/access-" .. tostring(game:GetService("Players").LocalPlayer.UserId) .. ".txt"
local read, saved = pcall(readfile, file)
if not read or type(saved) ~= "string" then
    saved = nil
else
    saved = saved:match("^%s*(.-)%s*$")
    if saved == "" then saved = nil end
end

local function getDeviceId()
    local fn = gethwid or get_hwid
    if type(fn) == "function" then
        local ok, id = pcall(fn)
        if ok and type(id) == "string" and #id >= 8 then return id end
    end
    local ok, id = pcall(function()
        local svc = game:GetService("RbxAnalyticsService")
        return svc and type(svc.GetClientId) == "function" and svc:GetClientId() or nil
    end)
    if ok and type(id) == "string" and #id >= 8 then return id end
    return nil
end

local function verify(key)
    local hasKey = type(key) == "string" and key ~= ""
    if hasKey then
        if #key == 32 and key:match("^[%a%d]+$") then
            key = string.upper(key)
        elseif #key ~= 37 or (not key:match("^VLTR_[%a%d]+$") and not key:match("^VSPR_[%a%d]+$")) then
            return false, "Paste your Veltara key exactly as shown."
        end
    end
    if type(reqFn) ~= "function" then
        return nil, "HTTP request unavailable in this executor."
    end
    local device = getDeviceId()
    if hasKey and not device then
        return nil, "Device ID unavailable in this executor."
    end
    local reqHeaders = { ["Content-Type"] = "application/json" }
    if hasKey then reqHeaders.Authorization = "Bearer " .. key end
    if device then reqHeaders["X-Veltara-Device"] = device end
    local ok, response
    for attempt = 1, 2 do
        ok, response = pcall(reqFn, {
            Url = portal .. "/api/build",
            Method = "POST",
            Headers = reqHeaders,
            Body = "{}"
        })
        if ok and type(response) == "table" and response.StatusCode ~= 0 then
            break
        end
        if attempt == 1 and task and task.wait then task.wait(0.6) end
    end
    if not ok or type(response) ~= "table" then return nil, "Connection failed. Please retry." end
    if response.StatusCode == 0 then
        local msg = type(response.StatusMessage) == "string" and response.StatusMessage:match("^%s*(.-)%s*$") or ""
        local pingOk, pingBody = pcall(function() return game:HttpGet(portal .. "/api/status") end)
        if not pingOk or type(pingBody) ~= "string" or pingBody == "" then
            return nil, "Cannot reach server (HTTP 0). Use 1.1.1.1 / VPN and retry."
        end
        local detail = msg ~= "" and (": " .. msg:sub(1, 40)) or ""
        return nil, "Executor HTTP failed (HTTP 0" .. detail .. "). Please retry."
    end
    if response.StatusCode == 400 then return nil, "Device ID unavailable in this executor." end
    if response.StatusCode == 401 then return false, hasKey and "Invalid, expired or revoked key." or "Enter your key or get a free one." end
    if response.StatusCode == 403 then return nil, "Device mismatch. Reset device in Discord." end
    if response.StatusCode == 429 then return nil, "Too many requests. Retry in one minute." end
    if response.StatusCode == 503 and type(response.Body) == "string" and response.Body:find("maintenance", 1, true) then
        return nil, "Veltara is under maintenance. Try again later."
    end
    if response.StatusCode ~= 200 then
        return nil, "Release unavailable (HTTP " .. tostring(response.StatusCode) .. "). Please retry."
    end
    if type(response.Body) ~= "string" or response.Body == "" then
        return nil, "Empty release response. Please retry."
    end
    local headers = {}
    if type(response.Headers) == "table" then
        for name, value in pairs(response.Headers) do headers[string.lower(name)] = value end
    end
    local plan = headers["x-veltara-plan"] or headers["x-vesper-plan"]
    local version = headers["x-veltara-release"] or headers["x-vesper-release"]
    if type(response.Headers) == "table" and next(headers) ~= nil then
        if (plan ~= "free" and plan ~= "premium") or type(version) ~= "string"
            or #version ~= 64 or not version:match("^%x+$") then
            return nil, "Invalid release response. Please retry."
        end
    else
        plan = plan or "free"
        version = version or "unknown"
    end
    local run = loadstring(response.Body)
    if not run then return nil, "Could not load this release. Please retry." end
    local isFreeEvent = (headers["x-veltara-free-access"] or headers["x-vesper-free-access"]) == "1"
    local freeUntil = tonumber(headers["x-veltara-free-until"] or headers["x-vesper-free-until"])
    return function()
        local g = getgenv and getgenv()
        if type(g) == "table" then
            g.VeltaraFreeAccess = isFreeEvent or nil
            g.VeltaraFreeUntil = freeUntil
        end
        print("[Veltara] Release " .. version:sub(1, 12))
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
    if type(key) == "string" and key ~= "" and key ~= saved then
        if type(makefolder) == "function" and (type(isfolder) ~= "function" or not isfolder("Veltara")) then
            pcall(makefolder, "Veltara")
        end
        if pcall(writefile, file, key) then
            saved = key
        else
            warn("[Veltara] Key verified but could not be saved.")
        end
    end
    return valid
end

local previous = env.VeltaraAccessPrompt
if previous then previous:Destroy() end
env.VeltaraAccessPrompt = nil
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
    Name="VeltaraAccess",ResetOnSpawn=false,DisplayOrder=100
})
env.VeltaraAccessPrompt = gui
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
label("VELTARA HUB",13,12,ice)
label("Unlock Veltara",45,24,white)
local status = label(message,80,14,muted)
local box = make("TextBox",panel,{
    Position=UDim2.fromOffset(22,121),Size=UDim2.new(1,-44,0,44),BackgroundColor3=rgb(20,35,54),
    Font=Enum.Font.Code,TextSize=14,TextColor3=white,Text="",ClearTextOnFocus=false,
    PlaceholderText="Paste your Veltara key",PlaceholderColor3=muted,TextTruncate=Enum.TextTruncate.AtEnd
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
    if env.VeltaraAccessPrompt == gui then env.VeltaraAccessPrompt = nil end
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
    if key == "" then key = saved end
    status.Text = "Verifying…"
    submit.Text = "Please wait"
    local run, reason = prepare(key)
    if env.VeltaraAccessPrompt ~= gui then return end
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
