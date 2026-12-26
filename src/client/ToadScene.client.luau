--!strict
-- What players see of the giant toads in World 1, by Crisp1237: they come in a cloud of smoke, open their mouth,
-- and lay their tongue across the roof. A player who touches it flies along it into the mouth, is swallowed, and is
-- spat out all the way back to the start. For show only: Simulation/Toad decides when all of that happens, and holds the player meanwhile.
--
-- The models are in ReplicatedStorage.ToadModels, only in the place and not in this repo.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local R15Pose = require(script.Parent:WaitForChild("R15Pose"))
local Settings = require(script.Parent:WaitForChild("Settings"))
local TravelScreen = require(script.Parent:WaitForChild("TravelScreen"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Sounds = require(Shared:WaitForChild("Sounds"))
local ToadData = require(Shared:WaitForChild("ToadData"))
local VillageData = require(Shared:WaitForChild("VillageData"))
local Toad = require(Shared:WaitForChild("Simulation"):WaitForChild("Toad"))

local WORLD = 1
local UP = Vector3.yAxis
local EDGE = 1 -- studs outside the roof where the tongue bends down onto it
local OPEN, GAPE = math.rad(30), math.rad(38) -- how far the head goes up for its tongue, and to spit
local ARC = 150 -- how high they fly back to the start: a quarter of it, over the roofs
local HEARD_FROM = 260 -- studs along the course
local SMOKE, SMOKE_DARK = Color3.fromRGB(250, 244, 236), Color3.fromRGB(150, 138, 150)
local WARN = Color3.fromRGB(255, 72, 110)
local TONGUE_PIECE = ToadData.Models.ToadTongue.Size.Z

local player = Players.LocalPlayer
local map = Workspace:WaitForChild("Map")
local models = ReplicatedStorage:WaitForChild("ToadModels", 600)
if not models then
	return -- a place without them has no toads to show
end

local smooth = R15Pose.smooth
local limb, turned, bend, knee = R15Pose.limb, R15Pose.body, R15Pose.bend, R15Pose.knee

type Piece = { Part: BasePart, Size: Vector3, Middle: Vector3 }
type Giant = {
	Index: number,
	Spot: Toad.Spot, -- of this visit
	Frame: CFrame, -- its feet. Its front looks at the course
	Start: Vector3, -- the middle of the start of the course
	Folder: Folder,
	Body: { Piece },
	Head: { Piece },
	Bends: { { Piece } }, -- the two halves of the tongue: to the roof, and across it
	Tip: { Piece },
	Mark: Part,
	Smoke: Part,
	Clouds: { ParticleEmitter },
	Age: number, -- in the last frame
	Hidden: { BasePart }, -- the houses that stand where it sits
	Village: Instance?, -- and where they belong
	IsShown: boolean,
}
local giants: { Giant } = {}
local home: Folder? = nil
local builtFor = ""

-- Sounds ---------------------------------------------------------------------------------------

local function createSound(name: string, speed: number, share: number): AudioPlayer
	local sound = Instance.new("AudioPlayer")
	sound.Name = name
	sound.Asset = Sounds.List[name].Asset
	sound.Volume = Sounds.List[name].Volume * share
	sound.PlaybackSpeed = speed
	local wire = Instance.new("Wire")
	wire.SourceInstance = sound
	wire.TargetInstance = SoundService:WaitForChild("EffectsOutput")
	wire.Parent = sound
	sound.Parent = script
	return sound
end
local puff, croak = createSound("FallSand", 0.7, 0.6), createSound("ToadCroak", 0.72, 1)
local lash, slap = createSound("TimeWhoosh", 2.2, 1), createSound("WaterStep1", 0.75, 1)
local gulp, spit = createSound("ToadGulp", 0.8, 1), createSound("ToadSpit", 0.9, 1)
local croakEnds = 0

local function play(sound: AudioPlayer)
	sound.TimePosition = 0
	sound:Play()
end

-- The models -----------------------------------------------------------------------------------

local function add(folder: Instance, name: string, isLow: boolean): { Piece }
	local pieces: { Piece } = {}
	for _, model in if isLow then { name } else { name, `{name}Ink` } do
		local template = models:WaitForChild(model, 30) :: MeshPart?
		if not template then
			continue
		end
		local part = template:Clone()
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		if model ~= name then
			part.DoubleSided = false -- an outline only shows its inside
			part.CastShadow = false
		end
		part.Parent = folder
		local info = ToadData.Models[model]
		table.insert(pieces, { Part = part, Size = info.Size, Middle = info.Middle })
	end
	return pieces
end

-- So the tongue shows in the dark stages.
local function light(pieces: { Piece }): { Piece }
	if pieces[1] then
		local lamp = Instance.new("PointLight")
		lamp.Name = "Light"
		lamp.Color, lamp.Range, lamp.Brightness = WARN, 26, 3
		lamp.Parent = pieces[1].Part
	end
	return pieces
end

local HALF_TURN = CFrame.Angles(0, math.pi, 0) -- Roblox turned the models half around when they were uploaded
local function put(pieces: { Piece }, frame: CFrame, scale: Vector3)
	for _, piece in pieces do
		piece.Part.Size = piece.Size * scale
		piece.Part.CFrame = frame * CFrame.new(piece.Middle * scale) * HALF_TURN
	end
end

local function hide(pieces: { Piece })
	for _, piece in pieces do
		piece.Part.CFrame = CFrame.new(0, -900, 0)
	end
end

local function cloud(parent: Instance, name: string, color: Color3, size: number, z: number, life: NumberRange, speed: NumberRange): ParticleEmitter
	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = name
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(color)
	smoke.LightEmission, smoke.LightInfluence = 0, 0.1
	smoke.Lifetime, smoke.Speed = life, speed
	smoke.SpreadAngle = Vector2.new(180, 180)
	smoke.Shape = Enum.ParticleEmitterShape.Box
	smoke.Drag = 2.4
	smoke.Acceleration = Vector3.new(0, 5, 0)
	smoke.Rotation, smoke.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-40, 40)
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.5), NumberSequenceKeypoint.new(0.25, size), NumberSequenceKeypoint.new(1, size * 0.8) })
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(0.45, 0.2), NumberSequenceKeypoint.new(1, 1) })
	smoke.ZOffset = z
	smoke.Enabled = false
	smoke.Parent = parent
	return smoke
