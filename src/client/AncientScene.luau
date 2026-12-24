--!strict
-- The cutscene of the Ancient Ninja, in three shots. He stands on the edge of a cliff, and an army waits for
-- him in the canyon below: hundreds of Crow, Misunderstood and Pink Ninjas, led by The Chosen Ninja and the
-- Raging Fox. Cut: his face, with his eye closed, and everything goes quiet. Cut: the eye snaps open, with a
-- pattern that turns in it, and dark energy breaks out of him.
--
-- RevealScenes explains t and r, and Client/RevealSounds plays something at every cue. The reveal at TIME is
-- the moment the energy breaks out. Both times together are T, for everything that just goes on.
--
-- The eye flashes at OPENS, and HeroReveal does at TIME. Keep them the only two, because more than three
-- flashes in a second can give people seizures. With reduced motion the camera stands still, and nothing
-- shakes. In low graphics the army is smaller, and there are no particles.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BeastIdles = require(Shared:WaitForChild("BeastIdles"))
local HeroIdles = require(Shared:WaitForChild("HeroIdles"))
local Models = require(Shared:WaitForChild("Models"))
local RevealStage = require(script.Parent:WaitForChild("RevealStage"))
local Settings = require(script.Parent:WaitForChild("Settings"))

type Stage = any -- a RevealStage
type Places = HeroIdles.Places

local V, V2, C, A = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local ramp = RevealStage.ramp
local PI = math.pi
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local FAR = C(0, -140, 0) -- out of sight

local CLOSE = 4.4 -- seconds until the shot of his face
local OPENS = 6.5 -- the eye
local TIME = 7.7 -- the energy
local SHOT = { Far = 0.76, From = 1.5, At = 2.7 } -- close, and a little from below

local DEEP = -62 -- the ground of the canyon
local EDGE = -1.9 -- where the cliff ends, in front of his feet
local BODY = 3 -- the middle of a hero, above its feet

-- His eyes, seen from the middle of his head. On the picture of his face they are painted open, so the lids
-- cover both. The first one is the one that opens. Turn is how much its outer end goes up.
local EYE = V(0.208, 0.315, -0.66)
local TURN = 0.2
local FACE = V(0.02, 0.27, -0.66) -- what the camera looks at first
local EYE_SIZE = V2(0.35, 0.25)
local SKIN, LASH = rgb(214, 178, 156), rgb(20, 14, 20)

local CRIMSON, BLOOD, VIOLET, HOT = rgb(255, 28, 40), rgb(120, 4, 18), rgb(126, 40, 220), rgb(255, 214, 206)
local DUSK, EMBER, HAZE = rgb(38, 22, 46), rgb(255, 132, 62), rgb(214, 112, 76)
local STONE = rgb(122, 98, 96)

-- The army: who stands where, seen from the cliff, and the colour of their banners.
local BLOCKS = {
	{ Id = "NightOwl", X = -47, Color = rgb(168, 40, 52) },
	{ Id = "MossScout", X = 0, Color = rgb(70, 116, 196) },
	{ Id = "PaperFox", X = 47, Color = rgb(240, 120, 160) },
}
local FRONT = -98 -- the first row
local LEADERS = { Ninja = V(-3, DEEP, -84), Fox = V(15, DEEP, -86) }
local FOX_SIZE = 2.1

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

-- Calm on the cliff, and with his arms out when it breaks loose. now moves his breath.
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
local function getFierce(now: number): Places
	local breath, tremble = math.sin(now * 2.2), math.sin(now * 41) * 0.5
	return HeroIdles.place({
		Up = -0.3 + breath * 0.04,
		Lean = 7 + breath * 2,
		Head = V(-9 + breath, 0, 0),
		Right = { Forward = -16 + tremble, Out = 34 + breath * 3, Raise = 0.06 },
		Left = { Forward = -16 - tremble, Out = 34 + breath * 3, Raise = 0.06 },
		RightFoot = V2(0.86, 0.22),
		LeftFoot = V2(-0.86, -0.16),
	})
end
-- A soldier who waits, and one who is ready to jump.
local READY = HeroIdles.place({
	Up = -0.2, Lean = -7, Head = V(12, 0, 0),
	Right = { Forward = 34, In = 14, Out = 6 }, Left = { Forward = 12, Out = 12 },
	RightFoot = V2(0.6, 0.35), LeftFoot = V2(-0.6, -0.3),
})
local BRACED = HeroIdles.place({
	Up = -0.55, Lean = -20, Twist = 14, Head = V(24, -12, 0),
	Right = { Forward = 78, In = 24, Out = 4 }, Left = { Forward = -42, Out = 22 },
	RightFoot = V2(0.85, 0.75), LeftFoot = V2(-0.8, -0.6),
})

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
-- The sides of a shape with this many corners.
local function addShape(holder: Frame, corners: number, radius: number, thick: number, color: Color3, order: number)
	local flat = radius * math.cos(PI / corners)
	local long = 2 * radius * math.sin(PI / corners) + thick
	for index = 1, corners do
		local turn = index / corners * 2 * PI
		local side = fill(holder, color)
		place(side, math.sin(turn) * flat, -math.cos(turn) * flat, long, thick, math.deg(turn))
		side.ZIndex = order
	end
end

-- A triangle out of two wedges.
local function setTriangle(first: BasePart, second: BasePart, a: Vector3, b: Vector3, c: Vector3): (CFrame, CFrame)
	local ab, ac, bc = b - a, c - a, c - b
	local x, y, z = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if x > y and x > z then
		c, a = a, c
	elseif y > z and y > x then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab).Unit
	local up, back = bc:Cross(right).Unit, bc.Unit
	local high = math.abs(ab:Dot(up))
	first.Size = V(0.05, high, math.abs(ab:Dot(back)))
	second.Size = V(0.05, high, math.abs(ac:Dot(back)))
	return CFrame.fromMatrix((a + b) / 2, right, up, back), CFrame.fromMatrix((a + c) / 2, -right, up, -back)
end

----------------------------------------------------------------------
-- The scene
----------------------------------------------------------------------
local AncientScene = {}

-- Roblox only gets a picture when something shows it, and that takes a second or two. So the heroes are
-- already behind the card while it shakes, or they would stand in the canyon in plain grey.
local early: ViewportFrame? = nil
function AncientScene.Early(box: Frame)
	local view = Instance.new("ViewportFrame")
	view.Name = "Early"
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundTransparency = 1
	view.ImageTransparency = 0.99 -- the card is see-through, and mustn't give away who is inside
	view.ZIndex = -20
	local pictures = ReplicatedStorage:FindFirstChild("FighterPictures")
	for index, id in { "MoonlitMaster", "NightOwl", "MossScout", "PaperFox", "RookieNinja", "GearGuardian" } do
		local hero = pictures and pictures:FindFirstChild(id)
		if hero and hero:IsA("Model") then
			local copy = hero:Clone()
			usePlainPicture(copy)
			copy:PivotTo(C(index * 6 - 21, 0, 0))
			copy.Parent = view
		end
	end
	for index, name in Models.Rocks do
		local part = Instance.new("Part")
		part.Anchored, part.Size, part.CFrame = true, V(3, 3, 3), C(index * 4 - 12, -6, 0)
		Models.dress(part, name, WHITE)
		part.Parent = view
	end
	local camera = Instance.new("Camera")
	camera.CFrame = CFrame.lookAt(V(0, 0, -24), Vector3.zero)
	camera.Parent = view
	view.CurrentCamera = camera
	view.Parent = box
	early = view
