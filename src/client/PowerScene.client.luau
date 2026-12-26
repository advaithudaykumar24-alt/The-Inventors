--!strict
-- For show only: the short film before the strongest hero abilities, those of Ascendant and Arcane heroes. Only on the
-- device of the player who uses one. Simulation/Powers holds them still meanwhile (PowerState.Does.Scene), and says how
-- long it takes: Scenes in its Numbers. PowerMoves has the poses and PowerEffects what appears around them.
--
-- "Ability cutscenes" in the settings turns it off, and so do reduced motion and low graphics. PlainPowerAction tells
-- Simulation/Powers, also on the server, and then the ability begins at once.
--
-- To change a film, edit SHOTS. It ends exactly where the player's own camera was.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local PowerState = require(Shared:WaitForChild("Simulation"):WaitForChild("PowerState"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))
local CameraKick = require(script.Parent:WaitForChild("CameraKick"))
local FilmTurn = require(script.Parent:WaitForChild("FilmTurn"))
local PowerScreen = require(script.Parent:WaitForChild("PowerScreen"))
local Settings = require(script.Parent:WaitForChild("Settings"))
local TravelScreen = require(script.Parent:WaitForChild("TravelScreen"))

local UP, OVER = Vector3.yAxis, Vector3.new(1, 0, 1)

-- Where the camera is. Angle: 0 is in front of the player, 90 on their right, 180 behind them. Far and High are studs
-- from the middle of the player. It looks at a place Aim studs above them and Ahead studs in front. View and Lean are
-- degrees.
-- The black bars move with it: Gap is how far each one is from the middle, 1 is the top of the screen. Tilt is how far
-- they are turned, in degrees. With 90 they stand on the left and right.
type Key = { Angle: number, Far: number, High: number, Aim: number, Ahead: number?, View: number, Lean: number, Gap: number, Tilt: number }
-- A shot begins with a cut, and goes from one key to the other until the next one begins. Shake is in studs.
type Shot = { At: number, From: Key, To: Key, Shake: number? }
type Film = { Color: Color3, Dark: number, Title: number, Back: number, Shots: { Shot } } -- Back: when it goes back to the player's own view

