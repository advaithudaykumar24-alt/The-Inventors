--!strict
-- The cutscene of the Wood Ninja, the Forest Sovereign: 9 seconds in a sunny forest. A shadow bounces from
-- tree to tree, spinning, and leaps across the sun. Cut: he slams into the ground on one fist, so hard that
-- the screen shakes and the ground breaks. He looks up, gets back on his feet, and the forest answers:
-- flowers open, roots curl out of the ground, and a wooden guardian rises behind him.
-- NinjaJump has how he moves until then, and the camera of the first shot.
--
-- RevealScenes explains t and r, and Client/RevealSounds plays something at every cue. He is in view long
-- before the reveal at Time, so there is no flash there: it is the moment his hands go to his waist. Both
-- times together are T, for everything that just goes on.
--
-- With reduced motion there is no jump: the camera cuts between three still shots, and he is already in
-- his crouch in the second one. In low graphics there are fewer roots, trees and leaves, the guardian is
-- simpler, and there are no particles.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HeroIdles = require(Shared:WaitForChild("HeroIdles"))
local Models = require(Shared:WaitForChild("Models"))
local ForestCard = require(script.Parent:WaitForChild("ForestCard"))
local NinjaJump = require(script.Parent:WaitForChild("NinjaJump"))
local RevealStage = require(script.Parent:WaitForChild("RevealStage"))
local Settings = require(script.Parent:WaitForChild("Settings"))

type Stage = any -- a RevealStage
type Places = HeroIdles.Places

local V, V2, C, A = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local ramp = RevealStage.ramp
local PI = math.pi
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local CYLINDER = Enum.PartType.Cylinder
local FAR = C(0, -140, 0) -- out of sight

local ID = "RootQueen"

local LEAPS, LANDS = NinjaJump.Leaps, NinjaJump.Lands
local TOUCHES = NinjaJump.Touches -- the trees he kicks
local CUTS = NinjaJump.Cuts -- from the trees to the ground, where he is about to land
local FIST = NinjaJump.Fist -- where he hits it
local PULSE = 5.7 -- the forest answers
local RISES = PULSE + 0.05 -- the guardian
local TIME, STAY = 7, 2.4 -- seconds until his hands go to his waist, and after that
local SPEED = 24 -- studs per second that the pulse travels
local SHOT = { Far = 1.08, From = 1.5, At = 3.3 } -- low, so the guardian towers over him

local HIDES = V(1, 6, 6) -- where he waits, too see-through to notice

local GROUND = 0
local SEED = 7 -- the same forest every time, so nothing ever ends up in front of his face
local NEAR = 3.5 -- studs that leaves stay away from the camera
local EMERALD, DIM, HOT = rgb(96, 220, 96), rgb(60, 104, 48), rgb(236, 255, 176)
local GOLD, SKY, HAZE = rgb(255, 232, 160), rgb(96, 190, 255), rgb(255, 250, 200)
local BARK = { rgb(122, 88, 60), rgb(106, 76, 52), rgb(138, 100, 68) }
local OLD_BARK = { rgb(112, 86, 60), rgb(98, 74, 52), rgb(126, 96, 66) } -- the guardian
local GREENS = { rgb(86, 152, 52), rgb(112, 172, 60), rgb(70, 134, 54), rgb(140, 188, 74) }

local function mix(a: number, b: number, share: number): number
	return a + (b - a) * share
end

-- A place this far from the middle. 0 is behind him, and half a turn is in front of him.
local function around(turn: number, far: number, high: number): Vector3
	return V(math.sin(turn) * far, high, math.cos(turn) * far)
end

-- The long side of a part along way, and its flat side to out.
local function lay(from: Vector3, way: Vector3, out: Vector3): CFrame
	local x = way.Unit
	local z = x:Cross(out).Unit
	return CFrame.fromMatrix(from + way / 2, x, z:Cross(x), z)
end

----------------------------------------------------------------------
-- Curves
----------------------------------------------------------------------
local STEPS = 32
local ACROSS = V(0.31, 0.17, 0.94).Unit -- no root ever grows this way