end

local function flat(name: string, transparency: number): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
	part.Transparency = transparency
	return part
end

-- The houses on its lot go in its smoke, and come back when it leaves. So it can sit anywhere.
local function hideHouses(giant: Giant)
	local village = Workspace:FindFirstChild("NinjaVillage")
	if not village then
		return
	end
	giant.Village = village
	local spot, start = giant.Spot, giant.Start
	for _, part in village:GetChildren() do
		if part:IsA("BasePart") and part.Size.X < 120 and not part:GetAttribute("Stays") then
			local reach = math.max(part.Size.X, part.Size.Z) * 0.42 -- it can be turned any way
			local x, along = (part.Position.X - start.X) * spot.Side, start.Z - part.Position.Z
			if x + reach > Toad.LOT_FROM and x - reach < Toad.LOT_TO and math.abs(along - spot.Along) < Toad.LOT + reach then
				table.insert(giant.Hidden, part)
			end
		end
	end
	for _, part in giant.Hidden do
		part.Parent = nil
	end
end
local function showHouses(giant: Giant)
	local village = giant.Village
	for _, part in giant.Hidden do
		if village and village.Parent then
			part.Parent = village
		else
			part:Destroy() -- another stage has begun
		end
	end
	table.clear(giant.Hidden)
end

-- Puts it where it comes this time.
local function move(giant: Giant, spot: Toad.Spot)
	giant.Spot = spot
	local at = giant.Start + Vector3.new(spot.Side * Toad.AWAY, Toad.GROUND, -spot.Along)
	giant.Frame = CFrame.new(at) * CFrame.Angles(0, -spot.Side * math.pi / 2, 0)
	giant.Smoke.CFrame = CFrame.new(at + UP * 26)
	giant.Mark.CFrame = CFrame.new(giant.Start + Vector3.new(0, spot.Up + 0.08, -spot.Along)) -- across the roof
