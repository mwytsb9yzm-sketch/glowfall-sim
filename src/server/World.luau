-- Glowfall world builder: four zones, each with its own palette and mood.
-- Lighting notes:
--  * Every bright area is motivated by a visible source (lanterns, crystals,
--    the aurora, the planet), so the light feels believable.
--  * The Altar, the money spot, gets the strongest light plus rim lights
--    behind it, so it's the first thing the eye lands on (focal point).
--  * Each zone's grade gets cooler and more saturated as you progress, so
--    players can feel they've gone somewhere new and worth paying for.
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local MapKit = require(script.Parent.MapKit)

local World = {}

local ZONE_SPACING = 140
local HALF = 55
local rng = Random.new()

local function zoneCenter(i: number): number
	return (i - 1) * ZONE_SPACING
end

local function tree(pos: Vector3, leaf: Color3, scale: number)
	local m = MapKit.model("Tree")
	MapKit.part({ Size = Vector3.new(1.6, 9, 1.6) * scale, Position = pos + Vector3.new(0, 4.5 * scale, 0), Color = Color3.fromRGB(105, 70, 50), Material = Enum.Material.Wood, Parent = m })
	for i = 1, 4 do
		local offset = Vector3.new(rng:NextNumber(-2.4, 2.4), 8.5 + i * 1.5, rng:NextNumber(-2.4, 2.4)) * scale
		MapKit.part({
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * (7.5 - i * 1.1) * scale,
			Position = pos + offset,
			Color = leaf:Lerp(Color3.fromRGB(255, 210, 130), i * 0.07),
			Material = Enum.Material.LeafyGrass,
			CastShadow = i <= 2,
			Parent = m,
		})
	end
end

local function lantern(pos: Vector3, color: Color3)
	MapKit.part({ Size = Vector3.new(0.6, 8, 0.6), Position = pos + Vector3.new(0, 4, 0), Color = Color3.fromRGB(40, 35, 45), Material = Enum.Material.Metal })
	local bulb = MapKit.neon({ Size = Vector3.new(1.4, 1.8, 1.4), Position = pos + Vector3.new(0, 8.6, 0), Color = color }, 1.4, 16)
	MapKit.part({ Size = Vector3.new(2, 0.4, 2), Position = pos + Vector3.new(0, 9.7, 0), Color = Color3.fromRGB(40, 35, 45), Material = Enum.Material.Metal })
	bulb.CastShadow = false
end

local function crystal(pos: Vector3, color: Color3, height: number)
	for i = 1, 3 do
		local h = height * rng:NextNumber(0.5, 1)
		local p = MapKit.neon({
			Size = Vector3.new(1.4, h, 1.4),
			CFrame = CFrame.new(pos + Vector3.new(rng:NextNumber(-1.5, 1.5), h / 2 - 0.5, rng:NextNumber(-1.5, 1.5)))
				* CFrame.Angles(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 6), rng:NextNumber(-0.4, 0.4)),
			Color = color,
			Transparency = 0.15,
		}, (i == 1 and rng:NextNumber() < 0.5) and 2.2 or 0, 18)
		p.CastShadow = false
	end
end

local function stand(pos: Vector3, title: string, color: Color3, panel: string, facing: number)
	local m = MapKit.model(title)
	local cf = CFrame.new(pos) * CFrame.Angles(0, math.rad(facing), 0)
	MapKit.part({ Size = Vector3.new(16, 1, 12), CFrame = cf * CFrame.new(0, 0.5, 0), Color = Color3.fromRGB(90, 70, 60), Material = Enum.Material.WoodPlanks, Parent = m })
	local counter = MapKit.part({ Size = Vector3.new(12, 3.5, 2.5), CFrame = cf * CFrame.new(0, 2.75, -3), Color = color:Lerp(Color3.new(0, 0, 0), 0.35), Material = Enum.Material.WoodPlanks, Parent = m })
	MapKit.neon({ Size = Vector3.new(12.2, 0.3, 2.7), CFrame = cf * CFrame.new(0, 4.6, -3), Color = color, Parent = m }, 1.5, 12)
	for _, x in { -7, 7 } do
		for _, z in { -5, 5 } do
			MapKit.part({ Size = Vector3.new(0.8, 10, 0.8), CFrame = cf * CFrame.new(x, 5.5, z), Color = Color3.fromRGB(70, 50, 40), Material = Enum.Material.Wood, Parent = m })
		end
	end
	-- striped awning
	for i = 0, 7 do
		MapKit.part({
			Size = Vector3.new(2, 0.4, 13),
			CFrame = cf * CFrame.new(-7 + i * 2 + 1, 10.8, 0) * CFrame.Angles(math.rad(8), 0, 0),
			Color = (i % 2 == 0) and color or Color3.fromRGB(250, 245, 235),
			Material = Enum.Material.Fabric,
			Parent = m,
		})
	end
	local signPart = MapKit.part({ Size = Vector3.new(12, 2.6, 0.4), CFrame = cf * CFrame.new(0, 12.6, -6), Color = Color3.fromRGB(30, 25, 40), Parent = m })
	MapKit.sign(signPart, title, color, Enum.NormalId.Front)
	MapKit.sign(signPart, title, color, Enum.NormalId.Back)
	-- rim light behind the sign so its silhouette glows
	local rim = MapKit.part({ Size = Vector3.new(1, 1, 1), CFrame = cf * CFrame.new(0, 13, -3), Transparency = 1, CanCollide = false, Parent = m })
	MapKit.light(rim, "Spot", color, 4, 20, { Face = Enum.NormalId.Front, Angle = 70 })

	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = title
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Panel", panel)
	prompt.Parent = counter
	MapKit.highlight(counter, color, 0.9)
	return m
