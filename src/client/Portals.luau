--!strict
-- Paints a dark hole with a glowing, swirling ring in every portal, and speeds it up while the
-- player holds the prompt. PortalEffects adds the mist and sparks around it. Each device paints its
-- own, so it costs the server nothing. The server's Town script builds the portals and does the
-- teleporting, and PortalWorlds picks the colours.
--
-- It is a stack of circles on one flat surface, each smaller than the last and with its colours
-- turned a little further, so they blend into a swirl. Every circle is drawn where it would be if
-- it were deeper inside the portal, as seen from the camera, so it looks like a real tunnel.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local TAG = "PortalSurface"
local RINGS = 32
local CANVAS = 512 -- square, so the circles stretch to the shape of the opening
local OUTSIDE, HOLE = 1.5, 0.62 -- sizes, as a share of the opening. The first also fills the corners.
local DEPTH = 9 -- studs from the front to the hole
local TWIST = 300 -- degrees that the colours turn on the way in
local FAR_FRAME_TIME = 1 / 5 -- seconds
local NEAR = 45 -- studs
local DRAW_DISTANCE = 130 -- studs. Farther ones stand still.
local HOLE_COLOR, LIGHTNING_COLOR = Color3.fromRGB(9, 7, 20), Color3.fromRGB(70, 205, 255)
local HOLD_SPEED = 5 -- how much faster it goes while the prompt is held
local SEE_THROUGH = 0.85 -- for the surface, when it is between the camera and the player
local EDGE = 2 -- studs around the opening that also count as in the way

-- From dark to bright. PortalWorlds changes them with the same names as attributes.
local SHADES = { "Shade1", "Shade2", "Shade3", "Shade4", "Shade5", "Shade6" }
local COLORS = {
	Color3.fromRGB(38, 10, 84),
	Color3.fromRGB(74, 22, 150),
	Color3.fromRGB(116, 40, 214),
	Color3.fromRGB(162, 72, 250),
	Color3.fromRGB(206, 130, 255),
	Color3.fromRGB(250, 225, 255),
}

type Surface = {
	Gui: SurfaceGui,
	Rings: { Frame }, -- from the front to the hole
	Gradients: { UIGradient },
	Colors: { Color3 },
	Clock: number,
	Boost: number, -- 0 to 1, while the prompt is held
	Wait: number,
	Held: boolean,
	SeeThrough: boolean,
}

local Portals = {}

local surfaces: { [BasePart]: Surface } = {}

-- A colour between the six shades, such as 2.5 for halfway from the second to the third.
local function blend(colors: { Color3 }, shade: number): Color3
	local at = math.clamp(shade, 1, #colors)
	local low = math.min(math.floor(at), #colors - 1)
	return colors[low]:Lerp(colors[low + 1], at - low)
end

-- Dark at the front and brighter further in, then lightning around the edge of the hole.
local function recolor(surface: Surface)
	local colors = surface.Colors
	local white = colors[#colors]
	local second, third = colors[2], colors[3]
	for index, gradient in surface.Gradients do
		local left = RINGS - index -- how many are deeper than this one
		local dark, bright = HOLE_COLOR, HOLE_COLOR -- the hole itself
		if left == 1 then
			dark, bright = HOLE_COLOR, second
		elseif left == 2 then
			dark, bright = third, LIGHTNING_COLOR
		elseif left == 3 then
			dark, bright = white, LIGHTNING_COLOR
		elseif left > 3 then
			local shade = 1.2 + ((index - 1) / (RINGS - 5)) ^ 1.4 * 4.6
			dark, bright = blend(colors, shade - 1), blend(colors, shade + 1.1)
		end
		local middle = dark:Lerp(bright :: Color3, 0.5)
		gradient.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, bright :: Color3),
			ColorSequenceKeypoint.new(0.22, middle),
			ColorSequenceKeypoint.new(0.42, dark),
			ColorSequenceKeypoint.new(0.62, middle),
			ColorSequenceKeypoint.new(0.8, bright :: Color3),
			ColorSequenceKeypoint.new(1, dark),
		})
	end
end

-- Eye is the camera, seen from the portal.
local function paint(surface: Surface, size: Vector3, eye: Vector3)
	local now, boost = surface.Clock, surface.Boost
	local away = math.max(math.abs(eye.Z), 4)
	-- Where the camera is, across the picture. The picture is mirrored on the front.
	local side = if surface.Gui.Face == Enum.NormalId.Front then -1 else 1
	local eyeX = math.clamp(eye.X * side / size.X, -away / size.X, away / size.X)
	local eyeY = math.clamp(-eye.Y / size.Y, -away / size.Y, away / size.Y)
	for index, ring in surface.Rings do
		local way = (index - 1) / (RINGS - 1) -- 0 at the front, 1 at the hole
		local deep = way ^ 1.3 * DEPTH
		local shrink = away / (away + deep)
		local width = OUTSIDE + (HOLE + boost * 0.1 - OUTSIDE) * way ^ 0.75
		-- Each circle breathes and drifts a little, so the ring is never perfectly round.
		local wave = math.noise(way * 3, now * 0.5) * 0.1 * way
		local driftX, driftY = math.noise(way * 2.5, now * 0.4, 5) * 0.07 * way, math.noise(way * 2.5, now * 0.4, 9) * 0.07 * way
		ring.Size = UDim2.fromScale((width + wave) * shrink, (width - wave) * shrink)
		ring.Position = UDim2.fromScale(0.5 + driftX * shrink + eyeX * (1 - shrink), 0.5 + driftY * shrink + eyeY * (1 - shrink))
		surface.Gradients[index].Rotation = (way * TWIST - now * 40) % 360
	end
