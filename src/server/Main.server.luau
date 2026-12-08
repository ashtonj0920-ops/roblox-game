--!strict
-- Server entry point: starts every service in order.

local Services = script.Parent.Services

local WorldBuilder = require(Services.WorldBuilder)
local DataService = require(Services.DataService)
local MonetizationService = require(Services.MonetizationService)
local UpgradeService = require(Services.UpgradeService)
local LaunchService = require(Services.LaunchService)

WorldBuilder.Start()
DataService.Start()
MonetizationService.Start()
UpgradeService.Start()
LaunchService.Start()

print("[Fling Squad] Server ready")
