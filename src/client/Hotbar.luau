--!strict
-- The ability slots at the bottom, three or with a gamepass five: who is in them, the key to press, and under each one the
-- seconds until it can be used again. Heroes are put in them in the Heroes menu.
-- Pressing one goes through the input actions of Shared/Simulation, so the server and this
-- device both work it out in Simulation/HeroPowers. Nothing here uses an ability itself. In a race only the
-- first three count, and one of them may have to rest: see RaceMath.getResting.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Fighters = require(Shared:WaitForChild("Fighters"))
local RaceConfig = require(Shared:WaitForChild("Race"):WaitForChild("RaceConfig"))
local RaceMath = require(Shared:WaitForChild("Race"):WaitForChild("RaceMath"))
local HeroPowers = require(Shared:WaitForChild("Simulation"):WaitForChild("HeroPowers"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local HeroCards = require(script.Parent:WaitForChild("HeroCards"))
local HeroesPage = require(script.Parent:WaitForChild("HeroesPage"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local player = Players.LocalPlayer
local Colors = UiStyle.Colors

local SIZE, GAP = 84, 20
local PICTURE = SIZE + GAP -- bigger than the slot, so the hero stands out of it, but never over the next one
local NUMBER_HEIGHT = 32 -- the seconds, under the slot
local NUMBER_WIDTH = 31 -- how wide "0.0" is
local PHONE_SCALE = 0.8 -- so it fits between the thumbstick and the jump button
local GAMEPAD_KEYS = { "L1", "R1", "Y", "◄", "►" }
local TOUCH_SIDE = 150 -- pixels on each side that the thumbstick and the jump button need

type Slot = {
	Button: TextButton,
	Key: TextLabel,
	Name: TextLabel,
	Plus: TextLabel,
	Seconds: TextLabel,
	Picture: ViewportFrame?,
	Neon: HeroCards.Neon?,
	Shown: string, -- the hero in the picture
	Hero: string?, -- the id of the hero in it
	Shade: Frame, -- over a hero who rests in this race
	Waiting: boolean,
}

local Hotbar = {}

-- How many slots this player has. PassService sets the attribute.
function Hotbar.getSlots(): number
	local slots = player:GetAttribute("AbilitySlots")
	if player:GetAttribute("Racing") then
		return RaceConfig.Loadout.Slots
	end
	return if type(slots) == "number" then slots else Config.AbilitySlots
end

-- From the middle of the screen to the end of the slots, in pixels before it is made smaller.
function Hotbar.getEnd(): number
	return (Hotbar.getSlots() * (SIZE + GAP) - GAP) / 2
end

-- onEmpty runs when an empty slot is tapped.
function Hotbar.create(onEmpty: () -> ()): ({ HeroesPage.OwnedFighter }) -> ()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hotbar"
	gui.ResetOnSpawn = false
	-- Between the thumbstick and the jump button.
	local area = Instance.new("Frame")
	area.Name = "Slots"
	area.AnchorPoint = Vector2.new(0.5, 1)
	area.Position = UDim2.new(0.5, 0, 1, -4)
	area.BackgroundTransparency = 1
	local scale = Instance.new("UIScale")
	scale.Parent = area
	area.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")
	local function fit()
		local count = Hotbar.getSlots()
		local width = count * (SIZE + GAP) - GAP
		area.Size = UDim2.fromOffset(width, SIZE + NUMBER_HEIGHT)
		scale.Scale = math.clamp(gui.AbsoluteSize.Y / 600, PHONE_SCALE, 1)
		if count > Config.AbilitySlots and UserInputService.PreferredInput == Enum.PreferredInput.Touch then
			scale.Scale = math.min(scale.Scale, math.max((gui.AbsoluteSize.X - TOUCH_SIDE * 2) / width, 0.45))
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)

	local slots: { Slot } = {}
	for index = 1, Config.MaxAbilitySlots do
		local left = (index - 1) * (SIZE + GAP)
		local button = Widgets.createButton(area, `Slot{index}`, UDim2.fromOffset(SIZE, SIZE), UDim2.fromOffset(left, 0), Colors.Panel)
		button.Text = ""
		-- An empty slot is only an outline, with the world behind it. The shadow would be a dark tint in
		-- the box. With a hero in it, the slot fills with the neon colour of its rarity.
		button.BackgroundTransparency = 1
		local edge = button:FindFirstChild("Edge")
		if edge then
			edge:Destroy()
		end
		local plus = Widgets.createText(button, "Plus", UDim2.new(1, 0, 0, 44), UDim2.new(0, 0, 0.5, -26), 44)
		plus.Text = "+"
		plus.TextColor3 = Colors.Soft
		-- Digits have different widths, so a number in the middle would shake while it counts. This one
		-- starts at the same place every time.
		local seconds = Widgets.createText(area, `Seconds{index}`, UDim2.fromOffset(SIZE, NUMBER_HEIGHT), UDim2.fromOffset(left + (SIZE - NUMBER_WIDTH) / 2, SIZE + 2), 28)
		seconds.TextXAlignment = Enum.TextXAlignment.Left
		seconds.Text = ""
		local name = Widgets.createText(button, "AbilityName", UDim2.new(1, 6, 0, 18), UDim2.new(0, -3, 1, -18), 18)
		name.ZIndex = 4
		local key = Widgets.createText(button, "Key", UDim2.fromOffset(40, 21), UDim2.fromOffset(5, 1), 21)
		key.TextXAlignment = Enum.TextXAlignment.Left
		key.TextColor3 = Colors.Yellow
		key.ZIndex = 4
		local shade = Instance.new("Frame")
		shade.Name = "Resting"
		shade.Size = UDim2.fromScale(1, 1)
		shade.BackgroundColor3 = Color3.new()
		shade.BackgroundTransparency = 0.3
		shade.ZIndex = 3
		shade.Visible = false
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 14)
		corner.Parent = shade
		local rests = Widgets.createText(shade, "Words", UDim2.new(1, -8, 0, 40), UDim2.new(0, 4, 0.5, -26), 16)
		rests.TextWrapped = true
		rests.Text = "Rests this race"
		rests.ZIndex = 4
		shade.Parent = button
		slots[index] = { Button = button, Key = key, Name = name, Plus = plus, Seconds = seconds, Shade = shade, Shown = "", Waiting = false }

		button.Activated:Connect(function()
			if not slots[index].Hero and not player:GetAttribute("Racing") then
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
			slot.Key.Text = if input == Enum.PreferredInput.Gamepad then GAMEPAD_KEYS[index]
				elseif input == Enum.PreferredInput.Touch then ""
				else tostring(index)
		end
	end
	-- Hides the slots that need a gamepass.
	local function updateSlots()
		for index, slot in slots do
			slot.Button.Visible = index <= Hotbar.getSlots()
			slot.Seconds.Visible = slot.Button.Visible
			slot.Shade.Visible = slot.Hero ~= nil and player:GetAttribute("RaceRest") == index
		end
		fit()
	end
	player:GetAttributeChangedSignal("AbilitySlots"):Connect(updateSlots)
	player:GetAttributeChangedSignal("Racing"):Connect(updateSlots)
	player:GetAttributeChangedSignal("RaceRest"):Connect(updateSlots)
	updateSlots()
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(function()
		updateKeys()
		fit()
	end)

	Menus.onChanged(function(open)
		area.Visible = open == nil
	end)

	RunService.PreRender:Connect(function()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		for index, slot in slots do
			local hero = slot.Hero
			local left = if root and hero then HeroPowers.getReady(player, root, index) - time() else 0
			if left > 0 then
				slot.Waiting = true
				-- Rounded up, so it never says 0.0 while the ability can't be used yet.
				slot.Seconds.Text = string.format("%.1f", math.ceil(left * 10) / 10)
			elseif slot.Waiting then
				slot.Waiting = false
				slot.Seconds.Text = ""
				if hero then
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
			slot.Hero = if hero and design then hero.Id else nil
			slot.Plus.Visible = design == nil
			slot.Name.Text = if hero and design then RaceMath.getDesign(hero.Id).Name else "Empty"
			slot.Name.TextColor3 = if design then Colors.White else Colors.Soft
			local wanted = if hero then `{hero.Id}/{hero.Modifier or ""}` else ""
			if wanted ~= slot.Shown then
				slot.Shown = wanted
				if slot.Picture then
					slot.Picture:Destroy()
					slot.Picture = nil
				end
				if slot.Neon then
					slot.Neon.destroy()
					slot.Neon = nil
					slot.Button.BackgroundTransparency = 1
				end
				if hero then
					slot.Neon = HeroCards.light(slot.Button, hero.Id)
					slot.Picture = HeroCards.createPicture(slot.Button, hero.Id, hero.Modifier, UDim2.fromOffset(PICTURE, PICTURE), UDim2.new(0.5, -PICTURE / 2, 1, -PICTURE - 2))
				end
			end
		end
		updateKeys()
		updateSlots()
	end
end

return Hotbar
