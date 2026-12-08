--!strict
-- Every number you'll want to tweak while balancing the game lives here.
-- Change a value, save, and Rojo pushes it into Studio instantly.

local Config = {}

Config.GameName = "Fling Squad"

-- Launch physics -------------------------------------------------------------
Config.Launch = {
	BaseSpeed = 120, -- studs/second at Power level 0 and a full charge
	SpeedPerPowerLevel = 22, -- extra speed per Power upgrade
	AngleDegrees = 40, -- launch angle above the ground
	MinCharge = 0.35, -- weakest possible launch (the meter never goes below this)
	ChargeCycleSeconds = 1.1, -- how long the power meter takes to go bottom -> top
	MegaLaunchMultiplier = 1.5, -- speed multiplier for a Mega Launch (paid boost)
	MaxFlightTime = 25, -- safety cap on one flight, in seconds
	SettleSpeed = 3, -- below this speed we consider you "landed"...
	SettleTime = 1.25, -- ...once you've stayed that slow for this long
	RespawnDelay = 2.5, -- seconds to admire your crater before respawning
	PadRadius = 14, -- size of the launch pad
}

-- World layout -----------------------------------------------------------------
Config.World = {
	PadPosition = Vector3.new(0, 0, 0),
	TrackLength = 12000,
	TrackWidth = 220,
	MarkerEvery = 100,
	ZoneLength = 1000,
	Zones = {
		{ Name = "Meadow", Color = Color3.fromRGB(106, 190, 92), Material = Enum.Material.Grass },
		{ Name = "Dusty Dunes", Color = Color3.fromRGB(226, 196, 129), Material = Enum.Material.Sand },
		{ Name = "Frost Flats", Color = Color3.fromRGB(228, 240, 250), Material = Enum.Material.Snow },
		{ Name = "Mushroom Marsh", Color = Color3.fromRGB(120, 92, 160), Material = Enum.Material.Mud },
		{ Name = "Candy Coast", Color = Color3.fromRGB(255, 160, 200), Material = Enum.Material.SmoothPlastic },
		{ Name = "Lava Lands", Color = Color3.fromRGB(70, 40, 36), Material = Enum.Material.Basalt },
		{ Name = "Crystal Canyon", Color = Color3.fromRGB(110, 200, 230), Material = Enum.Material.Glacier },
		{ Name = "Moon Base", Color = Color3.fromRGB(150, 150, 160), Material = Enum.Material.Slate },
	},
}

-- Cash -------------------------------------------------------------------------
Config.Cash = {
	PerStud = 1,
	SquadBonusPerPlayer = 0.10, -- +10% for every other player on the pad when you launch
	FriendExtraBonus = 0.10, -- +10% more if that player is your Roblox friend
	MaxSquadBonus = 0.60,
	BonusPerLevel = 0.15, -- the "Cash Bonus" upgrade
	DoubleCashMultiplier = 2,
}

-- Upgrades -----------------------------------------------------------------------
-- Cost of the next level = BaseCost * Growth ^ currentLevel (a geometric series, finance nerds).
export type UpgradeDef = {
	Id: string,
	Name: string,
	Description: string,
	BaseCost: number,
	Growth: number,
	MaxLevel: number,
}

Config.Upgrades = {
	{
		Id = "Power",
		Name = "Launch Power",
		Description = "Launch faster and farther.",
		BaseCost = 40,
		Growth = 1.32,
		MaxLevel = 40,
	},
	{
		Id = "Glide",
		Name = "Aerodynamics",
		Description = "Fight gravity and hang in the air longer.",
		BaseCost = 150,
		Growth = 1.55,
		MaxLevel = 15,
	},
	{
		Id = "Bonus",
		Name = "Cash Bonus",
		Description = "+15% cash from every launch.",
		BaseCost = 250,
		Growth = 1.5,
		MaxLevel = 25,
	},
} :: { UpgradeDef }

Config.GlidePerLevel = 0.03 -- fraction of gravity cancelled per Aerodynamics level

function Config.getUpgrade(id: string): UpgradeDef?
	for _, def in Config.Upgrades do
		if def.Id == id then
			return def
		end
	end
	return nil
end

function Config.getUpgradeCost(id: string, currentLevel: number): number
	local def = Config.getUpgrade(id)
	if not def then
		return math.huge
	end
	return math.floor(def.BaseCost * def.Growth ^ currentLevel)
end

function Config.getLaunchSpeed(powerLevel: number, charge: number, mega: boolean): number
	local speed = (Config.Launch.BaseSpeed + Config.Launch.SpeedPerPowerLevel * powerLevel) * charge
	if mega then
		speed *= Config.Launch.MegaLaunchMultiplier
	end
	return speed
end

-- Monetization ---------------------------------------------------------------------
-- Leave an ID at 0 until you create the pass/product on the Creator Dashboard.
-- Anything still at 0 shows as "Coming soon" in the shop instead of erroring.
Config.GamePasses = {
	DoubleCash = { Id = 0, Name = "2x Cash", Description = "Double cash from every launch, forever." },
	VIPTrail = { Id = 0, Name = "Rainbow Trail", Description = "Leave a rainbow streak across the sky." },
}

Config.DevProducts = {
	CashSmall = { Id = 0, Name = "Cash Pouch", Description = "Instant cash (scales with your best launch)." },
	CashLarge = { Id = 0, Name = "Cash Vault", Description = "A LOT of cash (scales with your best launch)." },
	MegaLaunch = { Id = 0, Name = "3x Mega Launch", Description = "Your next 3 launches go 1.5x faster." },
}

-- Cash packs scale with progress so they stay worth buying late game.
Config.CashPackValues = {
	CashSmall = { Minimum = 1000, BestDistanceMultiplier = 10 },
	CashLarge = { Minimum = 12000, BestDistanceMultiplier = 120 },
}
Config.MegaLaunchesPerPurchase = 3

return Config
