--!strict
-- Everything the player sees: cash HUD, the hold-to-charge LAUNCH button,
-- live distance counter, result popup, upgrade shop and Robux shop.
-- The UI is built in code so there's nothing to import into Studio.

local ContextActionService = game:GetService("ContextActionService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Format = require(ReplicatedStorage.Shared.Format)

local player = Players.LocalPlayer
local data: any = nil

-- Palette --------------------------------------------------------------------
local COLORS = {
	Panel = Color3.fromRGB(28, 30, 42),
	PanelLight = Color3.fromRGB(44, 47, 64),
	Orange = Color3.fromRGB(255, 150, 30),
	Green = Color3.fromRGB(70, 200, 100),
	Blue = Color3.fromRGB(60, 150, 255),
	Purple = Color3.fromRGB(160, 90, 255),
	Gold = Color3.fromRGB(255, 210, 60),
	Gray = Color3.fromRGB(110, 110, 120),
	White = Color3.new(1, 1, 1),
}

-- Tiny UI helpers -----------------------------------------------------------------
local function make(className: string, props: { [string]: any }, children: { Instance }?): any
	local inst = Instance.new(className)
	for key, value in props do
		if key ~= "Parent" then
			(inst :: any)[key] = value
		end
	end
	if children then
		for _, child in children do
			child.Parent = inst
		end
	end
	if props.Parent then
		inst.Parent = props.Parent
	end
	return inst
end

local function corner(radius: number): UICorner
	return make("UICorner", { CornerRadius = UDim.new(0, radius) })
end

local function stroke(thickness: number, color: Color3?): UIStroke
	return make("UIStroke", {
		Thickness = thickness,
		Color = color or Color3.new(0, 0, 0),
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function label(props: { [string]: any }): TextLabel
	local base = {
		BackgroundTransparency = 1,
		Font = Enum.Font.FredokaOne,
		TextColor3 = COLORS.White,
		TextScaled = true,
	}
	for k, v in props do
		base[k] = v
	end
	local l = make("TextLabel", base)
	make("UIStroke", { Thickness = 2, Color = Color3.new(0, 0, 0), Parent = l })
	return l
end

local function button(props: { [string]: any }): TextButton
	local base = {
		AutoButtonColor = true,
		Font = Enum.Font.FredokaOne,
		TextColor3 = COLORS.White,
		TextScaled = true,
	}
	for k, v in props do
		base[k] = v
	end
	local b = make("TextButton", base, { corner(10), stroke(2) })
	make("UITextSizeConstraint", { MaxTextSize = 28, Parent = b })
	return b
end

-- Root ------------------------------------------------------------------------------
local gui = make("ScreenGui", {
	Name = "FlingSquadUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = player:WaitForChild("PlayerGui"),
})

-- Top HUD: cash, best, mega launches ---------------------------------------------------
local hud = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 8),
	Size = UDim2.fromOffset(460, 54),
	BackgroundColor3 = COLORS.Panel,
	BackgroundTransparency = 0.15,
	Parent = gui,
}, { corner(14), stroke(2) })

local cashLabel = label({
	Position = UDim2.fromScale(0.03, 0.1),
	Size = UDim2.fromScale(0.45, 0.8),
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = COLORS.Green,
	Text = "$0",
	Parent = hud,
})
local bestLabel = label({
	Position = UDim2.fromScale(0.5, 0.1),
	Size = UDim2.fromScale(0.47, 0.8),
	TextXAlignment = Enum.TextXAlignment.Right,
	TextColor3 = COLORS.Gold,
	Text = "Best: 0",
	Parent = hud,
})
local megaLabel = label({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 1, 4),
	Size = UDim2.fromOffset(300, 26),
	TextColor3 = COLORS.Purple,
	Text = "",
	Visible = false,
	Parent = hud,
})

-- Launch button + power meter ---------------------------------------------------------
local launchArea = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -24),
	Size = UDim2.fromOffset(300, 130),
	BackgroundTransparency = 1,
	Parent = gui,
})

local meterBack = make("Frame", {
	Position = UDim2.fromScale(0, 0),
	Size = UDim2.new(1, 0, 0, 26),
	BackgroundColor3 = COLORS.Panel,
	Visible = false,
	Parent = launchArea,
}, { corner(8), stroke(2) })

