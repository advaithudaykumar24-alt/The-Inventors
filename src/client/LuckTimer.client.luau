--!strict
-- A small sign beside the buttons on the left while the 2x Luck server buff is on, with the time left.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Luck = require(Shared:WaitForChild("Luck"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Dock = require(script.Parent:WaitForChild("Dock"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors

local gui = Instance.new("ScreenGui")
gui.Name = "LuckTimer"
gui.ResetOnSpawn = false
gui.Enabled = false
local plate, label = Widgets.createPlate(gui, "Time", UDim2.fromOffset(104, 28), UDim2.new(0, Dock.Width + 26, 0.4, -84), 15) -- above the food
UiStyle.icon(plate, "three-stars", "運", 17, Colors.Green).Position = UDim2.fromOffset(8, 5)
label.Position, label.Size = UDim2.fromOffset(28, 4), UDim2.new(1, -36, 1, -8)
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local function update()
	local left = math.ceil(Luck.getLeft())
	label.Text = `2x {left // 60}:{string.format("%02d", left % 60)}`
	gui.Enabled = Luck.isOn() and Menus.getOpen() == nil
end
Luck.onChanged(update)
Menus.onChanged(update)
while true do
	update()
	task.wait(0.5)
end
