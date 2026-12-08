--!strict
-- One place that defines every RemoteEvent / RemoteFunction.
-- The server creates them; clients wait for them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local EVENT_NAMES = {
	"Launch", -- client -> server: (charge: number)
	"LaunchStarted", -- server -> client: ()
	"LaunchResult", -- server -> client: (result table)
	"DataChanged", -- server -> client: (data table)
	"Notify", -- server -> client: (message: string)
}

local FUNCTION_NAMES = {
	"BuyUpgrade", -- client -> server: (upgradeId) -> (ok, message)
	"GetData", -- client -> server: () -> data
}

local Remotes: { [string]: any } = {}

if RunService:IsServer() then
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, name in EVENT_NAMES do
		local remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = folder
		Remotes[name] = remote
	end
	for _, name in FUNCTION_NAMES do
		local remote = Instance.new("RemoteFunction")
		remote.Name = name
		remote.Parent = folder
		Remotes[name] = remote
	end
	folder.Parent = ReplicatedStorage
else
	local folder = ReplicatedStorage:WaitForChild("Remotes")
	for _, name in EVENT_NAMES do
		Remotes[name] = folder:WaitForChild(name)
	end
	for _, name in FUNCTION_NAMES do
		Remotes[name] = folder:WaitForChild(name)
	end
end

return Remotes