local meterFill = make("Frame", {
	Size = UDim2.fromScale(0, 1),
	BackgroundColor3 = COLORS.Orange,
	Parent = meterBack,
}, {
	corner(8),
	make("UIGradient", {
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(80, 220, 90)),
			ColorSequenceKeypoint.new(0.6, Color3.fromRGB(255, 200, 40)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 60, 40)),
		}),
	}),
})

local launchButton = button({
	Position = UDim2.new(0, 0, 0, 36),
	Size = UDim2.new(1, 0, 0, 90),
	BackgroundColor3 = COLORS.Orange,
	Text = "HOLD TO LAUNCH",
	Parent = launchArea,
})
label({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 1, 2),
	Size = UDim2.fromOffset(260, 18),
	TextColor3 = Color3.fromRGB(220, 220, 230),
	Text = "or hold F",
	Parent = launchArea,
})

-- Live distance counter -------------------------------------------------------------------
local distanceLabel = label({
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 90),
	Size = UDim2.fromOffset(500, 70),
	TextColor3 = COLORS.White,
	Text = "",
	Visible = false,
	Parent = gui,
})

-- Result popup ----------------------------------------------------------------------------
local resultFrame = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.38),
	Size = UDim2.fromOffset(380, 170),
	BackgroundColor3 = COLORS.Panel,
	BackgroundTransparency = 0.1,
	Visible = false,
	Parent = gui,
}, { corner(16), stroke(3, COLORS.Gold) })
local resultScale = make("UIScale", { Scale = 1, Parent = resultFrame })
local resultTitle = label({
	Position = UDim2.fromScale(0.05, 0.05),
	Size = UDim2.fromScale(0.9, 0.3),
	TextColor3 = COLORS.Gold,
	Parent = resultFrame,
})
local resultDistance = label({
	Position = UDim2.fromScale(0.05, 0.37),
	Size = UDim2.fromScale(0.9, 0.25),
	Parent = resultFrame,
})
local resultCash = label({
	Position = UDim2.fromScale(0.05, 0.64),
	Size = UDim2.fromScale(0.9, 0.18),
	TextColor3 = COLORS.Green,
	Parent = resultFrame,
})
local resultSquad = label({
	Position = UDim2.fromScale(0.05, 0.83),
	Size = UDim2.fromScale(0.9, 0.13),
	TextColor3 = Color3.fromRGB(120, 230, 255),
	Parent = resultFrame,
})

-- Toasts ----------------------------------------------------------------------------------
local toastHolder = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 170),
	Size = UDim2.fromOffset(520, 200),
	BackgroundTransparency = 1,
	Parent = gui,
}, {
	make("UIListLayout", {
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}),
})

local toastCount = 0
local function toast(text: string, color: Color3?)
	toastCount += 1
	local t = label({
		Size = UDim2.fromOffset(520, 32),
		Text = text,
		TextColor3 = color or COLORS.White,
		LayoutOrder = toastCount,
		Parent = toastHolder,
	})
	task.delay(2.5, function()
		TweenService:Create(t, TweenInfo.new(0.4), { TextTransparency = 1 }):Play()
		task.wait(0.45)
		t:Destroy()
	end)
end

