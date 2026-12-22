--!strict
-- Starts the shared simulation on the player's device.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Simulation")).Start()
