--!strict
-- What the player sees during Byakugan Focus, on this device only: where they are going to land, and what every
-- hazard close by does next. It shows through walls. Nothing here changes the game.
--   Green or red circle: the landing place, or that there is none
--   Red: a shuriken's way, a toad's tongue (it fills up until the tongue comes) and trap doors
--   Yellow: where a moving platform or bar is a second from now

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Simulation = Shared:WaitForChild("Simulation")
local PowerState = require(Simulation:WaitForChild("PowerState"))
local Shurikens = require(Simulation:WaitForChild("Shurikens"))
local Toad = require(Simulation:WaitForChild("Toad"))
local Trips = require(Simulation:WaitForChild("Trips"))
local VillageData = require(Shared:WaitForChild("VillageData"))

local LATER = 1 -- seconds
local NEAR, TRAPS_NEAR = 110, 130 -- studs
local STEP, LONGEST = 1 / 30, 3 -- seconds: of the path through the air
local FEET = 3.2
local GOOD, BAD, SOON, SIGHT = Color3.fromRGB(110, 255, 150), Color3.fromRGB(255, 72, 72), Color3.fromRGB(255, 214, 90), Color3.fromRGB(230, 224, 255)
local UP, OVER = Vector3.yAxis, Vector3.new(1, 0, 1)

local player = Players.LocalPlayer
local folder = Instance.new("Folder")
folder.Name = "PowerFocus"
folder.Parent = Workspace