end

local function buildMeadow(c: number)
	local col = Config.Zones[1].Color
	MapKit.part({ Size = Vector3.new(HALF * 2 + 10, 4, HALF * 2 + 10), Position = Vector3.new(0, -2.2, c), Color = Color3.fromRGB(110, 150, 60), Material = Enum.Material.Grass })
	-- real terrain grass on top (blades + soft edges read far better than a flat part)
	pcall(function()
		local terrain = workspace.Terrain
		terrain:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(128, 160, 72))
		terrain:FillBlock(CFrame.new(0, -1, c), Vector3.new(HALF * 2 + 8, 2, HALF * 2 + 8), Enum.Material.Grass)
	end)
	MapKit.motes(Vector3.new(0, 6, c), Vector3.new(HALF * 2, 8, HALF * 2), Color3.fromRGB(255, 230, 140), 18)
	-- winding path
	for i = 0, 10 do
		MapKit.part({ Size = Vector3.new(9, 0.2, 12), Position = Vector3.new(math.sin(i * 0.7) * 6, 0.1, c - HALF + i * 11), Rotation = Vector3.new(0, math.deg(math.cos(i * 0.7) * 0.4), 0), Color = Color3.fromRGB(190, 160, 120), Material = Enum.Material.Cobblestone })
	end
	for _ = 1, 16 do
		local x = rng:NextNumber(-HALF + 3, HALF - 3)
		local z = c + rng:NextNumber(-HALF + 3, HALF - 3)
		if math.abs(x) > 14 then
			tree(Vector3.new(x, 0, z), Color3.fromRGB(230, 140, 60):Lerp(Color3.fromRGB(110, 170, 70), rng:NextNumber()), rng:NextNumber(0.8, 1.3))
		end
	end
	for i = 0, 8 do
		lantern(Vector3.new(i % 2 == 0 and -9 or 9, 0, c - HALF + 6 + i * 12), Color3.fromRGB(255, 180, 90))
	end
	-- glowing flowers
	for _ = 1, 60 do
		local p = MapKit.neon({ Size = Vector3.new(0.6, 0.6, 0.6), Shape = Enum.PartType.Ball, Position = Vector3.new(rng:NextNumber(-HALF, HALF), 0.4, c + rng:NextNumber(-HALF, HALF)), Color = Color3.fromHSV(rng:NextNumber(0.75, 1), 0.5, 1), CanCollide = false }, 0)
		p.CastShadow = false
	end
	-- distant hills for silhouette depth
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		MapKit.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * rng:NextNumber(70, 110), Position = Vector3.new(math.cos(a) * 160, -30, c + math.sin(a) * 160 - 40), Color = Color3.fromRGB(95, 120, 90), Material = Enum.Material.Grass, CanCollide = false })
	end
	return col
end

