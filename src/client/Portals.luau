--!strict
-- Paints a dark hole with a glowing, swirling ring in every portal, and speeds it up while the
-- player holds the prompt. PortalEffects adds the mist and sparks around it. Each device paints its
-- own, so it costs the server nothing. The server's Town script builds the portals and does the
-- teleporting, and PortalWorlds picks the colours.
--
-- It is a stack of circles, each smaller than the last and with its colours turned a little
-- further, so they make a swirl. Every circle is where it would be if it were deeper inside the
-- portal, as seen from the camera, so it looks like a real tunnel. They are painted on a flat grid
-- of squares, to match the blocky world, and only the squares that change are touched.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local TAG = "PortalSurface"
local COLUMNS, ROWS = 24, 36 -- more makes the squares smaller, and costs more
local PIXEL = 16 -- size of a square on the canvas. A whole number, so no gaps show.
local RINGS = 32
local EDGE_RINGS = 3 -- the ones around the hole that are white or lightning
local OUTSIDE, HOLE = 1.5, 0.62 -- sizes, as a share of the opening. The first also fills the corners.
local DEPTH = 9 -- studs from the front to the hole
local TWIST = 300 -- degrees that the colours turn on the way in
local FRAME_TIME = 1 / 15 -- seconds. Pixels look best a little choppy.
local FAR_FRAME_TIME = 1 / 5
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
-- Squares use these, and two more for the hole and the lightning.
local STEPS = 2 -- colours from one shade to the next
local LAST_SHADE = (#COLORS - 1) * STEPS + 1
local HOLE_INDEX, LIGHTNING_INDEX = LAST_SHADE + 1, LAST_SHADE + 2

type Surface = {
	Gui: SurfaceGui,
	Squares: { Frame },
	Shown: { number }, -- the place in Palette of each square's colour
	Colors: { Color3 },
	Palette: { Color3 },
	Clock: number,
	Boost: number, -- 0 to 1, while the prompt is held
	Wait: number,
	Held: boolean,
	SeeThrough: boolean,
}

local Portals = {}

local surfaces: { [BasePart]: Surface } = {}

-- The circles while painting: half their size, their middle, and the way their colours face.
local wides: { number }, highs: { number } = {}, {}
local lefts: { number }, tops: { number } = {}, {}
local cosines: { number }, sines: { number } = {}, {}

-- A colour between the six shades, such as 2.5 for halfway from the second to the third.
local function blend(colors: { Color3 }, shade: number): Color3
	local at = math.clamp(shade, 1, #colors)
	local low = math.min(math.floor(at), #colors - 1)
	return colors[low]:Lerp(colors[low + 1], at - low)
end

-- The colours that squares can have. Few of them, so that most squares stay as they are.
local function recolor(surface: Surface)
	for index = 1, LAST_SHADE do
		surface.Palette[index] = blend(surface.Colors, 1 + (index - 1) / STEPS)
	end
	surface.Palette[HOLE_INDEX], surface.Palette[LIGHTNING_INDEX] = HOLE_COLOR, LIGHTNING_COLOR
	table.clear(surface.Shown) -- paint every square again
	surface.Wait = 0
end

-- How bright a circle is along its colours: 1 is bright and 0 is dark.
local function getGlow(along: number): number
	if along < 0.42 then
		return 1 - along / 0.42
	elseif along < 0.8 then
		return (along - 0.42) / 0.38
	end
	return 1 - (along - 0.8) / 0.2
end

-- Eye is the camera, seen from the portal.
local function paint(surface: Surface, size: Vector3, eye: Vector3)
	local now, boost = surface.Clock, surface.Boost
	local away = math.max(math.abs(eye.Z), 4)
	-- Where the camera is, across the picture. The picture is mirrored on the front.
	local side = if surface.Gui.Face == Enum.NormalId.Front then -1 else 1
	local eyeX = math.clamp(eye.X * side / size.X, -away / size.X, away / size.X)
	local eyeY = math.clamp(-eye.Y / size.Y, -away / size.Y, away / size.Y)
	for index = 1, RINGS do
		local way = (index - 1) / (RINGS - 1) -- 0 at the front, 1 at the hole
		local deep = way ^ 1.3 * DEPTH
		local shrink = away / (away + deep)
		local width = OUTSIDE + (HOLE + boost * 0.1 - OUTSIDE) * way ^ 0.75
		-- Each circle breathes and drifts a little, so the ring is never perfectly round.
		local wave = math.noise(way * 3, now * 0.5) * 0.1 * way
		local driftX, driftY = math.noise(way * 2.5, now * 0.4, 5) * 0.07 * way, math.noise(way * 2.5, now * 0.4, 9) * 0.07 * way
		wides[index], highs[index] = (width + wave) * shrink / 2, (width - wave) * shrink / 2
		lefts[index], tops[index] = driftX * shrink + eyeX * (1 - shrink), driftY * shrink + eyeY * (1 - shrink)
		local turn = math.rad(way * TWIST - now * 40)
		cosines[index], sines[index] = math.cos(turn), math.sin(turn)
	end

	local square = 0
	for row = 1, ROWS do
		local y = (row - 0.5) / ROWS - 0.5
		for column = 1, COLUMNS do
			square += 1
			local x = (column - 0.5) / COLUMNS - 0.5
			-- The deepest circle that this square is in.
			local low, high = 1, RINGS
			while low < high do
				local middle = (low + high + 1) // 2
				local acrossX, acrossY = (x - lefts[middle]) / wides[middle], (y - tops[middle]) / highs[middle]
				if acrossX * acrossX + acrossY * acrossY < 1 then
					low = middle
				else
					high = middle - 1
				end
			end
			local shown = HOLE_INDEX
			if low < RINGS then
				local acrossX, acrossY = (x - lefts[low]) / wides[low], (y - tops[low]) / highs[low]
				local glow = getGlow(math.clamp(0.5 + (acrossX * cosines[low] + acrossY * sines[low]) / 2, 0, 1))
				if low >= RINGS - EDGE_RINGS then
					shown = if glow > 0.5 then LIGHTNING_INDEX else LAST_SHADE
				else
					-- Dark at the front and brighter further in.
					local shade = 0.2 + ((low - 1) / (RINGS - EDGE_RINGS - 2)) ^ 1.4 * 4.6 + glow * 2.1
					shown = math.clamp(math.round((shade - 1) * STEPS) + 1, 1, LAST_SHADE)
				end
			end
			if surface.Shown[square] ~= shown then
				surface.Shown[square] = shown
				surface.Squares[square].BackgroundColor3 = surface.Palette[shown]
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
	gui.CanvasSize = Vector2.new(COLUMNS * PIXEL, ROWS * PIXEL)
	gui.LightInfluence = 0
	gui.Brightness = 1.25
	gui.MaxDistance = 600

	local surface: Surface = {
		Gui = gui,
		Squares = {},
		Shown = {},
		Colors = table.clone(COLORS),
		Palette = {},
		Clock = math.random() * 100,
		Boost = 0,
		Wait = 0,
		Held = false,
		SeeThrough = false,
	}
	for row = 1, ROWS do
		for column = 1, COLUMNS do
			local square = Instance.new("Frame")
			square.Position = UDim2.fromOffset((column - 1) * PIXEL, (row - 1) * PIXEL)
			square.Size = UDim2.fromOffset(PIXEL, PIXEL)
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
				surface.Wait = if distance < NEAR then FRAME_TIME else FAR_FRAME_TIME
				paint(surface, marker.Size, eye)
			end
		end
	end)
end

return Portals
