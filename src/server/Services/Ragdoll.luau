--!strict
-- Turns a character into a floppy ragdoll by swapping its Motor6D joints for
-- BallSocketConstraints. Works with both R15 and R6 rigs.
-- We never turn it back off: after landing the player simply respawns.

local Ragdoll = {}

local ROOT_JOINTS = {
	Root = true, -- R15: HumanoidRootPart -> LowerTorso
	RootJoint = true, -- R6: HumanoidRootPart -> Torso
}

function Ragdoll.Enable(character: Model)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end

	humanoid.BreakJointsOnDeath = false
	humanoid.RequiresNeck = false
	humanoid.AutoRotate = false
	humanoid.PlatformStand = true
	humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	humanoid:ChangeState(Enum.HumanoidStateType.Physics)

	for _, motor in character:GetDescendants() do
		if motor:IsA("Motor6D") and motor.Part0 and motor.Part1 and not ROOT_JOINTS[motor.Name] then
			local part0 = motor.Part0 :: BasePart
			local part1 = motor.Part1 :: BasePart

			local a0 = Instance.new("Attachment")
			a0.Name = "RagdollAttachment0"
			a0.CFrame = motor.C0
			a0.Parent = part0

			local a1 = Instance.new("Attachment")
			a1.Name = "RagdollAttachment1"
			a1.CFrame = motor.C1
			a1.Parent = part1

			local socket = Instance.new("BallSocketConstraint")
			socket.Name = "RagdollSocket"
			socket.Attachment0 = a0
			socket.Attachment1 = a1
			socket.LimitsEnabled = true
			socket.UpperAngle = 75
			socket.TwistLimitsEnabled = true
			socket.TwistLowerAngle = -60
			socket.TwistUpperAngle = 60
			socket.Parent = part1

			local noCollide = Instance.new("NoCollisionConstraint")
			noCollide.Part0 = part0
			noCollide.Part1 = part1
			noCollide.Parent = part1

			motor.Enabled = false
		end
	end

	-- Limbs need collisions so they flop on the ground instead of sinking through it.
	local root = character:FindFirstChild("HumanoidRootPart")
	for _, descendant in character:GetDescendants() do
		if descendant:IsA("BasePart") and descendant ~= root then
			local isAccessory = descendant.Parent ~= nil and descendant.Parent:IsA("Accessory")
			if not isAccessory then
				descendant.CanCollide = true
			end
		end
	end
	if root and root:IsA("BasePart") then
		root.CanCollide = false
	end
end

return Ragdoll
