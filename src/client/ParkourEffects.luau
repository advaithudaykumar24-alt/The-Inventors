--!strict
-- For show only: the dust, light and lines around parkour moves, and what they do to the player's own camera.
-- PlayerAnimator starts them on every device. The colour shows the flow: blue at first, then gold, and red during
-- a burst. Low graphics turns the effects off, and reduced motion the camera.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Parkour = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Simulation"):WaitForChild("Parkour")) :: any
local AbilityEffects = require(script.Parent:WaitForChild("AbilityEffects"))
local CameraKick = require(script.Parent:WaitForChild("CameraKick"))
local Settings = require(script.Parent:WaitForChild("Settings"))

local Tools = AbilityEffects.Tools
local ring, airStep, puff, sparks, lines = Tools.ring, Tools.airStep, Tools.puff, Tools.sparks, Tools.lines
local flash, ghost, ribbons, during, pause = Tools.flash, Tools.ghost, Tools.ribbons, Tools.during, Tools.pause
local getAhead, getFeet = Tools.getAhead, Tools.getFeet

local WHITE, SKY, GOLD, RED = Color3.new(1, 1, 1), Color3.fromRGB(84, 190, 255), Color3.fromRGB(255, 190, 56), Color3.fromRGB(255, 92, 116)
local CHAKRA = Color3.fromRGB(84, 214, 255) -- the seals, like in Server/VillageRoofs/Look
local STEEL, INK = Color3.fromRGB(120, 130, 152), Color3.fromRGB(24, 20, 34) -- shurikens
local UP = Vector3.yAxis
local HANDS, FEET = { "RightHand", "LeftHand" }, { "RightFoot", "LeftFoot" }
local ALL_FOUR = { "RightHand", "LeftHand", "RightFoot", "LeftFoot" }
local WIDER_VIEW = 9 -- degrees at full flow
local WALL_LEAN = 7 -- degrees that the camera leans in a wall run
local OUT, WIDE = Vector2.new(40, 40), Vector2.new(85, 85) -- how far particles spread, in degrees

local MOVES = Parkour.Moves
local player = Players.LocalPlayer

local ParkourEffects = {}

function ParkourEffects.getColor(humanoid: Humanoid): Color3
	local flow = humanoid:GetAttribute("PkFlow")
	if typeof(flow) ~= "Vector3" then
		return SKY
	elseif flow.Z > time() then
		return RED
	end
	return SKY:Lerp(GOLD, math.clamp((flow.X - 45) / 35, 0, 1))
end

-- A place whose top points in this direction.
local function facing(place: Vector3, top: Vector3): CFrame
	local other = if math.abs(top.Y) > 0.9 then Vector3.xAxis else UP
	return CFrame.lookAt(place, place + top, other) * CFrame.Angles(math.rad(-90), 0, 0)
end

local function getMove(humanoid: Humanoid): number
	local move = humanoid:GetAttribute("PkMove")
	return if type(move) == "number" then move else 0
end

local function whileMove(humanoid: Humanoid, move: number): () -> boolean
	return function()
		return getMove(humanoid) == move and humanoid.Parent ~= nil
	end
end

local function getPart(character: Model, name: string): Vector3?
	local part = character:FindFirstChild(name)
	return if part and part:IsA("BasePart") then part.Position else nil
end

type Around = { Character: Model, Root: BasePart, Humanoid: Humanoid, Color: Color3, IsOwn: boolean }

-- The board of the seal that a player flies to: its middle, and the direction that it faces.
local function getSeal(around: Around): CFrame?
	local at, from = around.Humanoid:GetAttribute("PkB"), around.Humanoid:GetAttribute("PkA")
	if typeof(at) ~= "Vector3" or typeof(from) ~= "Vector3" then
		return nil
	end
	local right = around.Root.CFrame.RightVector
	local side = if (at - from):Dot(right) < 0 then -right else right
	return facing(at + side * 1.1 - UP * 0.8, -side)
end

