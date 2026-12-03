local Players = game:GetService("Players")

-- Only these players have admin access, by UserId (Tuning.AdminIds), which
-- stays the same when a player changes their name. :promote adds to it for
-- this server only.
local ADMINS = {}
for _, id in require(game:GetService("ReplicatedStorage").Tuning).AdminIds do
	ADMINS[id] = true
end

local PREFIX = ":"

-- Helper: find a player by partial name match (case-insensitive)
local function findPlayer(query)
	query = string.lower(query)
	for _, player in Players:GetPlayers() do
		if string.lower(player.Name):sub(1, #query) == query then
			return player
		end
	end
	return nil
end

-- The player a command names. On the admin's own server, by partial name.
-- On another server (a broadcast, with no adminPlayer), only "#<UserId>",
-- which the admin's server looked up (broadcastArgs).
local function findTarget(adminPlayer, query)
	if adminPlayer then
		return findPlayer(query)
	end
	local userId = tonumber(string.match(query, "^#(%d+)$"))
	return if userId then Players:GetPlayerByUserId(userId) else nil
end

local Lighting = game:GetService("Lighting")
local MessagingService = game:GetService("MessagingService")
local TextService = game:GetService("TextService")
local TELEMETRY_TOPIC = "AdminCommands_Global"

-- Commands that should be broadcast to all servers
local GLOBAL_COMMANDS = {
	weather = true,
	time = true,
	kick = true,
	global = true,
	money = true,
	bones = true,
	dino = true,
}

-- Weather presets
local WEATHER_PRESETS = {
	clear = {
		FogEnd = 100000,
		Brightness = 3,
		Ambient = Color3.fromRGB(128, 128, 128),
		OutdoorAmbient = Color3.fromRGB(128, 128, 128),
		ClockTime = 14,
	},
	sunny = {
		FogEnd = 100000,
		Brightness = 4,
		Ambient = Color3.fromRGB(170, 170, 170),
		OutdoorAmbient = Color3.fromRGB(170, 170, 170),
		ClockTime = 12,
	},
	rain = {
		FogEnd = 400,
		FogColor = Color3.fromRGB(50, 50, 60),
		Brightness = 0.8,
		Ambient = Color3.fromRGB(40, 40, 50),
		OutdoorAmbient = Color3.fromRGB(40, 40, 50),
		ClockTime = 7,
	},
	storm = {
		FogEnd = 300,
		FogColor = Color3.fromRGB(60, 60, 70),
		Brightness = 0.8,
		Ambient = Color3.fromRGB(50, 50, 60),
		OutdoorAmbient = Color3.fromRGB(50, 50, 60),
		ClockTime = 8,
	},
	snow = {
		FogEnd = 400,
		FogColor = Color3.fromRGB(200, 200, 210),
		Brightness = 2.5,
		Ambient = Color3.fromRGB(150, 150, 160),
		OutdoorAmbient = Color3.fromRGB(150, 150, 160),
		ClockTime = 11,
	},
	cloudy = {
		FogEnd = 3000,
		FogColor = Color3.fromRGB(170, 170, 180),
		Brightness = 2,
		Ambient = Color3.fromRGB(120, 120, 130),
		OutdoorAmbient = Color3.fromRGB(120, 120, 130),
		ClockTime = 12,
	},
	fog = {
		FogEnd = 80,
		FogColor = Color3.fromRGB(180, 180, 180),
		Brightness = 2,
		Ambient = Color3.fromRGB(120, 120, 120),
		OutdoorAmbient = Color3.fromRGB(120, 120, 120),
		ClockTime = 9,
	},
	night = {
		FogEnd = 800,
		Brightness = 1,
		Ambient = Color3.fromRGB(40, 40, 50),
		OutdoorAmbient = Color3.fromRGB(40, 40, 50),
		ClockTime = 0,
	},
	coinrain = {
		FogEnd = 2000,
		FogColor = Color3.fromRGB(255, 220, 150),
		Brightness = 2.5,
		Ambient = Color3.fromRGB(180, 160, 100),
		OutdoorAmbient = Color3.fromRGB(180, 160, 100),
		ClockTime = 14,
	},
	bonerain = {
		FogEnd = 1500,
		FogColor = Color3.fromRGB(200, 190, 160),
		Brightness = 2,
		Ambient = Color3.fromRGB(140, 130, 110),
		OutdoorAmbient = Color3.fromRGB(140, 130, 110),
		ClockTime = 11,
	},
}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Garage = require(game:GetService("ServerScriptService").Garage)
local Economy = require(ReplicatedStorage.Economy)
local Tuning = require(ReplicatedStorage.Tuning)
local adminCommandEvent = ReplicatedStorage:WaitForChild("AdminCommandEvent")
local adminFeedbackEvent = ReplicatedStorage:WaitForChild("AdminFeedbackEvent")
local weatherUpdateEvent = ReplicatedStorage:WaitForChild("WeatherUpdateEvent")
local commandListEvent = ReplicatedStorage:WaitForChild("CommandListEvent")
local weatherGripValue = ReplicatedStorage:WaitForChild("WeatherGripValue")

-- Grip multipliers per weather (1.0 = normal, lower = more slippery)
local WEATHER_GRIP = {
	clear = 1.0,
	sunny = 1.0,
	rain = 0.55,
	storm = 0.4,
	snow = 0.3,
	cloudy = 0.9,
	fog = 0.85,
	night = 1.0,
	coinrain = 1.0,
	bonerain = 1.0,
}
local ServerScriptService = game:GetService("ServerScriptService")
local boneRainToggle = ServerScriptService:FindFirstChild("BoneRainToggle")

-- Track active weathers as an ordered list (multiple can be active at once)
local activeWeathers = {"clear"}

-- Re-apply all active weather presets to Lighting (in order, later ones override)
local function applyWeathers()
	-- Reset Lighting to defaults first
	Lighting.FogEnd = 100000
	Lighting.Brightness = 3
	Lighting.Ambient = Color3.fromRGB(128, 128, 128)
	Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
	Lighting.ClockTime = 14
	Lighting.FogColor = Color3.fromRGB(192, 192, 192)
	for _, weatherName in ipairs(activeWeathers) do
		local preset = WEATHER_PRESETS[weatherName]
		if preset then
			for prop, value in pairs(preset) do
				Lighting[prop] = value
			end
		end
	end
	-- Set the grip multiplier to the lowest (most slippery) active weather
	local minGrip = 1.0
	for _, weatherName in ipairs(activeWeathers) do
		local g = WEATHER_GRIP[weatherName]
		if g and g < minGrip then
			minGrip = g
		end
	end
	weatherGripValue.Value = minGrip
end

-- Send the current active weathers to a specific player (or all players if nil)
local function notifyWeather(player)
	if player then
		weatherUpdateEvent:FireClient(player, activeWeathers)
	else
		for _, p in Players:GetPlayers() do
			weatherUpdateEvent:FireClient(p, activeWeathers)
		end
	end
end

-- ===== COIN RAIN (admin-only special weather) =====
local COIN_VALUE = 100
local COIN_GROUND_LIFETIME = 20
local COIN_SPAWN_INTERVAL = 0.5
local COINS_PER_SPAWN = 3
local COIN_SPAWN_RADIUS = 200
local COIN_SPAWN_HEIGHT = 300

local coinRainActive = false
local coinFolder = nil

local function createCoin(position)
	local coin = Instance.new("Part")
	coin.Name = "Coin"
	coin.Shape = Enum.PartType.Cylinder
	coin.Size = Vector3.new(0.4, 2.2, 2.2)
	coin.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	coin.Color = Color3.fromRGB(255, 200, 0)
	coin.Material = Enum.Material.Metal
	coin.CanCollide = true
	coin.Anchored = false
	coin.Parent = coinFolder

	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 200, 0)
	light.Range = 12
	light.Brightness = 2
	light.Parent = coin

	local collected = false
	local destroyed = false

	local function cleanup()
		if destroyed then return end
		destroyed = true
		if coin and coin.Parent then
			coin:Destroy()
		end
	end

	coin.Touched:Connect(function(otherPart)
		if collected then return end
		local character = otherPart.Parent
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			collected = true
			local player = Players:GetPlayerFromCharacter(character)
			if player then
				local currentCash = player:GetAttribute("Cash") or 0
				player:SetAttribute("Cash", currentCash + COIN_VALUE)
			end
			cleanup()
		end
	end)

	-- Wait for the coin to land on the ground, then start the ground lifetime timer
	task.spawn(function()
		-- Wait until the coin has settled (low vertical velocity for a few frames)
		local landed = false
		local lowVelocityFrames = 0
		while not landed and not collected and coin and coin.Parent do
			task.wait(0.1)
			if coin.AssemblyLinearVelocity.Magnitude < 2 then
				lowVelocityFrames += 1
				if lowVelocityFrames >= 3 then
					landed = true
				end
			else
				lowVelocityFrames = 0
			end
		end
		-- Coin has landed; anchor it in place and start the ground lifetime countdown
		if coin and coin.Parent and not collected then
			coin.Anchored = true
			task.delay(COIN_GROUND_LIFETIME, cleanup)
		end
	end)
