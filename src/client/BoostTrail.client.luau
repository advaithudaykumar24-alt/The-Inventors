--!strict
-- For show only: a streak behind anyone who is sped up by a shortcut pad.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Settings = require(script.Parent:WaitForChild("Settings"))

local trails: { [BasePart]: Trail } = {}

local function addTrail(root: BasePart): Trail
	local low, high = Instance.new("Attachment"), Instance.new("Attachment")
	low.Name, high.Name = "BoostLow", "BoostHigh"
	low.Position, high.Position = Vector3.new(0, -2.4, 0.4), Vector3.new(0, 1.2, 0.4)
	local trail = Instance.new("Trail")
	trail.Name = "BoostTrail"
	trail.Attachment0, trail.Attachment1 = low, high
	trail.FaceCamera = true
	trail.Lifetime = 0.35
	trail.LightEmission = 0.8
	trail.LightInfluence = 0
	trail.Color = ColorSequence.new(Color3.fromRGB(255, 245, 190), Color3.fromRGB(255, 160, 60))
	trail.Transparency = NumberSequence.new(0.35, 1)
	trail.WidthScale = NumberSequence.new(1, 0.3)
	trail.Enabled = false
	low.Parent, high.Parent, trail.Parent = root, root, root
	return trail
end

RunService.RenderStepped:Connect(function()
	for root in trails do
		if not root.Parent then
			trails[root] = nil
		end
	end
	local low = Settings.get("LowGraphics")
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local ends = root and root:GetAttribute("BoostEnds")
		if root and root:IsA("BasePart") and type(ends) == "number" then
			local trail = trails[root] or addTrail(root)
			trails[root] = trail
			trail.Enabled = not low and time() < ends
		end
	end
end)
