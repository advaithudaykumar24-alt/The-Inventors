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
local Levels = require(Shared:WaitForChild("Levels"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local CardArt = require(script.Parent:WaitForChild("CardArt"))
local NeonBox = require(script.Parent:WaitForChild("NeonBox"))
local Settings = require(script.Parent:WaitForChild("Settings"))
local Widgets = require(script.Parent:WaitForChild("Widgets"))

local FIELD_OF_VIEW = 40
-- How a hero is framed, in studs. Everyone's eyes are equally high, so on cards all faces are in the same
-- place: head and shoulders, cut off by the sides of the card, and the hair stands out at the top. A big
-- picture shows both arms, and more below. For a tall hat the eyes go down, and then it shows more.
type View = {
	Height: number, -- what it shows from top to bottom
	Highest: number, -- the same for the tallest hats
	Eyes: number, -- how high up the eyes are, as a share of that
	LowEyes: number, -- the same for a tall hat
}
local CARD: View = { Height = 3.3, Highest = 4.8, Eyes = 0.57, LowEyes = 0.43 }
local BIG: View = { Height = 0, Highest = 8.5, Eyes = 0.73, LowEyes = 0.58 } -- its height follows from its width
local BIG_WIDTH = 4.4 -- what a big picture shows from side to side
local FURTHEST = 1.6 -- how much more that can be, for wings and big weapons
local EYES = 1.6
local ABOVE_HEAD = 0.1
-- Evolved heroes are a bit smaller on cards, with a smaller crest, so it fits. Big pictures have all of it.
local EVOLVED_ROOM, CARD_CREST = 1.36, 0.9
local CREST_WIDTH, CREST_TOP = 5.2, 3.9
local STAND_OUT = 0.13 -- how far a hero stands out of its card, as a share of the card
-- The fox, the only hero with bones, is much bigger. A card shows its face, which is far in front of the
-- rest, with its nine tails behind it. A big picture shows all of it.
local FOX_CARD = { Fit = 1, Eyes = 2.1, Top = 4.4, Front = 3.3 }
local FOX_BIG = { Fit = 2.7, Eyes = EYES, Top = 6.9, Front = 0 }
-- The light comes from the side of the camera. Roblox's own comes from behind the heroes, so their faces
-- would be in the shade.
local AMBIENT, LIGHT, LIGHT_FROM = Color3.fromRGB(205, 205, 215), Color3.fromRGB(190, 185, 175), Vector3.new(-0.4, -0.7, 1)
local UNKNOWN = Color3.new() -- the ImageColor3 of a hero that isn't found yet: a black shape
local LONGEST_FRAME = 1 / 20 -- as in HeroIdle
local MANY = 6 -- with more pictures than this on screen, only half of them move in each frame
local REDRAW_TIME = 0.5 -- seconds
local SIZE = 76.5 -- pixels, of a card

-- The icon and colour of each Role in Fighters. Sign replaces the icon if there are none.
local ROLES: { [string]: { Icon: string, Sign: string, Color: Color3 } } = {
	Offensive = { Icon = "sword", Sign = "攻", Color = Color3.fromRGB(255, 120, 90) },
	Defensive = { Icon = "shield-check", Sign = "守", Color = Color3.fromRGB(110, 200, 255) },
}

type Picture = {
	Camera: Camera,
	Shift: number, -- so they don't all move together
	Turn: number, -- 0 or 1, for the frames in which it moves if there are many
	IsOnCard: boolean,
	-- The hero, in studs
	Fit: number, -- 1, or more if it is too wide for a big picture
	Room: number, -- the same for cards
	Eyes: number, -- how high they are
	Top: number, -- of its head or hat
	Front: number, -- how far its face is in front of its middle
	IsPainted: boolean, -- its colours are a picture
	Drawn: number, -- when it was last drawn again
	Beast: BeastIdles.Beast?, -- for heroes with bones
	Model: Model?,
	Pieces: HeroIdles.Pieces, -- empty for heroes without an idle, which hold still
	Parents: { GuiBase2d },
	Load: (() -> ())?, -- puts the model in, the first time the picture is seen
}

local pictures: { [ViewportFrame]: Picture } = {}
local cards: { [GuiObject]: CardArt.Art } = {} -- the boxes that HeroCards.light filled

local HeroCards = {}

HeroCards.Size = SIZE
HeroCards.Roles = ROLES

local function getRarity(id: string): string
	local rarity = Economy.getRarity(id)
	return if rarity then rarity.Name else "Rare"
end

-- The camera stands still in front of the hero.
local function aim(frame: ViewportFrame, picture: Picture)
	local size = frame.AbsoluteSize
	if size.X < 1 or size.Y < 1 then
		return
	end
	local view = if picture.IsOnCard then CARD else BIG
	local normal = if picture.IsOnCard then view.Height * picture.Room else BIG_WIDTH * picture.Fit * size.Y / size.X
	local above = picture.Top - picture.Eyes
	local height = math.clamp(above / (1 - view.LowEyes), normal, math.max(view.Highest, normal))
	local eyes = math.clamp(1 - above / height, view.LowEyes, view.Eyes)
	local middle = picture.Eyes + (0.5 - eyes) * height
	local distance = height / 2 / math.tan(math.rad(FIELD_OF_VIEW / 2)) + picture.Front
	picture.Camera.CFrame = CFrame.lookAt(Vector3.new(0, middle + 0.4, -distance), Vector3.new(0, middle, 0))
end

-- How much further away the camera has to be to show it from side to side, and how high its head or hat is.
local function measure(model: Model): (number, number)
	local side, head = 0, 0
	for _, part in model:GetChildren() do
		if part:IsA("BasePart") and part.Transparency < 1 and part.Name ~= "Crest" then
			local place, half = part.CFrame, part.Size / 2
			local right, up, back = place.RightVector * half.X, place.UpVector * half.Y, place.LookVector * half.Z
			side = math.max(side, math.abs(place.X) + math.abs(right.X) + math.abs(up.X) + math.abs(back.X))
			if math.abs(place.X) < 1.2 then -- the tips of wings and weapons don't count
				head = math.max(head, place.Y + math.abs(right.Y) + math.abs(up.Y) + math.abs(back.Y))
			end
		end
	end
	return math.clamp(side * 2 / BIG_WIDTH, 1, FURTHEST), head + ABOVE_HEAD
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
			local isStill = resting or not (next(picture.Pieces) or picture.Beast)
			if isStill then
				-- Roblox draws a still picture only once, and a painted hero stays white if its colours arrive
				-- after that. Moving the camera by a hair draws it again.
				if picture.IsPainted and now - picture.Drawn > REDRAW_TIME then
					local isEven = math.floor(now / REDRAW_TIME) % 2 == 0
					picture.Drawn = now
					picture.Camera.CFrame *= CFrame.new(0, 0, if isEven then 0.001 else -0.001)
				end
				continue
			elseif isMany and picture.Turn ~= frames % 2 then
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

-- The picture of the bumps on a painted hero sometimes doesn't load, and then Roblox draws the whole hero
-- grey. They hardly show on a card, so there it only gets the plain picture. Says if there is one.
local function makePlain(part: MeshPart): boolean
	local look = part:FindFirstChildOfClass("SurfaceAppearance")
	if look then
		part.TextureContent = look.ColorMapContent
		look:Destroy()
	end
	return part.TextureID ~= ""
end

-- A picture of a fighter doing its idle. The parent must already be on screen. In a box that HeroCards.light
-- filled, the hero fills the box too, and size and position don't count. A hidden one is behind everything
-- else in the box, so its colours have loaded by the time that the hero is shown.
function HeroCards.createPicture(parent: GuiObject, id: string, modifier: string?, size: UDim2, position: UDim2, isHidden: boolean?, isEvolved: boolean?): ViewportFrame
	local frame = Instance.new("ViewportFrame")
	frame.Name = "Picture"
	frame.Size = size
	frame.Position = position
	frame.BackgroundTransparency = 1
	frame.Ambient, frame.LightColor, frame.LightDirection = AMBIENT, LIGHT, LIGHT_FROM
	local rarity = getRarity(id)
	local card = if isHidden then nil else cards[parent]
	if isHidden then
		frame.ZIndex = 0
	elseif card then
		card.place(frame, STAND_OUT)
	else
		local design = Fighters[id]
		local role = ROLES[if design then design.Role else "Offensive"]
		local backdrop = CardArt.addBackdrop(parent, rarity, role.Icon, role.Sign)
		frame:GetPropertyChangedSignal("ImageColor3"):Connect(function()
			backdrop.setFound(frame.ImageColor3 ~= UNKNOWN)
		end)
		frame.Destroying:Connect(backdrop.destroy)
	end
	local camera = Instance.new("Camera")
	camera.FieldOfView = FIELD_OF_VIEW
	camera.Parent = frame
	frame.CurrentCamera = camera
	frame.Parent = parent

	nextTurn = 1 - nextTurn
	local picture: Picture = {
		Camera = camera,
		Shift = math.random() * 60,
		Turn = nextTurn,
		IsOnCard = card ~= nil,
		Fit = 1,
		Room = 1,
		Eyes = EYES,
		Top = EYES + 1,
		Front = 0,
		IsPainted = false,
		Drawn = 0,
		Pieces = {},
		Parents = NeonBox.getParents(frame),
	}
	-- Models have many parts, so a long list only copies the ones on screen.
	-- The server makes them, and they can arrive a little later.
	picture.Load = function()
		local folder = ReplicatedStorage:WaitForChild("FighterPictures")
		local name = Economy.getPicture({ Id = id, Modifier = modifier, Evolved = isEvolved })
		local model = folder:WaitForChild(name, 10) or folder:FindFirstChild(id)
		if not model or not model:IsA("Model") or not pictures[frame] then
			return
		end
		local hero = model:Clone()
		for _, part in hero:GetChildren() do
			if part:IsA("BasePart") and part:HasTag("HeroLimb") then
				HeroIdles.addPiece(picture.Pieces, part)
			end
			if part:IsA("MeshPart") and makePlain(part) then
				part.Color = CardArt.getShade(rarity) -- a dark shape until its colours have loaded
				picture.IsPainted = true
			end
		end
		picture.Model = hero
		picture.Fit, picture.Top = measure(hero)
		picture.Beast = BeastIdles.read(hero)
		if picture.Beast then
			local fox = if card then FOX_CARD else FOX_BIG
			picture.Fit, picture.Eyes, picture.Top, picture.Front = fox.Fit, fox.Eyes, fox.Top, fox.Front
		elseif isEvolved and card then
			picture.Room = EVOLVED_ROOM
			for _, part in hero:GetChildren() do
				if part:IsA("BasePart") and part.Name == "Crest" then
					local middle = part:GetAttribute("Middle") :: Vector3
					part.CFrame = part.CFrame.Rotation + middle:Lerp(part.Position, CARD_CREST)
					part.Size *= CARD_CREST
				end
			end
		elseif isEvolved then
			picture.Fit, picture.Top = math.max(picture.Fit, CREST_WIDTH / BIG_WIDTH), math.max(picture.Top, CREST_TOP)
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

-- Fills a box from UiStyle with a bright picture and neon in the colours of the hero's rarity. See CardArt
-- and NeonBox.
function HeroCards.light(box: GuiObject, id: string): Neon
	local rarity = getRarity(id)
	local art = CardArt.fill(box, rarity)
	local neon = NeonBox.hero(box, rarity)
	art.setState("On")
	cards[box] = art
	box.Destroying:Connect(function()
		cards[box] = nil
	end)
	return {
		setLit = function(lit: boolean)
			neon.setLit(lit)
			art.setState(if lit then "On" else "Off")
		end,
		setPicked = function()
			neon.setPicked()
			art.setState("Picked")
		end,
		setSelected = neon.setSelected,
		destroy = function()
			cards[box] = nil
			art.destroy()
			neon.destroy()
		end,
	}
end

-- Heroes made of meshes would stay empty or dark for a few seconds the first time they are shown,
-- which spoils the reveal. So their meshes and pictures load in the background from the start.
task.spawn(function()
	local folder = ReplicatedStorage:WaitForChild("FighterPictures", 600)
	local ahead: { Instance } = {}
	for _, item in if folder then folder:GetDescendants() else {} do
		if item:IsA("SurfaceAppearance") then
			table.insert(ahead, item)
		elseif item:IsA("MeshPart") then
			local plain = item:Clone() -- as it is on cards
			makePlain(plain)
			table.insert(ahead, plain)
		end
	end
	ContentProvider:PreloadAsync(ahead)
end)

HeroCards.LevelColor = Color3.fromRGB(110, 240, 190)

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
	HeroCards.createPicture(button, fighter.Id, fighter.Modifier, UDim2.fromScale(1, 1), UDim2.new(), false, fighter.Evolved)
	cards[button].addStrip()

	local design = Fighters[fighter.Id]
	Widgets.addName(button, if design then design.Name else fighter.Id)
	local money = Widgets.createText(button, "Money", UDim2.new(1, -24, 0, 18), UDim2.fromOffset(6, 4), 14)
	money.TextXAlignment = Enum.TextXAlignment.Left
	money.TextColor3 = UiStyle.Colors.Yellow
	UiStyle.fadeLetters(money)
	money.Text = `¥{Widgets.shortNumber(Widgets.getIncome(fighter))}/s`
	money.ZIndex = 4

	local role = if design then ROLES[design.Role] else nil
	if role then
		local icon = UiStyle.icon(button, role.Icon, role.Sign, 18, role.Color)
		icon.Name = "Role"
		icon.Position = UDim2.new(1, -23, 0, 5)
		icon.ZIndex = 4
	end
	local marks = 0
	local level = Levels.get(fighter)
	if level > 1 then
		local words = Widgets.createText(button, "HeroLevel", UDim2.fromOffset(52, 15), UDim2.fromOffset(6, 22), 12.5)
		words.TextXAlignment = Enum.TextXAlignment.Left
		words.TextColor3 = HeroCards.LevelColor
		words.Text = `Lv {level}`
		words.ZIndex = 4
		marks = 1
	end
	local function addMark(icon: string, sign: string, color: Color3)
		local mark = UiStyle.icon(button, icon, sign, 14, color)
		mark.Name = "Mark"
		mark.Position = UDim2.fromOffset(6, 23 + marks * 15) -- down the side, or they cover the face
		mark.ZIndex = 4
		marks += 1
	end
	if fighter.Evolved then
		addMark("star", "星", UiStyle.Colors.Yellow)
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