end

local function startCoinRain()
	if coinRainActive then return end
	coinRainActive = true

	coinFolder = Instance.new("Folder")
	coinFolder.Name = "CoinRain"
	coinFolder.Parent = workspace

	task.spawn(function()
		while coinRainActive do
			task.wait(COIN_SPAWN_INTERVAL)
			for _ = 1, COINS_PER_SPAWN do
				local x = math.random(-COIN_SPAWN_RADIUS, COIN_SPAWN_RADIUS)
				local z = math.random(-COIN_SPAWN_RADIUS, COIN_SPAWN_RADIUS)
				createCoin(Vector3.new(x, COIN_SPAWN_HEIGHT, z))
			end
		end
	end)
end

local function stopCoinRain()
	coinRainActive = false
	if coinFolder then
		coinFolder:Destroy()
		coinFolder = nil
	end
end

-- ===== COMMAND INFO TABLE (single source of truth for the command list GUI) =====
-- When you add a new command, also add an entry here so it shows up in the :cmd GUI.
-- Fields: name (string), description (string), usage (string)
local COMMAND_INFO = {
	{ name = "kick",      desc = "Kick a player from all servers",                    usage = ":kick <player> [reason]", optionsType = "player" },
	{ name = "money",      desc = "Give cash (or take it with a negative amount)",       usage = ":money <username|all> <amount>", optionsType = "player_amount" },
	{ name = "bones",      desc = "Give bones to yourself, a player, or everyone",         usage = ":bones [amount] or :bones <username|all> <amount>", optionsType = "player_amount" },
	{ name = "weather",    desc = "Toggle weather on/off (multiple can stack)",         usage = ":weather <type>",               optionsType = "weather" },
	{ name = "time",       desc = "Set the time of day everywhere",                      usage = ":time <0-24>",                  optionsType = "time" },
	{ name = "global",     desc = "Send a global message to all servers",               usage = ":global <text>",                optionsType = "text" },
	{ name = "frog",       desc = "Give a player the Frog Car (it can jump!)",            usage = ":frog <playerName>",            optionsType = "player" },
	{ name = "helicar",    desc = "Turn the HeliCar look on or off for you or a player", usage = ":helicar [playerName]",         optionsType = "player" },
	{ name = "planecar",   desc = "Turn the PlaneCar on or off for you or a player",    usage = ":planecar [playerName]",        optionsType = "player" },
	{ name = "axolotl",    desc = "Turn the Axolotl Throttle on or off for you or a player", usage = ":axolotl [playerName]",  optionsType = "player" },
	{ name = "raptor",     desc = "Turn the mesh Velociraptor on or off for you or a player", usage = ":raptor [playerName]",  optionsType = "player" },
	{ name = "givecar",    desc = "Add a ladder car (or all dino cars) to a garage, saved", usage = ":givecar <car|dinos> [playerName]", optionsType = "car" },
	{ name = "givelimited", desc = "Give a limited (or all of them), saved",            usage = ":givelimited <item|all> [playerName]", optionsType = "text" },
	{ name = "daily",      desc = "Open the next daily reward now, or start a player's calendar over", usage = ":daily <next|reset> [playerName]", optionsType = "text" },
	{ name = "obby",       desc = "Go to any obby pad, from anywhere (pays nothing)",   usage = ":obby <pad|start> [playerName]", optionsType = "obby" },
	{ name = "promote",    desc = "Make a player an admin (gives them the command bar)", usage = ":promote <playerName>",         optionsType = "player" },
	{ name = "admin",      desc = "Show the text-based admin help list",                usage = ":admin abuse",                 optionsType = "none" },
	{ name = "cmd",        desc = "Open this clickable command list GUI",               usage = ":cmd",                          optionsType = "none" },
	{ name = "dino",       desc = "Toggle Dino Valley on/off",                        usage = ":dino",                         optionsType = "none" },
	{ name = "event",      desc = "Start a timed event now in this server, or stop it", usage = ":event <mega|bonerain|stop>",   optionsType = "text" },
	{ name = "tornado",    desc = "Drop a tornado at your car, in this server",          usage = ":tornado",                      optionsType = "none" },
	{ name = "fresh",      desc = "Studio only: play as a brand new player, or put your old save back", usage = ":fresh [back]", optionsType = "text" },
}

