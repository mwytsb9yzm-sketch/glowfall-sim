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
local Animator = require(script.Parent.Animator)
local RewardsUI = require(script.Parent.RewardsUI)
local Guide = require(script.Parent.Guide)
local SettingsUI = require(script.Parent.SettingsUI)

local player = Players.LocalPlayer
Animator.start()

UIKit.setTheme({
	Primary = Color3.fromRGB(255, 165, 60),
	Accent = Color3.fromRGB(100, 205, 255),
	Dark = Color3.fromRGB(30, 22, 46),
	Panel = Color3.fromRGB(48, 34, 72),
})

local PET_ICONS = { ["Ember Fox"] = "\u{1F98A}", ["Frost Owl"] = "\u{1F989}", ["Moss Golem"] = "\u{1F5FF}", ["Aurora Drake"] = "\u{1F409}", ["Star Whale"] = "\u{1F40B}", ["Void Phoenix"] = "\u{1F525}" }

local menu = UIKit.screen("Menus", 10)
local hud = UIKit.screen("HUD", 5)

local store -- forward-declared so the "+" button can open it

-- HUD ---------------------------------------------------------------------------
local _, coinsCounter = UIKit.currency(hud, "\u{1FA99}", "gold", UDim2.fromOffset(34, 30), function()
	store.open()
end, 260)
local _, rebirthCounter = UIKit.currency(hud, "\u{1F31F}", Color3.fromRGB(205, 120, 255), UDim2.fromOffset(34, 94), nil, 170)

