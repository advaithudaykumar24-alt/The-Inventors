--!strict
-- The cutscene of the Ancient Ninja, in four shots. Over his shoulder, at sunset: a canyon with an army of
-- about 1,500 Depressed and Crow Ninjas, who walk towards him behind The Chosen Ninja and the Raging Fox. On the
-- ground between them, with him far above in front of the moon. His face, with both eyes closed, and everything goes quiet.
-- Cut to his red eye, wide open. Then him, in a calm red aura, and crows that fly up.
--
-- RevealScenes explains t and r, and Client/RevealSounds plays something at every cue. The reveal at TIME is
-- the moment he is seen. Both times together are T, for everything that just goes on.
--
-- The rock is real terrain, from Client/AncientCanyon. The canyon and the army take a moment to make, so
-- Early starts on them while his card shakes. Build makes whatever is still missing.
--
-- The eye glows up at AWAKE, and HeroReveal does at TIME. Keep them the only two, because more than three
-- flashes in a second can give people seizures. With reduced motion the camera stands still, and nothing
-- shakes. In low graphics the army is smaller, and there are far fewer particles.

local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BeastIdles = require(Shared:WaitForChild("BeastIdles"))
local HeroIdles = require(Shared:WaitForChild("HeroIdles"))
local Models = require(Shared:WaitForChild("Models"))
local AncientCanyon = require(script.Parent:WaitForChild("AncientCanyon"))
local RevealStage = require(script.Parent:WaitForChild("RevealStage"))
local Settings = require(script.Parent:WaitForChild("Settings"))

type Stage = any -- a RevealStage
type Places = HeroIdles.Places

local V, V2, C, A = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local ramp = RevealStage.ramp
local PI = math.pi
local WHITE = Color3.new(1, 1, 1)
local FAR = C(0, -400, 0) -- out of sight
local ORIGIN = C(0, 3000, 0) -- the same as in RevealStage

