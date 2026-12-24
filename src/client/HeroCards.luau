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
local Settings = require(script.Parent:WaitForChild("Settings"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local FIELD_OF_VIEW = 40
-- What a square picture shows, in studs from the middle of the hero: from above the knees to the
-- top of the hair, with both arms.
local BOTTOM = -2
local VIEW = 5.2
local FEET = 1.2 -- how much lower a tall picture can look, to the feet
local FURTHEST = 1.35 -- how much further away the camera goes for big hats and wings
-- The same for big heroes with bones, and the lowest point: all nine tails and the paws of the fox.
local BEAST_FIT, BEAST_BOTTOM = 2.7, -4
local LONGEST_FRAME = 1 / 20 -- as in HeroIdle
local PICTURE = 120 -- pixels, on a card. Bigger than the card, so the hero stands out of it.
-- The two colours that the backdrop of each rarity blends between. Config has the soft ones, for text.
local NEON: { [string]: { Color3 } } = {
	Rare = { Color3.fromRGB(50, 225, 255), Color3.fromRGB(35, 90, 255) },
	Epic = { Color3.fromRGB(255, 90, 235), Color3.fromRGB(125, 50, 255) },
	Legendary = { Color3.fromRGB(255, 236, 60), Color3.fromRGB(255, 125, 15) },
	Ascendant = { Color3.fromRGB(255, 125, 45), Color3.fromRGB(255, 15, 65) },
	Arcane = { Color3.fromRGB(150, 255, 100), Color3.fromRGB(0, 225, 215) },
}
local DOTS = string.rep(string.rep("● ", 30) .. "\n" .. string.rep(" ●", 30) .. "\n", 20) -- like a printed comic

type Picture = {
	Camera: Camera,
	Shift: number, -- so they don't all move together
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

HeroCards.Above = 34

-- The camera stands still in front of the hero.
local function aim(frame: ViewportFrame, picture: Picture)
	local size = frame.AbsoluteSize
	if size.X < 1 or size.Y < 1 then
		return
	end
	-- A narrow picture needs more distance, or it cuts off the arms.
	local square = VIEW * picture.Fit
	local height = square * math.max(1, size.Y / size.X)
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

local now = 0
RunService.RenderStepped:Connect(function(deltaTime)
	now += math.min(deltaTime, LONGEST_FRAME)
	local resting = Settings.get("LowGraphics") or GuiService.ReducedMotionEnabled
	for frame, picture in pictures do
		if isShown(frame, picture) then
			local load = picture.Load
			if load then
				picture.Load = nil
				task.spawn(load)
			end
			local model = picture.Model
			local body = model and model.PrimaryPart
			if model and body and not resting and next(picture.Pieces) then
				local parts: { BasePart }, places: { CFrame } = {}, {}
				HeroIdles.addPlaces(model, body, picture.Pieces, now + picture.Shift, parts, places)
				for index, part in parts do
					part.CFrame = places[index]
				end
			elseif picture.Beast and not resting then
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

	local parents: { GuiBase2d } = {}
	local above: Instance? = parent
	while above and above:IsA("GuiBase2d") do
		table.insert(parents, above)
		above = above.Parent
	end
	local picture: Picture = { Camera = camera, Shift = math.random() * 60, Fit = 1, Bottom = BOTTOM, Pieces = {}, Parents = parents }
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

export type Neon = {
	setLit: (lit: boolean) -> (), -- off is a dark version of the same colours, without the glow
	setPicked: () -> (), -- plain red, until setLit
	setSelected: (selected: boolean) -> (), -- a white edge
	destroy: () -> (), -- back to a plain box
}

-- Fills a box from UiStyle with glowing neon in the colours of the hero's rarity. Call it before
-- createPicture and before adding text, because the light has to be behind them. Text on it is easiest
-- to read in white.
function HeroCards.light(box: GuiObject, id: string): Neon
	local rarity = Economy.getRarity(id)
	local colors = NEON[if rarity then rarity.Name else "Rare"] or NEON.Rare
	local first, last = colors[1], colors[2]
	local White, Ink = UiStyle.Colors.White, UiStyle.Colors.Outline
	local added: { Instance } = {}

	local shine = box:FindFirstChild("Shine") :: UIGradient
	local border = box:FindFirstChild("Border") :: UIStroke
	local before = { Color = shine.Color, Rotation = shine.Rotation, Thickness = border.Thickness, Edge = border.Color }
	shine.Rotation = 55
	border.Thickness = 2.5
	border.Color = White
	local tube = Instance.new("UIGradient") -- the edge is the brightest, like the tube of a neon sign
	tube.Rotation = 55
	tube.Parent = border
	table.insert(added, tube)

	local halo = Instance.new("UIShadow") -- the light that shines out of the box
	halo.Name = "Glow"
	halo.Color = first:Lerp(last, 0.5)
	halo.BlurRadius = UDim.new(0, 18)
	halo.Spread = UDim2.fromOffset(6, 6)
	halo.ZIndex = -1
	table.insert(added, halo)

	local dots = Instance.new("TextLabel")
	dots.Name = "Dots"
	dots.Position = UDim2.fromOffset(4, 3)
	dots.Size = UDim2.new(1, -8, 1, -6)
	dots.BackgroundTransparency = 1
	dots.ClipsDescendants = true
	dots.Font = Enum.Font.Code
	dots.TextSize = 9
	dots.LineHeight = 0.62
	dots.TextXAlignment = Enum.TextXAlignment.Left
	dots.TextYAlignment = Enum.TextYAlignment.Top
	dots.TextColor3 = last:Lerp(Ink, 0.6)
	dots.Text = DOTS
	local fade = Instance.new("UIGradient") -- strong in one corner, gone in the other
	fade.Rotation = 55
	fade.Transparency = NumberSequence.new(0.25, 1)
	fade.Parent = dots
	dots.Parent = box
	table.insert(added, dots)

	local function setLit(lit: boolean)
		local dark = if lit then 0.2 else 0.7
		box.BackgroundColor3 = White
		box.BackgroundTransparency = 0
		shine.Color = ColorSequence.new(first:Lerp(Ink, dark), last:Lerp(Ink, dark))
		local bright, edge = if lit then White else Ink, if lit then 0.15 else 0.45
		tube.Color = ColorSequence.new(first:Lerp(bright, edge), last:Lerp(bright, edge))
		halo.Parent = if lit then box else nil
	end
	setLit(true)
	return {
		setLit = setLit,
		setPicked = function()
			setLit(false)
			shine.Color = ColorSequence.new(White)
			box.BackgroundColor3 = UiStyle.Colors.Red
		end,
		setSelected = function(selected: boolean)
			tube.Enabled = not selected
			border.Thickness = if selected then 3.5 else 2.5
		end,
		destroy = function()
			for _, item in added do
				item:Destroy()
			end
			shine.Color, shine.Rotation = before.Color, before.Rotation
			border.Color, border.Thickness = before.Edge, before.Thickness
		end,
	}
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
	Button: TextButton,
	setCount: (count: number) -> (),
	setSelected: (selected: boolean) -> (),
	setPicked: (picked: boolean) -> (), -- to sell: red instead of neon
}

-- A neon box in the colour of the fighter's rarity, with the fighter standing out of it, a short name
-- and Yen per second. The full name with its modifier belongs in the details, because the picture
-- already shows the look. Leave HeroCards.Above pixels free above a card for the hero's head.
function HeroCards.create(parent: Instance, name: string, fighter: Economy.Owned, size: UDim2): Card
	local button = Widgets.createButton(parent, name, size, UDim2.new(), UiStyle.Colors.Dark)
	button.Text = ""
	local neon = HeroCards.light(button, fighter.Id)
	HeroCards.createPicture(button, fighter.Id, fighter.Modifier, UDim2.fromOffset(PICTURE, PICTURE), UDim2.new(0.5, -PICTURE / 2, 1, -PICTURE - 2))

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

	return {
		Button = button,
		setCount = function(count: number)
			badge.Visible = count > 1
			badge.Text = `x{count}`
		end,
		setSelected = neon.setSelected,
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