-- A shuriken that was kicked away: it spins off, up and out of sight.
local function flyOff(place: Vector3, way: Vector3)
	local blades: { [Part]: CFrame } = {}
	for index = 0, 1 do
		local blade = Instance.new("Part")
		blade.Size = Vector3.new(3.4, 0.16, 0.62)
		blade.Anchored, blade.CanCollide, blade.CanTouch, blade.CanQuery, blade.CastShadow = true, false, false, false, false
		blade.Material = Enum.Material.SmoothPlastic
		blade.Color = if index == 0 then STEEL else INK
		blade.CFrame = CFrame.new(place)
		blade.Parent = Workspace.Terrain
		blades[blade] = CFrame.Angles(0, index * math.pi / 2, 0)
	end
	local now, speed = 0, way * 62 + UP * 34
	while now < 0.75 do
		local at = CFrame.new(place + speed * now - UP * 20 * now * now) * CFrame.Angles(0.5 + now * 5, now * 34, 0)
		for blade, turn in blades do
			blade.CFrame = at * turn
			blade.Transparency = math.clamp((now - 0.5) * 4, 0, 1)
		end
		now += RunService.PreRender:Wait()
	end
	for blade in blades do
		blade:Destroy()
	end
end

local function parry(around: Around, color: Color3, isPerfect: boolean)
	local root = around.Root
	local from = root:GetAttribute("ShurikenFrom")
	local side = root.CFrame.RightVector
	if typeof(from) == "Vector3" and (from - root.Position):Dot(side) < 0 then
		side = -side
	end
	local hit = root.Position + side * 2 + UP * 0.4
	flash(root, color, 0.4)
	ring(facing(hit, side), 9, 0.36, color, 0.3)
	ring(facing(hit, side), 4.5, 0.42, WHITE, 0.2)
	sparks(facing(hit, side), color, if isPerfect then 26 else 14, 22, Vector2.new(75, 75))
	lines(hit, side, if around.IsOwn then 9 else 4, color, 1.6, 9)
	if isPerfect then
		airStep(facing(hit, side), 11, 0.42, color)
		task.spawn(ghost, around.Character, color:Lerp(WHITE, 0.3), 0.3, 0.55)
	end
	flyOff(hit, side)
end

