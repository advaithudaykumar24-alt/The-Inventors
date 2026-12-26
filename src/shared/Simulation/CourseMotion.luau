--!strict
-- Moves the parkour platforms: sliding, spinning and vanishing. MapBuilder sets the
-- attributes and the tag. Where a part is depends only on time(), so nothing is stored.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local TAG = "MovingPart"
local SOLID_SHARE = 0.65 -- a vanishing platform is there for this much of its rhythm
local WARNING_SHARE = 0.2 -- and flashes for this much of it first
local AWAY = Vector3.new(0, 200, 0) -- where it goes when it vanishes, under the map

local group = {}

local function getPhase(part: Instance): number
	local period = part:GetAttribute("Period") :: number
	return (time() / period + (part:GetAttribute("Phase") :: number)) % 1
end

function group.Simulate()
	for _, part in CollectionService:GetTagged(TAG) do
		if not part:IsA("BasePart") or RunService:GetPredictionStatus(part) == Enum.PredictionStatus.None then
			continue
		end
		local home = part:GetAttribute("Home")
		if typeof(home) ~= "CFrame" then
			continue
		end
		local motion = part:GetAttribute("Motion")
		local phase = getPhase(part)
		local turn = phase * 2 * math.pi
		local rate = 2 * math.pi / (part:GetAttribute("Period") :: number)

		-- The velocities make the platform carry or push whoever touches it.
		if motion == "Slide" then
			local distance = part:GetAttribute("Distance") :: number
			part.CFrame = home + Vector3.new(math.sin(turn) * distance, 0, 0)
			part.AssemblyLinearVelocity = Vector3.new(math.cos(turn) * distance * rate, 0, 0)
		elseif motion == "Spin" then
			-- Away: an ability has blown it off, until then. See Simulation/Powers.
			local away = part:GetAttribute("Away")
			part.CFrame = (if type(away) == "number" and time() < away then home - AWAY else home) * CFrame.Angles(0, turn, 0)
			part.AssemblyAngularVelocity = Vector3.new(0, rate, 0)
		elseif motion == "Vanish" then
			part.CFrame = if phase < SOLID_SHARE then home else home - AWAY
		end
	end
end

function group.Start()
	if not RunService:IsClient() then
		return
	end

	-- Anchored parts are only simulated on the device when asked for.
	local function predict(part: Instance)
		RunService:SetPredictionMode(part, Enum.PredictionMode.On)
	end
	CollectionService:GetInstanceAddedSignal(TAG):Connect(predict)
	for _, part in CollectionService:GetTagged(TAG) do
		predict(part)
	end

	-- For show only: vanishing platforms flash before they go.
	RunService.RenderStepped:Connect(function()
		for _, part in CollectionService:GetTagged(TAG) do
			if part:IsA("BasePart") and part:GetAttribute("Motion") == "Vanish" then
				local color = part:GetAttribute("Color") :: Color3
				local phase = getPhase(part)
				local warning = phase > SOLID_SHARE - WARNING_SHARE and math.sin(time() * 25) > 0
				part.Color = if warning then Color3.new(1, 1, 1) else color
			end
		end
	end)
end

return group
