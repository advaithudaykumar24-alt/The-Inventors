--!strict
-- Paints the spinning whirlpool in every portal, and spins it faster while the player holds
-- the prompt. Each device paints its own, so it is smooth and costs the server nothing.
-- The server's Town script builds the portals and does the teleporting.
--
-- It is a stack of circles on one flat surface, each a little smaller than the one below.
-- They all have the same soft stripes, turned a little further each time, so the edges that
-- show join up into one smooth spiral.

local CollectionService = game:GetService("CollectionService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local TAG = "Whirlpool"
local CIRCLES = 80
local PIXELS_PER_STUD = 50
local TWIST = 100 -- degrees. More makes the arms wrap around more often.
local HOLD_TWIST = 130 -- it winds up while the prompt is held
local SPIN = 70 -- degrees per second
local HOLD_SPIN = 560
local RIPPLE = 7 -- degrees that the arms sway, like water
local DRAW_DISTANCE = 120 -- studs. Farther ones stand still.
local SEE_THROUGH = 0.85 -- for the water, when the camera is behind a portal

-- The stripes, from one side of a circle to the other.
local WATER = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(245, 255, 255)),
	ColorSequenceKeypoint.new(0.1, Color3.fromRGB(150, 235, 255)),
	ColorSequenceKeypoint.new(0.27, Color3.fromRGB(40, 140, 240)),
	ColorSequenceKeypoint.new(0.42, Color3.fromRGB(16, 55, 150)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(13, 40, 125)),
	ColorSequenceKeypoint.new(0.57, Color3.fromRGB(16, 55, 150)),
	ColorSequenceKeypoint.new(0.66, Color3.fromRGB(25, 85, 195)),
	ColorSequenceKeypoint.new(0.8, Color3.fromRGB(65, 180, 250)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(205, 248, 255)),
})

type Whirlpool = {
	Gui: SurfaceGui,
	Stripes: { UIGradient },
	Turns: { number }, -- how far in each circle is, from 0 at the ring
	Angle: number,
	Spin: number,
	Twist: number,
	Held: boolean,
	SeeThrough: boolean,
}

local Portals = {}

local whirlpools: { [BasePart]: Whirlpool } = {}

local function paint(pool: Whirlpool)
	local now = os.clock()
	for index, stripes in pool.Stripes do
		local turn = pool.Turns[index]
		-- The inside leads, so the arms look pulled in.
		stripes.Rotation = (pool.Angle + turn * pool.Twist + math.sin(now * 1.7 + turn * 2.6) * RIPPLE) % 360
	end
end

local function add(marker: Instance)
	if not marker:IsA("BasePart") or whirlpools[marker] then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Water"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PIXELS_PER_STUD
	gui.LightInfluence = 0
	gui.Brightness = 1.3
	gui.MaxDistance = 600
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local pool: Whirlpool =
		{ Gui = gui, Stripes = {}, Turns = {}, Angle = 0, Spin = SPIN, Twist = TWIST, Held = false, SeeThrough = false }
	for index = CIRCLES, 1, -1 do -- the biggest first, at the bottom
		local size = (index / CIRCLES) ^ 1.25 -- closer together in the middle
		local circle = Instance.new("Frame")
		circle.AnchorPoint = Vector2.new(0.5, 0.5)
		circle.Position = UDim2.fromScale(0.5, 0.5)
		circle.Size = UDim2.fromScale(size, size)
		circle.BorderSizePixel = 0
		circle.ZIndex = CIRCLES - index + 1
		-- Darker at the ring and in the very middle, so it looks deep.
		local shade = math.clamp(1.25 - size * 0.55, 0, 1) * math.clamp(size * 9, 0.1, 1)
		circle.BackgroundColor3 = Color3.new(shade, shade, shade)
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(1, 0)
		round.Parent = circle
		local stripes = Instance.new("UIGradient")
		stripes.Color = WATER
		stripes.Parent = circle
		circle.Parent = gui
		table.insert(pool.Stripes, stripes)
		table.insert(pool.Turns, -math.log(size))
	end

	whirlpools[marker] = pool
	paint(pool)
	gui.Parent = marker
end

local function remove(marker: Instance)
	local pool = whirlpools[marker :: BasePart]
	if pool then
		pool.Gui:Destroy()
		whirlpools[marker :: BasePart] = nil
	end
end

local function setSeeThrough(marker: BasePart, pool: Whirlpool, seeThrough: boolean)
	if pool.SeeThrough == seeThrough then
		return
	end
	pool.SeeThrough = seeThrough
	pool.Gui.Enabled = not seeThrough
	local portal = marker.Parent
	local water = portal and portal:FindFirstChild("Water")
	if water and water:IsA("BasePart") then
		water.LocalTransparencyModifier = if seeThrough then SEE_THROUGH else 0
	end
end

-- True from just in front of the water to well behind it. The front faces -Z.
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
				local ease = 1 - math.exp(-3 * deltaTime)
				pool.Spin += ((if pool.Held then HOLD_SPIN else SPIN) - pool.Spin) * ease
				pool.Twist += ((if pool.Held then HOLD_TWIST else TWIST) - pool.Twist) * ease
				pool.Angle += pool.Spin * deltaTime
				setSeeThrough(marker, pool, isBehind(marker, camera.CFrame.Position))
				if not pool.SeeThrough then
					paint(pool)
				end
			end
		end
	end)
end

return Portals
