--!strict
-- The three ability slots at the bottom: who is in them, the key to press, and how long until
-- each can be used again. Heroes are put in them in the Heroes menu.
-- Pressing one goes through the input actions of Shared/Simulation, so the server and this
-- device both work it out in Simulation/PlayerMovement. Nothing here uses an ability itself.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Fighters = require(Shared:WaitForChild("Fighters"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local HeroCards = require(script.Parent:WaitForChild("HeroCards"))
local HeroesPage = require(script.Parent:WaitForChild("HeroesPage"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local player = Players.LocalPlayer
local Colors = UiStyle.Colors

local SIZE, GAP = 64, 9
local PICTURE = 92 -- bigger than the slot, so the hero stands out of it
local GAMEPAD_KEYS = { "L1", "R1", "Y" }

type Slot = {
	Button: TextButton,
	Key: TextLabel,
	Name: TextLabel,
	Plus: TextLabel,
	Shade: Frame,
	Seconds: TextLabel,
	Picture: ViewportFrame?,
	Shown: string, -- the hero in the picture
	Class: string?,
	Waiting: boolean,
}

local Hotbar = {}

-- onEmpty runs when an empty slot is tapped.
function Hotbar.create(onEmpty: () -> ()): ({ HeroesPage.OwnedFighter }) -> ()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hotbar"
	gui.ResetOnSpawn = false
	-- Between the thumbstick and the jump button.
	local area = Instance.new("Frame")
	area.Name = "Slots"
	area.AnchorPoint = Vector2.new(0.5, 1)
	area.Position = UDim2.new(0.5, 0, 1, -12)
	area.Size = UDim2.fromOffset(Config.AbilitySlots * (SIZE + GAP) - GAP, SIZE)
	area.BackgroundTransparency = 1
	area.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")

	local slots: { Slot } = {}
	for index = 1, Config.AbilitySlots do
		local button = Widgets.createButton(area, `Slot{index}`, UDim2.fromOffset(SIZE, SIZE), UDim2.fromOffset((index - 1) * (SIZE + GAP), 0), Colors.Panel)
		button.Text = ""
		local plus = Widgets.createText(button, "Plus", UDim2.new(1, 0, 0, 34), UDim2.new(0, 0, 0.5, -20), 34)
		plus.Text = "+"
		plus.TextColor3 = Colors.Soft
		local shade = Instance.new("Frame")
		shade.Name = "Shade"
		shade.AnchorPoint = Vector2.new(0, 1)
		shade.Position = UDim2.fromScale(0, 1)
		shade.Size = UDim2.fromScale(1, 0)
		shade.BackgroundColor3 = Colors.Outline
		shade.BackgroundTransparency = 0.3
		shade.BorderSizePixel = 0
		shade.ZIndex = 3
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = shade
		shade.Parent = button
		local seconds = Widgets.createText(button, "Seconds", UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0.5, -18), 30)
		seconds.ZIndex = 4
		seconds.Text = ""
		local name = Widgets.createText(button, "AbilityName", UDim2.new(1, 6, 0, 14), UDim2.new(0, -3, 1, -14), 14)
		name.ZIndex = 4
		local key = Widgets.createText(button, "Key", UDim2.fromOffset(34, 17), UDim2.fromOffset(4, 1), 17)
		key.TextXAlignment = Enum.TextXAlignment.Left
		key.TextColor3 = Colors.Yellow
		key.ZIndex = 4
		slots[index] = { Button = button, Key = key, Name = name, Plus = plus, Shade = shade, Seconds = seconds, Shown = "", Waiting = false }

		button.Activated:Connect(function()
			if not slots[index].Class then
				onEmpty()
			end
		end)
		task.spawn(function()
			-- The server makes this once its map is built, so a slow start needs a long wait.
			local action = player:WaitForChild("GameplayContext", 600):WaitForChild(`Ability{index}Action`)
			local binding = action:WaitForChild("Button") :: InputBinding
			binding.UIButton = button
		end)
	end

	local function updateKeys()
		local input = UserInputService.PreferredInput
		for index, slot in slots do
			slot.Key.Text = if slot.Class == "Robot"
				then "AUTO"
				elseif input == Enum.PreferredInput.Gamepad then GAMEPAD_KEYS[index]
				elseif input == Enum.PreferredInput.Touch then ""
				else tostring(index)
		end
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(updateKeys)

	Menus.onChanged(function(open)
		area.Visible = open == nil
	end)

	RunService.PreRender:Connect(function()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		for _, slot in slots do
			local class = slot.Class
			local ready = if root and class then root:GetAttribute(`{class}Ready`) else nil
			local left = if type(ready) == "number" then ready - time() else 0
			local ability = if class then (Config.Abilities :: any)[class] else nil
			if left > 0 and ability then
				slot.Waiting = true
				slot.Shade.Size = UDim2.fromScale(1, math.min(left / ability.Cooldown, 1))
				slot.Seconds.Text = tostring(math.ceil(left))
			elseif slot.Waiting then
				slot.Waiting = false
				slot.Shade.Size = UDim2.fromScale(1, 0)
				slot.Seconds.Text = ""
				if class then
					UiStyle.pop(slot.Button)
				end
			end
		end
	end)

	updateKeys()
	return function(owned: { HeroesPage.OwnedFighter })
		local heroes: { [number]: HeroesPage.OwnedFighter } = {}
		for _, fighter in owned do
			if fighter.Ability then
				heroes[fighter.Ability] = fighter
			end
		end
		for index, slot in slots do
			local hero = heroes[index]
			local design = if hero then Fighters[hero.Id] else nil
			slot.Class = if design then design.Class else nil
			slot.Plus.Visible = design == nil
			slot.Name.Text = if design then (Config.Abilities :: any)[design.Class].Name else "Empty"
			slot.Name.TextColor3 = if design then Colors.White else Colors.Soft
			local wanted = if hero then `{hero.Id}/{hero.Modifier or ""}` else ""
			if wanted ~= slot.Shown then
				slot.Shown = wanted
				if slot.Picture then
					slot.Picture:Destroy()
					slot.Picture = nil
				end
				if hero then
					slot.Picture = HeroCards.createPicture(slot.Button, hero.Id, hero.Modifier, UDim2.fromOffset(PICTURE, PICTURE), UDim2.new(0.5, -PICTURE / 2, 1, -PICTURE - 2))
				end
			end
		end
		updateKeys()
	end
end

return Hotbar