end

local stageNow = 0
local function build(middle: number, stage: number, isLow: boolean)
	stageNow = stage
	local folder = Instance.new("Folder")
	folder.Name = "Toads"
	folder.Parent = Workspace
	home = folder
	local start = Vector3.new(middle, VillageData.Start.Y, VillageData.Start.Z)
	for index = 1, Toad.getCount(stage) do
		local spot, age = Toad.getSpot(stage, index, time())
		local own = Instance.new("Folder")
		own.Name = "Toad"
		local smoke = flat("Smoke", 1)
		smoke.Size = Vector3.new(50, 50, 62)
		smoke.Parent = folder
		-- A line across the roof where the tongue will be.
		local mark = flat("Mark", 1)
		mark.Material = Enum.Material.Neon
		mark.Color = WARN
		mark.Size = Vector3.new(Toad.HALF * 2, 0.1, 4.2)
		mark.Parent = folder
		local giant: Giant = {
			Index = index,
			Spot = spot,
			Frame = CFrame.identity,
			Start = start,
			Folder = own,
			Body = add(own, "ToadBody", isLow),
			Head = add(own, "ToadHead", isLow),
			Bends = { add(own, "ToadTongue", isLow), add(own, "ToadTongue", isLow) },
			Tip = light(add(own, "ToadTip", isLow)),
			Mark = mark,
			Smoke = smoke,
			Clouds = {
				cloud(smoke, "DarkTwin", SMOKE_DARK, 10, -4, NumberRange.new(0.8, 1.5), NumberRange.new(10, 26)),
				cloud(smoke, "Body", SMOKE, 10, 2, NumberRange.new(0.6, 1.2), NumberRange.new(8, 24)),
			},
			Age = age,
			Hidden = {},
			IsShown = false,
		}
		move(giant, spot)
		table.insert(giants, giant)
	end
end

local function clear()
	if home then
		home:Destroy()
		home = nil
	end
	for _, giant in giants do
		giant.Folder:Destroy()
		showHouses(giant)
	end
	table.clear(giants)
end

local function update()
	local island = map:FindFirstChild(player:GetAttribute("Island") or "")
	local middle = island and island:GetAttribute("Middle")
	local stage = player:GetAttribute("PlayStage")
	local isLow = Settings.get("LowGraphics") == true
	local isThere = island ~= nil and island:GetAttribute("Village") == true and player:GetAttribute("PlayLevel") == WORLD
	local wanted = if isThere and type(middle) == "number" and type(stage) == "number" and stage >= Toad.FROM_STAGE then `{middle} {stage} {isLow}` else ""
	if wanted ~= builtFor then
		builtFor = wanted
		clear()
		if wanted ~= "" then
			build(middle :: number, stage :: number, isLow)
		end
	end
end

-- The tongue -----------------------------------------------------------------------------------

-- Where the tongue comes out, where it bends, and which way it goes over the roof.
local function getPath(giant: Giant): (Vector3, Vector3, Vector3)
	local spot = giant.Spot
	local bendAt = giant.Start + Vector3.new(spot.Side * (Toad.HALF + EDGE), spot.Up + Toad.TONGUE_UP, -spot.Along)
	return giant.Frame * ToadData.Mouth, bendAt, Vector3.new(-spot.Side, 0, 0)
end

local function stretch(pieces: { Piece }, from: Vector3, to: Vector3)
	local long = (to - from).Magnitude
	if long < 0.2 then
		hide(pieces)
		return
	end
	put(pieces, CFrame.lookAt((from + to) / 2, to), Vector3.new(1, 1, long / TONGUE_PIECE))
end