-- A smooth line through some points: places on it with equal distances, and how long it is.
type Curve = { Places: { Vector3 }, Long: number }
local function trace(points: { Vector3 }): Curve
	local fine, marks, long = { points[1] }, { 0 }, 0
	for index = 1, #points - 1 do
		local b, c = points[index], points[index + 1]
		local a, d = points[index - 1] or b * 2 - c, points[index + 2] or c * 2 - b
		for part = 1, 12 do
			local u = part / 12
			local place = (b * 2 + (c - a) * u + (a * 2 - b * 5 + c * 4 - d) * u * u + (b * 3 - a - c * 3 + d) * u * u * u) / 2
			long += (place - fine[#fine]).Magnitude
			table.insert(fine, place)
			table.insert(marks, long)
		end
	end
	local places, at = {}, 1
	for step = 0, STEPS do
		local goal = step / STEPS * long
		while at < #fine - 1 and marks[at + 1] < goal do
			at += 1
		end
		places[step + 1] = fine[at]:Lerp(fine[at + 1], math.clamp((goal - marks[at]) / (marks[at + 1] - marks[at]), 0, 1))
	end
	return { Places = places, Long = long }
end

-- 0 is the start of a curve and 1 its end. Before the start it goes straight down, into the ground.
local function follow(curve: Curve, share: number): Vector3
	if share <= 0 then
		return curve.Places[1] + V(0, share * curve.Long, 0)
	end
	local at = math.min(share, 1) * STEPS
	local index = math.min(math.floor(at), STEPS - 1)
	return curve.Places[index + 1]:Lerp(curve.Places[index + 2], at - index)
end

----------------------------------------------------------------------
-- The camera
----------------------------------------------------------------------
type Key = { At: number, From: Vector3, To: Vector3, View: number }

-- Where HeroReveal has the camera this long after the reveal. If that changes, change this too, or the
-- camera jumps there.
local function getLast(after: number, isCalm: boolean): Vector3
	local turn = if isCalm then 0.2 else math.sin(after * 0.55 - 0.5) * 0.38
	local screen = Workspace.CurrentCamera.ViewportSize
	local far = (17.5 - 3 * ramp(after, 0, 2.5)) * SHOT.Far * math.max(1, 1.1 / (screen.X / math.max(screen.Y, 1)))
	return V(math.sin(turn) * far, SHOT.From, -math.cos(turn) * far)
end

-- Glides past all keys without stopping, and has this speed at the last one.
local function glide(keys: { Key }, t: number, speed: Vector3): (Vector3, Vector3, number)
	local index = 1
	while index < #keys - 1 and t >= keys[index + 1].At do
		index += 1
	end
	local b, c = keys[index], keys[index + 1]
	local a, d = keys[index - 1] or b, keys[index + 2]
	local long = c.At - b.At
	local u = math.clamp((t - b.At) / long, 0, 1)
	local u2, u3 = u * u, u * u * u
	local function pass(name: string, last: any): any
		local from, to = (b :: any)[name], (c :: any)[name]
		local leave = (to - (a :: any)[name]) * (long / (c.At - a.At))
		local arrive = if d then ((d :: any)[name] - from) * (long / (d.At - b.At)) else last * long
		return from * (2 * u3 - 3 * u2 + 1) + leave * (u3 - 2 * u2 + u) + to * (3 * u2 - 2 * u3) + arrive * (u3 - u2)
	end
	return pass("From", speed), pass("To", Vector3.zero), pass("View", 0)
end

----------------------------------------------------------------------
-- Flat pictures: mist, light and shade
----------------------------------------------------------------------
local function fill(gui: SurfaceGui, color: Color3): Frame
	local item = Instance.new("Frame")
	item.Size = UDim2.fromScale(1, 1)
	item.BackgroundColor3 = color
	item.BorderSizePixel = 0
	item.Parent = gui
	return item
end
-- How clear it is at some places: from its middle to its edge, or from top to bottom.
local function soften(item: Frame, isRound: boolean, clear: { { number } })
	local points = {}
	for _, point in clear do
		table.insert(points, NumberSequenceKeypoint.new(point[1], point[2]))
	end
	local gradient = Instance.new("UIGradient")
	gradient.Type = if isRound then Enum.GradientType.Radial else Enum.GradientType.Linear
	gradient.Rotation = 90
	gradient.Transparency = NumberSequence.new(points)
	gradient.Parent = item
end
local CLOUD = { { 0, 0 }, { 0.35, 0.3 }, { 0.75, 0.85 }, { 1, 1 } }
local BANK = { { 0, 1 }, { 0.35, 0.8 }, { 0.7, 0.2 }, { 0.88, 0.5 }, { 1, 1 } }

-- If the picture of his bumps doesn't load, Roblox draws all of him grey. That happens in Studio. He looks
-- almost the same without it.
local function usePlainPicture(hero: Instance)
	for _, item in hero:GetDescendants() do
		local part = item.Parent
		if item:IsA("SurfaceAppearance") and part and part:IsA("MeshPart") then
			part.TextureContent = item.ColorMapContent
			item:Destroy()
		end
	end
end

local ForestScene = {}

ForestScene.Time = TIME
ForestScene.Stay = STAY
ForestScene.Headline = "FOREST SOVEREIGN"
ForestScene.Shot = SHOT
-- A card of living branches. Behind it, where nobody sees them, he and a tree are already drawn while the
-- card shakes. Roblox only loads pictures and meshes completely once it draws them, and without this he
-- stays grey for the first three seconds of the scene, between trees without trunks.
function ForestScene.Dress(box: Frame)
	local early = Instance.new("ViewportFrame")
	early.Name = "Early"
	early.AnchorPoint, early.Position, early.Size = V2(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.9, 0.9)
	early.BackgroundTransparency = 1
	early.ZIndex = -20
	local pictures = ReplicatedStorage:FindFirstChild("FighterPictures")
	local hero = pictures and pictures:FindFirstChild(ID)
	if hero then
		local copy = hero:Clone()
		usePlainPicture(copy)
		copy.Parent = early
	end
	local at = if hero and hero:IsA("Model") then hero:GetPivot() else CFrame.identity
	for index, name in { "TwistedTrunk", "Leaves", "Rock1", "Rock2", "Rock3", "Rock4" } do
		local part = Instance.new("Part")
		part.Anchored, part.Size = true, V(3, 3, 3)
		part.CFrame = at * C(index * 2 - 7, 0, 6)
		Models.dress(part, name, WHITE)
		part.Parent = early
	end
	local camera = Instance.new("Camera")
	camera.CFrame = at * CFrame.lookAt(V(0, 1, -9), Vector3.zero)
	camera.Parent = early
	early.CurrentCamera = camera
	early.Parent = box
	local look = ForestCard.dress(box)
	local show = look.Show
	look.Show = function(...)
		early:Destroy()
		show(...)
	end
	return look
end

function ForestScene.Build(s: Stage): (t: number, r: number?) -> ()
	local random = Random.new(SEED)
	local isCalm: boolean = s.Calm
	local isLow = Settings.get("LowGraphics")

	local function wood(size: Vector3, color: Color3, shape: Enum.PartType?): BasePart
		local part = s:part(size, FAR, color, "Flat", shape)
		part.Material = Enum.Material.Wood
		return part
	end
	-- One of the meshes that the world is built with.
	local function mesh(name: string, size: Vector3, at: CFrame, color: Color3, style: string?): BasePart
		local part = s:part(size, at, color, style or "Flat")
		Models.dress(part, name, color)
		return part
	end
	-- A copy of a model that is only in the live place, so test places don't have it.
	local function borrow(folder: string, name: string): BasePart?
		local models = ReplicatedStorage:FindFirstChild(folder)
		local found = models and models:FindFirstChild(name, true)
		if not found or not found:IsA("BasePart") then
			return nil
		end
		local part = found:Clone()
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
		part.Parent = s.Folder
		return part
	end

	local function pick(list: { Color3 }): Color3
		return list[random:NextInteger(1, #list)]
	end

	----------------------------------------------------------------------
	-- The forest
	----------------------------------------------------------------------
	s:sky(SKY)
	local floor = s:part(V(318, 1, 318), C(0, GROUND - 0.5, 0), rgb(150, 206, 78), "Flat")
	floor.Material = Enum.Material.Grass
	local shade, shadeGui = s:picture(V2(4.6, 4.6), FAR, 20)
	shade.Name = "Shade"
	local dark = fill(shadeGui, BLACK)
	soften(dark, true, { { 0, 0.35 }, { 0.5, 0.6 }, { 1, 1 } })

	-- The further away a tree is, the more of it is haze. He kicks the first two: NinjaJump knows where their
	-- bark is.
	local trees = {
		{ 17, 14, 50 }, { -15.2, 8, 46 }, { -23, 22, 54 }, { 27, 26, 54 }, { -34, 36, 58 }, { 37, 34, 52 }, { -24, 58, 62 }, { 27, 62, 60 },
		{ -50, 52, 60 }, { 52, 48, 62 }, { -11, 80, 58 }, { 12, 84, 60 }, { -42, 82, 64 }, { 44, 86, 60 }, { -66, 70, 62 }, { 68, 74, 60 },
	}
	for index, tree in trees do
		if not isLow or index < 5 or index % 2 == 1 then
			local x, z, tall = tree[1], tree[2], tree[3]
			local hazy = math.clamp((z - 12) / 80, 0, 0.9)
			local trunk = mesh("TwistedTrunk", V(0.62, 1, 0.67) * tall, C(x, tall / 2 - 1, z) * A(0, index * 1.7, 0), pick(BARK):Lerp(HAZE, hazy), if z > 40 then "Neon" else nil)
			if z <= 40 then
				trunk.Material = Enum.Material.Wood
			end
			-- Leaves at the top, and a bush at the foot
			for clump = 1, if isLow then 1 else 3 do
				local size = tall * random:NextNumber(0.3, 0.42)
				local turn = clump * 2.1 + index
				mesh("Leaves", V(1.25, 0.72, 1.1) * size, C(x + math.sin(turn) * tall * 0.16, tall * random:NextNumber(0.68, 0.84), z + math.cos(turn) * tall * 0.12) * A(0, turn, 0), pick(GREENS):Lerp(HAZE, hazy * 0.8))
			end
			if z > 18 then
				mesh("Leaves", V(1.5, 0.8, 1.2) * random:NextNumber(6, 9), C(x + random:NextNumber(-4, 4), 1.4, z - 3) * A(0, index, 0), pick(GREENS):Lerp(HAZE, hazy * 0.8))
			end
		end
	end
	-- Branches with leaves hang into the picture from above. The sun shines through between them.
	for index, clump in { { -15, 24, 6, 15 }, { 17, 25, 4, 15 }, { -25, 19, 14, 14 }, { 26, 21, 12, 15 } } do
		if not isLow or index <= 2 then
			mesh("Leaves", V(1.4, 0.6, 1.1) * clump[4], C(clump[1], clump[2], clump[3]) * A(0, index * 2, 0), pick(GREENS))
		end
	end
	for index, spot in { V(-8.6, 0, 3), V(9.4, 0, 2.6), V(12.4, 0, 6), V(-11.4, 0, -6.6), V(11.8, 0, -7.6), V(6.2, 0, 8.4) } do
		if not isLow or index <= 3 then
			local wide = random:NextNumber(1.6, 2.8)
			mesh(Models.Rocks[(index - 1) % 4 + 1], V(1.25, 0.8, 1) * wide, C(spot + V(0, wide * 0.22, 0)) * A(0, index * 1.3, 0), rgb(168, 172, 150))
		end
	end
	local TUFTS = { "TuftSmall", "TuftRound", "TuftTall" }
	for index = 1, if isLow then 0 else 110 do
		local turn = random:NextNumber(0, 2 * PI)
		local spot = around(turn, 3.4 + 19 * math.sqrt(random:NextNumber()), GROUND)
		-- Not where the camera is
		local free = if spot.Z > 0 then 0 elseif spot.Z > -3 then 2.4 else 4.4
		local tuft = if math.abs(spot.X) >= free then borrow("GrassModels", TUFTS[index % #TUFTS + 1]) else nil
		if tuft then
			tuft.Size *= random:NextNumber(0.8, 1.5)
			tuft.Color = rgb(104, 168, 62):Lerp(rgb(150, 196, 78), random:NextNumber())
			s:move(tuft, C(spot + V(0, tuft.Size.Y * 0.45, 0)) * A(0, turn * 5, 0))
		end
	end

	-- Behind everything is the sky: a box of pictures that turns with the camera, so its edges never show.
	-- They only touch each other. Roblox would draw overlapping ones in the wrong order.
	local sky: { { Part: BasePart, At: CFrame } } = {}
	local function addSky(size: Vector2, at: CFrame): Frame
		local part, gui = s:picture(size, FAR, 2)
		table.insert(sky, { Part = part, At = at })
		return fill(gui, WHITE)
	end
	local colors = Instance.new("UIGradient")
	colors.Rotation = 90
	colors.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, SKY),
		ColorSequenceKeypoint.new(0.4, rgb(158, 214, 240)),
		ColorSequenceKeypoint.new(0.68, rgb(226, 242, 214)),
		ColorSequenceKeypoint.new(0.8, HAZE),
		ColorSequenceKeypoint.new(1, rgb(186, 214, 136)),
	})
	colors.Parent = addSky(V2(250, 150), C(0, 46, -100) * A(0, PI, 0))
	for _, side in { -1, 1 } do
		colors:Clone().Parent = addSky(V2(140, 150), C(side * 125, 46, -30) * A(0, side * PI / 2, 0))
	end
	addSky(V2(250, 140), C(0, 121, -30) * A(-PI / 2, 0, 0)).BackgroundColor3 = SKY
	local function addGlow(name: string, size: Vector2, at: CFrame, color: Color3, clear: number, shape: { { number } }?): (Frame, BasePart)
		local part, gui = s:picture(size, at, if size.X > 60 then 5 else 12)
		part.Name = name
		local item = fill(gui, color)
		item.BackgroundTransparency = clear
		soften(item, true, shape or CLOUD)
		return item, part
	end
	local sun, sunPart = addGlow("Sun", V2(120, 120), FAR, rgb(255, 246, 196), 0.1)
	local _, sunHeart = addGlow("SunHeart", V2(34, 34), FAR, WHITE, 0, { { 0, 0 }, { 0.48, 0.05 }, { 0.62, 0.55 }, { 1, 1 } })
	-- In the first shot the sun is right behind him when he is high in the air.
	local TOP = LANDS - 0.43
	local below, high = NinjaJump.look(TOP), NinjaJump.get(TOP).Position + V(0, 3, 0)
	local toSun = (high - below).Unit
	local function placeSun(isHigh: boolean)
		local share = if isHigh then 0.62 else 1
		sunPart.Size, sunHeart.Size = V(120 * share, 120 * share, 0.2), V(34 * share, 34 * share, 0.2)
		s:move(sunPart, if isHigh then CFrame.lookAt(below + toSun * 82, below) else C(24, 44, 92))
		s:move(sunHeart, if isHigh then CFrame.lookAt(below + toSun * 81, below) else C(23.5, 43, 90))
	end
	placeSun(false)
	local pool = addGlow("Pool", V2(44, 44), C(0, GROUND + 0.02, 0) * A(PI / 2, 0, 0), HOT, 1)

	-- Far away the ground disappears in the haze.
	local _, distance = s:picture(V2(316, 316), C(0, GROUND + 0.05, 0) * A(PI / 2, 0, 0), 2)
	soften(fill(distance, HAZE), true, { { 0, 1 }, { 0.16, 1 }, { 0.36, 0.55 }, { 0.6, 0.1 }, { 1, 0 } })
	for index, bank in { { 29, 170, 18, 0.72 }, { 50, 230, 28, 0.6 } } do
		if not isLow or index == 2 then
			local _, gui = s:picture(V2(bank[2], bank[3]), C(0, GROUND + bank[3] / 2, bank[1]), 4)
			local item = fill(gui, rgb(246, 252, 214))
			item.BackgroundTransparency = bank[4]
			soften(item, false, BANK)
		end
	end

	-- Sunbeams. They are made of strips, so their sides are soft too.
	local strips: { { Item: Frame, Beam: number, Power: number } } = {}
	for index, place in if isLow then { V(6, 16, 11) } else { V(15, 17, 12), V(5, 18, 9.5), V(-5, 18, 14), V(-14, 17, 11) } do
		local _, gui = s:picture(V2(4 + index, 50), C(place) * A(0, 0, -0.4), 5)
		local count = if isLow then 5 else 9
		for strip = 1, count do
			local item = fill(gui, GOLD)
			item.Size, item.Position = UDim2.fromScale(1 / count, 1), UDim2.fromScale((strip - 1) / count, 0)
			soften(item, false, { { 0, 0.2 }, { 0.6, 0.6 }, { 1, 1 } })
			table.insert(strips, { Item = item, Beam = index, Power = math.sin((strip - 0.5) / count * PI) ^ 1.5 })
		end
	end

	-- Low graphics has no lights, so the sun of the world is warm too.
	local holder = s:part(V(0.2, 0.2, 0.2), CFrame.lookAt(V(-7, 9, -9), V(0, 3, 0)), GOLD)
	holder.Transparency = 1
	local sunny = Instance.new("SpotLight")
	sunny.Color, sunny.Range, sunny.Angle, sunny.Brightness = GOLD, 26, 50, 0.9
	sunny.Parent = holder

	----------------------------------------------------------------------
	-- Roots. They slide out of the ground along their curve, thin end first. Each root is a few strands
	-- that wind around each other, with a vein of light in between.
	----------------------------------------------------------------------
	type Vein = { Part: BasePart, Far: number, Power: number }
	local veins: { Vein } = {}
	local function light(T: number)
		local front = (T - PULSE) * SPEED
		for _, vein in veins do
			local since = front - vein.Far
			local power = if since > 0 then math.min(1.1 * math.exp(since * -0.12) + 0.6, 1.2) else 0
			if math.abs(power - vein.Power) > 0.012 then
				vein.Power = power
				vein.Part.Color = if power < 0.75 then DIM:Lerp(EMERALD, power / 0.75) else EMERALD:Lerp(HOT, (power - 0.75) / 0.45)
			end
		end
	end

	type Strand = { Parts: { [number]: BasePart }, Turn: number, Out: { number } }
	type Root = { Curve: Curve, Count: number, Twist: number, Strands: { Strand }, Starts: number, Shown: number }
	local roots: { Root } = {}
	local GROW, TWIST = 0.95, 0.3 -- seconds, and radians in a stud
	local function addRoot(points: { Vector3 }, thick: number, starts: number, strands: number, hasVein: boolean): Curve
		local curve = trace(points)
		local count = math.ceil(curve.Long / (if isLow then 1.5 else 0.8))
		strands = if isLow then 1 else strands
		local twist = TWIST * curve.Long / count
		local front = -PI / 2 - twist * count * 0.45 -- so the vein faces the camera halfway up
		local function getWide(index: number): number
			return thick * (1 - 0.82 * (index / count) ^ 1.2)
		end
		local function addStrand(turn: number, out: number, create: (index: number) -> BasePart?)
			local parts, outs = {}, {}
			for index = 0, count do
				outs[index + 1] = getWide(index) * out
				if index < count then
					parts[index + 1] = create(index)
				end
			end
			return { Parts = parts, Turn = turn, Out = outs }
		end
		local long = curve.Long / count
		local made: { Strand } = {}
		local out, across = 0, 1
		if strands == 2 then
			out, across = 0.24, 0.74
		elseif strands == 3 then
			out, across = 0.3, 0.66
		end
		for strand = 1, strands do
			local color, own = pick(BARK), random:NextNumber(0.88, 1.08)
			table.insert(made, addStrand(front + (strand - 0.5) / strands * 2 * PI, out, function(index)
				local wide = getWide(index + 0.5) * across * own
				return wood(V(long * 1.16, wide, wide), color, CYLINDER)
			end))
		end
		if hasVein then
			local deep = if strands == 1 then 0.48 elseif strands == 2 then 0.3 else 0.36
			table.insert(made, addStrand(front, deep, function(index)
				if index > count * 0.85 then
					return nil
				end
				local wide = 0.035 + getWide(index) * 0.055
				local part = s:part(V(long * 1.1, wide, wide), FAR, DIM, nil, CYLINDER)
				table.insert(veins, { Part = part, Far = follow(curve, index / count).Magnitude, Power = 0 })
				return part
			end))
		end
		table.insert(roots, { Curve = curve, Count = count, Twist = twist, Strands = made, Starts = starts, Shown = -1 })
		return curve
	end

	-- What grows once the pulse gets there: leaves on the roots, and flowers in the grass.
	type Sprout = { Mesh: SpecialMesh, Full: Vector3, At: number, Shown: number }
	local sprouts: { Sprout } = {}
	local function sprout(clump: BasePart, place: Vector3, wait: number)
		local shape = clump:FindFirstChildWhichIsA("SpecialMesh") :: SpecialMesh
		table.insert(sprouts, { Mesh = shape, Full = shape.Scale, At = PULSE + place.Magnitude / SPEED + wait, Shown = -1 })
	end
	local function addLeaves(curve: Curve, share: number, size: number)
		local place, along = follow(curve, share), follow(curve, share + 0.03) - follow(curve, share - 0.03)
		local at = lay(place, along, V(place.X, place.Y - 4, 0)) * C(0, size * 0.2, size * -0.1) * A(random:NextNumber(-0.4, 0.4), random:NextNumber(-0.3, 0.3), random:NextNumber(-0.2, 0.2))
		sprout(mesh("Leaves", V(1.9, 0.85, 1.3) * size, at, pick(GREENS)), place, 0.65)
	end
	for _, side in { -1, 1 } do
		local late = PULSE + (if side > 0 then 0.1 else 0)
		-- Two arches beside him that dive back into the ground, a tall one behind them, and a low one in front
		local near = addRoot({ V(side * 2.9, GROUND, 2.6), V(side * 4.2, 2.5, 3), V(side * 6.6, 3.4, 3.4), V(side * 9, 1.8, 3.8), V(side * 10, -1, 4) }, 1.1, late, 3, true)
		local tall = addRoot({ V(side * 5.6, GROUND, 6), V(side * 6.4, 4.4, 6.4), V(side * 9, 7.6, 6.8), V(side * 12.4, 7, 7), V(side * 14, 4.6, 7) }, 1.5, late + 0.12, 3, true)
		addLeaves(near, 0.42, 1.2)
		addLeaves(tall, 0.5, 1.9)
		addLeaves(tall, 0.76, 1.6)
		if not isLow then
			addRoot({ V(side * 4.6, GROUND, -4.4), V(side * 5.8, 1.5, -4.6), V(side * 7.6, 1.7, -4.9), V(side * 9.4, -0.6, -5.2) }, 0.95, late + 0.05, 2, true)
			addRoot({ V(side * 3.6, GROUND, 4.4), V(side * 3.6, 2.6, 4.9), V(side * 4.8, 4.6, 5), V(side * 6, 4.6, 5), V(side * 6.2, 3.6, 4.8) }, 0.6, late + 0.2, 2, false)
			addLeaves(near, 0.62, 0.9)
			addLeaves(tall, 0.3, 1.2)
			addLeaves(tall, 0.95, 1.3)
		end
	end
	local PETALS = { rgb(255, 170, 196), rgb(255, 224, 96), rgb(255, 250, 240), rgb(196, 160, 255) }
	for index = 1, if isLow then 8 else 34 do
		local turn = index * 2.4
		local spot = around(turn, 2.6 + 9.5 * math.sqrt(index / 34), GROUND)
		if math.abs(spot.X) > 1.7 or spot.Z > 2 then
			local high = random:NextNumber(0.35, 0.8)
			local stem = s:part(V(0.09, high, 0.09), C(spot + V(0, high / 2, 0)), rgb(84, 150, 58), "Flat")
			local color, size = PETALS[index % #PETALS + 1], random:NextNumber(0.24, 0.36)
			local tilt = C(spot + V(0, high, 0)) * A(random:NextNumber(-0.9, -0.4), random:NextNumber(-0.5, 0.5), 0)
			local heart = s:part(V(size, size * 0.5, size), tilt, rgb(255, 196, 60), "Flat")
			local parts = { stem, heart }
			for petal = 1, 5 do
				local way = petal / 5 * 2 * PI
				table.insert(parts, s:part(V(size * 0.95, size * 0.28, size * 1.3), tilt * A(0, way, 0) * C(0, -0.02, size * 0.85), color, "Flat"))
			end
			for number, part in parts do
				local shape = Instance.new("SpecialMesh")
				shape.MeshType = if number == 1 then Enum.MeshType.Brick else Enum.MeshType.Sphere
				shape.Parent = part
				sprout(part, spot, if number == 1 then 0 else 0.12)
			end
		end
	end

	local function growRoots(T: number, parts: { BasePart }, places: { CFrame })
		for _, root in roots do
			local grown = 1 - (1 - math.clamp((T - root.Starts) / GROW, 0, 1)) ^ 2.4
			if grown == root.Shown then
				continue
			end
			root.Shown = grown
			local line: { Vector3 }, count = {}, root.Count + 1
			for index = 1, count do
				line[index] = follow(root.Curve, grown - 1 + (index - 1) / root.Count) - V(0, if grown == 0 then 3 else 0, 0)
			end
			local sides: { Vector3 }, ups: { Vector3 } = {}, {}
			for index = 1, count do
				local along = (line[math.min(index + 1, count)] - line[math.max(index - 1, 1)]).Unit
				sides[index] = along:Cross(ACROSS).Unit
				ups[index] = sides[index]:Cross(along)
			end
			for _, strand in root.Strands do
				local last = line[1]
				for index = 1, count do
					local turn = strand.Turn + index * root.Twist
					local place = line[index] + (sides[index] * math.cos(turn) + ups[index] * math.sin(turn)) * strand.Out[index]
					local part = strand.Parts[index - 1]
					if part then
						table.insert(parts, part)
						table.insert(places, lay(last, place - last, ACROSS))
					end
					last = place
				end
			end
		end
		for _, item in sprouts do
			local share = ramp(T, item.At, item.At + 0.5)
			if share ~= item.Shown then
				item.Shown = share
				item.Mesh.Scale = item.Full * (share + math.sin(share * PI) * 0.25)
			end
		end
	end

	----------------------------------------------------------------------
	-- The guardian. Each piece belongs to its body, its head or one of its arms.
	----------------------------------------------------------------------
	local HOME, SCALE = C(0, 0, 36), 0.86
	type Bit = { Part: BasePart, Group: string, At: CFrame }
	local bits: { Bit } = {}
	local function addBit(group: string, part: BasePart, at: CFrame): BasePart
		local shape = part:FindFirstChildWhichIsA("SpecialMesh")
		if shape then
			shape.Scale *= SCALE
		end
		part.Size *= SCALE
		table.insert(bits, { Part = part, Group = group, At = at.Rotation + at.Position * SCALE })
		return part
	end
	local function timber(size: Vector3, shape: Enum.PartType?): BasePart
		return wood(size, OLD_BARK[random:NextInteger(1, #OLD_BARK)], shape)
	end
	local function addLimb(group: string, points: { Vector3 }, thick: number, thin: number)
		local curve = trace(points)
		local count = math.max(math.ceil(curve.Long / (if isLow then 4.2 else 2.4)), 2)
		for index = 0, count - 1 do
			local wide = mix(thick, thin, (index + 0.5) / count)
			local from, to = follow(curve, index / count), follow(curve, (index + 1) / count)
			addBit(group, timber(V((to - from).Magnitude * 1.3, wide, wide), CYLINDER), lay(from, to - from, ACROSS))
		end
	end
	-- Its body is twisted together from thick roots.
	local strands = if isLow then 3 else 6
	for index = 1, strands do
		local points = {}
		for step, ring in { { 9, -4 }, { 5, 1 }, { 2.7, 7 }, { 3.6, 12 }, { 4.6, 16 }, { 1.6, 19.5 } } do
			local turn = index / strands * 2 * PI + step * 0.42
			points[step] = V(math.cos(turn) * ring[1], ring[2], math.sin(turn) * ring[1] * 0.7)
		end
		addLimb("Body", points, if isLow then 4.6 else 3.4, 2.2)
	end
	for _, side in { -1, 1 } do
		local arm = if side < 0 then "Right" else "Left"
		addBit("Body", timber(V(6.4, 6.4, 6.4), Enum.PartType.Ball), C(side * 6, 16, 0))
		addBit("Body", mesh("Leaves", V(8, 4.4, 7), FAR, pick(GREENS)), C(side * 6.4, 18.6, 0) * A(0, side, 0))
		addLimb(arm, { V(side * 6, 16, 0), V(side * 12, 13, -2), V(side * 17.5, 14.5, -5), V(side * 20.5, 20, -7), V(side * 20, 25, -8) }, 3.2, 1.9)
		-- Its hands are branches.
		for _, finger in { { 13, 29.5, 1.1 }, { 16.5, 32, 1.2 }, { 21, 32.5, 1.2 }, { 25.5, 29.5, 1.1 } } do
			local x, y = side * finger[1], finger[2]
			addLimb(arm, { V(side * 20, 24.5, -8), V(mix(side * 20, x, 0.7), mix(24.5, y, 0.45), -8.6), V(x, y, -9.4) }, finger[3], 0.35)
		end
		if not isLow then
			addBit(arm, mesh("Leaves", V(5, 3.4, 4.6), FAR, pick(GREENS)), C(side * 21, 24.5, -7.6))
			addLimb(arm, { V(side * 12, 13, -2), V(side * 12.4, 9.6, -2.6), V(side * 11.4, 6.4, -2.6) }, 0.8, 0.2)
			addLimb(arm, { V(side * 16, 13.8, -4), V(side * 17, 10.4, -4.4), V(side * 16.2, 8, -4.4) }, 0.7, 0.2)
		end
		-- Antlers
		addLimb("Head", { V(side * 1.7, 24.4, -1.6), V(side * 4.4, 26.6, -1.6), V(side * 5, 30, -2), V(side * 8, 32.6, -2) }, 1.2, 0.4)
		addLimb("Head", { V(side * 4.2, 26.4, -1.6), V(side * 7.4, 27, -1.8), V(side * 9.4, 29, -2) }, 0.8, 0.25)
		addLimb("Head", { V(side * 5, 29.8, -2), V(side * 3.6, 31.8, -2), V(side * 3.8, 34, -2) }, 0.7, 0.25)
	end
	-- A carved mask, with a beard of roots
	local FACE = C(0, 22, -3)
	addBit("Head", timber(V(5, 5.6, 3.8)), FACE)
	addBit("Head", timber(V(2.8, 2.8, 2.4)), FACE * C(0, -2.8, -0.5) * A(0, 0, PI / 4))
	addBit("Head", timber(V(0.9, 3.6, 1)), FACE * C(0, -0.2, -2.2))
	addBit("Head", timber(V(1.3, 2.8, 1)), FACE * C(0, 2.7, -1.7) * A(0, 0, PI / 4))
	local eyes: { BasePart } = {}
	for _, side in { -1, 1 } do
		addBit("Head", timber(V(3.2, 1.1, 1.2)), FACE * C(side * 1.6, 1.3, -2) * A(0, 0, side * 0.34))
		addBit("Head", timber(V(1.4, 3.6, 1)), FACE * C(side * 2, -1.5, -1.8) * A(0, 0, side * -0.24))
		table.insert(eyes, addBit("Head", s:part(V(1.7, 0.55, 0.4), FAR, DIM), FACE * C(side * 1.35, 0.42, -2.05) * A(0, 0, side * 0.3)))
	end
	for index = -2, 2 do
		if not isLow or index % 2 == 0 then
			addLimb("Head", { V(index * 0.8, 19.4, -4.4), V(index * 1.1, 17, -5), V(index * 0.9, 14.6 + math.abs(index), -4.8) }, 0.8, 0.2)
		end
	end

	local function moveGuardian(T: number, parts: { BasePart }, places: { CFrame })
		if T < RISES then
			return -- still out of sight
		end
		-- It comes up a little too high, and sinks down when his hands go to his waist.
		local up = 1 - (1 - math.min((T - RISES) / 1.35, 1)) ^ 3
		local breath = if isCalm then 0 else math.sin(T * 1.3) * 0.12
		local settled = ramp(T, TIME, TIME + 1.2)
		local high = mix(-42, 1.1, up) - 1.1 * settled + breath
		local spread = 0.5 * (1 - ramp(T, RISES + 0.5, RISES + 1.5)) + 0.07 * settled
		local body = HOME * C(0, high, 0)
		local function hinge(side: number): CFrame
			local shoulder = V(side * 6, 16, 0) * SCALE
			return body * C(shoulder) * A(0, 0, side * -spread) * C(-shoulder)
		end
		local neck = V(0, 19, -1) * SCALE
		local nod = 0.3 * (1 - ramp(T, RISES + 0.7, RISES + 1.5)) + 0.1 * settled
		local groups = {
			Body = body,
			Right = hinge(-1),
			Left = hinge(1),
			Head = body * C(neck) * A(-nod, 0, 0) * C(-neck),
		}
		for _, bit in bits do
			table.insert(parts, bit.Part)
			table.insert(places, groups[bit.Group] * bit.At)
		end
	end

	----------------------------------------------------------------------
	-- Leaves and stones in the air
	----------------------------------------------------------------------
	type Leaf = { Part: BasePart, Turn: number, Far: number, High: number, Late: number, Spin: Vector3 }
	local leaves: { Leaf } = {}
	local LEAF = { rgb(104, 176, 62), rgb(78, 148, 58), rgb(156, 200, 78), rgb(240, 190, 84) }
	for index = 1, if isLow then 14 else 48 do
		local size, color = random:NextNumber(0.42, 0.72), LEAF[random:NextInteger(1, #LEAF)]
		local part = borrow("SkyModels", "Petal") -- just the right shape
		if part then
			part.Size = V(0.46, 1, 0.1) * size
			part.Color, part.Material = color, Enum.Material.SmoothPlastic
		else
			part = s:part(V(0.5, 1, 0.1) * size, FAR, color, "Flat")
			local round = Instance.new("SpecialMesh")
			round.MeshType = Enum.MeshType.Sphere
			round.Parent = part
		end
		leaves[index] = {
			Part = part :: BasePart,
			Turn = random:NextNumber(0, 2 * PI),
			Far = random:NextNumber(3.4, 13),
			High = random:NextNumber(1.2, 11),
			Late = if index <= 16 then random:NextNumber(-3, 0) else random:NextNumber(0, 0.4) + LANDS,
			Spin = V(random:NextNumber(-2, 2), random:NextNumber(-2, 2), random:NextNumber(-2, 2)),
		}
	end
	local function moveLeaves(T: number, parts: { BasePart }, places: { CFrame })
		-- His landing blows them away. They swirl with the pulse, and then slow down.
		local rush = if isCalm then 0 else ramp(T, PULSE - 0.2, PULSE + 2.75)
		local swirl = 0.14 * T + 2.6 * rush
		local spin = 0.6 * T + 4 * rush
		local eye: Vector3 = s.Camera.Position
		local landed = if isCalm then -1 else T - LANDS
		local gust = if landed > 0 then (1 - math.exp(landed * -6)) * math.exp(landed * -0.8) else 0
		for _, leaf in leaves do
			local up = 1 - math.exp(-math.max(T - leaf.Late, 0) * 0.42)
			local turn = leaf.Turn + swirl * 7 / (leaf.Far + 3)
			local high = GROUND + 0.06 + up * leaf.High + math.sin(T * 1.4 + leaf.Turn * 3) * 0.2 * math.min(up * 4, 1)
			local place = around(turn, leaf.Far + gust * 7, high + gust * 3)
			-- Over his head, not between him and the camera
			place += V(0, 5 * math.min(up * 1.6, 1) * ramp(-place.Z, 0.5, 4) * math.exp(-(place.X / 2.4) ^ 2), 0)
			local away = place - eye
			if away.Magnitude < NEAR then
				place = eye + away.Unit * NEAR
			end
			table.insert(parts, leaf.Part)
			table.insert(places, C(place) * A(leaf.Spin.X * spin * up, leaf.Turn + leaf.Spin.Y * spin * up, leaf.Spin.Z * spin * up) * A(PI / 2, 0, 0))
		end
	end
	type Stone = { Part: BasePart, From: Vector3, Way: Vector3, At: number }
	local stones: { Stone } = {}
	for index = 1, if isLow or isCalm then 0 else 22 do
		local root = roots[(index - 1) % #roots + 1]
		local part = s:part(V(0.42, 0.32, 0.36) * random:NextNumber(0.5, 1.2), FAR, rgb(110, 84, 58), "Flat")
		part.Material = Enum.Material.Slate
		stones[index] = { Part = part, From = root.Curve.Places[1], Way = V(random:NextNumber(-4, 4), random:NextNumber(6, 11), random:NextNumber(-2, 4)), At = root.Starts + random:NextNumber(0.02, 0.2) }
	end
	-- Bits of bark and leaves fly off the trees that he kicks. The landing breaks the ground: stones fly up,
	-- cracks run away from his fist, and pieces of it stay tipped over. None of it hides him.
	local function addStone(size: Vector3, color: Color3, from: Vector3, way: Vector3, time: number)
		stones[#stones + 1] = { Part = s:part(size, FAR, color, "Flat"), From = from, Way = way, At = time }
	end
	for index = 2, if isCalm then 0 else #TOUCHES - 1 do
		local touch = TOUCHES[index]
		local out = A(0, 0, touch.Roll).UpVector -- away from the trunk
		for number = 1, if isLow then 4 else 11 do
			local isLeaf, size = number % 3 == 0, random:NextNumber(0.22, 0.5)
			local way = out * random:NextNumber(4, 11) + V(0, random:NextNumber(-2, 7), random:NextNumber(-7, 3))
			addStone(V(size, size * (if isLeaf then 0.1 else 0.45), size * 1.6), pick(if isLeaf then GREENS else BARK), touch.Place, way, touch.At)
		end
	end
	local flying = if isCalm then 0 elseif isLow then 6 else 20
	for index = 1, flying do
		local turn = ((index - 0.5) / flying - 0.5) * 1.2 * PI -- to his sides and behind him
		local size = random:NextNumber(0.16, 0.42)
		addStone(V(size, size * 0.7, size * 1.2), if index % 3 == 0 then rgb(110, 84, 58) else rgb(150, 146, 128), around(turn, random:NextNumber(1.7, 2.7), 0), around(turn, random:NextNumber(3, 9), random:NextNumber(7, 15)), LANDS + random:NextNumber(0, 0.07))
	end
	local broken: { { Part: BasePart, Up: CFrame, Down: CFrame, Wait: number, Long: number } } = {}
	for index = 1, 10 do
		-- Everywhere but in front of him
		local turn = (index - 5.5) / 10 * 1.44 * PI + random:NextNumber(-0.12, 0.12)
		local part = s:part(V(random:NextNumber(1.1, 1.7), 0.6, random:NextNumber(0.8, 1.2)), FAR, if index % 2 == 0 then rgb(128, 98, 66) else rgb(112, 86, 60), "Flat")
		local at = C(FIST * 0.4 + around(turn, random:NextNumber(2.9, 3.6), GROUND)) * A(0, turn, 0)
		local tip = A(random:NextNumber(-0.75, -0.45), 0, random:NextNumber(-0.15, 0.15))
		broken[index] = { Part = part, Up = at * C(0, 0.02, 0) * tip, Down = at * C(0, -1.4, 0), Wait = random:NextNumber(0, 0.05), Long = 0.16 }
	end
	for index = 1, if isLow then 5 else 9 do
		local turn, from = index / (if isLow then 5 else 9) * 2 * PI + random:NextNumber(-0.2, 0.2), FIST
		for step = 1, 3 do
			local to = from + around(turn + random:NextNumber(-0.36, 0.36), random:NextNumber(0.9, 1.7), 0)
			local part = s:part(V(0.8 * 0.55 ^ step, 0.02, (to - from).Magnitude + 0.12), FAR, rgb(76, 58, 38), "Flat")
			local at = CFrame.lookAt(from:Lerp(to, 0.5), to) + V(0, 0.02 + step * 0.003, 0)
			table.insert(broken, { Part = part, Up = at, Down = at - V(0, 0.1, 0), Wait = step * 0.03 - 0.03, Long = 0.02 })
			from = to
		end
	end
	local brokenShown = -1

	local function moveStones(T: number, parts: { BasePart }, places: { CFrame })
		if T ~= brokenShown and (T < LANDS + 0.4 or brokenShown < LANDS + 0.4) then
			brokenShown = T
			for _, piece in broken do
				local share = if isCalm and T >= LANDS then 1 else math.clamp((T - LANDS - piece.Wait) / piece.Long, 0, 1)
				table.insert(parts, piece.Part)
				table.insert(places, if share == 0 then FAR else piece.Down:Lerp(piece.Up, share + math.sin(share * PI) * 0.35))
			end
		end
		for _, stone in stones do
			local up, from = stone.Way.Y, math.max(stone.From.Y, 0)
			local since = math.clamp(T - stone.At, 0, (up + math.sqrt(up * up + 52 * from)) / 26) -- until it is on the ground
			table.insert(parts, stone.Part)
			table.insert(places, if since <= 0 then FAR else C(stone.From + stone.Way * since - V(0, 13 * since * since, 0)) * A(since * 6, since * 4, 0))
		end
	end

	local function addDust(at: Vector3, area: Vector3, size: number, life: number, clear: number, speed: number): ParticleEmitter
		local dust = s:sparks(at, { Texture = "smoke_main.dds", A = rgb(236, 226, 184), B = rgb(206, 214, 156), Size = size, Life = life, Speed = speed, Area = area, Pull = V(0, 0.6, 0), Light = 0 })
		dust.Size = NumberSequence.new(size * 0.4, size * 1.5)
		dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, clear), NumberSequenceKeypoint.new(1, 1) })
		dust.LightInfluence = 0.4
		dust.Drag = 3
		return dust
	end
	local dust = addDust(V(0, GROUND, 1), V(17, 0.2, 9), 2.6, 1.8, 0.7, 4)
	local deepDust = addDust(V(0, 1, 33), V(26, 1, 8), 8, 2.4, 0.6, 4)
	-- The landing blows dust to the sides and behind him, so it never covers him.
	local landing: { [ParticleEmitter]: number } = { [addDust(V(0, 0.6, 4), V(9, 0.3, 3), 3, 2, 0.75, 3)] = 7 }
	for _, side in { Enum.NormalId.Left, Enum.NormalId.Right, Enum.NormalId.Back } do
		local gust = addDust(V(FIST.X * 0.4, 0.5, 0.6), V(2.5, 0.4, 2), 1.9, 1, 0.5, 20)
		gust.EmissionDirection, gust.SpreadAngle = side, V2(24, 24)
		landing[gust] = 10
	end
	local kicks: { ParticleEmitter } = {}
	for index = 2, #TOUCHES - 1 do
		local touch = TOUCHES[index]
		kicks[index] = s:sparks(touch.Place, { Texture = "smoke_main.dds", A = rgb(214, 190, 140), B = rgb(170, 150, 110), Size = 1.6, Life = 0.55, Speed = 12, Spread = 60, Light = 0 })
		kicks[index].EmissionDirection = if touch.Roll > 0 then Enum.NormalId.Left else Enum.NormalId.Right
	end
	local pollen = s:sparks(V(0, 4, 3), { A = rgb(255, 250, 200), B = GOLD, Size = 0.16, Life = 3.6, Speed = 0.8, Rate = 22, Area = V(22, 8, 14), Pull = V(0, 0.3, 0) })
	pollen.Name = "Pollen"
	local burst = s:sparks(V(0, 0.4, 0), { A = HOT, B = EMERALD, Size = 0.42, Life = 1.1, Speed = 17 })
	local wave = s:ring(if isLow then 20 else 34, 0.5, 0.12, HOT)
	local gustRing = s:ring(if isLow then 16 else 28, 0.22, 0.08, rgb(255, 252, 226))

	-- A streak behind him while he is in the air
	local carrier = s:part(V(0.2, 0.2, 0.2), FAR, WHITE)
	carrier.Transparency = 1
	local ends = {}
	for index, high in { 1.3, -1.6 } do
		local attachment = Instance.new("Attachment")
		attachment.Position = V(0, high, 0)
		attachment.Parent = carrier
		ends[index] = attachment
	end
	local streak = Instance.new("Trail")
	streak.Attachment0, streak.Attachment1 = ends[1], ends[2]
	streak.Color = ColorSequence.new(rgb(255, 255, 235), rgb(168, 226, 120))
	streak.Transparency = NumberSequence.new(0.45, 1)
	streak.WidthScale = NumberSequence.new(1, 0.2)
	streak.Lifetime, streak.LightEmission, streak.LightInfluence, streak.FaceCamera = 0.2, 0.3, 0, true
	streak.Enabled = false
	streak.Parent = carrier

	----------------------------------------------------------------------
	-- What happens when
	----------------------------------------------------------------------
	local seen = 0 -- T of the last frame
	local function at(time: number, cue: string, shake: number?, emitters: { [ParticleEmitter]: number }?)
		s:cue(time, cue)
		s:at(time, function()
			-- Skipping runs everything that was still to come.
			if time - seen < 0.3 then
				for emitter, count in if isLow then {} else emitters or {} do
					emitter:Emit(count)
				end
				s:boom(shake or 0, 0)
			end
		end)
	end
	at(0.05, "Stir")
	if not isCalm then
		at(LEAPS, "Leap")
		for index = 2, #TOUCHES - 1 do
			at(TOUCHES[index].At, "Kick", 0.35, { [kicks[index]] = 14 })
			at(TOUCHES[index].Go, "Spin")
		end
	end
	at(LANDS, "Land", 0.6, landing)
	at(PULSE, "Pulse", 0.2, { [burst] = 26, [dust] = 14 })
	at(RISES + 0.15, "Guardian", 0.12, { [deepDust] = 16 })

	----------------------------------------------------------------------
	-- The hero. This scene moves him itself, so Client/HeroIdle has to let go of him.
	----------------------------------------------------------------------
	local hero: Model? = s.Hero
	local pieces: HeroIdles.Pieces = {}
	if hero then
		for _, item in hero:GetDescendants() do
			if item:IsA("BasePart") and item:HasTag("HeroLimb") then
				HeroIdles.addPiece(pieces, item)
				item:RemoveTag("HeroLimb")
			end
		end
		usePlainPicture(hero)
	end
	for part: BasePart, look: RevealStage.Look in s.Looks do
		part.Material, part.Color = look.Material, look.Color
	end
	local ink = Instance.new("Highlight") -- makes him black, whatever he is made of
	ink.Name = "Ink"
	ink.FillColor, ink.OutlineColor = rgb(3, 7, 6), rgb(255, 238, 176)
	ink.DepthMode = Enum.HighlightDepthMode.Occluded
	ink.Parent = hero
	-- A shadow with the sun on its edges, or how he really looks. He hides until he leaps, but never
	-- completely: Roblox only starts to load his pictures once it draws him.
	local function shadeHero(isShadow: boolean, isHidden: boolean)
		ink.Enabled = isShadow and not isHidden
		ink.FillTransparency, ink.OutlineTransparency = 0.22, 0.35
		for part: BasePart in s.Looks do
			part.LocalTransparencyModifier = if isHidden then 0.98 else 0
		end
	end

	local function poseHero(t: number, r: number?)
		local body = hero and hero.PrimaryPart
		if not hero or not body or not next(pieces) then
			return
		end
		local at, limbs = NinjaJump.get(if not isCalm then t elseif t < PULSE then NinjaJump.Looks + 0.4 else TIME)
		if t < LEAPS and not isCalm then
			at = C(HIDES)
		end
		if r then
			local share = ramp(r, 0, 0.95)
			at = at:Lerp(CFrame.identity, share)
			limbs = HeroIdles.mix(limbs, HeroIdles.getPlaces(ID, if isCalm then 0 else r), share)
		end
		local placed: Places = {}
		for name, limb in limbs do
			placed[name] = at * limb
		end
		local parts: { BasePart }, places: { CFrame } = {}, {}
		HeroIdles.addLimbs(hero, body, pieces, placed, parts, places)
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)

		s:move(carrier, at + V(0, 3, 0))
		streak.Enabled = not isLow and not isCalm and t > LEAPS + 0.04 and t < LANDS
		s:move(shade, C(at.X, 0.04, at.Z) * A(PI / 2, 0, 0))
		dark.BackgroundTransparency = if t < (if isCalm then LANDS else LEAPS) then 1 else math.clamp(at.Y / 14, 0, 1)
	end

	local last = getLast(0, isCalm)
	local speed = (getLast(0.02, isCalm) - last) / 0.02
	-- Low on the ground: it is there before him. Then it creeps closer until he looks up.
	local keys: { Key } = {
		{ At = CUTS, From = V(1.5, 1.6, -9.2), To = V(0.6, 3.3, 0.4), View = 54 },
		{ At = LANDS, From = V(1.4, 1.6, -9), To = V(0.5, 1.9, 0.3), View = 54 },
		{ At = LANDS + 0.35, From = V(1.3, 1.5, -8.2), To = V(0.45, 1.8, 0.3), View = 50 },
		{ At = NinjaJump.Looks + 0.3, From = V(1, 1.3, -6.8), To = V(0.4, 2, 0.3), View = 46 },
		{ At = PULSE, From = V(0.6, 1.5, -7.8), To = V(0, 3.1, 0), View = 48 },
		{ At = TIME, From = last, To = V(0, SHOT.At, 0), View = 50 },
	}
	local stills: { Key } = {
		{ At = 0, From = V(3, 1.4, -17), To = V(1, 6, 8), View = 58 },
		{ At = LANDS, From = V(1.9, 0.9, -8), To = V(0, 1.9, 0), View = 48 },
		{ At = PULSE, From = last, To = V(0, SHOT.At, 0), View = 50 },
	}

	local isHigh = false
	return function(t, r)
		local T = t + (r or 0)
		seen = T
		if isHigh ~= (t < CUTS and not isCalm) then
			isHigh = not isHigh
			placeSun(isHigh)
		end
		local parts: { BasePart }, places: { CFrame } = {}, {}
		growRoots(T, parts, places)
		moveGuardian(T, parts, places)
		moveLeaves(T, parts, places)
		moveStones(T, parts, places)
		s:moveAll(parts, places)
		light(T)

		local ringAt = T - PULSE
		wave(if ringAt > 0 and ringAt < 1 then C(0, GROUND + 0.15, 0) else FAR, math.max(ringAt, 0.02) * SPEED, math.clamp(ringAt * 1.1, 0.1, 1))
		local gustAt = T - LANDS
		gustRing(if gustAt > 0 and gustAt < 0.4 and not isCalm then C(FIST * 0.5 + V(0, 0.2, 0)) else FAR, 1 + 5.4 * (1 - math.exp(math.max(gustAt, 0) * -7)), math.clamp(0.6 + gustAt * 1.15, 0, 1))

		local pulse = if ringAt > 0 then math.exp(ringAt * -2.4) else 0
		s:setLight({
			ClockTime = 14.6,
			GeographicLatitude = 23.5,
			Brightness = 3,
			ExposureCompensation = 0.3,
			Ambient = rgb(140, 146, 124),
			OutdoorAmbient = rgb(140, 146, 124),
			ColorShift_Top = rgb(56, 42, 12),
			EnvironmentDiffuseScale = 0.2,
			EnvironmentSpecularScale = 0.2,
		})
		if isCalm then
			shadeHero(false, t < LANDS)
		else
			shadeHero(t < CUTS, t < LEAPS)
		end
		poseHero(t, r)
		pool.BackgroundTransparency = 1 - 0.5 * pulse
		sun.BackgroundTransparency = 0.12 + math.sin(T * 1.7) * 0.05
		for _, strip in strips do
			strip.Item.BackgroundTransparency = 1 - strip.Power * (0.42 - math.sin(T * 0.9 + strip.Beam * 2) * 0.08) * (if isHigh then 0.5 else 1)
		end
		local lit = rgb(40, 56, 28):Lerp(rgb(214, 255, 150), ramp(T, RISES + 0.75, RISES + 1.1))
		for _, eye in eyes do
			eye.Color = lit
		end

		if not r then
			if T > RISES and T < RISES + 1.1 then
				s.Shake = math.max(s.Shake, 0.05)
			end
			if isCalm then
				local still = stills[if t >= PULSE then 3 elseif t >= LANDS then 2 else 1]
				s:look(still.From, still.To, still.View)
			else
				local from: Vector3, to: Vector3, view: number
				if t < CUTS then
					from, to, view = NinjaJump.look(t)
				else
					from, to, view = glide(keys, t, speed)
				end
				-- The landing throws the whole camera down. It swings back, and trembles for half a second.
				local since = t - LANDS
				if since > 0 then
					local kick, power = math.exp(since * -5.5) * math.cos(since * 24), math.exp(since * -4.5)
					from += V(kick * 0.25, kick * -0.35, 0)
					to += V(math.sin(since * 63) * 0.35 * power, kick * 0.8 + math.cos(since * 77) * 0.25 * power, 0)
					view += math.abs(kick) * 7
					s.Shake = math.max(s.Shake, 0.42 * (1 - since / 0.6))
				end
				s:look(from, to, view)
			end
		end
		-- HeroReveal moves the camera after this at the end, so the sky is one frame behind.
		local eye: CFrame = s.Camera
		local heading = CFrame.lookAt(Vector3.zero, V(eye.LookVector.X, 0, eye.LookVector.Z))
		for _, picture in sky do
			s:move(picture.Part, heading * picture.At)
		end
	end
end

return ForestScene
