-- Glowfall Simulator — server.
-- Loop: walk through glowing orbs to collect shards -> sell at the Altar for
-- coins -> buy bigger bags, magnets and pets -> unlock new zones -> rebirth.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Server = ServerScriptService.Server
local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local DataService = require(Server.DataService)
local Monetization = require(Server.MonetizationService)
local Rewards = require(Server.RewardsService)
local Launch = require(Server.LaunchService)
local MapKit = require(Server.MapKit)
local LightingKit = require(Server.LightingKit)
local World = require(Server.World)

-- 1. Look ------------------------------------------------------------------
-- Golden-hour key light (low warm sun), cool violet fill from the sky,
-- light haze for depth, bloom so the orbs and altar glow.
LightingKit.apply({
	ClockTime = 17.4,
	GeographicLatitude = 30,
	Brightness = 2.6,
	Ambient = Color3.fromRGB(70, 55, 95),
	OutdoorAmbient = Color3.fromRGB(120, 100, 150),
	ColorShift_Top = Color3.fromRGB(255, 190, 120),
	EnvironmentDiffuseScale = 0.6,
	EnvironmentSpecularScale = 0.8,
	ShadowSoftness = 0.25,
	Atmosphere = { Density = 0.32, Offset = 0.2, Color = Color3.fromRGB(255, 200, 170), Decay = Color3.fromRGB(120, 90, 170), Glare = 0.6, Haze = 1.6 },
	Bloom = { Intensity = 0.9, Size = 28, Threshold = 1.6 },
	Grade = { Brightness = 0.02, Contrast = 0.12, Saturation = 0.18, TintColor = Color3.fromRGB(255, 244, 235) },
	SunRays = { Intensity = 0.08, Spread = 0.6 },
	DepthOfField = { FarIntensity = 0.12, FocusDistance = 40, InFocusRadius = 60, NearIntensity = 0 },
	Sky = { StarCount = 3000, SunAngularSize = 14 },
})

-- 2. World -----------------------------------------------------------------
local world = World.build()

-- 3. Data ------------------------------------------------------------------
local template = Launch.ExtendTemplate(Rewards.ExtendTemplate(Monetization.ExtendTemplate({
	Coins = 0,
	Shards = 0,
	Rebirths = 0,
	TotalEarned = 0,
	PeakSale = 0,
	Bag = 1,
	Magnet = 1,
	Zones = { true }, -- index -> unlocked
	OwnedPets = {}, -- name -> true
	EquippedPets = {}, -- list of names
	DailyStreak = 0,
	LastDailyDay = 0,
	FirstJoin = 0,
})))
DataService.Init(Config.DataStore, template, { "Coins", "Rebirths" })

local collectRemote = Net.event("Collected")
local soldRemote = Net.event("Sold")

-- 4. Helpers -----------------------------------------------------------------
local function petMultiplier(data): number
	local mult = 1
	for _, name in data.EquippedPets do
		for _, pet in Config.Pets do
			if pet.Name == name then
				mult *= pet.Mult
			end
		end
	end
	return mult
end

local function coinMultiplier(player: Player, data): number
	local m = 1 + data.Rebirths * Config.RebirthBonus
	if Monetization.HasPass(player, "VIP") then
		m *= 1.5
	end
	if Monetization.BoostActive(player, "Coins2x") then
		m *= 2
	end
	return m * petMultiplier(data)
end

local function capacity(player: Player, data): number
	if Monetization.HasPass(player, "InfiniteBag") then
		return 1e15
	end
	return Config.Bags[data.Bag].Capacity
end

local function sell(player: Player)
	local data = DataService.Get(player)
	if not data or data.Shards <= 0 then
		return
	end
	local earned = math.floor(data.Shards * coinMultiplier(player, data))
	DataService.Set(player, "Shards", 0)
	DataService.Increment(player, "Coins", earned)
	DataService.Increment(player, "TotalEarned", earned)
	if earned > data.PeakSale then
		DataService.Set(player, "PeakSale", earned)
	end
	soldRemote:FireClient(player, earned)
	Launch.funnel(player, 3, "First sell")
	Launch.badge(player, "FirstSell")
	Launch.economy(player, true, earned, "Gameplay", "Sell")
end

local function applyWalkSpeed(player: Player)
	local character = player.Character
	local hum = character and character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = Monetization.HasPass(player, "SwiftBoots") and 22.4 or 16
	end
end

