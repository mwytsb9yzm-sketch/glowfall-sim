-- Glowfall Simulator — client: HUD, shops, pets, store, intro and effects.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Config = require(ReplicatedStorage.Shared.Config)
local Net = require(ReplicatedStorage.Shared.Net)
local Format = require(ReplicatedStorage.Shared.Format)
local UIKit = require(script.Parent.UIKit)
local ClientState = require(script.Parent.ClientState)
local Cinematic = require(script.Parent.Cinematic)

local player = Players.LocalPlayer

UIKit.setTheme({
	Primary = Color3.fromRGB(255, 170, 70),
	Accent = Color3.fromRGB(110, 210, 255),
	Dark = Color3.fromRGB(28, 22, 44),
	Panel = Color3.fromRGB(44, 34, 66),
})

local hud = UIKit.screen("HUD", 5)

-- HUD -----------------------------------------------------------------------
local coinsLabel = UIKit.pill(hud, "$", "gold", UDim2.fromOffset(20, 70), 220)
local rebirthLabel = UIKit.pill(hud, "R", Color3.fromRGB(210, 120, 255), UDim2.fromOffset(20, 124), 160)

-- bag bar
local bagFrame = UIKit.frame(hud, {
	Size = UDim2.new(0, 360, 0, 34),
	Position = UDim2.new(0.5, 0, 1, -24),
	AnchorPoint = Vector2.new(0.5, 1),
	BackgroundColor3 = UIKit.Theme.Dark,
	BackgroundTransparency = 0.15,
})
UIKit.corner(bagFrame, 17)
UIKit.stroke(bagFrame, UIKit.Theme.Accent, 3)
local bagFill = UIKit.frame(bagFrame, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = UIKit.Theme.Accent })
UIKit.corner(bagFill, 17)
UIKit.gradient(bagFill, Color3.fromRGB(150, 235, 255), Color3.fromRGB(60, 160, 255), 0)
local bagText = UIKit.label(bagFrame, "0 / 25", { Size = UDim2.new(1, -20, 0.8, 0), Position = UDim2.new(0, 10, 0.1, 0), ZIndex = 3 })
local fullBanner = UIKit.label(hud, "BAG FULL! Sell at the Altar", {
	Size = UDim2.new(0, 360, 0, 34),
	Position = UDim2.new(0.5, 0, 1, -64),
	AnchorPoint = Vector2.new(0.5, 1),
	TextColor3 = UIKit.Theme.Bad,
	Visible = false,
})

local boostLabel = UIKit.label(hud, "", {
	Size = UDim2.new(0, 220, 0, 28),
	Position = UDim2.fromOffset(20, 178),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = UIKit.Theme.Gold,
	Visible = false,
})

local function capacity(): number
	if player:GetAttribute("Pass_InfiniteBag") then
		return math.huge
	end
	local bag = Config.Bags[ClientState.get("Bag") or 1]
	return bag and bag.Capacity or 25
end

local function refreshBag()
	local shards = ClientState.get("Shards") or 0
	local cap = capacity()
	if cap == math.huge then
		bagText.Text = Format.short(shards) .. " / \u{221E}"
		bagFill.Size = UDim2.fromScale(0.08, 1)
		fullBanner.Visible = false
		return
	end
	local ratio = math.clamp(shards / cap, 0, 1)
	bagText.Text = Format.short(shards) .. " / " .. Format.short(cap)
	TweenService:Create(bagFill, TweenInfo.new(0.15), { Size = UDim2.fromScale(math.max(ratio, 0.04), 1) }):Play()
	fullBanner.Visible = ratio >= 1 and not player:GetAttribute("Pass_AutoSell")
end

ClientState.watch("Coins", function(v)
	coinsLabel.Text = Format.short(v or 0)
end)
ClientState.watch("Rebirths", function(v)
	rebirthLabel.Text = tostring(v or 0)
end)
ClientState.watch("Shards", refreshBag)
ClientState.watch("Bag", refreshBag)
player:GetAttributeChangedSignal("Pass_InfiniteBag"):Connect(refreshBag)

task.spawn(function()
	while true do
		local expiry = player:GetAttribute("Boost_Coins2x")
		local left = expiry and (expiry - os.time()) or 0
		boostLabel.Visible = left > 0
		if left > 0 then
			boostLabel.Text = "2x COINS  " .. Format.time(left)
		end
		task.wait(1)
	end
end)

