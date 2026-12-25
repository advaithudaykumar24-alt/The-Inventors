--!strict
-- For show only: brings the race portal in town to life. Town/RaceGate builds what stands still.
--
-- A storm of real 3D models turns in the hole: it is dark at the edge, red and gold further in, and white in
-- the middle. Rings and splinters fly into it. The more racers wait and the closer the start is, the faster
-- and brighter all of it gets. The eight lamps round the hole light up one by one during the countdown, each with a
-- bolt into the middle, and the line on the board says who waits.
--
-- The models are in ReplicatedStorage.TownEffectModels, only in the place and not in the repo. Don't delete
-- or rename them. Without them the hole stays dark, and the lamps and the board still work.
-- Low graphics keeps only a storm that stands still. Reduced motion has no flying pieces and no bursts, and
-- turns slowly. There is never more than one burst in two seconds.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local RaceConfig = require(ReplicatedStorage.Shared:WaitForChild("Race"):WaitForChild("RaceConfig"))
local Settings = require(script.Parent:WaitForChild("Settings"))

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local RGB = Color3.fromRGB
local PI = math.pi

-- Every colour has a deep body, and a light that shines out of it.
type Paint = { Body: Color3, Light: Color3 }
local DARK: Paint = { Body = RGB(70, 8, 16), Light = RGB(150, 16, 20) }
local RED: Paint = { Body = RGB(214, 30, 20), Light = RGB(255, 70, 30) }
local GOLD: Paint = { Body = RGB(255, 128, 10), Light = RGB(255, 186, 80) }
local HOT: Paint = { Body = RGB(255, 206, 120), Light = RGB(255, 232, 180) }
local WHITE: Paint = { Body = RGB(255, 255, 255), Light = RGB(255, 255, 255) }
local CYAN: Paint = { Body = RGB(16, 170, 255), Light = RGB(120, 225, 255) }

local LAMP_OFF, LAMP_ON = RGB(62, 18, 8), RGB(120, 235, 255)
local ARROW_OFF, ARROW_ON = RGB(92, 34, 10), RGB(255, 190, 90)
local LAMPS, ARROWS = 8, 3

-- The storm, from the back of the drum to the front. Wide and Long are in studs, Back is how far behind the
-- ring, and Turn how fast it turns.
type Layer = { Model: string, Paint: Paint, Glow: number, Wide: number, Long: number, Back: number, Turn: number, Clear: number }
local STORM: { Layer } = {
	{ Model = "Storm", Paint = DARK, Glow = 1.2, Wide = 14, Long = 3, Back = 4.6, Turn = 0.7, Clear = 0 },
	{ Model = "Storm", Paint = RED, Glow = 2.2, Wide = 9.5, Long = 2.6, Back = 4, Turn = 1.3, Clear = 0 },
	{ Model = "Swirl", Paint = RED, Glow = 3, Wide = 12.6, Long = 5, Back = 2.4, Turn = 1.6, Clear = 0.05 },
	{ Model = "Swirl", Paint = GOLD, Glow = 4, Wide = 9, Long = 4.4, Back = 2.8, Turn = 2.3, Clear = 0 },
}
local RINGS, RING_TIME = 3, 2.4 -- seconds that a ring takes from the front to the middle
local SHARDS, SHARD_TIME = 9, 2.2
local INNER, DEEP = 6.3, 5 -- studs, of the hole
local NEAR = 230 -- studs. Further away, everything rests.
local BURST_TIME, BURST_REST = 0.7, 2 -- seconds
local BOLT_TIME = 0.28

local player = Players.LocalPlayer
local races = Workspace:WaitForChild("Race")

type Piece = { Part: MeshPart, Look: SurfaceAppearance?, Size: Vector3 }
type Blade = { Part: BasePart, Offset: CFrame }
type Stage = {
	Gate: Model,
	Middle: CFrame, -- the front of the hole, looking out of it
	Folder: Folder,
	Layers: { { Plan: Layer, Piece: Piece } },
	Core: Part, -- the light at the end, with rays round it
	Rays: Piece?,
	Bolts: { Piece },
	Rings: { Piece },
	Shards: { Piece },
	Burst: { Piece },
	Sparks: ParticleEmitter?,
	Light: PointLight,
	Blades: { Blade },
	Lamps: { { BasePart } },
	Arrows: { { BasePart } },
	Status: TextLabel?,
	Prompt: ProximityPrompt?,
	Turn: number, -- how far everything has turned
	Heat: number, -- 0 is calm, and 1 is just before the start
	BurstAt: number,
	Lit: number, -- lamps
	BoltAt: number,
	Waiting: number,
	WasRunning: boolean,
	Next: number, -- when the lamps and the board change again
	Loop: RBXScriptConnection?,
}
local stage: Stage? = nil

