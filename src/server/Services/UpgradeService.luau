--!strict
-- Spending cash on upgrades. The server checks the price, never the client.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)

local UpgradeService = {}

local function buy(player: Player, upgradeId: any): (boolean, string)
	if typeof(upgradeId) ~= "string" then
		return false, "Invalid upgrade"
	end
	local def = Config.getUpgrade(upgradeId)
	local data = DataService.Get(player)
	if not def or not data then
		return false, "Invalid upgrade"
	end

	local level = data.Upgrades[upgradeId] or 0
	if level >= def.MaxLevel then
		return false, "Already maxed!"
	end
	local cost = Config.getUpgradeCost(upgradeId, level)
	if data.Cash < cost then
		return false, "Not enough cash"
	end

	data.Cash -= cost
	data.Upgrades[upgradeId] = level + 1
	DataService.Push(player)
	return true, `{def.Name} is now level {level + 1}!`
end

function UpgradeService.Start()
	Remotes.BuyUpgrade.OnServerInvoke = buy
end

return UpgradeService