-- floating "+N" popups and pickup sound
local popupHolder = UIKit.frame(hud, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
local pitch = 1
Net.event("Collected").OnClientEvent:Connect(function(amount)
	pitch = math.min(pitch + 0.03, 1.6)
	UIKit.sound("ping", 0.25, pitch)
	local l = UIKit.label(popupHolder, "+" .. Format.short(amount), {
		Size = UDim2.fromOffset(160, 40),
		Position = UDim2.new(0.5 + math.random(-10, 10) / 100, 0, 0.62, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		TextColor3 = UIKit.Theme.Accent,
	})
	TweenService:Create(l, TweenInfo.new(0.8, Enum.EasingStyle.Quad), { Position = l.Position - UDim2.fromScale(0, 0.12), TextTransparency = 1 }):Play()
	task.delay(0.85, function()
		l:Destroy()
	end)
end)
task.spawn(function()
	while true do
		task.wait(0.5)
		pitch = math.max(1, pitch - 0.05)
	end
end)

Net.event("Sold").OnClientEvent:Connect(function(amount)
	UIKit.sound("swoosh", 0.5)
	UIKit.toast("Sold for " .. Format.short(amount) .. " coins!", "gold")
end)

-- Gates open locally once a zone is unlocked
local function refreshGates()
	local zones = ClientState.get("Zones") or {}
	local map = workspace:WaitForChild("Map")
	for i = 2, #Config.Zones do
		local gate = map:FindFirstChild("Gate" .. i) :: BasePart?
		if gate then
			local open = zones[i] == true
			gate.CanCollide = not open
			gate.Transparency = open and 0.85 or 0.1
			local prompt = gate:FindFirstChildOfClass("ProximityPrompt")
			if prompt then
				prompt.Enabled = not open
				prompt.ObjectText = Config.Zones[i].Name .. " (" .. Format.short(Config.Zones[i].Cost) .. ")"
			end
		end
	end
end
ClientState.watch("Zones", refreshGates)

-- Panels ----------------------------------------------------------------------
local menu = UIKit.screen("Menus", 10)
local buyUpgrade = Net.func("BuyUpgrade")

local function clear(frame: Instance)
	for _, c in frame:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

-- Upgrades
local upgrades = UIKit.panel(menu, "Upgrades", UDim2.fromOffset(620, 400), Vector2.new(280, 300))
local function rebuildUpgrades()
	clear(upgrades.Content)
	for order, kind in { "Bag", "Magnet" } do
		local list = kind == "Bag" and Config.Bags or Config.Magnets
		local level = ClientState.get(kind) or 1
		local nextItem = list[level + 1]
		local current = list[level]
		local stat = kind == "Bag" and ("Holds " .. Format.short(current.Capacity)) or ("Reach " .. current.Radius .. " studs")
		if nextItem then
			local nextStat = kind == "Bag" and Format.short(nextItem.Capacity) or (nextItem.Radius .. " studs")
			UIKit.card(upgrades.Content, {
				Title = nextItem.Name,
				Desc = current.Name .. " (" .. stat .. ")  \u{2192}  " .. nextStat,
				Price = Format.short(nextItem.Cost) .. " coins",
				Color = kind == "Bag" and "accent" or "primary",
				Order = order,
				OnBuy = function()
					local ok, msg = buyUpgrade:InvokeServer(kind, level + 1)
					UIKit.toast(msg, ok and "good" or "bad")
				end,
			})
		else
			UIKit.card(upgrades.Content, { Title = current.Name, Desc = "Maxed out! " .. stat, Price = "MAX", Color = "good", Order = order, OnBuy = function() end })
		end
	end
end
ClientState.watch("Bag", rebuildUpgrades)
ClientState.watch("Magnet", rebuildUpgrades)

-- Pets
local pets = UIKit.panel(menu, "Pet Shop", UDim2.fromOffset(660, 440), Vector2.new(190, 220))
local togglePet = Net.func("TogglePet")
local function rebuildPets()
	clear(pets.Content)
	local owned = ClientState.get("OwnedPets") or {}
	local equipped = ClientState.get("EquippedPets") or {}
	for i, def in Config.Pets do
		local isOwned = owned[def.Name] == true
		local isEquipped = table.find(equipped, def.Name) ~= nil
		UIKit.card(pets.Content, {
			Title = def.Name,
			Desc = "x" .. def.Mult .. " coins",
			Price = isEquipped and "Unequip" or (isOwned and "Equip" or Format.short(def.Cost)),
			Color = def.Color,
			Order = i,
			OnBuy = function()
				if isOwned then
					local ok, msg = togglePet:InvokeServer(def.Name)
					if not ok and msg then
						UIKit.toast(msg, "bad")
					end
				else
					local ok, msg = buyUpgrade:InvokeServer("Pet", i)
					UIKit.toast(msg, ok and "good" or "bad")
				end
			end,
		})
	end
end
ClientState.watch("OwnedPets", rebuildPets)
ClientState.watch("EquippedPets", rebuildPets)

-- Rebirth
local rebirth = UIKit.panel(menu, "Rebirth", UDim2.fromOffset(460, 330))
local rebirthInfo = UIKit.label(rebirth.Content, "", { Size = UDim2.new(1, 0, 0, 140), Font = UIKit.Theme.BodyFont, TextWrapped = true })
UIKit.button(rebirth.Content, "REBIRTH", Color3.fromRGB(210, 120, 255), function()
	local ok, msg = Net.func("Rebirth"):InvokeServer()
	UIKit.toast(msg, ok and "gold" or "bad")
	if ok then
		rebirth.close()
	end
end, { Size = UDim2.new(1, 0, 0, 64) })
local function rebuildRebirth()
	local r = ClientState.get("Rebirths") or 0
	rebirthInfo.Text = string.format(
		"Reset your coins, bag, magnet and zones.\nKeep your pets and passes.\n\nCost: %s coins\nCoins: x%.1f  \u{2192}  x%.1f",
		Format.short(Config.rebirthCost(r)),
		1 + r * Config.RebirthBonus,
		1 + (r + 1) * Config.RebirthBonus
	)
end
ClientState.watch("Rebirths", rebuildRebirth)

-- Store (Robux)
local store = UIKit.panel(menu, "Store", UDim2.fromOffset(700, 460), Vector2.new(200, 210))
local function rebuildStore()
	clear(store.Content)
	local order = 0
	local function add(name: string, info, isPass: boolean)
		order += 1
		local owned = isPass and player:GetAttribute("Pass_" .. name)
		UIKit.card(store.Content, {
			Title = info.Title,
			Desc = info.Desc,
			Price = owned and "OWNED" or UIKit.robux(info.Price),
			Color = info.Color,
			Order = order,
			OnBuy = function()
				if isPass then
					UIKit.promptPass(name)
				else
					UIKit.promptProduct(name)
				end
			end,
		})
	end
	for _, name in { "Boost15", "Boost60" } do
		add(name, Config.ProductInfo[name], false)
	end
	for _, name in { "VIP", "DoubleShards", "InfiniteBag", "AutoSell", "SwiftBoots" } do
		add(name, Config.PassInfo[name], true)
	end
	for _, name in { "CoinsSmall", "CoinsMedium", "CoinsLarge" } do
		add(name, Config.ProductInfo[name], false)
	end
end
rebuildStore()
player.AttributeChanged:Connect(function(attr)
	if attr:sub(1, 5) == "Pass_" then
		rebuildStore()
		refreshBag()
	end
end)

local panels = { Upgrades = upgrades, Pets = pets, Rebirth = rebirth, Store = store }

-- Menu buttons (left side)
local buttons = {
	{ "Upgrades", "primary" },
	{ "Pets", "accent" },
	{ "Rebirth", Color3.fromRGB(210, 120, 255) },
	{ "Store", "gold" },
}
for i, b in buttons do
	UIKit.menuButton(menu, b[1], b[2], UDim2.new(0, 20, 0.36, (i - 1) * 60), function()
		panels[b[1]].toggle()
	end)
end
UIKit.menuButton(menu, "Daily", "good", UDim2.new(0, 20, 0.36, #buttons * 60), function()
	local ok, msg = Net.func("ClaimDaily"):InvokeServer()
	UIKit.toast(msg, ok and "gold" or "bad")
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local name = prompt:GetAttribute("Panel")
	if name and panels[name] then
		panels[name].open()
	end
end)

-- Limited-time Starter Pack banner (first 48 hours) -----------------------------
local starter = UIKit.frame(menu, {
	Size = UDim2.fromOffset(300, 92),
	Position = UDim2.new(1, -20, 0, 70),
	AnchorPoint = Vector2.new(1, 0),
	BackgroundColor3 = UIKit.Theme.Dark,
	Visible = false,
})
UIKit.corner(starter, 16)
UIKit.stroke(starter, UIKit.Theme.Accent, 3)
UIKit.label(starter, "STARTER PACK  -  LIMITED TIME", { Size = UDim2.new(1, -16, 0, 26), Position = UDim2.fromOffset(8, 6), TextColor3 = UIKit.Theme.Accent })
local starterTimer = UIKit.label(starter, "", { Size = UDim2.new(0.5, -12, 0, 22), Position = UDim2.fromOffset(8, 40), Font = UIKit.Theme.BodyFont })
UIKit.button(starter, UIKit.robux(Config.ProductInfo.StarterPack.Price), "accent", function()
	UIKit.promptProduct("StarterPack")
end, { Size = UDim2.new(0.5, -8, 0, 40), Position = UDim2.new(0.5, 0, 0, 40) })
task.spawn(function()
	ClientState.waitLoaded()
	while true do
		local first = ClientState.get("FirstJoin") or 0
		local left = first + Config.StarterPackHours * 3600 - os.time()
		local show = first > 0 and left > 0 and not ClientState.get("StarterPackBought")
		starter.Visible = show
		if show then
			starterTimer.Text = "Ends in " .. Format.time(left)
		end
		task.wait(1)
	end
end)

-- Intro + colour grading ------------------------------------------------------------
Cinematic.startZoneGrading()
task.spawn(function()
	ClientState.waitLoaded()
	if (ClientState.get("TotalEarned") or 0) == 0 then
		Cinematic.playIntro("GLOWFALL", "Collect. Sell. Glow brighter.")
	end
end)
