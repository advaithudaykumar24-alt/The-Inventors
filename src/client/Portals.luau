--!strict
-- Paints the swirling pixels in every portal, and speeds them up while the player holds the
-- prompt. Each device paints its own, so it costs the server nothing. The server's Town script
-- builds the portals and does the teleporting, and PortalWorlds picks the colours.
--
-- It is a grid of squares on one flat surface. Each square takes one of a few colours, and only
-- the squares that change are touched, so it stays cheap on a phone.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local TAG = "PortalSurface"
local COLUMNS, ROWS = 16, 24
local FRAME_TIME = 1 / 15 -- seconds. Pixels look best a little choppy.
local FAR_FRAME_TIME = 1 / 5
local NEAR = 45 -- studs
local DRAW_DISTANCE = 130 -- studs. Farther ones stand still.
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
	Squares: { Frame },
	Shown: { number }, -- the shade of each square now
	Colors: { Color3 },
	Clock: number,
	Boost: number, -- 0 to 1, while the prompt is held
	Wait: number,
	Held: boolean,
	SeeThrough: boolean,
}

local Portals = {}

local surfaces: { [BasePart]: Surface } = {}

local function paint(surface: Surface)
	local now, boost = surface.Clock, surface.Boost
	local index = 0
	for row = 1, ROWS do
		local y = (row - 0.5 - ROWS / 2) / COLUMNS
		for column = 1, COLUMNS do
			index += 1
			local x = (column - 0.5 - COLUMNS / 2) / COLUMNS
			-- Two slow swirls, one high and one low, that bend everything around them.
			local high = math.sqrt(x * x + (y + 0.36) ^ 2)
			local low = math.sqrt(x * x + (y - 0.36) ^ 2)
			local top = math.atan2(y + 0.36, x) * 2 + high * 11 + now * 1.5
			local bottom = math.atan2(y - 0.36, x) * -2 + low * 11 + now * 1.5
			local near = low / (high + low + 0.001) -- 1 next to the high one
			local swirl = math.sin(top) * near + math.sin(bottom) * (1 - near)
			local cloud = math.noise(x * 3.1 + swirl * 0.35, y * 3.1 - now * 0.35, now * 0.3)
			local spark = math.noise(column * 0.73, row * 0.73 + now * 1.3, now * 0.9)
			local value = 2.9 + swirl * 1.25 + cloud * 2.6 + boost * 1.1
			if spark > 0.42 then
				value += 2
			end
			local shade = math.clamp(math.round(value), 1, #COLORS)
			if surface.Shown[index] ~= shade then
				surface.Shown[index] = shade
				surface.Squares[index].BackgroundColor3 = surface.Colors[shade]
			end
		end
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
	gui.CanvasSize = Vector2.new(COLUMNS * 16, ROWS * 16) -- whole pixels, so no gaps show
	gui.LightInfluence = 0
	gui.Brightness = 1.25
	gui.MaxDistance = 600

	local surface: Surface = {
		Gui = gui,
		Squares = {},
		Shown = {},
		Colors = table.clone(COLORS),
		Clock = math.random() * 100,
		Boost = 0,
		Wait = 0,
		Held = false,
		SeeThrough = false,
	}
	for row = 1, ROWS do
		for column = 1, COLUMNS do
			local square = Instance.new("Frame")
			square.Position = UDim2.fromOffset((column - 1) * 16, (row - 1) * 16)
			square.Size = UDim2.fromOffset(16, 16)
			square.BorderSizePixel = 0
			square.Parent = gui
			table.insert(surface.Squares, square)
		end
	end
	gui.AttributeChanged:Connect(function(name)
		local shade = table.find(SHADES, name)
		local color = gui:GetAttribute(name)
		if shade and typeof(color) == "Color3" then
			surface.Colors[shade] = color
			table.clear(surface.Shown) -- paint every square again
			surface.Wait = 0
		end
	end)

	surfaces[marker] = surface
	paint(surface)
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
				surface.Wait = if distance < NEAR then FRAME_TIME else FAR_FRAME_TIME
				paint(surface)
			end
		end
	end)
end

return Portals
