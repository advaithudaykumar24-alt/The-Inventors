--!strict
-- The quick time events of the Ninja Village on the screen: a ring closes around the key to press, for charging up
-- before the seals (one ring for all keys), for kicking a shuriken away, for rolling after a deep fall, and for landing a big leap. Players can also tap the ring, and
-- that is always the right key, so phones need no more than this.
-- Display only. Simulation/Parkour decides when a key counts, and this reads the same numbers.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Parkour = require(Shared:WaitForChild("Simulation"):WaitForChild("Parkour")) :: any
local PowerState = require(Shared:WaitForChild("Simulation"):WaitForChild("PowerState"))
local Shelter = require(Shared:WaitForChild("Simulation"):WaitForChild("Shelter"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local Menus = require(script.Parent:WaitForChild("Menus"))
local QuickFocus = require(script.Parent:WaitForChild("QuickFocus"))
local TravelScreen = require(script.Parent:WaitForChild("TravelScreen"))

local Colors, Numbers, Moves, Results = UiStyle.Colors, Parkour.Numbers, Parkour.Moves, Parkour.Results
local WHITE, GOLD, RED = Colors.White, Color3.fromRGB(255, 200, 70), Color3.fromRGB(255, 92, 116)
local CHAKRA = Color3.fromRGB(84, 214, 255) -- the seals

local DISC, SMALL = 84, 40 -- pixels: the key to press, and the ones after it
local WIDEST = 2.5 -- how much bigger than the disc the ring starts
local NEXT = 4 -- how many keys are shown after this one
local FULL_HEIGHT, SMALLEST = 640, 0.72
local SHOWS_SEALS = 24 -- studs before the first seal, so players see the keys before they jump
local SHOWS_SHURIKEN, SHOWS_LANDING, SHOWS_SOAR = 0.95, 0.7, 1.35 -- seconds before it happens

-- By the names in Parkour.Keys: for a computer, a controller and a phone.
local KEYS: { [string]: { string } } = {
	Jump = { "SPACE", "A", "TAP" },
	Dash = { "Q", "R2", "TAP" },
	Trick = { "F", "X", "TAP" },
	Roll = { "C", "B", "TAP" },
}
local TINTS: { [string]: Color3 } = {
	Jump = Color3.fromRGB(110, 214, 120),
	Dash = Color3.fromRGB(96, 156, 255),
	Trick = Color3.fromRGB(196, 124, 255),
	Roll = Color3.fromRGB(255, 160, 70),
}

local player = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "QuickPrompts"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 2

local holder = Instance.new("Frame")
holder.Name = "Holder"
holder.AnchorPoint = Vector2.new(0.5, 0.5)
holder.Size = UDim2.fromOffset(DISC, DISC)
holder.BackgroundTransparency = 1
holder.Visible = false
local scale = Instance.new("UIScale")
scale.Parent = holder
holder.Parent = gui

type Disc = { Item: TextButton, Edge: UIStroke, Key: TextLabel }
local function addDisc(name: string, size: number): Disc
	local item = Instance.new("TextButton")
	item.Name = name
	item.AnchorPoint = Vector2.new(0.5, 0.5)
	item.Size = UDim2.fromOffset(size, size)
	item.BackgroundColor3 = Colors.Outline
	item.BackgroundTransparency = 0.12
	item.AutoButtonColor = false
	item.Selectable = false
	item.Text = ""
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = item
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Thickness = size * 0.055
	edge.Parent = item
	local key = Instance.new("TextLabel")
	key.Name = "Key"
	key.Size = UDim2.fromScale(1, 1)
	key.BackgroundTransparency = 1
	key.ZIndex = 2
	UiStyle.text(key, if size > 60 then 3 else 2)
	key.Parent = item
	item.Parent = holder
	return { Item = item, Edge = edge, Key = key }
end

local disc = addDisc("Now", DISC)
disc.Item.Position = UDim2.fromScale(0.5, 0.5)
local discScale = Instance.new("UIScale")
discScale.Parent = disc.Item
local after: { Disc } = {}
for index = 1, NEXT do
	local small = addDisc("Next" .. index, SMALL)
	small.Item.Position = UDim2.new(1, 12 + (index - 0.5) * (SMALL + 8), 0.5, 0)
	small.Item.Active = false
	after[index] = small
end

local ring = Instance.new("Frame")
ring.Name = "Ring"
ring.AnchorPoint = Vector2.new(0.5, 0.5)
ring.Position = UDim2.fromScale(0.5, 0.5)
ring.BackgroundTransparency = 1
ring.ZIndex = 3
local ringCorner = Instance.new("UICorner")
ringCorner.CornerRadius = UDim.new(0.5, 0)
ringCorner.Parent = ring
local ringEdge = Instance.new("UIStroke")
ringEdge.Thickness = 5
ringEdge.Parent = ring
ring.Parent = holder

local function addText(name: string, y: number, size: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.new(0.5, 0, 0.5, y)
	label.Size = UDim2.fromOffset(300, size + 6)
	label.BackgroundTransparency = 1
	label.TextSize = size
	label.ZIndex = 4
	UiStyle.text(label, 3)
	label.Parent = holder
	return label
end
local title = addText("Title", DISC / 2 + 22, 22)

-- "PERFECT!" stays for a moment after the prompt is gone, so it isn't in the holder.
local word = addText("Word", 0, 40)
word.Parent = gui
word.Visible = false
local wordScale = Instance.new("UIScale")
wordScale.Parent = word
local wordOutline = word:FindFirstChildOfClass("UIStroke") :: UIStroke

local device = 1
local place = UDim2.fromScale(0.5, 0.28)
-- During the film of a big leap, where the player is in the middle of the screen with their arms wide open.
local FILM_PLACE = UDim2.fromScale(0.79, 0.42)
local isFilm = false
local function move()
	local now = if isFilm then FILM_PLACE else place
	holder.Position = now
	word.Position = now - UDim2.fromOffset(0, 74 * scale.Scale)
end
local function update()
	local input = UserInputService.PreferredInput
	device = if input == Enum.PreferredInput.Touch then 3 elseif input == Enum.PreferredInput.Gamepad then 2 else 1
	scale.Scale = math.clamp(gui.AbsoluteSize.Y / FULL_HEIGHT, SMALLEST, 1.25)
	-- On a phone it is where the right thumb gets to, clear of the buttons in the corner.
	place = if device == 3 then UDim2.fromScale(0.66, 0.4) else UDim2.fromScale(0.5, 0.28)
	move()
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(update)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
update()
gui.Parent = player:WaitForChild("PlayerGui")

local function setKey(target: Disc, key: string, size: number)
	local text = KEYS[key][device]
	target.Key.Text = text
	target.Key.TextSize = size * (if #text > 3 then 0.25 elseif #text > 1 then 0.34 else 0.52)
	target.Edge.Color = TINTS[key]
end

local function pop()
	if not GuiService.ReducedMotionEnabled then
		discScale.Scale = 1.25
		TweenService:Create(discScale, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end
end

local wordUntil = 0
local function say(text: string, color: Color3)
	word.Text = text
	word.TextColor3 = color
	word.TextTransparency, wordOutline.Transparency = 0, 0
	word.Visible = true
	wordUntil = os.clock() + 0.55
	if not GuiService.ReducedMotionEnabled then
		wordScale.Scale = scale.Scale * 1.7
		TweenService:Create(wordScale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = scale.Scale }):Play()
	else
		wordScale.Scale = scale.Scale
	end
	pop()
end

-- What to show. Left is how long until the ring closes, or nil while it only says what is coming.
type Prompt = { Key: string, Title: string, Color: Color3, Left: number?, From: number, Good: number, Perfect: number, More: { number }?, IsDone: boolean?, Fast: number? } -- Fast: it is perfect while more than this is left

local sees = RaycastParams.new()
sees.FilterType = Enum.RaycastFilterType.Exclude
sees.RespectCanCollide = true

-- Where a fall ends if nothing changes, for the roll: how deep it is, and how long it still takes.
local function getLanding(character: Model, root: BasePart, highest: number): (number, number)
	sees.FilterDescendantsInstances = { character }
	local at, speed, gravity = root.Position, root.AssemblyLinearVelocity, Workspace.Gravity
	local time = 0
	local under: Vector3? = nil
	for _ = 1, 2 do -- the second look is where they will be by then
		local hit = Workspace:Raycast(at + speed * Vector3.new(time, 0, time) + Vector3.yAxis, Vector3.new(0, -70, 0), sees)
		if not hit or hit.Position.Y < Config.FallHeight then
			return 0, 0
		end
		under = hit.Position
		local deep = at.Y - Numbers.Feet - hit.Position.Y
		time = (speed.Y + math.sqrt(math.max(speed.Y * speed.Y + 2 * gravity * deep, 0))) / gravity
	end
	return if under then highest - Numbers.Feet - under.Y else 0, time
end

local function getRest(keys: { number }, from: number): { number }
	local rest: { number } = {}
	for index = from, #keys do
		table.insert(rest, keys[index])
	end
	return rest
end

local function getPrompt(character: Model, humanoid: Humanoid, root: BasePart, state: any, now: number): Prompt?
	local seals = Numbers.Seals
	if state.Move == Moves.Seals then
		local number, wanted = state.C.X, state.C.Y
		local _, keys = Parkour.getSeals(player, humanoid, root.Position, 0)
		local seconds: number, key: string, left: number = state.D.X, Parkour.Keys[wanted], state.At + state.D.X - now
		return {
			Key = key, Title = "Charge up!", Color = CHAKRA, Left = left, From = seconds, Good = seconds, Perfect = 0, More = getRest(keys, number + 1), Fast = seconds * (1 - seals.Perfect),
		}
	end
	if state.Move == Moves.Bolt then
		return nil
	end
	if state.Move == Moves.Soar then
		local soar, left = Numbers.Soar, state.At + state.D.X - now
		if left > SHOWS_SOAR then
			return nil
		end
		return {
			Key = Parkour.Keys[state.C.Y], Title = "Stick the landing!", Color = CHAKRA, Left = left, From = SHOWS_SOAR, Good = soar.Early, Perfect = soar.Perfect, IsDone = state.C.Z ~= 0,
		}
	end
	if Shelter.isWatching(player) then
		return nil -- their squad is running here, not they
	end
	local parry = Numbers.Parry
	local left = Parkour.getShuriken(player, root, now)
	if left and left < SHOWS_SHURIKEN and now + left > PowerState.getNumber(humanoid, "PwGuard") then -- an ability would block it
		local isDone = state.Quick.Y > Results.Parry and now - state.Quick.X < parry.Early + 0.05
		return { Key = "Trick", Title = "Kick it away!", Color = RED, Left = left, From = SHOWS_SHURIKEN, Good = parry.Early, Perfect = parry.Perfect, IsDone = isDone }
	end
	if state.Air.X > 0 and not PowerState.isSoft(humanoid) and PowerState.getDo(humanoid) == 0 and (state.Move == Moves.None or state.Move == Moves.Launch) and root.AssemblyLinearVelocity.Y < 0 then
		local drop, time = getLanding(character, root, state.Air.Y)
		if drop >= Numbers.Landing.HardDrop - 1 and time < SHOWS_LANDING then
			local isDone = state.Air.Z > 0 and now - state.Air.Z + time <= Numbers.Roll.Early
			return { Key = "Roll", Title = "Roll!", Color = GOLD, Left = time, From = SHOWS_LANDING, Good = Numbers.Roll.Early, Perfect = Numbers.Roll.Perfect, IsDone = isDone }
		end
	end
	local chain, keys = Parkour.getSeals(player, humanoid, root.Position, SHOWS_SEALS)
	if chain and root.CFrame.LookVector:Dot(chain.Way) > 0.4 and math.abs((chain.Exit - root.Position):Dot(chain.Way:Cross(Vector3.yAxis))) < 6 then
		return { Key = Parkour.Keys[keys[1]], Title = "Run at the seals!", Color = CHAKRA, From = 1, Good = 0, Perfect = 0, More = getRest(keys, 2) }
	end
	return nil
end

local function show(prompt: Prompt)
	setKey(disc, prompt.Key, DISC)
	title.Text = prompt.Title
	local more = prompt.More or {}
	for index, small in after do
		local key = more[index]
		small.Item.Visible = key ~= nil
		if key then
			setKey(small, Parkour.Keys[key], SMALL)
		end
	end
	local left = prompt.Left
	ring.Visible = left ~= nil and not prompt.IsDone
	disc.Item.BackgroundColor3 = if prompt.IsDone then TINTS[prompt.Key] else Colors.Outline
	if left then
		local share = math.clamp(left / prompt.From, 0, 1)
		local size = DISC * (1 + (WIDEST - 1) * share)
		ring.Size = UDim2.fromOffset(size, size)
		-- White while it is too early, then the colour of the event, and gold when it would be perfect.
		-- For the seals it is gold at first, for as long as it can still be perfect, and red at the end.
		ringEdge.Color = if prompt.Fast then (if left >= prompt.Fast then GOLD elseif share < 0.2 then RED else prompt.Color) elseif left <= prompt.Perfect then GOLD elseif left <= prompt.Good then prompt.Color else WHITE
		ringEdge.Thickness = if left <= prompt.Perfect then 8 else 5
	end
end

local lastQuick: number? = nil
RunService.PreRender:Connect(function(deltaTime)
	if word.Visible and os.clock() > wordUntil then
		local clear = math.min(word.TextTransparency + deltaTime * 6, 1)
		word.TextTransparency, wordOutline.Transparency = clear, clear
		word.Visible = clear < 1
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local prompt: Prompt? = nil
	local isCharging = false
	local wasFilm = isFilm
	if character and humanoid and root and root:IsA("BasePart") and Parkour.isAllowed(player) and Menus.getOpen() == nil and not TravelScreen.isUp() then
		local state = Parkour.look(humanoid)
		local at, how = state.Quick.X, state.Quick.Y
		if lastQuick and at > lastQuick + 0.05 then
			local result = if how > Results.Parry then how - Results.Parry else how
			if result == Results.Good and state.Move == Moves.Seals then
				pop() -- one of several keys
			elseif result == Results.Perfect then
				say("PERFECT!", GOLD)
			elseif result == Results.Good then
				say("GOOD!", Colors.Green)
			else
				say("MISS!", Colors.Red)
			end
		end
		lastQuick = at
		if humanoid.Health > 0 then
			prompt = getPrompt(character, humanoid, root, state, time())
			isCharging = state.Move == Moves.Seals
			isFilm = (state.Move == Moves.Soar and state.D.Y > 0) or (isFilm and state.Move == Moves.HeroLand)
		end
	else
		lastQuick, isFilm = nil, false
	end
	if isFilm ~= wasFilm then
		move()
	end
	if prompt then
		show(prompt)
	end
	holder.Visible = prompt ~= nil
	QuickFocus.set(isCharging or (prompt ~= nil and prompt.Left ~= nil), not isCharging, isFilm)
end)

-- The server makes this once its map is built, so a slow start needs a long wait.
local context = player:WaitForChild("GameplayContext", 600) :: InputContext
local tap = context:WaitForChild("QuickAction"):WaitForChild("Button") :: InputBinding
tap.UIButton = disc.Item