-- out is how many studs of it are out, along its path.
local function drawTongue(giant: Giant, out: number)
	if out <= 0.2 then
		hide(giant.Bends[1])
		hide(giant.Bends[2])
		hide(giant.Tip)
		return
	end
	local from, bendAt, way = getPath(giant)
	local first = (bendAt - from).Magnitude
	local slope = (bendAt - from).Unit
	stretch(giant.Bends[1], from, from + slope * math.min(out, first + 0.4))
	stretch(giant.Bends[2], bendAt, bendAt + way * math.max(out - first, 0))
	local tip = if out > first then CFrame.lookAlong(bendAt + way * (out - first), way) else CFrame.lookAlong(from + slope * out, slope)
	put(giant.Tip, tip, Vector3.one)
end

-- A caught player ------------------------------------------------------------------------------

local posed: R15Pose.Body? = nil
RunService.PreSimulation:Connect(function()
	if posed then
		R15Pose.putBack(posed)
		posed = nil
	end
end)

-- Arms and legs fly behind them on the way in. On the way out they tumble, and land in a crouch.
local function getPose(share: number, isOut: boolean): R15Pose.Pose
	local kick = if GuiService.ReducedMotionEnabled then 0 else math.sin(share * 26) * (1 - share * 0.5)
	return {
		UpperTorso = turned(-14),
		Head = turned(-18),
		RightUpperArm = limb(1, 150 + 20 * kick, 34),
		LeftUpperArm = limb(-1, 150 - 20 * kick, 34),
		RightLowerArm = bend(20),
		LeftLowerArm = bend(20),
		RightUpperLeg = limb(1, (if isOut then 50 else 10) + 30 * kick, 12),
		LeftUpperLeg = limb(-1, (if isOut then 50 else 10) - 30 * kick, 12),
		RightLowerLeg = knee(40),
		LeftLowerLeg = knee(40),
	}
end

-- Their heroes and the box go with them. CarryPose puts all of them back in every frame.
local function moveHeroes(character: Model, root: BasePart, offset: Vector3)
	local first = character:FindFirstChild("CarriedFighter1") :: Model?
	local joint = first and first.PrimaryPart and first.PrimaryPart:FindFirstChild("StackJoint") :: Weld?
	if joint then
		joint.C0 = CFrame.new(root.CFrame:VectorToObjectSpace(offset)) * joint.C0 -- the others hang on the first one
	end
	for _, box in Workspace:GetChildren() do
		if box.Name == "CarryBox" and box:IsA("Model") and (box:GetPivot().Position - root.Position).Magnitude < 5 then
			box:PivotTo(box:GetPivot() + offset)
		end
	end
end

local function drawPlayer(character: Model, root: BasePart, place: Vector3, spin: number, pose: R15Pose.Pose, share: number)
	local person = R15Pose.getBody(character)
	if not person then
		return
	end
	local whole = table.clone(person.Shown or R15Pose.read(person))
	R15Pose.blend(whole, pose, share)
	local offset = place - root.Position
	whole.LowerTorso = CFrame.new(root.CFrame:VectorToObjectSpace(offset) / person.Scale) * CFrame.Angles(spin, 0, 0) * whole.LowerTorso
	R15Pose.put(person, whole)
	posed = person
	moveHeroes(character, root, offset)
end

-- The camera turns to the toad and back. With reduced motion, or when something else has it, it stays.
local isFilming, view = false, 70
-- place is where the player is drawn. On the way out it flies along with them, so they see the toad get smaller.
local function film(giant: Giant, place: Vector3, age: number)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	if not isFilming then
		if age > 0.3 or camera.CameraType ~= Enum.CameraType.Custom or GuiService.ReducedMotionEnabled or TravelScreen.isUp() then
			return
		end
		isFilming, view = true, camera.FieldOfView
		camera.CameraType = Enum.CameraType.Scriptable
	end
	local side, up = giant.Spot.Side, giant.Spot.Up
	local eye = giant.Start + Vector3.new(side * 16, up + 19, -giant.Spot.Along + 30)
	local shot = CFrame.lookAt(eye, giant.Frame * Vector3.new(0, 36, 18))
	local aim = place + UP * 1.6
	local after = CFrame.lookAt(aim, aim + Vector3.new(0, -1.1, -4)) * CFrame.new(0, 0, 14)
	local back = smooth((age - Toad.SPIT - 0.12) / 0.6)
	-- Frame by frame towards it, so it starts from wherever the camera was.
	camera.CFrame = if back > 0 then shot:Lerp(after, back) else camera.CFrame:Lerp(shot, math.min(0.14 + age * 0.5, 1))
	camera.Focus = CFrame.new(place)