-- 5. Pets that follow you ------------------------------------------------------
local function buildPet(def, index: number, root: BasePart, player: Player): BasePart
	local body = Instance.new("Part")
	body.Name = def.Name
	body.Shape = Enum.PartType.Ball
	body.Size = Vector3.new(2.2, 2.2, 2.2)
	body.Color = def.Color
	body.Material = Enum.Material.SmoothPlastic
	body.CanCollide = false
	body.CanQuery = false
	body.CanTouch = false
	body.Massless = true
	body.CFrame = root.CFrame * CFrame.new(0, 2, 4)

	local function attachPiece(size: Vector3, offset: CFrame, color: Color3, material: Enum.Material)
		local p = Instance.new("Part")
		p.Size = size
		p.Color = color
		p.Material = material
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CFrame = body.CFrame * offset
		local w = Instance.new("WeldConstraint")
		w.Part0 = body
		w.Part1 = p
		w.Parent = p
		p.Parent = body
	end
	local dark = def.Color:Lerp(Color3.new(0, 0, 0), 0.25)
	local light = def.Color:Lerp(Color3.new(1, 1, 1), 0.45)
	local Neon, Plastic = Enum.Material.Neon, Enum.Material.SmoothPlastic
	-- eyes (big, bright, cute: the face is what players look at)
	for _, x in { -0.45, 0.45 } do
		attachPiece(Vector3.new(0.42, 0.55, 0.2), CFrame.new(x, 0.25, -1.02), Color3.new(1, 1, 1), Neon)
		attachPiece(Vector3.new(0.2, 0.28, 0.1), CFrame.new(x, 0.2, -1.12), Color3.fromRGB(20, 20, 30), Plastic)
	end
	-- each pet gets its own silhouette so players can recognise them at a glance
	local name = def.Name
	if name == "Ember Fox" then
		for _, x in { -0.6, 0.6 } do
			attachPiece(Vector3.new(0.5, 0.9, 0.3), CFrame.new(x, 1.2, 0) * CFrame.Angles(0, 0, x > 0 and -0.25 or 0.25), dark, Plastic)
		end
		attachPiece(Vector3.new(0.7, 0.7, 1.8), CFrame.new(0, 0.2, 1.5) * CFrame.Angles(0.5, 0, 0), def.Color, Plastic)
		attachPiece(Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, 0.75, 2.25), Color3.fromRGB(255, 240, 220), Plastic)
	elseif name == "Frost Owl" then
		for _, x in { -1, 1 } do
			attachPiece(Vector3.new(0.25, 1.3, 1.5), CFrame.new(x * 1.15, 0, 0.1) * CFrame.Angles(0, 0, x * 0.25), light, Plastic)
		end
		attachPiece(Vector3.new(0.3, 0.3, 0.4), CFrame.new(0, -0.15, -1.15), Color3.fromRGB(255, 190, 80), Plastic)
		for _, x in { -0.55, 0.55 } do
			attachPiece(Vector3.new(0.3, 0.6, 0.3), CFrame.new(x, 1.15, -0.2) * CFrame.Angles(0, 0, x > 0 and -0.4 or 0.4), dark, Plastic)
		end
	elseif name == "Moss Golem" then
		for i, o in { Vector3.new(-0.8, 0.9, 0.2), Vector3.new(0.7, 1, 0.4), Vector3.new(0, 1.15, 0.6), Vector3.new(-0.9, -0.4, 0.6) } do
			attachPiece(Vector3.new(0.8, 0.7, 0.8), CFrame.new(o) * CFrame.Angles(i, i * 2, 0), i % 2 == 0 and Color3.fromRGB(110, 170, 80) or Color3.fromRGB(120, 115, 110), i % 2 == 0 and Enum.Material.Grass or Enum.Material.Slate)
		end
	elseif name == "Aurora Drake" then
		for _, x in { -0.5, 0.5 } do
			attachPiece(Vector3.new(0.25, 0.9, 0.25), CFrame.new(x, 1.25, 0.1) * CFrame.Angles(-0.4, 0, x > 0 and -0.3 or 0.3), Color3.fromRGB(250, 245, 230), Plastic)
			attachPiece(Vector3.new(0.15, 1.4, 1.6), CFrame.new(x * 2.3, 0.4, 0.4) * CFrame.Angles(0, 0, x > 0 and -0.6 or 0.6), light, Neon)
		end
		attachPiece(Vector3.new(0.5, 0.5, 1.6), CFrame.new(0, -0.2, 1.6) * CFrame.Angles(-0.3, 0, 0), dark, Plastic)
	elseif name == "Star Whale" then
		attachPiece(Vector3.new(0.2, 0.8, 1), CFrame.new(0, 1.15, 0.4) * CFrame.Angles(-0.4, 0, 0), dark, Plastic)
		attachPiece(Vector3.new(1.8, 0.2, 0.8), CFrame.new(0, 0.2, 1.6), dark, Plastic)
		for i = 1, 3 do
			attachPiece(Vector3.new(0.25, 0.25, 0.25), CFrame.new((i - 2) * 0.5, 0.9 - math.abs(i - 2) * 0.15, -0.6), Color3.fromRGB(255, 250, 200), Neon)
		end
	elseif name == "Void Phoenix" then
		for _, x in { -1, 1 } do
			for k = 0, 2 do
				attachPiece(Vector3.new(0.18, 0.5, 1.5 - k * 0.3), CFrame.new(x * (1.4 + k * 0.5), 0.5 + k * 0.35, 0.3 + k * 0.2) * CFrame.Angles(0, 0, x * (-0.5 - k * 0.2)), k == 0 and def.Color or Color3.fromRGB(255, 150, 60), Neon)
			end
		end
		attachPiece(Vector3.new(0.3, 0.9, 0.3), CFrame.new(0, 1.3, 0) * CFrame.Angles(-0.4, 0, 0), Color3.fromRGB(255, 200, 90), Neon)
	else
		for _, x in { -0.6, 0.6 } do
			attachPiece(Vector3.new(0.6, 0.8, 0.4), CFrame.new(x, 1.1, 0) * CFrame.Angles(0, 0, x > 0 and -0.3 or 0.3), dark, Plastic)
		end
	end

	-- only the rarest pets carry a real light (lights are the costly part)
	if def.Mult >= 2.5 then
		MapKit.light(body, "Point", def.Color, 1.2, 8)
	end
	MapKit.particles(body, def.Color, 4, { Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(0.5, 1) })

	local a0 = Instance.new("Attachment")
	a0.Parent = body
	local offsets = { Vector3.new(-3.5, 1.5, 3), Vector3.new(3.5, 1.5, 3), Vector3.new(0, 2.5, 5) }
	local a1 = Instance.new("Attachment")
	a1.Name = "PetSlot" .. index
	a1.Position = offsets[index] or Vector3.new(0, 2, 4)
	a1.Parent = root
	local align = Instance.new("AlignPosition")
	align.Attachment0 = a0
	align.Attachment1 = a1
	align.Responsiveness = 18
	align.MaxForce = 1e6
	align.Parent = body
	local orient = Instance.new("AlignOrientation")
	orient.Attachment0 = a0
	orient.Attachment1 = a1
	orient.Responsiveness = 15
	orient.MaxTorque = 1e6
	orient.Parent = body

	body.Parent = workspace:FindFirstChild("Pets") or MapKit.folder("Pets", workspace)
	pcall(function()
		body:SetNetworkOwner(player)
	end)
	return body
