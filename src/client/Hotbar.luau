--!strict
-- The three ability slots at the bottom: who is in them, the key to press, and under each one the
-- seconds until it can be used again. Heroes are put in them in the Heroes menu.
-- Pressing one goes through the input actions of Shared/Simulation, so the server and this
-- device both work it out in Simulation/PlayerMovement. Nothing here uses an ability itself.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Economy = require(Shared:WaitForChild("Economy"))
local Fighters = require(Shared:WaitForChild("Fighters"))
local PowerState = require(Shared:WaitForChild("Simulation"):WaitForChild("PowerState"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local AncientCard = require(script.Parent:WaitForChild("AncientCard"))
local FoxCard = require(script.Parent:WaitForChild("FoxCard"))
local ForestCard = require(script.Parent:WaitForChild("ForestCard"))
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
local GAMEPAD_KEYS = { "L1", "R1", "Y" }

-- Heroes with a living picture instead of a model, the same one as on their card after a delivery. It reacts to the
-- pointer, and to their ability.
local LIVING: { [string]: typeof(FoxCard.dress) } = { GearGuardian = FoxCard.dress, RootQueen = ForestCard.dress :: any, MoonlitMaster = AncientCard.dress :: any }

type Slot = {
	Button: TextButton,
	Key: TextLabel,
	Name: TextLabel,
	Plus: TextLabel,
	Seconds: TextLabel,
	Picture: ViewportFrame?,
	Neon: HeroCards.Neon?,
	Living: { Box: Frame, Hover: (isHovering: boolean) -> (), Pause: (isOff: boolean) -> () }?,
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
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- the living pictures need it
	-- Between the thumbstick and the jump button.
	local area = Instance.new("Frame")
	area.Name = "Slots"
	area.AnchorPoint = Vector2.new(0.5, 1)
	area.Position = UDim2.new(0.5, 0, 1, -4)
	area.Size = UDim2.fromOffset(Config.AbilitySlots * (SIZE + GAP) - GAP, SIZE + NUMBER_HEIGHT)
	area.BackgroundTransparency = 1
	local scale = Instance.new("UIScale")
	scale.Parent = area
	area.Parent = gui
	gui.Parent = player:WaitForChild("PlayerGui")
	local function fit()
		scale.Scale = math.clamp(gui.AbsoluteSize.Y / 600, PHONE_SCALE, 1)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()

	local slots: { Slot } = {}
	for index = 1, Config.AbilitySlots do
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
		slots[index] = { Button = button, Key = key, Name = name, Plus = plus, Seconds = seconds, Shown = "", Waiting = false }

		local function hover(isHovering: boolean)
			local living = slots[index].Living
			if living then
				living.Hover(isHovering)
			end
		end
		button.MouseEnter:Connect(function()
			hover(true)
		end)
		button.MouseLeave:Connect(function()
			hover(false)
		end)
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

	-- The living pictures rest while a menu or a cutscene hides them.
	local function isHidden(): boolean
		return not area.Visible or not gui.Enabled
	end
	local function rest()
		for _, slot in slots do
			if slot.Living then
				slot.Living.Pause(isHidden())
			end
		end
	end
	gui:GetPropertyChangedSignal("Enabled"):Connect(rest)
	Menus.onChanged(function(open)
		area.Visible = open == nil
		rest()
	end)

	RunService.PreRender:Connect(function()
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		for _, slot in slots do
			local class = slot.Class
			local left = if root and class then PowerState.getReady(character, class) - time() else 0
			-- While a long ability is on, the seconds that are left of it are green.
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local on = if humanoid and class then select(2, PowerState.get(humanoid, class)) - time() else 0
			local isOn = on > 0 and (Config.Abilities :: any)[class].Time > 2
			slot.Seconds.TextColor3 = if isOn then Colors.Green else Colors.White
			if isOn then
				left = on
			end
			if left > 0 then
				slot.Waiting = true
				-- Rounded up, so it never says 0.0 while the ability can't be used yet.
				slot.Seconds.Text = string.format("%.1f", math.ceil(left * 10) / 10)
			elseif slot.Waiting then
				slot.Waiting = false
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
			slot.Class = if design then design.Ability else nil
			slot.Plus.Visible = design == nil
			slot.Name.Text = if design then (Config.Abilities :: any)[design.Ability].Name else "Empty"
			slot.Name.TextColor3 = if design then Colors.White else Colors.Soft
			local wanted = if hero then Economy.getPicture(hero :: Economy.Owned) else ""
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
				if slot.Living then
					slot.Living.Box:Destroy()
					slot.Living = nil
				end
				local border = slot.Button:FindFirstChild("Border")
				local dress = if hero then LIVING[hero.Id] else nil
				if border and border:IsA("UIStroke") then
					border.Enabled = dress == nil -- it has its own edge
				end
				if hero and dress then
					local box = Instance.new("Frame")
					box.Name = "Living"
					box.AnchorPoint = Vector2.new(0.5, 0.5)
					box.Position, box.Size = UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(SIZE, SIZE)
					box.BorderSizePixel = 0
					local corner = Instance.new("UICorner")
					corner.CornerRadius = UDim.new(0.08, 0)
					corner.Parent = box
					box.Parent = slot.Button
					local look = dress(box, slot.Class)
					look.Show()
					look.Pause(isHidden())
					slot.Living = { Box = box, Hover = look.Hover, Pause = look.Pause }
				elseif hero then
					slot.Neon = HeroCards.light(slot.Button, hero.Id)
					slot.Picture = HeroCards.createPicture(slot.Button, hero.Id, hero.Modifier, UDim2.fromOffset(PICTURE, PICTURE), UDim2.new(0.5, -PICTURE / 2, 1, -PICTURE - 2), false, hero.Evolved)
				end
			end
		end
		updateKeys()
	end
end

return Hotbar