local FILMS: { [string]: Film } = {
	NineTailsRampage = {
		Color = Color3.fromRGB(255, 176, 132), Dark = 0.12, Title = 0.66, Back = 1.55,
		Shots = {
			{
				At = 0, Shake = 0.05,
				From = { Angle = 30, Far = 9, High = -1.6, Aim = 0.1, View = 50, Lean = -8, Gap = 0.74, Tilt = 6 },
				To = { Angle = 14, Far = 7, High = -1.9, Aim = 0.2, View = 42, Lean = -14, Gap = 0.5, Tilt = 13 },
			},
			{
				At = 0.6, Shake = 0.7,
				From = { Angle = -8, Far = 15, High = 0.5, Aim = 5, View = 76, Lean = 7, Gap = 0.9, Tilt = -11 },
				To = { Angle = -22, Far = 25, High = 3, Aim = 7, View = 74, Lean = 3, Gap = 0.78, Tilt = -4 },
			},
		},
	},
	DeepForest = {
		Color = Color3.fromRGB(196, 255, 190), Dark = 0.08, Title = 2.66, Back = 3.55,
		Shots = {
			{
				At = 0,
				From = { Angle = -30, Far = 7.4, High = 1.4, Aim = 0.6, View = 52, Lean = 8, Gap = 0.95, Tilt = -90 }, -- the bars stand on the left and right
				To = { Angle = -10, Far = 5.6, High = 1.1, Aim = 0.8, View = 44, Lean = 3, Gap = 0.6, Tilt = -84 },
			},
			{ -- the whole backflip from the side, low and calm, so every part of it can be seen
				At = 0.45,
				From = { Angle = 84, Far = 10.8, High = -0.9, Aim = 1.5, View = 58, Lean = 0, Gap = 0.96, Tilt = 4 },
				To = { Angle = 70, Far = 9.8, High = -1.2, Aim = 2, View = 60, Lean = -3, Gap = 0.9, Tilt = 0 },
			},
			{ -- the whole body winds up, and the fist comes down into the picture
				At = 2.12,
				From = { Angle = 56, Far = 11.4, High = -0.6, Aim = 0, View = 58, Lean = 5, Gap = 0.82, Tilt = -8 },
				To = { Angle = 48, Far = 10, High = -0.9, Aim = -0.7, View = 54, Lean = 8, Gap = 0.7, Tilt = -12 },
			},
			{ -- the forest breaks out around the fist
				At = 2.7, Shake = 0.9,
				From = { Angle = 40, Far = 13, High = 5.5, Aim = -1.5, View = 60, Lean = -6, Gap = 0.66, Tilt = 12 },
				To = { Angle = 34, Far = 18, High = 9, Aim = 0, View = 74, Lean = -3, Gap = 0.8, Tilt = 6 },
			},
			{
				At = 3.12, Shake = 0.25,
				From = { Angle = 156, Far = 15, High = 5, Aim = 4, Ahead = 24, View = 76, Lean = 5, Gap = 0.66, Tilt = -7 },
				To = { Angle = 172, Far = 22, High = 13, Aim = 4, Ahead = 36, View = 84, Lean = 0, Gap = 0.82, Tilt = 0 },
			},
		},
	},
	PerfectSusanoo = {
		Color = Color3.fromRGB(206, 178, 255), Dark = 0.14, Title = 0.95, Back = 3.45,
		Shots = {
			{
				At = 0, Shake = 0.04,
				From = { Angle = -30, Far = 9, High = -1, Aim = 0.5, View = 50, Lean = 8, Gap = 0.7, Tilt = -5 },
				To = { Angle = -12, Far = 7, High = -1.3, Aim = 0.6, View = 42, Lean = 3, Gap = 0.44, Tilt = -10 },
			},
			{
				At = 0.75, Shake = 0.6,
				From = { Angle = 30, Far = 34, High = 1, Aim = 12, View = 80, Lean = -8, Gap = 0.7, Tilt = 82 }, -- they turn upright, as tall as the guardian
				To = { Angle = 12, Far = 56, High = 8, Aim = 15, View = 78, Lean = -3, Gap = 1.2, Tilt = 88 },
			},
			{ -- its mask closes, and its eyes open
				At = 1.52, Shake = 0.25,
				From = { Angle = 26, Far = 21, High = 24, Aim = 28.5, View = 52, Lean = 9, Gap = 0.62, Tilt = -14 },
				To = { Angle = 10, Far = 17, High = 25, Aim = 28.5, View = 40, Lean = 2, Gap = 0.36, Tilt = -6 },
			},
			{
				At = 2.12, Shake = 0.5,
				From = { Angle = 52, Far = 80, High = 16, Aim = 22, Ahead = 8, View = 72, Lean = 5, Gap = 0.74, Tilt = 14 },
				To = { Angle = 64, Far = 84, High = 20, Aim = 16, Ahead = 26, View = 80, Lean = 2, Gap = 0.84, Tilt = 4 },
			},
		},
	},
}
local SETTLES = 0.35 -- seconds until the shake of a shot is over
local CLOSEST = 5.5 -- studs from the player to the camera at least, also when something is in the way, or it is inside their hat
-- The bars swing to where the next shot wants them, and a little past it: how strong the spring is, and how fast it rests.
local SPRING, DAMPING = 520, 30
local LAST_GAP, OPEN = 0.86, 2.3 -- while the camera goes back, and when no bar can be seen, however far it is turned
-- What is away during the film, as in LeapScene.
local HUD = { "Dock", "Hotbar", "Dash", "Moves", "Sprint", "ParkourHud", "EventBanner", "FoodTiles", "LuckTimer", "BossBar", "BossHud", "FriendLuck", "Tutorial" }

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local gui = Instance.new("ScreenGui")
gui.Name = "PowerScene"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = -9
gui.Enabled = false
-- Both bars are on a point in the middle of the screen that turns.
local hinge = Instance.new("Frame")
hinge.Name = "Bars"
hinge.BackgroundTransparency = 1
hinge.AnchorPoint = Vector2.new(0.5, 0.5)
hinge.Position = UDim2.fromScale(0.5, 0.5)
hinge.Size = UDim2.fromOffset(2, 2)
hinge.Parent = gui
local bars: { Frame } = {}
for side = 1, 2 do
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, if side == 1 then 1 else 0)
	bar.BackgroundColor3 = Color3.new()
	bar.BorderSizePixel = 0
	bar.Active = false
	bar.Parent = hinge
	bars[side] = bar