local bag = UIKit.bar(hud, "accent", UDim2.new(0.5, 0, 1, -28), UDim2.fromOffset(440, 46), Vector2.new(0.5, 1))
local bagIcon = UIKit.frame(bag.Frame, { Size = UDim2.fromOffset(58, 58), Position = UDim2.new(0, -24, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = UIKit.Theme.Accent, ZIndex = 5 })
UIKit.corner(bagIcon, 29)
UIKit.stroke(bagIcon, UIKit.darker(UIKit.Theme.Accent, 0.55), 3)
UIKit.label(bagIcon, "\u{1F392}", { Size = UDim2.fromScale(0.74, 0.74), Position = UDim2.fromScale(0.13, 0.13), ZIndex = 6, MaxText = 30 }, 0)

local fullBanner = UIKit.label(hud, "\u{26A0}\u{FE0F} BAG FULL! Sell at the Altar", {
	Size = UDim2.fromOffset(440, 34),
	Position = UDim2.new(0.5, 0, 1, -86),
	AnchorPoint = Vector2.new(0.5, 1),
	TextColor3 = UIKit.Theme.Bad,
	Visible = false,
	MaxText = 28,
}, 3)

local boostChip = UIKit.frame(hud, { Size = UDim2.fromOffset(240, 40), Position = UDim2.new(0.5, 0, 0, 24), AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = UIKit.Theme.Gold, Visible = false })
UIKit.corner(boostChip, 20)
UIKit.stroke(boostChip, UIKit.darker(UIKit.Theme.Gold, 0.55), 3)
local boostLabel = UIKit.label(boostChip, "", { Size = UDim2.new(1, -16, 0.8, 0), Position = UDim2.new(0, 8, 0.1, 0), MaxText = 24 })

local function capacity(): number
	if player:GetAttribute("Pass_InfiniteBag") then
		return math.huge
	end
	local b = Config.Bags[ClientState.get("Bag") or 1]
	return b and b.Capacity or 25
end

local function refreshBag()
	local shards = ClientState.get("Shards") or 0
	local cap = capacity()
	if cap == math.huge then
		bag.set(0.1, Format.short(shards) .. "  /  \u{221E}")
		fullBanner.Visible = false
		return
	end
	local ratio = math.clamp(shards / cap, 0, 1)
	bag.set(ratio, Format.short(shards) .. "  /  " .. Format.short(cap))
	fullBanner.Visible = ratio >= 1 and not player:GetAttribute("Pass_AutoSell")
	bag.Fill.BackgroundColor3 = ratio >= 1 and UIKit.Theme.Bad or UIKit.Theme.Accent
end

ClientState.watch("Coins", function(v)
	coinsCounter.set(v or 0)
end)
ClientState.watch("Rebirths", function(v)
	rebirthCounter.set(v or 0, true)
end)
ClientState.watch("Shards", refreshBag)
ClientState.watch("Bag", refreshBag)

task.spawn(function()
	while true do
		local expiry = player:GetAttribute("Boost_Coins2x")
		local left = expiry and (expiry - os.time()) or 0
		boostChip.Visible = left > 0
		if left > 0 then
			boostLabel.Text = "\u{26A1} 2x COINS  " .. Format.time(left)
		end
		task.wait(1)
	end
end)

-- floating "+N" popups with rising pitch (juice)
local popupHolder = UIKit.frame(hud, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
local pitch = 1
Net.event("Collected").OnClientEvent:Connect(function(amount)
	pitch = math.min(pitch + 0.03, 1.6)
	UIKit.sound("ping", 0.22, pitch)
	local l = UIKit.label(popupHolder, "+" .. Format.short(amount) .. " \u{2728}", {
		Size = UDim2.fromOffset(200, 44),
		Position = UDim2.new(0.5 + math.random(-12, 12) / 100, 0, 0.6, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		TextColor3 = UIKit.Theme.Accent,
		MaxText = 34,
	}, 3)
	TweenService:Create(l, TweenInfo.new(0.9, Enum.EasingStyle.Quad), { Position = l.Position - UDim2.fromScale(0, 0.14), TextTransparency = 1 }):Play()
	task.delay(0.95, function()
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
			gate.Transparency = open and 0.9 or 0.1
			local prompt = gate:FindFirstChildOfClass("ProximityPrompt")
			if prompt then
				prompt.Enabled = not open
				prompt.ObjectText = Config.Zones[i].Name .. " (" .. Format.short(Config.Zones[i].Cost) .. " coins)"
			end
		end
	end
end
ClientState.watch("Zones", refreshGates)

-- Panels ---------------------------------------------------------------------------
local buyUpgrade = Net.func("BuyUpgrade")

local function clear(frame: Instance)
	for _, c in frame:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

local function coins(): number
	return ClientState.get("Coins") or 0
end

local upgrades = UIKit.panel(menu, "Upgrades", UDim2.fromOffset(700, 470), Vector2.new(290, 330), "\u{2B06}\u{FE0F}")
local function rebuildUpgrades()
	clear(upgrades.Content)
	for order, kind in { "Bag", "Magnet" } do
		local list = kind == "Bag" and Config.Bags or Config.Magnets
		local level = ClientState.get(kind) or 1
		local nextItem = list[level + 1]
		local current = list[level]
		local stat = kind == "Bag" and ("Holds " .. Format.short(current.Capacity)) or ("Reach " .. current.Radius .. " studs")
		local icon = kind == "Bag" and "\u{1F392}" or "\u{1F9F2}"
		if nextItem then
			local nextStat = kind == "Bag" and Format.short(nextItem.Capacity) or (nextItem.Radius .. " studs")
			UIKit.card(upgrades.Content, {
				Title = nextItem.Name,
				Desc = stat .. "  \u{2192}  " .. nextStat,
				Price = "\u{1FA99} " .. Format.short(nextItem.Cost),
				Color = kind == "Bag" and "accent" or "primary",
				Icon = icon,
				Order = order,
				State = coins() >= nextItem.Cost and "buy" or "locked",
				OnBuy = function()
					local ok, msg = buyUpgrade:InvokeServer(kind, level + 1)
					UIKit.toast(msg or "", ok and "good" or "bad")
				end,
			})
		else
			UIKit.card(upgrades.Content, { Title = current.Name, Desc = "Maxed out! " .. stat, Price = "MAX", Color = "good", Icon = icon, Order = order, State = "maxed", OnBuy = function() end })
		end
	end
end
ClientState.watch("Bag", rebuildUpgrades)
ClientState.watch("Magnet", rebuildUpgrades)

local pets = UIKit.panel(menu, "Pet Shop", UDim2.fromOffset(760, 500), Vector2.new(210, 260), "\u{1F43E}")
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
			Price = isEquipped and "Unequip" or (isOwned and "Equip" or ("\u{1FA99} " .. Format.short(def.Cost))),
			Color = def.Color,
			Icon = PET_ICONS[def.Name],
			Order = i,
			State = isEquipped and "equipped" or (isOwned and "owned" or (coins() >= def.Cost and "buy" or "locked")),
			OnBuy = function()
				if isOwned then
					local ok, msg = togglePet:InvokeServer(def.Name)
					if not ok and msg then
						UIKit.toast(msg, "bad")
					end
				else
					local ok, msg = buyUpgrade:InvokeServer("Pet", i)
					UIKit.toast(msg or "", ok and "good" or "bad")
				end
			end,
		})
	end
end
ClientState.watch("OwnedPets", rebuildPets)
ClientState.watch("EquippedPets", rebuildPets)

local rebirth = UIKit.panel(menu, "Rebirth", UDim2.fromOffset(520, 380), nil, "\u{1F31F}")
local rebirthInfo = UIKit.label(rebirth.Content, "", { Size = UDim2.new(1, 0, 0, 170), Font = UIKit.Theme.BodyFont, MaxText = 24, ZIndex = 12 })
local rebirthButton = UIKit.button(rebirth.Content, "\u{1F31F} REBIRTH", Color3.fromRGB(205, 120, 255), function()
	local ok, msg = Net.func("Rebirth"):InvokeServer()
	UIKit.toast(msg or "", ok and "gold" or "bad")
	if ok then
		UIKit.confetti(80)
		rebirth.close()
	end
end, { Size = UDim2.new(1, -20, 0, 70), ZIndex = 12 }, 32)
local function rebuildRebirth()
	local r = ClientState.get("Rebirths") or 0
	local cost = Config.rebirthCost(r)
	rebirthInfo.Text = string.format(
		"Reset coins, bag, magnet and zones.\nKeep your pets and passes.\n\nCost: %s coins\nCoins  x%.1f  \u{2192}  x%.1f",
		Format.short(cost),
		1 + r * Config.RebirthBonus,
		1 + (r + 1) * Config.RebirthBonus
	)
	UIKit.setButtonColor(rebirthButton, coins() >= cost and Color3.fromRGB(205, 120, 255) or "disabled")
end
ClientState.watch("Rebirths", rebuildRebirth)

store = UIKit.panel(menu, "Store", UDim2.fromOffset(800, 520), Vector2.new(220, 270), "\u{1F6D2}")
local function rebuildStore()
	UIKit.storeCards(store.Content, {
		{ kind = "product", name = "Boost60", icon = "\u{26A1}", badge = "BEST" },
		{ kind = "product", name = "Boost15", icon = "\u{26A1}" },
		{ kind = "pass", name = "VIP", icon = "\u{1F451}", badge = "POPULAR" },
		{ kind = "pass", name = "DoubleShards", icon = "\u{1F48E}" },
		{ kind = "pass", name = "InfiniteBag", icon = "\u{267E}\u{FE0F}" },
		{ kind = "pass", name = "AutoSell", icon = "\u{1F916}" },
		{ kind = "pass", name = "SwiftBoots", icon = "\u{1F45F}" },
		{ kind = "product", name = "CoinsSmall", icon = "\u{1FA99}" },
		{ kind = "product", name = "CoinsMedium", icon = "\u{1F4B0}" },
		{ kind = "product", name = "CoinsLarge", icon = "\u{1F3E6}", badge = "VALUE" },
	})
end
rebuildStore()
player.AttributeChanged:Connect(function(attr)
	if attr:sub(1, 5) == "Pass_" then
		rebuildStore()
		refreshBag()
	end
end)
-- affordability colours follow your coins (throttled)
local dirty = false
ClientState.watch("Coins", function()
	if dirty then
		return
	end
	dirty = true
	task.delay(0.5, function()
		dirty = false
		rebuildUpgrades()
		rebuildPets()
		rebuildRebirth()
	end)
end)

local panels = { Upgrades = upgrades, Pets = pets, Rebirth = rebirth, Store = store }

-- Side menu tiles (2 columns)
local tiles = {
	{ "\u{2B06}\u{FE0F}", "Upgrades", "primary", upgrades },
	{ "\u{1F43E}", "Pets", "accent", pets },
	{ "\u{1F31F}", "Rebirth", Color3.fromRGB(205, 120, 255), rebirth },
	{ "\u{1F6D2}", "Store", "gold", store },
}
for i, t in tiles do
	local col = (i - 1) % 2
	local row = math.floor((i - 1) / 2)
	UIKit.tile(menu, t[1], t[2], t[3], UDim2.new(0, 30 + col * 98, 0.36, row * 100), function()
		t[4].toggle()
	end)
end
UIKit.tile(menu, "\u{1F381}", "Daily", "good", UDim2.new(0, 30, 0.36, 200), function()
	local ok, msg = Net.func("ClaimDaily"):InvokeServer()
	UIKit.toast(msg or "", ok and "gold" or "bad")
end)

SettingsUI.start(menu)
RewardsUI.start(menu, UDim2.new(0, 128, 0.36, 200), "\u{1FA99}")

-- Guide path: to the Sell Altar when the bag is full, else to the next gate you can afford
task.spawn(function()
	local map = workspace:WaitForChild("Map")
	local altar = map:WaitForChild("SellAltar", 30)
	while true do
		local target = nil
		local shards = ClientState.get("Shards") or 0
		if altar and shards >= capacity() and capacity() ~= math.huge and not player:GetAttribute("Pass_AutoSell") then
			target = altar
		else
			local zones = ClientState.get("Zones") or {}
			for i = 2, #Config.Zones do
				if not zones[i] then
					if coins() >= Config.Zones[i].Cost then
						target = map:FindFirstChild("Gate" .. i)
					end
					break
				end
			end
		end
		Guide.set(target, target == altar and Color3.fromRGB(255, 210, 90) or Color3.fromRGB(120, 230, 255), target == altar and "\u{1F4B0}" or "\u{1F513}")
		task.wait(0.5)
	end
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local name = prompt:GetAttribute("Panel")
	if name and panels[name] then
		panels[name].open()
	end
end)

-- Limited-time Starter Pack offer (first 48 hours) ------------------------------------
local starter = UIKit.frame(menu, {
	Size = UDim2.fromOffset(300, 150),
	Position = UDim2.new(1, -30, 0, 100),
	AnchorPoint = Vector2.new(1, 0),
	BackgroundColor3 = UIKit.Theme.Dark,
	Visible = false,
	ZIndex = 2,
})
UIKit.corner(starter, 18)
UIKit.stroke(starter, UIKit.Theme.Accent, 3)
UIKit.gradient(starter, UIKit.Theme.Dark:Lerp(UIKit.Theme.Accent, 0.3), UIKit.Theme.Dark)
UIKit.shadow(starter, 18, 5)
UIKit.label(starter, "\u{1F381} STARTER PACK", { Size = UDim2.new(1, -16, 0, 30), Position = UDim2.fromOffset(8, 8), TextColor3 = UIKit.Theme.Accent, ZIndex = 3, MaxText = 28 })
UIKit.label(starter, "Frost Owl pet + 30 min 2x + 5,000 coins", { Size = UDim2.new(1, -16, 0, 34), Position = UDim2.fromOffset(8, 40), Font = UIKit.Theme.BodyFont, TextWrapped = true, ZIndex = 3, MaxText = 16 }, 1)
local starterTimer = UIKit.label(starter, "", { Size = UDim2.new(0.45, -8, 0, 26), Position = UDim2.fromOffset(8, 104), Font = UIKit.Theme.BodyFont, TextColor3 = UIKit.Theme.Gold, ZIndex = 3, MaxText = 18 })
UIKit.button(starter, UIKit.robux(Config.ProductInfo.StarterPack.Price), "accent", function()
	UIKit.promptProduct("StarterPack")
end, { Size = UDim2.new(0.55, -8, 0, 44), Position = UDim2.new(0.45, 0, 0, 94), ZIndex = 3 }, 22)
task.spawn(function()
	ClientState.waitLoaded()
	while true do
		local first = ClientState.get("FirstJoin") or 0
		local left = first + Config.StarterPackHours * 3600 - os.time()
		local show = first > 0 and left > 0 and not ClientState.get("StarterPackBought")
		starter.Visible = show
		if show then
			starterTimer.Text = "\u{23F3} " .. Format.time(left)
		end
		task.wait(1)
	end
end)

-- Intro + colour grading ------------------------------------------------------------------
Cinematic.startZoneGrading()
task.spawn(function()
	ClientState.waitLoaded()
	if (ClientState.get("TotalEarned") or 0) == 0 then
		Cinematic.playIntro("GLOWFALL", "Collect. Sell. Glow brighter.")
	end
end)
