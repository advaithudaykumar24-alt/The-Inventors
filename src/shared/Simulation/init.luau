--!strict
-- The one entry point for gameplay that the server and the player's device both simulate,
-- so it feels instant but the server still decides. Started by the server's main script and
-- by SimulationClient.
--
-- Mechanics don't go here. They go in the group modules below, and must follow the Server
-- Authority rules: no waiting, no os.clock(), no unseeded random numbers, and anything that
-- changes is kept in attributes. Load the rbx-server-authority skill before editing them.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

-- Every group, in the order they run each step.
local GROUPS: { any } = {
	require(script.CourseMotion),
	require(script.PlayerMovement),
	require(script.Parkour), -- before BasicMoves, so a wall jump isn't a double jump as well
	require(script.BasicMoves),
	require(script.Powers), -- after everything that moves a player, and before what can hit them
	require(script.Shurikens),
	require(script.Shelter), -- right after Shurikens
	require(script.Trips),
	require(script.Toad),
	require(script.Crumble),
	require(script.GiantBeams),
}

local CONTEXT = "GameplayContext"

local Simulation = {}

-- One set of input actions for each player, made by the server, with what the groups need.
-- Client/Hotbar adds its buttons to them.
local function addInput(player: Player)
	if player:FindFirstChild(CONTEXT) then
		return
	end
	local context = Instance.new("InputContext")
	context.Name = CONTEXT
	for _, group in GROUPS do
		for _, wanted in group.Actions or {} do
			local action = Instance.new("InputAction")
			action.Name = wanted.Name
			action.Type = Enum.InputActionType.Bool
			for _, key in wanted.Keys do
				local binding = Instance.new("InputBinding")
				binding.Name = key.Name
				binding.KeyCode = key
				binding.Parent = action
			end
			local touch = Instance.new("InputBinding")
			touch.Name = "Button"
			touch.Parent = action
			action.Parent = context
		end
	end
	context.Parent = player
end

local function simulate(deltaTime: number)
	for _, group in GROUPS do
		if group.Simulate then
			group.Simulate(deltaTime)
		end
	end
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		-- On a player's device, other players' characters aren't simulated.
		if root and humanoid and RunService:GetPredictionStatus(root) ~= Enum.PredictionStatus.None then
			for _, group in GROUPS do
				if group.SimulatePlayer then
					group.SimulatePlayer(player, humanoid, root, deltaTime)
				end
			end
		end
	end
end

function Simulation.Start()
	for _, group in GROUPS do
		if group.Start then
			group.Start()
		end
	end
	if RunService:IsServer() then
		Players.PlayerAdded:Connect(addInput)
		for _, player in Players:GetPlayers() do
			addInput(player)
		end
	end
	RunService:BindToSimulation(simulate)
end

return Simulation