local LEAD = 1.6 -- seconds of black at the start: Roblox needs them to draw the canyon
local MARCH = LEAD - 0.6 -- the army is walking when the picture appears
local GROUND = LEAD + 5.2 -- the shot between the walking soldiers
local CLOSE = LEAD + 9 -- the shot of his face, with both eyes closed
local OPENS = CLOSE + 3.4 -- after three slow heartbeats, a cut to his red eye, which is open already (SenzTenBoi's request)
local OPENING = 0.12 -- how long it takes to light up
local AWAKE = OPENS + 0.04 -- the glow in it is there
local TIME = OPENS + 1.9 -- the reveal
local SHOT = { Far = 0.72, From = 1.5, At = 4.5 } -- from below, with the sky behind him

local BODY = 3 -- the middle of a hero, above its feet

-- His eyes, seen from the middle of his head. On his picture both are painted open, so for the shot of his face a
-- lid is drawn over each. The purple one mirrors the red one.
local EYE = V(0.2263, 0.3248, -0.7793)
local SLANT = A(0, math.rad(-15), 0) -- his face bends back there
-- While his eyes are closed, a patch of skin covers the painted eye and the red and purple shade around it
-- (SenzTenBoi's request). Its edges, measured on his face: how far along, and its upper edge, which follows his
-- eyebrow, and where it starts to fade out below. All in shares of LID, and from the outside to his nose.
local LID = { Size = V2(0.3243, 0.2192), At = V(0.2181, 0.3426, -0.7806) }
local OUTLINE = {
	{ 0, 0.038, 0.629 }, { 0.053, 0.019, 0.667 }, { 0.115, 0, 0.762 }, { 0.207, 0.059, 0.867 }, { 0.26, 0.089, 0.905 },
	{ 0.326, 0.128, 0.924 }, { 0.391, 0.166, 0.931 }, { 0.457, 0.196, 0.933 }, { 0.523, 0.227, 0.933 }, { 0.589, 0.258, 0.933 },
	{ 0.655, 0.288, 0.929 }, { 0.72, 0.32, 0.919 }, { 0.786, 0.355, 0.905 }, { 0.852, 0.392, 0.876 }, { 0.918, 0.428, 0.838 },
	{ 0.97, 0.438, 0.79 }, { 1, 0.442, 0.743 },
}
-- The black line of a closed eye: from its outer to its inner corner, and how far it hangs down in between
local LINE = { From = V2(0.066, 0.514), To = V2(0.898, 0.629), Hang = 0.162, Thick = 0.045 }
local LASH = rgb(16, 11, 15)
-- Along his lower eyelid, measured on his face: where the glow of the iris ends, in shares of IRIS.Size, and the
-- light line that is painted there, in shares of LID.Size.
local GLOW_END = { V2(0, 0.685), V2(0.062, 0.714), V2(0.118, 0.743), V2(0.174, 0.76), V2(0.229, 0.772), V2(0.285, 0.785), V2(0.341, 0.794), V2(0.397, 0.8), V2(0.453, 0.809), V2(0.509, 0.822), V2(0.565, 0.827), V2(0.621, 0.825), V2(0.677, 0.818), V2(0.733, 0.814), V2(0.789, 0.805), V2(0.845, 0.8), V2(0.901, 0.793), V2(0.957, 0.785), V2(1, 0.78) }
local RIM = {
	V2(0.171, 0.538), V2(0.181, 0.559), V2(0.201, 0.585), V2(0.22, 0.613), V2(0.24, 0.636), V2(0.26, 0.655), V2(0.28, 0.671), V2(0.299, 0.686), V2(0.319, 0.700),
	V2(0.339, 0.712), V2(0.359, 0.721), V2(0.378, 0.729), V2(0.398, 0.736), V2(0.418, 0.741), V2(0.438, 0.746), V2(0.457, 0.750), V2(0.477, 0.754), V2(0.497, 0.757),
	V2(0.516, 0.757), V2(0.536, 0.756), V2(0.556, 0.752), V2(0.576, 0.749), V2(0.595, 0.746), V2(0.615, 0.742), V2(0.635, 0.738), V2(0.655, 0.735), V2(0.674, 0.729),
	V2(0.694, 0.721), V2(0.714, 0.711), V2(0.734, 0.701), V2(0.753, 0.691), V2(0.773, 0.680), V2(0.793, 0.666), V2(0.812, 0.648), V2(0.832, 0.630), V2(0.847, 0.614),
}
-- The dark crease under that eye, which SenzTenBoi wants gone: where it is, in shares of LID.Size, and the colour of
-- his skin above and below it.
local CREASE: { { any } } = {
	{ 0.418, 0.869, rgb(194, 135, 113), rgb(229, 185, 151) },
	{ 0.444, 0.875, rgb(196, 137, 115), rgb(230, 186, 152) },
	{ 0.47, 0.881, rgb(200, 139, 118), rgb(234, 190, 156) },
	{ 0.497, 0.884, rgb(199, 138, 116), rgb(236, 192, 156) },
	{ 0.523, 0.887, rgb(200, 141, 119), rgb(238, 192, 156) },
	{ 0.549, 0.892, rgb(208, 152, 127), rgb(242, 197, 159) },
	{ 0.576, 0.888, rgb(209, 154, 129), rgb(238, 195, 159) },
	{ 0.602, 0.885, rgb(208, 154, 131), rgb(240, 195, 161) },
	{ 0.628, 0.878, rgb(206, 153, 129), rgb(237, 192, 159) },
	{ 0.655, 0.865, rgb(203, 148, 129), rgb(236, 191, 159) },
	{ 0.681, 0.852, rgb(199, 142, 122), rgb(231, 186, 154) },
	{ 0.707, 0.837, rgb(196, 138, 119), rgb(227, 182, 150) },
	{ 0.734, 0.821, rgb(193, 131, 113), rgb(218, 173, 144) },
	{ 0.76, 0.809, rgb(191, 127, 111), rgb(214, 168, 143) },
}
-- His lids are flat, in the colour of his skin, with one black line (SenzTenBoi's request).
local LID_COLORS = { rgb(220, 172, 140), rgb(249, 204, 166), rgb(255, 214, 177) } -- at the outside, in the middle and at his nose
-- The iris is a part of the picture he wears. Its middle and size there, in shares of the picture, and where
-- it is on his face, seen from EYE.
local IRIS = { U = 0.2912, V = 0.7521, Radius = 0.033, Pixels = 1024, Size = V2(0.1144, 0.1144) }

local CRIMSON, HOT = rgb(255, 28, 40), rgb(255, 214, 206)
local ROCK = rgb(124, 118, 120) -- the colour of rock in Server/Land, so loose stones match the ground

-- Pictures from the Creator Store, all free. The sheets hold the frames of a small film.
local function asset(id: number): string
	return `rbxassetid://{id}`
end
local FIRE = asset(17703378809) -- 4 by 4, by VeryStrangeSituation
local SMOKE = asset(80021188912089) -- 2 by 2, four different clouds, by roblox_user_1447941197
local RING = asset(112096280571499) -- by Chaotic loom
local EMBERS = "rbxasset://textures/particles/fire_sparks_main.dds"
local GLINT = "rbxasset://textures/particles/sparkles_main.dds"
-- A sunset with storm clouds, by bigcrazycarboy (248433628)
local SKY = { SkyboxBk = 248433154, SkyboxDn = 248433165, SkyboxFt = 248433132, SkyboxLf = 248433170, SkyboxRt = 248433148, SkyboxUp = 248433139 }
-- A castle in one piece, by RobinTNinja (8688966806)
local KEEP = { Mesh = asset(5723744454), Picture = asset(5723744527), Size = V(1.8538, 2.1685, 2.1144), Shape = V(64.63, 75.58, 61.25) }

-- The army stands in companies, seen from the cliff. In low graphics only every other soldier is there.
-- Depressed Ninjas with Crow Ninjas between them, shuffled (SenzTenBoi's request)
local IDS = { "BeetleGuard", "NightOwl" }
local BANNERS = { rgb(150, 26, 38), rgb(38, 34, 46), rgb(96, 18, 30) }
local ACROSS, DEEP = 5, 7 -- companies
local COLUMNS, ROWS = 8, 6 -- soldiers in one
local STEP = V2(4.1, 4.6)
local FRONT = -136 -- the first row, before it walks
local LEADERS = { Ninja = V(-4, 0, -121), Fox = V(9, 0, -123) }
local FOX_SIZE = 0.72
local FOX_LEGS = { { "Front", "L" }, { "Front", "R" }, { "Back", "R" }, { "Back", "L" } } -- every other one moves together

local function mix(a: number, b: number, share: number): number
	return a + (b - a) * share
end

-- 1 right away, and then it dies away.
local function fade(since: number, speed: number): number
	return if since < 0 then 0 else math.exp(since * -speed)
end

----------------------------------------------------------------------
-- Bodies
----------------------------------------------------------------------
-- What a body is made of: a picture of a hero has all its parts next to each other.
type Piece = { Part: BasePart, Limb: string, Offset: CFrame }
type Rig = { Pieces: { Piece }, Origin: CFrame, Size: number }

local REST: Places = {
	Torso = CFrame.identity,
	Head = C(0, 1.5, 0),
	["Right Arm"] = C(1.5, 0, 0),
	["Left Arm"] = C(-1.5, 0, 0),
	["Right Leg"] = C(0.5, -2, 0),
	["Left Leg"] = C(-0.5, -2, 0),
}

local function readRig(model: Model): Rig
	local pieces: { Piece } = {}
	local pivot = model:GetPivot()
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local limb, offset = part:GetAttribute("Limb") :: string?, part:GetAttribute("Offset") :: CFrame?
			if limb and offset then
				table.insert(pieces, { Part = part, Limb = limb, Offset = offset })
			else
				-- Without an idle of its own, a hero stands with straight arms and legs.
				local name = if REST[part.Name] then part.Name else "Torso"
				table.insert(pieces, { Part = part, Limb = name, Offset = REST[name]:ToObjectSpace(pivot:ToObjectSpace(part.CFrame)) })
			end
			part:RemoveTag("HeroLimb") -- or Client/HeroIdle would move it
		end
	end
	return { Pieces = pieces, Origin = model:GetAttribute("IdleOrigin") :: CFrame? or CFrame.identity, Size = model:GetAttribute("IdleScale") :: number? or 1 }
end

-- Where a piece belongs, seen from the feet.
local function getPlace(rig: Rig, piece: Piece, limbs: Places): CFrame
	local limb = limbs[piece.Limb]
	return C(0, BODY, 0) * rig.Origin * (limb.Rotation + limb.Position * rig.Size) * piece.Offset
end

-- One picture for each part is enough, and it always loads. ForestScene has the same trick.
local function usePlainPicture(model: Instance)
	for _, item in model:GetDescendants() do
		local part = item.Parent
		if item:IsA("SurfaceAppearance") and part and part:IsA("MeshPart") then
			part.TextureContent = item.ColorMapContent
			item:Destroy()
		end
	end
end

-- Calm on the cliff. now moves his breath.
local function getCalm(now: number): Places
	local breath = math.sin(now * 1.6)
	return HeroIdles.place({
		Up = -0.12 + breath * 0.03,
		Lean = 2 + breath * 1.2,
		Head = V(-5 + breath, 0, 0),
		Right = { Forward = -7, Out = 9, Raise = breath * 0.03 },
		Left = { Forward = -7, Out = 9, Raise = breath * 0.03 },
		RightFoot = V2(0.58, 0.1),
		LeftFoot = V2(-0.58, -0.12),
	})
end
-- After his eye has opened: arms crossed (SenzTenBoi's request), a little turned away, and he looks down on you.
-- A pose of HeroIdles puts crossed arms inside his armour. So here each one goes from its shoulder to where its
-- hand is, in front of his chest, the right one on top.
local CROSSED: { [string]: { Shoulder: Vector3, Hand: Vector3 } } = {
	["Right Arm"] = { Shoulder = V(1.4, 0.45, -0.95), Hand = V(-0.75, 0.25, -1.75) },
	["Left Arm"] = { Shoulder = V(-1.4, 0.35, -0.75), Hand = V(0.75, -0.3, -1.5) },
}
local function getCrossed(now: number): Places
	local breath = math.sin(now * 1.6)
	local places = HeroIdles.place({
		Turn = -10,
		Up = -0.1 + breath * 0.03,
		Lean = 2 + breath,
		Head = V(-4 + breath, 7, 0),
		Right = {}, Left = {},
		RightFoot = V2(0.62, -0.12),
		LeftFoot = V2(-0.62, 0.14),
	})
	for name, arm in CROSSED do
		local up = (arm.Shoulder - arm.Hand).Unit
		places[name] = places.Torso * CFrame.fromMatrix(arm.Shoulder - up * 0.8, up:Cross(-Vector3.yAxis).Unit, up)
	end
	return places
end
-- A soldier who waits, and one who marches. phase goes from 0 to 1 for two steps.
local READY = HeroIdles.place({
	Up = -0.2, Lean = -7, Head = V(12, 0, 0),
	Right = { Forward = 34, In = 14, Out = 6 }, Left = { Forward = 12, Out = 12 },
	RightFoot = V2(0.6, 0.35), LeftFoot = V2(-0.6, -0.3),
})
local STRIDE = 1.1 -- how far a foot goes to the front and to the back
local PACE = 1.15 -- double steps in a second
local SPEED = STRIDE * 4 * PACE
local FRAMES = 40
local function getMarch(phase: number): Places
	local swing, lift = math.sin(phase * 2 * PI), math.cos(phase * 2 * PI)
	local places = HeroIdles.place({
		Up = -0.22 + math.abs(lift) * 0.14, Lean = -11, Twist = swing * 7, Head = V(14, -swing * 5, 0),
		Right = { Forward = 30 - swing * 22, In = 10, Out = 5 }, Left = { Forward = 6 + swing * 40, Out = 9 },
		RightFoot = V2(0.5, -swing * STRIDE), LeftFoot = V2(-0.5, swing * STRIDE),
	})
	places["Right Leg"] += V(0, math.max(lift, 0) * 0.42, 0)
	places["Left Leg"] += V(0, math.max(-lift, 0) * 0.42, 0)
	return places
end

----------------------------------------------------------------------
-- Flat pictures
----------------------------------------------------------------------
local function fill(parent: Instance, color: Color3): Frame
	local item = Instance.new("Frame")
	item.Size = UDim2.fromScale(1, 1)
	item.BackgroundColor3 = color
	item.BorderSizePixel = 0
	item.Parent = parent
	return item
end
local function soften(item: GuiObject, isRound: boolean, clear: { { number } }, rotation: number?): UIGradient
	local points = {}
	for _, point in clear do
		table.insert(points, NumberSequenceKeypoint.new(point[1], point[2]))
	end
	local gradient = Instance.new("UIGradient")
	gradient.Type = if isRound then Enum.GradientType.Radial else Enum.GradientType.Linear
	gradient.Rotation = rotation or 90
	gradient.Transparency = NumberSequence.new(points)
	gradient.Parent = item
	return gradient
end
local GLOW = { { 0, 0 }, { 0.3, 0.35 }, { 0.7, 0.86 }, { 1, 1 } }

local function round(item: GuiObject)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = item
end
-- In shares of a square holder, from its middle.
local function place(item: GuiObject, x: number, y: number, wide: number, tall: number, turn: number?)
	item.AnchorPoint = V2(0.5, 0.5)
	item.Position, item.Size = UDim2.fromScale(0.5 + x, 0.5 + y), UDim2.fromScale(wide, tall)
	item.Rotation = turn or 0
end

----------------------------------------------------------------------
-- The army
----------------------------------------------------------------------
type Body = { Ready: { CFrame }, March: { { CFrame } } }
type Soldier = { Parts: { BasePart }, Body: Body, X: number, Z: number, Turn: number, Phase: number, Depth: number }
type Army = { Folder: Folder, Moving: { Soldier }, Banners: { { Cloth: BasePart, Pole: BasePart, X: number, Z: number, Phase: number } }, Job: thread, Used: boolean }
local army: Army? = nil

local function onGround(x: number, z: number): Vector3
	return V(x, AncientCanyon.getGround(x, z), z)
end

-- Runs as a coroutine: it yields after every few soldiers, so that the game doesn't stand still.
local function fillArmy(self: Army, isLow: boolean)
	local random = Random.new(11) -- the same army every time
	local folder = self.Folder
	local pictures = ReplicatedStorage:FindFirstChild("FighterPictures")
	local rigs: { [string]: Rig }, bodies: { [string]: Body } = {}, {}
	for _, id in { "RookieNinja", table.unpack(IDS) } do
		local picture = pictures and pictures:FindFirstChild(id)
		if picture and picture:IsA("Model") then
			local model = picture:Clone()
			usePlainPicture(model)
			local rig = readRig(model)
			rigs[id] = rig
			for _, piece in rig.Pieces do
				if piece.Part:IsA("MeshPart") then
					piece.Part.Material = Enum.Material.Fabric -- or their clothes shine like metal in the low sun
				end
			end
			local body: Body = { Ready = {}, March = {} }
			for index, piece in rig.Pieces do
				body.Ready[index] = getPlace(rig, piece, READY)
			end
			table.insert(body.Ready, C(1.35, 4.4, -0.9))
			for frame = 1, FRAMES do
				local limbs, places = getMarch((frame - 1) / FRAMES), {}
				for index, piece in rig.Pieces do
					places[index] = getPlace(rig, piece, limbs)
				end
				table.insert(places, C(1.35, 4.4 + (limbs.Torso.Y - READY.Torso.Y), -0.9) * A(-0.1, 0, 0)) -- the spear
				body.March[frame] = places
			end
			bodies[id] = body
		end
	end

	local spear = Instance.new("Part")
	spear.Name = "Spear"
	spear.Size, spear.Color, spear.Material = V(0.16, 9, 0.16), rgb(46, 32, 28), Enum.Material.Wood
	local function finish(part: BasePart, at: CFrame, hasShadow: boolean)
		part.Anchored, part.CastShadow = true, hasShadow
		part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		part.CFrame = ORIGIN * at
		part.Parent = folder
	end
	local function addSoldier(id: string, x: number, z: number, turned: number, depth: number, hasSpear: boolean)
		local rig, body = rigs[id], bodies[id]
		if not rig then
			return
		end
		local at = C(onGround(x, z)) * A(0, turned, 0)
		local parts: { BasePart } = {}
		for index, piece in rig.Pieces do
			local part = piece.Part:Clone()
			parts[index] = part
			finish(part, at * body.Ready[index], depth == 0)
		end
		if hasSpear then
			local part = spear:Clone()
			table.insert(parts, part)
			finish(part, at * body.Ready[#body.Ready], depth == 0)
		end
		table.insert(self.Moving, { Parts = parts, Body = body, X = x, Z = z, Turn = turned, Phase = random:NextNumber(0, 1), Depth = depth })
	end

	addSoldier("RookieNinja", LEADERS.Ninja.X, LEADERS.Ninja.Z, PI, 0, false)
	local wide, long = COLUMNS * STEP.X + 6.5, ROWS * STEP.Y + 8
	for depth = 0, DEEP - 1 do
		for side = 1, ACROSS do
			local kind = (side - 1 + depth * 2) % 3 + 1
			local middle = (side - (ACROSS + 1) / 2) * wide
			for row = 1, ROWS do
				for column = 1, COLUMNS do
					local x = middle + (column - (COLUMNS + 1) / 2) * STEP.X + random:NextNumber(-0.4, 0.4)
					local z = FRONT - depth * long - (row - 1) * STEP.Y + random:NextNumber(-0.45, 0.45)
					if AncientCanyon.isFree(x, z) and AncientCanyon.isFree(x, z + 30) and (not isLow or (row + column) % 2 == 0) then
						-- The two kinds take turns, so nobody stands beside or behind his double (SenzTenBoi's request).
						local place = if isLow then row else row + column + side * COLUMNS + depth * ROWS
						addSoldier(IDS[place % 2 + 1], x, z, PI + random:NextNumber(-0.1, 0.1), depth, random:NextNumber() < 0.5)
					end
				end
				coroutine.yield()
			end
			-- Their banners
			for index = -1, 1 do
				local x, z = middle + index * wide * 0.36, FRONT - depth * long + 1.6
				if AncientCanyon.isFree(x, z) and (depth > 0 or index ~= 0 and x ~= wide * 0.36) then -- one would hang in front of him in the shot from the ground
					local at = onGround(x, z)
					local pole = Instance.new("Part")
					pole.Size, pole.Color, pole.Material = V(0.3, 17, 0.3), rgb(40, 28, 26), Enum.Material.Wood
					finish(pole, C(at + V(0, 8.5, 0)), depth == 0)
					local cloth = Instance.new("Part")
					cloth.Size, cloth.Color, cloth.Material = V(3, 9, 0.12), BANNERS[kind], Enum.Material.Fabric
					local hangs = C(at + V(1.7, 12, 0))
					finish(cloth, hangs, depth == 0)
					table.insert(self.Banners, { Cloth = cloth, Pole = pole, X = x, Z = z, Phase = index * 1.3 + middle })
				end
			end
		end
	end

	-- The fortress closes the canyon behind them: a wall with a gate, five towers and a great keep.
	local function addKeep(x: number, z: number, high: number, turn: number, base: number)
		local part = Instance.new("Part")
		part.Size = KEEP.Shape * (high / KEEP.Shape.Y)
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType, mesh.MeshId, mesh.TextureId = Enum.MeshType.FileMesh, KEEP.Mesh, KEEP.Picture
		mesh.Scale = part.Size / KEEP.Size
		mesh.VertexColor = V(0.62, 0.52, 0.52)
		mesh.Parent = part
		finish(part, C(x, base + high / 2, z) * A(0, turn, 0), false)
	end
	local ground = AncientCanyon.Floor
	addKeep(34, -548, 132, 0.3, ground + 8)
	addKeep(-66, -520, 74, -0.2, ground)
	addKeep(108, -508, 70, 0.1, ground)
	addKeep(-24, -470, 50, 0, ground)
	addKeep(24, -470, 50, 0, ground)
	for side = -1, 1, 2 do
		for index, look in { { 30, 15, rgb(92, 80, 80), Enum.Material.Cobblestone }, { 3, 19, rgb(44, 34, 38), Enum.Material.WoodPlanks } } do
			local wall = Instance.new("Part")
			wall.Size, wall.Color, wall.Material = V(120, look[1] :: number, look[2] :: number), look[3] :: Color3, look[4] :: Enum.Material
			finish(wall, C(side * 76, ground + (if index == 1 then 15 else 31), -470), false)
		end
	end
	local gate = Instance.new("Part")
	gate.Size, gate.Color, gate.Material = V(34, 24, 6), rgb(36, 24, 24), Enum.Material.WoodPlanks
	finish(gate, C(0, ground + 12, -468), false)
end

local function clearArmy(which: Army)
	which.Folder:Destroy()
	if army == which then
		army = nil
		AncientCanyon.remove()
	end
end

local function startArmy(): Army
	local folder = Instance.new("Folder")
	folder.Name = "AncientArmy"
	folder.Parent = Workspace
	local isLow = Settings.get("LowGraphics")
	local new = { Folder = folder, Moving = {}, Banners = {}, Used = false } :: any
	new.Job = coroutine.create(function()
		fillArmy(new, isLow)
	end)
	army = new
	return new
end
local function work(which: Army): boolean
	if coroutine.status(which.Job) == "dead" then
		return false
	end
	local ok, problem = coroutine.resume(which.Job)
	if not ok then
		warn("AncientScene army:", problem)
	end
	return true
end


----------------------------------------------------------------------
-- The scene
----------------------------------------------------------------------
local AncientScene = {}

local function getSky(): Sky
	local sky = Instance.new("Sky")
	sky.Name = "AncientSky"
	for side, id in SKY :: { [string]: number } do
		(sky :: any)[side] = asset(id)
	end
	sky.CelestialBodiesShown = false -- the sun is on the picture
	return sky
end

-- Roblox only gets a picture when something shows it, and that takes a second or two. So the heroes are
-- already behind the card while it shakes, or they would stand in the canyon in plain grey. The canyon and
-- the army get ready at the same time, a little in every frame.
local early: ViewportFrame? = nil
function AncientScene.Early(box: Frame)
	local view = Instance.new("ViewportFrame")
	view.Name = "Early"
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.ImageTransparency = 0.99 -- the card is see-through, and mustn't give away who is inside
	view.ZIndex = -20
	local pictures = ReplicatedStorage:FindFirstChild("FighterPictures")
	for index, id in { "MoonlitMaster", "BeetleGuard", "NightOwl", "RookieNinja", "GearGuardian" } do
		local hero = pictures and pictures:FindFirstChild(id)
		if hero and hero:IsA("Model") then
			local copy = hero:Clone()
			usePlainPicture(copy)
			copy:PivotTo(C(index * 6 - 21, 0, 0))
			copy.Parent = view
		end
	end
	local camera = Instance.new("Camera")
	camera.CFrame = CFrame.lookAt(V(0, 0, -24), Vector3.zero)
	camera.Parent = view
	view.CurrentCamera = camera
	view.Parent = box
	early = view

	task.spawn(function()
		local items: { Instance } = { getSky() }
		for _, picture in { FIRE, SMOKE, RING, KEEP.Picture } do
			local label = Instance.new("ImageLabel")
			label.Image = picture
			table.insert(items, label)
		end
		local castle = Instance.new("SpecialMesh")
		castle.MeshType, castle.MeshId = Enum.MeshType.FileMesh, KEEP.Mesh
		table.insert(items, castle)
		pcall(function()
			ContentProvider:PreloadAsync(items)
		end)
	end)

	if army then
		clearArmy(army)
	end
	local mine = startArmy()
	AncientCanyon.prepare()
	task.spawn(function()
		while army == mine and not mine.Used do
			local start = os.clock()
			local isBusy = true
			while isBusy and os.clock() - start < 0.005 do
				isBusy = work(mine)
			end
			if not isBusy then
				break
			end
			task.wait()
		end
		task.wait(8)
		if army == mine and not mine.Used then
			clearArmy(mine) -- the scene never came
		end
	end)
end

AncientScene.Time = TIME
AncientScene.Shot = SHOT
AncientScene.Title = "the Eye Above the Canyon"

function AncientScene.Build(s: Stage): (t: number, r: number?) -> ()
	local random = Random.new(11)
	local isCalm: boolean = s.Calm
	local isLow = Settings.get("LowGraphics")
	local pictures = ReplicatedStorage:FindFirstChild("FighterPictures")

	local function glow(size: Vector2, at: CFrame, color: Color3, clear: number): (Frame, BasePart)
		local part, gui = s:picture(size, at, if size.X > 6 then 14 else 90)
		local item = fill(gui, color)
		item.BackgroundTransparency = clear
		soften(item, true, GLOW)
		return item, part
	end
	local function hidden(size: Vector3, at: CFrame): BasePart
		local part = s:part(size, at, WHITE)
		part.Transparency = 1
		return part
	end

	----------------------------------------------------------------------
	-- The canyon, its sky and its light
	----------------------------------------------------------------------
	for _, wall in s.Walls do -- the closed room of the other scenes
		wall.Transparency = 1
	end
	AncientCanyon.finish()
	local troops = if army and not army.Used then army else startArmy()
	troops.Used = true
	while work(troops) do
	end

	-- This sky and air take the place of the world's own, only until the scene is over.
	local away: { Instance } = {}
	for _, item in Lighting:GetChildren() do
		if item:IsA("Sky") or item:IsA("Atmosphere") then
			table.insert(away, item)
			item.Parent = nil
		end
	end
	local sky = getSky()
	sky.Parent = Lighting
	local air = Instance.new("Atmosphere")
	air.Name = "AncientAir"
	air.Parent = Lighting
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name = "AncientTint"
	tint.Parent = Lighting
	local clouds = Workspace.Terrain:FindFirstChildOfClass("Clouds")
	local hadClouds = clouds ~= nil and clouds.Enabled
	if clouds then
		clouds.Enabled = false -- the clouds are on the picture of the sky
	end
	s.Folder.Destroying:Connect(function()
		for _, item in { sky, air, tint } :: { Instance } do
			item:Destroy()
		end
		for _, item in away do
			item.Parent = Lighting
		end
		if clouds then
			clouds.Enabled = hadClouds
		end
		clearArmy(troops)
	end)

	----------------------------------------------------------------------
	-- Particles
	----------------------------------------------------------------------
	-- Low graphics turns every emitter off. The ones with a Few still let out that many in a second, by hand.
	type Source = { Emitter: ParticleEmitter, Few: number, Owed: number, On: boolean }
	local sources: { Source } = {}
	local function emit(from: BasePart, few: number, look: { [string]: any }): Source
		local emitter = Instance.new("ParticleEmitter")
		emitter.LightInfluence, emitter.LightEmission = 0, 0
		for key, value in look do
			(emitter :: any)[key] = value
		end
		emitter.Enabled = false
		emitter.Parent = from
		local source = { Emitter = emitter, Few = few, Owed = 0, On = false }
		table.insert(sources, source)
		return source
	end
	local function turn(source: Source, isOn: boolean)
		source.On = isOn
		source.Emitter.Enabled = isOn and not isLow
	end
	local function burst(source: Source, count: number)
		source.Emitter:Emit(if isLow then math.ceil(count * 0.35) else count)
	end
	-- Points of time and value, and how much the value may differ
	local function curve(points: { { number } }): NumberSequence
		local keys = {}
		for index, point in points do
			keys[index] = NumberSequenceKeypoint.new(point[1], point[2], point[3] or 0)
		end
		return NumberSequence.new(keys)
	end
	local function colors(...: Color3): ColorSequence
		local list = { ... }
		local keys = {}
		for index, color in list do
			keys[index] = ColorSequenceKeypoint.new((index - 1) / (#list - 1), color)
		end
		return ColorSequence.new(keys)
	end
	-- One of the four clouds, that turns slowly
	local function cloud(look: { [string]: any }): { [string]: any }
		look.Texture, look.FlipbookLayout, look.FlipbookMode = SMOKE, Enum.ParticleFlipbookLayout.Grid2x2, Enum.ParticleFlipbookMode.Random
		look.FlipbookFramerate = NumberRange.new(0)
		look.FlipbookStartRandom = true
		look.Rotation, look.RotSpeed = NumberRange.new(0, 360), look.RotSpeed or NumberRange.new(-14, 14)
		return look
	end

	local windy: { Source } = {}
	local function addWind(from: BasePart, few: number, look: { [string]: any }, first: number?)
		local source = emit(from, few, look)
		turn(source, true)
		burst(source, first or 0) -- as if it had been there for a while
		table.insert(windy, source)
	end
	-- Dust hangs between the soldiers, and far away it hides the end of the canyon.
	for index, bank in { { -118, 14, 0.9 }, { -190, 20, 0.86 }, { -280, 26, 0.82 }, { -390, 36, 0.76 }, { -440, 40, 0.7 } } do
		addWind(hidden(V(170, 6, 26), C(0, AncientCanyon.Floor + bank[2] * 0.3, bank[1])), 1, cloud({
			Color = colors(rgb(236, 164, 116), rgb(176, 104, 88)),
			Size = curve({ { 0, bank[2] * 0.7, 4 }, { 1, bank[2] * 1.5, 6 } }),
			Transparency = curve({ { 0, 1 }, { 0.06, bank[3], 0.04 }, { 0.7, bank[3], 0.04 }, { 1, 1 } }),
			Lifetime = NumberRange.new(6, 9), Speed = NumberRange.new(1, 3), Rate = if index < 3 then 5 else 7,
			Acceleration = V(1.2, 0.2, 0), LightEmission = 0.1, SpreadAngle = V2(180, 10),
		}), 26)
	end
	-- Smoke rises from the fires behind the wall.
	for _, x in { -96, -44, 62, 128 } do
		addWind(hidden(V(9, 70, 9), C(x, AncientCanyon.Floor + 64, -500) * A(0, 0, -0.16)), 1, cloud({
			Color = colors(rgb(58, 38, 42), rgb(120, 76, 72)),
			Size = curve({ { 0, 14, 4 }, { 1, 40, 8 } }),
			Transparency = curve({ { 0, 1 }, { 0.05, 0.5, 0.1 }, { 0.6, 0.7 }, { 1, 1 } }),
			Lifetime = NumberRange.new(9, 12), Speed = NumberRange.new(4, 7), Rate = 1.6,
			Acceleration = V(1.6, 0, 0), SpreadAngle = V2(6, 6),
		}), 14)
	end
	-- Sand blows over the edge of his cliff, with embers in it.
	addWind(hidden(V(3, 2, 12), C(-15, 1, -1)), 4, cloud({
		Color = colors(rgb(255, 190, 140), rgb(190, 116, 92)), EmissionDirection = Enum.NormalId.Right,
		Size = curve({ { 0, 1.4, 0.5 }, { 1, 5, 1.5 } }),
		Transparency = curve({ { 0, 1 }, { 0.2, 0.84, 0.05 }, { 1, 1 } }),
		Lifetime = NumberRange.new(1.2, 2.2), Speed = NumberRange.new(12, 20), Rate = 16, SpreadAngle = V2(12, 6), LightEmission = 0.15,
	}))
	addWind(hidden(V(10, 8, 18), C(-9, 3, -8)), 5, {
		Texture = GLINT, Color = colors(rgb(255, 206, 130), rgb(255, 96, 40)), LightEmission = 1,
		Size = curve({ { 0, 0 }, { 0.2, 0.13, 0.06 }, { 1, 0 } }), Lifetime = NumberRange.new(2, 3.4), Speed = NumberRange.new(3, 7), Rate = 20,
		Acceleration = V(5, 1, 0), SpreadAngle = V2(50, 50), EmissionDirection = Enum.NormalId.Right,
	})

	-- Dust that the marching feet kick up, close to the camera
	local stompPart = hidden(V(34, 0.6, 26), FAR)
	addWind(stompPart, 5, cloud({
		Color = colors(rgb(214, 156, 116), rgb(150, 98, 82)), Size = curve({ { 0, 0.8, 0.3 }, { 1, 3.6, 1 } }),
		Transparency = curve({ { 0, 1 }, { 0.15, 0.72, 0.08 }, { 1, 1 } }), Lifetime = NumberRange.new(1, 1.8), Speed = NumberRange.new(1, 3), Rate = 34, SpreadAngle = V2(50, 50), Acceleration = V(1.5, 0.6, 0),
	}))
	-- Wind that can be seen: thin trails that race past in long curves.
	type Streak = { First: Attachment, Second: Attachment, Trail: Trail, Y: number, Z: number, Speed: number, Start: number, Wide: number }
	local streaks: { Streak } = {}
	local holder = hidden(V(1, 1, 1), C())
	local function addTrail(color: ColorSequence, clear: NumberSequence, life: number, light: number): (Attachment, Attachment, Trail)
		local first, second, trail = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Trail")
		first.Parent, second.Parent = holder, holder
		trail.Attachment0, trail.Attachment1 = first, second
		trail.Color, trail.Transparency, trail.Lifetime = color, clear, life
		trail.LightEmission, trail.LightInfluence, trail.FaceCamera = light, 0, true
		trail.WidthScale = NumberSequence.new(1, 0)
		trail.Parent = holder
		return first, second, trail
	end
	for index = 1, if isLow or isCalm then 0 else 9 do
		local first, second, trail = addTrail(ColorSequence.new(rgb(255, 236, 214)), curve({ { 0, 0.72 }, { 1, 1 } }), 0.32, 0.4)
		streaks[index] = { First = first, Second = second, Trail = trail, Y = random:NextNumber(-3, 8), Z = random:NextNumber(-30, -7), Speed = random:NextNumber(46, 74), Start = random:NextNumber(0, 1), Wide = random:NextNumber(0.02, 0.06) }
	end

	----------------------------------------------------------------------
	-- The Raging Fox, as big as it really is, with a few embers around it
	----------------------------------------------------------------------
	local foxPicture = pictures and pictures:FindFirstChild("GearGuardian")
	local beast: BeastIdles.Beast? = nil
	local foxModel: Model? = nil
	if foxPicture and foxPicture:IsA("Model") then
		local model = foxPicture:Clone()
		usePlainPicture(model)
		model:ScaleTo(model:GetScale() * FOX_SIZE)
		beast = BeastIdles.read(model) -- before its tag goes, which it needs
		for _, item in model:GetDescendants() do
			item:RemoveTag(BeastIdles.Tag)
			if item:IsA("Light") or item:IsA("ParticleEmitter") then
				item:Destroy()
			end
		end
		model.Parent = s.Folder
		foxModel = model
		model:PivotTo(ORIGIN * C(onGround(LEADERS.Fox.X, LEADERS.Fox.Z) + V(0, BODY * FOX_SIZE, 0)) * A(0, PI, 0))
	end
	local foxEmbers = hidden(V(7, 5, 6), C(onGround(LEADERS.Fox.X, LEADERS.Fox.Z) + V(0, 4, 0)))
	addWind(foxEmbers, 4, {
		Texture = GLINT, Color = colors(rgb(255, 214, 120), rgb(255, 120, 30)), LightEmission = 1,
		Size = curve({ { 0, 0 }, { 0.2, 0.4, 0.15 }, { 1, 0 } }), Lifetime = NumberRange.new(1, 1.8), Speed = NumberRange.new(1, 4), Rate = 14, Acceleration = V(2, 3, 0), SpreadAngle = V2(180, 180),
	})

	----------------------------------------------------------------------
	-- Him
	----------------------------------------------------------------------
	local hero: Model? = s.Hero
	local rig: Rig? = nil
	if hero then
		usePlainPicture(hero)
		rig = readRig(hero)
	end
	for part: BasePart, look: RevealStage.Look in s.Looks do
		part.Material, part.Color, part.CastShadow = look.Material, look.Color, true
	end
	local headAt = C(0, 4.5, 0)
	local function poseHero(limbs: Places, shift: Vector3?)
		local parts: { BasePart }, places: { CFrame } = {}, {}
		if rig then
			for _, piece in rig.Pieces do
				table.insert(parts, piece.Part)
				table.insert(places, getPlace(rig, piece, limbs) + (shift or Vector3.zero))
			end
		end
		s:moveAll(parts, places)
		headAt = C(0, BODY, 0) * limbs.Head
	end
	poseHero(getCalm(0))

	-- His own iris, cut out of the picture on his face and laid exactly over the painted one, so that it can
	-- glow. What is around it in his eye is black, so nobody sees the cut.
	local irisPart, irisGui = s:picture(IRIS.Size, FAR, 4800)
	local iris = Instance.new("ImageLabel")
	iris.BackgroundTransparency, iris.Size = 1, UDim2.fromScale(1, 1)
	iris.ImageRectOffset = V2(IRIS.U - IRIS.Radius, IRIS.V - IRIS.Radius) * IRIS.Pixels
	iris.ImageRectSize = V2(2, 2) * IRIS.Radius * IRIS.Pixels
	round(iris)
	for part in s.Looks do
		if part.Name == "Head" and part:IsA("MeshPart") and part.Transparency < 1 then
			iris.ImageContent = part.TextureContent
		end
	end
	soften(iris, true, { { 0, 0 }, { 0.9, 0 }, { 1, 1 } })
	-- It ends just above his lower eyelid, in thin upright strips. A light line is painted along that eyelid, and
	-- the glow would turn it white.
	local canvas = math.floor(irisGui.CanvasSize.X)
	irisGui.CanvasSize = V2(canvas, canvas) -- whole pixels, so nothing shows between two strips
	local top, seam = math.floor(canvas * 0.12), math.floor(canvas * GLOW_END[1].Y)
	local window = fill(irisGui, WHITE)
	window.BackgroundTransparency, window.ClipsDescendants = 1, true
	window.Position, window.Size = UDim2.fromOffset(0, top), UDim2.fromOffset(canvas, seam - top)
	iris.Position, iris.Size = UDim2.fromOffset(0, -top), UDim2.fromOffset(canvas, canvas)
	iris.Parent = window
	local scale = IRIS.Radius * 2 * IRIS.Pixels / canvas -- pixels of the picture for one of the canvas
	for left = math.floor(canvas * 0.06), math.floor(canvas * 0.94), 6 do
		local x, bottom = (left + 3) / canvas, seam
		for index = 2, #GLOW_END do
			local a, b = GLOW_END[index - 1], GLOW_END[index]
			if x >= a.X and x <= b.X then
				bottom = math.floor(canvas * mix(a.Y, b.Y, (x - a.X) / (b.X - a.X)))
			end
		end
		-- and it stays round
		bottom = math.min(bottom, math.floor(canvas * (0.5 + math.sqrt(0.47 ^ 2 - math.min(math.abs(x - 0.5), 0.47) ^ 2))))
		if bottom > seam then
			local strip = Instance.new("ImageLabel")
			strip.BackgroundTransparency, strip.BorderSizePixel = 1, 0
			strip.ImageContent = iris.ImageContent
			strip.ImageRectOffset = iris.ImageRectOffset + V2(left, seam) * scale
			strip.ImageRectSize = V2(6, bottom - seam) * scale
			strip.Position, strip.Size = UDim2.fromOffset(left, seam), UDim2.fromOffset(6, bottom - seam)
			strip.ImageTransparency = math.clamp((math.abs(x - 0.5) - 0.34) / 0.1, 0, 1) -- the glow is soft at the sides
			strip.Parent = irisGui
		end
	end
	-- and the line itself gets the black of the eyelid while his eye fills the picture
	local rimPart, rimGui = s:picture(LID.Size, FAR, 3000)
	rimGui.LightInfluence = 1
	for index = 2, #RIM do
		local a, b = RIM[index - 1] * rimGui.CanvasSize, RIM[index] * rimGui.CanvasSize
		local line = fill(rimGui, LASH)
		line.AnchorPoint = V2(0.5, 0.5)
		line.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
		local thick = mix(7, 14, math.min((index - 1) / 5, (#RIM + 1 - index) / 5, 1)) -- thinner at both ends
		line.Size = UDim2.fromOffset((b - a).Magnitude + thick * 0.7, thick)
		line.Rotation = math.deg(math.atan2(b.Y - a.Y, b.X - a.X))
		round(line)
	end
	-- Skin over the crease below, in thin upright strips that fade out on all sides
	local from, to = CREASE[1][1] - 0.04, CREASE[#CREASE][1] + 0.04
	for left = math.floor(from * rimGui.CanvasSize.X), math.floor(to * rimGui.CanvasSize.X), 4 do
		local x = left / rimGui.CanvasSize.X
		local index = 2
		while index < #CREASE and CREASE[index][1] < x do
			index += 1
		end
		local a, b = CREASE[index - 1], CREASE[index]
		local share = math.clamp((x - a[1]) / (b[1] - a[1]), 0, 1)
		local skin = fill(rimGui, WHITE)
		skin.Position = UDim2.new(0, left, mix(a[2], b[2], share) - 0.042, 0)
		skin.Size = UDim2.new(0, 4, 0.084, 0)
		local side = 1 - math.clamp(math.min(x - from, to - x) / 0.035, 0, 1)
		local gradient = Instance.new("UIGradient")
		gradient.Rotation = 90
		local above: Color3, below: Color3 = a[3]:Lerp(b[3], share), a[4]:Lerp(b[4], share)
		gradient.Color = ColorSequence.new(above, below)
		gradient.Transparency = curve({ { 0, 1 }, { 0.28, side }, { 0.72, side }, { 1, 1 } })
		gradient.Parent = skin
	end
	-- The light in it: a hot ring around the pupil, which stays dark
	local core = fill(irisGui, rgb(255, 96, 70))
	place(core, 0, -0.114, 0.62, 0.62)
	round(core)
	soften(core, true, { { 0, 1 }, { 0.2, 1 }, { 0.36, 0.1 }, { 0.62, 0.6 }, { 1, 1 } })
	-- and embers that drift up from his eye
	local sparks = emit(hidden(V(0.1, 0.03, 0.02), C(EYE + V(0, BODY + 1.4, -0.03))), 8, {
		Texture = GLINT, Color = colors(HOT, CRIMSON), LightEmission = 1, Size = curve({ { 0, 0 }, { 0.15, 0.004, 0.002 }, { 1, 0 } }),
		Lifetime = NumberRange.new(0.7, 1.5), Speed = NumberRange.new(0.05, 0.16), Rate = 26, SpreadAngle = V2(40, 40), Acceleration = V(0.03, 0.1, 0),
	})

	-- The lid is a row of thin strips of skin that hang down from the upper edge of the painted eye, with a line
	-- of lashes below. Lifting it shows the painted eye, and nothing else on his face changes. Returns a
	-- function that lifts it: open goes from 0 to 1.
	local STRIPS = 200
	local function getEdge(x: number, which: number): number
		for index = 2, #OUTLINE do
			local a, b = OUTLINE[index - 1], OUTLINE[index]
			if x <= b[1] then
				return mix(a[which], b[which], (x - a[1]) / (b[1] - a[1]))
			end
		end
		return OUTLINE[#OUTLINE][which]
	end
	local function addLid(isMirrored: boolean): BasePart
		local part, gui = s:picture(LID.Size, FAR, STRIPS * 5 / LID.Size.X) -- whole pixels for every strip
		gui.LightInfluence = 1
		for index = 1, STRIPS do
			local x = (index - 0.5) / STRIPS
			local along = (if isMirrored then STRIPS - index else index - 1) / STRIPS
			local top, bottom = getEdge(x, 2), getEdge(x, 3)
			local tall = bottom + 0.07 - top
			local skin = fill(gui, if x < 0.45 then LID_COLORS[1]:Lerp(LID_COLORS[2], x / 0.45) else LID_COLORS[2]:Lerp(LID_COLORS[3], (x - 0.45) / 0.55))
			skin.Position, skin.Size = UDim2.fromScale(along, top), UDim2.fromScale(1 / STRIPS, tall)
			-- It fades out below and at both ends, and above as well where there is no eyebrow.
			local side = 1 - math.min(x / 0.045, (1 - x) / 0.055, 1)
			local gradient = Instance.new("UIGradient")
			gradient.Rotation = 90
			gradient.Transparency = curve({ { 0, if x < 0.22 then 1 else side }, { 0.1, side }, { 1 - 0.07 / tall, side }, { 1, 1 } })
			gradient.Parent = skin
			local share = (x - LINE.From.X) / (LINE.To.X - LINE.From.X)
			if share > 0 and share < 1 then
				local lash = fill(gui, LASH)
				local bow = math.sin(share ^ 0.9 * PI)
				local thick = LINE.Thick * (0.25 + 0.75 * bow ^ 0.7)
				lash.ZIndex = 2
				lash.Position = UDim2.fromScale(along, mix(LINE.From.Y, LINE.To.Y, share) + LINE.Hang * bow - thick / 2)
				lash.Size = UDim2.fromScale(1 / STRIPS, thick)
			end
		end
		return part
	end
	local lidPart, otherPart = addLid(false), addLid(true)

	-- The flare of the eye: a soft light, a long streak and two rings. All of it is in front of his face.
	local flare, flarePart = glow(V2(1.5, 1.5), FAR, CRIMSON, 1)
	local heart, heartPart = glow(V2(0.42, 0.42), FAR, HOT, 1)
	local function addStreak(size: Vector2, color: Color3): ({ Frame }, BasePart)
		local part, gui = s:picture(size, FAR, 300)
		local items = {}
		for index = 1, 5 do -- thick and faint to thin and bright
			local item = fill(gui, color)
			place(item, 0, 0, 0.6 + index * 0.08, (6 - index) / 5)
			soften(item, false, { { 0, 1 }, { 0.35, 0.6 }, { 0.5, 0 }, { 0.65, 0.6 }, { 1, 1 } }, 0)
			items[index] = item
		end
		return items, part
	end
	-- power goes from 0 to 1.
	local function setStreak(items: { Frame }, power: number)
		for index, item in items do
			item.BackgroundTransparency = 1 - power * (0.1 + index * 0.16)
		end
	end
	local streak, streakPart = addStreak(V2(3.4, 0.07), CRIMSON)
	local spark, sparkPart = addStreak(V2(2, 0.022), HOT)
	local lamp = s:part(V(0.1, 0.1, 0.1), FAR, CRIMSON)
	lamp.Transparency = 1
	local red = Instance.new("PointLight")
	red.Color, red.Range, red.Brightness = rgb(255, 40, 40), 7, 0
	red.Parent = lamp

	-- Darkness around the picture, and red light that bleeds in from the side. It hangs in front of the camera,
	-- and is much bigger than the picture, so its edge stays out of sight when the camera shakes.
	local shadePart, shadeGui = s:picture(V2(8, 6), FAR, 60)
	local shade = fill(shadeGui, rgb(10, 2, 8))
	soften(shade, true, { { 0, 1 }, { 0.24, 0.96 }, { 0.42, 0.45 }, { 0.53, 0.08 }, { 1, 0 } })
	local veil = fill(shadeGui, rgb(0, 0, 0))
	veil.ZIndex = 5
	local bleed = fill(shadeGui, rgb(190, 10, 24))
	soften(bleed, false, { { 0, 0.3 }, { 0.24, 0.35 }, { 0.4, 0.86 }, { 0.55, 1 }, { 1, 1 } }, 0)
	----------------------------------------------------------------------
	-- The energy
	----------------------------------------------------------------------
	local surge: { Source } = {}
	local blast: { { Source: Source, Count: number } } = {}
	local function flame(look: { [string]: any }): { [string]: any }
		look.Texture, look.FlipbookLayout, look.FlipbookMode = FIRE, Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.Loop
		look.FlipbookFramerate, look.FlipbookStartRandom = NumberRange.new(16, 24), true
		look.Rotation, look.RotSpeed = NumberRange.new(-40, 40), NumberRange.new(-60, 60)
		return look
	end
	-- A calm aura (SenzTenBoi's request): dark and red flames rise from his whole body, from his legs to his hair.
	-- They are behind him and beside him, so his face and his armour stay clear. Nothing comes out of the ground.
	for _, body in {
		{ Size = V(1, 2.2, 1), At = V(-1.3, 1.8, 0.7), Big = 0.9, Rate = 9 },
		{ Size = V(1, 2.2, 1), At = V(1.3, 1.8, 0.7), Big = 0.9, Rate = 9 },
		{ Size = V(1.2, 1.8, 1), At = V(-1.9, 3.7, 0.8), Big = 1.05, Rate = 12 },
		{ Size = V(1.2, 1.8, 1), At = V(1.9, 3.7, 0.8), Big = 1.05, Rate = 12 },
		{ Size = V(2.6, 1, 0.8), At = V(0, 5.1, 1), Big = 0.95, Rate = 11 },
	} do
		local part = hidden(body.Size, C(body.At))
		table.insert(surge, emit(part, 3, flame({
			Color = colors(rgb(96, 8, 18), rgb(40, 2, 12), rgb(8, 0, 5)), ZOffset = -0.6,
			Size = curve({ { 0, 1.1 * body.Big, 0.3 }, { 0.35, 2.7 * body.Big, 0.5 }, { 1, 0.7 * body.Big, 0.3 } }),
			Transparency = curve({ { 0, 1 }, { 0.2, 0.35 }, { 0.6, 0.55 }, { 1, 1 } }), Rotation = NumberRange.new(-14, 14), RotSpeed = NumberRange.new(-16, 16),
			Lifetime = NumberRange.new(0.9, 1.5), Speed = NumberRange.new(0.8, 1.8), Rate = body.Rate, SpreadAngle = V2(14, 14), Acceleration = V(0.4, 1.8, 0),
		})))
		table.insert(surge, emit(part, 2, flame({
			Color = colors(rgb(236, 64, 50), rgb(186, 14, 28), rgb(64, 0, 14)), LightEmission = 0.5, ZOffset = -0.4,
			Size = curve({ { 0, 0.8 * body.Big, 0.2 }, { 0.3, 1.6 * body.Big, 0.4 }, { 1, 0.4 * body.Big, 0.1 } }),
			Transparency = curve({ { 0, 1 }, { 0.18, 0.4 }, { 0.55, 0.58 }, { 1, 1 } }), Rotation = NumberRange.new(-12, 12), RotSpeed = NumberRange.new(-14, 14),
			Lifetime = NumberRange.new(0.7, 1.2), Speed = NumberRange.new(1, 2.2), Rate = body.Rate * 0.75, SpreadAngle = V2(10, 10), Acceleration = V(0.4, 2.2, 0),
		})))
	end
	-- Fire circles all the way around him too (SenzTenBoi's request). Each flame flies on its own way around him and
	-- leaves fire and smoke in the air: high behind him, and low and thin in front of him, so nothing covers him.
	type Comet = { Part: BasePart, Fires: { { Source: Source, Few: number, Rate: number } }, IsThin: boolean, Glow: PointLight?, Phase: number, Speed: number, Radius: number, High: number, Tilt: number }
	local comets: { Comet } = {}
	for _, look in {
		{ Phase = 0.4, Speed = 1.5, Radius = 3.7, High = 1.9, Tilt = 1.65 },
		{ Phase = 0.4 + PI, Speed = 1.5, Radius = 4, High = 2.4, Tilt = 2.1 },
	} do
		local count = if isLow then 5 else 13
		for index = 1, count do
			local share = 1 - (index - 1) / count -- 1 at its head, and thinner towards its end
			local part = hidden(V(0.35, 0.35, 0.35), FAR)
			local smoke = emit(part, 4, flame({
				Color = colors(rgb(104, 10, 18), rgb(42, 3, 12), rgb(8, 0, 4)),
				Size = curve({ { 0, 0.5 * share, 0.1 }, { 0.3, 1.5 * share, 0.3 }, { 1, 0.5 * share, 0.2 } }),
				Transparency = curve({ { 0, 0.6 }, { 0.2, 0.35 }, { 0.6, 0.6 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.45, 0.8), Speed = NumberRange.new(0.2, 0.9), Rate = 10, SpreadAngle = V2(180, 180), Acceleration = V(0, 2.4, 0),
			}))
			local fire = emit(part, 6, flame({
				Color = colors(rgb(255, 156, 100), rgb(236, 40, 34), rgb(90, 0, 14)), LightEmission = 0.7, ZOffset = 0.05,
				Size = curve({ { 0, 0.35 * share, 0.1 }, { 0.3, 0.95 * share, 0.2 }, { 1, 0.2 * share, 0.1 } }),
				Transparency = curve({ { 0, 0.25 }, { 0.4, 0.3 }, { 1, 1 } }),
				Lifetime = NumberRange.new(0.35, 0.6), Speed = NumberRange.new(0.1, 0.6), Rate = 13, SpreadAngle = V2(180, 180), Acceleration = V(0, 2, 0),
			}))
			local fires = {}
			for _, source in { smoke, fire } do
				table.insert(surge, source)
				table.insert(fires, { Source = source, Few = source.Few, Rate = source.Emitter.Rate })
			end
			local passing: PointLight? = nil
			if index == 2 then -- it lights the rock and his sides while it passes
				local light = Instance.new("PointLight")
				light.Color, light.Range, light.Brightness = rgb(255, 70, 40), 7, 0
				light.Parent = part
				passing = light
			end
			table.insert(comets, { Part = part, Fires = fires, IsThin = false, Glow = passing, Phase = look.Phase - (1 - share) * 2.3, Speed = look.Speed, Radius = look.Radius, High = look.High + (1 - share) * 0.4, Tilt = look.Tilt })
		end
	end
	-- Glowing splinters rise around him in a wide spiral, and get smaller until they are gone.
	type Splinter = { Part: BasePart, Phase: number, Start: number, Radius: number, Long: number, Size: number }
	local splinters: { Splinter } = {}
	for index = 1, if isCalm then 0 elseif isLow then 10 else 34 do
		splinters[index] = {
			Part = s:part(V(0.05, 0.05, 0.05), FAR, rgb(255, random:NextInteger(28, 70), 26), "Neon", Enum.PartType.CornerWedge),
			Phase = random:NextNumber(0, 2 * PI), Start = random:NextNumber(0, 1), Radius = random:NextNumber(2.9, 5.2), Long = random:NextNumber(2.2, 3.8), Size = random:NextNumber(0.06, 0.13),
		}
	end
	-- and a soft red glow behind him, that breathes slowly
	local auraPart, auraGui = s:picture(V2(12, 13), FAR, 30)
	local aura = fill(auraGui, rgb(226, 24, 34))
	aura.BackgroundTransparency = 1
	soften(aura, true, { { 0, 0.35 }, { 0.3, 0.55 }, { 0.6, 0.82 }, { 1, 1 } })
	table.insert(surge, emit(hidden(V(12, 7, 9), C(0, 4, 2)), 6, {
		Texture = GLINT, Color = colors(rgb(255, 190, 130), rgb(255, 70, 40)), LightEmission = 1, Size = curve({ { 0, 0 }, { 0.15, 0.13, 0.06 }, { 1, 0 } }),
		Lifetime = NumberRange.new(1.6, 3), Speed = NumberRange.new(0.5, 1.6), Rate = 12, SpreadAngle = V2(180, 180), Acceleration = V(0.8, 1.6, 0),
	}))
	table.insert(surge, emit(hidden(V(18, 0.5, 4), C(0, 0.5, 5)), 2, cloud({
		Color = colors(rgb(150, 96, 88), rgb(70, 44, 54)), Size = curve({ { 0, 2.5, 0.6 }, { 1, 7, 1.5 } }),
		Transparency = curve({ { 0, 1 }, { 0.25, 0.78, 0.05 }, { 1, 1 } }), Lifetime = NumberRange.new(2.4, 3.6), Speed = NumberRange.new(1, 2.5), Rate = 7, Acceleration = V(2, 0.3, 0), ZOffset = -1,
	})))

	-- The first moment: a ring runs over the ground and one into the air, and dust rolls away from him.
	local flat = hidden(V(0.2, 0.2, 0.2), C(0, 0.5, 0))
	local function addWave(look: { [string]: any }, count: number)
		look.Texture, look.LightEmission, look.Speed = RING, 0.9, look.Speed or NumberRange.new(0.01)
		look.Rotation = NumberRange.new(0, 360)
		table.insert(blast, { Source = emit(flat, 1, look), Count = count })
	end
	addWave({ Color = ColorSequence.new(rgb(230, 120, 96)), Size = curve({ { 0, 1 }, { 0.4, 26 }, { 1, 44 } }), Transparency = curve({ { 0, 0.45 }, { 0.4, 0.7 }, { 1, 1 } }), Lifetime = NumberRange.new(0.9), Orientation = Enum.ParticleOrientation.VelocityPerpendicular, SpreadAngle = V2(0, 0) }, 1)
	for side = -1, 1, 2 do
		-- It rolls to both sides, and never over the camera.
		local source = emit(hidden(V(1, 1, 5), C(side * 2, 0.8, 1)), 2, cloud({
			Color = colors(rgb(190, 120, 110), rgb(78, 48, 60)), EmissionDirection = if side > 0 then Enum.NormalId.Right else Enum.NormalId.Left,
			Size = curve({ { 0, 2, 0.6 }, { 1, 9, 2 } }), Transparency = curve({ { 0, 0.35 }, { 0.5, 0.6 }, { 1, 1 } }),
			Lifetime = NumberRange.new(0.8, 1.5), Speed = NumberRange.new(16, 40), Drag = 2.4, SpreadAngle = V2(12, 24), Acceleration = V(0, 2, 0), RotSpeed = NumberRange.new(-60, 60),
		}))
		table.insert(blast, { Source = source, Count = 18 })
	end
	table.insert(blast, { Source = emit(hidden(V(1, 1, 1), C(0, 3, 0)), 1, {
		Texture = EMBERS, Color = colors(WHITE, CRIMSON), LightEmission = 1, Size = curve({ { 0, 1.4, 0.5 }, { 1, 0 } }), Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(18, 48), SpreadAngle = V2(180, 180), Drag = 2, Orientation = Enum.ParticleOrientation.VelocityParallel,
	}), Count = 14 })

	-- Broken rock circles around him too, real rocks in the colour of the cliff.
	type Stone = { Part: BasePart, Phase: number, Radius: number, Speed: number, High: number, Tilt: number, Turn: Vector3 }
	local stones: { Stone } = {}
	for index = 1, if isCalm then 0 elseif isLow then 7 else 18 do
		local size = if index % 5 == 0 then random:NextNumber(0.55, 0.75) else random:NextNumber(0.16, 0.42)
		local shape = V(random:NextNumber(0.8, 1.35), random:NextNumber(0.6, 1), random:NextNumber(0.7, 1.1))
		local part = s:part(shape * size, FAR, ROCK, "Flat")
		Models.dress(part, "Boulder", ROCK)
		local high = random:NextNumber(1.8, 3.6)
		stones[index] = {
			Part = part, Phase = index * 2.4, Radius = random:NextNumber(4.2, 6.2), Speed = random:NextNumber(0.45, 0.8),
			High = high, Tilt = high - random:NextNumber(0.25, 0.7), Turn = V(random:NextNumber(-2, 2), random:NextNumber(-2, 2), random:NextNumber(-2, 2)),
		}
	end
	-- The light of it all, on him and on the rock
	local lights: { { Light: PointLight, Power: number, Phase: number } } = {}
	for index, look in { { V(0, 3, 3.4), rgb(255, 60, 44), 0.45, 11 } } do
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = look[2] :: Color3, look[4] :: number, 0
		light.Parent = hidden(V(0.2, 0.2, 0.2), C(look[1] :: Vector3))
		lights[index] = { Light = light, Power = look[3] :: number, Phase = index * 2 }
	end

	----------------------------------------------------------------------
	-- What moves in the sky
	----------------------------------------------------------------------
	-- Banks of cloud drift past, far behind the fortress and behind him.
	local function addClouds(at: Vector3, size: Vector3, tone: ColorSequence, wide: number, clear: number)
		local source = emit(hidden(size, C(at)), 1, cloud({
			Color = tone, Size = curve({ { 0, wide, wide * 0.3 }, { 1, wide * 1.25, wide * 0.3 } }), Squash = curve({ { 0, -0.45 }, { 1, -0.45 } }),
			Transparency = curve({ { 0, 1 }, { 0.12, clear, 0.06 }, { 0.85, clear, 0.06 }, { 1, 1 } }), Rotation = NumberRange.new(-8, 8), RotSpeed = NumberRange.new(-1, 1),
			Lifetime = NumberRange.new(14, 20), Speed = NumberRange.new(0.01), Rate = 1.2, Acceleration = V(0.7, 0, 0), LightEmission = 0.12,
		}))
		source.Emitter.Rotation, source.Emitter.RotSpeed = NumberRange.new(-8, 8), NumberRange.new(-1, 1)
		turn(source, true)
		burst(source, 18)
	end
	addClouds(V(-150, 104, -640), V(200, 26, 20), colors(rgb(255, 206, 158), rgb(206, 138, 120)), 74, 0.42)
	addClouds(V(170, 118, -640), V(200, 30, 20), colors(rgb(255, 200, 150), rgb(196, 126, 116)), 80, 0.42)
	addClouds(V(0, 58, -600), V(420, 12, 20), colors(rgb(255, 184, 136), rgb(214, 134, 112)), 56, 0.6)
	addClouds(V(-150, 60, 300), V(230, 50, 20), colors(rgb(148, 62, 58), rgb(74, 30, 44)), 78, 0.4)
	addClouds(V(170, 74, 300), V(230, 50, 20), colors(rgb(140, 56, 56), rgb(70, 28, 42)), 78, 0.4)
	addClouds(V(0, 14, 310), V(420, 14, 20), colors(rgb(170, 74, 62), rgb(84, 34, 46)), 60, 0.4)
	-- Rays of the low sun
	for index = 1, if isLow then 0 else 6 do
		local ray = Instance.new("Beam")
		local first, second = Instance.new("Attachment"), Instance.new("Attachment")
		first.Parent, second.Parent = holder, holder
		first.WorldPosition = ORIGIN * V(137, 78, -620) -- where the sun is on the picture of the sky
		second.WorldPosition = ORIGIN * V(-230 + index * 66, -40, -300 - (index % 3) * 40)
		ray.Attachment0, ray.Attachment1, ray.FaceCamera, ray.Segments = first, second, true, 1
		ray.Width0, ray.Width1 = 8, 40 + (index % 3) * 16
		ray.Color, ray.LightEmission, ray.LightInfluence = ColorSequence.new(rgb(255, 208, 150)), 0.8, 0
		ray.Transparency = curve({ { 0, 0.86 }, { 0.5, 0.93 }, { 1, 1 } })
		ray.Parent = holder
	end
	-- The moon behind him, after SenzTenBoi's own drawing: hot in the middle, with three black rings and nine
	-- commas on them. It is drawn from simple shapes, over the craters of Roblox's own moon.
	local halo, haloPart = glow(V2(300, 300), FAR, rgb(255, 60, 48), 0.45)
	halo.ZIndex = 1
	local moonPart, moonGui = s:picture(V2(118, 118), FAR, 7)
	moonGui.MaxDistance = 2000
	local function addDisc(parent: Instance, color: Color3, x: number, y: number, size: number, layer: number): Frame
		local item = Instance.new("Frame")
		item.AnchorPoint, item.Position, item.Size = V2(0.5, 0.5), UDim2.fromScale(x, y), UDim2.fromScale(size, size)
		item.BackgroundColor3, item.BorderSizePixel, item.ZIndex = color, 0, layer
		round(item)
		item.Parent = parent
		return item
	end
	local INK = rgb(34, 8, 12)
	addDisc(moonGui, rgb(200, 34, 30), 0.5, 0.5, 1, 1)
	local craters = Instance.new("ImageLabel")
	craters.Size, craters.BackgroundTransparency, craters.Image = UDim2.fromScale(1, 1), 1, "rbxasset://sky/moon.jpg"
	craters.ImageRectOffset, craters.ImageRectSize = V2(12, 10), V2(106, 107) -- without the black around it
	craters.ImageColor3, craters.ImageTransparency, craters.ZIndex = rgb(255, 76, 58), 0, 2
	round(craters)
	craters.Parent = moonGui
	local spots = craters:Clone() -- once more, turned and darker, for the deep red patches
	spots.Rotation, spots.ImageColor3, spots.ImageTransparency = 140, rgb(178, 14, 18), 0.5
	spots.Parent = moonGui
	soften(addDisc(moonGui, rgb(255, 122, 104), 0.5, 0.5, 1, 3), true, { { 0, 1 }, { 0.72, 1 }, { 0.92, 0.62 }, { 1, 0.4 } }, 0)
	soften(addDisc(moonGui, rgb(255, 176, 112), 0.53, 0.56, 0.86, 3), true, { { 0, 0.35 }, { 0.45, 0.62 }, { 1, 1 } }, 0)
	soften(addDisc(moonGui, rgb(255, 250, 214), 0.515, 0.51, 0.42, 4), true, { { 0, 0 }, { 0.4, 0.12 }, { 0.72, 0.6 }, { 1, 1 } }, 0)
	soften(addDisc(moonGui, rgb(255, 238, 214), 0.43, 0.835, 0.2, 4), true, { { 0, 0.05 }, { 0.2, 0.45 }, { 1, 1 } }, 0)
	local signs = Instance.new("Frame") -- turns slowly
	signs.AnchorPoint, signs.Position, signs.Size = V2(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1, 1)
	signs.BackgroundTransparency, signs.ZIndex = 1, 5
	signs.Parent = moonGui
	addDisc(signs, INK, 0.5, 0.5, 0.086, 6)
	-- How far from the middle, how thick, how big its commas are, and where the first one is
	for _, ring in { { 0.122, 0.006, 0.066, 0 }, { 0.275, 0.011, 0.078, 60 }, { 0.403, 0.012, 0.1, 0 } } do
		local circle = addDisc(signs, INK, 0.5, 0.5, ring[1] * 2, 6)
		circle.BackgroundTransparency = 1
		local line = Instance.new("UIStroke")
		line.Color, line.Thickness = INK, ring[2] * 118 * 7
		line.Parent = circle
		for index = 0, 2 do
			local angle = math.rad(ring[4] + index * 120)
			local out, along = V2(math.sin(angle), -math.cos(angle)), V2(math.cos(angle), math.sin(angle)) -- clockwise
			local at, half = V2(0.5, 0.5) + out * ring[1], ring[3] / 2
			addDisc(signs, INK, at.X, at.Y, ring[3], 7)
			for step = 1, 18 do -- the tail bends outwards, and gets thinner
				local share = step / 18
				local first, middle, last = out * 0.3 - along * 0.2, out * 1.2 - along * 0.1, out * 1.45 + along * 1.35
				local spot = at + (first:Lerp(middle, share)):Lerp(middle:Lerp(last, share), share) * half
				addDisc(signs, INK, spot.X, spot.Y, ring[3] * mix(0.8, 0.05, share ^ 0.8), 7)
			end
		end
	end
	local rim = Instance.new("UIStroke")
	rim.Color, rim.Thickness, rim.Transparency = rgb(70, 10, 16), 3, 0.2
	rim.Parent = craters
	-- Crows. They circle over the army, and fly up behind him at the end.
	type Crow = { Body: BasePart, Wings: { BasePart }, Phase: number, Spread: Vector3, Beat: number }
	local crows: { Crow } = {}
	for index = 1, if isLow then 10 else 30 do
		local body = s:part(V(0.42, 0.4, 1.7), FAR, rgb(12, 9, 14), nil, Enum.PartType.Block)
		local shape = Instance.new("SpecialMesh")
		shape.MeshType = Enum.MeshType.Sphere
		shape.Parent = body
		local wings = {}
		for side = 1, 2 do
			wings[side] = s:part(V(0.09, 1, 2), FAR, rgb(12, 9, 14), nil, Enum.PartType.Wedge)
		end
		for _, part in { body, wings[1], wings[2] } do
			part.Material, part.CastShadow = Enum.Material.Neon, false -- dark neon has no light side, so they stay silhouettes
		end
		crows[index] = { Body = body, Wings = wings, Phase = random:NextNumber(0, 1), Beat = random:NextNumber(2.2, 3.4), Spread = V(random:NextNumber(-1, 1), random:NextNumber(0, 1), random:NextNumber(0, 1)) }
	end
	-- Where a crow is, and how big
	local function flyCrow(crow: Crow, index: number, now: number, at: CFrame, size: number, parts: { BasePart }, places: { CFrame })
		local flap = math.sin((now * crow.Beat + crow.Phase) * 2 * PI) * 0.75 + 0.15
		crow.Body.Size = V(0.42, 0.4, 1.7) * size
		table.insert(parts, crow.Body)
		table.insert(places, at)
		for side, wing in crow.Wings do
			local out = if side == 1 then 1 else -1
			wing.Size = V(0.09, 1, 2) * size
			table.insert(parts, wing)
			-- The thin end of the wedge is the tip of the wing.
			table.insert(places, at * A(0, 0, out * flap) * C(out * 1.1 * size, 0, 0) * A(0, -out * PI / 2, 0) * A(0, 0, PI / 2))
		end
	end

	----------------------------------------------------------------------
	-- What happens when
	----------------------------------------------------------------------
	s:at(1, function()
		if early then
			early:Destroy()
			early = nil
		end
	end)
	s:say(0.35, "Hundreds came to stop him.")
	s:say(GROUND + 0.7, "He came alone.")
	s:say(LEAD + 2.3, "")
	s:say(CLOSE, "")
	s:cue(LEAD + 0.7, "Brace")
	for index = 0, 4 do
		s:cue(GROUND + 0.1 + index * 0.75, "Step")
	end
	s:cue(CLOSE, "Hush")
	for beat = 0, 2 do
		s:cue(CLOSE + 0.35 + beat * 1.1, "Heart")
	end
	s:cue(AWAKE, "EyeOpens")
	-- Dust in front of his face. It almost stops when everything goes quiet.
	local motes = emit(hidden(V(1.6, 1.4, 0.5), C(0, 4.9, -1.5)), 6, {
		Texture = GLINT, Color = colors(rgb(255, 214, 190), rgb(220, 90, 80)), LightEmission = 0.8, Size = curve({ { 0, 0 }, { 0.2, 0.005, 0.003 }, { 1, 0 } }),
		Lifetime = NumberRange.new(2, 4), Speed = NumberRange.new(0.05, 0.4), Rate = 50, SpreadAngle = V2(180, 180), Acceleration = V(0, -0.2, 0),
	})
	s:at(CLOSE - 1.5, function()
		turn(motes, true)
	end)
	s:at(CLOSE, function()
		for _, source in windy do
			turn(source, false)
			source.Emitter:Clear()
		end
		motes.Emitter.TimeScale = 0.12
	end)
	s:at(AWAKE, function()
		motes.Emitter.TimeScale = 1
		turn(motes, false)
		turn(sparks, true)
	end)
	s:at(TIME, function()
		turn(sparks, false)
		for _, source in surge do
			source.Emitter.TimeScale = 0.7 -- heavy and slow, like something very big
			turn(source, true)
		end
		for _, item in blast do
			burst(item.Source, item.Count)
		end
	end)

	local turns = 0
	local drawn = 0 -- frames of his face
	local before = 0
	return function(t, r)
		local T = t + (r or 0)
		local isWide = t < CLOSE
		local isFace = not isWide and not r
		local passed = math.clamp(T - before, 0, 0.1)
		before = T
		if isLow then
			for _, source in sources do
				if source.On then
					source.Owed += source.Few * passed
					if source.Owed >= 1 then
						source.Emitter:Emit(math.floor(source.Owed))
						source.Owed %= 1
					end
				end
			end
		end

		-- Sunset over the army, and a dark red storm once it breaks loose
		s:setLight({
			ClockTime = AncientCanyon.Sun.Clock,
			GeographicLatitude = AncientCanyon.Sun.Latitude,
			Brightness = if isWide then 4.2 elseif r then 1.5 else 0.5,
			ExposureCompensation = if isWide then 0.3 else 0,
			Ambient = if isWide then rgb(74, 66, 84) elseif r then rgb(66, 48, 62) else rgb(104, 62, 66),
			OutdoorAmbient = if isWide then rgb(158, 140, 146) elseif r then rgb(92, 66, 80) else rgb(104, 62, 66),
			ColorShift_Top = if isWide then rgb(70, 34, 4) elseif r then rgb(60, 24, 6) else rgb(80, 10, 10),
			EnvironmentDiffuseScale = if isWide then 0.2 else 0.1,
			EnvironmentSpecularScale = 0.15,
		})
		air.Density, air.Offset = if isWide then 0.26 elseif r then 0.2 else 0, 0.12
		air.Haze, air.Glare = if isWide then 1.3 elseif r then 1 else 0, if isWide then 0.5 else 0
		air.Color, air.Decay = if r then rgb(176, 74, 58) else rgb(255, 196, 140), if r then rgb(84, 26, 40) else rgb(172, 112, 92)
		tint.Contrast = if isWide then 0.08 else 0.14
		tint.Saturation = if isFace then -0.1 elseif isWide then 0.1 else 0.08
		tint.TintColor = if r then rgb(255, 232, 222) elseif isWide then rgb(255, 246, 236) else WHITE

		-- The whole army walks towards him until the camera is on his eye.
		local isGround = isWide and t >= GROUND
		local walked = if isCalm then 0 else math.max(t - MARCH, 0) * SPEED
		if isWide then
			local parts: { BasePart }, places: { CFrame } = {}, {}
			local step = t * PACE
			turns += 1
			for number, soldier in troops.Moving do
				-- Only those close to the camera move in every frame. Nobody can see that with the others.
				local wait: number
				if isGround then
					if soldier.Depth > 1 then
						continue -- behind the camera
					end
					wait = if math.abs(soldier.X - 19.4) < 13 then 1 else 3
				else
					wait = if soldier.Depth == 0 then 2 else 4
				end
				if (number + turns) % wait ~= 0 then
					continue
				end
				local at = C(onGround(soldier.X, soldier.Z + walked)) * A(0, soldier.Turn, 0)
				local body = soldier.Body
				local pose = if isCalm then body.Ready else body.March[math.floor(((step + soldier.Phase * 0.07) % 1) * FRAMES) + 1]
				local last = #body.Ready
				for index, part in soldier.Parts do
					table.insert(parts, part)
					table.insert(places, at * pose[if part.Name == "Spear" then last else index])
				end
			end
			for _, banner in troops.Banners do
				local swing = if isCalm then 0 else math.sin(t * 2.4 + banner.Phase)
				local at = C(onGround(banner.X, banner.Z + walked))
				table.insert(parts, banner.Cloth)
				table.insert(places, at * C(1.7, 12, 0) * A(0.08 + swing * 0.07, swing * 0.2, swing * 0.05))
				table.insert(parts, banner.Pole)
				table.insert(places, at * C(0, 8.5, 0))
			end
			s:moveAll(parts, places)
			-- The fox trots in front of them, just as fast. Its legs go in pairs, across from each other.
			if foxModel then
				local isWalking = walked > 0
				local hop = if isWalking then math.abs(math.sin(step * 2 * PI)) * 0.2 else 0
				local at = onGround(LEADERS.Fox.X, LEADERS.Fox.Z + walked)
				foxModel:PivotTo(ORIGIN * C(at + V(0, BODY * FOX_SIZE + hop, 0)) * A(0, PI, 0))
				s:move(foxEmbers, C(at + V(0, 4, 0)))
				if beast then
					BeastIdles.pose(beast, if isCalm then 0 else t, if isWalking then 0 else 1)
					if isWalking then
						for index, leg in FOX_LEGS do
							local phase = step * 2 * PI + (if index % 2 == 0 then PI else 0)
							for name, angle in { [`{leg[1]}UpperLeg_{leg[2]}`] = math.sin(phase) * 0.42, [`{leg[1]}LowerLeg_{leg[2]}`] = math.max(math.cos(phase), 0) * -0.7 } do
								local rest = beast.Rest[name]
								for _, bone in beast.Bones[name] or {} do
									bone.Transform = rest.Back * A(angle, 0, 0) * rest.Axes
								end
							end
						end
					end
				end
			end
			s:move(stompPart, if isGround then C(onGround(10, FRONT + walked)) else FAR)
			for _, streak in streaks do
				local share = (t * streak.Speed / 90 + streak.Start) % 1
				local x = share * 90 - 42
				streak.Trail.Enabled = share > 0.05 and share < 0.97
				if share < 0.05 then
					streak.Trail:Clear()
				end
				local at = ORIGIN * V(x, streak.Y + math.sin(x * 0.11 + streak.Start * 9) * 1.2, streak.Z + math.sin(x * 0.07 + streak.Start * 5) * 2)
				streak.First.WorldPosition, streak.Second.WorldPosition = at + V(0, streak.Wide, 0), at - V(0, streak.Wide, 0)
			end
		elseif troops.Folder.Parent then
			for _, streak in streaks do
				streak.Trail:Destroy()
			end
			table.clear(streaks)
			troops.Folder.Parent = nil
		end

		-- Him
		local power = if r then ramp(r, 0, 0.5) else 0
		if r then
			-- A short and pale flash, instead of the one in the colour of his rarity: that would hide the energy.
			s.Flash, s.FlashColor = math.min(s.Flash, 0.4 * fade(r, 9)), rgb(255, 196, 176)
		end
		-- Seen from the ground he stands closer to the edge.
		poseHero(if r then getCrossed(if isCalm then 0 else T * 0.7) else getCalm(if isCalm then 0 else T * 0.7), if isGround then V(0, -1.4, -2.2) else nil)

		-- His eyes are closed until the cut.
		local since = T - OPENS
		local open = if since > 0 then 1 else 0
		local awake = T - AWAKE
		local face = headAt * C(EYE)
		s:move(lidPart, if isWide or since > 0 then FAR else headAt * C(LID.At + V(0, 0, -0.07)) * SLANT * C(0, 0, 0.1))
		s:move(otherPart, if isWide or since > 0 then FAR else headAt * C(LID.At * V(-1, 1, 1) + V(0, 0, -0.07)) * SLANT:Inverse() * C(0, 0, 0.1))
		-- The glow is in his iris as soon as the eye opens, and then breathes slowly. The iris is already
		-- there behind the closed lids, because Roblox draws a new picture a moment late.
		s:move(irisPart, if t >= CLOSE then headAt * C(EYE + V(0, 0, if r then -0.02 else -0.05)) * SLANT * C(0, 0, 0.1) else FAR)
		s:move(rimPart, if t >= CLOSE and not r then headAt * C(LID.At + V(0, 0, -0.045)) * SLANT * C(0, 0, 0.1) else FAR)
		local lit = ramp(since, OPENING * 0.2, OPENING * 1.15)
		local breath = if isCalm then 0 else math.sin(T * 2.6) * 0.12
		irisGui.Brightness = 1 + lit * (2.6 + breath * 4)
		core.BackgroundTransparency = 1 - lit * (0.8 + breath)

		-- The flare hangs in front of the eye, turned to the camera.
		local burst = ramp(since, 0, OPENING) * (if awake > 0 then 0.3 + 0.7 * fade(awake, 1.3) else 1)
		local stay = lit * (if r then 0.4 else 0.3 + breath)
		local eye: CFrame = s.Camera
		local toEye = (eye.Position - face.Position).Unit
		local facing = CFrame.lookAt(face.Position + toEye * (if r then 0.5 else 0.12), eye.Position)
		flare.BackgroundTransparency = 1 - math.max(burst * 0.2, stay * (if r then 0.6 else 0.35))
		heart.BackgroundTransparency = 1 - burst * 0.22
		setStreak(streak, burst * 0.22)
		setStreak(spark, burst * 0.16)
		local long = if r then 0 else ramp(since, OPENING * 0.4, OPENING * 1.1) * (0.4 + 0.6 * burst)
		streakPart.Size, sparkPart.Size = V(math.max(3.4 * long, 0.05), if r then 0.14 else 0.07, 0.05), V(math.max(2 * long, 0.05), 0.022, 0.05)
		flarePart.Size = if r then V(1, 1, 0.05) else V(1.5, 1.5, 0.05)
		local isLit = since > 0
		s:move(flarePart, if isLit then facing else FAR)
		s:move(heartPart, if isLit and burst > 0.02 then facing * C(0, 0, -0.01) else FAR)
		s:move(streakPart, if isLit then facing * C(0, 0, -0.015) else FAR)
		s:move(sparkPart, if isLit and burst > 0.02 then facing * C(0, 0, -0.02) else FAR)
		s:move(lamp, headAt * C(EYE + V(0.45, 0.05, -0.7)))
		red.Brightness = if isLow or isWide then 0 elseif since > 0 then mix(0.85, if r then 0.4 else 0.7, open) + 1.5 * burst else 0.5 + 0.35 * ramp(t, CLOSE, OPENS)
		-- The energy
		local parts: { BasePart }, places: { CFrame } = {}, {}
		if r then
			-- Everything swirls out from him in the first moment, and then keeps circling, low in front of him.
			local size = 1 - math.exp(r * -3.2) * 0.85
			local turned = r + (1 - math.exp(r * -2)) * 1.6
			for _, stone in stones do
				local around = stone.Phase + turned * stone.Speed
				local radius = stone.Radius * size
				table.insert(parts, stone.Part)
				table.insert(places, C(math.sin(around) * radius, stone.High + stone.Tilt * math.cos(around) + math.sin(r * 1.3 + stone.Phase) * 0.12, math.cos(around) * radius) * A(stone.Turn.X * r * 0.5 + stone.Phase, stone.Turn.Y * r * 0.5, stone.Turn.Z * r * 0.5))
			end
			local flown = if isCalm then 1.2 else turned
			for _, comet in comets do
				local around = comet.Phase + flown * comet.Speed
				local radius = comet.Radius * size
				table.insert(parts, comet.Part)
				table.insert(places, C(math.sin(around) * radius, comet.High + comet.Tilt * math.cos(around), math.cos(around) * radius))
				local isThin = math.cos(around) < -0.45
				if isThin ~= comet.IsThin then
					comet.IsThin = isThin
					for _, item in comet.Fires do
						local share = if isThin then 0.3 else 1
						item.Source.Few, item.Source.Emitter.Rate = item.Few * share, item.Rate * share
					end
				end
				if comet.Glow then
					comet.Glow.Brightness = 0.9 * power
				end
			end
			for _, splinter in splinters do
				local share = (r / splinter.Long + splinter.Start) % 1
				local around = splinter.Phase + share * 2.6
				local wide = splinter.Size * math.min(share * 6, 1) * (1 - share) * power
				splinter.Part.Size = V(math.max(wide, 0.01), math.max(wide * 2.4, 0.01), math.max(wide * 0.7, 0.01))
				-- They rise high behind him, and stay low in front of him.
				local rise = share ^ 1.2 * (4.2 + 3 * math.cos(around))
				table.insert(parts, splinter.Part)
				table.insert(places, C(math.sin(around) * splinter.Radius * size, 0.3 + rise, math.cos(around) * splinter.Radius * size) * A(r * 2 + splinter.Phase, splinter.Phase * 3 + r, 0.4))
			end
		end
		s:moveAll(parts, places)
		if r then
			local middle = V(0, 3.6, 0)
			local away = ((s.Camera :: CFrame).Position - middle).Unit
			s:move(auraPart, CFrame.lookAt(middle - away * 2.2, middle))
			aura.BackgroundTransparency = 1 - ramp(r, 0, 0.8) * (0.62 + (if isCalm then 0 else math.sin(T * 2.2) * 0.12))
		end
		for _, item in lights do
			item.Light.Brightness = item.Power * power * (1 + math.sin(T * 5 + item.Phase) * 0.1) * (1 + 0.6 * fade(r or 0, 2))
		end
		if r and not isCalm then
			s.Shake = math.max(s.Shake, 0.22 * fade(r, 3.5))
		end
		-- The sky
		local flying: { BasePart }, spots: { CFrame } = {}, {}
		for index, crow in crows do
			local spread = crow.Spread
			if isWide then
				-- Slow circles over the army
				local around = T * 0.22 + crow.Phase * 2 * PI
				local far = 34 + spread.Y * 60
				local middle = if index % 2 == 0 then V(-34, 12, -190) else V(52, 26, -260)
				local at = middle + V(math.sin(around) * far, spread.Z * 22 + math.sin(T + crow.Phase * 9) * 2, math.cos(around) * far * 0.6)
				local ahead = at + V(math.cos(around), 0, -math.sin(around) * 0.6)
				flyCrow(crow, index, T, CFrame.lookAt(at, ahead) * A(0, 0, -0.3), 1.7, flying, spots)
			elseif r and not isCalm then
				local age = r * 0.75 + crow.Phase * 0.35 + math.floor(index / 3) * -0.12
				local start = V(spread.X * 13, -3 - spread.Y * 4, 9 + spread.Z * 14)
				local speed = V(spread.X * 9 + 2, 7 + spread.Y * 7, -1 + spread.Z * 3)
				local at = start + speed * math.max(age, 0) + V(math.sin(age * 3 + crow.Phase * 7) * 0.8, math.sin(age * 4) * 0.4, 0)
				flyCrow(crow, index, T, if age > 0 then CFrame.lookAt(at, at + speed * V(1, 0.3, 1)) * A(0, 0, spread.X * -0.4) else FAR, 0.62, flying, spots)
			else
				flyCrow(crow, index, 0, FAR, 1, flying, spots)
			end
		end
		s:moveAll(flying, spots)

		-- The camera
		if isGround then
			-- Low between two companies, at the height of their knees. He is far above, in front of the moon.
			local after = t - GROUND
			local near = if isCalm then 0.5 else ramp(after, -1, CLOSE - GROUND + 1)
			local z = FRONT + (if isCalm then 0 else (GROUND - MARCH) * SPEED + after * 2) - 14
			local x = 19.4
			local bump = if isCalm then 0 else math.abs(math.sin(t * PACE * 2 * PI)) * 0.09
			s:look(onGround(x, z) + V(0, 1.5 + bump, 0), V(mix(9, 4, near), mix(-16, -8, near), -4), mix(62, 50, near))
		elseif isWide then
			-- Over his right shoulder. No blur: Roblox switches it on and off by itself in the middle of the shot.
			local near = if isCalm then 0.5 else ramp(t, LEAD - 1.5, CLOSE + 0.6)
			local sway = if isCalm then 0 else math.sin(t * 1.3) * 0.03
			s:look(V(mix(2.5, 2.05, near), mix(5.5, 5.15, near) + sway, mix(3.5, 2.7, near)), V(mix(9, 6, near), mix(-13, -11, near), -110), mix(47, 42, near))
		elseif isFace then
			if since < 0 then
				-- His whole face, closer and closer
				local near = if isCalm then 0.5 else ramp(t, CLOSE - 0.6, OPENS + 0.4)
				local look = (headAt * C(0, mix(0.1, 0.22, near), -0.6)).Position
				s:look(look + V(-0.1 + near * 0.06, -0.12, -3.4), look, mix(25, 16.5, near))
			else
				-- So close that only his red eye is in the picture, whatever the shape of the screen.
				local near = if isCalm then 1 else ramp(t, OPENS - 0.6, TIME)
				local snap = if isCalm then 0 else ramp(since, 0, 0.3) * 0.02
				local look = face.Position + V(-0.014, 0, 0)
				local away = 2.6
				local screen = Workspace.CurrentCamera.ViewportSize
				local wide = mix(0.25, 0.215, near) - snap
				local high = wide * math.max(screen.Y, 1) / math.max(screen.X, 1)
				s:look(look + V(0.05, -0.05, -away), look, math.min(math.deg(math.atan(high / away)) * 2, 34))
			end
		end

		-- The moon hangs behind him, and slides by a little when the camera goes round him.
		if isGround or r then
			local from: Vector3 = s.Camera.Position
			local way = V(0, if r then 6.2 else 13, 0) - from
			local yaw = math.atan2(-way.X, -way.Z)
			local high = math.atan2(way.Y, V2(way.X, way.Z).Magnitude)
			local moonAt = C(from) * A(0, if r then PI + (yaw - PI + (if yaw < 0 then 2 * PI else 0)) * 0.72 + 0.05 else yaw, 0) * A(high, 0, 0) * C(0, 0, if r then -275 else -400) * A(0, PI, 0)
			moonGui.Brightness = if r then 1.7 else 1.3
			signs.Rotation = if isCalm then 0 else T * 5
			s:move(moonPart, moonAt)
			s:move(haloPart, moonAt * C(0, 0, 4))
		else
			s:move(moonPart, FAR)
			s:move(haloPart, FAR)
		end

		-- A blink of black at the cut to his face, until his closed eye has surely been drawn
		if isFace then
			drawn += 1
		end
		if not r and t > CLOSE - 0.06 and (drawn < 6 or t < CLOSE + 0.14) then
			s.Flash, s.FlashColor = 1 / (if isCalm then 0.35 else 0.9), Color3.new() -- HeroReveal shows only that share of it
		elseif isFace then
			s.Flash = 0
		end

		-- The darkness hangs right in front of the camera of this frame.
		local dark = if isFace then 0.85 * ramp(t, CLOSE - 0.2, CLOSE + 1) * (1 - 0.35 * burst) else 0
		shade.BackgroundTransparency, bleed.BackgroundTransparency = 1 - dark, 1 - dark * 0.7
		local black = math.max(1 - ramp(t, LEAD, LEAD + 0.7), 1 - ramp(math.abs(t - GROUND), 0.06, 0.3)) -- and between the first two shots
		veil.BackgroundTransparency = 1 - black
		if isFace or black > 0 then
			local screen = Workspace.CurrentCamera.ViewportSize
			local high = 2 * 0.6 * math.tan(math.rad(s.View / 2)) * 1.9
			shadePart.Size = V(high * screen.X / math.max(screen.Y, 1), high, 0.02)
			s:move(shadePart, s.Camera * C(0, 0, -0.6) * A(0, PI, 0))
		else
			s:move(shadePart, FAR)
		end
	end
end

return AncientScene