end
-- Gap and tilt: where they are, how fast they move, and where they want to be.
local gap, tilt = OPEN, 0
local gapSpeed, tiltSpeed = 0, 0
local wantedGap, wantedTilt = OPEN, 0
-- The name of the ability, slanted, with its sign very big behind it.
local title = Instance.new("Frame")
title.BackgroundTransparency = 1
title.AnchorPoint = Vector2.new(0.5, 0.5)
title.Size = UDim2.fromScale(0.62, 0.2)
title.Rotation = -4
title.Visible = false
title.Parent = gui
local function createLabel(size: UDim2, position: UDim2, order: number): TextLabel
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Size, label.Position = size, position
	label.TextScaled = true
	label.ZIndex = order
	label.Parent = title
	return label
end
local sign = createLabel(UDim2.fromScale(0.6, 3), UDim2.fromScale(0.5, 0.1), 5)
sign.Font = Enum.Font.GothamBlack
local name = createLabel(UDim2.fromScale(1, 0.62), UDim2.fromScale(0.5, 0.5), 6)
UiStyle.text(name, 4)
gui.Parent = playerGui

-- A soft light from beside the camera, or faces are dark.
local lamp = Instance.new("Attachment")
lamp.Name = "PowerLight"
local light = Instance.new("PointLight")
light.Range, light.Brightness, light.Shadows, light.Enabled = 26, 1.2, false, false
light.Parent = lamp
lamp.Parent = Workspace.Terrain

local function smooth(share: number): number
	local part = math.clamp(share, 0, 1)
	return part * part * (3 - 2 * part)
end

local hidden: { [ScreenGui]: boolean } = {}
local function setHud(isShown: boolean)
	if isShown then
		for item in hidden do
			item.Enabled = true
		end
		table.clear(hidden)
		return
	end
	for _, itemName in HUD do -- in every frame, because some switch themselves on again
		local item = playerGui:FindFirstChild(itemName)
		if item and item:IsA("ScreenGui") and item.Enabled then
			hidden[item] = true
			item.Enabled = false
		end
	end
end

type Now = { Id: string, Film: Film, Long: number, Facing: CFrame, Start: CFrame, View: number, HasTitle: boolean, Params: RaycastParams, Place: Vector3? }
local filming: Now? = nil
local seen = 0 -- when the last film began

local function stop(isDone: boolean)
	local camera, now = Workspace.CurrentCamera, filming
	filming = nil
	light.Enabled = false
	title.Visible = false
	setHud(true)
	PowerScreen.setMood(nil)
	if camera and now then
		camera.CameraType = Enum.CameraType.Custom
		FilmTurn.release()
		camera.FieldOfView = now.View
		if not isDone and now.Place then
			camera.CFrame = now.Start + now.Place -- or it goes on looking up from under the floor
		end
		if isDone then
			CameraKick.play(now.Id, 0)
		end
	end
end

