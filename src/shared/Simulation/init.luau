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
}

local Simulation = {}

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
	RunService:BindToSimulation(simulate)
end

return Simulation