local function getNumber(name: string): number?
	local value = races:GetAttribute(name)
	return if type(value) == "number" then value else nil
end

-- Pieces ----------------------------------------------------------------------------------

local function createPiece(parent: Instance, models: Instance?, name: string, paint: Paint, glow: number): Piece?
	local model = models and models:FindFirstChild(name)
	if not model or not model:IsA("MeshPart") then
		return nil
	end
	local part = model:Clone()
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.CastShadow = false
	part.Transparency = 1
	part.Color = paint.Body
	local look = part:FindFirstChildOfClass("SurfaceAppearance")
	if look then
		look.Color = paint.Body
		look.EmissiveTint = paint.Light
		look.EmissiveStrength = glow
	end
	part.Parent = parent
	return { Part = part, Look = look, Size = part.Size }
end

-- The models stand up along Y. at has its Y along the way out of the hole.
local function show(piece: Piece, at: CFrame, size: Vector3, clear: number)
	piece.Part.Size = size
	piece.Part.CFrame = at
	piece.Part.Transparency = math.clamp(clear, 0, 1)
end

local function createSparks(parent: Instance, middle: CFrame): ParticleEmitter
	local part = Instance.new("Part")
	part.Name = "Sparks"
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = V(9, 9, 0.2)
	part.CFrame = middle * C(0, 0, -3)
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(RGB(255, 240, 214), GOLD.Body)
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.25, 0.45), NumberSequenceKeypoint.new(1, 0.1) })
	sparks.EmissionDirection = Enum.NormalId.Back
	sparks.Speed = NumberRange.new(1, 3)
	sparks.Acceleration = -middle.LookVector * 5 -- into the hole
	sparks.Lifetime = NumberRange.new(1, 1.6)
	sparks.SpreadAngle = Vector2.new(20, 20)
	sparks.LightEmission, sparks.LightInfluence = 0.8, 0
	sparks.Rate = 0
	sparks.Parent = part
	part.Parent = parent
	return sparks
end

-- Building --------------------------------------------------------------------------------

