--!strict
-- The Sprint button, only in town. A tap keeps sprinting on until the next tap, for phones. On a
-- computer it also shows the key to hold. Simulation/Sprint does the sprinting.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Dock = require(script.Parent:WaitForChild("Dock"))
local Hotbar = require(script.Parent:WaitForChild("Hotbar"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local SIZE = Vector2.new(98, 48)
local SMALL_SCREEN = 500 -- pixels. Roblox makes its jump button smaller below this.

local player = Players.LocalPlayer
local settings = UserSettings():GetService("UserGameSettings")

local gui = Instance.new("ScreenGui")
gui.Name = "Sprint"
gui.ResetOnSpawn = false
gui.Enabled = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

local place = Instance.new("Frame")
place.Name = "Place"
place.AnchorPoint = Vector2.new(1, 1)
place.Size = UDim2.fromOffset(SIZE.X, SIZE.Y)
place.BackgroundTransparency = 1
place.Parent = gui

-- The button has two faces, for on and off. They look like the buttons in Dock.
local keys: { TextLabel } = {}
local function addFace(name: string, theme: UiStyle.Theme): TextButton
	local face = Dock.createFace(place, name, SIZE, "person-running", "走", theme)
	local title = Widgets.createText(face, "Title", UDim2.new(1, -Dock.FaceText - 5, 0, 22), UDim2.fromOffset(Dock.FaceText, 6), 18)
	title.Text = "Sprint"
	title.ZIndex = 5
	local key = Widgets.createText(face, "Key", UDim2.new(1, -Dock.FaceText - 5, 0, 14), UDim2.fromOffset(Dock.FaceText, 27), 12)
	key.TextColor3 = UiStyle.Colors.Yellow
	key.ZIndex = 5
	table.insert(keys, key)
	return face
end
local offFace, onFace = addFace("Off", UiStyle.Themes.Blue), addFace("On", UiStyle.Themes.Green)
onFace.Visible = false

-- What a tap hits, on top of both.
local button = Instance.new("TextButton")
button.Name = "SprintButton"
button.Size = UDim2.fromScale(1, 1)
button.BackgroundTransparency = 1
button.Text = ""
button.ZIndex = 10
button.Parent = place

local function update()
	local input = UserInputService.PreferredInput
	local isTouch = input == Enum.PreferredInput.Touch
	local locksCamera = settings.ControlMode == Enum.ControlMode.MouseLockSwitch -- with Shift
	local hint = if isTouch then "Tap" elseif input == Enum.PreferredInput.Gamepad then "L3" elseif locksCamera then "Hold Ctrl" else "Hold Shift"
	for _, key in keys do
		key.Text = hint
	end
	if isTouch then
		-- Above the jump button. Small screens have the Settings button there, so it goes to the left.
		local isSmall = math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y) <= SMALL_SCREEN
		if isSmall and Hotbar.getSlots() > Config.AbilitySlots then
			place.Position = UDim2.new(1, -119, 1, -102) -- the longer hotbar is there, so it goes beside Dash
		else
			place.Position = if isSmall then UDim2.new(1, -105, 1, -20) else UDim2.new(1, -20, 1, -220)
		end
	else
		place.Position = UDim2.new(1, -14, 1, -14)
	end
end

UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(update)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
player:GetAttributeChangedSignal("AbilitySlots"):Connect(update)
settings:GetPropertyChangedSignal("ControlMode"):Connect(update)
update()

RunService.PreRender:Connect(function()
	gui.Enabled = player:GetAttribute("InTown") == true and Menus.getOpen() == nil
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local isOn = root ~= nil and (root:GetAttribute("SprintOn") == true or root:GetAttribute("Sprinting") == true)
	if onFace.Visible ~= isOn then
		onFace.Visible, offFace.Visible = isOn, not isOn
		UiStyle.pop(if isOn then onFace else offFace)
	end
end)

-- The server makes this once its map is built, so a slow start needs a long wait.
local action = player:WaitForChild("GameplayContext", 600):WaitForChild("SprintToggleAction")
local binding = action:WaitForChild("Button") :: InputBinding
binding.UIButton = button
