--!strict
-- The Settings button and its menu, with an on and off button for everything in Settings.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiStyle = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("UiStyle"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Settings = require(script.Parent:WaitForChild("Settings"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local Colors = UiStyle.Colors

local gui = Instance.new("ScreenGui")
gui.Name = "SettingsButton"
gui.ResetOnSpawn = false
-- Under the Levels button and beside Index, clear of jump on a small phone.
local open = Widgets.createButton(gui, "Settings", UDim2.fromOffset(110, 36), UDim2.new(1, -240, 0.45, 41), Colors.Grey)
open.Text = "Settings"
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local content = Menus.create("Settings", "Settings", Vector2.new(460, 240))
local list = Widgets.createList(content, "List", UDim2.fromScale(1, 1), UDim2.new(), false)

for index, setting in Settings.List do
	local row = Widgets.createRow(list, setting.Key, index)
	row.Size = UDim2.new(1, -8, 0, 76)
	local name = Widgets.createLabel(row, "SettingName", UDim2.new(1, -120, 0, 34), UDim2.fromOffset(6, 2))
	name.TextXAlignment = Enum.TextXAlignment.Left
	name.Text = setting.Name
	local about = Widgets.createLabel(row, "About", UDim2.new(1, -120, 0, 38), UDim2.fromOffset(6, 34))
	about.TextXAlignment = Enum.TextXAlignment.Left
	about.Text = setting.About
	about.TextColor3 = Color3.fromRGB(215, 205, 255)
	local limit = about:FindFirstChildOfClass("UITextSizeConstraint")
	if limit then
		limit.MaxTextSize = 15
	end

	local switch = Widgets.createButton(row, "Switch", UDim2.fromOffset(94, 46), UDim2.new(1, -104, 0, 13), Colors.Grey)
	local function update()
		local on = Settings.get(setting.Key)
		switch.Text = if on then "On" else "Off"
		switch.BackgroundColor3 = if on then Colors.Green else Colors.Grey
	end
	switch.Activated:Connect(function()
		Settings.set(setting.Key, not Settings.get(setting.Key))
	end)
	Settings.onChanged(setting.Key, update)
	update()
end

local soon = Widgets.createLabel(list, "Soon", UDim2.new(1, -8, 0, 34), UDim2.new())
soon.LayoutOrder = 1000
soon.Text = "More settings coming soon!"
soon.TextColor3 = Colors.Yellow

open.Activated:Connect(function()
	Menus.toggle("Settings")
end)