end

local petModels: { [Player]: { BasePart } } = {}

local function refreshPets(player: Player)
	for _, p in petModels[player] or {} do
		p:Destroy()
	end
	petModels[player] = {}
	local data = DataService.Get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not data or not root then
		return
	end
	for _, child in root:GetChildren() do
		if child:IsA("Attachment") and child.Name:sub(1, 7) == "PetSlot" then
			child:Destroy()
		end
	end
	for i, name in data.EquippedPets do
		for _, def in Config.Pets do
			if def.Name == name then
				table.insert(petModels[player], buildPet(def, i, root, player))
			end
		end
	end
end

-- 6. Player lifecycle -----------------------------------------------------------
local function onCharacter(player: Player, character: Model)
	local hum = character:WaitForChild("Humanoid") :: Humanoid
	applyWalkSpeed(player)
	if Monetization.HasPass(player, "VIP") then
		local head = character:WaitForChild("Head", 5) :: BasePart?
		if head then
			MapKit.billboard(head, "VIP", Color3.fromRGB(255, 205, 70), Vector2.new(3, 1), 2.4)
		end
	end
	task.wait(0.5)
	refreshPets(player)
	hum.Died:Connect(function()
		for _, p in petModels[player] or {} do
			p:Destroy()
		end
	end)
end

local function setupPlayer(player: Player)
	player.CharacterAdded:Connect(function(c)
		onCharacter(player, c)
	end)
	if player.Character then
		task.spawn(onCharacter, player, player.Character)
	end
