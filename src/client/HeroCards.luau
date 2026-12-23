--!strict
-- Moving pictures of fighters, and the small square cards that show them.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Economy"))
local Fighters = require(Shared:WaitForChild("Fighters"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local FRAME_TIME = 1 / 30 -- pictures move 30 times a second, to be kind to phones
local DISTANCE = 5.4 -- from the camera to the fighter, close enough to show only the upper body
local HEIGHT = 1.25 -- what the camera looks at, between the chest and the hat
local SWAY = 0.5 -- how far they turn to each side
local BOUNCE = 0.2 -- studs

type Picture = {
	Camera: Camera,
	Offset: number, -- so they don't all move together
	Parents: { GuiBase2d },
	Load: (() -> ())?, -- puts the model in, the first time the picture is seen
}

local pictures: { [ViewportFrame]: Picture } = {}

local HeroCards = {}

local function aim(picture: Picture, now: number)
	local time = now + picture.Offset
	local turn = math.sin(time * 1.8) * SWAY
	local target = Vector3.new(0, HEIGHT - math.abs(math.sin(time * 3.2)) * BOUNCE, 0)
	local from = target + Vector3.new(math.sin(turn), 0.15, -math.cos(turn)) * DISTANCE
	picture.Camera.CFrame = CFrame.lookAt(from, target)
end

-- False when a menu is closed or the picture is scrolled out of sight.
local function isShown(frame: ViewportFrame, picture: Picture): boolean
	if not frame.Visible then
		return false
	end
	local top = frame.AbsolutePosition
	local bottom = top + frame.AbsoluteSize
	for _, parent in picture.Parents do
		if parent:IsA("GuiObject") and not parent.Visible then
			return false
		elseif parent:IsA("ScrollingFrame") then
			local low = parent.AbsolutePosition
			local high = low + parent.AbsoluteSize
			if bottom.X < low.X or bottom.Y < low.Y or top.X > high.X or top.Y > high.Y then
				return false
			end
		end
	end
	return true
end

local lastFrame = 0
RunService.RenderStepped:Connect(function()
	local now = os.clock()
	if now - lastFrame < FRAME_TIME then
		return
	end
	lastFrame = now
	for frame, picture in pictures do
		if isShown(frame, picture) then
			local load = picture.Load
			if load then
				picture.Load = nil
				task.spawn(load)
			end
			aim(picture, now)
		end
	end
end)

-- A picture of a fighter that bounces and sways. The parent must already be on screen.
function HeroCards.createPicture(parent: GuiObject, id: string, modifier: string?, size: UDim2, position: UDim2): ViewportFrame
	local frame = Instance.new("ViewportFrame")
	frame.Name = "Picture"
	frame.Size = size
	frame.Position = position
	frame.BackgroundTransparency = 1
	frame.Ambient = Color3.fromRGB(190, 190, 200)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	camera.Parent = frame
	frame.CurrentCamera = camera
	frame.Parent = parent

	local parents: { GuiBase2d } = {}
	local above: Instance? = parent
	while above and above:IsA("GuiBase2d") do
		table.insert(parents, above)
		above = above.Parent
	end
	local picture: Picture = { Camera = camera, Offset = math.random() * 10, Parents = parents }
	-- Models have many parts, so a long list only copies the ones on screen.
	-- The server makes them, and they can arrive a little later.
	picture.Load = function()
		local folder = ReplicatedStorage:WaitForChild("FighterPictures")
		local name = if modifier then `{id}/{modifier}` else id
		local model = folder:WaitForChild(name, 10) or folder:FindFirstChild(id)
		if model and pictures[frame] then
			model:Clone().Parent = frame
		end
	end
	aim(picture, os.clock())
	pictures[frame] = picture
	frame.Destroying:Connect(function()
		pictures[frame] = nil
	end)
	return frame
end

export type Card = {
	Button: TextButton,
	setCount: (count: number) -> (),
	setSelected: (selected: boolean) -> (),
}

-- A square with the fighter's picture, short name and Yen per second. The full name with
-- its modifier belongs in the details, because the picture already shows the look.
function HeroCards.create(parent: Instance, name: string, fighter: Economy.Owned, size: UDim2): Card
	local button = Widgets.createButton(parent, name, size, UDim2.new(), Widgets.getColor(fighter))
	button.Text = ""
	HeroCards.createPicture(button, fighter.Id, fighter.Modifier, UDim2.new(1, 12, 1, -20), UDim2.fromOffset(-6, -4))

	local design = Fighters[fighter.Id]
	local title = Widgets.createText(button, "FighterName", UDim2.new(1, 8, 0, 14), UDim2.new(0, -4, 1, -27), 12)
	title.Text = if design then design.Name else fighter.Id
	local money = Widgets.createText(button, "Money", UDim2.new(1, 8, 0, 15), UDim2.new(0, -4, 1, -13), 14)
	money.TextColor3 = UiStyle.Colors.Yellow
	money.Text = `¥{Widgets.shortNumber(Economy.getIncome(fighter))}/s`

	local badge = Widgets.createText(button, "Count", UDim2.fromOffset(34, 16), UDim2.new(1, -30, 0, -2), 15)
	badge.TextXAlignment = Enum.TextXAlignment.Right
	badge.Visible = false
	if fighter.Pet then
		local pet = Widgets.createText(button, "Pet", UDim2.fromOffset(30, 14), UDim2.new(0, -4, 0, -2), 13)
		pet.TextXAlignment = Enum.TextXAlignment.Left
		pet.TextColor3 = UiStyle.Colors.Yellow
		pet.Text = "PET"
	end
	if fighter.Ability then
		-- The number of its hotbar slot.
		local slot = Widgets.createText(button, "Slot", UDim2.fromOffset(20, 20), UDim2.new(1, -17, 0, -4), 17)
		slot.Text = tostring(fighter.Ability)
		UiStyle.box(slot, UiStyle.Colors.Accent, 7, 2.5)
	end
	local border = button:FindFirstChild("Border") :: UIStroke

	return {
		Button = button,
		setCount = function(count: number)
			badge.Visible = count > 1
			badge.Text = `x{count}`
		end,
		setSelected = function(selected: boolean)
			border.Color = if selected then UiStyle.Colors.White else UiStyle.Colors.Outline
		end,
	}
end

return HeroCards
