--!strict
-- Draws the spinning whirlpool in every portal, and spins it faster while the player holds
-- the prompt. Each device draws its own, so it is smooth and costs the server nothing.
-- The server's Town script builds the portals and does the teleporting.

local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local TAG = "Whirlpool"
local RADIUS = 4.4 -- just inside the stone ring
local DEPTH = 0.55 -- how far the middle sinks in
local SPIN = 1.5 -- radians per second
local HOLD_SPIN = 11 -- while the prompt is held
local SEE_THROUGH = 0.85 -- when the camera is behind a portal, or it would fill the screen
local DRAW_DISTANCE = 160 -- studs. Farther ones stand still.

local WHITE = Color3.fromRGB(240, 255, 255)
local BRIGHT = Color3.fromRGB(70, 220, 255)
local BLUE = Color3.fromRGB(30, 105, 235)

-- The bright arms, and thinner dark ones behind them that turn slower, for depth.
local LAYERS = {
	{ Arms = 3, Pieces = 12, Twist = 4.4, Width = 1, Back = 0, Speed = 1, Inner = WHITE, Outer = BRIGHT },
	{ Arms = 3, Pieces = 8, Twist = 3.4, Width = 0.8, Back = 0.12, Speed = 0.6, Inner = BRIGHT, Outer = BLUE },
}

type Whirlpool = {
	Folder: Folder,
	Parts: { BasePart },
	Offsets: { CFrame }, -- from the middle of the ring, before turning
	Speeds: { number },
	Angle: number,
	Spin: number,
	Held: boolean,
	SeeThrough: boolean,
}

local Portals = {}

local whirlpools: { [BasePart]: Whirlpool } = {}

local function place(pool: Whirlpool, middle: CFrame)
	local places: { CFrame } = {}
	for index, offset in pool.Offsets do
		places[index] = middle * CFrame.Angles(0, 0, pool.Angle * pool.Speeds[index]) * offset
	end
	Workspace:BulkMoveTo(pool.Parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

local function add(marker: Instance)
	if not marker:IsA("BasePart") or whirlpools[marker] then
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = "WhirlpoolArms"
	local pool: Whirlpool = { Folder = folder, Parts = {}, Offsets = {}, Speeds = {}, Angle = 0, Spin = SPIN, Held = false, SeeThrough = false }

	local function addPart(size: Vector3, offset: CFrame, color: Color3, speed: number)
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = color
		part.Size = size
		part.Parent = folder
		table.insert(pool.Parts, part)
		table.insert(pool.Offsets, offset)
		table.insert(pool.Speeds, speed)
	end

	for _, layer in LAYERS do
		-- share is 0 in the middle and 1 at the ring. The inside leads the turn, so the arms
		-- look pulled in.
		local function getPoint(arm: number, share: number): Vector3
			local angle = arm / layer.Arms * 2 * math.pi + (1 - share) * layer.Twist
			local radius = 0.35 + (RADIUS - 0.35) * share
			return Vector3.new(math.cos(angle) * radius, math.sin(angle) * radius, DEPTH * (1 - share) + layer.Back)
		end
		for arm = 1, layer.Arms do
			for index = 1, layer.Pieces do
				local from, to = getPoint(arm, (index - 1) / layer.Pieces), getPoint(arm, index / layer.Pieces)
				local along = to - from
				local share = index / layer.Pieces
				local turn = CFrame.Angles(0, 0, math.atan2(along.Y, along.X))
				local size = Vector3.new(along.Magnitude + 0.25, (0.25 + 0.75 * share) * layer.Width, 0.12)
				addPart(size, CFrame.new((from + to) / 2) * turn, layer.Inner:Lerp(layer.Outer, share), layer.Speed)
			end
		end
	end
	for index = 0, 1 do -- two squares make a round-looking middle
		addPart(Vector3.new(1, 1, 0.14), CFrame.new(0, 0, DEPTH - 0.1) * CFrame.Angles(0, 0, index * math.pi / 4), WHITE, 1)
	end

	whirlpools[marker] = pool
	place(pool, marker.CFrame)
	folder.Parent = Workspace
end

local function remove(marker: Instance)
	local pool = whirlpools[marker :: BasePart]
	if pool then
		pool.Folder:Destroy()
		whirlpools[marker :: BasePart] = nil
	end
end

local function setSeeThrough(marker: BasePart, pool: Whirlpool, seeThrough: boolean)
	if pool.SeeThrough == seeThrough then
		return
	end
	pool.SeeThrough = seeThrough
	local amount = if seeThrough then SEE_THROUGH else 0
	for _, part in pool.Parts do
		part.LocalTransparencyModifier = amount
	end
	local portal = marker.Parent
	local water = portal and portal:FindFirstChild("Water")
	if water and water:IsA("BasePart") then
		water.LocalTransparencyModifier = amount
	end
end

-- True from just in front of the arms to well behind them. The front faces -Z.
local function isBehind(marker: BasePart, position: Vector3): boolean
	local from = marker.CFrame:PointToObjectSpace(position)
	return from.Z > -1 and from.Z < 20 and Vector2.new(from.X, from.Y).Magnitude < 12
end

local function setHeld(prompt: ProximityPrompt, held: boolean)
	local marker = prompt:FindFirstAncestorWhichIsA("BasePart")
	local pool = marker and whirlpools[marker]
	if pool then
		pool.Held = held
	end
end

function Portals.start()
	CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
	CollectionService:GetInstanceRemovedSignal(TAG):Connect(remove)
	for _, marker in CollectionService:GetTagged(TAG) do
		add(marker)
	end

	ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
		setHeld(prompt, true)
	end)
	ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt)
		setHeld(prompt, false)
	end)

	RunService.RenderStepped:Connect(function(deltaTime: number)
		local camera = Workspace.CurrentCamera
		if not camera then
			return
		end
		for marker, pool in whirlpools do
			if (marker.Position - camera.CFrame.Position).Magnitude < DRAW_DISTANCE then
				local wanted = if pool.Held then HOLD_SPIN else SPIN
				pool.Spin += (wanted - pool.Spin) * (1 - math.exp(-3 * deltaTime))
				pool.Angle += pool.Spin * deltaTime
				place(pool, marker.CFrame)
				setSeeThrough(marker, pool, isBehind(marker, camera.CFrame.Position))
			end
		end
	end)
end

return Portals
