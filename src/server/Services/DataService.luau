--!strict
-- Loads, saves and hands out each player's data.
-- Saving needs "Enable Studio Access to API Services" turned on in Game Settings
-- when you test in Studio. Without it the game still runs, it just won't save.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

export type PlayerData = {
	Cash: number,
	Best: number,
	TotalLaunches: number,
	TotalDistance: number,
	MegaLaunches: number,
	Upgrades: { [string]: number },
	Receipts: { string }, -- recent purchase ids, so a purchase is never granted twice
}

local STORE_NAME = "PlayerData_v1"
local AUTOSAVE_SECONDS = 120
local MAX_RECEIPTS = 50

local DataService = {}

local store: DataStore? = nil
local profiles: { [Player]: PlayerData } = {}
local loaded: { [Player]: boolean } = {}
local leaderstats: { [Player]: { Cash: NumberValue, Best: NumberValue } } = {}

local function defaultData(): PlayerData
	return {
		Cash = 0,
		Best = 0,
		TotalLaunches = 0,
		TotalDistance = 0,
		MegaLaunches = 0,
		Upgrades = { Power = 0, Glide = 0, Bonus = 0 },
		Receipts = {},
	}
end

-- Fill in any fields that are missing from older saves.
local function reconcile(saved: any): PlayerData
	local data = defaultData()
	if typeof(saved) ~= "table" then
		return data
	end
	for key, value in saved do
		if key == "Upgrades" and typeof(value) == "table" then
			for id, level in value do
				data.Upgrades[id] = level
			end
		elseif (data :: any)[key] ~= nil then
			(data :: any)[key] = value
		end
	end
	return data
end

local function withRetries<T>(label: string, fn: () -> T): (boolean, T?)
	for attempt = 1, 3 do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		warn(`[DataService] {label} failed (attempt {attempt}): {result}`)
		task.wait(attempt)
	end
	return false, nil
end

local function keyFor(player: Player): string
	return "u_" .. player.UserId
end

local function makeLeaderstats(player: Player, data: PlayerData)
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"

	local cash = Instance.new("NumberValue")
	cash.Name = "Cash"
	cash.Value = data.Cash
	cash.Parent = folder

	local best = Instance.new("NumberValue")
	best.Name = "Best"
	best.Value = data.Best
	best.Parent = folder

	folder.Parent = player
	leaderstats[player] = { Cash = cash, Best = best }
end

function DataService.Get(player: Player): PlayerData?
	return profiles[player]
end

-- Call after changing a player's data so the leaderboard and their UI update.
function DataService.Push(player: Player)
	local data = profiles[player]
	if not data then
		return
	end
	local stats = leaderstats[player]
	if stats then
		stats.Cash.Value = math.floor(data.Cash)
		stats.Best.Value = math.floor(data.Best)
	end
	Remotes.DataChanged:FireClient(player, data)
end

function DataService.AddCash(player: Player, amount: number)
	local data = profiles[player]
	if not data then
		return
	end
	data.Cash += math.floor(amount)
	DataService.Push(player)
end

function DataService.HasReceipt(player: Player, receiptId: string): boolean
	local data = profiles[player]
	return data ~= nil and table.find(data.Receipts, receiptId) ~= nil
end

function DataService.AddReceipt(player: Player, receiptId: string)
	local data = profiles[player]
	if not data then
		return
	end
	table.insert(data.Receipts, receiptId)
	while #data.Receipts > MAX_RECEIPTS do
		table.remove(data.Receipts, 1)
	end
end

function DataService.Save(player: Player): boolean
	local data = profiles[player]
	if not data or not store or not loaded[player] then
		return false
	end
	local activeStore = store :: DataStore
	local ok = withRetries("Save " .. player.Name, function()
		activeStore:SetAsync(keyFor(player), data, { player.UserId })
		return true
	end)
	return ok
end

local function onPlayerAdded(player: Player)
	local data = defaultData()
	local didLoad = false

	if store then
		local activeStore = store :: DataStore
		local ok, saved = withRetries("Load " .. player.Name, function()
			return activeStore:GetAsync(keyFor(player))
		end)
		if ok then
			data = reconcile(saved)
			didLoad = true
		else
			-- Don't let a failed load overwrite a real save later.
			warn("[DataService] Could not load data for " .. player.Name .. "; progress this session will not save.")
		end
	end

	if not player.Parent then
		return
	end
	profiles[player] = data
	loaded[player] = didLoad
	makeLeaderstats(player, data)
	player:SetAttribute("DataLoaded", true)
	DataService.Push(player)
end

local function onPlayerRemoving(player: Player)
	DataService.Save(player)
	profiles[player] = nil
	loaded[player] = nil
	leaderstats[player] = nil
end

function DataService.Start()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[DataService] DataStores unavailable (turn on API access in Game Settings to save in Studio): " .. tostring(result))
	end

	Remotes.GetData.OnServerInvoke = function(player: Player)
		return profiles[player]
	end

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_SECONDS)
			for player in profiles do
				task.spawn(DataService.Save, player)
			end
		end
	end)

	game:BindToClose(function()
		local pending = 0
		for player in profiles do
			pending += 1
			task.spawn(function()
				DataService.Save(player)
				pending -= 1
			end)
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do
			task.wait(0.1)
		end
	end)
end

return DataService
