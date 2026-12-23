--!strict
-- The "Place best" button, which fills the house, at the top of the House menu. It only asks: QuickActions on the
-- server picks the heroes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local equipEvent = Shared:WaitForChild("EquipBest") :: RemoteEvent
local menus = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Menus")
local house = menus:WaitForChild("House")

-- Beside the tabs, before the close button.
local button = Widgets.createButton(house, "EquipBest", UDim2.fromOffset(120, 38), UDim2.fromOffset(266, 8), UiStyle.Colors.Green)
button.Text = "Place best"
button.Activated:Connect(function()
	UiStyle.pop(button)
	equipEvent:FireServer()
end)