local function buildCaves(c: number)
	local col = Config.Zones[2].Color
	MapKit.part({ Size = Vector3.new(HALF * 2 + 10, 4, HALF * 2 + 10), Position = Vector3.new(0, -2, c), Color = Color3.fromRGB(55, 60, 80), Material = Enum.Material.Slate })
	for side = -1, 1, 2 do
		for i = 0, 6 do
			MapKit.part({ Size = Vector3.new(14, rng:NextNumber(30, 50), 18), Position = Vector3.new(side * (HALF + 4), 12, c - HALF + i * 18), Rotation = Vector3.new(0, rng:NextNumber(-10, 10), side * 6), Color = Color3.fromRGB(70, 70, 95), Material = Enum.Material.Rock })
		end
	end
	-- arches overhead frame the space like a set
	for i = 0, 3 do
		MapKit.part({ Size = Vector3.new(HALF * 2 + 20, 6, 8), Position = Vector3.new(0, 34, c - 40 + i * 27), Color = Color3.fromRGB(60, 60, 85), Material = Enum.Material.Rock })
	end
	for _ = 1, 26 do
		local x = rng:NextNumber(-HALF + 4, HALF - 4)
		if math.abs(x) > 8 then
			crystal(Vector3.new(x, 0, c + rng:NextNumber(-HALF + 4, HALF - 4)), rng:NextNumber() > 0.4 and col or Color3.fromRGB(190, 110, 255), rng:NextNumber(4, 11))
		end
	end
	return col
end

local function buildPeak(c: number)
	local col = Config.Zones[3].Color
	MapKit.part({ Size = Vector3.new(HALF * 2 + 10, 4, HALF * 2 + 10), Position = Vector3.new(0, -2, c), Color = Color3.fromRGB(230, 240, 255), Material = Enum.Material.Snow })
	for _ = 1, 18 do
		local x = rng:NextNumber(-HALF + 4, HALF - 4)
		local z = c + rng:NextNumber(-HALF + 4, HALF - 4)
		if math.abs(x) > 8 then
			local h = rng:NextNumber(8, 18)
			MapKit.part({ Size = Vector3.new(3, h, 3), Position = Vector3.new(x, h / 2 - 1, z), Rotation = Vector3.new(rng:NextNumber(-8, 8), rng:NextNumber(0, 90), rng:NextNumber(-8, 8)), Color = Color3.fromRGB(170, 220, 255), Material = Enum.Material.Ice, Transparency = 0.2 })
		end
	end
	-- mountains behind for scale
	for i = -2, 2 do
		MapKit.part({ ClassName = "WedgePart", Size = Vector3.new(60, 90, 60), Position = Vector3.new(i * 55, 40, c + 110), Rotation = Vector3.new(0, 180, 0), Color = Color3.fromRGB(200, 215, 235), Material = Enum.Material.Snow, CanCollide = false })
	end
	-- aurora ribbons: the motivated cool light of this zone
	for band = 0, 2 do
		local bandColor = band == 1 and Color3.fromRGB(255, 120, 220) or col
		for i = 0, 14 do
			local p = MapKit.neon({
				Size = Vector3.new(14, 26, 0.4),
				Position = Vector3.new(-98 + i * 14, 85 + math.sin(i * 0.6 + band) * 8, c + 40 + band * 22),
				Rotation = Vector3.new(0, math.sin(i * 0.5) * 25, 0),
				Color = bandColor,
				Transparency = 0.55,
				CanCollide = false,
			}, 0)
			p.CastShadow = false
		end
	end
	local snow = MapKit.part({ Size = Vector3.new(HALF * 2, 1, HALF * 2), Position = Vector3.new(0, 60, c), Transparency = 1, CanCollide = false })
	MapKit.particles(snow, Color3.new(1, 1, 1), 40, { Lifetime = NumberRange.new(6, 9), Speed = NumberRange.new(6, 9), SpreadAngle = Vector2.new(15, 15), EmissionDirection = Enum.NormalId.Bottom, LightEmission = 0.3, Size = NumberSequence.new(0.25) })
	return col
end

