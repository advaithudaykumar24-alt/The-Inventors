--!strict
-- The Slide and Trick buttons, with the keys to press. On a phone players tap them, or hold Slide to slide on.
-- Simulation/Parkour does the moves, so they are only there where it works: in the Ninja Village.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Parkour = require(Shared:WaitForChild("Simulation"):WaitForChild("Parkour")) :: any
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Dock = require(script.Parent:WaitForChild("Dock"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local TravelScreen = require(script.Parent:WaitForChild("TravelScreen"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

-- The same places and sizes as in DashButton, which stands between these.
local SIZE = Vector2.new(98, 48)
local SMALL_SCREEN = 500
local HOTBAR_MIDDLE = 74
local HOTBAR_FULL, HOTBAR_SMALLEST = 600, 0.8
local SLOT, SLOT_GAP = 92, 8 -- the hotbar's slots
local GAP = 8
local DASH = 22 + SIZE.X -- from the hotbar to the end of the Dash button

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "Moves"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

type Face = { Button: TextButton, Key: TextLabel, Keys: { string }, Action: InputAction? }

local function addFace(name: string, icon: string, sign: string, theme: UiStyle.Theme, keys: { string }): Face
	local button = Dock.createFace(gui, name, SIZE, icon, sign, theme)
	local title = Widgets.createText(button, "Title", UDim2.new(1, -Dock.FaceText - 5, 0, 22), UDim2.fromOffset(Dock.FaceText, 6), 18)
	title.Text = name
	title.ZIndex = 5
	local key = Widgets.createText(button, "Key", UDim2.new(1, -Dock.FaceText - 5, 0, 14), UDim2.fromOffset(Dock.FaceText, 27), 12)
	key.TextColor3 = UiStyle.Colors.Yellow
	key.ZIndex = 5
	return { Button = button, Key = key, Keys = keys }
end

-- The keys are those of a computer, a controller and a phone.
local slide = addFace("Slide", "person-crouching", "滑", UiStyle.Themes.Teal, { "C", "B", "Hold" })
local trick = addFace("Trick", "arrow-spin-clockwise", "技", UiStyle.Themes.Sunset, { "F", "X", "Tap" })
gui.Parent = player:WaitForChild("PlayerGui")

-- Some players have more than three slots in their hotbar.
local function getSlots(): number
	local slots = player:GetAttribute("AbilitySlots")
	return if type(slots) == "number" then slots else 3
end

local fits = true
local function update()
	local input = UserInputService.PreferredInput
	local screen = gui.AbsoluteSize
	local kind = if input == Enum.PreferredInput.Touch then 3 elseif input == Enum.PreferredInput.Gamepad then 2 else 1
	for _, face in { slide, trick } do
		face.Key.Text = face.Keys[kind]
	end
	fits = true
	if kind ~= 3 then
		-- After the Dash button, if the window is wide enough. The keys work anyway.
		local size = math.clamp(screen.Y / HOTBAR_FULL, HOTBAR_SMALLEST, 1)
		local left = (getSlots() * (SLOT + SLOT_GAP) - SLOT_GAP) / 2 * size + DASH + GAP
		for index, face in { slide, trick } do
			face.Button.AnchorPoint = Vector2.new(0, 0.5)
			face.Button.Position = UDim2.new(0.5, left + (index - 1) * (SIZE.X + GAP), 1, -4 - HOTBAR_MIDDLE * size)
		end
		fits = screen.X / 2 > left + 2 * (SIZE.X + GAP)
	elseif math.min(screen.X, screen.Y) <= SMALL_SCREEN then
		-- To the left of the jump button, and of Dash above it.
		slide.Button.AnchorPoint = Vector2.new(1, 1)
		slide.Button.Position = UDim2.new(1, -105, 1, -20 - (if getSlots() > 3 then 82 else 0))
		trick.Button.AnchorPoint = Vector2.new(0.5, 1)
		trick.Button.Position = UDim2.new(1, -62, 1, -156)
	else
		slide.Button.AnchorPoint = Vector2.new(1, 0.5)
		slide.Button.Position = UDim2.new(1, -184, 1, -92)
		trick.Button.AnchorPoint = Vector2.new(1, 0.5)
		trick.Button.Position = UDim2.new(1, -184, 1, -208)
	end
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(update)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
player:GetAttributeChangedSignal("AbilitySlots"):Connect(update)
update()

-- The server makes this once its map is built, so a slow start needs a long wait.
local context = player:WaitForChild("GameplayContext", 600) :: InputContext
local function connect(face: Face, name: string)
	local action = context:WaitForChild(name) :: InputAction
	local binding = action:WaitForChild("Button") :: InputBinding
	binding.UIButton = face.Button
	face.Action = action
end
connect(slide, "RollAction")
connect(trick, "TrickAction")

RunService.PreRender:Connect(function()
	local camera = Workspace.CurrentCamera
	local isFilm = camera ~= nil and camera.CameraType == Enum.CameraType.Scriptable -- such as LeapScene
	gui.Enabled = fits and not isFilm and Menus.getOpen() == nil and Parkour.isAllowed(player)
	local canMove = not TravelScreen.isUp()
	for _, face in { slide, trick } do
		local action = face.Action
		if action and action.Enabled ~= canMove then
			action.Enabled = canMove
		end
	end
end)