local function build(gate: Model, mouth: BasePart): Stage
	local isLow, isCalm = Settings.get("LowGraphics"), GuiService.ReducedMotionEnabled
	local models = ReplicatedStorage:FindFirstChild("TownEffectModels")
	local folder = Instance.new("Folder")
	folder.Name = "RacePortalEffects"
	local middle = mouth.CFrame
	local isTouch = UserInputService.PreferredInput == Enum.PreferredInput.Touch

	local function addMany(count: number, name: string, paint: Paint, glow: number): { Piece }
		local pieces: { Piece } = {}
		for _ = 1, if isLow or isCalm then 0 else count do
			local piece = createPiece(folder, models, name, paint, glow)
			if piece then
				table.insert(pieces, piece)
			end
		end
		return pieces
	end

	local layers = {}
	for index, plan in STORM do
		local piece = if isLow and index % 2 == 1 then nil else createPiece(folder, models, plan.Model, plan.Paint, plan.Glow)
		if piece then
			table.insert(layers, { Plan = plan, Piece = piece })
		end
	end
	local shards = addMany(if isTouch then SHARDS // 2 else SHARDS, "Shard", GOLD, 4)

	local bolts = addMany(1, "BoltA", WHITE, 0)
	table.move(addMany(1, "BoltGlowA", CYAN, 0), 1, 1, 2, bolts)

	local light = Instance.new("PointLight")
	light.Color = GOLD.Body
	light.Range = 16
	light.Parent = mouth

	local core = Instance.new("Part")
	core.Name = "Core"
	core.Shape = Enum.PartType.Ball
	core.Material = Enum.Material.Neon
	core.Color = RGB(255, 244, 222)
	core.Anchored = true
	core.CanCollide, core.CanTouch, core.CanQuery = false, false, false
	core.CastShadow = false
	core.Parent = folder

	local new: Stage = {
		Gate = gate,
		Middle = middle,
		Folder = folder,
		Layers = layers,
		Core = core,
		Rays = createPiece(folder, models, "Burst", HOT, 7),
		Bolts = bolts,
		Rings = addMany(RINGS, "Rune", GOLD, 5),
		Shards = shards,
		Burst = addMany(1, "Burst", GOLD, 6),
		Sparks = if isLow or isCalm then nil else createSparks(folder, middle),
		Light = light,
		Blades = {},
		Lamps = {},
		Arrows = {},
		Status = nil,
		Prompt = mouth:FindFirstChildWhichIsA("ProximityPrompt", true),
		Turn = 0,
		Heat = 0,
		BurstAt = 0,
		Lit = 0,
		BoltAt = 0,
		Waiting = getNumber("Waiting") or 0,
		WasRunning = races:GetAttribute("IsRunning") == true,
		Next = 0,
		Loop = nil,
	}
	for _ = 1, LAMPS do
		table.insert(new.Lamps, {} :: { BasePart })
	end
	for _ = 1, ARROWS do
		table.insert(new.Arrows, {} :: { BasePart })
	end
	for _, part in gate:GetDescendants() do
		if part:IsA("BasePart") then
			local kind, index = part.Name:match("^(%a+)(%d*)$")
			local group = if kind == "Lamp" then new.Lamps elseif kind == "Arrow" then new.Arrows else nil
			local place = group and group[tonumber(index) or 0]
			if place then
				table.insert(place, part)
			elseif part.Name == "Blade" then
				table.insert(new.Blades, { Part = part, Offset = middle:ToObjectSpace(part.CFrame) })
			elseif part.Name == "Status" then
				new.Status = part:FindFirstChildWhichIsA("TextLabel", true)
			end
		end
	end
	folder.Parent = Workspace
	return new
end

-- Moving ----------------------------------------------------------------------------------

local OUT = A(-PI / 2, 0, 0) -- turns the top of a model out of the hole

local function moveStorm(self: Stage, now: number)
	for index, layer in self.Layers do
		local plan = layer.Plan
		local wide = plan.Wide * (1 + math.sin(now * 1.7 + index) * 0.02 + self.Heat * 0.04)
		local at = self.Middle * C(0, 0, plan.Back) * OUT * A(0, self.Turn * plan.Turn, 0)
		show(layer.Piece, at, V(wide, plan.Long, wide), plan.Clear)
		if layer.Piece.Look then
			layer.Piece.Look.EmissiveStrength = plan.Glow * (1 + self.Heat * 0.8)
		end
	end
	local size = 1.2 + math.sin(now * 3) * 0.1 + self.Heat * 1.2
	self.Core.Size = V(size, size, size)
	self.Core.CFrame = self.Middle * C(0, 0, DEEP - 0.5)
	if self.Rays then
		show(self.Rays, self.Middle * C(0, 0, DEEP - 0.8) * OUT * A(0, -self.Turn * 0.6, 0), V(size * 3, size * 0.9, size * 3), 0.1)
	end
end

local function moveFlying(self: Stage, now: number)
	for index, ring in self.Rings do
		local share = (self.Turn * 0.5 / RING_TIME + index / #self.Rings) % 1
		local wide = INNER * 2 * (1 - share ^ 1.6 * 0.88)
		local at = self.Middle * C(0, 0, share ^ 1.3 * DEEP - 0.3) * OUT * A(0, -self.Turn * 0.8 - index, 0)
		show(ring, at, V(wide, 0.5, wide), 1 - math.min(share * 4, (1 - share) * 3, 1))
	end
	for index, shard in self.Shards do
		local share = (self.Turn * 0.5 / SHARD_TIME + index / #self.Shards) % 1
		local angle = index * 2.4 + self.Turn * 0.4 + share * share * 5
		local far = INNER * (1.12 - share)
		local at = self.Middle * A(0, 0, angle) * C(0, far, share * DEEP * 0.8 - 1.6 * (1 - share)) * A(now * 2 + index, angle, 0)
		local size = 1.3 * (1 - share * 0.7)
		show(shard, at, V(size * 0.37, size, size * 0.37), if share < 0.1 then 1 - share * 10 else 0)
	end
	local share = (now - self.BurstAt) / BURST_TIME
	for _, burst in self.Burst do
		if share < 1 then
			local wide = 4 + 11 * (1 - (1 - share) ^ 3)
			show(burst, self.Middle * C(0, 0, 1 - share * 2.5) * OUT * A(0, share, 0), V(wide, wide * 0.4, wide), share ^ 2)
		else
			burst.Part.Transparency = 1
		end
	end

	-- From the lamp that just lit up to the light in the middle.
	local flash = (now - self.BoltAt) / BOLT_TIME
	for index, bolt in self.Bolts do
		if flash < 1 then
			local lamp = (self.Middle * A(0, 0, (self.Lit - (LAMPS + 1) / 2) * PI / 5) * C(0, 7.4, -1.4)).Position
			local core = self.Core.Position
			local long, wide = (core - lamp).Magnitude, if index == 1 then 2 else 2.6
			show(bolt, CFrame.lookAt((lamp + core) / 2, core) * A(-PI / 2, 0, 0), V(wide, long, wide), math.max(flash, if index == 1 then 0 else 0.45))
		else
			bolt.Part.Transparency = 1
		end
	end
end

local function getStatus(waiting: number, starts: number?, isRunning: boolean): string
	local count = `{waiting}/{RaceConfig.Track.Racers}`
	if isRunning then
		return if waiting > 0 then `{count} WAIT FOR THE NEXT ONE` else "A MATCH IS RUNNING"
	elseif starts then
		return `{count} PLAYERS   {math.max(math.ceil(starts - Workspace:GetServerTimeNow()), 0)}`
	end
	return if waiting > 0 then `{count} WAITING` else "STEP IN TO PLAY"
end

-- The lamps, arrows and words change a few times a second.
local function updateSigns(self: Stage, now: number)
	local waiting, starts = getNumber("Waiting") or 0, getNumber("CountsUntil")
	local isRunning = races:GetAttribute("IsRunning") == true
	local left = if starts then math.clamp((starts - Workspace:GetServerTimeNow()) / RaceConfig.Gate.Countdown, 0, 1) else 1
	local lit = math.ceil((1 - left) * LAMPS)
	for index, lamps in self.Lamps do
		for _, lamp in lamps do
			lamp.Color = if index <= lit then LAMP_ON else LAMP_OFF
		end
	end
	if lit > self.Lit then
		self.BoltAt = now
	end
	self.Lit = lit
	local isStill = GuiService.ReducedMotionEnabled or Settings.get("LowGraphics")
	for index, arrows in self.Arrows do
		for _, arrow in arrows do
			arrow.Color = if isStill or math.floor(now * 4) % (ARROWS + 1) == index - 1 then ARROW_ON else ARROW_OFF
		end
	end
	if self.Status then
		self.Status.Text = getStatus(waiting, starts, isRunning)
	end
	if self.Prompt then
		self.Prompt.Enabled = player:GetAttribute("RaceQueued") ~= true
	end

	local hasNews = waiting > self.Waiting or isRunning and not self.WasRunning
	if hasNews and now - self.BurstAt > BURST_REST then
		self.BurstAt = now
		if self.Sparks then
			self.Sparks:Emit(20)
		end
	end
	self.Waiting, self.WasRunning = waiting, isRunning
end

local function getHeat(): number
	local starts = getNumber("CountsUntil")
	if starts then
		return 1 - 0.6 * math.clamp((starts - Workspace:GetServerTimeNow()) / RaceConfig.Gate.Countdown, 0, 1)
	end
	return if (getNumber("Waiting") or 0) > 0 then 0.3 else 0
end

local function step(self: Stage, passed: number)
	local camera = Workspace.CurrentCamera
	local way = if camera then self.Middle.Position - camera.CFrame.Position else Vector3.zero
	if not camera or way.Magnitude > NEAR or way:Dot(camera.CFrame.LookVector) < -20 then
		return
	end
	local now = Workspace:GetServerTimeNow()
	self.Heat += (getHeat() - self.Heat) * math.min(passed * 2, 1)
	self.Turn += passed * (if GuiService.ReducedMotionEnabled then 0.25 else 1 + self.Heat * 1.6)
	if now > self.Next then
		self.Next = now + 0.1
		updateSigns(self, now)
	end
	moveStorm(self, now)
	moveFlying(self, now)
	self.Light.Brightness = 0.7 + self.Heat * 0.9 + math.sin(now * 5) * 0.06
	if self.Sparks then
		self.Sparks.Rate = 9 + self.Heat * 16
	end
	for _, blade in self.Blades do
		blade.Part.CFrame = self.Middle * A(0, 0, self.Turn * 0.35) * blade.Offset
	end
end

-- Starting and stopping -------------------------------------------------------------------

local function stop()
	local old = stage
	if old then
		stage = nil
		if old.Loop then
			old.Loop:Disconnect()
		end
		old.Light:Destroy()
		old.Folder:Destroy()
	end
end

local function update()
	stop()
	local gate = CollectionService:GetTagged("RacePortal")[1]
	local mouth = gate and gate:FindFirstChild("Mouth")
	if not gate or not gate:IsA("Model") or not mouth or not mouth:IsA("BasePart") or not gate:IsDescendantOf(Workspace) then
		return
	end
	local new = build(gate, mouth)
	stage = new
	if Settings.get("LowGraphics") then -- one picture, and only the signs change
		moveStorm(new, 0)
		new.Light.Enabled = false
		new.Loop = RunService.PreRender:Connect(function()
			local now = Workspace:GetServerTimeNow()
			if now > new.Next then
				new.Next = now + 0.25
				updateSigns(new, now)
			end
		end)
	else
		new.Loop = RunService.PreRender:Connect(function(passed)
			step(new, passed)
		end)
	end
end

local function updateSoon()
	task.defer(update)
end
CollectionService:GetInstanceAddedSignal("RacePortal"):Connect(updateSoon)
CollectionService:GetInstanceRemovedSignal("RacePortal"):Connect(updateSoon)
Settings.onChanged("LowGraphics", update)
ReplicatedStorage:WaitForChild("TownEffectModels", 30)
update()