local function buildRift(c: number)
	local col = Config.Zones[4].Color
	MapKit.part({ Size = Vector3.new(HALF * 2 + 10, 4, HALF * 2 + 10), Position = Vector3.new(0, -2, c), Color = Color3.fromRGB(30, 20, 50), Material = Enum.Material.Glass, Reflectance = 0.15 })
	for i = -5, 5 do
		local a = MapKit.neon({ Size = Vector3.new(0.3, 0.1, HALF * 2), Position = Vector3.new(i * 10, 0.05, c), Color = col, Transparency = 0.4, CanCollide = false }, 0)
		a.CastShadow = false
		local b = MapKit.neon({ Size = Vector3.new(HALF * 2, 0.1, 0.3), Position = Vector3.new(0, 0.05, c + i * 10), Color = col, Transparency = 0.4, CanCollide = false }, 0)
		b.CastShadow = false
	end
	-- floating islands
	for _ = 1, 10 do
		local pos = Vector3.new(rng:NextNumber(-140, 140), rng:NextNumber(20, 70), c + rng:NextNumber(-120, 120))
		if math.abs(pos.X) > 70 or pos.Y > 45 then
			local s = rng:NextNumber(10, 24)
			MapKit.part({ Shape = Enum.PartType.Ball, Size = Vector3.new(s, s * 0.7, s), Position = pos, Color = Color3.fromRGB(70, 50, 90), Material = Enum.Material.Rock, CanCollide = false })
			MapKit.neon({ Size = Vector3.new(s * 0.6, 0.5, s * 0.6), Position = pos - Vector3.new(0, s * 0.33, 0), Color = col, CanCollide = false }, 0)
		end
	end
	-- a ringed planet: the big focal shape on the horizon
	MapKit.part({ Shape = Enum.PartType.Ball, Size = Vector3.one * 90, Position = Vector3.new(60, 110, c + 220), Color = Color3.fromRGB(255, 140, 120), Material = Enum.Material.SmoothPlastic, CanCollide = false })
	local ring = MapKit.neon({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(1, 160, 160), Position = Vector3.new(60, 110, c + 220), Rotation = Vector3.new(0, 0, 70), Color = Color3.fromRGB(255, 210, 160), Transparency = 0.6, CanCollide = false }, 0)
	ring.CastShadow = false
	local stars = MapKit.part({ Size = Vector3.new(200, 1, 200), Position = Vector3.new(0, 90, c), Transparency = 1, CanCollide = false })
	MapKit.particles(stars, Color3.fromRGB(230, 200, 255), 30, { Lifetime = NumberRange.new(4, 6), Speed = NumberRange.new(0.2, 0.5), Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 0.5), NumberSequenceKeypoint.new(1, 0) }) })
	return col
end

local BUILDERS = { buildMeadow, buildCaves, buildPeak, buildRift }

local GRADES = {
	{ Tint = Color3.fromRGB(255, 240, 225), Saturation = 0.2, Contrast = 0.12, Brightness = 0.02, AtmoColor = Color3.fromRGB(255, 200, 170), AtmoDecay = Color3.fromRGB(120, 90, 170), Density = 0.32, Haze = 1.6, Exposure = 0 },
	{ Tint = Color3.fromRGB(215, 240, 255), Saturation = 0.3, Contrast = 0.2, Brightness = -0.02, AtmoColor = Color3.fromRGB(90, 140, 200), AtmoDecay = Color3.fromRGB(40, 30, 90), Density = 0.45, Haze = 2.4, Exposure = -0.3 },
	{ Tint = Color3.fromRGB(230, 250, 255), Saturation = 0.25, Contrast = 0.15, Brightness = 0.03, AtmoColor = Color3.fromRGB(200, 230, 255), AtmoDecay = Color3.fromRGB(110, 150, 220), Density = 0.38, Haze = 1.2, Exposure = 0.1 },
	{ Tint = Color3.fromRGB(240, 220, 255), Saturation = 0.4, Contrast = 0.22, Brightness = 0, AtmoColor = Color3.fromRGB(150, 90, 220), AtmoDecay = Color3.fromRGB(40, 10, 70), Density = 0.42, Haze = 2, Exposure = -0.2 },
}