local EFFECTS: { [string]: (around: Around) -> () } = {
	Vault = function(around)
		local root, ahead = around.Root, getAhead(around.Root)
		task.spawn(ribbons, around.Character, FEET, around.Color, 0.13, during(0.32))
		pause(0.06)
		local top = root.Position + ahead * 0.6 - UP * 1.6
		ring(CFrame.new(top), 5, 0.32, around.Color, 0.16)
		puff(CFrame.new(top), if around.IsOwn then 7 else 4, 8, WIDE)
		lines(root.Position + ahead * 2, -ahead, if around.IsOwn then 5 else 2, around.Color, 2.2, 5)
	end,
	StepUp = function(around)
		pause(0.07)
		local top = around.Root.Position + getAhead(around.Root) * 0.8 - UP * 1.7
		puff(CFrame.new(top), if around.IsOwn then 6 else 3, 6, WIDE)
	end,
	PullUp = function(around)
		local root = around.Root
		pause(0.05)
		puff(CFrame.new(root.Position + root.CFrame.LookVector * 0.9 + UP * 2), 4, 4, WIDE)
		pause(0.2)
		task.spawn(ribbons, around.Character, HANDS, around.Color, 0.1, during(0.2))
	end,
	Climb = function(around)
		local root, isOn = around.Root, whileMove(around.Humanoid, MOVES.Climb)
		task.spawn(ribbons, around.Character, FEET, around.Color, 0.12, isOn)
		while isOn() do
			local out = -root.CFrame.LookVector
			puff(facing(root.Position - UP * 1.9 - out * 0.8, out), 3, 6, OUT)
			pause(0.1)
		end
	end,
	WallRun = function(around)
		local root, humanoid = around.Root, around.Humanoid
		local isOn = whileMove(humanoid, MOVES.WallRun)
		local normal = humanoid:GetAttribute("PkA")
		if typeof(normal) ~= "Vector3" or normal.Magnitude < 0.5 then
			return
		end
		ring(facing(root.Position - normal * 1.1 - UP * 1.6, normal), 6, 0.35, around.Color, 0.2)
		task.spawn(ribbons, around.Character, ALL_FOUR, around.Color, 0.14, isOn)
		while isOn() do
			local ahead = getAhead(root)
			local step = root.Position - normal * 1.1 - UP * 1.9
			ring(facing(step, normal), 2.8, 0.3, around.Color, 0.13)
			puff(facing(step, normal - ahead * 0.8), if around.IsOwn then 3 else 2, 8, OUT)
			lines(root.Position + ahead * 3 + normal, -ahead, if around.IsOwn then 2 else 1, around.Color, 2.4, 6)
			pause(0.17)
		end
	end,
	WallJump = function(around)
		local root = around.Root
		local wall = around.Humanoid:GetAttribute("PkWall")
		local normal = if typeof(wall) == "Vector3" then Vector3.new(wall.X, 0, wall.Y) else -getAhead(root)
		local step = facing(root.Position - normal * 1.2 - UP * 1.2, normal)
		flash(root, around.Color, 0.3)
		airStep(step, 7.5, 0.4, around.Color)
		ring(step, 9, 0.42, around.Color, 0.26)
		puff(step, if around.IsOwn then 10 else 5, 13, Vector2.new(70, 70))
		lines(step.Position + normal, normal, if around.IsOwn then 7 else 3, around.Color, 1.6, 5)
		task.spawn(ribbons, around.Character, ALL_FOUR, around.Color, 0.15, during(0.4))
		pause(0.07)
		ghost(around.Character, around.Color:Lerp(WHITE, 0.2), 0.28, 0.6)
	end,
	Slide = function(around)
		local root, isOn = around.Root, whileMove(around.Humanoid, MOVES.Slide)
		local ahead = getAhead(root)
		ring(facing(root.Position - UP * 1.2, -ahead), 6, 0.35, around.Color, 0.2)
		task.spawn(ribbons, around.Character, { "RightHand", "LeftFoot" }, around.Color, 0.15, isOn)
		while isOn() do
			ahead = getAhead(root)
			local floor = root.Position - UP * 1.35
			puff(facing(floor - ahead * 0.5, UP * 0.7 - ahead), if around.IsOwn then 3 else 2, 9, Vector2.new(30, 50))
			local foot = getPart(around.Character, "LeftFoot")
			sparks(facing(foot or floor + ahead * 2, UP - ahead), around.Color, if around.IsOwn then 5 else 2, 13, Vector2.new(35, 35))
			pause(0.06)
		end
	end,
	Roll = function(around)
		local root, feet = around.Root, getFeet(around.Root)
		local isPerfect = around.Humanoid:GetAttribute("PkLast") == 13
		local color = if isPerfect then GOLD else around.Color
		ring(feet, 9, 0.42, color, 0.24)
		puff(feet, if around.IsOwn then 14 else 7, 13, Vector2.new(88, 88))
		task.spawn(ribbons, around.Character, FEET, color, 0.16, during(0.44))
		if isPerfect then
			flash(root, GOLD, 0.4)
			airStep(feet, 9, 0.45, GOLD)
			sparks(feet, GOLD, 18, 16, Vector2.new(60, 60))
			pause(0.12)
			ghost(around.Character, GOLD:Lerp(WHITE, 0.3), 0.3, 0.6)
		end
	end,
	Swing = function(around)
		local root = around.Root
		local bar = around.Humanoid:GetAttribute("PkA")
		if typeof(bar) == "Vector3" then
			ring(facing(bar, getAhead(root)), 4, 0.3, around.Color, 0.15)
		end
		ribbons(around.Character, FEET, around.Color, 0.18, whileMove(around.Humanoid, MOVES.Swing))
	end,
	LetGo = function(around)
		local root, ahead = around.Root, getAhead(around.Root)
		local back = facing(root.Position, -ahead)
		ring(back, 8, 0.38, around.Color, 0.24)
		lines(root.Position + ahead * 2, -ahead, if around.IsOwn then 8 else 3, around.Color, 2.4, 6)
		task.spawn(ribbons, around.Character, ALL_FOUR, around.Color, 0.15, during(0.4))
		pause(0.05)
		ghost(around.Character, around.Color:Lerp(WHITE, 0.2), 0.26, 0.6)
	end,
	Zip = function(around)
		local root, isOn = around.Root, whileMove(around.Humanoid, MOVES.Zip)
		task.spawn(ribbons, around.Character, FEET, around.Color, 0.14, isOn)
		while isOn() do
			local ahead = getAhead(root)
			local hand = getPart(around.Character, "RightHand") or root.Position + UP * 3
			sparks(facing(hand + UP * 0.2, UP * 0.3 - ahead), GOLD, if around.IsOwn then 5 else 2, 14, Vector2.new(25, 25))
			lines(root.Position + ahead * 3, -ahead, if around.IsOwn then 2 else 1, around.Color, 3, 7)
			pause(0.07)
		end
	end,
	Stumble = function(around)
		local feet = getFeet(around.Root)
		puff(feet, if around.IsOwn then 14 else 7, 11, Vector2.new(88, 88))
		ring(feet, 7, 0.4, WHITE, 0.16)
	end,
	Bail = function(around)
		local feet = getFeet(around.Root)
		puff(feet, if around.IsOwn then 20 else 10, 18, Vector2.new(88, 88))
		ring(feet, 13, 0.5, WHITE, 0.3)
		sparks(feet, GOLD, 12, 16, Vector2.new(70, 70))
	end,
	Bounce = function(around)
		local root, feet = around.Root, getFeet(around.Root)
		flash(root, around.Color, 0.4)
		airStep(feet, 10, 0.45, around.Color)
		ring(feet, 13, 0.5, around.Color, 0.3)
		lines(feet.Position + UP * 2, UP, if around.IsOwn then 12 else 5, around.Color, 2.4, 9)
		task.spawn(ribbons, around.Character, FEET, around.Color, 0.16, during(0.6))
	end,
	SlideJump = function(around)
		local feet = CFrame.new(around.Root.Position - UP * 1.4)
		ring(feet, 8, 0.4, around.Color, 0.22)
		puff(feet, if around.IsOwn then 9 else 4, 11, Vector2.new(88, 88))
		ribbons(around.Character, FEET, around.Color, 0.15, during(0.35))
	end,
	Trick = function(around)
		local trick = around.Humanoid:GetAttribute("PkTrick")
		local long = if typeof(trick) == "Vector3" then Parkour.TrickTimes[math.max(math.abs(trick.X), 1)] else 0.5
		local isSecond = typeof(trick) == "Vector3" and trick.Z > 1
		local color = if isSecond then GOLD else around.Color
		ribbons(around.Character, ALL_FOUR, color, 0.19, during(long))
		if getMove(around.Humanoid) ~= MOVES.Stumble and around.Root.Parent then
			ring(facing(around.Root.Position, getAhead(around.Root)), 6, 0.34, color, 0.18)
			sparks(CFrame.new(around.Root.Position), color, if around.IsOwn then 12 else 6, 12, Vector2.new(180, 180))
		end
	end,
	Land = function(around)
		local feet = getFeet(around.Root)
		puff(feet, if around.IsOwn then 7 else 4, 9, Vector2.new(88, 88))
	end,

	-- Quick time events. The seal lights up when the key was right.
	SealGood = function(around)
		local seal = getSeal(around)
		if seal then
			ring(seal, 6, 0.36, CHAKRA, 0.24)
			sparks(seal, CHAKRA, if around.IsOwn then 12 else 6, 11, Vector2.new(70, 70))
		end
	end,
	SealPerfect = function(around)
		local seal = getSeal(around)
		if seal then
			flash(around.Root, GOLD, 0.35)
			airStep(seal, 9, 0.42, GOLD)
			ring(seal, 9.5, 0.42, GOLD, 0.32)
			sparks(seal, GOLD, if around.IsOwn then 26 else 12, 17, Vector2.new(75, 75))
		end
	end,
	SealMiss = function(around)
		local place = facing(around.Root.Position - UP, UP)
		ring(place, 7, 0.4, RED, 0.24)
		puff(place, if around.IsOwn then 12 else 6, 10, Vector2.new(180, 180))
	end,
	SealKick = function(around)
		local from = around.Humanoid:GetAttribute("PkA")
		local seal = getSeal(around)
		if typeof(from) == "Vector3" and seal then
			local out = -seal.UpVector -- away from the wall behind them
			local wall = facing(from - out * 1.1 - UP * 0.8, out)
			ring(wall, 8, 0.4, around.Color, 0.26)
			puff(wall, if around.IsOwn then 9 else 4, 13, Vector2.new(70, 70))
			lines(from, out, if around.IsOwn then 7 else 3, around.Color, 1.6, 6)
		end
		task.spawn(ribbons, around.Character, ALL_FOUR, around.Color, 0.17, during(0.42))
		pause(0.06)
		ghost(around.Character, around.Color:Lerp(WHITE, 0.2), 0.3, 0.6)
		pause(0.09)
		ghost(around.Character, around.Color:Lerp(WHITE, 0.2), 0.3, 0.7)
	end,
	SealThrow = function(around)
		local root, ahead = around.Root, getAhead(around.Root)
		local back = facing(root.Position, -ahead)
		flash(root, GOLD, 0.6)
		airStep(back, 13, 0.5, around.Color)
		ring(back, 13, 0.5, GOLD, 0.34)
		lines(root.Position + ahead * 2, (ahead + UP).Unit, if around.IsOwn then 14 else 6, GOLD, 2.4, 9)
		task.spawn(ribbons, around.Character, ALL_FOUR, GOLD, 0.2, during(0.62))
		for _ = 1, 4 do
			pause(0.09)
			ghost(around.Character, GOLD:Lerp(WHITE, 0.25), 0.3, 0.6)
		end
	end,
	SealChain = function(around)
		local feet = getFeet(around.Root)
		ring(feet, 11, 0.5, CHAKRA, 0.28)
		puff(feet, if around.IsOwn then 14 else 7, 14, Vector2.new(88, 88))
	end,
	PerfectChain = function(around)
		local feet = getFeet(around.Root)
		flash(around.Root, GOLD, 0.6)
		ring(feet, 16, 0.6, GOLD, 0.4)
		airStep(feet, 13, 0.55, GOLD)
		puff(feet, if around.IsOwn then 18 else 9, 17, Vector2.new(88, 88))
		sparks(feet, GOLD, if around.IsOwn then 34 else 14, 20, Vector2.new(60, 60))
	end,
	-- The big leap over a gorge: a blast at the gate, light on hands and feet all the way, and shadows of the player
	-- while time is slow.
	Soar = function(around)
		local root, humanoid = around.Root, around.Humanoid
		local ahead, isOn = getAhead(root), whileMove(humanoid, MOVES.Soar)
		local back = facing(root.Position, -(ahead + UP * 0.8).Unit)
		flash(root, GOLD, 0.7)
		airStep(back, 16, 0.55, around.Color)
		ring(back, 18, 0.6, GOLD, 0.4)
		ring(getFeet(root), 13, 0.5, WHITE, 0.26)
		puff(getFeet(root), if around.IsOwn then 24 else 10, 18, Vector2.new(88, 88))
		lines(root.Position + ahead * 2, (ahead + UP).Unit, if around.IsOwn then 18 else 6, around.Color, 2.8, 12)
		task.spawn(ribbons, around.Character, ALL_FOUR, around.Color, 0.24, isOn)
		while isOn() do
			ghost(around.Character, around.Color:Lerp(WHITE, 0.3), 0.32, 0.66)
			pause(0.17)
		end
	end,
	GreatLeap = function(around)
		local feet = getFeet(around.Root)
		ring(feet, 15, 0.55, around.Color, 0.34)
		puff(feet, if around.IsOwn then 20 else 9, 17, Vector2.new(88, 88))
	end,
	PerfectLeap = function(around)
		local feet = getFeet(around.Root)
		flash(around.Root, GOLD, 0.6)
		airStep(feet, 16, 0.6, GOLD)
		ring(feet, 22, 0.65, GOLD, 0.44)
		ring(feet, 12, 0.5, WHITE, 0.3)
		puff(feet, if around.IsOwn then 26 else 10, 20, Vector2.new(88, 88))
		sparks(feet, GOLD, if around.IsOwn then 36 else 14, 22, Vector2.new(60, 60))
	end,
	Parry = function(around)
		parry(around, around.Color, false)
	end,
	PerfectParry = function(around)
		parry(around, GOLD, true)
	end,

	-- A full bar of flow, let go with a dash. The red light follows until it is over.
	Burst = function(around)
		local root, humanoid = around.Root, around.Humanoid
		local function isOn(): boolean
			local flow = humanoid:GetAttribute("PkFlow")
			return typeof(flow) == "Vector3" and flow.Z > time() and root.Parent ~= nil
		end
		local back = facing(root.Position, -getAhead(root))
		flash(root, RED, 0.6)
		ring(back, 13, 0.5, RED, 0.34)
		ring(back, 8, 0.55, WHITE, 0.2)
		airStep(getFeet(root), 11, 0.5, RED)
		sparks(back, RED, 24, 18, Vector2.new(60, 60))
		task.spawn(ribbons, around.Character, ALL_FOUR, RED, 0.22, isOn)
		while isOn() do
			ghost(around.Character, RED:Lerp(GOLD, 0.3), 0.26, 0.72)
			local ahead = getAhead(root)
			lines(root.Position + ahead * 3, -ahead, if around.IsOwn then 4 else 2, RED, 3, 8)
			pause(0.12)
		end
	end,
}

