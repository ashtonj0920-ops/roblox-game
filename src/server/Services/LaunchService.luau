--!strict
-- The core loop: player charges a launch -> server ragdolls and flings them ->
-- server tracks the flight -> pays out cash by distance -> respawns them.
-- Everything that affects money happens on the server so exploiters can't fake it.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Format = require(ReplicatedStorage.Shared.Format)
local DataService = require(script.Parent.DataService)
local MonetizationService = require(script.Parent.MonetizationService)
local Ragdoll = require(script.Parent.Ragdoll)

local LaunchService = {}

local flying: { [Player]: boolean } = {}
local friendCache: { [string]: boolean } = {}

local function isFriends(a: Player, b: Player): boolean
	local low, high = math.min(a.UserId, b.UserId), math.max(a.UserId, b.UserId)
	local key = low .. ":" .. high
	local cached = friendCache[key]
	if cached ~= nil then
		return cached
	end
	local ok, result = pcall(a.IsFriendsWith, a, b.UserId)
	local friends = ok and result == true
	friendCache[key] = friends
	return friends
end

local function flatDistanceToPad(position: Vector3): number
	local pad = Config.World.PadPosition
	return Vector2.new(position.X - pad.X, position.Z - pad.Z).Magnitude
end

local function getRoot(player: Player): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	if not character then
		return nil, nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") or humanoid.Health <= 0 then
		return nil, nil, nil
	end
	return character, humanoid, root
end

-- Other players standing on the pad when you launch boost your payout.
local function squadBonus(player: Player): (number, number)
	local bonus, count = 0, 0
	for _, other in Players:GetPlayers() do
		if other ~= player and not flying[other] then
			local _, _, root = getRoot(other)
			if root and flatDistanceToPad(root.Position) <= Config.Launch.PadRadius + 4 then
				count += 1
				bonus += Config.Cash.SquadBonusPerPlayer
				if isFriends(player, other) then
					bonus += Config.Cash.FriendExtraBonus
				end
			end
		end
	end
	return math.min(bonus, Config.Cash.MaxSquadBonus), count
end

local function addFlightTrail(character: Model)
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not torso or torso:FindFirstChild("VIPTrail") then
		return -- VIPs already have the rainbow one
	end
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, 0.6, 0)
	a0.Parent = torso
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -0.6, 0)
	a1.Parent = torso
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.6
	trail.Color = ColorSequence.new(Color3.new(1, 1, 1))
	trail.Transparency = NumberSequence.new(0.3, 1)
	trail.Parent = torso
end

local function addGlide(character: Model, glideLevel: number)
	local fraction = math.clamp(glideLevel * Config.GlidePerLevel, 0, 0.9)
	if fraction <= 0 then
		return
	end
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			local attachment = Instance.new("Attachment")
			attachment.Name = "GlideAttachment"
			attachment.Parent = part
			local force = Instance.new("VectorForce")
			force.Name = "Glide"
			force.Attachment0 = attachment
			force.RelativeTo = Enum.ActuatorRelativeTo.World
			force.ApplyAtCenterOfMass = true
			force.Force = Vector3.new(0, part:GetMass() * Workspace.Gravity * fraction, 0)
			force.Parent = part
		end
	end
end

local function flyAndScore(player: Player, character: Model, root: BasePart, startZ: number, squad: number, squadCount: number)
	local settings = Config.Launch
	local startTime = os.clock()
	local stillFor = 0
	local distance = 0

	while true do
		local dt = RunService.Heartbeat:Wait()
		if not player.Parent or not character.Parent or not root.Parent then
			break
		end
		local position = root.Position
		if position.Y > -30 then
			distance = math.max(0, position.Z - startZ)
		end

		local elapsed = os.clock() - startTime
		if elapsed > 0.75 and root.AssemblyLinearVelocity.Magnitude < settings.SettleSpeed then
			stillFor += dt
		else
			stillFor = 0
		end

		if stillFor >= settings.SettleTime or elapsed >= settings.MaxFlightTime or position.Y < -30 then
			break
		end
	end

	if not player.Parent then
		flying[player] = nil
		return
	end

	local data = DataService.Get(player)
	if data then
		distance = math.floor(distance)
		local multiplier = 1 + (data.Upgrades.Bonus or 0) * Config.Cash.BonusPerLevel
		if MonetizationService.HasPass(player, "DoubleCash") then
			multiplier *= Config.Cash.DoubleCashMultiplier
		end
		multiplier *= 1 + squad
		local cash = math.floor(distance * Config.Cash.PerStud * multiplier)

		local newBest = distance > data.Best
		if newBest then
			data.Best = distance
		end
		data.Cash += cash
		data.TotalLaunches += 1
		data.TotalDistance += distance
		DataService.Push(player)

		Remotes.LaunchResult:FireClient(player, {
			Distance = distance,
			Cash = cash,
			NewBest = newBest,
			SquadBonus = squad,
			SquadCount = squadCount,
		})

		if newBest and distance >= 500 then
			for _, other in Players:GetPlayers() do
				if other ~= player then
					Remotes.Notify:FireClient(other, `{player.DisplayName} just flew {Format.short(distance)} studs!`)
				end
			end
		end
	end

	task.wait(settings.RespawnDelay)
	if player.Parent then
		player:LoadCharacter()
	end
	flying[player] = nil
end

local function onLaunch(player: Player, charge: any)
	if typeof(charge) ~= "number" or charge ~= charge then
		return
	end
	if flying[player] then
		return
	end
	local data = DataService.Get(player)
	local character, _, root = getRoot(player)
	if not data or not character or not root then
		return
	end
	if flatDistanceToPad(root.Position) > Config.Launch.PadRadius + 4 then
		Remotes.Notify:FireClient(player, "Stand on the glowing launch pad first!")
		return
	end

	flying[player] = true
	charge = math.clamp(charge, Config.Launch.MinCharge, 1)

	local mega = false
	if data.MegaLaunches > 0 then
		data.MegaLaunches -= 1
		mega = true
		DataService.Push(player)
	end

	local squad, squadCount = squadBonus(player)
	local speed = Config.getLaunchSpeed(data.Upgrades.Power or 0, charge, mega)
	local angle = math.rad(Config.Launch.AngleDegrees)
	local direction = Vector3.new(0, math.sin(angle), math.cos(angle))

	-- Line up on the pad facing down the track.
	local pad = Config.World.PadPosition
	local startPosition = Vector3.new(root.Position.X, pad.Y + 4, root.Position.Z)
	character:PivotTo(CFrame.lookAt(startPosition, startPosition + Vector3.new(0, 0, 1)))

	-- Server owns the physics from here, so the flight (and payout) can't be faked.
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") and part:CanSetNetworkOwnership() then
			part:SetNetworkOwner(nil)
		end
	end

	Ragdoll.Enable(character)
	addFlightTrail(character)
	addGlide(character, data.Upgrades.Glide or 0)

	local spin = Vector3.new(math.random() * 8 - 4, math.random() * 4 - 2, math.random() * 8 - 4)
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") then
			if part:CanSetNetworkOwnership() then
				part:SetNetworkOwner(nil)
			end
			part.AssemblyLinearVelocity = direction * speed
			part.AssemblyAngularVelocity = spin
		end
	end

	Remotes.LaunchStarted:FireClient(player, { Mega = mega, StartZ = root.Position.Z })
	task.spawn(flyAndScore, player, character, root, root.Position.Z, squad, squadCount)
end

function LaunchService.Start()
	Remotes.Launch.OnServerEvent:Connect(onLaunch)
	Players.PlayerRemoving:Connect(function(player)
		flying[player] = nil
	end)
end

return LaunchService