end
local function stopFilm()
	if isFilming then
		isFilming = false
		local camera = Workspace.CurrentCamera
		if camera then
			camera.CameraType = Enum.CameraType.Custom
			camera.FieldOfView = view
		end
	end
end

local lastCaught, lastAge = 0, 0
local wasHidden = false
local function setHidden(character: Model, isHidden: boolean)
	if not isHidden and not wasHidden then
		return
	end
	wasHidden = isHidden
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = if isHidden then 1 else 0
		end
	end
end

-- Every frame ----------------------------------------------------------------------------------

local function emit(giant: Giant, count: number)
	if Settings.get("LowGraphics") then
		count = math.floor(count / 3)
	end
	giant.Clouds[1]:Emit(count)
	giant.Clouds[2]:Emit(count)
end

-- caught is how long this toad has had the player, or nil.
local function drawGiant(giant: Giant, now: number, character: Model?, root: BasePart?, caught: number?, from: Vector3?)
	local spotNow, age = Toad.getSpot(stageNow, giant.Index, now)
	if spotNow.Visit ~= giant.Spot.Visit and not caught then
		showHouses(giant)
		move(giant, spotNow)
	end
	local before = giant.Age
	giant.Age = age
	local isNear = root ~= nil and math.abs(giant.Start.Z - giant.Spot.Along - root.Position.Z) < HEARD_FROM
	local function passed(moment: number): boolean
		return before < moment and age >= moment
	end
	if age < before and age < 1 then
		emit(giant, 110)
		if isNear then
			play(puff)
		end
	elseif passed(Toad.LEAVES - 0.08) and not caught then
		emit(giant, 110)
	end

	-- An ability of this player has blown it away. It stays until it has spat a player out.
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local isScared = humanoid ~= nil and Toad.isScared(humanoid, spotNow.Visit)
	local isShown = caught ~= nil or (age > 0.1 and age < Toad.LEAVES and not isScared)
	if isShown ~= giant.IsShown then
		giant.IsShown = isShown
		giant.Folder.Parent = if isShown then home else nil
		if isShown then
			hideHouses(giant)
		else
			showHouses(giant)
		end
		if not isShown and age < Toad.LEAVES then
			emit(giant, 110) -- it only stayed for the player
		end
	end
	local warns = if caught or age < Toad.OPENS or age > Toad.SHOOTS + 0.2 then 0 else smooth((age - Toad.OPENS) / 0.3)
	giant.Mark.Transparency = 1 - warns * (0.5 + 0.2 * math.sin(age * 22))
	if not isShown then
		return
	end

	local mouth, bendAt = getPath(giant)
	local whole = (bendAt - mouth).Magnitude + Toad.HALF * 2 + EDGE
	local open, out, tall = 0, 0, 1
	if caught and from and character and root then
		local spot = giant.Spot
		local shown = giant.Frame * ToadData.Belly -- where they are drawn
		local first = (bendAt - mouth).Magnitude
		local across = math.max(math.abs(bendAt.X - from.X), 0)
		if caught < Toad.PULL_TIME then
			-- Stuck to the tip: over the roof, and up into the mouth.
			local share = caught / Toad.PULL_TIME
			local left = (first + across) * (1 - share * share)
			local place = if left > first then Vector3.new(bendAt.X - spot.Side * (left - first), bendAt.Y + 1.6, bendAt.Z) else mouth + (bendAt - mouth).Unit * left + UP * 1.6 * (left / first)
			place = from:Lerp(place, smooth(share / 0.2))
			open, out, shown = OPEN, left, place
			drawPlayer(character, root, place, 0, getPose(share, false), smooth(share / 0.2))
			setHidden(character, false)
		elseif caught < Toad.SPIT then
			local inside = caught - Toad.PULL_TIME
			open = OPEN * (1 - smooth(inside / 0.12))
			-- It gulps, swells, and squeezes down before it spits.
			tall = 1 + 0.05 * math.sin(smooth(inside / 0.4) * math.pi * 2) - 0.08 * smooth((inside - 0.65) / 0.35)
			drawPlayer(character, root, shown, 0, getPose(0, false), 1)
			setHidden(character, true)
		else
			local share = math.clamp((caught - Toad.SPIT) / (Toad.TIME - Toad.SPIT), 0, 1)
			open = GAPE * smooth(share / 0.05) * (1 - smooth((share - 0.3) / 0.2))
			tall = 1 + 0.07 * (1 - smooth(share / 0.25))
			shown = mouth:Lerp(Toad.getLanding(giant.Start.X), share) + UP * ARC * share * (1 - share)
			local spin = if GuiService.ReducedMotionEnabled then 0 else -3 * math.pi * 2 * smooth(share)
			drawPlayer(character, root, shown, spin, getPose(share, true), 1 - smooth((share - 0.92) / 0.08))
			setHidden(character, false)
		end
		film(giant, shown, caught)
	else
		out = whole * Toad.getReach(age)
		open = OPEN * smooth((age - Toad.OPENS) / 0.45) * (1 - smooth((age - Toad.PULLS - Toad.REACHES) / 0.25))
		-- It pops up like jelly, breathes, and ducks a little before the tongue comes.
		local pop = math.max(1 - age / 0.7, 0)
		tall = 1 - 0.28 * pop * math.cos(age * 16) + 0.012 * math.sin(now * 2.6) - 0.05 * smooth((age - Toad.SHOOTS + 0.35) / 0.25) * (1 - smooth((age - Toad.SHOOTS) / 0.1))
	end
	local wide = 1 + (1 - tall) * 0.45
	local scale = Vector3.new(wide, tall, wide)
	put(giant.Body, giant.Frame, scale)
	put(giant.Head, giant.Frame * CFrame.new(ToadData.Hinge * scale) * CFrame.Angles(-open, 0, 0), scale)
	drawTongue(giant, out)

	if isNear and not caught then
		if passed(Toad.OPENS - 0.5) then
			play(croak)
			croakEnds = os.clock() + 1.3
		elseif passed(Toad.SHOOTS) then
			play(lash)
		elseif passed(Toad.SHOOTS + Toad.REACHES) then
			play(slap)
		end
	end
