--!strict
-- Moving pictures of fighters, and the small square cards that show them.

local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BeastIdles = require(Shared:WaitForChild("BeastIdles"))
local Economy = require(Shared:WaitForChild("Economy"))
local Fighters = require(Shared:WaitForChild("Fighters"))
local HeroIdles = require(Shared:WaitForChild("HeroIdles"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local NeonBox = require(script.Parent:WaitForChild("NeonBox"))
local Settings = require(script.Parent:WaitForChild("Settings"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local FIELD_OF_VIEW = 40
-- What a square picture shows, in studs from the middle of the hero: from above the knees to the
-- top of the hair, with both arms. A wide one shows less of the legs.
local BOTTOM = -2
local VIEW = 5.2
local FEET = 1.2 -- how much lower a tall picture can look, to the feet
local FURTHEST = 1.35 -- how much further away the camera goes for big hats and wings
-- The same for big heroes with bones, and the lowest point: all nine tails and the paws of the fox.
local BEAST_FIT, BEAST_BOTTOM = 2.7, -4
local LONGEST_FRAME = 1 / 20 -- as in HeroIdle
local MANY = 6 -- with more pictures than this on screen, only half of them move in each frame
local SIZE = 76.5 -- pixels, of a card
local PICTURE = Vector2.new(101, 84) -- on a card, and bigger than it, so the hero stands out of it a little

-- The icon and colour of each kind of hero. Sign replaces the icon if there are none.
local CLASSES: { [string]: { Icon: string, Sign: string, Color: Color3 } } = {
	Ninja = { Icon = "ninja", Sign = "忍", Color = Color3.fromRGB(190, 130, 255) },
	Swordsman = { Icon = "sword", Sign = "剣", Color = Color3.fromRGB(255, 120, 90) },
	Sorcerer = { Icon = "moon-with-stars", Sign = "魔", Color = Color3.fromRGB(110, 200, 255) },
	Robot = { Icon = "gear", Sign = "機", Color = Color3.fromRGB(170, 230, 110) },
}

type Picture = {
	Camera: Camera,
	Shift: number, -- so they don't all move together
	Turn: number, -- 0 or 1, for the frames in which it moves if there are many
	Fit: number, -- 1, or more for a hero that is too big for the picture
	Bottom: number, -- the lowest point it shows
	Beast: BeastIdles.Beast?, -- for heroes with bones
	Model: Model?,
	Pieces: HeroIdles.Pieces, -- empty for heroes without an idle, which hold still
	Parents: { GuiBase2d },
	Load: (() -> ())?, -- puts the model in, the first time the picture is seen
}

local pictures: { [ViewportFrame]: Picture } = {}

local HeroCards = {}

HeroCards.Size = SIZE
HeroCards.Classes = CLASSES

-- The camera stands still in front of the hero.
local function aim(frame: ViewportFrame, picture: Picture)
	local size = frame.AbsoluteSize
	if size.X < 1 or size.Y < 1 then
		return
	end
	-- A narrow picture needs more distance, or it cuts off the arms.
	local square = VIEW * picture.Fit
	local height = square * size.Y / size.X
	local middle = picture.Bottom - math.min(height - square, FEET) + height / 2
	local distance = height / 2 / math.tan(math.rad(FIELD_OF_VIEW / 2))
	picture.Camera.CFrame = CFrame.lookAt(Vector3.new(0, middle + 0.4, -distance), Vector3.new(0, middle, 0))
end

local function getFit(model: Model): number
	local top, side = 0, 0
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local place, half = part.CFrame, part.Size / 2
			local right, up, back = place.RightVector * half.X, place.UpVector * half.Y, place.LookVector * half.Z
			top = math.max(top, place.Y + math.abs(right.Y) + math.abs(up.Y) + math.abs(back.Y))
			side = math.max(side, math.abs(place.X) + math.abs(right.X) + math.abs(up.X) + math.abs(back.X))
		end
	end
	return math.clamp(math.max((top - BOTTOM) / VIEW, side * 2 / VIEW), 1, FURTHEST)
end

local now, frames, shown = 0, 0, 0
local nextTurn = 0
RunService.RenderStepped:Connect(function(deltaTime)
	now += math.min(deltaTime, LONGEST_FRAME)
	frames += 1
	local resting = Settings.get("LowGraphics") or GuiService.ReducedMotionEnabled
	local isMany = shown > MANY
	shown = 0
	for frame, picture in pictures do
		if NeonBox.isShown(frame, picture.Parents) then
			shown += 1
			local load = picture.Load
			if load then
				picture.Load = nil
				task.spawn(load)
			end
			local model = picture.Model
			local body = model and model.PrimaryPart
			if resting or (isMany and picture.Turn ~= frames % 2) then
				continue
			end
			if model and body and next(picture.Pieces) then
				local parts: { BasePart }, places: { CFrame } = {}, {}
				HeroIdles.addPlaces(model, body, picture.Pieces, now + picture.Shift, parts, places)
				for index, part in parts do
					part.CFrame = places[index]
				end
			elseif picture.Beast then
				BeastIdles.pose(picture.Beast, now + picture.Shift, 1)
			end
		end
	end
end)

-- A picture of a fighter doing its idle. The parent must already be on screen.
function HeroCards.createPicture(parent: GuiObject, id: string, modifier: string?, size: UDim2, position: UDim2): ViewportFrame
	local frame = Instance.new("ViewportFrame")
	frame.Name = "Picture"
	frame.Size = size
	frame.Position = position
	frame.BackgroundTransparency = 1
	frame.Ambient = Color3.fromRGB(190, 190, 200)
	local camera = Instance.new("Camera")
	camera.FieldOfView = FIELD_OF_VIEW
	camera.Parent = frame
	frame.CurrentCamera = camera
	frame.Parent = parent

	nextTurn = 1 - nextTurn
	local picture: Picture = { Camera = camera, Shift = math.random() * 60, Turn = nextTurn, Fit = 1, Bottom = BOTTOM, Pieces = {}, Parents = NeonBox.getParents(frame) }
	-- Models have many parts, so a long list only copies the ones on screen.
	-- The server makes them, and they can arrive a little later.
	picture.Load = function()
		local folder = ReplicatedStorage:WaitForChild("FighterPictures")
		local name = if modifier then `{id}/{modifier}` else id
		local model = folder:WaitForChild(name, 10) or folder:FindFirstChild(id)
		if not model or not model:IsA("Model") or not pictures[frame] then
			return
		end
		local hero = model:Clone()
		for _, part in hero:GetChildren() do
			if part:IsA("BasePart") and part:HasTag("HeroLimb") then
				HeroIdles.addPiece(picture.Pieces, part)
			end
		end
		picture.Model = hero
		picture.Fit = getFit(hero)
		picture.Beast = BeastIdles.read(hero)
		if picture.Beast then
			picture.Fit, picture.Bottom = BEAST_FIT, BEAST_BOTTOM
		end
		aim(frame, picture)
		hero.Parent = frame
	end
	aim(frame, picture)
	frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		aim(frame, picture)
	end)
	pictures[frame] = picture
	frame.Destroying:Connect(function()
		pictures[frame] = nil
	end)
	return frame
end

export type Neon = NeonBox.Neon

-- Fills a box from UiStyle with neon in the colours of the hero's rarity. See NeonBox.
function HeroCards.light(box: GuiObject, id: string): Neon
	local rarity = Economy.getRarity(id)
	return NeonBox.hero(box, if rarity then rarity.Name else "Rare")
end

-- Heroes made of meshes would stay empty or grey for a few seconds the first time they are shown,
-- which spoils the reveal. So their meshes and pictures load in the background from the start.
task.spawn(function()
	local folder = ReplicatedStorage:WaitForChild("FighterPictures", 600)
	local meshes: { Instance } = {}
	for _, item in if folder then folder:GetDescendants() else {} do
		if item:IsA("MeshPart") or item:IsA("SurfaceAppearance") then
			table.insert(meshes, item)
		end
	end
	ContentProvider:PreloadAsync(meshes)
end)

export type Card = {
	Cell: Frame, -- the place of the card in its grid
	Button: TextButton,
	setCount: (count: number) -> (),
	setSelected: (selected: boolean) -> (),
	setPicked: (picked: boolean) -> (), -- to sell: red instead of neon
}

-- A neon box in the colour of the fighter's rarity, with the fighter standing out of it, for a grid
-- with cells of HeroCards.Size. On top are its Yen per second, an icon for its class, and small marks
-- if it is in the house, follows the player or is in the hotbar. The full name with its modifier
-- belongs in the details.
function HeroCards.create(parent: Instance, name: string, fighter: Economy.Owned, isPlaced: boolean): Card
	local cell, button = Widgets.createCard(parent, name)
	local neon = HeroCards.light(button, fighter.Id)
	HeroCards.createPicture(button, fighter.Id, fighter.Modifier, UDim2.fromOffset(PICTURE.X, PICTURE.Y), UDim2.new(0.5, -PICTURE.X / 2, 1, -PICTURE.Y - 2))

	local design = Fighters[fighter.Id]
	Widgets.addName(button, if design then design.Name else fighter.Id)
	local money = Widgets.createText(button, "Money", UDim2.new(1, -24, 0, 18), UDim2.fromOffset(6, 4), 14)
	money.TextXAlignment = Enum.TextXAlignment.Left
	money.TextColor3 = UiStyle.Colors.Yellow
	UiStyle.fadeLetters(money)
	money.Text = `¥{Widgets.shortNumber(Economy.getIncome(fighter))}/s`
	money.ZIndex = 4

	local class = if design then CLASSES[design.Class] else nil
	if class then
		local icon = UiStyle.icon(button, class.Icon, class.Sign, 18, class.Color)
		icon.Name = "Class"
		icon.Position = UDim2.new(1, -23, 0, 5)
		icon.ZIndex = 4
	end
	local marks = 0
	local function addMark(icon: string, sign: string, color: Color3)
		local mark = UiStyle.icon(button, icon, sign, 15, color)
		mark.Name = "Mark"
		mark.Position = UDim2.fromOffset(6 + marks * 16, 24)
		mark.ZIndex = 4
		marks += 1
	end
	if isPlaced then
		addMark("house", "家", UiStyle.Colors.Green)
	end
	if fighter.Pet then
		addMark("heart", "友", Color3.fromRGB(255, 110, 150))
	end
	if fighter.Ability then
		addMark("lightning-bolt", "力", UiStyle.Colors.Accent)
	end
	local badge = Widgets.createText(button, "Count", UDim2.fromOffset(34, 16), UDim2.new(1, -39, 0, 25), 13)
	badge.TextXAlignment = Enum.TextXAlignment.Right
	UiStyle.fadeLetters(badge)
	badge.ZIndex = 4
	badge.Visible = false

	return {
		Cell = cell,
		Button = button,
		setCount = function(count: number)
			badge.Visible = count > 1
			badge.Text = `x{count}`
		end,
		setSelected = function(selected: boolean)
			neon.setSelected(selected)
			Widgets.chooseCard(cell, button, selected)
		end,
		setPicked = function(picked: boolean)
			if picked then
				neon.setPicked()
			else
				neon.setLit(true)
			end
		end,
	}
end

return HeroCards