local function begin(id: string, long: number, character: Model, root: BasePart): boolean
	local camera = Workspace.CurrentCamera
	local film = FILMS[id]
	if not film or not camera or camera.CameraType ~= Enum.CameraType.Custom then
		return false
	end
	CameraKick.stop()
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	params.RespectCanCollide = true
	filming = {
		Id = id, Film = film, Long = long, Facing = CFrame.lookAlong(Vector3.zero, (root.CFrame.LookVector * OVER).Unit),
		Start = camera.CFrame - root.Position, View = camera.FieldOfView, HasTitle = false, Params = params,
	}
	camera.CameraType = Enum.CameraType.Scriptable
	FilmTurn.hold()
	light.Color = film.Color
	PowerScreen.setMood(film.Color, film.Dark)
	local ability = (Config.Abilities :: any)[id]
	name.Text, sign.Text = ability.Name, ability.Sign
	sign.TextColor3 = film.Color
	return true
end

local function showTitle()
	title.Visible = true
	title.Position = UDim2.fromScale(0.62, 0.76)
	name.TextTransparency, sign.TextTransparency = 1, 1
	TweenService:Create(title, TweenInfo.new(0.22, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0.5, 0.76) }):Play()
	TweenService:Create(name, TweenInfo.new(0.1), { TextTransparency = 0 }):Play()
	TweenService:Create(sign, TweenInfo.new(0.25), { TextTransparency = 0.72 }):Play()
end

-- Where the camera is for these numbers, around a place.
local function getPlace(now: Now, place: Vector3, from: Key, to: Key, share: number): (CFrame, number)
	local function get(key: string): number
		return math.lerp((from :: any)[key] or 0, (to :: any)[key] or 0, share)
	end
	local angle = math.rad(get("Angle"))
	local target = place + now.Facing:VectorToWorldSpace(Vector3.new(0, get("Aim"), -get("Ahead")))
	local out = now.Facing:VectorToWorldSpace(Vector3.new(math.sin(angle), 0, -math.cos(angle)) * get("Far") + UP * get("High"))
	local hit = Workspace:Raycast(place, out, now.Params)
	if hit then
		out = out.Unit * math.max(hit.Distance - 0.6, CLOSEST)
	end
	return CFrame.lookAt(place + out, target) * CFrame.Angles(0, 0, math.rad(get("Lean"))), get("View")
end

