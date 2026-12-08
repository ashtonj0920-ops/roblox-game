--!strict
-- Game passes (one-time buys) and developer products (buy again and again).
-- Pass ownership is stored as player attributes like "Pass_DoubleCash" so any
-- script (server or client) can check it with player:GetAttribute(...).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Format = require(ReplicatedStorage.Shared.Format)
local DataService = require(script.Parent.DataService)

local MonetizationService = {}

local function passKeyForId(passId: number): string?
	for key, pass in Config.GamePasses do
		if pass.Id ~= 0 and pass.Id == passId then
			return key
		end
	end
	return nil
end

local function productKeyForId(productId: number): string?
	for key, product in Config.DevProducts do
		if product.Id ~= 0 and product.Id == productId then
			return key
		end
	end
	return nil
end

function MonetizationService.HasPass(player: Player, key: string): boolean
	return player:GetAttribute("Pass_" .. key) == true
end

local function applyTrail(player: Player)
	local character = player.Character
	if not character or not MonetizationService.HasPass(player, "VIPTrail") then
		return
	end
	local torso = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	if not torso or torso:FindFirstChild("VIPTrail") then
		return
	end
	local top = Instance.new("Attachment")
	top.Name = "TrailTop"
	top.Position = Vector3.new(0, 0.8, 0)
	top.Parent = torso
	local bottom = Instance.new("Attachment")
	bottom.Name = "TrailBottom"
	bottom.Position = Vector3.new(0, -0.8, 0)
	bottom.Parent = torso

	local trail = Instance.new("Trail")
	trail.Name = "VIPTrail"
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.Lifetime = 1.2
	trail.LightEmission = 0.6
	trail.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 60, 60)),
		ColorSequenceKeypoint.new(0.2, Color3.fromRGB(255, 170, 40)),
		ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 240, 60)),
		ColorSequenceKeypoint.new(0.6, Color3.fromRGB(60, 220, 90)),
		ColorSequenceKeypoint.new(0.8, Color3.fromRGB(60, 140, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(180, 80, 255)),
	})
	trail.Transparency = NumberSequence.new(0, 1)
	trail.Parent = torso
end

local function grantPass(player: Player, key: string)
	player:SetAttribute("Pass_" .. key, true)
	if key == "VIPTrail" then
		applyTrail(player)
	end
end

local function loadPasses(player: Player)
	for key, pass in Config.GamePasses do
		if pass.Id ~= 0 then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.Id)
			if ok and owns then
				grantPass(player, key)
			end
		end
	end
end

local function grantProduct(player: Player, key: string): boolean
	local data = DataService.Get(player)
	if not data then
		return false
	end
	local values = (Config.CashPackValues :: any)[key]
	if values then
		local amount = math.max(values.Minimum, math.floor(data.Best * values.BestDistanceMultiplier))
		DataService.AddCash(player, amount)
		Remotes.Notify:FireClient(player, "Thanks! +" .. Format.cash(amount))
		return true
	elseif key == "MegaLaunch" then
		data.MegaLaunches += Config.MegaLaunchesPerPurchase
		DataService.Push(player)
		Remotes.Notify:FireClient(player, `+{Config.MegaLaunchesPerPurchase} Mega Launches loaded!`)
		return true
	end
	return false
end

local function processReceipt(receipt: { [string]: any }): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player or not DataService.Get(player) then
		-- They left or data isn't ready; Roblox will retry next time they join.
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local receiptId = tostring(receipt.PurchaseId)
	if DataService.HasReceipt(player, receiptId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end

	local key = productKeyForId(receipt.ProductId)
	if not key then
		warn("[Monetization] Unknown product id " .. tostring(receipt.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	if not grantProduct(player, key) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	DataService.AddReceipt(player, receiptId)
	DataService.Save(player)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

function MonetizationService.Start()
	MarketplaceService.ProcessReceipt = processReceipt

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if purchased then
			local key = passKeyForId(passId)
			if key then
				grantPass(player, key)
				Remotes.Notify:FireClient(player, "Unlocked " .. Config.GamePasses[key].Name .. "!")
			end
		end
	end)

	local function onPlayer(player: Player)
		task.spawn(loadPasses, player)
		player.CharacterAdded:Connect(function()
			task.wait(0.5)
			applyTrail(player)
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
end

return MonetizationService