end

local function add(marker: Instance)
	if not marker:IsA("BasePart") or surfaces[marker] then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Swirl"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(CANVAS, CANVAS)
	gui.ClipsDescendants = true
	gui.LightInfluence = 0
	gui.Brightness = 1.25
	gui.MaxDistance = 600

	local surface: Surface = {
		Gui = gui,
		Rings = {},
		Gradients = {},
		Colors = table.clone(COLORS),
		Clock = math.random() * 100,
		Boost = 0,
		Wait = 0,
		Held = false,
		SeeThrough = false,
	}
	for index = 1, RINGS do
		local ring = Instance.new("Frame")
		ring.Name = "Ring"
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.BackgroundColor3 = Color3.new(1, 1, 1)
		ring.BorderSizePixel = 0
		ring.ZIndex = index
		local round = Instance.new("UICorner")
		round.CornerRadius = UDim.new(0.5, 0)
		round.Parent = ring
		local gradient = Instance.new("UIGradient")
		gradient.Parent = ring
		ring.Parent = gui
		table.insert(surface.Rings, ring)
		table.insert(surface.Gradients, gradient)
	end
	gui.AttributeChanged:Connect(function(name)
		local shade = table.find(SHADES, name)
		local color = gui:GetAttribute(name)
		if shade and typeof(color) == "Color3" then
			surface.Colors[shade] = color
			recolor(surface)
		end
	end)

	surfaces[marker] = surface
	recolor(surface)
	paint(surface, marker.Size, Vector3.new(0, 0, -20))
	gui.Parent = marker
end

local function remove(marker: Instance)
	local surface = surfaces[marker :: BasePart]
	if surface then
		surface.Gui:Destroy()
		surfaces[marker :: BasePart] = nil
	end
end

local function setSeeThrough(marker: BasePart, surface: Surface, seeThrough: boolean)
	if surface.SeeThrough == seeThrough then
		return
	end
	surface.SeeThrough = seeThrough
	surface.Gui.Enabled = not seeThrough
	local portal = marker.Parent
	local back = portal and portal:FindFirstChild("Water")
	if back and back:IsA("BasePart") then
		back.LocalTransparencyModifier = if seeThrough then SEE_THROUGH else 0
	end
end

-- True if the portal is between the camera and the player's character.
local function isInTheWay(marker: BasePart, eye: Vector3): boolean
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	local to = marker.CFrame:PointToObjectSpace(root.Position)
	if eye.Z * to.Z >= 0 then
		return false
	end
	local crossing = eye:Lerp(to, eye.Z / (eye.Z - to.Z))
	return math.abs(crossing.X) < marker.Size.X / 2 + EDGE and math.abs(crossing.Y) < marker.Size.Y / 2 + EDGE
end

local function setHeld(prompt: ProximityPrompt, held: boolean)
	local marker = prompt:FindFirstAncestorWhichIsA("BasePart")
	local surface = marker and surfaces[marker]
	if surface then
		surface.Held = held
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
		for marker, surface in surfaces do
			local eye = marker.CFrame:PointToObjectSpace(camera.CFrame.Position)
			local distance = eye.Magnitude
			if distance > DRAW_DISTANCE then
				continue
			end
			if not marker:GetAttribute("Grand") then -- that one has a wall behind each swirl
				setSeeThrough(marker, surface, isInTheWay(marker, eye))
				-- One picture is enough: it is always on the side that the camera sees.
				local face = if eye.Z < 0 then Enum.NormalId.Front else Enum.NormalId.Back
				if surface.Gui.Face ~= face then
					surface.Gui.Face = face
				end
			elseif eye.Z > 0 then
				continue
			end
			surface.Boost += ((if surface.Held then 1 else 0) - surface.Boost) * (1 - math.exp(-4 * deltaTime))
			surface.Clock += deltaTime * (1 + (HOLD_SPEED - 1) * surface.Boost)
			surface.Wait -= deltaTime
			if surface.Wait <= 0 and not surface.SeeThrough then
				surface.Wait = if distance < NEAR then 0 else FAR_FRAME_TIME
				paint(surface, marker.Size, eye)
			end
		end
	end)
end

return Portals
