--!strict
-- The "Place Best" button, which fills the house, in the black strip of the Heroes menu. It only asks:
-- QuickActions on the server picks the heroes.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local equipEvent = Shared:WaitForChild("EquipBest") :: RemoteEvent
local menus = Players.LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("Menus")
local house = menus:WaitForChild("House"):WaitForChild("Body"):WaitForChild("Content")

-- Beside Sell Mode, as big as that one.
local actions = house:WaitForChild("Strip"):WaitForChild("Actions")
local button = Widgets.createButton(actions, "EquipBest", UDim2.new(0.5, -2.5, 1, 0), UDim2.new(0.5, 2.5, 0, 0), UiStyle.Colors.Blue, 13)
UiStyle.round(button)
button.Text = "Place Best"
button.Activated:Connect(function()
	UiStyle.pop(button)
	equipEvent:FireServer()
end)
