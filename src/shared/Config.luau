-- Glowfall Simulator configuration.
-- HOW TO SET UP PURCHASES: create each Game Pass and Developer Product in the
-- Creator Hub (your experience > Monetization), then paste its ID below.
-- Items with ID 0 show "not set up yet" instead of a purchase prompt.
local Config = {}

Config.GameName = "Glowfall Simulator"
Config.DataStore = "Glowfall_v1"
Config.StudioOwnsAllPasses = false -- set true to test pass perks in Studio

Config.GamePasses = {
	VIP = 0,
	DoubleShards = 0,
	InfiniteBag = 0,
	AutoSell = 0,
	SwiftBoots = 0,
}

Config.PassInfo = {
	VIP = { Title = "VIP", Desc = "+50% coins forever, gold name tag, VIP lounge", Price = 349, Color = Color3.fromRGB(255, 205, 70) },
	DoubleShards = { Title = "2x Shards", Desc = "Every orb gives double shards", Price = 199, Color = Color3.fromRGB(120, 220, 255) },
	InfiniteBag = { Title = "Infinite Bag", Desc = "Never fill up again", Price = 449, Color = Color3.fromRGB(200, 120, 255) },
	AutoSell = { Title = "Auto Sell", Desc = "Sells automatically when your bag is full", Price = 149, Color = Color3.fromRGB(120, 235, 140) },
	SwiftBoots = { Title = "Swift Boots", Desc = "+40% walk speed", Price = 99, Color = Color3.fromRGB(255, 140, 90) },
}

Config.Products = {
	Boost15 = 0, -- 2x coins for 15 minutes
	Boost60 = 0, -- 2x coins for 60 minutes
	CoinsSmall = 0,
	CoinsMedium = 0,
	CoinsLarge = 0,
	StarterPack = 0, -- limited-time offer (first 48 hours)
}

Config.ProductInfo = {
	Boost15 = { Title = "2x Coins (15 min)", Desc = "Stacks with everything", Price = 29, Color = Color3.fromRGB(255, 170, 60) },
	Boost60 = { Title = "2x Coins (1 hour)", Desc = "Best value boost", Price = 79, Color = Color3.fromRGB(255, 120, 60) },
	CoinsSmall = { Title = "Coin Pouch", Desc = "Scales with your best sale", Price = 49, Color = Color3.fromRGB(255, 220, 100) },
	CoinsMedium = { Title = "Coin Chest", Desc = "5x a Coin Pouch", Price = 199, Color = Color3.fromRGB(255, 200, 70) },
	CoinsLarge = { Title = "Coin Vault", Desc = "25x a Coin Pouch", Price = 799, Color = Color3.fromRGB(255, 180, 40) },
	StarterPack = { Title = "Starter Pack", Desc = "Frost Owl pet + 30 min 2x + 5,000 coins", Price = 99, Color = Color3.fromRGB(120, 220, 255) },
}

Config.StarterPackHours = 48

-- Zones: ShardValue = shards per orb. Cost = coins to unlock.
Config.Zones = {
	{ Name = "Sunset Meadow", Cost = 0, ShardValue = 1, Orbs = 45, Color = Color3.fromRGB(255, 190, 90) },
	{ Name = "Crystal Caves", Cost = 2500, ShardValue = 7, Orbs = 45, Color = Color3.fromRGB(90, 230, 255) },
	{ Name = "Aurora Peak", Cost = 60000, ShardValue = 45, Orbs = 45, Color = Color3.fromRGB(140, 255, 170) },
	{ Name = "Starfall Rift", Cost = 1500000, ShardValue = 320, Orbs = 45, Color = Color3.fromRGB(210, 120, 255) },
}

Config.Bags = {
	{ Name = "Pouch", Capacity = 25, Cost = 0 },
	{ Name = "Satchel", Capacity = 90, Cost = 350 },
	{ Name = "Backpack", Capacity = 300, Cost = 2800 },
	{ Name = "Glow Crate", Capacity = 1100, Cost = 24000 },
	{ Name = "Vault Pack", Capacity = 4500, Cost = 210000 },
	{ Name = "Nebula Sack", Capacity = 22000, Cost = 2600000 },
	{ Name = "Singularity", Capacity = 120000, Cost = 40000000 },
}

Config.Magnets = {
	{ Name = "Hands", Radius = 6, Cost = 0 },
	{ Name = "Tiny Magnet", Radius = 9, Cost = 500 },
	{ Name = "Magnet", Radius = 13, Cost = 6000 },
	{ Name = "Super Magnet", Radius = 18, Cost = 80000 },
	{ Name = "Gravity Well", Radius = 25, Cost = 1200000 },
	{ Name = "Event Horizon", Radius = 34, Cost = 25000000 },
}

-- Pets are bought directly (no random eggs). Up to 3 equipped; multipliers multiply.
Config.Pets = {
	{ Name = "Ember Fox", Mult = 1.15, Cost = 1500, Color = Color3.fromRGB(255, 120, 50) },
	{ Name = "Frost Owl", Mult = 1.35, Cost = 20000, Color = Color3.fromRGB(150, 220, 255) },
	{ Name = "Moss Golem", Mult = 1.55, Cost = 120000, Color = Color3.fromRGB(110, 200, 90) },
	{ Name = "Aurora Drake", Mult = 1.9, Cost = 900000, Color = Color3.fromRGB(120, 255, 200) },
	{ Name = "Star Whale", Mult = 2.6, Cost = 12000000, Color = Color3.fromRGB(200, 140, 255) },
	{ Name = "Void Phoenix", Mult = 3.5, Cost = 150000000, Color = Color3.fromRGB(255, 90, 200) },
}
Config.MaxEquippedPets = 3

Config.RebirthBaseCost = 75000
Config.RebirthBonus = 0.5 -- +50% coins per rebirth

function Config.rebirthCost(rebirths: number): number
	return math.floor(Config.RebirthBaseCost * (rebirths + 1) ^ 1.7)
end

Config.DailyRewards = { 250, 500, 1000, 2000, 4000, 7500, 15000 }

-- Free rewards (RewardsService): playtime gifts this session + 7-day login streak.
-- Keep these well below the Robux packs so paying still feels worth it.
Config.Rewards = {
	Currency = "Coins",
	Playtime = { { Minutes = 2, Amount = 300 }, { Minutes = 5, Amount = 800 }, { Minutes = 10, Boost = "Coins2x", Seconds = 300 }, { Minutes = 15, Amount = 2000 }, { Minutes = 25, Amount = 5000 }, { Minutes = 40, Boost = "Coins2x", Seconds = 900 } },
	Daily = nil -- Glowfall has its own daily chest,
}

-- Redeem codes (Settings > code box). Codes are case-insensitive, one use per player.
-- Add new ones for updates/milestones and post them on your group/socials.
Config.Codes = { LAUNCH = 1000, GLOW = 500 }

-- Badge IDs from the Creator Dashboard (Associated Items > Badges). 0 = not created yet (skipped).
Config.Badges = { Welcome = 0, FirstSell = 0, FirstRebirth = 0, CrystalCaves = 0 }

return Config