end
Players.PlayerAdded:Connect(setupPlayer)
for _, p in Players:GetPlayers() do
	setupPlayer(p)
end

Players.PlayerRemoving:Connect(function(player)
	for _, p in petModels[player] or {} do
		p:Destroy()
	end
	petModels[player] = nil
end)

DataService.Loaded.Event:Connect(function(player, data)
	if data.FirstJoin == 0 then
		DataService.Set(player, "FirstJoin", os.time())
	end
	if player.Character then
		refreshPets(player)
	end
end)

Monetization.PassHandlers.SwiftBoots = applyWalkSpeed
Monetization.PassHandlers.VIP = function(player)
	if player.Character then
		local head = player.Character:FindFirstChild("Head") :: BasePart?
		if head then
			MapKit.billboard(head, "VIP", Color3.fromRGB(255, 205, 70), Vector2.new(3, 1), 2.4)
		end
	end
end

-- 7. Collecting orbs --------------------------------------------------------------
task.spawn(function()
	while true do
		task.wait(0.12)
		for _, player in Players:GetPlayers() do
			local data = DataService.Get(player)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if data and root then
				local cap = capacity(player, data)
				if data.Shards >= cap then
					if Monetization.HasPass(player, "AutoSell") then
						sell(player)
					end
					continue
				end
				local radius = Config.Magnets[data.Magnet].Radius
				local gained = 0
				local pos = root.Position
				for zoneIndex, zone in world.Zones do
					if data.Zones[zoneIndex] then
						local value = Config.Zones[zoneIndex].ShardValue
						if Monetization.HasPass(player, "DoubleShards") then
							value *= 2
						end
						for _, orb in zone.Orbs do
							if (orb.Position - pos).Magnitude <= radius then
								gained += value
								world.respawnOrb(zoneIndex, orb)
								if data.Shards + gained >= cap then
									break
								end
							end
						end
					end
				end
				if gained > 0 then
					local new = math.min(cap, data.Shards + gained)
					DataService.Set(player, "Shards", new)
					collectRemote:FireClient(player, gained)
				end
			end
		end
	end
end)

-- Selling at the Altar
world.Altar.Touched:Connect(function(hit)
	local player = MapKit.playerFromHit(hit)
	if player then
		sell(player)
	end
end)

-- Zone gates
for i, gate in world.Gates do
	gate.Prompt.Triggered:Connect(function(player)
		local data = DataService.Get(player)
		if not data or data.Zones[i] then
			return
		end
		local cost = Config.Zones[i].Cost
		if data.Coins < cost then
			Net.event("Toast"):FireClient(player, "You need " .. cost .. " coins to unlock " .. Config.Zones[i].Name, "bad")
			return
		end
		DataService.Increment(player, "Coins", -cost)
		data.Zones[i] = true
		DataService.Touch(player, "Zones")
		Net.event("Toast"):FireClient(player, "Unlocked " .. Config.Zones[i].Name .. "!", "gold")
		Launch.economy(player, false, cost, "Shop", "Zone" .. i)
		if i == 2 then
			Launch.badge(player, "CrystalCaves")
			Launch.funnel(player, 5, "Unlocked Crystal Caves")
		end
	end)
end

-- 8. Shop remotes -----------------------------------------------------------------
Net.func("BuyUpgrade").OnServerInvoke = function(player, kind: string, index: number)
	local data = DataService.Get(player)
	if not data or type(index) ~= "number" then
		return false, "Not ready"
	end
	if kind == "Bag" or kind == "Magnet" then
		local list = kind == "Bag" and Config.Bags or Config.Magnets
		local item = list[index]
		if not item or index ~= data[kind] + 1 then
			return false, "Buy the previous one first"
		end
		if data.Coins < item.Cost then
			return false, "Not enough coins"
		end
		DataService.Increment(player, "Coins", -item.Cost)
		Launch.economy(player, false, item.Cost, "Shop", kind .. index)
		Launch.funnel(player, 4, "First upgrade")
		DataService.Set(player, kind, index)
		return true, "Bought " .. item.Name
	elseif kind == "Pet" then
		local def = Config.Pets[index]
		if not def then
			return false, "Unknown pet"
		end
		if data.OwnedPets[def.Name] then
			return false, "Already owned"
		end
		if data.Coins < def.Cost then
			return false, "Not enough coins"
		end
		DataService.Increment(player, "Coins", -def.Cost)
		Launch.economy(player, false, def.Cost, "Shop", "Pet_" .. def.Name)
		data.OwnedPets[def.Name] = true
		DataService.Touch(player, "OwnedPets")
		if #data.EquippedPets < Config.MaxEquippedPets then
			table.insert(data.EquippedPets, def.Name)
			DataService.Touch(player, "EquippedPets")
			refreshPets(player)
		end
		return true, "Adopted " .. def.Name .. "!"
	end
	return false, "Unknown"