-- Side buttons + panels -----------------------------------------------------------------
local sideButtons = make("Frame", {
	AnchorPoint = Vector2.new(0, 0.5),
	Position = UDim2.new(0, 12, 0.5, 0),
	Size = UDim2.fromOffset(130, 130),
	BackgroundTransparency = 1,
	Parent = gui,
}, {
	make("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
})
local upgradesButton = button({
	Size = UDim2.fromOffset(130, 56),
	BackgroundColor3 = COLORS.Blue,
	Text = "UPGRADES",
	LayoutOrder = 1,
	Parent = sideButtons,
})
local shopButton = button({
	Size = UDim2.fromOffset(130, 56),
	BackgroundColor3 = COLORS.Purple,
	Text = "SHOP",
	LayoutOrder = 2,
	Parent = sideButtons,
})

local function makePanel(title: string, accent: Color3): (Frame, ScrollingFrame)
	local panel = make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(460, 380),
		BackgroundColor3 = COLORS.Panel,
		Visible = false,
		Parent = gui,
	}, { corner(16), stroke(3, accent) })
	label({
		Position = UDim2.fromOffset(16, 8),
		Size = UDim2.new(1, -80, 0, 40),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = accent,
		Text = title,
		Parent = panel,
	})
	local close = button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(40, 36),
		BackgroundColor3 = Color3.fromRGB(220, 60, 60),
		Text = "X",
		Parent = panel,
	})
	close.Activated:Connect(function()
		panel.Visible = false
	end)
	local list = make("ScrollingFrame", {
		Position = UDim2.fromOffset(12, 56),
		Size = UDim2.new(1, -24, 1, -68),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = panel,
	}, {
		make("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	return panel, list
end

local function makeRow(list: ScrollingFrame, order: number, title: string, description: string): (Frame, TextLabel, TextButton)
	local row = make("Frame", {
		Size = UDim2.new(1, -8, 0, 74),
		BackgroundColor3 = COLORS.PanelLight,
		LayoutOrder = order,
		Parent = list,
	}, { corner(10) })
	local titleLabel = label({
		Position = UDim2.fromOffset(10, 6),
		Size = UDim2.new(1, -150, 0, 30),
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = title,
		Parent = row,
	})
	label({
		Position = UDim2.fromOffset(10, 40),
		Size = UDim2.new(1, -150, 0, 24),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = Color3.fromRGB(200, 200, 210),
		Font = Enum.Font.GothamMedium,
		Text = description,
		Parent = row,
	})
	local buy = button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -10, 0.5, 0),
		Size = UDim2.fromOffset(125, 50),
		BackgroundColor3 = COLORS.Green,
		Text = "BUY",
		Parent = row,
	})
	return row, titleLabel, buy
end

-- Upgrades panel
local upgradesPanel, upgradesList = makePanel("UPGRADES", COLORS.Blue)
local upgradeRows: { [string]: { Title: TextLabel, Buy: TextButton } } = {}
for index, def in Config.Upgrades do
	local _, titleLabel, buy = makeRow(upgradesList, index, def.Name, def.Description)
	upgradeRows[def.Id] = { Title = titleLabel, Buy = buy }
	buy.Activated:Connect(function()
		local ok, message = Remotes.BuyUpgrade:InvokeServer(def.Id)
		toast(message, if ok then COLORS.Green else Color3.fromRGB(255, 90, 90))
	end)
end

local function refreshUpgrades()
	if not data then
		return
	end
	for _, def in Config.Upgrades do
		local row = upgradeRows[def.Id]
		local level = data.Upgrades[def.Id] or 0
		row.Title.Text = `{def.Name}  (Lv {level}/{def.MaxLevel})`
		if level >= def.MaxLevel then
			row.Buy.Text = "MAXED"
			row.Buy.BackgroundColor3 = COLORS.Gray
		else
			local cost = Config.getUpgradeCost(def.Id, level)
			row.Buy.Text = Format.cash(cost)
			row.Buy.BackgroundColor3 = if data.Cash >= cost then COLORS.Green else COLORS.Gray
		end
	end
end

-- Robux shop panel
local shopPanel, shopList = makePanel("SHOP", COLORS.Purple)
local order = 0
local function addShopItem(item: { Id: number, Name: string, Description: string }, isPass: boolean)
	order += 1
	local _, _, buy = makeRow(shopList, order, item.Name, item.Description)
	if item.Id == 0 then
		buy.Text = "SOON"
		buy.BackgroundColor3 = COLORS.Gray
		return
	end
	buy.BackgroundColor3 = COLORS.Purple
	buy.Text = "R$"
	task.spawn(function()
		local infoType = if isPass then Enum.InfoType.GamePass else Enum.InfoType.Product
		local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, item.Id, infoType)
		if ok and info and info.PriceInRobux then
			buy.Text = "R$ " .. tostring(info.PriceInRobux)
		end
	end)
	buy.Activated:Connect(function()
		if isPass then
			if player:GetAttribute("Pass_" .. (item :: any).Key) then
				toast("You already own this!", COLORS.Gold)
				return
			end
			MarketplaceService:PromptGamePassPurchase(player, item.Id)
		else
			MarketplaceService:PromptProductPurchase(player, item.Id)
		end
	end)
end
for _, key in { "DoubleCash", "VIPTrail" } do
	local pass = table.clone((Config.GamePasses :: any)[key])
	pass.Key = key
	addShopItem(pass, true)
end
for _, key in { "MegaLaunch", "CashSmall", "CashLarge" } do
	addShopItem((Config.DevProducts :: any)[key], false)
end

