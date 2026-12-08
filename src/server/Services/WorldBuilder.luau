--!strict
-- Builds the whole map from code: spawn area, launch pad, and a 12,000 stud
-- launch track split into themed zones with distance markers.
-- No models to import. Swap in fancier builds later whenever you want.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local WorldBuilder = {}

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for key, value in props do
		(p :: any)[key] = value
	end
	return p
end

local function billboard(parent: BasePart, text: string, size: UDim2, color: Color3, maxDistance: number)
	local gui = Instance.new("BillboardGui")
	gui.Size = size
	gui.StudsOffset = Vector3.new(0, parent.Size.Y / 2 + 4, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = maxDistance
	gui.LightInfluence = 0

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
	label.Text = text
	label.Parent = gui

	gui.Parent = parent
end

local function clearDefaults()
	-- The default "Baseplate" template ships with a baseplate and spawn we don't want.
	local baseplate = Workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	for _, child in Workspace:GetChildren() do
		if child:IsA("SpawnLocation") then
			child:Destroy()
		end
	end
end

local function buildLobby(world: Folder)
	local pad = Config.World.PadPosition
	local radius = Config.Launch.PadRadius

	-- Big platform everyone spawns on
	part({
		Name = "Lobby",
		Size = Vector3.new(120, 4, 100),
		Position = pad + Vector3.new(0, -2, -20),
		Color = Color3.fromRGB(70, 75, 90),
		Material = Enum.Material.Concrete,
		Parent = world,
	})

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Neutral = true
	spawn.Duration = 0 -- no forcefield bubble
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.Position = pad + Vector3.new(0, 0.5, -45)
	spawn.Color = Color3.fromRGB(90, 95, 110)
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Transparency = 0.5
	spawn.CanCollide = false
	spawn.Parent = world

	-- The launch pad: a glowing disc
	local padPart = part({
		Name = "LaunchPad",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, radius * 2, radius * 2),
		CFrame = CFrame.new(pad + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(255, 170, 40),
		Material = Enum.Material.Neon,
		Parent = world,
	})

	local ring = part({
		Name = "LaunchPadRing",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.8, radius * 2 + 4, radius * 2 + 4),
		CFrame = CFrame.new(pad + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(30, 30, 40),
		Material = Enum.Material.Metal,
		Parent = world,
	})
	ring.CanCollide = false

	-- Arch over the pad with a sign
	for _, side in { -1, 1 } do
		part({
			Name = "ArchPillar",
			Size = Vector3.new(3, 26, 3),
			Position = pad + Vector3.new(side * (radius + 6), 13, 6),
			Color = Color3.fromRGB(40, 40, 52),
			Material = Enum.Material.Metal,
			Parent = world,
		})
	end
	local beam = part({
		Name = "ArchBeam",
		Size = Vector3.new(radius * 2 + 15, 5, 3),
		Position = pad + Vector3.new(0, 27, 6),
		Color = Color3.fromRGB(40, 40, 52),
		Material = Enum.Material.Metal,
		Parent = world,
	})
	billboard(beam, "STAND HERE & LAUNCH!", UDim2.fromOffset(420, 80), Color3.fromRGB(255, 200, 60), 250)

	-- Squad sign
	local squadSign = part({
		Name = "SquadSign",
		Size = Vector3.new(1, 1, 1),
		Transparency = 1,
		CanCollide = false,
		Position = pad + Vector3.new(radius + 14, 4, -6),
		Parent = world,
	})
	billboard(
		squadSign,
		"Launch together for a SQUAD BONUS!\n+10% cash per player on the pad (+20% for friends)",
		UDim2.fromOffset(300, 90),
		Color3.fromRGB(120, 230, 255),
		150
	)

	return padPart
end

local function buildTrack(world: Folder)
	local pad = Config.World.PadPosition
	local length = Config.World.TrackLength
	local width = Config.World.TrackWidth
	local zoneLength = Config.World.ZoneLength
	local zones = Config.World.Zones

	local track = Instance.new("Folder")
	track.Name = "Track"
	track.Parent = world

	local startZ = pad.Z + 30
	local zoneIndex = 0
	local z = startZ
	while z < pad.Z + length do
		zoneIndex += 1
		local zone = zones[((zoneIndex - 1) % #zones) + 1]
		local segment = part({
			Name = "Zone_" .. zone.Name,
			Size = Vector3.new(width, 4, zoneLength),
			Position = Vector3.new(pad.X, pad.Y - 2, z + zoneLength / 2),
			Color = zone.Color,
			Material = zone.Material,
			Parent = track,
		})

		-- Zone entrance sign
		local sign = part({
			Name = "ZoneSign",
			Size = Vector3.new(1, 1, 1),
			Transparency = 1,
			CanCollide = false,
			Position = Vector3.new(pad.X - width / 2 + 10, pad.Y + 20, z + 5),
			Parent = segment,
		})
		billboard(sign, zone.Name:upper(), UDim2.fromOffset(500, 100), Color3.new(1, 1, 1), 1500)

		z += zoneLength
	end

	-- Low side walls so ragdolls don't roll off into the void (most of the time)
	for _, side in { -1, 1 } do
		part({
			Name = "SideWall",
			Size = Vector3.new(4, 8, length),
			Position = Vector3.new(pad.X + side * (width / 2 + 2), pad.Y + 2, startZ + length / 2),
			Color = Color3.fromRGB(50, 50, 60),
			Material = Enum.Material.Metal,
			Transparency = 0.3,
			Parent = track,
		})
	end

	-- Distance markers
	local markers = Instance.new("Folder")
	markers.Name = "Markers"
	markers.Parent = track
	local every = Config.World.MarkerEvery
	for distance = every, length, every do
		local isBig = distance % 500 == 0
		local line = part({
			Name = "Marker_" .. distance,
			Size = Vector3.new(width, 0.2, if isBig then 2 else 0.8),
			Position = Vector3.new(pad.X, pad.Y + 0.1, pad.Z + distance),
			Color = Color3.new(1, 1, 1),
			Material = Enum.Material.Neon,
			Transparency = if isBig then 0 else 0.4,
			CanCollide = false,
			CanQuery = false,
			Parent = markers,
		})
		local post = part({
			Name = "Post",
			Size = Vector3.new(2, if isBig then 14 else 8, 2),
			Position = Vector3.new(pad.X + width / 2 - 6, pad.Y + (if isBig then 7 else 4), pad.Z + distance),
			Color = Color3.fromRGB(255, 255, 255),
			Material = Enum.Material.SmoothPlastic,
			Parent = line,
		})
		billboard(
			post,
			tostring(distance),
			if isBig then UDim2.fromOffset(160, 60) else UDim2.fromOffset(90, 36),
			if isBig then Color3.fromRGB(255, 220, 80) else Color3.new(1, 1, 1),
			if isBig then 900 else 400
		)
	end
end

local function setupLighting()
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 2.5
	Lighting.GlobalShadows = true
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 140, 150)
	if not Lighting:FindFirstChildOfClass("Atmosphere") then
		local atmosphere = Instance.new("Atmosphere")
		atmosphere.Density = 0.25
		atmosphere.Haze = 1
		atmosphere.Parent = Lighting
	end
end

function WorldBuilder.Start()
	clearDefaults()

	local world = Instance.new("Folder")
	world.Name = "World"

	local padPart = buildLobby(world)
	buildTrack(world)
	world.Parent = Workspace

	setupLighting()
	Workspace.Gravity = 196.2
	Workspace.FallenPartsDestroyHeight = -400

	return padPart
end

return WorldBuilder