function World.build()
	local result = { Zones = {}, Gates = {} }
	local orbFolder = MapKit.folder("Orbs", workspace)

	for i, zoneDef in Config.Zones do
		local c = zoneCenter(i)
		local col = BUILDERS[i](c)
		MapKit.zone(zoneDef.Name, CFrame.new(0, 50, c), Vector3.new(HALF * 2 + 20, 140, HALF * 2 + 30), GRADES[i])

		-- orbs
		local folder = MapKit.folder(zoneDef.Name, orbFolder)
		local orbs = {}
		for n = 1, zoneDef.Orbs do
			local orb = MapKit.part({
				Name = "Orb",
				Shape = Enum.PartType.Ball,
				Size = Vector3.one * 1.6,
				Material = Enum.Material.Neon,
				Color = col,
				CanCollide = false,
				CanQuery = false,
				CanTouch = false,
				CastShadow = false,
				Position = Vector3.new(0, -100, 0),
				Parent = folder,
			})
			if n % 9 == 0 then
				MapKit.particles(orb, col, 2, { Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(0.5, 1) })
			end
			table.insert(orbs, orb)
		end
		result.Zones[i] = { Orbs = orbs, Center = c }

		-- gate + bridge into this zone
		if i > 1 then
			local z = c - ZONE_SPACING / 2
			MapKit.part({ Size = Vector3.new(24, 4, ZONE_SPACING - HALF * 2 - 2), Position = Vector3.new(0, -2, z), Color = Color3.fromRGB(80, 70, 90), Material = Enum.Material.Cobblestone })
			for side = -1, 1, 2 do
				MapKit.neon({ Size = Vector3.new(0.6, 0.6, ZONE_SPACING - HALF * 2 - 2), Position = Vector3.new(side * 12, 0.3, z), Color = col }, 1, 12)
			end
			MapKit.neon({ Size = Vector3.new(60, 1, 30), Position = Vector3.new(0, -60, z), Color = col, Transparency = 0.3, CanCollide = false }, 3, 60)
			local gate = MapKit.part({
				Name = "Gate" .. i,
				Size = Vector3.new(24, 16, 1),
				Position = Vector3.new(0, 8, z),
				Color = col,
				Material = Enum.Material.ForceField,
				Transparency = 0.1,
			})
			gate:SetAttribute("ZoneIndex", i)
			local post = MapKit.part({ Size = Vector3.new(26, 3, 2), Position = Vector3.new(0, 17.5, z), Color = Color3.fromRGB(40, 35, 55), Material = Enum.Material.Slate })
			MapKit.sign(post, zoneDef.Name .. "  -  " .. tostring(zoneDef.Cost) .. " coins", col, Enum.NormalId.Back)
			MapKit.sign(post, zoneDef.Name, col, Enum.NormalId.Front)
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Unlock"
			prompt.ObjectText = zoneDef.Name
			prompt.HoldDuration = 0.4
			prompt.MaxActivationDistance = 12
			prompt.RequiresLineOfSight = false
			prompt.Parent = gate
			result.Gates[i] = { Part = gate, Prompt = prompt }
		end
	end

	function result.respawnOrb(zoneIndex: number, orb: BasePart)
		local c = result.Zones[zoneIndex].Center
		orb.Position = Vector3.new(rng:NextNumber(-HALF + 3, HALF - 3), rng:NextNumber(1.6, 3), c + rng:NextNumber(-HALF + 3, HALF - 3))
	end
	for zi, zone in result.Zones do
		for _, orb in zone.Orbs do
			result.respawnOrb(zi, orb)
		end
	end

	-- Hub: spawn, altar, shops ------------------------------------------------
	local spawnPad = MapKit.part({ ClassName = "SpawnLocation", Size = Vector3.new(12, 1, 12), Position = Vector3.new(0, 0.5, -42), Color = Color3.fromRGB(255, 200, 120), Material = Enum.Material.Marble }) :: SpawnLocation
	spawnPad.Duration = 0
	local decal = spawnPad:FindFirstChildOfClass("Decal")
	if decal then
		decal:Destroy()
	end

	local altarBase = MapKit.part({ ClassName = "Part", Shape = Enum.PartType.Cylinder, Size = Vector3.new(3, 18, 18), Position = Vector3.new(0, 1.5, -12), Rotation = Vector3.new(0, 0, 90), Color = Color3.fromRGB(235, 220, 200), Material = Enum.Material.Marble })
	MapKit.neon({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.4, 18.6, 18.6), Position = Vector3.new(0, 3.1, -12), Rotation = Vector3.new(0, 0, 90), Color = Color3.fromRGB(255, 200, 110) }, 0)
	local altar = MapKit.part({ Name = "SellAltar", Size = Vector3.new(20, 8, 20), Position = Vector3.new(0, 3, -12), Transparency = 1, CanCollide = false })
	local gem = MapKit.neon({ Size = Vector3.new(4, 7, 4), Position = Vector3.new(0, 10, -12), Rotation = Vector3.new(45, 0, 45), Color = Color3.fromRGB(255, 210, 120), CanCollide = false }, 3, 36)
	local gemLight = gem:FindFirstChildOfClass("PointLight")
	if gemLight then
		gemLight.Shadows = true -- the one hero light that casts shadows
	end
	for k = 0, 3 do
		local a = k / 4 * math.pi * 2 + 0.4
		MapKit.beam(Vector3.new(math.cos(a) * 3, 60, -12 + math.sin(a) * 3), Vector3.new(math.cos(a) * 1.5, 4, -12 + math.sin(a) * 1.5), Color3.fromRGB(255, 220, 150), 6, 0.7)
	end
	MapKit.spinner(gem, Vector3.new(0, 0.8, 0))
	MapKit.particles(gem, Color3.fromRGB(255, 220, 140), 20)
	MapKit.billboard(altarBase, "SELL ALTAR\nstep on to sell", Color3.fromRGB(255, 220, 140), Vector2.new(10, 3), 12)
	-- rim lights around the altar (three-point setup for the hero object)
	for k = 0, 1 do
		local a = k / 2 * math.pi * 2
		local holder = MapKit.part({ Size = Vector3.one, Position = Vector3.new(math.cos(a) * 14, 1, -12 + math.sin(a) * 14), Transparency = 1, CanCollide = false })
		MapKit.light(holder, "Spot", k == 0 and Color3.fromRGB(255, 190, 120) or Color3.fromRGB(170, 130, 255), 3, 30, { Face = Enum.NormalId.Top, Angle = 50 })
	end
	result.Altar = altar

	stand(Vector3.new(-30, 0, -34), "UPGRADES", Color3.fromRGB(255, 160, 60), "Upgrades", 45)
	stand(Vector3.new(30, 0, -34), "PET SHOP", Color3.fromRGB(110, 210, 255), "Pets", -45)
	stand(Vector3.new(-38, 0, 14), "REBIRTH", Color3.fromRGB(210, 120, 255), "Rebirth", 90)
	stand(Vector3.new(38, 0, 14), "STORE", Color3.fromRGB(255, 210, 70), "Store", -90)

	-- invisible boundary
	local length = (#Config.Zones - 1) * ZONE_SPACING + HALF * 2 + 20
	local midZ = (#Config.Zones - 1) * ZONE_SPACING / 2
	for side = -1, 1, 2 do
		MapKit.part({ Size = Vector3.new(2, 120, length), Position = Vector3.new(side * (HALF + 6), 60, midZ), Transparency = 1 })
	end
	MapKit.part({ Size = Vector3.new(HALF * 2 + 14, 120, 2), Position = Vector3.new(0, 60, -HALF - 6), Transparency = 1 })
	MapKit.part({ Size = Vector3.new(HALF * 2 + 14, 120, 2), Position = Vector3.new(0, 60, (#Config.Zones - 1) * ZONE_SPACING + HALF + 6), Transparency = 1 })

	-- Establishing shots: wide, then push in on the money spot, then tease the
	-- zones you can unlock (the "promise" of the game in 15 seconds).
	MapKit.cameraShot(1, CFrame.lookAt(Vector3.new(70, 45, -95), Vector3.new(0, 5, -10)), CFrame.lookAt(Vector3.new(30, 20, -55), Vector3.new(0, 8, -12)), 5, "Collect glowing shards...")
	MapKit.cameraShot(2, CFrame.lookAt(Vector3.new(-14, 4, -28), Vector3.new(0, 9, -12)), CFrame.lookAt(Vector3.new(14, 6, -26), Vector3.new(0, 9, -12)), 3.5, "...sell them at the Altar for coins")
	MapKit.cameraShot(3, CFrame.lookAt(Vector3.new(-40, 10, zoneCenter(2) - 40), Vector3.new(0, 5, zoneCenter(2))), CFrame.lookAt(Vector3.new(-20, 14, zoneCenter(2) - 10), Vector3.new(10, 6, zoneCenter(2) + 20)), 3.5, "Unlock the Crystal Caves")
	MapKit.cameraShot(4, CFrame.lookAt(Vector3.new(0, 8, zoneCenter(3) - 30), Vector3.new(0, 20, zoneCenter(3) + 40)), CFrame.lookAt(Vector3.new(0, 14, zoneCenter(3) - 10), Vector3.new(0, 80, zoneCenter(3) + 50)), 3.5, "Climb to Aurora Peak")
	MapKit.cameraShot(5, CFrame.lookAt(Vector3.new(-50, 30, zoneCenter(4) - 50), Vector3.new(60, 100, zoneCenter(4) + 220)), CFrame.lookAt(Vector3.new(-20, 20, zoneCenter(4)), Vector3.new(60, 110, zoneCenter(4) + 220)), 4, "...and reach the Starfall Rift")

	return result
end

return World
