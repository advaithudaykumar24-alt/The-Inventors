--!strict
-- The Dash button, with the key to press. It darkens after a dash and clears up until the next one is ready. On
-- a phone players tap it. Simulation/BasicMoves does the dashing. The second jump in the air has no button of its
-- own, because it is the jump button.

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
local TravelScreen = require(script.Parent:WaitForChild("TravelScreen"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local SIZE = Vector2.new(98, 48)
local SMALL_SCREEN = 500 -- pixels. Roblox makes its jump button smaller below this.
local HOTBAR_MIDDLE = 74 -- from the bottom of the screen to the middle of the hotbar's slots
local HOTBAR_FULL, HOTBAR_SMALLEST = 600, 0.8 -- it is smaller in windows that aren't this high

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "Dash"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local button = Dock.createFace(gui, "DashButton", SIZE, "double-chevron-large-right", "瞬", UiStyle.Themes.Blue)
local title = Widgets.createText(button, "Title", UDim2.new(1, -Dock.FaceText - 5, 0, 22), UDim2.fromOffset(Dock.FaceText, 6), 18)
title.Text = "Dash"
title.ZIndex = 5
local key = Widgets.createText(button, "Key", UDim2.new(1, -Dock.FaceText - 5, 0, 14), UDim2.fromOffset(Dock.FaceText, 27), 12)
key.TextColor3 = UiStyle.Colors.Yellow
key.ZIndex = 5

-- Goes down while the next dash gets ready.
local shade = Instance.new("Frame")
shade.Name = "Shade"
shade.AnchorPoint = Vector2.new(0, 1)
shade.Position = UDim2.fromScale(0, 1)
shade.BackgroundColor3 = Color3.new()
shade.BackgroundTransparency = 0.4
shade.BorderSizePixel = 0
shade.ZIndex = 8
shade.Visible = false
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = shade
shade.Parent = button
gui.Parent = player:WaitForChild("PlayerGui")

local function update()
	local input = UserInputService.PreferredInput
	local screen = gui.AbsoluteSize
	key.Text = if input == Enum.PreferredInput.Touch then "Tap" elseif input == Enum.PreferredInput.Gamepad then "R2" else "Q"
	if input ~= Enum.PreferredInput.Touch then
		-- Beside the hotbar.
		local scale = math.clamp(screen.Y / HOTBAR_FULL, HOTBAR_SMALLEST, 1)
		button.AnchorPoint = Vector2.new(0, 0.5)
		button.Position = UDim2.new(0.5, Hotbar.getEnd() * scale + 22, 1, -4 - HOTBAR_MIDDLE * scale)
	elseif math.min(screen.X, screen.Y) <= SMALL_SCREEN then
		-- Above the jump button. Sprint is to its left.
		button.AnchorPoint = Vector2.new(0.5, 1)
		button.Position = UDim2.new(1, -62, 1, -102)
	else
		-- To the left of the jump button. Sprint is above it.
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.new(1, -184, 1, -150)
	end
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(update)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
player:GetAttributeChangedSignal("AbilitySlots"):Connect(update)
update()

Menus.onChanged(function(open)
	button.Visible = open == nil
end)

-- The server makes this once its map is built, so a slow start needs a long wait.
local action = player:WaitForChild("GameplayContext", 600):WaitForChild("DashAction") :: InputAction
local binding = action:WaitForChild("Button") :: InputBinding
binding.UIButton = button

RunService.PreRender:Connect(function()
	-- Nobody can dash behind the loading screen, or they would arrive somewhere else.
	local canDash = not TravelScreen.isUp()
	if action.Enabled ~= canDash then
		action.Enabled = canDash
	end

	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local ready = root and root:GetAttribute("DashReady")
	local left = if type(ready) == "number" then math.clamp((ready - time()) / Config.Moves.Dash.Cooldown, 0, 1) else 0
	if left > 0 then
		shade.Visible = true
		shade.Size = UDim2.fromScale(1, left)
	elseif shade.Visible then
		shade.Visible = false
		UiStyle.pop(button)
	end
end)