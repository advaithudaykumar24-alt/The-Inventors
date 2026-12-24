--!strict
-- The cutscene of the Wood Ninja, the Forest Sovereign: 8.5 seconds in a dark, misty forest. Emerald light
-- cracks the ground, roots grow around the platform and open like doors, and he raises his head. He makes a
-- lot of fast hand signs, a pulse runs through the roots, and a wooden guardian rises behind him.
--
-- RevealScenes explains t and r, and Client/RevealSounds plays something at every cue. He is in view long
-- before the reveal at Time, so there is no flash there: it is the moment he lowers his hands. Both times
-- together are T, for everything that just goes on.
--
-- With reduced motion the camera cuts between three still shots, and the leaves only drift. In low graphics
-- there are fewer roots, trees and leaves, the guardian is simpler, and there are no particles.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HeroIdles = require(Shared:WaitForChild("HeroIdles"))
local Models = require(Shared:WaitForChild("Models"))
local RevealStage = require(script.Parent:WaitForChild("RevealStage"))
local Settings = require(script.Parent:WaitForChild("Settings"))

type Stage = any -- a RevealStage

local V, V2, C, A = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local ramp = RevealStage.ramp
local PI = math.pi
local UP = Vector3.yAxis
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local CYLINDER = Enum.PartType.Cylinder
local LYING = A(0, 0, PI / 2) -- turns the flat side of a cylinder up
local FAR = C(0, -140, 0) -- out of sight

local ID = "RootQueen"

-- The hand signs, in this order. Forward, In and Out are the same as in Shared/HeroIdles, and Roll turns a
-- fist around its own arm. To add a sign, add a line: everything after it waits a little longer.
type Arm = HeroIdles.Arm
type Sign = { Right: Arm, Left: Arm, Twist: number }
local HANG: Arm = { Forward = 3, Out = 9 }
local SIGNS: { Sign } = {
	{ Right = { Forward = 102, In = 46 }, Left = { Forward = 102, In = 46 }, Twist = 0 }, -- together, high
	{ Right = { Forward = 98, In = 62, Roll = 90 }, Left = { Forward = 58, In = 66 }, Twist = 7 }, -- one fist on the other
	{ Right = { Forward = 66, In = 60 }, Left = { Forward = 128, In = 34, Roll = 45 }, Twist = -9 }, -- one hand up
	{ Right = { Forward = 58, In = 60, Roll = 45 }, Left = { Forward = 58, In = 60, Roll = 45 }, Twist = 0 }, -- together, low
	{ Right = { Forward = 92, In = 64, Shoulder = 0.3 }, Left = { Forward = 64, In = 64, Shoulder = 0.3 }, Twist = 8 }, -- crossed
	{ Right = { Forward = 58, In = 66 }, Left = { Forward = 98, In = 62, Roll = 90 }, Twist = -7 },
	{ Right = { Forward = 128, In = 34, Roll = 45 }, Left = { Forward = 66, In = 60 }, Twist = 9 },
	{ Right = { Forward = 84, In = 56, Roll = 90 }, Left = { Forward = 84, In = 56, Roll = 90 }, Twist = 0 },
	{ Right = { Forward = 64, In = 64, Shoulder = 0.3 }, Left = { Forward = 92, In = 64, Shoulder = 0.3 }, Twist = -8 },
	{ Right = { Forward = 112, In = 52, Roll = 45 }, Left = { Forward = 112, In = 52, Roll = 45 }, Twist = 0 },
	{ Right = { Forward = 98, In = 62, Roll = 90 }, Left = { Forward = 58, In = 66 }, Twist = 7 },
	{ Right = { Forward = 72, In = 4, Out = 12 }, Left = { Forward = 72, In = 4, Out = 12 }, Twist = 0 }, -- wide, for the last one
}
local SEAL: Arm = { Forward = 78, In = 47, Shoulder = 0.1 } -- the one that he holds
local BEAT = 0.105 -- seconds for each sign

local OPENS, LIFTS, STARTS = 2.5, 3.25, 3.85 -- roots, head, hand signs
local JOINS = STARTS + #SIGNS * BEAT -- the last sign
local PULSE = JOINS + 0.09 -- light
local RISES = PULSE + 0.05 -- the guardian
local TIME, STAY = PULSE + 1.3, 2 -- seconds until he lowers his hands, and after that
local SPEED = 24 -- studs per second that the pulse travels
local SHOT = { Far = 1.08, From = 1.5, At = 3.3 } -- low, so the guardian towers over him

local GROUND = -0.5 -- he stands on a platform, half a stud higher
local SEED = 7 -- the same forest every time, so nothing ever ends up in front of his face
local NEAR = 3.5 -- studs that leaves stay away from the camera
local EMERALD, DIM, HOT = rgb(40, 200, 136), rgb(6, 36, 30), rgb(190, 255, 224)
local GOLD = rgb(255, 222, 168)
local BARK = { rgb(92, 66, 48), rgb(78, 56, 42), rgb(104, 76, 56) }
local OLD_BARK = { rgb(50, 44, 36), rgb(42, 39, 33), rgb(58, 50, 40) } -- the guardian, darker than the mist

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