-- What the camera does. The side is worked out below.
local KICKS: { [string]: string } = {
	Vault = "Vault", StepUp = "Vault", WallJump = "WallJump", LetGo = "LetGo", Roll = "Roll", Land = "Land",
	Stumble = "Crash", Bail = "Crash", Bounce = "Bounce", SlideJump = "LetGo", Burst = "Burst",
	SealKick = "WallJump", SealThrow = "Bounce", SealMiss = "Crash", PerfectChain = "Roll", SealChain = "Roll",
	Parry = "Parry", PerfectParry = "Parry", GreatLeap = "Roll", PerfectLeap = "Bounce",
}

function ParkourEffects.play(name: string, character: Model, root: BasePart, humanoid: Humanoid)
	local isOwn = character == player.Character
	local camera = Workspace.CurrentCamera
	if isOwn and KICKS[name] and camera then
		local over = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
		CameraKick.play(KICKS[name], if over.Magnitude > 1 then -camera.CFrame.RightVector:Dot(over.Unit) else 0)
	end
	local effect = EFFECTS[name]
	if effect and not Settings.get("LowGraphics") then
		task.spawn(effect, { Character = character, Root = root, Humanoid = humanoid, Color = ParkourEffects.getColor(humanoid), IsOwn = isOwn })
	end
end

-- The view gets wider with more flow, and the camera leans in a wall run. Call it in every frame, for the player
-- of this device.
function ParkourEffects.steerCamera(humanoid: Humanoid)
	local camera = Workspace.CurrentCamera
	local flow = Parkour.getFlow(humanoid)
	local lean = 0
	if getMove(humanoid) == MOVES.WallRun and camera then
		local normal = humanoid:GetAttribute("PkA")
		lean = if typeof(normal) == "Vector3" then -WALL_LEAN * camera.CFrame.RightVector:Dot(normal) else 0
	end
	CameraKick.hold(WIDER_VIEW * math.clamp((flow - 35) / 65, 0, 1), lean)
end

return ParkourEffects