upgradesButton.Activated:Connect(function()
	shopPanel.Visible = false
	upgradesPanel.Visible = not upgradesPanel.Visible
	refreshUpgrades()
end)
shopButton.Activated:Connect(function()
	upgradesPanel.Visible = false
	shopPanel.Visible = not shopPanel.Visible
end)

-- Data updates -------------------------------------------------------------------------
local function onData(newData: any)
	if not newData then
		return
	end
	data = newData
	cashLabel.Text = Format.cash(data.Cash)
	bestLabel.Text = "Best: " .. Format.short(data.Best)
	megaLabel.Visible = data.MegaLaunches > 0
	megaLabel.Text = `MEGA LAUNCHES: {data.MegaLaunches}`
	refreshUpgrades()
end
Remotes.DataChanged.OnClientEvent:Connect(onData)
task.spawn(function()
	onData(Remotes.GetData:InvokeServer())
end)

-- Launching ----------------------------------------------------------------------------
local charging = false
local chargeTime = 0
local currentCharge = Config.Launch.MinCharge
local flying = false
local flightStartZ = 0

local function onPad(): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	local pad = Config.World.PadPosition
	return Vector2.new(root.Position.X - pad.X, root.Position.Z - pad.Z).Magnitude <= Config.Launch.PadRadius + 4
end

local function startCharge()
	if flying or charging then
		return
	end
	if not onPad() then
		toast("Walk onto the glowing pad first!", COLORS.Orange)
		return
	end
	charging = true
	chargeTime = 0
	meterBack.Visible = true
end

local function releaseCharge()
	if not charging then
		return
	end
	charging = false
	meterBack.Visible = false
	Remotes.Launch:FireServer(currentCharge)
end

launchButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		startCharge()
	end
end)
launchButton.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		releaseCharge()
	end
end)
ContextActionService:BindAction("FlingSquadLaunch", function(_, state)
	if state == Enum.UserInputState.Begin then
		startCharge()
	elseif state == Enum.UserInputState.End then
		releaseCharge()
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.KeyCode.F, Enum.KeyCode.ButtonR2)

Remotes.LaunchStarted.OnClientEvent:Connect(function(info)
	flying = true
	flightStartZ = info.StartZ
	distanceLabel.Visible = true
	resultFrame.Visible = false
	launchButton.Text = "WHEEEE!"
	launchButton.BackgroundColor3 = COLORS.Gray
	player.CameraMinZoomDistance = 22
	if info.Mega then
		toast("MEGA LAUNCH!", COLORS.Purple)
	end
end)

Remotes.LaunchResult.OnClientEvent:Connect(function(result)
	flying = false
	distanceLabel.Visible = false
	player.CameraMinZoomDistance = 0.5
	launchButton.Text = "HOLD TO LAUNCH"
	launchButton.BackgroundColor3 = COLORS.Orange

	resultTitle.Text = if result.NewBest then "NEW BEST!" else "LANDED!"
	resultDistance.Text = Format.short(result.Distance) .. " studs"
	resultCash.Text = "+" .. Format.cash(result.Cash)
	if result.SquadCount > 0 then
		resultSquad.Text = `Squad bonus +{math.floor(result.SquadBonus * 100 + 0.5)}% ({result.SquadCount} on the pad)`
	else
		resultSquad.Text = "Tip: launch with friends on the pad for bonus cash"
	end
	resultFrame.Visible = true
	resultScale.Scale = 0.3
	TweenService:Create(resultScale, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 })
		:Play()
	task.delay(3.5, function()
		if not flying then
			resultFrame.Visible = false
		end
	end)
end)

Remotes.Notify.OnClientEvent:Connect(function(message: string)
	toast(message, COLORS.Gold)
end)

RunService.RenderStepped:Connect(function(dt)
	if charging then
		chargeTime += dt
		-- Ping-pong between 0 and 1 so timing the release matters.
		local cycle = Config.Launch.ChargeCycleSeconds
		local phase = (chargeTime % (cycle * 2)) / cycle
		local wave = if phase <= 1 then phase else 2 - phase
		currentCharge = Config.Launch.MinCharge + (1 - Config.Launch.MinCharge) * wave
		meterFill.Size = UDim2.fromScale(wave, 1)
	end

	if flying then
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local distance = math.max(0, root.Position.Z - flightStartZ)
			distanceLabel.Text = Format.short(distance) .. " studs"
		end
	elseif not charging then
		launchButton.Text = if onPad() then "HOLD TO LAUNCH" else "GO TO THE PAD"
	end
end)