end

Net.func("TogglePet").OnServerInvoke = function(player, name: string)
	local data = DataService.Get(player)
	if not data or not data.OwnedPets[name] then
		return false
	end
	local idx = table.find(data.EquippedPets, name)
	if idx then
		table.remove(data.EquippedPets, idx)
	elseif #data.EquippedPets < Config.MaxEquippedPets then
		table.insert(data.EquippedPets, name)
	else
		return false, "Unequip a pet first (max " .. Config.MaxEquippedPets .. ")"
	end
	DataService.Touch(player, "EquippedPets")
	refreshPets(player)
	return true
end

Net.func("Rebirth").OnServerInvoke = function(player)
	local data = DataService.Get(player)
	if not data then
		return false, "Not ready"
	end
	local cost = Config.rebirthCost(data.Rebirths)
	if data.Coins < cost then
		return false, "You need " .. cost .. " coins"
	end
	DataService.Set(player, "Coins", 0)
	DataService.Set(player, "Shards", 0)
	DataService.Set(player, "Bag", 1)
	DataService.Set(player, "Magnet", 1)
	data.Zones = { true }
	DataService.Touch(player, "Zones")
	DataService.Increment(player, "Rebirths", 1)
	Launch.badge(player, "FirstRebirth")
	Launch.funnel(player, 6, "First rebirth")
	if player.Character then
		player:LoadCharacter()
	end
	return true, "Rebirth! Coins now x" .. (1 + data.Rebirths * Config.RebirthBonus)
end

local function today(): number
	return math.floor(os.time() / 86400)
end

Net.func("ClaimDaily").OnServerInvoke = function(player)
	local data = DataService.Get(player)
	if not data then
		return false, "Not ready"
	end
	local day = today()
	if data.LastDailyDay == day then
		return false, "Come back tomorrow!"
	end
	local streak = (data.LastDailyDay == day - 1) and data.DailyStreak + 1 or 1
	local reward = Config.DailyRewards[math.min(streak, #Config.DailyRewards)]
	reward = math.floor(reward * (1 + data.Rebirths * Config.RebirthBonus) * math.max(1, #data.Zones))
	DataService.Set(player, "DailyStreak", streak)
	DataService.Set(player, "LastDailyDay", day)
	DataService.Increment(player, "Coins", reward)
	return true, "Day " .. streak .. " reward: " .. reward .. " coins!"
end

-- 9. Developer products --------------------------------------------------------------
local function coinPack(player: Player, factor: number, minimum: number)
	local data = DataService.Get(player)
	local amount = math.max(minimum, math.floor((data.PeakSale or 0) * factor))
	DataService.Increment(player, "Coins", amount)
end

Monetization.ProductHandlers.Boost15 = function(player)
	Monetization.AddBoost(player, "Coins2x", 15 * 60)
end
Monetization.ProductHandlers.Boost60 = function(player)
	Monetization.AddBoost(player, "Coins2x", 60 * 60)
end
Monetization.ProductHandlers.CoinsSmall = function(player)
	coinPack(player, 3, 1500)
end
Monetization.ProductHandlers.CoinsMedium = function(player)
	coinPack(player, 15, 7500)
end
Monetization.ProductHandlers.CoinsLarge = function(player)
	coinPack(player, 75, 40000)
end
Monetization.ProductHandlers.StarterPack = function(player)
	local data = DataService.Get(player)
	data.OwnedPets["Frost Owl"] = true
	DataService.Touch(player, "OwnedPets")
	if not table.find(data.EquippedPets, "Frost Owl") and #data.EquippedPets < Config.MaxEquippedPets then
		table.insert(data.EquippedPets, "Frost Owl")
		DataService.Touch(player, "EquippedPets")
	end
	data.StarterPackBought = true
	DataService.Touch(player, "StarterPackBought")
	DataService.Increment(player, "Coins", 5000)
	Monetization.AddBoost(player, "Coins2x", 30 * 60)
	refreshPets(player)
end

Monetization.Init(Config)
Rewards.Init(Config)
Launch.Init(Config)
print("[Glowfall] Server ready")