end

AncientScene.Time = TIME
AncientScene.Shot = SHOT
AncientScene.Title = "the Eye Above the Canyon"

function AncientScene.Build(s: Stage): (t: number, r: number?) -> ()
	local random = Random.new(11) -- the same canyon every time
	local isCalm: boolean = s.Calm
	local isLow = Settings.get("LowGraphics")
	local pictures = ReplicatedStorage:FindFirstChild("FighterPictures")

	local function mesh(name: string, size: Vector3, at: CFrame, color: Color3): BasePart
		local part = s:part(size, at, color, "Flat")
		Models.dress(part, name, color)
		return part
	end
	local function glow(size: Vector2, at: CFrame, color: Color3, clear: number, shape: { { number } }?): (Frame, BasePart)
		local part, gui = s:picture(size, at, if size.X > 40 then 4 elseif size.X > 6 then 14 else 90)
		local item = fill(gui, color)
		item.BackgroundTransparency = clear
		soften(item, true, shape or GLOW)
		return item, part
	end

	----------------------------------------------------------------------
	-- The canyon at dusk
	----------------------------------------------------------------------
	s:sky(DUSK)
	-- The sun is low behind the army. Behind the cliff the sky is already dark.
	for index, at in { C(0, 0, -157) * A(0, PI, 0), C(0, 0, 157), C(157, 0, 0) * A(0, PI / 2, 0), C(-157, 0, 0) * A(0, -PI / 2, 0) } do
		local _, gui = s:picture(V2(316, 316), at, 2)
		local colors = Instance.new("UIGradient")
		colors.Rotation = 90
		local low, middle = if index == 1 then rgb(255, 168, 92) else rgb(150, 58, 62), if index == 1 then rgb(196, 74, 66) else rgb(88, 34, 60)
		colors.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, DUSK),
			ColorSequenceKeypoint.new(0.22, DUSK),
			ColorSequenceKeypoint.new(0.4, middle),
			ColorSequenceKeypoint.new(0.52, low),
			ColorSequenceKeypoint.new(0.6, HAZE),
			ColorSequenceKeypoint.new(1, HAZE:Lerp(BLACK, 0.3)),
		})
		colors.Parent = fill(gui, WHITE)
	end
	glow(V2(170, 110), C(-20, -4, -148) * A(0, PI, 0), rgb(255, 206, 130), 0.25)
	glow(V2(34, 34), C(-20, -4, -146) * A(0, PI, 0), rgb(255, 246, 214), 0, { { 0, 0 }, { 0.5, 0 }, { 0.62, 0.6 }, { 1, 1 } })
	-- Long dark clouds, out of streaks that get thin at their ends
	for index = 1, if isLow then 4 else 9 do
		local side = if index % 2 == 0 then 1 else -1
		local x, y = side * random:NextNumber(20, 100), 12 + index * 6
		for piece = 1, 3 do
			local _, gui = s:picture(V2(random:NextNumber(50, 130), 3.4 - piece * 0.7), C(x + random:NextNumber(-16, 16), y + piece * 1.7, -150 + index) * A(0, PI, 0), 4)
			local item = fill(gui, DUSK:Lerp(EMBER, math.max(0.5 - index * 0.05, 0)))
			item.BackgroundTransparency = 0.25
			soften(item, false, { { 0, 1 }, { 0.35, 0.2 }, { 0.6, 0.1 }, { 1, 1 } }, 0)
		end
	end

	local floor = s:part(V(318, 2, 158), C(0, DEEP - 1, -80), rgb(126, 82, 66), "Flat")
	floor.Material = Enum.Material.Ground
	-- The walls of the canyon: layers of rock, each a bit further back than the one below it. Far away they
	-- melt into the haze.
	local function addWall(x: number, z: number, wide: number, top: number)
		local low, layer = DEEP - 5, 0
		local far = math.clamp((-z - 30) / 170, 0, 0.72)
		while low < top do
			layer += 1
			local high = math.min(random:NextNumber(17, 25), top - low + 6)
			local size = wide * (1.15 - layer * 0.09)
			local color = (if layer % 2 == 0 then rgb(150, 108, 92) else rgb(112, 80, 76)):Lerp(HAZE, far)
			local at = C(x + (if x < 0 then -1 else 1) * layer * 2.2, low + high / 2, z + random:NextNumber(-3, 3))
			mesh(if layer % 2 == 0 then "Rock5" else "Rock3", V(size, high * 1.25, size), at * A(0, layer * 1.3 + x + z, 0), color)
			low += high * 0.86
		end
	end
	for index = 0, 4 do
		local z = -14 - index * 33
		addWall(-(76 + index * 4), z, 46, 26 - index * 9 + random:NextNumber(-4, 8))
		addWall(80 + index * 4, z - 8, 48, 20 - index * 8 + random:NextNumber(-4, 8))
	end
	addWall(-52, -149, 26, -22)
	addWall(66, -150, 34, -8)
	addWall(34, -153, 16, -30)
	for index = 1, if isLow then 8 else 26 do
		local size = random:NextNumber(2, 6)
		local side = if index % 2 == 0 then 1 else -1
		mesh(Models.Rocks[index % 5 + 1], V(size * 1.3, size, size), C(side * random:NextNumber(22, 66), DEEP + size * 0.25, random:NextNumber(-92, -66)) * A(0, index, 0), STONE)
	end

	-- The cliff. Its front is only seen in the last shot.
	local top = s:part(V(318, 90, 158), C(0, -45, EDGE + 79), rgb(116, 92, 88), "Flat")
	top.Material = Enum.Material.Rock
	for index = -4, 4 do
		if not isLow or index % 2 == 0 then
			mesh("Cliff", V(random:NextNumber(20, 30), random:NextNumber(26, 38), 14), C(index * 15 + random:NextNumber(-3, 3), -20, EDGE + 2.5) * A(0, PI + random:NextNumber(-0.2, 0.2), 0), STONE)
		end
	end
	for index = 1, if isLow then 9 else 24 do
		-- Broken stones along the edge, but not where he stands
		local x = (index - 12.5) * 2.1
		if math.abs(x) > 1.6 and (x < 2 or x > 12 or index % 3 == 0) then
			local size = random:NextNumber(0.5, 1.5) * (if math.abs(x) > 7 then 1.5 else 0.8)
			mesh(Models.Rocks[index % 5 + 1], V(size * 1.5, size, size * 1.2), C(x, size * 0.12, EDGE + random:NextNumber(0, 0.9)) * A(0, index * 1.7, 0), STONE)
		end
	end
	for index = 1, if isLow then 5 else 12 do
		local side = if index % 2 == 0 then 1 else -1
		local size = random:NextNumber(3, 11)
		mesh(Models.Rocks[index % 5 + 1], V(size, size * 1.3, size), C(side * random:NextNumber(9, 44), size * 0.4, random:NextNumber(16, 60)) * A(0, index * 2, 0), STONE:Lerp(DUSK, 0.35))
	end

	----------------------------------------------------------------------
	-- The army
	----------------------------------------------------------------------
	local columns, rows = if isLow then 6 else 10, if isLow then 6 else 10
	local stepX, stepZ = if isLow then 6.8 else 4.2, if isLow then 8 else 5.2
	type Soldier = { Parts: { BasePart }, Ready: { CFrame }, Braced: { CFrame }, At: CFrame, Phase: number, Row: number }
	local moving: { Soldier } = {} -- only the first rows move
	local resting: { BasePart }, restingAt: { CFrame } = {}, {}

	local function getRecruit(id: string): (Rig?, Model?)
		local picture = pictures and pictures:FindFirstChild(id)
		if not picture or not picture:IsA("Model") then
			return nil, nil
		end
		local model = picture:Clone()
		usePlainPicture(model)
		return readRig(model), model
	end
	local function addSoldier(rig: Rig, at: CFrame, row: number)
		local soldier: Soldier = { Parts = {}, Ready = {}, Braced = {}, At = at, Phase = random:NextNumber(0, 6), Row = row }
		for index, piece in rig.Pieces do
			local part = piece.Part:Clone()
			part.Anchored, part.CastShadow = true, false
			part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
			part.Parent = s.Folder
			soldier.Parts[index] = part
			soldier.Ready[index], soldier.Braced[index] = getPlace(rig, piece, READY), getPlace(rig, piece, BRACED)
			if row > 3 then
				table.insert(resting, part)
				table.insert(restingAt, at * soldier.Ready[index])
			end
		end
		if row <= 3 then
			table.insert(moving, soldier)
		end
	end
	local banners: { { Cloth: BasePart, At: CFrame, Phase: number } } = {}
	for _, block in BLOCKS do
		local rig, model = getRecruit(block.Id)
		for row = 1, if rig then rows else 0 do
			for column = 1, columns do
				local x = block.X + (column - (columns + 1) / 2) * stepX + random:NextNumber(-0.35, 0.35)
				local z = FRONT - (row - 1) * stepZ + random:NextNumber(-0.4, 0.4)
				addSoldier(rig :: Rig, C(x, DEEP, z) * A(0, PI + random:NextNumber(-0.12, 0.12), 0), row)
			end
		end
		if model then
			model:Destroy()
		end
		for index = 1, if isLow then 2 else 5 do
			local x, z = block.X + (index - 3) * 8.4, FRONT - 3 - index % 2 * 16 - stepZ / 2
			s:part(V(0.4, 17, 0.4), C(x, DEEP + 8.5, z), rgb(40, 28, 30), "Flat")
			local cloth = s:part(V(4.6, 7, 0.2), FAR, block.Color, "Flat")
			cloth.Material = Enum.Material.Fabric
			table.insert(banners, { Cloth = cloth, At = C(x, DEEP + 13.2, z + 0.4), Phase = index * 1.3 + block.X })
		end
	end
	local chosen, chosenModel = getRecruit("RookieNinja")
	if chosen and chosenModel then
		addSoldier(chosen, C(LEADERS.Ninja) * A(0, PI, 0), 1)
		chosenModel:Destroy()
	end
	s:moveAll(resting, restingAt)

	local foxPicture = pictures and pictures:FindFirstChild("GearGuardian")
	local beast: BeastIdles.Beast? = nil
	if foxPicture and foxPicture:IsA("Model") then
		local model = foxPicture:Clone()
		usePlainPicture(model)
		model:ScaleTo(FOX_SIZE)
		for _, part in model:GetChildren() do
			part:RemoveTag(BeastIdles.Tag)
		end
		model.Parent = s.Folder
		beast = BeastIdles.read(model)
		model:PivotTo(C(0, 3000, 0) * C(LEADERS.Fox + V(0, BODY * FOX_SIZE, 0)) * A(0, PI, 0))
	end
	-- Its golden glow
	local foxGlow = glow(V2(58, 48), C(LEADERS.Fox + V(0, 11, -9)) * A(0, PI, 0), rgb(255, 170, 60), 0.35)
	local foxLight = s:part(V(0.2, 0.2, 0.2), C(LEADERS.Fox + V(0, 8, 9)), EMBER)
	foxLight.Transparency = 1
	if not isLow then
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = rgb(255, 176, 84), 30, 0.6
		light.Parent = foxLight
	end

	-- Dust between the rows
	for index, bank in { { -93, 22, 0.5 }, { -122, 34, 0.35 }, { -152, 60, 0.1 } } do
		if not isLow or index > 1 then
			local _, gui = s:picture(V2(290, bank[2]), C(0, DEEP + bank[2] * 0.3, bank[1]) * A(0, PI, 0), 3)
			local item = fill(gui, HAZE:Lerp(EMBER, 0.3))
			item.BackgroundTransparency = bank[3]
			soften(item, false, { { 0, 1 }, { 0.35, 0.8 }, { 0.62, 0.35 }, { 0.8, 1 }, { 1, 1 } })
		end
	end

	----------------------------------------------------------------------
	-- Wind, dust and embers
	----------------------------------------------------------------------
	local air: { ParticleEmitter } = {}
	local function addAir(at: Vector3, look: any): ParticleEmitter?
		if isLow then
			return nil
		end
		local emitter = s:sparks(at, look)
		table.insert(air, emitter)
		return emitter
	end
	local dust = addAir(V(-16, 1, 2), { Texture = "smoke_main.dds", A = rgb(214, 158, 122), B = rgb(120, 84, 76), Size = 3, Life = 2.6, Speed = 13, Rate = 26, Area = V(4, 3, 22), Spread = 14, Light = 0.1 })
	if dust then
		dust.EmissionDirection = Enum.NormalId.Right
		dust.Size = NumberSequence.new(1.2, 5)
		dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.86), NumberSequenceKeypoint.new(1, 1) })
	end
	addAir(V(-10, 1, -4), { A = rgb(255, 190, 110), B = rgb(255, 84, 40), Size = 0.22, Life = 3, Speed = 9, Rate = 34, Area = V(8, 6, 20), Pull = V(5, 1.4, 0), Spread = 40, Light = 1 })
	addAir(LEADERS.Fox + V(0, 6, 2), { A = rgb(255, 222, 130), B = rgb(255, 110, 30), Size = 1.1, Life = 1.8, Speed = 9, Rate = 26, Area = V(16, 10, 10), Pull = V(0, 7, 0), Light = 1 })
	-- Motes in front of his face. They almost stop when everything goes quiet.
	local motes = addAir(V(0, 4.9, -1.6), { Texture = "smoke_main.dds", A = rgb(255, 200, 180), B = rgb(200, 70, 70), Size = 0.011, Life = 4, Speed = 0.5, Rate = 80, Area = V(2.4, 1.6, 0.8), Pull = V(0, -0.25, 0), Light = 0.7 })
	-- Streaks of wind sweep over the edge.
	local streaks: { { Part: BasePart, Line: Frame, Y: number, Z: number, Speed: number, Start: number } } = {}
	for index = 1, if isLow or isCalm then 0 else 16 do
		local part, gui = s:picture(V2(random:NextNumber(5, 12), random:NextNumber(0.03, 0.09)), FAR, 40)
		local line = fill(gui, rgb(255, 232, 214))
		soften(line, false, { { 0, 1 }, { 0.6, 0.35 }, { 0.85, 0 }, { 1, 1 } }, 0)
		streaks[index] = { Part = part, Line = line, Y = random:NextNumber(0.3, 8), Z = random:NextNumber(-24, -5), Speed = random:NextNumber(34, 58), Start = random:NextNumber(0, 1) }
	end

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
		part.Material, part.Color = look.Material, look.Color
	end
	local headAt = C(0, 4.5, 0)
	local function poseHero(limbs: Places)
		local parts: { BasePart }, places: { CFrame } = {}, {}
		if rig then
			for _, piece in rig.Pieces do
				table.insert(parts, piece.Part)
				table.insert(places, getPlace(rig, piece, limbs))
			end
		end
		s:moveAll(parts, places)
		headAt = C(0, BODY, 0) * limbs.Head
	end
	poseHero(getCalm(0))

	-- The eye. Its lids take the light of the world like his face does, and what is behind them glows by itself.
	local ballPart, ballGui = s:picture(EYE_SIZE * V2(0.84, 0.6), FAR, 1500)
	ballGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local ball = Instance.new("CanvasGroup")
	ball.Size, ball.BackgroundColor3, ball.BorderSizePixel = UDim2.fromScale(1, 1), rgb(30, 3, 8), 0
	ball.Parent = ballGui
	round(ball)
	local IRIS = 0.56 -- how wide it is, in shares of the eye
	local function addHolder(order: number): Frame
		local holder = fill(ball, WHITE)
		holder.BackgroundTransparency = 1
		holder.SizeConstraint = Enum.SizeConstraint.RelativeXX
		place(holder, 0, 0, IRIS, IRIS)
		holder.ZIndex = order
		return holder
	end
	local iris = addHolder(3)
	for index, look in { { 1, rgb(24, 0, 4) }, { 0.93, WHITE } } do
		local item = fill(iris, look[2] :: Color3)
		place(item, 0, 0, look[1] :: number, look[1] :: number)
		round(item)
		item.ZIndex = index
		if index == 2 then
			local colors = Instance.new("UIGradient")
			colors.Type = Enum.GradientType.Radial
			colors.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, rgb(255, 150, 96)),
				ColorSequenceKeypoint.new(0.4, rgb(255, 42, 40)),
				ColorSequenceKeypoint.new(0.75, rgb(206, 8, 24)),
				ColorSequenceKeypoint.new(1, rgb(110, 0, 14)),
			})
			colors.Parent = item
		end
	end
	-- The pattern: a triangle and a square that turn against each other, in a ring with six marks.
	local outer, inner = addHolder(4), addHolder(5)
	addShape(outer, 3, 0.42, 0.04, rgb(20, 0, 4), 1)
	for index = 1, 6 do
		local turn = index / 6 * 2 * PI
		local isDark = index % 2 == 0
		local mark = fill(outer, if isDark then rgb(20, 0, 4) else rgb(255, 196, 168))
		local size = if isDark then 0.08 else 0.05
		place(mark, math.sin(turn) * 0.385, -math.cos(turn) * 0.385, size, size, math.deg(turn) + 45)
		mark.ZIndex = 2
	end
	addShape(inner, 4, 0.27, 0.028, rgb(255, 206, 178), 1)
	addShape(inner, 4, 0.205, 0.028, rgb(20, 0, 4), 2)
	local pupil = fill(inner, rgb(12, 0, 3))
	place(pupil, 0, 0, 0.19, 0.19)
	round(pupil)
	pupil.ZIndex = 3
	local shine = fill(ball, rgb(255, 236, 228))
	shine.SizeConstraint = Enum.SizeConstraint.RelativeXX
	place(shine, -0.13, -0.13, 0.045, 0.045)
	round(shine)
	shine.ZIndex = 8
	-- For a moment the colours of the picture come apart: one edge of the iris in red, and one in blue.
	local ghosts: { Frame } = {}
	for index, color in { rgb(255, 0, 40), rgb(0, 220, 255) } do
		local ghost = addHolder(6)
		local item = fill(ghost, color)
		place(item, 0, 0, 1, 1)
		round(item)
		item.BackgroundTransparency = 1
		local line = Instance.new("UIStroke")
		line.Color, line.Thickness, line.Transparency = color, 9, 0.25
		line.Parent = item
		ghost.Visible = false
		ghosts[index] = ghost
	end

	-- The lids are strips of skin that fade out at their ends. Their edges make the shape of the eye, and a
	-- line of lashes runs along each. Returns a function that opens them: open goes from 0 to 1, and a little
	-- further for a moment.
	local STRIPS = 36
	local MIDDLE, WIDTH = 0.55, 0.8
	local function addLids(side: number): (BasePart, (open: number) -> ())
		local part, gui = s:picture(EYE_SIZE, FAR, STRIPS * 16 / EYE_SIZE.X) -- whole pixels for every strip
		gui.LightInfluence = 1
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		type Strip = { Top: Frame, Bottom: Frame, X: number }
		local strips: { Strip } = {}
		for index = 1, STRIPS do
			local x = (index - 0.5) / STRIPS
			local edge = math.clamp((math.abs(x * 2 - 1) - WIDTH) / (1 - WIDTH), 0, 1)
			local top, bottom = fill(gui, SKIN), fill(gui, SKIN)
			for _, item in { top, bottom } do
				item.AnchorPoint, item.BackgroundTransparency = V2(0.5, 0), edge
			end
			top.Position = UDim2.fromScale(x, 0)
			soften(top, false, { { 0, 1 }, { 0.38, 0 }, { 1, 0 } })
			soften(bottom, false, { { 0, 0 }, { 0.5, 0 }, { 1, 1 } })
			strips[index] = { Top = top, Bottom = bottom, X = x }
		end
		local upper: { Frame }, lower: { Frame } = {}, {}
		for index = 1, STRIPS do
			upper[index], lower[index] = fill(gui, LASH), fill(gui, LASH)
			upper[index].ZIndex, lower[index].ZIndex = 3, 2
			for _, item in { upper[index], lower[index] } do
				item.AnchorPoint = V2(0.5, 0.5)
			end
		end
		-- The lids cover a part of the painted eyebrow, so it is drawn again.
		local brow = fill(gui, LASH)
		place(brow, 0.06 * side, -0.4, 0.62, 0.09, 6 * side)
		brow.ZIndex = 4
		local crease = {}
		for index = 1, STRIPS do
			crease[index] = fill(gui, SKIN:Lerp(LASH, 0.6))
			crease[index].AnchorPoint = V2(0.5, 0.5)
			crease[index].ZIndex = 2
		end

		-- The edges of the lids at x, both from 0 to 1
		local function getEdges(x: number, open: number): (number, number)
			local side = math.min(math.abs(x * 2 - 1) / WIDTH, 1)
			local curve = 1 - side ^ 2.3
			local rest = MIDDLE + 0.09 * curve -- a closed eye hangs down in the middle
			return mix(rest, MIDDLE - 0.25 * curve, open), mix(rest, MIDDLE + 0.2 * curve, open)
		end
		local ratio = EYE_SIZE.X / EYE_SIZE.Y
		local function setLine(items: { Frame }, thick: number, getY: (x: number) -> number, reach: number)
			for index, item in items do
				local from, to = 0.5 + ((index - 1) / STRIPS - 0.5) * reach, 0.5 + (index / STRIPS - 0.5) * reach
				local low, high = getY(from), getY(to)
				local x, y = (to - from) * ratio, high - low
				local middle = 1 - math.abs(from + to - 1) / reach
				item.Position = UDim2.fromScale((from + to) / 2, (low + high) / 2)
				item.Size = UDim2.fromScale(math.sqrt(x * x + y * y) / ratio * 1.25, thick * (0.35 + 0.65 * math.min(middle * 2.4, 1)))
				item.Rotation = math.deg(math.atan2(y, x))
			end
		end
		local shown = -1
		local function set(open: number)
			if math.abs(open - shown) < 0.004 then
				return
			end
			shown = open
			for _, strip in strips do
				local high, low = getEdges(strip.X, open)
				strip.Top.Size = UDim2.fromScale(1 / STRIPS, high)
				strip.Bottom.Position, strip.Bottom.Size = UDim2.fromScale(strip.X, low), UDim2.fromScale(1 / STRIPS, 1 - low)
			end
			setLine(upper, 0.07 + 0.02 * open, function(x)
				return (getEdges(x, open))
			end, WIDTH * 1.04)
			setLine(lower, 0.028, function(x)
				local _, low = getEdges(x, open)
				return low
			end, WIDTH)
			setLine(crease, 0.016, function(x)
				return getEdges(x, open) - 0.12 - 0.02 * open
			end, WIDTH * 0.8)
		end
		set(0)
		return part, set
	end
	local lidPart, setLids = addLids(1)
	local otherPart = addLids(-1) -- the other eye stays closed until the energy comes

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
	local rings: { { Line: UIStroke, Frame: Frame } } = {}
	local ringPart, ringGui = s:picture(V2(2.4, 2.4), FAR, 300)
	for index = 1, 2 do
		local item = fill(ringGui, WHITE)
		item.BackgroundTransparency = 1
		round(item)
		local line = Instance.new("UIStroke")
		line.Color = if index == 1 then HOT else CRIMSON
		line.Transparency = 1
		line.Parent = item
		rings[index] = { Line = line, Frame = item }
	end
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
	local bleed = fill(shadeGui, rgb(190, 10, 24))
	soften(bleed, false, { { 0, 0.3 }, { 0.24, 0.35 }, { 0.4, 0.86 }, { 0.55, 1 }, { 1, 1 } }, 0)

	----------------------------------------------------------------------
	-- The energy
	----------------------------------------------------------------------
	-- Jagged flames that stand behind him and at his sides. Each is a zigzag that gets thin at the top, in
	-- layers: nearly black, then its colour, then hot. A few times in a second they jump to a new shape, like
	-- the frames of a drawn film.
	type Flame = { At: Vector3, Tall: number, Wide: number, Layers: { { Parts: { BasePart }, Size: number, High: number, Z: number } }, Next: number, Side: number }
	local flames: { Flame } = {}
	local LEVELS = 5
	local FLAME_LOOKS = {
		{ rgb(34, 0, 12), rgb(170, 6, 26), rgb(255, 74, 66) },
		{ rgb(24, 0, 34), rgb(122, 8, 150), rgb(206, 84, 246) },
	}
	for index = 1, if isLow then 6 else 13 do
		local x = (index - (if isLow then 3.5 else 7)) * (if isLow then 1.9 else 0.95)
		local share = math.abs(x) / 6
		local flame: Flame = {
			At = V(x, 0, 2.6 - share * 2 + (index % 2) * 0.7),
			Tall = (12.5 - 9.5 * share ^ 0.8) * (if index % 2 == 0 then 0.72 else 1.05),
			Wide = 1.5 - 0.5 * share,
			Layers = {},
			Next = 0,
			Side = if index % 2 == 0 then 1 else -1,
		}
		for layer, color in FLAME_LOOKS[if index % 3 == 0 then 2 else index % 2 + 1] do
			if not isLow or layer > 1 then
				local parts = {}
				for piece = 1, (LEVELS * 2 - 1) * 2 do
					parts[piece] = s:part(V(0.05, 1, 1), FAR, color, nil, Enum.PartType.Wedge)
				end
				table.insert(flame.Layers, { Parts = parts, Size = ({ 1.35, 0.95, 0.42 })[layer], High = ({ 1.08, 0.94, 0.62 })[layer], Z = layer * -0.12 })
			end
		end
		flames[index] = flame
	end
	local function setFlame(flame: Flame, power: number, parts: { BasePart }, places: { CFrame })
		flame.Side = -flame.Side
		local tall = flame.Tall * power * random:NextNumber(0.82, 1.14)
		local lean = flame.At.X * 0.1 + random:NextNumber(-0.3, 0.3)
		local middles, halves, highs = {}, {}, {}
		for level = 0, LEVELS do
			local share = level / LEVELS
			local side = if level % 2 == 0 then flame.Side else -flame.Side
			middles[level] = lean * share * 2 + (if level == 0 then 0 else side * flame.Wide * random:NextNumber(0.16, 0.4) * (1.15 - share))
			halves[level] = flame.Wide * (1 - share) ^ 0.75 * random:NextNumber(0.42, 0.62)
			highs[level] = tall * (if level == 0 or level == LEVELS then share else share + random:NextNumber(-0.06, 0.06))
		end
		for _, layer in flame.Layers do
			local used = 0
			local function add(a: Vector3, b: Vector3, c: Vector3)
				local first, second = layer.Parts[used + 1], layer.Parts[used + 2]
				used += 2
				local one, two = setTriangle(first, second, a, b, c)
				table.insert(parts, first)
				table.insert(places, one)
				table.insert(parts, second)
				table.insert(places, two)
			end
			local function get(level: number, side: number): Vector3
				return flame.At + V(middles[level] + side * halves[level] * layer.Size, highs[level] * layer.High - 0.1, layer.Z)
			end
			for level = 0, LEVELS - 2 do
				add(get(level, -1), get(level, 1), get(level + 1, 1))
				add(get(level, -1), get(level + 1, 1), get(level + 1, -1))
			end
			add(get(LEVELS - 1, -1), get(LEVELS - 1, 1), get(LEVELS, 0))
		end
	end
	-- Tall soft light behind the flames
	local pillars: { { Item: Frame, Power: number, Phase: number } } = {}
	for index, look in { { 0, 5.4, 15, 0.42, BLOOD }, { -2.6, 4.6, 6, 0.5, VIOLET }, { 2.7, 5, 6.5, 0.5, VIOLET }, { 0.4, 4.2, 5, 0.6, CRIMSON }, { -5.2, 6, 4, 0.35, BLOOD }, { 5.5, 6.4, 4, 0.35, BLOOD } } do
		if not isLow or index <= 3 then
			local _, gui = s:picture(V2(look[3] :: number, 60), C(look[1] :: number, 28, look[2] :: number), 6)
			local item = fill(gui, look[5] :: Color3)
			local count = 23
			item.BackgroundTransparency = 1
			for strip = 1, count do
				local part = fill(gui, look[5] :: Color3)
				part.Size, part.Position = UDim2.fromScale(1 / count, 1), UDim2.fromScale((strip - 1) / count, 0)
				part.BackgroundTransparency = 1
				soften(part, false, { { 0, 1 }, { 0.35, 0.8 }, { 0.75, 0.3 }, { 1, 0 } })
				table.insert(pillars, { Item = part, Power = (look[4] :: number) * math.sin((strip - 0.5) / count * PI) ^ 1.4, Phase = index * 2 + strip })
			end
		end
	end
	local back = glow(V2(26, 26), C(0, 5, 8), BLOOD, 1)
	-- Particles: flames with a dark smoke in between, or everything would melt into one bright spot.
	local surge: { ParticleEmitter } = {}
	if not isLow then
		for _, look in {
			{ Texture = "fire_main.dds", A = rgb(255, 70, 80), B = rgb(96, 0, 40), Size = 3.6, Life = 0.9, Speed = 17, Rate = 55, Light = 0.75 },
			{ Texture = "fire_main.dds", A = rgb(176, 84, 255), B = rgb(60, 0, 110), Size = 4.4, Life = 1.1, Speed = 14, Rate = 42, Light = 0.7 },
			{ Texture = "smoke_main.dds", A = rgb(26, 6, 22), B = rgb(8, 2, 10), Size = 5, Life = 1.5, Speed = 11, Rate = 26, Light = 0 },
		} do
			local emitter = s:sparks(V(0, 0.4, 2.2), {
				Texture = look.Texture, A = look.A, B = look.B, Size = look.Size, Life = look.Life, Speed = look.Speed, Rate = look.Rate,
				Area = V(5.5, 0.4, 2.6), Spread = 7, Pull = V(0, 10, 0), Light = look.Light,
			})
			emitter.Squash = NumberSequence.new(0.9)
			emitter.Rotation, emitter.RotSpeed = NumberRange.new(-12, 12), NumberRange.new(-20, 20)
			emitter.Enabled = false
			table.insert(surge, emitter)
		end
		local embers = s:sparks(V(0, 1, 0.5), { Texture = "fire_sparks_main.dds", A = rgb(255, 140, 120), B = VIOLET, Size = 1.1, Life = 1.6, Speed = 15, Rate = 60, Area = V(9, 0.5, 6), Spread = 26, Pull = V(0, 9, 0), Light = 1 })
		embers.Enabled = false
		table.insert(surge, embers)
		s:sparks(V(0, 3, 0), { Texture = "fire_sparks_main.dds", A = WHITE, B = CRIMSON, Size = 1.6, Life = 1, Speed = 46, Burst = 60, Light = 1 })
		-- Dust flies up behind him, never in front.
		local debris = s:sparks(V(0, 0.4, 4.5), { Texture = "smoke_main.dds", A = rgb(120, 78, 84), B = rgb(50, 32, 44), Size = 4, Life = 1.1, Speed = 24, Burst = 18, Light = 0, Spread = 75, Area = V(8, 0.4, 2) })
		debris.Transparency = NumberSequence.new(0.55, 1)
	end

	-- Lightning. Every bolt jumps to a new shape many times in a second, but stays small, so it doesn't flash.
	type Bolt = { Parts: { BasePart }, Next: number, Turn: number }
	local bolts: { Bolt } = {}
	local BOLT_PARTS, BRANCH = 7, 3 -- the last three are a branch
	for index = 1, if isLow then 2 else 6 do
		local parts = {}
		for piece = 1, BOLT_PARTS + BRANCH do
			parts[piece] = s:part(V(0.1, 0.1, 1), FAR, if index % 2 == 0 then rgb(206, 130, 255) else rgb(255, 120, 120))
		end
		bolts[index] = { Parts = parts, Next = 0, Turn = index }
	end
	local function strike(bolt: Bolt)
		local side = if random:NextNumber() < 0.5 then -1 else 1
		local from = V(side * random:NextNumber(0.3, 1.2), random:NextNumber(1.5, 5), random:NextNumber(0, 0.6))
		local to = from + V(side * random:NextNumber(1.6, 4.4), random:NextNumber(-3, 3.6), random:NextNumber(-0.6, 1.6))
		to = V(to.X, math.max(to.Y, 0.1), to.Z)
		local fork = from
		local function run(first: number, count: number, a: Vector3, b: Vector3, thick: number)
			local last = a
			for piece = 1, count do
				local share = piece / count
				local loose = math.sin(share * PI) * 0.5 * (b - a).Magnitude / 4 + 0.08
				local at = a:Lerp(b, share) + V(random:NextNumber(-loose, loose), random:NextNumber(-loose, loose), random:NextNumber(-loose, loose) * 0.5)
				local part = bolt.Parts[first + piece]
				local now = thick * (1 - share * 0.8)
				part.Size = V(now, now, (at - last).Magnitude + now)
				s:move(part, CFrame.lookAt((last + at) / 2, at))
				last = at
				if piece == 4 then
					fork = at
				end
			end
		end
		run(0, BOLT_PARTS, from, to, 0.13)
		run(BOLT_PARTS, BRANCH, fork, fork + V(side * random:NextNumber(0.5, 1.8), random:NextNumber(-1.6, 1.8), 0), 0.07)
	end

	-- Glowing cracks run away from his feet.
	type Crack = { Part: BasePart, From: Vector3, To: Vector3, At: number }
	local cracks: { Crack } = {}
	for index = 1, if isLow then 6 else 11 do
		local turn = index / (if isLow then 6 else 11) * 2 * PI + random:NextNumber(-0.2, 0.2)
		local last, far = V(math.sin(turn) * 0.7, 0.03, math.cos(turn) * 0.7), 0.7
		for piece = 1, 4 do
			turn += random:NextNumber(-0.42, 0.42)
			local long = random:NextNumber(0.9, 2)
			local to = last + V(math.sin(turn) * long, 0, math.cos(turn) * long)
			if to.Z < EDGE + 0.1 then
				break
			end
			local part = s:part(V(0.2 - piece * 0.035, 0.05, long + 0.08), FAR, if piece < 3 then rgb(255, 70, 60) else rgb(150, 10, 40))
			table.insert(cracks, { Part = part, From = last, To = to, At = far / 34 })
			last, far = to, far + long
		end
	end

	-- Stones lift off the cliff.
	type Stone = { Part: BasePart, From: Vector3, High: number, Turn: Vector3, Phase: number }
	local stones: { Stone } = {}
	for index = 1, if isCalm then 0 elseif isLow then 10 else 38 do
		local size = random:NextNumber(0.12, 0.5) * (if index % 7 == 0 then 1.7 else 1)
		local turn, far = random:NextNumber(0, 2 * PI), random:NextNumber(2, 8)
		local from = V(math.sin(turn) * far, 0.1, math.max(math.cos(turn) * far, EDGE + 0.2))
		-- The big ones stay away from his face.
		stones[index] = {
			Part = mesh(Models.Rocks[index % 5 + 1], V(size * 1.3, size, size), FAR, STONE:Lerp(BLOOD, 0.25)),
			From = if size > 0.5 and math.abs(from.X) < 3 then V(if from.X < 0 then -4.4 else 4.4, from.Y, from.Z) else from,
			High = random:NextNumber(1, 7.5),
			Turn = V(random:NextNumber(-2, 2), random:NextNumber(-2, 2), random:NextNumber(-2, 2)),
			Phase = random:NextNumber(0, 6),
		}
	end
	local stoneParts: { BasePart } = {}
	for index, stone in stones do
		stoneParts[index] = stone.Part
	end
	-- Two rings of light run over the ground.
	local wavePart, waveGui = s:picture(V2(56, 56), FAR, 18)
	local waves: { UIStroke } = {}
	for index, color in { rgb(255, 60, 64), rgb(190, 60, 255) } do
		local item = fill(waveGui, WHITE)
		item.BackgroundTransparency = 1
		round(item)
		local line = Instance.new("UIStroke")
		line.Color, line.Transparency = color, 1
		line.Parent = item
		waves[index] = line
	end
	-- The picture comes apart once more, in the first moment of the energy.
	local copies: { { Parts: { BasePart }, Places: { CFrame }, Side: number } } = {}
	for index, color in if rig and not isCalm then { rgb(255, 20, 50), rgb(20, 210, 255) } else {} do
		local parts = {}
		for number, piece in (rig :: Rig).Pieces do
			local part = piece.Part:Clone()
			if part:IsA("MeshPart") then
				part.TextureContent = Content.none
			end
			part.Material, part.Color, part.Transparency = Enum.Material.Neon, color, 1
			part.Parent = s.Folder
			parts[number] = part
		end
		copies[index] = { Parts = parts, Places = {}, Side = if index == 1 then -1 else 1 }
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
	s:say(0.7, "Hundreds came to stop him.")
	s:say(2.9, "He came alone.")
	s:say(CLOSE, "")
	s:cue(2.2, "Brace")
	s:cue(CLOSE, "Hush")
	s:cue(CLOSE + 0.55, "Heart")
	s:cue(CLOSE + 1.45, "Heart")
	s:cue(OPENS, "EyeOpens")
	s:at(CLOSE, function()
		for _, emitter in air do
			if emitter ~= motes then
				emitter.Enabled = false
			end
			emitter.TimeScale = 0.12
		end
	end)
	s:at(OPENS, function()
		s:boom(0.05, 0.45, rgb(255, 150, 150))
		if motes then
			motes.TimeScale = 1
			motes.Enabled = false
		end
	end)
	s:at(TIME, function()
		for _, emitter in surge do
			emitter.Enabled = true
		end
	end)

	local isBraced = false
	return function(t, r)
		local T = t + (r or 0)
		local isWide = t < CLOSE
		local isFace = not isWide and not r

		s:setLight({
			ClockTime = 17.5,
			GeographicLatitude = 23.5,
			Brightness = if isWide then 2.6 elseif r then 1.3 else 1.1,
			ExposureCompensation = if isWide then 0.15 else 0,
			Ambient = if isWide then rgb(120, 92, 96) elseif r then rgb(112, 62, 84) else rgb(96, 58, 66),
			OutdoorAmbient = if isWide then rgb(120, 92, 96) elseif r then rgb(112, 62, 84) else rgb(96, 58, 66),
			ColorShift_Top = rgb(70, 26, 4),
			EnvironmentDiffuseScale = 0.15,
			EnvironmentSpecularScale = 0.15,
		})

		-- The army. Nobody sees it after the first shot.
		if isWide then
			local parts: { BasePart }, places: { CFrame } = {}, {}
			local doneAt = 2.2 + 1.1
			if t < doneAt or not isBraced then
				isBraced = t >= doneAt
				for _, soldier in moving do
					local share = if isCalm then 0 else ramp(t, 2.2 + soldier.Row * 0.09 + soldier.Phase * 0.03, 2.55 + soldier.Row * 0.09 + soldier.Phase * 0.03)
					local bob = if isCalm then 0 else math.sin(t * 2.4 + soldier.Phase) * 0.07
					for index, part in soldier.Parts do
						table.insert(parts, part)
						table.insert(places, soldier.At * C(0, bob, 0) * soldier.Ready[index]:Lerp(soldier.Braced[index], share))
					end
				end
			end
			for _, banner in banners do
				local swing = if isCalm then 0 else math.sin(t * 3.4 + banner.Phase)
				table.insert(parts, banner.Cloth)
				table.insert(places, banner.At * A(0.12 + swing * 0.1, swing * 0.16, swing * 0.05) * C(0, -0.4, 0))
			end
			s:moveAll(parts, places)
			if beast then
				BeastIdles.pose(beast, if isCalm then 0 else t, 1)
			end
			foxGlow.BackgroundTransparency = 0.35 + math.sin(t * 5) * 0.06 + math.sin(t * 8.3) * 0.04
			for _, line in streaks do
				local way = ((t * line.Speed / 60 + line.Start) % 1) * 60 - 26
				line.Line.BackgroundTransparency = 0.55 + 0.45 * math.min(math.abs(way / 32) ^ 2, 1)
				local at = V(way, line.Y + math.sin(way * 0.13 + line.Start * 9) * 0.5, line.Z)
				s:move(line.Part, CFrame.lookAt(at, at + V(0, 0, 1)))
			end
		elseif #streaks > 0 then
			for _, line in streaks do
				s:move(line.Part, FAR)
			end
			table.clear(streaks)
		end

		-- Him
		local power = if r then ramp(r, 0, 0.1) else 0
		if r then
			-- A short and pale flash, instead of the one in the colour of his rarity: that would hide the energy.
			s.Flash, s.FlashColor = math.min(s.Flash, 0.7 * fade(r, 11)), rgb(255, 214, 218)
		end
		poseHero(HeroIdles.mix(getCalm(if isCalm then 0 else T), getFierce(if isCalm then 0 else T), power))

		-- His eye. It opens in less than a tenth of a second, a bit too far, and settles.
		local since = T - OPENS
		local open = if since < 0 then 0 elseif isCalm then ramp(since, 0, 0.3) else math.min(since / 0.075, 1) * (1 + 0.16 * fade(since - 0.075, 9))
		setLids(open)
		local face = headAt * C(EYE)
		s:move(ballPart, face * A(0, 0, TURN) * C(0, -0.05 * EYE_SIZE.Y, 0))
		s:move(lidPart, face * A(0, 0, TURN) * C(0, 0, -0.006))
		s:move(otherPart, if r then FAR else headAt * C(EYE * V(-1, 1, 1)) * A(0, 0, -TURN) * C(0, 0, -0.006))
		if since > 0 then
			local spin = if isCalm then 0 else since * 150 + 260 * (1 - math.exp(since * -3.2))
			outer.Rotation, inner.Rotation = spin, spin * -1.35
			local grown = IRIS * (1 - 0.42 * fade(since - 0.05, 7)) -- the iris widens
			for _, holder in { iris, outer, inner } do
				holder.Size = UDim2.fromScale(grown, grown)
			end
		end
		local apart = if isCalm then 0 else 0.075 * fade(since, 10)
		for index, ghost in ghosts do
			ghost.Visible = apart > 0.012
			ghost.Position = UDim2.fromScale(0.5 + apart * (if index == 1 then -1 else 1), 0.5)
		end

		-- The flare hangs in front of the eye, turned to the camera.
		local burst = fade(since, 4.2)
		local stay = if since > 0 then (if r then 0.5 else 0.22) else 0
		local eye: CFrame = s.Camera
		local toEye = (eye.Position - face.Position).Unit
		local facing = CFrame.lookAt(face.Position + toEye * (if r then 0.5 else 0.12), eye.Position)
		flare.BackgroundTransparency = 1 - math.max(burst * 0.75, stay)
		heart.BackgroundTransparency = 1 - burst * 0.8
		setStreak(streak, math.max(burst, stay * 0.5))
		setStreak(spark, burst)
		local long = if r then 0.62 else math.min(math.max(since, 0) / 0.07, 1) * (0.4 + 0.6 * burst)
		streakPart.Size, sparkPart.Size = V(math.max(3.4 * long, 0.05), if r then 0.14 else 0.07, 0.05), V(math.max(2 * long, 0.05), 0.022, 0.05)
		flarePart.Size = if r then V(1, 1, 0.05) else V(1.5, 1.5, 0.05)
		local isLit = since > 0
		s:move(flarePart, if isLit then facing else FAR)
		s:move(heartPart, if isLit and burst > 0.02 then facing * C(0, 0, -0.01) else FAR)
		s:move(streakPart, if isLit then facing * C(0, 0, -0.015) else FAR)
		s:move(sparkPart, if isLit and burst > 0.02 then facing * C(0, 0, -0.02) else FAR)
		s:move(ringPart, if isLit and not r then facing * C(0, 0, -0.025) else FAR)
		for index, ring in rings do
			local age = since - (index - 1) * 0.07
			local wide = math.clamp(1 - math.exp(age * -5.5), 0.01, 1)
			ring.Frame.AnchorPoint, ring.Frame.Position, ring.Frame.Size = V2(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(wide, wide)
			ring.Line.Thickness = math.max(7 * fade(age, 3), 0.5)
			ring.Line.Transparency = if age > 0 then math.clamp(age * 1.7, 0.1, 1) else 1
		end
		s:move(lamp, headAt * C(EYE + V(0.45, 0.05, -0.7)))
		red.Brightness = if isLow or isWide then 0 elseif since > 0 then (if r then 0.7 else 1.6) + 5 * burst else 0.5 + 0.35 * ramp(t, CLOSE, OPENS)

		-- The energy
		local parts: { BasePart }, places: { CFrame } = {}, {}
		if r then
			for _, flame in flames do
				if T >= flame.Next then
					setFlame(flame, power * (1 + 0.45 * fade(r, 2.2)), parts, places)
					flame.Next = if isCalm and power == 1 then math.huge else T + random:NextNumber(0.055, 0.1)
				end
			end
			for index, stone in stones do
				local rise = stone.High * (1 - math.exp(r * -1.5)) + math.sin(r * 1.7 + stone.Phase) * 0.18
				table.insert(parts, stone.Part)
				table.insert(places, C(stone.From + V(0, rise, 0)) * A(stone.Turn.X * r, stone.Turn.Y * r, stone.Turn.Z * r + index))
			end
			for _, crack in cracks do
				local share = ramp(r, crack.At, crack.At + 0.08)
				if share > 0 then
					local way = crack.To - crack.From
					table.insert(parts, crack.Part)
					table.insert(places, CFrame.lookAt(crack.From + way * share / 2, crack.To))
				end
			end
		end
		s:moveAll(parts, places)
		for _, pillar in pillars do
			pillar.Item.BackgroundTransparency = 1 - pillar.Power * power * (1.1 + math.sin(T * 9 + pillar.Phase * 1.7) * 0.14) * (1 + 0.5 * fade(r or 0, 2.5))
		end
		back.BackgroundTransparency = 1 - power * (0.62 + math.sin(T * 6) * 0.05)
		for _, bolt in if r and not isCalm then bolts else {} do
			if T >= bolt.Next then
				if random:NextNumber() < 0.68 then
					strike(bolt)
				else
					for _, part in bolt.Parts do
						s:move(part, FAR)
					end
				end
				bolt.Next = T + random:NextNumber(0.05, 0.13)
			end
		end
		s:move(wavePart, if r and r < 1 then C(0, 0.25, 0) * A(PI / 2, 0, 0) else FAR)
		for index, line in waves do
			local age = (r or 0) - (index - 1) * 0.1
			local wide = math.clamp(1 - math.exp(age * -3.4), 0.01, 1)
			place(line.Parent :: Frame, 0, 0, wide, wide)
			line.Thickness = 3 + 14 * fade(age, 3.2)
			line.Transparency = if age > 0 then math.clamp(age * 1.35, 0.05, 1) else 1
		end
		local split = if r then 0.42 * fade(r, 11) else 0
		for _, copy in copies do
			local isOn = split > 0.03
			for index, piece in (rig :: Rig).Pieces do
				copy.Parts[index].Transparency = if isOn then 0.45 else 1
				if isOn then
					copy.Parts[index].CFrame = piece.Part.CFrame + eye.RightVector * copy.Side * split - toEye * 0.35
				end
			end
		end
		if r and not isCalm then
			s.Shake = math.max(s.Shake, 0.035 + 0.3 * fade(r, 3))
		end

		-- The camera
		if isWide then
			local near = if isCalm then 0.5 else ramp(t, -1, CLOSE + 0.6)
			local sway = if isCalm then 0 else math.sin(t * 1.3) * 0.06
			s:look(V(mix(5.2, 3.4, near), mix(10.4, 8.2, near) + sway, mix(9.4, 6.8, near)), V(mix(5, 2, near), mix(-42, -36, near), -86), mix(60, 53, near))
		elseif isFace then
			local near = if isCalm then 0.5 else ramp(t, CLOSE - 0.6, OPENS)
			local snap = ramp(since, 0, 0.1)
			local look = (headAt * C(FACE)).Position:Lerp(face.Position, 0.25 * near + (1 - 0.25 * near) * snap)
			local away = mix(3, 2.5, near) - (if isCalm then 0 else 0.35 * snap + 0.12 * math.max(since, 0))
			s:look(look + V(-0.16 + near * 0.1, -0.06 + near * 0.04, -away), look, mix(22, 18, near) - 6.5 * snap)
		end

		-- The darkness hangs right in front of the camera of this frame.
		local dark = if isFace then 0.85 * ramp(t, CLOSE - 0.2, CLOSE + 1.2) * (1 - 0.35 * burst) else 0
		shade.BackgroundTransparency, bleed.BackgroundTransparency = 1 - dark, 1 - dark * 0.7
		if isFace then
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
