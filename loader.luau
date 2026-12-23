-- VesperHub Universal Multi-Game Loader
-- Auto-detects the active Roblox game by PlaceId / GameId.

if game.GameId == 10066492989 or game.PlaceId == 135338626509366 or game.PlaceId == 128481325622882 then
	local function preview()
		local url = "https://raw.githubusercontent.com/VesperUI/VesperUIV2/1e0cc7e0/dist/Vesper.luau"
		local chunk, reason = loadstring(game:HttpGet(url))
		assert(chunk, reason)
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

return function(VesperUI)
	local window = VesperUI:CreateWindow({
		Name = "VesperHub", Subtitle = "Eleons • Offline preview",
		Theme = "Eclipse", Size = Vector2.new(860, 620), Resizable = true,
	})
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
	refresh()
	tab:Select()
	return window
end

		end
		return loadPreview()(ui)
	end
	local ok, window = pcall(preview)
	if ok then return window end
	warn("[VesperHub] Eleons preview failed to open. " .. tostring(window))
	return
end

local CHOP_TREE_PLACE_ID = 86473586185495
local CHOP_TREE_UNIVERSE_ID = 10774649708

local FORGE_PLACES = {
	[76558904092080] = true, -- Stonewake's Cross (World 1)
	[129009554587176] = true, -- Forgotten Kingdom (World 2)
	[131884594917121] = true, -- Frostspire Expanse (World 3)
	[74414241680540] = true, -- Crimson Sakura Isle (World 4)
	[84980181568016] = true, -- Eclipse Temple / Tower / Abyss / Workshop
}

local function runLocal(path)
	if type(isfile) == "function" and type(readfile) == "function" and isfile(path) then
		local chunk, err = loadstring(readfile(path))
		assert(chunk, err)
		return chunk()
	end
	return nil, "File not found: " .. tostring(path)
end

if game.PlaceId == CHOP_TREE_PLACE_ID or game.GameId == CHOP_TREE_UNIVERSE_ID then
	local ok, err = pcall(function()
		local res, reason = runLocal("vesper-chop-tree.min.luau")
		if reason then
			res, reason = runLocal("vesper-chop-tree.luau")
		end
		if reason then error(reason) end
	end)
	if not ok then
		warn("[VesperHub] Failed to load Chop a Tree & Grow an Egg: " .. tostring(err))
	end
elseif FORGE_PLACES[game.PlaceId] or game.GameId == 7671049560 then
	local ok, err = pcall(function()
		assert(loadstring(game:HttpGet("https://raw.githubusercontent.com/VesperUI/VesperHub/refs/heads/main/loader.luau", true)))()
	end)
	if not ok then
		warn("[VesperHub] Failed to load The Forge: " .. tostring(err))
	end
else
	warn("[VesperHub] Unsupported PlaceId: " .. tostring(game.PlaceId))
end