end

RunService:BindToRenderStep("ToadScene", Enum.RenderPriority.Last.Value, function()
	if croakEnds > 0 and os.clock() > croakEnds then
		croak:Stop()
		croakEnds = 0
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local now = time()
	local at = if humanoid then Toad.getCaught(humanoid) else 0
	local from = humanoid and humanoid:GetAttribute("ToadFrom")
	local has: Giant? = nil
	if at > 0 and typeof(from) == "Vector3" and now - at < Toad.TIME then
		for _, giant in giants do
			local far = math.abs(giant.Start.Z - giant.Spot.Along - from.Z)
			if far < 10 then
				has = giant
			end
		end
	end
	local age = now - at
	if has then
		if at ~= lastCaught then
			lastCaught, lastAge = at, 0
			play(slap)
		end
		if lastAge < Toad.PULL_TIME and age >= Toad.PULL_TIME then
			play(gulp)
		elseif lastAge < Toad.SPIT and age >= Toad.SPIT then
			play(spit)
		end
		lastAge = age
	else
		stopFilm()
		if character then
			setHidden(character, false)
		end
	end
	for _, giant in giants do
		if giant == has then
			drawGiant(giant, now, character, root, age, from :: Vector3)
		else
			drawGiant(giant, now, character, root, nil, nil)
		end
	end
end)

Settings.onChanged("LowGraphics", update)
while true do
	update()
	task.wait(0.25)
end