-- What :fresh says when PlayerData.studioFresh refuses.
local FRESH_PROBLEMS = {
	NotStudio = ":fresh only works in Studio.",
	NotLoaded = "Your data hasn't loaded yet.",
	NotSaving = "Studio can't reach the DataStore (turn on API access), so there's no save to swap.",
	NoBackup = "There's no old save to put back.",
	SaveFailed = "Couldn't save. Nothing was changed for good; try again.",
}

-- Dino Valley's park folder, kept by the :dino command so the park can be
-- brought back after it is put away.
local dinoPark: Instance? = nil

-- Commands table: each command takes (adminPlayer, argsString)
local COMMANDS = {
	kick = function(adminPlayer, args)
		local targetName = string.match(args, "%S+")
		if not targetName then
			return "Usage: :kick <playerName>"
		end

		local target = findTarget(adminPlayer, targetName)
		if not target then
			-- Player not on this server; the MessagingService broadcast will kick them on their server
			return "Kick command broadcast to all servers for: " .. targetName
		end

		if ADMINS[target.UserId] then
			return "You cannot kick another admin."
		end

		local reason = string.match(args, "%S+%s+(.+)") or "Kicked by an admin."
		target:Kick(reason)
		return "Kicked " .. target.Name .. "."
	end,

		money = function(adminPlayer, args)
		local targetName, amountStr = string.match(args, "(%S+)%s+(%S+)")
		if not targetName or not amountStr then
			return "Usage: :money <username|all> <amount>"
		end

		local amount = tonumber(amountStr)
		if not amount or amount == 0 then
			return "Invalid amount. Use a number, negative to take cash away."
		end

		if string.lower(targetName) == "all" then
			for _, p in Players:GetPlayers() do
				if amount > 0 then
					Garage.pay(p, amount, "Admin")
				else
					Garage.take(p, -amount)
				end
			end
			if amount > 0 then
				return "Gave " .. amount .. " cash to all players."
			end
			return "Took up to " .. -amount .. " cash from all players."
		end

		local target = findTarget(adminPlayer, targetName)
		if not target then
			return "Player not found: " .. targetName
		end

		if amount > 0 then
			Garage.pay(target, amount, "Admin")
			return "Gave " .. amount .. " cash to " .. target.Name .. "."
		end
		local taken = Garage.take(target, -amount)
		return "Took " .. taken .. " cash from " .. target.Name .. "."
	end,

	bones = function(adminPlayer, args)
		local DEFAULT_BONES = 100

		-- Parse: ":bones" (self, default), ":bones <amount>" (self),
		-- or ":bones <username|all> <amount>"
		local targetName, amountStr
		local firstWord = string.match(args, "(%S+)")
		if not firstWord then
			-- No arguments: give the admin the default amount
			targetName = adminPlayer and adminPlayer.Name or nil
			amountStr = tostring(DEFAULT_BONES)
		elseif tonumber(firstWord) then
			-- Just a number: give the admin that amount
			targetName = adminPlayer and adminPlayer.Name or nil
			amountStr = firstWord
		else
			targetName, amountStr = string.match(args, "(%S+)%s+(%S+)")
		end

		if not targetName or not amountStr then
			return "Usage: :bones [amount] or :bones <username|all> <amount>"
		end

		if not adminPlayer then
			return "No target player specified."
		end

		local amount = tonumber(amountStr)
		if not amount or amount <= 0 then
			return "Invalid amount. Use a positive number."
		end

		if string.lower(targetName) == "all" then
			for _, p in Players:GetPlayers() do
				Garage.giveBones(p, amount, "Admin")
			end
			return "Gave " .. amount .. " bones to all players."
		end

		local target = findPlayer(targetName)
		if not target then
			return "Player not found: " .. targetName
		end

		Garage.giveBones(target, amount, "Admin")
		return "Gave " .. amount .. " bones to " .. target.Name .. "."
	end,

	weather = function(adminPlayer, args)
		local weatherName = string.match(args, "%S+")
		if not weatherName then
			return "Usage: :weather <clear|sunny|rain|storm|snow|cloudy|fog|night|coinrain|bonerain> (toggle on/off, multiple can stack)"
		end

		weatherName = string.lower(weatherName)
		local preset = WEATHER_PRESETS[weatherName]
		if not preset then
			return "Unknown weather: '" .. weatherName .. "'. Available: clear, sunny, rain, storm, snow, cloudy, fog, night, coinrain, bonerain"
		end

		-- "clear" resets everything to just clear weather
		if weatherName == "clear" then
			activeWeathers = {"clear"}
			stopCoinRain()
			if boneRainToggle then boneRainToggle:Fire(false) end
			applyWeathers()
			notifyWeather()
			return "Weather cleared."
		end

		-- Remove "clear" from the list since a real weather is being toggled
		for i = #activeWeathers, 1, -1 do
			if activeWeathers[i] == "clear" then
				table.remove(activeWeathers, i)
			end
		end

		-- Toggle: if already active, remove it; otherwise add it
		local found = false
		for i, w in ipairs(activeWeathers) do
			if w == weatherName then
				table.remove(activeWeathers, i)
				found = true
				break
			end
		end

		if not found then
			table.insert(activeWeathers, weatherName)
		end

		-- If no weathers active, default back to clear
		if #activeWeathers == 0 then
			activeWeathers = {"clear"}
		end

		-- Handle special admin-only weathers
		if weatherName == "coinrain" then
			if found then
				stopCoinRain()
			else
				startCoinRain()
			end
		elseif weatherName == "bonerain" then
			if boneRainToggle then
				boneRainToggle:Fire(not found)
			end
		end

		applyWeathers()
		notifyWeather()

		if found then
			return "Weather removed: " .. weatherName .. ". Active: " .. table.concat(activeWeathers, ", ")
		else
			return "Weather added: " .. weatherName .. ". Active: " .. table.concat(activeWeathers, ", ")
		end
	end,

	time = function(adminPlayer, args)
		local timeVal = string.match(args, "%S+")
		if not timeVal then
			return "Usage: :time <0-24>"
		end

		local num = tonumber(timeVal)
		if not num or num < 0 or num > 24 then
			return "Invalid time. Use a number between 0 and 24."
		end

		Lighting.ClockTime = num
		return "Time set to: " .. num
	end,

	global = function(adminPlayer, args)
		local messageText = string.match(args, "%s*(.+)")
		if not messageText or messageText == "" then
			return "Usage: :global <text>"
		end

		-- Other servers get the filtered text in the broadcast instead (see the
		-- MessagingService handler), so this runs only for the sender.
		if not adminPlayer then
			return nil
		end

		-- Everyone sees this text, so it goes through Roblox's filter for all
		-- ages first. The filter needs the sender on this server, so it runs
		-- here, and only the filtered text is sent on. If it fails, nothing is
		-- shown; the filter retries on its own.
		local filtered, filteredText = pcall(function()
			local result =
				TextService:FilterStringAsync(messageText, adminPlayer.UserId, Enum.TextFilterContext.PublicChat)
			return result:GetNonChatStringForBroadcastAsync()
		end)
		if not filtered or typeof(filteredText) ~= "string" or filteredText == "" then
			warn("AdminCommands: couldn't filter a :global message: " .. tostring(filteredText))
			return "Couldn't filter that message, nothing was sent."
		end

		local senderName = adminPlayer.Name
		return "[Global] " .. senderName .. ": " .. filteredText, senderName, filteredText
	end,

	frog = function(adminPlayer, args)
		local targetName = string.match(args, "%S+")
		if not targetName then
			return "Usage: :frog <playerName>"
		end

		local target = findPlayer(targetName)
		if not target then
			return "Player not found: " .. targetName
		end

		local ServerStorage = game:GetService("ServerStorage")
		local giveFrogCar = ServerStorage:FindFirstChild("GiveFrogCar")
		if giveFrogCar and giveFrogCar:IsA("BindableEvent") then
			giveFrogCar:Fire(target)
		end
		-- Persist Frog Car ownership so it shows as OWNED in the Limiteds tab.
		Garage.giveLimited(target, "FrogCar")
		return "Gave a Frog Car to " .. target.Name .. "!"
	end,

	helicar = function(adminPlayer, args)
		local targetName = string.match(args, "%S+")
		local target = if targetName then findPlayer(targetName) else adminPlayer
		if not target then
			return if targetName then "Player not found: " .. targetName else "Usage: :helicar [playerName]"
		end

		local toggleHeliCar = game:GetService("ServerStorage"):FindFirstChild("ToggleHeliCar")
		if not (toggleHeliCar and toggleHeliCar:IsA("BindableEvent")) then
			return "HeliCar isn't available"
		end
		local turningOn = target:GetAttribute("HeliCarEquipped") ~= true
		toggleHeliCar:Fire(target)
		return if turningOn then target.Name .. " is driving the HeliCar!" else target.Name .. " is back in their own car."
	end,

	planecar = function(adminPlayer, args)
		local targetName = string.match(args, "%S+")
		local target = if targetName then findPlayer(targetName) else adminPlayer
		if not target then
			return if targetName then "Player not found: " .. targetName else "Usage: :planecar [playerName]"
		end

		local togglePlaneCar = game:GetService("ServerStorage"):FindFirstChild("TogglePlaneCar")
		if not (togglePlaneCar and togglePlaneCar:IsA("BindableEvent")) then
			return "PlaneCar isn't available"
		end
		local turningOn = target:GetAttribute("PlaneCarEquipped") ~= true
		togglePlaneCar:Fire(target)
		return if turningOn then target.Name .. " is driving the PlaneCar!" else target.Name .. " is back in their own car."
	end,

	axolotl = function(adminPlayer, args)
		local targetName = string.match(args, "%S+")
		local target = if targetName then findPlayer(targetName) else adminPlayer
		if not target then
			return if targetName then "Player not found: " .. targetName else "Usage: :axolotl [playerName]"
		end

		local toggleAxolotl = game:GetService("ServerStorage"):FindFirstChild("ToggleAxolotl")
		if not (toggleAxolotl and toggleAxolotl:IsA("BindableEvent")) then
			return "Axolotl Throttle isn't available"
		end
		local turningOn = target:GetAttribute("AxolotlEquipped") ~= true
		toggleAxolotl:Fire(target)
		return if turningOn then target.Name .. " is driving the Axolotl Throttle!" else target.Name .. " is back in their own car."
	end,

	raptor = function(adminPlayer, args)
		local targetName = string.match(args, "%S+")
		local target = if targetName then findPlayer(targetName) else adminPlayer
		if not target then
			return if targetName then "Player not found: " .. targetName else "Usage: :raptor [playerName]"
		end

		local toggleVelociraptor = game:GetService("ServerStorage"):FindFirstChild("ToggleVelociraptor")
		if not (toggleVelociraptor and toggleVelociraptor:IsA("BindableEvent")) then
			return "Velociraptor isn't available"
		end
		local turningOn = target:GetAttribute("VelociraptorEquipped") ~= true
		toggleVelociraptor:Fire(target)
		return if turningOn then target.Name .. " is driving the Velociraptor!" else target.Name .. " is back in their own car."
	end,

	-- Adds ladder cars to a player's saved garage for free (Garage.giveCar),
	-- by Id or Name (Economy.matchCars), or every dino car for "dinos".
	givecar = function(adminPlayer, args)
		local carIds = {}
		for _, car in Tuning.Ladder do
			table.insert(carIds, car.Id)
		end
		local carList = "Cars: " .. table.concat(carIds, ", ") .. ", dinos"
		local word, targetName = string.match(args, "^%s*(%S+)%s*(%S*)")
		if not word then
			return "Usage: :givecar <car|dinos> [playerName]. " .. carList
		end
		local target = if targetName ~= "" then findPlayer(targetName) else adminPlayer
		if not target then
			return if targetName ~= ""
				then "Player not found: " .. targetName
				else "Usage: :givecar <car|dinos> [playerName]"
		end
		local cars = Economy.matchCars(Tuning.Ladder, word)
		if #cars == 0 then
			return "No car called " .. word .. ". " .. carList
		end
		local function owns(id)
			return table.find(string.split(target:GetAttribute("CarsOwned") or "", ","), id) ~= nil
		end
		local given, had = {}, {}
		for _, car in cars do
			if owns(car.Id) then
				table.insert(had, car.Name)
			else
				Garage.giveCar(target, car.Id)
				if owns(car.Id) then
					table.insert(given, car.Name)
				end
			end
		end
		if #given == 0 and #had == 0 then
			return target.Name .. "'s data isn't loaded yet, try again"
		end
		local reply = if #given > 0
			then "Gave " .. target.Name .. ": " .. table.concat(given, ", ")
			else "Nothing new for " .. target.Name
		if #had > 0 then
			reply ..= ". Already owned: " .. table.concat(had, ", ")
		end
		return reply
	end,

	-- Gives limiteds for free (Garage.giveLimited), saved, by Id or Name
	-- (Economy.matchLimiteds), or every limited for "all".
	givelimited = function(adminPlayer, args)
		local word, targetName = string.match(args, "^%s*(%S+)%s*(%S*)")
		if not word then
			return "Usage: :givelimited <item|all> [playerName]"
		end
		local target = if targetName ~= "" then findPlayer(targetName) else adminPlayer
		if not target then
			return if targetName ~= ""
				then "Player not found: " .. targetName
				else "Usage: :givelimited <item|all> [playerName]"
		end
		local items = Economy.matchLimiteds(Tuning.Limiteds, word)
		if #items == 0 then
			return "No limited called " .. word
		end
		local function owns(id)
			return table.find(string.split(target:GetAttribute("LimitedsOwned") or "", ","), id) ~= nil
		end
		local given, had = {}, {}
		for _, item in items do
			if owns(item.Id) then
				table.insert(had, item.Name)
			else
				Garage.giveLimited(target, item.Id)
				if owns(item.Id) then
					table.insert(given, item.Name)
				end
			end
		end
		if #given == 0 and #had == 0 then
			return target.Name .. "'s data isn't loaded yet, try again"
		end
		local reply = if #given > 0
			then "Gave " .. target.Name .. ": " .. table.concat(given, ", ")
			else "Nothing new for " .. target.Name
		if #had > 0 then
			reply ..= ". Already owned: " .. table.concat(had, ", ")
		end
		return reply
	end,

	-- Puts a car on an obby pad from anywhere, as if every pad up to it had
	-- been reached, paying nothing (ObbyService.skipTo). Pads go by the number
	-- painted on them, 0 for START.
	obby = function(adminPlayer, args)
		local padText, targetName = string.match(args, "(%S+)%s*(%S*)")
		local checkpoint = tonumber(padText)
		if string.lower(padText or "") == "start" then
			checkpoint = 0
		end
		if not checkpoint then
			return "Usage: :obby <pad|start> [playerName]"
		end
		local target = if targetName and targetName ~= "" then findPlayer(targetName) else adminPlayer
		if not target then
			return "Player not found: " .. targetName
		end

		local ServerScriptService = game:GetService("ServerScriptService")
		local ObbyService = require(ServerScriptService.ObbyService)
		local arrival = ObbyService.skipTo(target, checkpoint)
		if not arrival then
			return "There's no obby pad " .. padText
		end
		local movePlayerCar = game:GetService("ServerStorage"):FindFirstChild("MovePlayerCar")
		local moved = movePlayerCar and movePlayerCar:IsA("BindableFunction") and movePlayerCar:Invoke(target, arrival, false)
		if not moved and target.Character then
			target.Character:PivotTo(arrival + Vector3.new(0, 3, 0))
		end
		local where = if checkpoint == 0 then "the obby start" else "obby pad " .. checkpoint
		return target.Name .. " is on " .. where .. "."
	end,

	-- Moves a player's daily reward calendar along for testing: next opens the
	-- next day's claim now, reset starts them over as if they never claimed.
	daily = function(adminPlayer, args)
		local action, targetName = string.match(args, "(%S+)%s*(%S*)")
		action = string.lower(action or "")
		if action ~= "next" and action ~= "reset" then
			return "Usage: :daily <next|reset> [playerName]"
		end
		local target = if targetName and targetName ~= "" then findPlayer(targetName) else adminPlayer
		if not target then
			return "Player not found: " .. targetName
		end

		local DailyRewards = require(game:GetService("ServerScriptService").DailyRewards)
		local done = if action == "next" then DailyRewards.skipDay(target) else DailyRewards.reset(target)
		if not done then
			return target.Name .. "'s data hasn't loaded yet."
		end
		if action == "next" then
			return target.Name .. " can claim the next daily reward now."
		end
		return target.Name .. "'s daily reward starts over at day 1."
	end,

	promote = function(adminPlayer, args)
		local targetName = string.match(args, "%S+")
		if not targetName then
			return "Usage: :promote <playerName>"
		end

		local target = findPlayer(targetName)
		if not target then
			return "Player not found: " .. targetName
		end

		if ADMINS[target.UserId] then
			return target.Name .. " is already an admin."
		end

		ADMINS[target.UserId] = true
		-- Notify the promoted player's client to activate the admin command bar
		adminFeedbackEvent:FireClient(target, "__PROMOTED__")
		return target.Name .. " has been promoted to admin."
	end,

	dino = function(adminPlayer, args)
		local parks = workspace:FindFirstChild("Parks")
		if not dinoPark and parks then
			dinoPark = parks:FindFirstChild("Dino")
		end
		if not dinoPark or not parks then
			return "Dino Valley not found."
		end
		local enabledValue = ReplicatedStorage:FindFirstChild("DinoValleyEnabled")
		if dinoPark.Parent == parks then
			dinoPark.Parent = nil
			if enabledValue then
				enabledValue.Value = false
			end
			return "Dino Valley disabled."
		end
		dinoPark.Parent = parks
		if enabledValue then
			enabledValue.Value = true
		end
		return "Dino Valley enabled."
	end,

	-- Starts a timed event (EventService) in this server for one event's
	-- length, or stops the one on now.
	event = function(adminPlayer, args)
		local forceEvent = game:GetService("ServerStorage"):FindFirstChild("ForceEvent")
		if not (forceEvent and forceEvent:IsA("BindableEvent")) then
			return "Timed events aren't running."
		end
		local which = string.lower(string.match(args, "%S+") or "")
		if which == "stop" then
			forceEvent:Fire(nil)
			return "Stopped the timed event in this server."
		end
		for _, name in Tuning.TimedEvents.Rotation do
			if string.lower(name) == which then
				forceEvent:Fire(name)
				return `Started {Tuning.TimedEvents.Titles[name]} in this server.`
			end
		end
		return "Usage: :event <mega|bonerain|stop>"
	end,

	-- Drops an extra tornado (TornadoService) at the admin's car.
	tornado = function(adminPlayer, _args)
		local tornadoHere = game:GetService("ServerStorage"):FindFirstChild("TornadoHere")
		if not (tornadoHere and tornadoHere:IsA("BindableEvent")) then
			return "Tornados aren't running."
		end
		tornadoHere:Fire(adminPlayer)
		return "Tornado touching down on you. Stay put to get caught."
	end,

	-- Studio only: sets the admin's own Studio save aside and starts them over
	-- as a brand new player, for testing the tutorial and first upgrades, or
	-- puts the old save back with :fresh back. Studio saves never touch live
	-- ones. The admin is kicked so the next Play loads it everywhere.
	fresh = function(adminPlayer, args)
		local word = string.lower(string.match(args, "%S+") or "")
		if word ~= "" and word ~= "back" then
			return "Usage: :fresh [back]"
		end
		local back = word == "back"
		local PlayerData = require(game:GetService("ServerScriptService").PlayerData)
		local ok, reason = PlayerData.studioFresh(adminPlayer, back)
		if not ok then
			return FRESH_PROBLEMS[reason] or ("Couldn't do that: " .. tostring(reason))
		end
		local done = if back
			then "Your old Studio save is back."
			else "You're a brand new player. Your old Studio save is kept; :fresh back restores it."
		task.delay(2, function()
			if adminPlayer.Parent then
				adminPlayer:Kick(done .. " Stop and press Play again.")
			end
		end)
		return done .. " Stop and press Play again to load it."
	end,

	cmd = function(adminPlayer, args)
		-- Send the live command list to the admin's client
		commandListEvent:FireClient(adminPlayer, COMMAND_INFO)
		return nil -- no text feedback; the GUI replaces it
	end,

	admin = function(adminPlayer, args)
		local subCmd = string.match(args, "%S+")
		if subCmd and string.lower(subCmd) == "abuse" then
			return [[
--- ADMIN COMMAND LIST ---
(Global - affects ALL servers)
:kick <player> [reason] - Kick a player from all servers
:weather <type> - Toggle weather on/off (clear, sunny, rain, storm, snow, cloudy, fog, night, coinrain, bonerain). Multiple can stack!
  rain - Dark sky, rain particles, slippery roads (55% grip)
  storm - Rain + physical lightning bolts strike the world! Very slippery (40% grip)
  snow - Snow particles, icy roads (30% grip)
  coinrain - Coins fall from the sky! Walk over them to collect $100 each (admin-only)
  bonerain - Dino bones fall from the sky! Collect them to trade at the Bone Trader (admin-only)
:time <0-24> - Set the time of day everywhere
:money <username|all> <amount> - Give cash to a specific player or everyone; a negative amount takes it away
:bones [amount] - Give yourself bones (default 100)
:bones <username|all> <amount> - Give bones to a specific player or everyone
:frog <playerName> - Give a player the Frog Car (it can jump!)
:givelimited <item|all> [playerName] - Give a limited (crown, goldrims, neonglow, galaxytrail, frogcar) or all of them, saved
:obby <pad|start> [playerName] - Go to any obby pad from anywhere, as if reached (pays nothing)
:dino - Toggle Dino Valley on/off (removes and restores the whole park)
:event <mega|bonerain|stop> - Start a timed event now in this server, or stop it
:tornado - Drop a tornado at your car, in this server
:fresh [back] - Studio only: play as a brand new player, or put your old save back
:promote <playerName> - Make a player an admin (gives them the admin command bar)
:global <text> - Send a global message to all servers
:cmd - Show the interactive command list
:admin abuse - Show this help list
--------------------------]]
		end
		return "Usage: :admin abuse - shows the list of admin commands"
	end,
}