local ForestScene = {}

ForestScene.Time = TIME
ForestScene.Stay = STAY
ForestScene.Headline = "FOREST SOVEREIGN"
ForestScene.Shot = SHOT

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

	----------------------------------------------------------------------
	-- The forest
	----------------------------------------------------------------------
	s:sky(rgb(5, 13, 11))
	local floor = s:part(V(318, 1, 318), C(0, GROUND - 0.5, 0), rgb(58, 68, 54), "Flat")
	floor.Material = Enum.Material.Ground
	-- The platform has two steps.
	local TOP, STEP, STEP_HIGH = 4, 4.7, 0.34
	for index, ring in { { STEP, STEP_HIGH, rgb(74, 80, 72) }, { TOP, 0.5, rgb(96, 102, 92) } } do
		local stone = s:part(V(ring[2], ring[1] * 2, ring[1] * 2), C(0, GROUND + ring[2] / 2, 0) * A(0, index, 0) * LYING, ring[3], "Flat", CYLINDER)
		stone.Material = Enum.Material.Slate
	end
	local shade, shadeGui = s:picture(V2(4.6, 4.6), C(0, 0.04, 0) * A(PI / 2, 0, 0), 20)
	shade.Name = "Shade"
	soften(fill(shadeGui, BLACK), true, { { 0, 0.25 }, { 0.5, 0.5 }, { 1, 1 } })

	-- The further away a tree is, the more of it is mist.
	local MIST = rgb(44, 96, 76)
	local trees = {
		{ -19, 16, 50 }, { 21, 20, 54 }, { -33, 34, 58 }, { 35, 30, 52 }, { -26, 56, 62 }, { 29, 60, 60 }, { -50, 52, 60 },
		{ 52, 48, 62 }, { -11, 78, 58 }, { 14, 82, 60 }, { -42, 80, 64 }, { 44, 84, 60 }, { -66, 70, 62 }, { 68, 74, 60 },
	}
	for index, tree in trees do
		if not isLow or index % 2 == 1 or index < 3 then
			local tall = tree[3]
			mesh("TwistedTrunk", V(0.62, 1, 0.67) * tall, C(tree[1], tall / 2 - 2, tree[2]) * A(0, index * 1.7, 0), rgb(8, 18, 15):Lerp(MIST, tree[2] / 100), "Neon")
		end
	end
	for index, clump in { { -25, 27, 18, 19 }, { 27, 29, 22, 20 }, { -14, 37, 26, 18 }, { 16, 38, 28, 18 } } do
		mesh("Leaves", V(1.3, 0.7, 1) * clump[4], C(clump[1], clump[2], clump[3]) * A(0, index * 2, 0), rgb(16, 38, 28))
	end
	for index, spot in { V(-8.8, 0, 1.4), V(9.2, 0, 1.8), V(-6.2, 0, 7), V(6.6, 0, 7.4), V(-10.6, 0, -7.4), V(11.4, 0, -8.6), V(-5, 0, -16.4), V(6, 0, -14.6) } do
		if not isLow or index <= 4 then
			local wide = random:NextNumber(1.6, 2.8)
			mesh(Models.Rocks[(index - 1) % 4 + 1], V(1.25, 0.8, 1) * wide, C(spot + V(0, GROUND + wide * 0.22, 0)) * A(0, index * 1.3, 0), rgb(84, 98, 86))
		end
	end
	local TUFTS = { "TuftSmall", "TuftRound", "TuftTall" }
	for index = 1, if isLow then 0 else 44 do
		local turn = random:NextNumber(0, 2 * PI)
		local spot = around(turn, 5.6 + 16 * math.sqrt(random:NextNumber()), GROUND)
		-- Not where the camera comes in
		local free = if spot.Z > 0 then 0 elseif spot.Z > -11 then 2.8 else 5.5
		local tuft = if math.abs(spot.X) >= free then borrow("GrassModels", TUFTS[index % #TUFTS + 1]) else nil
		if tuft then
			tuft.Size *= random:NextNumber(0.9, 1.6)
			tuft.Color = rgb(62, 128, 72):Lerp(rgb(96, 150, 70), random:NextNumber())
			s:move(tuft, C(spot + V(0, tuft.Size.Y * 0.45, 0)) * A(0, turn * 5, 0))
		end
	end

	-- Behind everything is a glow in the mist. It follows the camera, so its edges never show.
	local back, backGui = s:picture(V2(330, 150), FAR, 4)
	local haze = fill(backGui, WHITE)
	local colors = Instance.new("UIGradient")
	colors.Rotation = 90
	colors.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, rgb(4, 12, 10)),
		ColorSequenceKeypoint.new(0.45, rgb(14, 40, 32)),
		ColorSequenceKeypoint.new(0.8, rgb(58, 122, 96)),
		ColorSequenceKeypoint.new(1, rgb(38, 86, 68)),
	})
	colors.Parent = haze
	local function addGlow(name: string, size: Vector2, at: CFrame, color: Color3): Frame
		local part, gui = s:picture(size, at, if size.X > 60 then 5 else 12)
		part.Name = name
		local item = fill(gui, color)
		item.BackgroundTransparency = 1
		soften(item, true, CLOUD)
		return item
	end
	local halo = addGlow("Halo", V2(100, 100), C(0, 14, 70), rgb(150, 236, 178))
	local doorway = addGlow("Doorway", V2(16, 16), C(0, 3.8, 2.6), rgb(180, 255, 216))
	local pool = addGlow("Pool", V2(44, 44), C(0, GROUND + 0.02, 0) * A(PI / 2, 0, 0), EMERALD)

	-- Far away the ground disappears in the mist, and there are banks of it one behind the other.
	local _, distance = s:picture(V2(316, 316), C(0, GROUND + 0.05, 0) * A(PI / 2, 0, 0), 2)
	soften(fill(distance, rgb(58, 122, 96)), true, { { 0, 1 }, { 0.1, 1 }, { 0.26, 0.45 }, { 0.5, 0 }, { 1, 0 } })
	for index, bank in { { 13, 110, 10, 0.6 }, { 25, 150, 17, 0.55 }, { 46, 230, 26, 0.45 } } do
		if not isLow or index == 2 then
			local _, gui = s:picture(V2(bank[2], bank[3]), C(0, GROUND + bank[3] / 2, bank[1]), 4)
			local item = fill(gui, rgb(126, 206, 172))
			item.BackgroundTransparency = bank[4]
			soften(item, false, BANK)
		end
	end

	local shafts: { Frame } = {}
	for index, place in if isLow then { V(-7, 15, 11) } else { V(-13, 16, 12), V(-3.5, 17, 9), V(9, 16, 14) } do
		local _, gui = s:picture(V2(4 + index, 46), C(place) * A(0, 0, 0.32), 5)
		local item = fill(gui, GOLD)
		item.BackgroundTransparency = 1
		soften(item, false, { { 0, 0.2 }, { 0.6, 0.65 }, { 1, 1 } })
		shafts[index] = item
	end

	-- Gold on him, and emerald on the roots behind him. The emerald light has to stay far from him, because
	-- in some lighting styles it would colour his face too. Low graphics has no lights, so the sun is gold.
	local function addLight(kind: string, at: CFrame, color: Color3, range: number): any
		local holder = s:part(V(0.2, 0.2, 0.2), at, color)
		holder.Transparency = 1
		local light = Instance.new(kind) :: any
		light.Color, light.Range, light.Brightness = color, range, 0
		light.Parent = holder
		return light
	end
	local sunny = addLight("SpotLight", CFrame.lookAt(V(-7, 9, -9), V(0, 3, 0)), GOLD, 26)
	sunny.Angle = 50
	local rims = { addLight("PointLight", C(-6.5, 6, 9), EMERALD, 12), addLight("PointLight", C(6.5, 6, 9), EMERALD, 12) }
	local early = addLight("PointLight", C(0, 1.5, -9.5), EMERALD, 16) -- until the roots open

	----------------------------------------------------------------------
	-- Everything that glows. The pulse starts at his hands.
	----------------------------------------------------------------------
	type Vein = { Part: BasePart, Far: number, Power: number }
	local veins: { Vein } = {}
	local function addVein(size: Vector3, far: number, shape: Enum.PartType?): BasePart
		local part = s:part(size, FAR, DIM, nil, shape)
		table.insert(veins, { Part = part, Far = far, Power = 0 })
		return part
	end
	local function light(T: number)
		-- It gets dimmer when he appears, and stronger with every sign.
		local start = 0.72 * ramp(T, 0.05, 0.7) - 0.34 * ramp(T, 1.7, 2.9) + 0.4 * ramp(T, STARTS, PULSE) * (1 - ramp(T, PULSE + 0.1, PULSE + 0.9))
		local front = (T - PULSE) * SPEED
		for _, vein in veins do
			local since = front - vein.Far
			local power = math.min(start + (if since > 0 then 1.1 * math.exp(since * -0.16) + 0.34 else 0), 1.2)
			if math.abs(power - vein.Power) > 0.012 then
				vein.Power = power
				vein.Part.Color = if power < 0.75 then DIM:Lerp(EMERALD, power / 0.75) else EMERALD:Lerp(HOT, (power - 0.75) / 0.45)
			end
		end
	end

	-- Cracks in the shape of roots. Each piece grows when the light gets there.
	type Crack = { Part: BasePart, From: Vector3, Way: Vector3, Out: Vector3, Wide: number, Starts: number, Shown: number }
	local cracks: { Crack } = {}
	local function addCrack(from: Vector3, to: Vector3, out: Vector3, wide: number, gone: number)
		local part = addVein(V(0.05, 0.05, 0.05), V(from.X, 0, from.Z).Magnitude)
		table.insert(cracks, { Part = part, From = from, Way = to - from, Out = out, Wide = wide, Starts = 0.05 + gone * 0.048, Shown = -1 })
	end
	-- Over the forest floor. It bends, gets thinner and splits.
	local STRIDE = if isLow then 2.6 else 1.3
	local function wander(from: Vector3, heading: number, wide: number, gone: number, long: number, splits: number)
		local place, bend, left = from, 0, long
		while left > 0 do
			bend = bend * 0.35 + random:NextNumber(-0.6, 0.6)
			local to = place + around(heading + bend, STRIDE, 0)
			local thin = wide * (0.25 + 0.75 * left / long)
			addCrack(place, to, UP, thin, gone)
			place, left, gone = to, left - STRIDE, gone + STRIDE
			if splits > 0 and left > STRIDE and random:NextNumber() < 0.35 then
				splits -= 1
				local side = if random:NextNumber() < 0.5 then -1 else 1
				wander(place, heading + side * random:NextNumber(0.5, 0.9), thin * 0.75, gone, random:NextNumber(2.5, 5.5), 0)
			end
		end
	end
	local ways = if isLow then 6 else 9
	for index = 1, ways do
		local turn = (index + random:NextNumber(-0.25, 0.25)) / ways * 2 * PI
		local last = around(turn, 0.7, 0.02)
		for _, far in if isLow then { TOP + 0.03 } else { 1.8, 2.9, TOP + 0.03 } do
			turn += random:NextNumber(-0.14, 0.14)
			local to = around(turn, far, 0.02)
			addCrack(last, to, UP, 0.06, far)
			last = to
		end
		-- Down the two steps
		local middle = GROUND + STEP_HIGH + 0.02
		for _, step in { { TOP + 0.03, middle }, { STEP + 0.03, middle }, { STEP + 0.03, GROUND + 0.03 } } do
			turn += random:NextNumber(-0.05, 0.05)
			local to = around(turn, step[1], step[2])
			addCrack(last, to, if to.Y < last.Y then around(turn, 1, 0) else UP, 0.06, step[1])
			last = to
		end
		wander(last, turn, 0.08, STEP, 15, if isLow then 0 else 2)
	end
	local function growCracks(T: number)
		for _, crack in cracks do
			local share = ramp(T, crack.Starts, crack.Starts + 0.16)
			if share ~= crack.Shown then
				crack.Shown = share
				if share > 0 then
					local way = crack.Way * share
					crack.Part.Size = V(way.Magnitude + crack.Wide * 0.5, 0.05, crack.Wide)
					s:move(crack.Part, lay(crack.From, way, crack.Out))
				end
			end
		end
	end
	local wave = s:ring(if isLow then 20 else 34, 0.5, 0.12, HOT)

	----------------------------------------------------------------------
	-- Roots. They slide out of the ground along their curve, thin end first, and can bend to another one.
	-- Each root is a few strands that wind around each other, with a vein of light in between.
	----------------------------------------------------------------------
	type Strand = { Parts: { [number]: BasePart }, Turn: number, Out: { number } }
	type Root = { Shut: Curve, Open: Curve?, Count: number, Twist: number, Strands: { Strand }, Starts: number, Leaves: number?, Shown: number }
	type Growth = { Starts: number, Strands: number, Piece: number?, Vein: boolean?, Open: { Vector3 }?, Leaves: number? }
	local roots: { Root } = {}
	local GROW, BEND, TWIST = 1.05, 0.9, 0.3 -- seconds, seconds, and radians in a stud
	local function addRoot(shut: { Vector3 }, thick: number, how: Growth): Curve
		local curve = trace(shut)
		local open = if how.Open then trace(how.Open) else nil
		local count = math.ceil(curve.Long / (if isLow then 1.5 else how.Piece or 0.95))
		local strands = if isLow then 1 else how.Strands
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
			local color, own = BARK[random:NextInteger(1, #BARK)], random:NextNumber(0.88, 1.08)
			table.insert(made, addStrand(front + (strand - 0.5) / strands * 2 * PI, out, function(index)
				local wide = getWide(index + 0.5) * across * own
				return wood(V(long * 1.16, wide, wide), color, CYLINDER)
			end))
		end
		if how.Vein then
			local deep = if strands == 1 then 0.48 elseif strands == 2 then 0.3 else 0.36
			table.insert(made, addStrand(front, deep, function(index)
				if index > count * 0.85 then
					return nil
				end
				local wide = 0.035 + getWide(index) * 0.055
				local place = follow(open or curve, index / count)
				return addVein(V(long * 1.1, wide, wide), (place - V(0, 4, -1)).Magnitude, CYLINDER)
			end))
		end
		table.insert(roots, { Shut = curve, Open = open, Count = count, Twist = twist, Strands = made, Starts = how.Starts, Leaves = how.Leaves, Shown = -1 })
		return curve
	end

	type Sprout = { Mesh: SpecialMesh, Full: Vector3, At: number, Shown: number }
	local sprouts: { Sprout } = {}
	-- A clump of leaves on a root, which grows once the pulse has passed.
	local function addSprout(curve: Curve, share: number, size: number)
		local place, along = follow(curve, share), follow(curve, share + 0.03) - follow(curve, share - 0.03)
		local at = lay(place, along, V(place.X, place.Y - 4, 0)) * C(0, size * 0.2, size * -0.1) * A(random:NextNumber(-0.4, 0.4), random:NextNumber(-0.3, 0.3), random:NextNumber(-0.2, 0.2))
		local clump = mesh("Leaves", V(1.9, 0.85, 1.3) * size, at, rgb(36, 92, 54):Lerp(rgb(74, 122, 56), random:NextNumber()))
		local shape = clump:FindFirstChildWhichIsA("SpecialMesh") :: SpecialMesh
		table.insert(sprouts, { Mesh = shape, Full = shape.Scale, At = PULSE + (place - V(0, 4, -1)).Magnitude / SPEED + 0.1, Shown = -1 })
	end

	for _, side in { -1, 1 } do
		local late = if side > 0 then 0.12 else 0
		-- The arch behind him
		local inner = addRoot({ V(side * 6.6, GROUND, 3.4), V(side * 7.6, 4, 3.6), V(side * 6, 8.6, 4), V(side * 2, 11, 4.4), V(side * -2.4, 10.6, 4.8) }, 1.75, { Starts = 1 + late, Strands = 3, Vein = true })
		local outer = addRoot({ V(side * 9.4, GROUND, 5.2), V(side * 10.8, 6, 5.6), V(side * 8, 11.6, 6), V(side * 2.6, 14.2, 6.4), V(side * -2.6, 13.2, 6.8) }, 1.5, { Starts = 1.15 + late, Strands = 2 })
		addSprout(outer, 0.52, 2.1)
		addSprout(outer, 0.78, 1.9)
		if not isLow then
			for _, sprout in { { 0.27, 1.5 }, { 0.34, 1 }, { 0.6, 1.4 }, { 0.86, 1.2 } } do
				addSprout(outer, sprout[1], sprout[2])
			end
			addSprout(inner, 0.44, 1.2)
			addSprout(inner, 0.51, 0.8)
		end
		-- The way in. The camera passes below these, and then they go back into the ground.
		addRoot({ V(side * 3.1, GROUND, -13), V(side * 3.6, 2, -13.2), V(side * 2.7, 4.3, -13), V(side * 0.4, 5.2, -12.8) }, 0.95, { Starts = 0.85 + late, Strands = 2, Leaves = 3.1 })
		addRoot({ V(side * 3.9, GROUND, -8.9), V(side * 4.4, 2.6, -9.1), V(side * 3.4, 5.4, -8.9), V(side * 0.7, 6.6, -8.7) }, 1.1, { Starts = 0.95 + late, Strands = 2, Leaves = 3.4 })
		-- The doors, in front of the platform. They close above his head.
		for index, x in { 0.5, 1.45, 2.4, 3.3 } do
			if not isLow or index < 4 then
				local lean = random:NextNumber(-0.2, 0.2)
				addRoot({
					V(side * x, GROUND, -5.3 + x * 0.12),
					V(side * (x + 0.35) + lean, 2.3, -5.5 + x * 0.25),
					V(side * x * 0.92 - lean, 4.9, -4.6 + x * 0.25),
					V(side * x * 0.35, 7.5 - index * 0.25, -2.8),
				}, 1.2, {
					Starts = 1.15 + index * 0.1 + late,
					Strands = 2,
					Piece = 0.55,
					Vein = index % 2 == 1,
					Open = {
						V(side * (4.3 + x * 0.95), GROUND, -5),
						V(side * (5.8 + x * 0.85), 1.1 + index * 0.2, -5.4),
						V(side * (7.4 + x * 0.7), 1.3 + index * 0.42, -5.9),
						V(side * (9 + x * 0.5), 0.3 + index * 0.6, -6.6),
					},
				})
			end
		end
	end

	local function growRoots(T: number, parts: { BasePart }, places: { CFrame })
		for _, root in roots do
			local grown = 1 - (1 - math.clamp((T - root.Starts) / GROW, 0, 1)) ^ 2.4
			if root.Leaves then
				grown *= 1 - ramp(T, root.Leaves, root.Leaves + 0.8)
			end
			local open = root.Open
			local shown = grown + (if open then ramp(T, OPENS, OPENS + BEND + 0.35) else 0)
			if shown == root.Shown then
				continue
			end
			root.Shown = shown
			local line: { Vector3 }, count = {}, root.Count + 1
			for index = 1, count do
				local share = grown - 1 + (index - 1) / root.Count
				local place = follow(root.Shut, share)
				if open and T > OPENS then
					-- They open from the ground up.
					local wait = OPENS + math.max(share, 0) * 0.35
					place = place:Lerp(follow(open, share), ramp(T, wait, wait + BEND))
				end
				line[index] = place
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
		for _, sprout in sprouts do
			local share = ramp(T, sprout.At, sprout.At + 0.5)
			if share ~= sprout.Shown then
				sprout.Shown = share
				sprout.Mesh.Scale = sprout.Full * (share + math.sin(share * PI) * 0.2)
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
		addBit("Body", mesh("Leaves", V(8, 4.4, 7), FAR, rgb(24, 58, 40)), C(side * 6.4, 18.6, 0) * A(0, side, 0))
		addLimb(arm, { V(side * 6, 16, 0), V(side * 12, 13, -2), V(side * 17.5, 14.5, -5), V(side * 20.5, 20, -7), V(side * 20, 25, -8) }, 3.2, 1.9)
		-- Its hands are branches.
		for _, finger in { { 13, 29.5, 1.1 }, { 16.5, 32, 1.2 }, { 21, 32.5, 1.2 }, { 25.5, 29.5, 1.1 } } do
			local x, y = side * finger[1], finger[2]
			addLimb(arm, { V(side * 20, 24.5, -8), V(mix(side * 20, x, 0.7), mix(24.5, y, 0.45), -8.6), V(x, y, -9.4) }, finger[3], 0.35)
		end
		if not isLow then
			addBit(arm, mesh("Leaves", V(5, 3.4, 4.6), FAR, rgb(28, 66, 44)), C(side * 21, 24.5, -7.6))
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
		-- It comes up a little too high, and sinks down when he lowers his hands.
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
	local LEAF = { rgb(74, 146, 66), rgb(50, 118, 62), rgb(116, 172, 74), rgb(196, 146, 62) }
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
			Late = if index <= 9 then random:NextNumber(0.15, 0.6) else random:NextNumber(0.9, 2.4),
			Spin = V(random:NextNumber(-2, 2), random:NextNumber(-2, 2), random:NextNumber(-2, 2)),
		}
	end
	local function moveLeaves(T: number, parts: { BasePart }, places: { CFrame })
		-- They swirl with the pulse, and slow down when he lowers his hands.
		local rush = if isCalm then 0 else ramp(T, PULSE - 0.35, PULSE + 2.75)
		local swirl = 0.14 * T + 2.6 * rush
		local spin = 0.6 * T + 4 * rush
		local eye: Vector3 = s.Camera.Position
		for _, leaf in leaves do
			local up = 1 - math.exp(-math.max(T - leaf.Late, 0) * 0.42)
			local turn = leaf.Turn + swirl * 7 / (leaf.Far + 3)
			local ground = if leaf.Far < TOP then 0 else GROUND + (if leaf.Far < STEP then STEP_HIGH else 0)
			local high = ground + 0.06 + up * leaf.High + math.sin(T * 1.4 + leaf.Turn * 3) * 0.2 * math.min(up * 4, 1)
			local place = around(turn, leaf.Far, high)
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
		local part = s:part(V(0.42, 0.32, 0.36) * random:NextNumber(0.5, 1.2), FAR, rgb(74, 66, 54), "Flat")
		part.Material = Enum.Material.Slate
		stones[index] = { Part = part, From = root.Shut.Places[1], Way = V(random:NextNumber(-4, 4), random:NextNumber(6, 11), random:NextNumber(-2, 4)), At = root.Starts + random:NextNumber(0.02, 0.2) }
	end
	local function moveStones(T: number, parts: { BasePart }, places: { CFrame })
		for _, stone in stones do
			local since = math.clamp(T - stone.At, 0, stone.Way.Y * 2 / 26) -- until it is back on the ground
			table.insert(parts, stone.Part)
			table.insert(places, if since <= 0 then FAR else C(stone.From + stone.Way * since - V(0, 13 * since * since, 0)) * A(since * 6, since * 4, 0))
		end
	end

	local function addDust(at: Vector3, area: Vector3, size: number, life: number, clear: number): ParticleEmitter
		local dust = s:sparks(at, { Texture = "smoke_main.dds", A = rgb(128, 134, 112), B = rgb(70, 104, 88), Size = size, Life = life, Speed = 4, Area = area, Pull = V(0, 0.6, 0), Light = 0 })
		dust.Size = NumberSequence.new(size * 0.4, size * 1.5)
		dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, clear), NumberSequenceKeypoint.new(1, 1) })
		dust.LightInfluence = 0.4
		return dust
	end
	local dust = addDust(V(0, GROUND, 1), V(17, 0.2, 9), 2.6, 1.8, 0.66)
	local deepDust = addDust(V(0, 1, 33), V(26, 1, 8), 8, 2.4, 0.6)
	local motes = s:sparks(V(0, 3, 7), { A = rgb(150, 255, 190), B = EMERALD, Size = 0.2, Life = 3.4, Speed = 0.8, Rate = 16, Area = V(20, 7, 12), Pull = V(0, 0.4, 0) })
	motes.Name = "Motes"
	local burst = s:sparks(V(0, 3.2, -1.9), { A = rgb(190, 255, 210), B = EMERALD, Size = 0.42, Life = 1, Speed = 17 })
	local flick = s:sparks(V(0, 3.5, -1.8), { A = HOT, B = EMERALD, Size = 0.34, Life = 0.34, Speed = 9 }) -- with every sign

	----------------------------------------------------------------------
	-- What happens when
	----------------------------------------------------------------------
	local seen = 0 -- T of the last frame
	local function at(time: number, cue: string, emitter: ParticleEmitter?, count: number?, shake: number?)
		s:cue(time, cue)
		s:at(time, function()
			-- Skipping runs everything that was still to come.
			if time - seen < 0.3 then
				if emitter and not isLow then
					emitter:Emit(count or 10)
				end
				s:boom(shake or 0, 0)
			end
		end)
	end
	at(0.1, "Stir")
	at(0.95, "Roots", dust, 14, 0.1)
	at(1.5, "Leaves", dust, 12, 0.08)
	at(OPENS, "Doors", dust, 10, 0.09)
	-- With reduced motion he only makes the last sign.
	for index = 1, if isCalm then 0 else #SIGNS do
		at(STARTS + (index - 1) * BEAT, "Sign", flick, 3, 0.03)
	end
	at(PULSE, "Pulse", burst, 26, 0.22)
	at(RISES + 0.15, "Guardian", deepDust, 16, 0.12)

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
			elseif item:IsA("SurfaceAppearance") then
				-- If the picture of his bumps doesn't load, Roblox draws all of him grey. That happens in Studio.
				-- He looks almost the same without it.
				local part = item.Parent
				if part and part:IsA("MeshPart") then
					part.TextureContent = item.ColorMapContent
					item:Destroy()
				end
			end
		end
	end
	for part: BasePart, look: RevealStage.Look in s.Looks do
		part.Material, part.Color = look.Material, look.Color
	end
	local ink = Instance.new("Highlight") -- makes him black, whatever he is made of
	ink.Name = "Ink"
	ink.FillColor, ink.OutlineTransparency = rgb(3, 7, 6), 1
	ink.DepthMode = Enum.HighlightDepthMode.Occluded
	ink.Parent = hero
	-- 0 is a black outline, and 1 how he really looks. clear hides him until the roots are shut, but never
	-- completely: Roblox only starts to load his pictures once it draws him.
	local function shadeHero(share: number, clear: number)
		ink.FillTransparency = math.max(share, clear)
		ink.Enabled = ink.FillTransparency < 1
		for part: BasePart in s.Looks do
			part.LocalTransparencyModifier = clear * 0.98
		end
	end

	-- His arms at this time. Every sign snaps into place and then holds for a moment, so it can be seen.
	local function mixArms(from: Arm, to: Arm, share: number): Arm
		local mixed = {}
		for _, name in { "Forward", "In", "Out", "Shoulder", "Roll" } do
			mixed[name] = mix((from :: any)[name] or 0, (to :: any)[name] or 0, share)
		end
		return mixed :: any
	end
	local rest: Sign = { Right = HANG, Left = HANG, Twist = 0 }
	local seal: Sign = { Right = SEAL, Left = SEAL, Twist = 0 }
	local function getArms(t: number): Sign
		local from, to, share = rest, seal, ramp(t, JOINS - 0.5, PULSE)
		if not isCalm then
			local index = math.clamp(math.floor((t - STARTS) / BEAT) + 1, 1, #SIGNS + 1)
			from, to = SIGNS[index - 1] or rest, SIGNS[index] or seal
			if index == 1 then
				share = ramp(t, STARTS - 0.24, STARTS + BEAT * 0.5) -- his arms come up from his sides
			else
				share = 1 - (1 - math.clamp((t - STARTS - (index - 1) * BEAT) / (BEAT * 0.65), 0, 1)) ^ 3
			end
		end
		return {
			Right = mixArms(from.Right, to.Right, share),
			Left = mixArms(from.Left, to.Left, share),
			Twist = mix(from.Twist, to.Twist, share),
		}
	end

	-- He stands still, raises his head, and then makes his signs.
	local function getPose(t: number): HeroIdles.Pose
		local lifted = ramp(t, LIFTS, LIFTS + 0.65)
		local busy = ramp(t, STARTS - 0.24, STARTS + 0.2)
		local power = ramp(t, PULSE - 0.05, PULSE + 0.25)
		local arms = getArms(t)
		return {
			Up = -0.12 - 0.05 * busy - 0.05 * power,
			Lean = mix(-3, 1, lifted) - 5 * busy + 4 * power,
			Twist = arms.Twist,
			Head = V(mix(-27, 3, lifted) - 3 * busy + 4 * power, arms.Twist * -0.8, 0), -- his eyes stay on us
			Right = arms.Right,
			Left = arms.Left,
			RightFoot = V2(0.72, 0.05),
			LeftFoot = V2(-0.72, 0.05),
		}
	end
	local function poseHero(t: number, r: number?)
		local body = hero and hero.PrimaryPart
		if not hero or not body or not next(pieces) then
			return
		end
		local limbs = HeroIdles.place(getPose(t))
		if r then
			limbs = HeroIdles.mix(limbs, HeroIdles.getPlaces(ID, if isCalm then 0 else r), ramp(r, 0, 0.95))
		end
		local parts: { BasePart }, places: { CFrame } = {}, {}
		HeroIdles.addLimbs(hero, body, pieces, limbs, parts, places)
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end

	local last = getLast(0, isCalm)
	local speed = (getLast(0.02, isCalm) - last) / 0.02
	local keys: { Key } = {
		{ At = 0, From = V(2.2, 0, -21.5), To = V(0, 1.6, 0), View = 46 },
		{ At = 1, From = V(1.6, 0.25, -19), To = V(0, 2, 0), View = 47 },
		{ At = 1.9, From = V(0.5, 1.5, -13.8), To = V(0, 3.4, 0), View = 54 },
		{ At = 2.55, From = V(0.3, 1.3, -10), To = V(0, 2.2, -1), View = 50 },
		{ At = 2.95, From = V(0.8, 0.6, -6.9), To = V(0, 0.75, 0), View = 36 },
		{ At = 3.35, From = V(0.5, 2.5, -6.7), To = V(0, 2.9, 0), View = 37 },
		{ At = STARTS, From = V(-0.35, 3.9, -6.8), To = V(0, 4.2, 0), View = 37 },
		{ At = JOINS - 0.4, From = V(0.9, 3.4, -6.6), To = V(0, 3.8, 0), View = 41 },
		{ At = PULSE, From = V(0.7, 3.2, -7.2), To = V(0, 3.75, 0), View = 42 },
		{ At = TIME, From = last, To = V(0, SHOT.At, 0), View = 50 },
	}
	local stills: { Key } = {
		{ At = 0, From = V(0, 2, -18), To = V(0, 3.2, 0), View = 50 },
		{ At = OPENS, From = V(0, 3.4, -10.5), To = V(0, 3.2, 0), View = 48 },
		{ At = PULSE, From = last, To = V(0, SHOT.At, 0), View = 50 },
	}

	return function(t, r)
		local T = t + (r or 0)
		seen = T
		local parts: { BasePart }, places: { CFrame } = {}, {}
		growRoots(T, parts, places)
		moveGuardian(T, parts, places)
		moveLeaves(T, parts, places)
		moveStones(T, parts, places)
		s:moveAll(parts, places)
		growCracks(T)
		light(T)

		local ringAt = T - PULSE
		wave(if ringAt > 0 and ringAt < 1 then C(0, GROUND + 0.15, 0) else FAR, math.max(ringAt, 0.02) * SPEED, math.clamp(ringAt * 1.1, 0.1, 1))

		-- From a dark forest to gold on his armour
		local gold = ramp(T, OPENS + 0.4, 4)
		local pulse = if ringAt > 0 then math.exp(ringAt * -2.4) else 0
		local air = rgb(74, 102, 92):Lerp(rgb(92, 90, 80), gold)
		s:setLight({
			ClockTime = 15.6,
			GeographicLatitude = 23.5,
			Brightness = 0.8 + 1.3 * gold,
			Ambient = air,
			OutdoorAmbient = air,
			ColorShift_Top = BLACK:Lerp(rgb(56, 34, 8), gold),
			EnvironmentDiffuseScale = 0.15,
			EnvironmentSpecularScale = 0.15,
		})
		sunny.Brightness = 2 * gold
		early.Brightness = 1.6 * ramp(T, 0.4, 1.4) * (1 - ramp(T, OPENS, OPENS + 0.6))
		for _, rim in rims do
			rim.Brightness = 1.2 * ramp(T, 0.9, 2) + 6 * pulse
		end
		shadeHero(if r then 1 else ramp(t, OPENS + 0.35, 3.5), 1 - ramp(T, 2.1, 2.45))
		poseHero(t, r)
		pool.BackgroundTransparency = 1 - 0.34 * ramp(T, 0.1, 1.1) + 0.16 * ramp(T, 2, 3.4) - 0.4 * pulse
		doorway.BackgroundTransparency = 1 - 0.85 * ramp(T, 1.7, 2.5) + 0.65 * ramp(T, 3.4, 4.6)
		halo.BackgroundTransparency = 0.8 - 0.5 * ramp(T, RISES, RISES + 1.2)
		for _, shaft in shafts do
			shaft.BackgroundTransparency = 1 - 0.26 * gold
		end
		local lit = DIM:Lerp(rgb(150, 255, 196), ramp(T, RISES + 0.75, RISES + 1.1))
		for _, eye in eyes do
			eye.Color = lit
		end

		if not r then
			if T > 1 and T < 2.3 then
				s.Shake = math.max(s.Shake, 0.035)
			elseif T > RISES and T < RISES + 1.1 then
				s.Shake = math.max(s.Shake, 0.05)
			end
			if isCalm then
				local still = stills[if t >= PULSE then 3 elseif t >= OPENS then 2 else 1]
				s:look(still.From, still.To, still.View)
			else
				s:look(glide(keys, t, speed))
			end
		end
		-- HeroReveal moves the camera after this at the end, so the glow is one frame behind.
		local eye: CFrame = s.Camera
		local ahead = V(eye.LookVector.X, 0, eye.LookVector.Z).Unit
		s:move(back, CFrame.lookAt(ahead * 100 + V(0, 46, 0), V(0, 46, 0)))
	end
end

return ForestScene