-- Shapes that show through walls: parts in a model for each colour, because one Highlight has one colour. (Handle
-- adornments with AlwaysOnTop weren't drawn in a playtest.) They are used again in every frame.
local FAR = CFrame.new(0, -400, 0)
type Pool = { Model: Model, Light: Highlight, Items: { [string]: { Part } }, Used: { [string]: number } }
local pools: { [Color3]: Pool } = {}
local function getPool(color: Color3): Pool
	local pool = pools[color]
	if not pool then
		local model = Instance.new("Model")
		local light = Instance.new("Highlight")
		light.FillColor, light.OutlineColor = color, color:Lerp(Color3.new(1, 1, 1), 0.35)
		light.FillTransparency, light.OutlineTransparency = 0.55, 0
		light.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		light.Enabled = false
		light.Adornee = model
		light.Parent = model
		model.Parent = folder
		pool = { Model = model, Light = light, Items = {}, Used = {} }
		pools[color] = pool
	end
	return pool
end
local function put(shape: string, place: CFrame, size: Vector3, color: Color3)
	local pool = getPool(color)
	local items = pool.Items[shape] or {}
	pool.Items[shape] = items
	local number = (pool.Used[shape] or 0) + 1
	pool.Used[shape] = number
	local part = items[number]
	if not part then
		part = Instance.new("Part")
		part.Shape = (Enum.PartType :: any)[shape]
		part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
		part.Material, part.Color, part.Transparency = Enum.Material.Neon, color, 0.6
		part.Parent = pool.Model
		items[number] = part
	end
	part.Size, part.CFrame = size, place
	pool.Light.Enabled = true
end
local function begin()
	for _, pool in pools do
		table.clear(pool.Used)
	end
end
local function finish()
	for _, pool in pools do
		local isUsed = false
		for shape, items in pool.Items do
			local used = pool.Used[shape] or 0
			isUsed = isUsed or used > 0
			for index = used + 1, #items do
				items[index].CFrame = FAR
			end
		end
		pool.Light.Enabled = isUsed
	end
end

local function box(place: CFrame, size: Vector3, color: Color3)
	put("Block", place, size, color)
end
local function disc(place: Vector3, radius: number, color: Color3)
	put("Cylinder", CFrame.new(place) * CFrame.Angles(0, 0, math.rad(90)), Vector3.new(0.14, radius * 2, radius * 2), color)
end
local function dot(place: Vector3, radius: number, color: Color3)
	put("Ball", CFrame.new(place), Vector3.one * radius * 2, color)
end

-- Through the air from now on, or from a jump right now.
local function drawLanding(humanoid: Humanoid, root: BasePart, sees: RaycastParams, now: number)
	local speed, place = root.AssemblyLinearVelocity, root.Position
	local inAir = humanoid.FloorMaterial == Enum.Material.Air
	local over = speed * OVER
	if not inAir then
		if over.Magnitude < 3 then
			return
		end
		speed = over + UP * math.sqrt(2 * Workspace.Gravity * humanoid.JumpHeight)
	end
	for step = 1, LONGEST / STEP do
		local nextPlace = place + speed * STEP
		speed -= UP * Workspace.Gravity * STEP
		if speed.Y < 0 then
			local hit = Workspace:Raycast(place - UP * (FEET - 0.8), nextPlace - place - UP * 0.8, sees)
			if hit and hit.Normal.Y > 0.5 then
				local top = hit.Position + UP * 0.15
				local pulse = 0.5 + 0.5 * math.sin(now * 9)
				disc(top, 2.1 + 0.4 * pulse, GOOD)
				return
			end
		end
		if step % 4 == 0 then
			dot(nextPlace - UP * (FEET - 0.6), 0.2, SIGHT)
		end
		place = nextPlace
		if place.Y < root.Position.Y - 60 then
			break
		end
	end
	disc(Vector3.new(place.X, root.Position.Y - 14, place.Z), 2.4, BAD)
end

local function drawShuriken(root: BasePart, now: number)
	local count, way = PowerState.getNumber(root, "ShurikenCount"), PowerState.getNumber(root, "ShurikenWay")
	local from = root:GetAttribute("ShurikenFrom")
	if count < 1 or way == 0 or typeof(from) ~= "Vector3" or PowerState.getNumber(root, "ShurikenHit") == count then
		return
	end
	local thrown = Shurikens.getTime(PowerState.getNumber(root, "ShurikenStart"), count, Shurikens.getPeriod(player)) + Shurikens.WARNING
	local flown = math.max((now - thrown) * Shurikens.SPEED, 0)
	if flown > Shurikens.REACH then
		return
	end
	local left = Shurikens.REACH - flown
	box(CFrame.new(from + Vector3.new(way * (flown + left / 2), 0, 0)), Vector3.new(left, 0.3, 1.1), BAD)
	dot(from + Vector3.new(way * flown, 0, 0), 0.9, BAD)
end

local function drawToads(humanoid: Humanoid, middle: number, now: number)
	local stage = player:GetAttribute("PlayStage")
	if type(stage) ~= "number" or stage < Toad.FROM_STAGE then
		return
	end
	for index = 1, Toad.getCount(stage) do
		local spot, age = Toad.getSpot(stage, index, now)
		local left = Toad.SHOOTS - age
		if age > Toad.PULLS + Toad.REACHES or Toad.isScared(humanoid, spot.Visit) then -- the next visit
			spot, age = Toad.getSpot(stage, index, now + Toad.PERIOD - age + 0.05)
			left = Toad.SHOOTS + Toad.PERIOD - select(2, Toad.getSpot(stage, index, now))
		end
		local place = CFrame.new(middle, VillageData.Start.Y + spot.Up + Toad.TONGUE_UP, VillageData.Start.Z - spot.Along)
		local long = Toad.HALF * 2
		box(place, Vector3.new(long, 0.3, 4.4), if left > 0 then SOON else BAD)
		if left > 0 then
			local share = math.clamp(1 - left / 5, 0, 1)
			box(place * CFrame.new(spot.Side * long / 2 * (1 - share), 0.1, 0), Vector3.new(long * share, 0.4, 4.4), BAD)
		end
	end
end

local function drawTraps(root: BasePart, middle: number)
	for _, trap in Trips.getTraps(player) do
		local place = Vector3.new(middle + trap[1], VillageData.Start.Y + trap[3], VillageData.Start.Z - trap[2])
		if (place - root.Position).Magnitude < TRAPS_NEAR then
			box(CFrame.new(place + UP * 0.1), Vector3.new(4, 0.2, 4), BAD)
			box(CFrame.new(place + UP * 3), Vector3.new(0.3, 5, 0.3), BAD)
		end
	end
end

-- The same sums as in CourseMotion, for a moment later.
local function drawMoving(root: BasePart, now: number)
	for _, part in CollectionService:GetTagged("MovingPart") do
		local home, period = part:GetAttribute("Home"), part:GetAttribute("Period")
		if not part:IsA("BasePart") or typeof(home) ~= "CFrame" or type(period) ~= "number" or (home.Position - root.Position).Magnitude > NEAR then
			continue
		end
		local phase = ((now + LATER) / period + (part:GetAttribute("Phase") :: number)) % 1
		local motion = part:GetAttribute("Motion")
		if motion == "Slide" then
			box(home + Vector3.new(math.sin(phase * 2 * math.pi) * (part:GetAttribute("Distance") :: number), 0, 0), part.Size + Vector3.one * 0.05, SOON)
		elseif motion == "Spin" and now + LATER >= PowerState.getNumber(part, "Away") then
			box(home * CFrame.Angles(0, phase * 2 * math.pi, 0), part.Size + Vector3.one * 0.05, BAD)
		elseif motion == "Vanish" and phase >= 0.65 then
			box(home, part.Size + Vector3.one * 0.05, BAD)
		end
	end
end

local tint = Instance.new("ColorCorrectionEffect")
tint.Name = "PowerFocusTint"
tint.Enabled = false
tint.Parent = Lighting
local isShown = false
local function setShown(on: boolean)
	if on == isShown then
		return
	end
	isShown = on
	if on then
		tint.Enabled = true
	else
		begin()
		finish()
	end
	local goal = if on then { Saturation = -0.35, Contrast = 0.12, TintColor = Color3.fromRGB(226, 226, 255) } else { Saturation = 0, Contrast = 0, TintColor = Color3.new(1, 1, 1) }
	local change = TweenService:Create(tint, TweenInfo.new(0.25), goal)
	change.Completed:Connect(function()
		if not isShown then
			tint.Enabled = false
		end
	end)
	change:Play()
end

RunService.PreRender:Connect(function()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root or not root:IsA("BasePart") or humanoid.Health <= 0 or not PowerState.isOn(humanoid, "ByakuganFocus") then
		setShown(false)
		return
	end
	setShown(true)
	begin()
	local sees = RaycastParams.new()
	sees.FilterDescendantsInstances = { character :: Instance }
	sees.CollisionGroup = root.CollisionGroup
	sees.RespectCanCollide = true
	local now = time()
	drawLanding(humanoid, root, sees, now)
	drawMoving(root, now)
	local middle = Shurikens.getMiddle(player)
	if middle then
		drawShuriken(root, now)
		drawToads(humanoid, middle, now)
		drawTraps(root, middle)
	end
	finish()
end)