-- (ReplicatedStorage events, activeWeathers, applyWeathers, and notifyWeather
--  are declared above, before the COMMANDS table)

-- Commands that name one player. Other servers find their target only by
-- UserId (findTarget), so a partial name never picks a stranger there.
local TARGETED = { kick = true, money = true }

-- The args to send other servers for this command, or nil to send nothing,
-- and a line for the admin in place of the command's own when the target
-- isn't on this server. A target found here was already handled here. One
-- elsewhere must be named by full username, which is looked up to a UserId.
local function broadcastArgs(commandName, args)
	if not TARGETED[commandName] then
		return args, nil
	end
	local name, rest = string.match(args, "^(%S+)%s*(.*)$")
	if not name or string.lower(name) == "all" then
		return args, nil
	end
	if findPlayer(name) then
		return nil, nil
	end
	local ok, userId = pcall(Players.GetUserIdFromNameAsync, Players, name)
	if not ok or not userId then
		return nil, "No player named " .. name .. ". For other servers, use their full username."
	end
	local sent = "#" .. userId .. (if rest ~= "" then " " .. rest else "")
	return sent, name .. " isn't on this server, so :" .. commandName .. " was sent to the other servers."
end

local function processCommand(player, message)
	-- Only admins can use commands
	if not ADMINS[player.UserId] then
		return
	end

	if string.sub(message, 1, #PREFIX) ~= PREFIX then
		return
	end

	local commandText = string.sub(message, #PREFIX + 1)
	local commandName, args = string.match(commandText, "(%S+)%s*(.*)")
	commandName = commandName and string.lower(commandName) or ""

	local commandFunc = COMMANDS[commandName]
	if commandFunc then
		-- Worked out before the command runs, since a kick removes its target.
		local sendArgs, sendNote = broadcastArgs(commandName, args or "")
		local result, senderName, actualMessage = commandFunc(player, args or "")
		if sendNote then
			result = sendNote
		end

		-- If this command should affect all servers, broadcast it via MessagingService
		-- A global message is sent only once it passed the filter (senderName is
		-- set then), and without its unfiltered args.
		local sendGlobal = commandName ~= "global" or senderName ~= nil
		if GLOBAL_COMMANDS[commandName] and sendGlobal and sendArgs then
			local broadcastData = {
				commandName = commandName,
				args = if commandName == "global" then "" else sendArgs,
			}
			-- For global messages, include the sender's name so other servers know who sent it
			if commandName == "global" then
				broadcastData.senderName = senderName
				broadcastData.messageText = actualMessage
			end
			local ok, err = pcall(MessagingService.PublishAsync, MessagingService, TELEMETRY_TOPIC, broadcastData)
			if not ok then
				warn("AdminCommands: could not send :" .. commandName .. " to other servers: " .. tostring(err))
			end
		end

		-- For global messages, fire to ALL players on this server (not just the admin)
		if commandName == "global" and result and string.sub(result, 1, 8) == "[Global]" then
			for _, p in Players:GetPlayers() do
				adminFeedbackEvent:FireClient(p, result)
			end
		else
			-- Send feedback to the admin via the feedback RemoteEvent
			adminFeedbackEvent:FireClient(player, result or "Command executed.")
		end
	end
end

-- Handle messages from other servers (received via MessagingService)
local subscribed, subscribeError = pcall(MessagingService.SubscribeAsync, MessagingService, TELEMETRY_TOPIC, function(message)
	local cmd = message.data
	if not cmd or not cmd.commandName then
		return
	end

	-- For global messages, fire the feedback event to all players on this server
	if cmd.commandName == "global" and cmd.messageText then
		local displayText = "[Global] " .. (cmd.senderName or "Admin") .. ": " .. cmd.messageText
		for _, p in Players:GetPlayers() do
			adminFeedbackEvent:FireClient(p, displayText)
		end
		return
	end

	local commandFunc = COMMANDS[cmd.commandName]
	if commandFunc then
		-- Execute the command on this server (no feedback needed, it's already shown on the originating server)
		commandFunc(nil, cmd.args or "")
		-- If weather changed, notify all players on this server
		if cmd.commandName == "weather" then
			notifyWeather()
		end
	end
end)
if not subscribed then
	warn("AdminCommands: cross-server commands are off on this server: " .. tostring(subscribeError))
end

-- Handle commands from the command bar GUI
adminCommandEvent.OnServerEvent:Connect(function(player, message)
	processCommand(player, message)
end)

-- Connect chat for all existing and future players (chat commands still work too)
local function onPlayerAdded(player)
	-- Tell the new player what the current weather is
	notifyWeather(player)

	player.Chatted:Connect(function(message)
		processCommand(player, message)
	end)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end

-- ===== NATURAL WEATHER CYCLE =====
-- These weathers can naturally occur every 5 minutes.
-- To add more weathers in the future, add their name to this list
-- and add a corresponding preset to WEATHER_PRESETS above.
local NATURAL_WEATHERS = {
	"sunny",
	"rain",
	"storm",
	"snow",
	"cloudy",
}

local WEATHER_INTERVAL = 300 -- 5 minutes in seconds

local lastNaturalWeather = nil

local function cycleWeather()
	-- Pick a random weather, avoiding repeating the same one twice in a row
	local available = {}
	for _, w in ipairs(NATURAL_WEATHERS) do
		if w ~= lastNaturalWeather then
			table.insert(available, w)
		end
	end

	local nextWeather = available[math.random(1, #available)]
	lastNaturalWeather = nextWeather

	stopCoinRain()
	if boneRainToggle then boneRainToggle:Fire(false) end
	activeWeathers = {nextWeather}
	applyWeathers()
	notifyWeather()
	print("[Weather] Natural weather changed to: " .. nextWeather)
end

-- Start the natural weather cycle
task.spawn(function()
	while true do
		task.wait(WEATHER_INTERVAL)
		cycleWeather()
	end
end)