local function film(now: Now, place: Vector3, age: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local shots = now.Film.Shots
	local index = 1
	while index < #shots and age >= shots[index + 1].At do
		index += 1
	end
	local shot = shots[index]
	local ends = if index < #shots then shots[index + 1].At else now.Film.Back
	local share = 1 - (1 - math.clamp((age - shot.At) / (ends - shot.At), 0, 1)) ^ 2.4 -- fast first, then it glides
	local frame, view = getPlace(now, place, shot.From, shot.To, share)
	local back = smooth((age - now.Film.Back) / (now.Long - now.Film.Back))
	wantedGap, wantedTilt = math.lerp(shot.From.Gap, shot.To.Gap, share), math.lerp(shot.From.Tilt, shot.To.Tilt, share)
	if age >= now.Film.Back then
		wantedGap, wantedTilt = LAST_GAP, 0
	end
	if back > 0 then
		-- On a circle around the player, because a straight line would go through them.
		local start = now.Start + place
		local from, to = frame.Position - place, start.Position - place
		local turned = math.atan2(from.X, from.Z)
		local turn = (math.atan2(to.X, to.Z) - turned + math.pi) % (2 * math.pi) - math.pi
		local flat = math.lerp((from * OVER).Magnitude, (to * OVER).Magnitude, back)
		local angle = turned + turn * back
		local at = place + Vector3.new(math.sin(angle) * flat, math.lerp(from.Y, to.Y, back), math.cos(angle) * flat)
		local focus = frame.Position + frame.LookVector * from.Magnitude
		local ahead = start.Position + start.LookVector * math.max(to.Magnitude, 4)
		frame = CFrame.lookAt(at, focus:Lerp(ahead, back))
		if back >= 0.999 then
			frame = start
		end
		view = math.lerp(view, now.View, back)
	end
	local rough = (shot.Shake or 0) * math.max(1 - (age - shot.At) / SETTLES, 0.12) * (1 - back)
	camera.CFrame = frame * CFrame.new(math.sin(age * 79) * rough, math.sin(age * 97 + 1) * rough, 0)
	camera.FieldOfView = view
	camera.Focus = CFrame.new(place)
	light.Enabled = true
	lamp.WorldPosition = camera.CFrame.Position + UP * 4
end

local function step(deltaTime: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local isOn = false
	if humanoid and root and root:IsA("BasePart") then
		local long = PowerState.getScene(humanoid)
		local at = PowerState.getNumber(humanoid, "PwAt")
		if long > 0 and humanoid.Health > 0 and not TravelScreen.isUp() then
			if not filming and at > seen + 0.1 then
				seen = at
				for id in FILMS do -- the one that was just used
					local used = PowerState.get(humanoid, id)
					if math.abs(used - at) < 0.05 then
						begin(id, long, character :: Model, root)
					end
				end
			end
			if filming then
				isOn = true
				local age = time() - at
				setHud(false)
				FilmTurn.hold()
				filming.Place = root.Position
				film(filming, root.Position, age)
				if not filming.HasTitle and age >= filming.Film.Title then
					filming.HasTitle = true
					showTitle()
				elseif filming.HasTitle and age >= filming.Film.Back and title.Visible then
					title.Visible = false
				end
				for _, part in (character :: Model):GetDescendants() do -- hidden in first person
					if part:IsA("BasePart") and part.LocalTransparencyModifier > 0 then
						part.LocalTransparencyModifier = 0
					end
				end
			end
		elseif filming then
			stop(humanoid.Health > 0)
		end
	elseif filming then
		stop(false)
	end
	if not isOn then
		if not gui.Enabled then
			return
		end
		wantedGap, wantedTilt = OPEN, 0
	elseif not gui.Enabled then
		gap, tilt, gapSpeed, tiltSpeed = 1.3, 0, 0, 0
	end
	local left = math.min(deltaTime, 0.1)
	while left > 0 do -- in small steps, or the spring breaks when a frame takes long
		local part = math.min(left, 1 / 120)
		gapSpeed += ((wantedGap - gap) * SPRING - gapSpeed * DAMPING) * part
		tiltSpeed += ((wantedTilt - tilt) * SPRING - tiltSpeed * DAMPING) * part
		gap += gapSpeed * part
		tilt += tiltSpeed * part
		left -= part
	end
	gui.Enabled = isOn or gap < OPEN - 0.1
	local size = gui.AbsoluteSize
	local far = size.Magnitude * 1.2
	hinge.Rotation = tilt
	for side, bar in bars do
		bar.Size = UDim2.fromOffset(far * 2, far)
		bar.Position = UDim2.new(0.5, 0, 0.5, (if side == 1 then -1 else 1) * gap * size.Y / 2)
	end
end

-- After the camera scripts and everything that moves the player.
RunService:BindToRenderStep("PowerScene", Enum.RenderPriority.Last.Value, step)

-- The server makes this once its map is built, so a slow start needs a long wait.
local context = player:WaitForChild("GameplayContext", 600) :: InputContext
local action = context:WaitForChild("PlainPowerAction") :: InputAction
local switch = Instance.new("InputBinding")
switch.Name = "Setting"
switch.Type = Enum.InputBindingType.Scriptable
switch.Parent = action
RunService.PreRender:Connect(function()
	local wanted = not Settings.get("PowerScenes") or Settings.get("LowGraphics") or GuiService.ReducedMotionEnabled
	if action:GetState() ~= wanted then
		switch:Fire(wanted)
	end
end)
