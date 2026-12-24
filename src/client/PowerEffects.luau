--!strict
-- For show only: what the ability of each hero looks like. Every hero has its own effect, made of real 3D
-- pieces. play is what flies around the one who uses it. strike is what a rival sees when it hits them, and
-- trap is what lies on the track (only in races, from RaceEffects). A hero without an effect of its own gets
-- the one of its role. Low graphics turns it all off, except the signs that a rival needs to see.
--
-- Keep the middle of the screen free: the camera is right behind the player who runs.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Fighters = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Fighters"))
local AbilityEffects = require(script.Parent:WaitForChild("AbilityEffects"))
local Settings = require(script.Parent:WaitForChild("Settings"))

local Kit = AbilityEffects.Kit
local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local M = Enum.Material
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local PI = math.pi
local flat = V(1, 0, 1)
local random = Random.new()

type IsOn = () -> boolean
type Play = (character: Model, root: BasePart, isOn: IsOn, isOwn: boolean) -> ()
type Strike = (root: BasePart, time: number, from: Vector3) -> ()
type Trap = (at: Vector3, radius: number, isOn: IsOn) -> ()
type Look = {
	Color: Color3,
	Move: string, -- in PlayerMoves
	Play: Play,
	Strike: Strike?,
	Trap: Trap?,
}

local PowerEffects = {}

----------------------------------------------------------------------
-- Tools
----------------------------------------------------------------------
type Shape = "Block" | "Ball" | "Rod" | "Wedge"

-- One 3D piece. A Rod stands along Y, and a Ball can be flat or long.
local function piece(shape: Shape, size: Vector3, place: CFrame, color: Color3, material: Enum.Material?, clear: number?): Part
	local part = Kit.createPart(size, place)
	if shape == "Wedge" then
		local wedge = Instance.new("SpecialMesh")
		wedge.MeshType = Enum.MeshType.Wedge
		wedge.Parent = part
	elseif shape == "Ball" then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	elseif shape == "Rod" then
		local mesh = Instance.new("CylinderMesh")
		mesh.Parent = part
	end
	part.Material = material or M.SmoothPlastic
	part.Color = color
	part.Transparency = clear or 0
	part.Parent = Kit.Folder
	return part
end

local function remove(part: Instance, time: number)
	task.delay(time + 0.05, part.Destroy, part)
end

-- Fades a piece and takes it away.
local function fade(part: BasePart, time: number, goal: { [string]: any }?)
	local wanted: { [string]: any } = goal or {}
	wanted.Transparency = 1
	Kit.tween(part, time, wanted, Enum.EasingStyle.Sine)
	remove(part, time)
end

-- Runs in every frame while isOn says so. passed is the time since it started.
local function every(root: BasePart, isOn: IsOn, step: (passed: number, deltaTime: number) -> ())
	local passed = 0
	while isOn() and root.Parent do
		local deltaTime = RunService.PreRender:Wait()
		passed += deltaTime
		step(passed, deltaTime)
	end
end

local function onFloor(root: BasePart): boolean
	return root:GetAttribute("InAir") ~= true
end

local function facing(root: BasePart): CFrame
	return CFrame.lookAlong(root.Position, Kit.getAhead(root))
end

-- A ring of light lying at some height that turns, until it is told to go.
local function halo(radius: number, thick: number, color: Color3, turned: number?): (Part, () -> ())
	local hub = Kit.createHub(Vector3.one * 0.1, C(0, -500, 0))
	local outline = Kit.createOutline(hub, radius * 0.2, 0, color, turned)
	Kit.widen(outline, radius, 0.3)
	Kit.thicken(outline, thick, 0.2)
	hub.Parent = Kit.Folder
	return hub, function()
		Kit.thicken(outline, 0, 0.25)
		remove(hub, 0.3)
	end
end

-- An emitter that follows a player.
local function stream(texture: string, color: Color3, size: number, rate: number, speed: number, life: number, up: number, wide: number?): (Part, () -> ())
	local source = Kit.createHub(V(wide or 2, 0.2, wide or 2), C(0, -500, 0))
	local emitter = Kit.createEmitter({ Texture = texture, Color = color, Count = 0, Size = size, Speed = speed, Life = life, Spread = Vector2.new(25, 25), Up = up, Glow = if texture == Kit.Smoke then 0.1 else 1 })
	emitter.Rate = rate
	emitter.Enabled = true
	emitter.Parent = source
	source.Parent = Kit.Folder
	return source, function()
		emitter.Enabled = false
		remove(source, life)
	end
end

-- Pieces that are thrown out of a place, fall and fade.
local function shatter(at: Vector3, count: number, color: Color3, material: Enum.Material, size: number, speed: number, shape: Shape?)
	for _ = 1, count do
		local part = piece(shape or "Block", V(random:NextNumber(0.5, 1.2), random:NextNumber(0.4, 1), random:NextNumber(0.5, 1.2)) * size, C(at) * A(random:NextNumber(0, 6), random:NextNumber(0, 6), 0), color:Lerp(BLACK, random:NextNumber(0, 0.25)), material)
		local time = random:NextNumber(0.5, 0.8)
		local angle = random:NextNumber(0, 2 * PI)
		local out = V(math.cos(angle), 0, math.sin(angle)) * random:NextNumber(0.5, 1) * speed
		local velocity = out + V(0, random:NextNumber(0.6, 1.2) * speed, 0)
		local spin = A(random:NextNumber(-9, 9) / 60, random:NextNumber(-9, 9) / 60, 0)
		task.spawn(function()
			local passed = 0
			while passed < time do
				local deltaTime = RunService.PreRender:Wait()
				passed += deltaTime
				velocity -= V(0, 60 * deltaTime, 0)
				part.CFrame = (part.CFrame + velocity * deltaTime) * spin
				part.Transparency = math.max(passed / time * 1.6 - 0.6, 0)
			end
			part:Destroy()
		end)
	end
end

-- Moves something along an arc from one place to a player, who may keep running.
local function throw(part: BasePart, from: Vector3, root: BasePart, time: number, high: number, done: (() -> ())?)
	local passed = 0
	while passed < time and root.Parent do
		passed += RunService.PreRender:Wait()
		local share = math.min(passed / time, 1)
		local at = from:Lerp(root.Position, share) + V(0, math.sin(share * PI) * high, 0)
		part.CFrame = CFrame.lookAt(at, root.Position + V(0, 0.01, 0.01))
	end
	if done then
		done()
	end
end

----------------------------------------------------------------------
-- The heroes of the Ninja Village
----------------------------------------------------------------------
local LOOKS: { [string]: Look } = {}

-- Personal Space: a wobbly soap bubble, with two shiny spots and a rim that turns.
LOOKS.MossScout = {
	Color = RGB(126, 235, 150),
	Move = "Gather",
	Play = function(_: Model, root: BasePart, isOn: IsOn, isOwn: boolean)
		local color = RGB(126, 235, 150)
		local bubble = piece("Ball", Vector3.one, root.CFrame, color, M.ForceField, 0)
		local skin = piece("Ball", Vector3.one, root.CFrame, color:Lerp(WHITE, 0.5), M.Glass, if isOwn then 0.88 else 0.78)
		local shine = piece("Ball", V(1.6, 0.7, 0.3), root.CFrame, WHITE, M.Neon, 0.25)
		local spot = piece("Ball", V(0.5, 0.35, 0.2), root.CFrame, WHITE, M.Neon, 0.2)
		local rim, stop = halo(3.6, 0.14, color)
		Kit.ring(Kit.getFeet(root), 9, 0.4, color, 0.25)
		every(root, isOn, function(passed)
			local grown = 1 - (1 - math.min(passed / 0.3, 1)) ^ 3
			local wobble = math.sin(passed * 7) * 0.18
			local size = V(7.4 + wobble, 7.6 - wobble, 7.4 + wobble) * grown
			bubble.Size, skin.Size = size, size * 0.985
			local place = C(root.Position)
			bubble.CFrame, skin.CFrame = place, place
			local camera = Workspace.CurrentCamera
			local view = if camera then CFrame.lookAt(root.Position, camera.CFrame.Position) else place
			shine.CFrame = view * A(0.75, 0.7, 0) * C(0, 0, -3.62 * grown) * A(0, 0, 0.7)
			spot.CFrame = view * A(0.4, 0.95, 0) * C(0, 0, -3.62 * grown)
			rim.CFrame = place * A(passed * 1.3, 0, passed * 0.9)
		end)
		stop()
		for _, part in { bubble, skin } do
			fade(part, 0.16, { Size = V(9.5, 9.5, 9.5) })
		end
		shine:Destroy()
		spot:Destroy()
		Kit.sparks(C(root.Position), color, 18, 16, Vector2.new(180, 180))
	end,
}

-- Sticky Gum: chewed gum is dropped, and pulls threads at whoever steps in it.
local GUM = RGB(255, 122, 190)
LOOKS.PaperFox = {
	Color = GUM,
	Move = "Gather",
	Play = function(_: Model, root: BasePart, _: IsOn, isOwn: boolean)
		local bubble = piece("Ball", V(0.2, 0.2, 0.2), root.CFrame, GUM, M.SmoothPlastic, 0.15)
		every(root, Kit.during(0.35), function(passed)
			local size = 0.3 + passed * 7
			bubble.Size = V(size, size, size)
			bubble.CFrame = root.CFrame * C(0, 1.7, -0.7 - size / 2)
		end)
		bubble:Destroy()
		shatter(root.Position + V(0, 1.7, 0), if isOwn then 9 else 5, GUM, M.SmoothPlastic, 0.4, 13, "Ball")
		Kit.ring(Kit.getFeet(root), 8, 0.4, GUM, 0.28)
	end,
	Strike = function(root: BasePart, time: number)
		local threads = {}
		for index = 1, 7 do
			local angle = index / 7 * 2 * PI
			table.insert(threads, { Part = piece("Rod", Vector3.one, root.CFrame, GUM, M.SmoothPlastic, 0.1), Way = V(math.cos(angle), 0, math.sin(angle)) })
		end
		every(root, Kit.during(time), function(passed)
			local floor = Kit.getFeet(root).Position
			for index, thread in threads do
				local top = floor + V(0, 0.9 + math.sin(passed * 9 + index) * 0.4, 0) + thread.Way * 0.5
				local bottom = floor + thread.Way * 2.3
				thread.Part.Size = V(0.22, (top - bottom).Magnitude, 0.22)
				thread.Part.CFrame = CFrame.lookAt((top + bottom) / 2, bottom) * A(PI / 2, 0, 0)
			end
		end)
		for _, thread in threads do
			thread.Part:Destroy()
		end
	end,
	Trap = function(at: Vector3, radius: number, isOn: IsOn)
		local blobs = {}
		for index = 1, 16 do
			local angle, away = index * 2.4, radius * math.sqrt(index / 17)
			local wide = random:NextNumber(3.4, 6)
			local place = C(at + V(math.cos(angle) * away * 0.8, random:NextNumber(0.02, 0.1), math.sin(angle) * away * 0.8))
			if not Workspace:Raycast(place.Position + V(0, 2, 0), V(0, -4, 0)) then
				continue -- past the edge of the roof
			end
			local blob = piece("Ball", V(0.4, 0.1, 0.4), place, GUM:Lerp(WHITE, random:NextNumber(0, 0.25)), M.SmoothPlastic, 0.05)
			Kit.tween(blob, 0.4, { Size = V(wide, 0.5, wide) }, Enum.EasingStyle.Back)
			table.insert(blobs, blob)
		end
		local edge = Kit.createHub(Vector3.one * 0.1, C(at + V(0, 0.35, 0)))
		local outline = Kit.createOutline(edge, radius * 0.3, 0.22, GUM:Lerp(WHITE, 0.5))
		Kit.widen(outline, radius, 0.3)
		edge.Parent = Kit.Folder
		while isOn() do
			task.wait(0.1)
		end
		for _, blob in blobs do
			fade(blob, 0.4, { Size = V(0.5, 0.05, 0.5) })
		end
		edge:Destroy()
	end,
}

-- Main Character: golden rays open behind the pose, and a dome of light pushes everyone away.
local GOLD = RGB(255, 200, 74)
LOOKS.RookieNinja = {
	Color = GOLD,
	Move = "Stomp",
	Play = function(_: Model, root: BasePart, _: IsOn, isOwn: boolean)
		local behind = facing(root) * C(0, 0.6, 1.6)
		for index = 1, 12 do
			local turn = behind * A(0, 0, index / 12 * 2 * PI)
			local ray = piece("Wedge", V(0.12, 0.3, 0.8), turn * C(0, 1.5, 0), if index % 2 == 0 then GOLD else WHITE, M.Neon, 0.25)
			Kit.tween(ray, 0.35, { Size = V(0.12, 5, 1.1), CFrame = turn * C(0, 4.6, 0) }, Enum.EasingStyle.Back)
			task.delay(0.42, fade, ray, 0.28, { Size = V(0.02, 7, 0.2) })
		end
		Kit.flash(root, GOLD, 0.7)
		task.wait(0.4)
		local dome = piece("Ball", V(4, 4, 4), C(root.Position), GOLD, M.ForceField, 0)
		fade(dome, 0.5, { Size = V(50, 26, 50) })
		for step = 0, 2 do
			Kit.ring(Kit.getFeet(root) * C(0, 0.2 + step * 0.5, 0), 50 - step * 11, 0.55, GOLD:Lerp(WHITE, step * 0.3), 0.7 - step * 0.2)
		end
		Kit.sparks(C(root.Position), GOLD, if isOwn then 26 else 14, 26, Vector2.new(180, 180))
		Kit.puff(Kit.getFeet(root), 14, 20, Vector2.new(85, 85))
	end,
	Strike = function(root: BasePart, _: number, from: Vector3)
		local away = ((root.Position - from) * flat + V(0.01, 0, 0)).Unit
		Kit.lines(root.Position, away, 10, GOLD, 2.4, 7)
		Kit.ring(CFrame.lookAlong(root.Position, away) * A(PI / 2, 0, 0), 9, 0.35, GOLD, 0.4)
	end,
}

-- Don't Look!: gone in a puff of smoke. Bamboo leaves fly where the hero runs.
local BAMBOO = RGB(132, 214, 92)
LOOKS.BambooBlade = {
	Color = BAMBOO,
	Move = "Charge",
	Play = function(character: Model, root: BasePart, isOn: IsOn, isOwn: boolean)
		Kit.puff(C(root.Position), 22, 9, Vector2.new(180, 180))
		shatter(root.Position, 10, BAMBOO, M.SmoothPlastic, 0.35, 11, "Ball")
		local source, stop = stream(Kit.Sparkle, BAMBOO, 0.3, if isOwn then 10 else 5, 2, 0.6, 2)
		local limbs: { BasePart } = {}
		for _, item in character:GetDescendants() do
			if item:IsA("BasePart") and item.Name ~= "HumanoidRootPart" then
				table.insert(limbs, item)
			end
		end
		-- Your own hero stays a shadow, or you couldn't see where you are.
		every(root, isOn, function(passed)
			local clear = (if isOwn then 0.62 else 0.93) * math.min(passed / 0.2, 1)
			for _, limb in limbs do
				limb.LocalTransparencyModifier = math.max(clear, if limb.LocalTransparencyModifier > 0.97 then 1 else 0)
			end
			source.CFrame = C(root.Position)
		end)
		stop()
		for _, limb in limbs do
			limb.LocalTransparencyModifier = 0
		end
		Kit.puff(C(root.Position), 14, 8, Vector2.new(180, 180))
	end,
}

-- Can't Get Worse: a rain cloud of his own. Whatever comes, he is wet already.
local RAIN = RGB(120, 160, 230)
LOOKS.BeetleGuard = {
	Color = RAIN,
	Move = "Stomp",
	Play = function(_: Model, root: BasePart, isOn: IsOn, isOwn: boolean)
		local cloud = {}
		for index, puff in { V(0, 0, 0), V(1.3, -0.15, 0.2), V(-1.3, -0.1, -0.1), V(0.6, 0.5, 0.3), V(-0.6, 0.45, -0.3), V(0.2, -0.1, -0.9), V(-0.3, -0.1, 0.9) } do
			local size = 2.3 - index * 0.13
			table.insert(cloud, { Part = piece("Ball", V(size, size * 0.72, size), C(0, -500, 0), RGB(84, 92, 120):Lerp(RGB(150, 160, 190), index / 9), M.SmoothPlastic), At = puff })
		end
		local dome, stop = halo(3.2, 0.2, RAIN)
		Kit.ring(Kit.getFeet(root), 10, 0.45, RAIN, 0.35)
		local nextDrop = 0
		every(root, isOn, function(passed)
			local over = root.Position + V(0, 5.4 + math.sin(passed * 3) * 0.15, 0)
			local grown = math.min(passed / 0.25, 1)
			for _, puff in cloud do
				puff.Part.CFrame = C(over + puff.At * grown)
			end
			dome.CFrame = Kit.getFeet(root) * C(0, 0.3, 0) * A(0, passed * 2, 0)
			if passed > nextDrop then
				nextDrop = passed + (if isOwn then 0.05 else 0.1)
				local from = over + V(random:NextNumber(-1.4, 1.4), -0.8, random:NextNumber(-1.4, 1.4))
				local drop = piece("Rod", V(0.07, 0.8, 0.07), C(from), RAIN, M.Neon, 0.3)
				fade(drop, 0.32, { CFrame = C(from - V(0, 7, 0)) })
			end
		end)
		stop()
		for _, puff in cloud do
			fade(puff.Part, 0.4, { Size = puff.Part.Size * 1.7 })
		end
	end,
}

-- Ink Ribbon: a brush of black ink with a pink edge under the feet, that dries behind her.
local INK, INK_EDGE = RGB(26, 18, 44), RGB(255, 98, 196)
LOOKS.InkWitch = {
	Color = INK_EDGE,
	Move = "Float",
	Play = function(_: Model, root: BasePart, isOn: IsOn, isOwn: boolean)
		local last = Kit.getFeet(root).Position
		Kit.ring(C(last), 9, 0.45, INK_EDGE, 0.3)
		shatter(last, 8, INK, M.SmoothPlastic, 0.45, 12, "Ball")
		every(root, isOn, function(passed)
			local at = Kit.getFeet(root).Position - V(0, 0.15, 0)
			local step = at - last
			if step.Magnitude < 1 then
				return
			end
			local place = CFrame.lookAt((at + last) / 2, at + V(0, 0, 0.001))
			local wide = 3.1 + math.sin(passed * 11) * 0.5
			local ink = piece("Ball", V(wide, 0.28, step.Magnitude + 1.9), place, INK, M.SmoothPlastic)
			local edge = piece("Ball", V(wide + 0.55, 0.16, step.Magnitude + 2.1), place * C(0, -0.08, 0), INK_EDGE, M.Neon, 0.15)
			for _, part in { ink, edge } do
				task.delay(0.55, fade, part, 0.5, { Size = V(0.4, 0.05, part.Size.Z) })
			end
			if isOwn and random:NextNumber() < 0.5 then
				local drop = piece("Ball", V(0.4, 0.5, 0.4), C(at + V(random:NextNumber(-1.4, 1.4), 0, 0)), INK, M.SmoothPlastic)
				fade(drop, 0.6, { CFrame = drop.CFrame - V(0, 6, 0), Size = V(0.15, 0.8, 0.15) })
			end
			last = at
		end)
		Kit.ring(Kit.getFeet(root), 8, 0.4, INK_EDGE, 0.24)
	end,
}

-- Shiny Thing!: crows with wings that flap.
local FEATHER, CROW_EYE = RGB(34, 32, 52), RGB(255, 208, 84)
type Crow = { Move: (place: CFrame, passed: number) -> (), Remove: () -> () }
type Wing = { Side: number, Inner: BasePart, Outer: BasePart }
local function createCrow(scale: number): Crow
	local body = piece("Ball", V(0.7, 0.65, 1.5) * scale, C(0, -500, 0), FEATHER)
	local head = piece("Ball", V(0.55, 0.55, 0.6) * scale, C(0, -500, 0), FEATHER:Lerp(WHITE, 0.08))
	local beak = piece("Ball", V(0.16, 0.16, 0.55) * scale, C(0, -500, 0), RGB(226, 160, 62))
	local eye = piece("Ball", V(0.6, 0.14, 0.14) * scale, C(0, -500, 0), CROW_EYE, M.Neon)
	local tail = piece("Wedge", V(0.6, 0.1, 0.8) * scale, C(0, -500, 0), FEATHER)
	local wings: { Wing } = {}
	for _, side in { -1, 1 } do
		table.insert(wings, { Side = side, Inner = piece("Block", V(1.1, 0.08, 0.95) * scale, C(0, -500, 0), FEATHER), Outer = piece("Ball", V(1.5, 0.08, 0.8) * scale, C(0, -500, 0), FEATHER:Lerp(RGB(90, 80, 160), 0.35)) })
	end
	return {
		Move = function(place: CFrame, passed: number)
			local flap = math.sin(passed * 22) * 0.8
			body.CFrame = place
			head.CFrame = place * C(0, 0.22 * scale, -0.8 * scale)
			beak.CFrame = place * C(0, 0.16 * scale, -1.2 * scale)
			eye.CFrame = place * C(0, 0.3 * scale, -0.95 * scale)
			tail.CFrame = place * C(0, 0, 0.95 * scale) * A(-0.2, PI, 0)
			for _, wing in wings do
				local inner = place * C(wing.Side * 0.3 * scale, 0.15 * scale, 0) * A(0, 0, wing.Side * flap)
				wing.Inner.CFrame = inner * C(wing.Side * 0.5 * scale, 0, 0)
				wing.Outer.CFrame = inner * C(wing.Side * 1.05 * scale, 0, 0) * A(0, 0, wing.Side * flap * 0.6) * C(wing.Side * 0.6 * scale, 0, 0.12 * scale)
			end
		end,
		Remove = function()
			for _, part in { body, head, beak, eye, tail, wings[1].Inner, wings[1].Outer, wings[2].Inner, wings[2].Outer } do
				fade(part, 0.25)
			end
		end,
	}
end
LOOKS.NightOwl = {
	Color = RGB(150, 128, 255),
	Move = "Gather",
	Play = function(_: Model, root: BasePart, _: IsOn, isOwn: boolean)
		local ahead = facing(root)
		Kit.ring(Kit.getFeet(root), 10, 0.45, RGB(150, 128, 255), 0.3)
		Kit.sparks(C(root.Position + V(0, 2, 0)), CROW_EYE, 14, 13, Vector2.new(60, 60))
		local crows = {}
		for index = 1, if isOwn then 6 else 4 do
			crows[index] = createCrow(random:NextNumber(0.8, 1.1))
		end
		every(root, Kit.during(1), function(passed)
			for index, crow in crows do
				local side = (index - (#crows + 1) / 2) * 1.7
				local far = passed ^ 1.4 * 42
				crow.Move(ahead * C(side * (1 + passed), 1 + passed * (4 + index % 3), 1 - far) * A(0.15, 0, math.sin(passed * 5 + index) * 0.3), passed + index)
			end
		end)
		for _, crow in crows do
			crow.Remove()
		end
	end,
	Strike = function(root: BasePart, time: number)
		local crows = { createCrow(0.8), createCrow(0.7), createCrow(0.75) }
		every(root, Kit.during(time), function(passed)
			for index, crow in crows do
				local angle = passed * 4.2 + index * 2.1
				crow.Move(C(root.Position + V(0, 2.7 + math.sin(passed * 3 + index) * 0.6, 0)) * A(0, angle, 0) * C(2.6, 0, 0), passed + index)
			end
		end)
		for _, crow in crows do
			crow.Remove()
		end
	end,
}

-- Tantrum: tails of fire rise behind him, and all come down at once.
local FOX, FOX_TIP = RGB(255, 116, 40), RGB(255, 226, 140)
LOOKS.GearGuardian = {
	Color = FOX,
	Move = "Stomp",
	Play = function(_: Model, root: BasePart, isOn: IsOn, isOwn: boolean)
		local tails = {}
		for tail = 1, 7 do
			local parts = {}
			for bone = 1, 7 do
				local size = 1.15 * (1 - math.abs(bone - 3.4) / 6)
				table.insert(parts, piece("Ball", V(size, size, 1.5), C(0, -500, 0), FOX:Lerp(FOX_TIP, math.max(bone - 4, 0) / 3), M.Neon, 0.12))
			end
			tails[tail] = parts
		end
		Kit.flash(root, FOX, 0.9)
		local hasLanded = false
		every(root, Kit.during(0.95), function(passed)
			-- Up for the warning, then down on the floor.
			local rise = math.min(passed / 0.42, 1)
			local slam = math.clamp((passed - 0.48) / 0.12, 0, 1)
			local base = facing(root) * C(0, -0.9, 0.7)
			for tail, parts in tails do
				local spread = (tail - 4) / 3
				local at = base * A(0, spread * 0.9, 0) * A(0.5 + 0.7 * rise, 0, 0)
				for bone, part in parts do
					at *= A((0.24 * rise - 0.5 * slam) + math.sin(passed * 12 + tail + bone * 0.7) * 0.05, spread * 0.06, 0) * C(0, 0, 1.15 * rise + 0.25)
					part.CFrame = at
				end
			end
			if slam >= 1 and not hasLanded then
				hasLanded = true
				local floor = Kit.getFeet(root)
				for step = 0, 3 do
					task.delay(step * 0.05, Kit.ring, floor * C(0, 0.3 + step * 0.5, 0), 90 - step * 18, 0.6, FOX:Lerp(FOX_TIP, step / 3), 0.9 - step * 0.18)
				end
				shatter(floor.Position, if isOwn then 18 else 9, RGB(92, 74, 66), M.Slate, 1.1, 24)
				Kit.puff(floor, 18, 26, Vector2.new(86, 86))
				Kit.sparks(floor, FOX_TIP, 30, 30, Vector2.new(70, 70))
			end
		end)
		for _, parts in tails do
			for _, part in parts do
				fade(part, 0.3, { Size = part.Size * 0.3 })
			end
		end
		local source, stop = stream(Kit.Sparkle, FOX, 0.6, if isOwn then 26 else 12, 4, 0.7, 9)
		every(root, isOn, function()
			source.CFrame = C(root.Position - V(0, 1.5, 0))
		end)
		stop()
	end,
	Strike = function(root: BasePart, _: number, from: Vector3)
		local away = ((root.Position - from) * flat + V(0.01, 0, 0)).Unit
		Kit.lines(root.Position, away, 14, FOX, 2.6, 9)
		shatter(root.Position - V(0, 2, 0), 7, FOX, M.Neon, 0.5, 16, "Ball")
		Kit.ring(CFrame.lookAlong(root.Position, away) * A(PI / 2, 0, 0), 11, 0.4, FOX, 0.5)
	end,
}

-- Branch Launch: a living branch grows out of the ground and bends forward, with leaves at its end.
local BARK, LEAF = RGB(120, 78, 48), RGB(110, 206, 86)
LOOKS.RootQueen = {
	Color = LEAF,
	Move = "Gather",
	Play = function(_: Model, root: BasePart, isOn: IsOn)
		local base = facing(root) * C(0, -3.4, 1.5)
		local branch = {}
		local at = base * A(-0.35, 0, 0)
		for bone = 1, 9 do
			local thick = 1.7 - bone * 0.13
			local place = at * C(0, 0, -1.1) * A(PI / 2, 0, 0)
			local part = piece("Rod", V(0.2, 0.2, 0.2), at * A(PI / 2, 0, 0), BARK:Lerp(BLACK, random:NextNumber(0, 0.2)), M.Wood)
			task.delay(bone * 0.022, Kit.tween, part, 0.16, { Size = V(thick, 2.9, thick), CFrame = place }, Enum.EasingStyle.Back)
			table.insert(branch, part)
			if bone > 3 then
				for _, side in { -1, 1 } do
					local leaf = piece("Ball", V(0.1, 0.1, 0.1), place, LEAF:Lerp(WHITE, random:NextNumber(0, 0.25)), M.SmoothPlastic)
					task.delay(bone * 0.022 + 0.05, Kit.tween, leaf, 0.2, { Size = V(1.5, 0.16, 0.8), CFrame = place * C(side * thick, 0, 0) * A(PI / 2, side * 0.5, 0) }, Enum.EasingStyle.Back)
					table.insert(branch, leaf)
				end
			end
			at = at * C(0, 0, -2.1) * A(if bone < 5 then 0.16 else -0.13, random:NextNumber(-0.06, 0.06), 0)
		end
		shatter(base.Position, 9, RGB(96, 72, 54), M.Slate, 0.7, 14)
		Kit.puff(C(base.Position), 9, 11, Vector2.new(80, 80))
		task.wait(0.65)
		for _, part in branch do
			fade(part, 0.35, { Size = part.Size * V(0.2, 1, 0.2) })
		end
		-- Two leaves turn around the hero while the shield is there.
		local leaves = {}
		for index = 1, 4 do
			leaves[index] = piece("Ball", V(1.5, 0.18, 0.8), C(0, -500, 0), LEAF, M.SmoothPlastic)
		end
		every(root, isOn, function(passed)
			for index, leaf in leaves do
				leaf.CFrame = C(root.Position) * A(0, passed * 4 + index * PI / 2, 0) * C(3, math.sin(passed * 3 + index) * 0.7, 0) * A(0.5, 0, 0.6)
			end
		end)
		for _, leaf in leaves do
			fade(leaf, 0.3)
		end
	end,
}

-- Weight of Ages: old stone slabs with glowing lines hang over the rivals and press them down.
local AGES = RGB(255, 74, 92)
LOOKS.MoonlitMaster = {
	Color = AGES,
	Move = "Stomp",
	Play = function(_: Model, root: BasePart, _: IsOn, isOwn: boolean)
		local inner, stopInner = halo(3.4, 0.2, AGES)
		local outer, stopOuter = halo(4.9, 0.13, WHITE:Lerp(AGES, 0.5))
		local square, stopSquare = halo(4.2, 0.12, AGES, 45)
		local hands = { piece("Block", V(0.2, 0.08, 3), C(0, -500, 0), WHITE, M.Neon, 0.1), piece("Block", V(0.2, 0.08, 2), C(0, -500, 0), AGES, M.Neon, 0.1) }
		Kit.flash(root, AGES, 1.2)
		every(root, Kit.during(1.3), function(passed)
			-- An old clock on the floor, running backwards faster and faster.
			local floor = Kit.getFeet(root) * C(0, 0.25, 0)
			local turn = passed * passed * 9
			inner.CFrame, outer.CFrame, square.CFrame = floor * A(0, turn, 0), floor * A(0, -turn * 0.6, 0), floor * A(0, turn * 0.4, 0)
			hands[1].CFrame = floor * A(0, turn, 0) * C(0, 0, -1.5)
			hands[2].CFrame = floor * A(0, turn * 0.3, 0) * C(0, 0, -1)
		end)
		stopInner()
		stopOuter()
		stopSquare()
		for _, hand in hands do
			fade(hand, 0.25)
		end
		for step = 0, 2 do
			Kit.ring(Kit.getFeet(root) * C(0, 0.4 + step * 0.7, 0), 34 - step * 8, 0.55, AGES:Lerp(WHITE, step * 0.3), 0.6 - step * 0.15)
		end
		Kit.lines(root.Position, V(0, 1, 0), if isOwn then 14 else 7, AGES, 2.6, 7)
	end,
	Strike = function(root: BasePart, time: number)
		local slab = piece("Block", V(3.8, 1.3, 2.8), C(0, -500, 0), RGB(74, 70, 82), M.Slate)
		local top = piece("Block", V(3, 0.6, 2.1), C(0, -500, 0), RGB(92, 88, 100), M.Slate)
		local lines = {}
		for index = 1, 3 do
			lines[index] = piece("Block", V(3.9, 0.12, 0.12), C(0, -500, 0), AGES, M.Neon)
		end
		local rim, stop = halo(2.8, 0.2, AGES)
		every(root, Kit.during(time), function(passed)
			-- Drops, and bobs on the shoulders.
			local high = 9 * math.max(1 - passed / 0.22, 0) + math.abs(math.sin(passed * 6)) * 0.22
			local place = C(root.Position + V(0, 4.2 + high, 0)) * root.CFrame.Rotation * A(0, 0, math.sin(passed * 3) * 0.06)
			slab.CFrame, top.CFrame = place, place * C(0, 0.92, 0)
			-- See-through close to the camera, or it hides the next roof.
			local camera = workspace.CurrentCamera
			local isClose = camera ~= nil and (camera.CFrame.Position - place.Position).Magnitude < 22
			slab.Transparency, top.Transparency = if isClose then 0.55 else 0, if isClose then 0.55 else 0
			for index, line in lines do
				line.CFrame = place * C(0, (index - 2) * 0.36, -1.38)
			end
			rim.CFrame = Kit.getFeet(root) * C(0, 0.2, 0) * A(0, passed * 2, 0)
		end)
		stop()
		for _, line in lines do
			line:Destroy()
		end
		slab:Destroy()
		top:Destroy()
		shatter(root.Position + V(0, 4.4, 0), 9, RGB(86, 82, 94), M.Slate, 1, 12)
	end,
}

----------------------------------------------------------------------
-- The heroes of the Spirit Realm
----------------------------------------------------------------------

-- First Snow: a path of ice with frost crystals that grow at its sides.
local ICE = RGB(160, 226, 255)
LOOKS.DuskSquire = {
	Color = ICE,
	Move = "Charge",
	Play = function(_: Model, root: BasePart, isOn: IsOn, isOwn: boolean)
		local last, side = Kit.getFeet(root).Position, 1
		Kit.ring(C(last), 9, 0.4, ICE, 0.3)
		local source, stop = stream(Kit.Sparkle, WHITE, 0.24, if isOwn then 20 else 9, 3, 0.9, -5, 4)
		every(root, isOn, function()
			local at = Kit.getFeet(root).Position
			source.CFrame = C(root.Position + V(0, 1, 0))
			if (at - last).Magnitude < 2.4 or not onFloor(root) then
				last = if onFloor(root) then last else at
				return
			end
			local place = CFrame.lookAt((at + last) / 2, at + V(0, 0, 0.001))
			local ice = piece("Ball", V(1, 0.1, 1), place, ICE, M.Glass, 0.25)
			Kit.tween(ice, 0.12, { Size = V(3.6, 0.22, 4.4) })
			task.delay(0.8, fade, ice, 0.5, nil)
			side = -side
			for index = 1, 2 do
				local tall = random:NextNumber(0.9, 1.9)
				local foot = place * C(side * random:NextNumber(1.3, 1.9), 0, index - 1.5) * A(0, 0, -side * random:NextNumber(0.2, 0.6))
				local crystal = piece("Wedge", V(0.1, 0.1, 0.1), foot, ICE:Lerp(WHITE, 0.35), M.Glass, 0.1)
				Kit.tween(crystal, 0.16, { Size = V(0.45, tall, 0.45), CFrame = foot * C(0, tall / 2, 0) }, Enum.EasingStyle.Back)
				task.delay(0.7, fade, crystal, 0.45, nil)
			end
			last = at
		end)
		stop()
	end,
}

-- Knock Knock: a punch in the ground, and a bump that runs along under the track.
local FIST = RGB(255, 150, 70)
LOOKS.DuneRunner = {
	Color = FIST,
	Move = "Stomp",
	Play = function(_: Model, root: BasePart, _: IsOn, isOwn: boolean)
		task.wait(0.2)
		local ahead = CFrame.lookAlong(Kit.getFeet(root).Position, Kit.getAhead(root))
		Kit.ring(ahead, 13, 0.4, FIST, 0.5)
		Kit.puff(ahead, 12, 15, Vector2.new(85, 85))
		shatter(ahead.Position, if isOwn then 10 else 5, RGB(128, 104, 84), M.Slate, 0.8, 18)
		for step = 1, 14 do
			task.delay(step * 0.03, function()
				local place = ahead * C(random:NextNumber(-0.5, 0.5), -0.9, -step * 3.2)
				local size = random:NextNumber(2, 3.2)
				local rock = piece("Ball", V(size, 0.4, size), place, RGB(136, 112, 90):Lerp(FIST, random:NextNumber(0, 0.3)), M.Slate)
				Kit.tween(rock, 0.1, { Size = V(size, 2.6, size) })
				task.delay(0.14, fade, rock, 0.22, { Size = V(size, 0.2, size) })
			end)
		end
	end,
	Strike = function(root: BasePart, time: number)
		local floor = Kit.getFeet(root)
		shatter(floor.Position, 9, RGB(136, 112, 90), M.Slate, 0.8, 17)
		Kit.ring(floor, 9, 0.35, FIST, 0.45)
		-- Stars that turn around the head.
		local stars = {}
		for index = 1, 5 do
			stars[index] = piece("Block", V(0.45, 0.45, 0.12), C(0, -500, 0), RGB(255, 226, 96), M.Neon)
		end
		every(root, Kit.during(time), function(passed)
			for index, star in stars do
				star.CFrame = C(root.Position + V(0, 3.4, 0)) * A(0, passed * 5 + index * 2 * PI / 5, 0.12) * C(1.7, 0, 0) * A(0, 0, passed * 6)
			end
		end)
		for _, star in stars do
			fade(star, 0.2)
		end
	end,
}

-- Return to Sender: a round golden shield that stays in front of her.
local BRONZE = RGB(255, 196, 92)
LOOKS.ChimeMonk = {
	Color = BRONZE,
	Move = "Gather",
	Play = function(_: Model, root: BasePart, isOn: IsOn)
		local disc = piece("Rod", V(0.2, 0.3, 0.2), C(0, -500, 0), RGB(196, 142, 62), M.Metal)
		local face = piece("Rod", V(0.2, 0.36, 0.2), C(0, -500, 0), RGB(110, 60, 52), M.Wood)
		local boss = piece("Ball", V(1.1, 0.9, 1.1), C(0, -500, 0), BRONZE, M.Metal)
		local studs = {}
		for index = 1, 8 do
			studs[index] = piece("Ball", V(0.34, 0.34, 0.34), C(0, -500, 0), BRONZE, M.Neon)
		end
		local rim, stop = halo(2.5, 0.16, BRONZE)
		Kit.flash(root, BRONZE, 0.5)
		every(root, isOn, function(passed)
			local grown = math.min(passed / 0.2, 1)
			-- On the left arm, where it doesn't hide the way.
			local place = facing(root) * C(-2.3, 0.2, -1.6) * A(0, 0.45, 0) * A(PI / 2, 0, 0)
			disc.Size, face.Size = V(4.4 * grown, 0.3, 4.4 * grown), V(3.4 * grown, 0.38, 3.4 * grown)
			disc.CFrame, face.CFrame, boss.CFrame = place, place, place * C(0, -0.2, 0)
			for index, stud in studs do
				stud.CFrame = place * A(0, index * PI / 4 + passed, 0) * C(1.95 * grown, -0.16, 0)
			end
			rim.CFrame = place * A(0, passed * 2, 0)
		end)
		stop()
		for _, part in { disc, face, boss } do
			fade(part, 0.25, { Size = part.Size * 1.25 })
		end
		for _, stud in studs do
			fade(stud, 0.2)
		end
		Kit.sparks(C(root.Position), BRONZE, 14, 14, Vector2.new(180, 180))
	end,
}

-- Tether Shot: an arrow of light, and a rope between the two.
local ARROW = RGB(110, 214, 255)
LOOKS.GlassLancer = {
	Color = ARROW,
	Move = "Gather",
	Play = function(_: Model, root: BasePart)
		local bow = facing(root) * C(0, 0.8, -1.6)
		for index = -4, 4 do
			local limb = piece("Ball", V(0.26, 0.9, 0.26), bow * A(index * 0.26, 0, 0) * C(0, 0, -1.6) * C(0, 0, 0.9), ARROW:Lerp(WHITE, math.abs(index) / 6), M.Neon, 0.1)
			task.delay(0.45, fade, limb, 0.25, nil)
		end
		Kit.sparks(bow, ARROW, 12, 9, Vector2.new(180, 180))
		task.wait(0.45)
		Kit.ring(bow * A(PI / 2, 0, 0), 7, 0.35, ARROW, 0.3)
		Kit.lines(bow.Position, bow.LookVector, 9, ARROW, 1, 14)
	end,
	Strike = function(root: BasePart, time: number, from: Vector3)
		local arrow = piece("Ball", V(0.35, 0.35, 3.4), C(from), ARROW, M.Neon)
		throw(arrow, from, root, 0.16, 1)
		arrow:Destroy()
		Kit.sparks(C(root.Position), ARROW, 14, 12, Vector2.new(180, 180))
		local loop, stop = halo(1.9, 0.2, ARROW)
		every(root, Kit.during(time), function(passed)
			loop.CFrame = C(root.Position + V(0, math.sin(passed * 5) * 0.8, 0)) * A(0.15, passed * 4, 0)
		end)
		stop()
	end,
}

-- Snake Grab: a long red spirit snake winds around him and shoots ahead.
local SNAKE = RGB(255, 62, 84)
LOOKS.PetalMage = {
	Color = SNAKE,
	Move = "Charge",
	Play = function(_: Model, root: BasePart)
		-- The trail moves along with the hero, or the tail would hang in front of the camera.
		local bones: { Part }, trail: { CFrame } = {}, {}
		for bone = 1, 16 do
			local size = if bone == 1 then 1.5 else 1.15 * (1 - bone / 20)
			bones[bone] = piece("Ball", V(size, size * 0.85, size * 1.35), C(0, -500, 0), SNAKE:Lerp(RGB(120, 10, 40), bone / 18), M.Neon, 0.08)
		end
		local eyes = { piece("Ball", V(0.26, 0.26, 0.26), C(0, -500, 0), RGB(255, 236, 140), M.Neon), piece("Ball", V(0.26, 0.26, 0.26), C(0, -500, 0), RGB(255, 236, 140), M.Neon) }
		Kit.flash(root, SNAKE, 0.6)
		Kit.ring(CFrame.lookAlong(root.Position, Kit.getAhead(root)) * A(PI / 2, 0, 0), 9, 0.4, SNAKE, 0.35)
		every(root, Kit.during(0.75), function(passed)
			local way = facing(root)
			local round = passed * 15
			local wide = 2.4 * math.max(1 - passed / 0.6, 0.25)
			table.insert(trail, 1, C(math.cos(round) * wide, math.sin(round) * wide, -2 - passed * 5))
			trail[80] = nil
			for bone, part in bones do
				local at = trail[math.min((bone - 1) * 2 + 1, #trail)]
				local before = trail[math.max(math.min((bone - 1) * 2 - 1, #trail), 1)]
				part.CFrame = if (before.Position - at.Position).Magnitude > 0.05 then way * CFrame.lookAt(at.Position, before.Position) else way * at
			end
			for index, eye in eyes do
				eye.CFrame = way * trail[1] * C(if index == 1 then 0.45 else -0.45, 0.35, -0.6)
			end
		end)
		for _, eye in eyes do
			eye:Destroy()
		end
		for _, bone in bones do
			fade(bone, 0.25, { Size = bone.Size * 0.2 })
		end
	end,
}

-- Slippery Season: a storm of petals that settles on the track.
local PETAL = RGB(255, 170, 206)
LOOKS.ClockworkRonin = {
	Color = PETAL,
	Move = "Gather",
	Play = function(_: Model, root: BasePart, isOn: IsOn, isOwn: boolean)
		local petals = {}
		for index = 1, if isOwn then 16 else 9 do
			petals[index] = piece("Ball", V(0.75, 0.08, 0.45), C(0, -500, 0), PETAL:Lerp(WHITE, random:NextNumber(0, 0.4)), M.SmoothPlastic)
		end
		Kit.ring(Kit.getFeet(root), 11, 0.45, PETAL, 0.3)
		every(root, isOn, function(passed)
			for index, petal in petals do
				local high = (index / #petals * 5 + passed * 2.5) % 5 - 2.6
				petal.CFrame = C(root.Position + V(0, high, 0)) * A(0, passed * 5 + index * 2.4, 0) * C(2.7 + math.sin(index) * 0.5, 0, 0) * A(passed * 4 + index, 0, passed * 3)
			end
		end)
		for _, petal in petals do
			fade(petal, 0.3)
		end
	end,
	Strike = function(root: BasePart, time: number)
		every(root, Kit.during(time), function(passed)
			if passed * 12 % 1 < 0.25 then
				local petal = piece("Ball", V(0.7, 0.08, 0.45), Kit.getFeet(root) * C(random:NextNumber(-1, 1), 0.2, random:NextNumber(-1, 1)), PETAL, M.SmoothPlastic)
				fade(petal, 0.6, { CFrame = petal.CFrame * C(random:NextNumber(-3, 3), random:NextNumber(1, 4), random:NextNumber(-3, 3)) * A(3, 2, 1) })
			end
		end)
	end,
	Trap = function(at: Vector3, radius: number, isOn: IsOn)
		local petals = {}
		for index = 1, 70 do
			local angle, away = index * 2.4, radius * math.sqrt(index / 71)
			local place = C(at + V(math.cos(angle) * away, 0.12, math.sin(angle) * away)) * A(0, angle * 3, random:NextNumber(-0.2, 0.2))
			local petal = piece("Ball", V(1.7, 0.12, 1), place * C(0, random:NextNumber(3, 9), 0), PETAL:Lerp(WHITE, random:NextNumber(0, 0.45)), M.SmoothPlastic)
			Kit.tween(petal, random:NextNumber(0.3, 0.7), { CFrame = place }, Enum.EasingStyle.Sine)
			petals[index] = petal
		end
		local shine = piece("Rod", V(1, 0.08, 1), C(at + V(0, 0.05, 0)), PETAL:Lerp(WHITE, 0.5), M.Glass, 0.55)
		Kit.tween(shine, 0.5, { Size = V(radius * 2, 0.08, radius * 2) })
		while isOn() do
			task.wait(0.1)
		end
		fade(shine, 0.4)
		for _, petal in petals do
			fade(petal, 0.4)
		end
	end,
}

-- Too Angry to Stop: steam, red horns of light, and steps that crack the floor.
local RAGE = RGB(255, 58, 44)
LOOKS.BuriedEngine = {
	Color = RAGE,
	Move = "Charge",
	Play = function(_: Model, root: BasePart, isOn: IsOn, isOwn: boolean)
		Kit.flash(root, RAGE, 0.8)
		for step = 0, 1 do
			Kit.ring(Kit.getFeet(root) * C(0, 0.3 + step, 0), 13 - step * 4, 0.45, RAGE, 0.5)
		end
		local horns = {}
		for _, side in { -1, 1 } do
			for bone = 1, 4 do
				table.insert(horns, { Side = side, Bone = bone, Part = piece("Ball", V(0.62 - bone * 0.12, 0.62 - bone * 0.12, 0.9), C(0, -500, 0), RAGE:Lerp(RGB(255, 190, 90), bone / 4), M.Neon, 0.05) })
			end
		end
		local steam, stopSteam = stream(Kit.Smoke, RGB(255, 210, 200), 0.9, if isOwn then 12 else 7, 7, 0.5, 6, 1)
		local embers, stopEmbers = stream(Kit.Sparkle, RAGE, 0.55, if isOwn then 24 else 12, 5, 0.6, 9)
		local stepped, foot = 0, 1
		every(root, isOn, function(passed)
			local way = facing(root)
			for _, horn in horns do
				local at = way * C(horn.Side * 0.55, 2.35, -0.1)
				for bone = 1, horn.Bone do
					at *= A(0.42, -horn.Side * 0.5 + (bone - 1) * horn.Side * 0.55, 0) * C(0, 0, -0.42)
				end
				horn.Part.CFrame = at
			end
			steam.CFrame = way * C(0, 2.4, 0)
			embers.CFrame = C(root.Position - V(0, 1.6, 0))
			if passed - stepped > 0.24 and onFloor(root) then
				stepped, foot = passed, -foot
				local floor = Kit.getFeet(root) * way.Rotation * C(foot * 0.7, 0.05, 0)
				for index = 1, 4 do
					local crack = piece("Block", V(0.22, 0.05, random:NextNumber(1, 2)), floor * A(0, index * PI / 2 + random:NextNumber(-0.4, 0.4), 0) * C(0, 0, -0.9), RAGE, M.Neon, 0.1)
					fade(crack, 0.55)
				end
			end
		end)
		stopSteam()
		stopEmbers()
		for _, horn in horns do
			fade(horn.Part, 0.3)
		end
	end,
}

-- Wear My Mask: carved masks fly ahead and sit down on the faces of rivals.
local MASK_GLOW = RGB(186, 108, 255)
type Mask = { Move: (place: CFrame) -> (), Remove: () -> () }
local function createMask(scale: number): Mask
	local wood, dark = RGB(240, 232, 218), RGB(48, 28, 66)
	-- shape, size and where it sits on the mask, which looks to -Z
	local parts: { { any } } = {
		{ piece("Ball", V(2, 2.6, 0.7) * scale, C(0, -500, 0), wood), C(0, 0, 0) },
		{ piece("Ball", V(1.3, 0.5, 0.6) * scale, C(0, -500, 0), wood), C(0, -1.1, 0.05) },
		{ piece("Ball", V(0.55, 0.32, 0.3) * scale, C(0, -500, 0), dark), C(-0.48, 0.25, -0.3) * A(0, 0, -0.3) },
		{ piece("Ball", V(0.55, 0.32, 0.3) * scale, C(0, -500, 0), dark), C(0.48, 0.25, -0.3) * A(0, 0, 0.3) },
		{ piece("Ball", V(0.16, 0.16, 0.2) * scale, C(0, -500, 0), MASK_GLOW, M.Neon), C(-0.48, 0.25, -0.44) },
		{ piece("Ball", V(0.16, 0.16, 0.2) * scale, C(0, -500, 0), MASK_GLOW, M.Neon), C(0.48, 0.25, -0.44) },
		{ piece("Ball", V(1.05, 0.2, 0.3) * scale, C(0, -500, 0), dark), C(0, -0.72, -0.25) },
		{ piece("Wedge", V(0.35, 1, 0.5) * scale, C(0, -500, 0), MASK_GLOW:Lerp(dark, 0.3)), C(-0.75, 1.45, 0) * A(0, PI / 2, 0.35) },
		{ piece("Wedge", V(0.35, 1, 0.5) * scale, C(0, -500, 0), MASK_GLOW:Lerp(dark, 0.3)), C(0.75, 1.45, 0) * A(0, -PI / 2, -0.35) },
		{ piece("Ball", V(0.3, 0.85, 0.2) * scale, C(0, -500, 0), MASK_GLOW:Lerp(dark, 0.2)), C(0, 0.75, -0.3) },
	}
	return {
		Move = function(place: CFrame)
			for _, part in parts do
				local at = part[2] :: CFrame
				part[1].CFrame = place * (at.Rotation + at.Position * scale)
			end
		end,
		Remove = function()
			for _, part in parts do
				fade(part[1], 0.3)
			end
		end,
	}
end
LOOKS.VioletViper = {
	Color = MASK_GLOW,
	Move = "Gather",
	Play = function(_: Model, root: BasePart)
		local masks = { createMask(0.9), createMask(0.75), createMask(0.75), createMask(0.6), createMask(0.6) }
		Kit.flash(root, MASK_GLOW, 0.9)
		Kit.ring(Kit.getFeet(root), 11, 0.5, MASK_GLOW, 0.35)
		local start: CFrame? = nil
		every(root, Kit.during(0.95), function(passed)
			-- They rise in a fan behind the hero, and then shoot ahead.
			local out = math.clamp((passed - 0.55) / 0.4, 0, 1)
			local way = if out > 0 and start then start else facing(root)
			start = way
			for index, mask in masks do
				local angle = (index - 3) * 0.55
				local rise = math.min(passed / 0.35, 1)
				mask.Move(way * C(math.sin(angle) * 3.4 * rise, 1.2 + math.cos(angle) * 2.8 * rise, 1.2 - out * out * 44))
			end
		end)
		for _, mask in masks do
			mask.Remove()
		end
	end,
	Strike = function(root: BasePart, time: number)
		local mask = createMask(0.85)
		local character = root.Parent
		local isOwn = character == Players.LocalPlayer.Character
		every(root, Kit.during(time), function(passed)
			local head = character and character:FindFirstChild("Head") :: BasePart?
			if head and not isOwn then
				local drop = 5 * math.max(1 - passed / 0.2, 0)
				mask.Move(head.CFrame * C(0, drop, -0.65))
			end
		end)
		mask.Remove()
	end,
}

-- Run with the Pack: two spirit wolves gallop beside the hero.
local WOLF = RGB(170, 214, 255)
type Wolf = { Move: (place: CFrame, passed: number) -> (), Remove: () -> () }
local function createWolf(clear: number): Wolf
	local parts: { BasePart } = {}
	local function add(shape: Shape, size: Vector3, color: Color3, material: Enum.Material?): BasePart
		local part = piece(shape, size, C(0, -500, 0), color, material, clear)
		table.insert(parts, part)
		return part
	end
	local pale = WOLF:Lerp(WHITE, 0.6)
	local chest, hips, neck = add("Ball", V(1.5, 1.7, 2.2), WOLF), add("Ball", V(1.2, 1.35, 2.2), WOLF), add("Ball", V(1.1, 1.3, 1.6), pale)
	local head, nose = add("Ball", V(1, 0.95, 1.2), WOLF), add("Ball", V(0.5, 0.45, 1), pale)
	local ears = { add("Wedge", V(0.2, 0.6, 0.35), WOLF), add("Wedge", V(0.2, 0.6, 0.35), WOLF) }
	local eyes = add("Ball", V(0.75, 0.14, 0.14), RGB(96, 200, 255), M.Neon)
	local tail = { add("Ball", V(0.6, 0.6, 1.3), WOLF), add("Ball", V(0.5, 0.5, 1.3), pale) }
	local legs = {}
	for index = 1, 4 do
		legs[index] = { Upper = add("Ball", V(0.45, 1.3, 0.55), WOLF), Lower = add("Ball", V(0.32, 1.2, 0.36), pale) }
	end
	return {
		Move = function(place: CFrame, passed: number)
			local gait = passed * 13
			local body = place * C(0, 2 + math.abs(math.sin(gait)) * 0.45, 0) * A(math.sin(gait) * 0.14, 0, 0)
			chest.CFrame, hips.CFrame = body * C(0, 0, -0.9), body * C(0, 0.05, 0.9)
			neck.CFrame = body * C(0, 0.65, -1.8) * A(0.6, 0, 0)
			local face = body * C(0, 1.15, -2.45) * A(-math.sin(gait) * 0.12, 0, 0)
			head.CFrame, nose.CFrame, eyes.CFrame = face, face * C(0, -0.14, -0.75), face * C(0, 0.16, -0.5)
			ears[1].CFrame, ears[2].CFrame = face * C(-0.3, 0.6, 0.15), face * C(0.3, 0.6, 0.15)
			local swing = body * C(0, 0.35, 1.9) * A(0.35 + math.sin(gait + 1) * 0.25, 0, 0)
			tail[1].CFrame = swing * C(0, 0, 0.5)
			tail[2].CFrame = swing * C(0, 0, 1.1) * A(0.25, 0, 0) * C(0, 0, 0.5)
			for index, leg in legs do
				local isFront = index <= 2
				local step = math.sin(gait + (if isFront then 0 else 2.2) + index % 2 * 0.5)
				local hip = body * C(if index % 2 == 0 then 0.45 else -0.45, -0.45, if isFront then -1.3 else 1.4) * A(step * 0.95, 0, 0)
				leg.Upper.CFrame = hip * C(0, -0.45, 0)
				leg.Lower.CFrame = hip * C(0, -0.9, 0) * A(if isFront then math.max(step, 0) * 1.1 else -math.max(-step, 0) * 1.1, 0, 0) * C(0, -0.5, 0)
			end
		end,
		Remove = function()
			for _, part in parts do
				fade(part, 0.35)
			end
		end,
	}
end
LOOKS.MirageDancer = {
	Color = WOLF,
	Move = "Charge",
	Play = function(_: Model, root: BasePart, isOn: IsOn, isOwn: boolean)
		local wolves = { createWolf(0.3), createWolf(0.3) }
		Kit.flash(root, WOLF, 0.7)
		Kit.ring(Kit.getFeet(root), 12, 0.5, WOLF, 0.35)
		local mist, stop = stream(Kit.Smoke, WOLF, 0.9, if isOwn then 12 else 6, 3, 0.6, 2, 7)
		every(root, isOn, function(passed)
			local base = CFrame.lookAlong(Kit.getFeet(root).Position, Kit.getAhead(root))
			for index, wolf in wolves do
				local side = if index == 1 then -1 else 1
				wolf.Move(base * C(side * 4.6, 0, 6 * math.max(1 - passed / 0.4, 0) - 0.6 + side * 0.7), passed + index * 0.13)
			end
			mist.CFrame = base
		end)
		stop()
		for _, wolf in wolves do
			wolf.Remove()
		end
	end,
}

-- False Road: mirrors turn around the hero and send pictures of a way ahead.
local MIRROR = RGB(140, 116, 255)
LOOKS.TwilightEdge = {
	Color = MIRROR,
	Move = "Float",
	Play = function(_: Model, root: BasePart, _: IsOn, isOwn: boolean)
		local mirrors = {}
		for index = 1, 6 do
			mirrors[index] = { Glass = piece("Block", V(1.5, 3, 0.1), C(0, -500, 0), RGB(214, 226, 255), M.Glass, 0.25), Rim = piece("Block", V(1.75, 3.25, 0.06), C(0, -500, 0), MIRROR, M.Neon, 0.1) }
		end
		Kit.flash(root, MIRROR, 1.1)
		every(root, Kit.during(1.15), function(passed)
			local wide = 3.6 * math.min(passed / 0.3, 1) + math.max(passed - 0.85, 0) * 26
			for index, mirror in mirrors do
				local place = C(root.Position + V(0, 0.4, 0)) * A(0, passed * 3.4 + index * PI / 3, 0) * C(0, 0, -wide)
				mirror.Glass.CFrame, mirror.Rim.CFrame = place, place * C(0, 0, 0.05)
			end
		end)
		for _, mirror in mirrors do
			fade(mirror.Glass, 0.25)
			fade(mirror.Rim, 0.25)
		end
		Kit.sparks(C(root.Position), MIRROR, if isOwn then 24 else 12, 22, Vector2.new(180, 180))
	end,
	Strike = function(root: BasePart, time: number)
		local rim, stop = halo(2.2, 0.14, MIRROR, 0)
		every(root, Kit.during(time), function(passed)
			rim.CFrame = C(root.Position + V(0, 3.6, 0)) * A(passed * 2, passed * 3, 0)
		end)
		stop()
	end,
}

-- Saw That Coming: a golden eye opens above him and looks where he runs.
local SIGHT = RGB(255, 222, 120)
LOOKS.LastBell = {
	Color = SIGHT,
	Move = "Gather",
	Play = function(_: Model, root: BasePart, isOn: IsOn, isOwn: boolean)
		local ball = piece("Ball", V(0.2, 0.2, 0.2), C(0, -500, 0), RGB(250, 246, 236), M.SmoothPlastic)
		local iris = piece("Ball", V(0.2, 0.2, 0.2), C(0, -500, 0), RGB(255, 176, 40), M.Neon)
		local pupil = piece("Ball", V(0.2, 0.2, 0.2), C(0, -500, 0), RGB(24, 18, 34))
		local lids = { piece("Ball", V(0.2, 0.2, 0.2), C(0, -500, 0), RGB(40, 32, 62)), piece("Ball", V(0.2, 0.2, 0.2), C(0, -500, 0), RGB(40, 32, 62)) }
		local rings = {}
		for index, radius in { 2.5, 3.1, 3.7 } do
			local hub, stop = halo(radius, 0.15 - index * 0.02, SIGHT:Lerp(WHITE, index * 0.2))
			rings[index] = { Hub = hub, Stop = stop }
		end
		Kit.flash(root, SIGHT, 1)
		Kit.ring(Kit.getFeet(root), 14, 0.55, SIGHT, 0.4)
		local dust, stopDust = stream(Kit.Sparkle, SIGHT, 0.4, if isOwn then 18 else 9, 3, 0.8, 5)
		every(root, isOn, function(passed)
			local open = math.min(passed / 0.35, 1)
			if passed % 2.4 > 2.25 then
				open = 0.15 -- blinks
			end
			local place = facing(root) * C(0, 5.4 + math.sin(passed * 2) * 0.2, 0.6) * A(math.sin(passed * 1.7) * 0.12, math.sin(passed * 2.3) * 0.35, 0)
			ball.Size, ball.CFrame = V(2.9, 2.1, 2), place
			iris.Size, iris.CFrame = V(1.35, 1.35, 0.5), place * C(0, 0, -0.85)
			pupil.Size, pupil.CFrame = V(0.4, 1.05, 0.4), place * C(0, 0, -1)
			for index, lid in lids do
				local side = if index == 1 then 1 else -1
				lid.Size = V(3.2, 1.5, 2.4)
				lid.CFrame = place * C(0, side * (0.45 + 0.85 * open), 0.05)
			end
			for index, one in rings do
				one.Hub.CFrame = place * A(PI / 2, 0, 0) * A(passed * (0.8 + index * 0.4), 0, if index % 2 == 0 then passed else -passed)
			end
			dust.CFrame = C(root.Position - V(0, 1.5, 0))
		end)
		stopDust()
		for _, one in rings do
			one.Stop()
		end
		for _, part in { ball, iris, pupil, lids[1], lids[2] } do
			fade(part, 0.25, { Size = part.Size * V(1.2, 0.1, 1.2) })
		end
		Kit.sparks(C(root.Position + V(0, 4, 0)), SIGHT, 16, 15, Vector2.new(180, 180))
	end,
}

----------------------------------------------------------------------
-- For everyone without a look of their own
----------------------------------------------------------------------
local BASICS: { [string]: Look } = {
	Offensive = {
		Color = RGB(255, 118, 96),
		Move = "Stomp",
		Play = function(_: Model, root: BasePart)
			local color = RGB(255, 118, 96)
			Kit.flash(root, color, 0.5)
			task.wait(0.4)
			for step = 0, 1 do
				Kit.ring(Kit.getFeet(root) * C(0, 0.3 + step * 0.6, 0), 44 - step * 12, 0.5, color:Lerp(WHITE, step * 0.4), 0.6 - step * 0.2)
			end
			Kit.puff(Kit.getFeet(root), 14, 20, Vector2.new(86, 86))
			shatter(Kit.getFeet(root).Position, 7, RGB(120, 110, 104), M.Slate, 0.7, 16)
		end,
		Strike = LOOKS.RookieNinja.Strike,
	},
	Defensive = {
		Color = RGB(110, 196, 255),
		Move = "Charge",
		Play = function(character: Model, root: BasePart, isOn: IsOn, isOwn: boolean)
			local color = RGB(110, 196, 255)
			Kit.flash(root, color, 0.5)
			Kit.ring(Kit.getFeet(root), 9, 0.45, color, 0.3)
			task.spawn(Kit.ribbons, character, { "RightHand", "LeftHand", "RightFoot", "LeftFoot" }, color, 0.17, isOn)
			local nextLines = 0
			every(root, isOn, function(passed)
				if passed > nextLines then
					nextLines = passed + 0.14
					local ahead = Kit.getAhead(root)
					Kit.lines(root.Position + ahead * 3, -ahead, if isOwn then 3 else 1, color, 3, 7)
				end
			end)
		end,
	},
}

local function getLook(id: string): Look
	local design = Fighters[id]
	return LOOKS[id] or BASICS[if design then design.Role else "Defensive"] or BASICS.Defensive
end

----------------------------------------------------------------------
-- What other scripts use
----------------------------------------------------------------------
function PowerEffects.getColor(id: string): Color3
	return getLook(id).Color
end

function PowerEffects.getMove(id: string): string
	return getLook(id).Move
end

-- isOn says if the ability is still on.
function PowerEffects.play(id: string, character: Model, root: BasePart, isOn: () -> boolean)
	if not Settings.get("LowGraphics") then
		task.spawn(getLook(id).Play, character, root, isOn, character == Players.LocalPlayer.Character)
	end
end

-- On a rival who was hit. from is where the attack came from.
function PowerEffects.strike(id: string, root: BasePart, time: number, from: Vector3)
	local strike = getLook(id).Strike
	if strike and not Settings.get("LowGraphics") then
		task.spawn(strike, root, time, from)
	end
end

-- A trap that lies on the track. Everyone has to see it, so in low graphics it is a plain disc.
function PowerEffects.trap(id: string, at: Vector3, radius: number, isOn: () -> boolean)
	local trap = getLook(id).Trap
	if trap and not Settings.get("LowGraphics") then
		task.spawn(trap, at, radius, isOn)
	else
		task.spawn(function()
			local disc = piece("Rod", V(radius * 2, 0.12, radius * 2), C(at + V(0, 0.1, 0)), getLook(id).Color, M.SmoothPlastic, 0.25)
			while isOn() do
				task.wait(0.1)
			end
			disc:Destroy()
		end)
	end
end

-- The sign before an attack lands: a red ring around a rival that closes. It also shows in low graphics,
-- because it is there to be fair.
function PowerEffects.warn(root: BasePart, radius: number, time: number)
	task.spawn(function()
		local red = RGB(255, 60, 60)
		local hub = Kit.createHub(Vector3.one * 0.1, Kit.getFeet(root) * C(0, 0.3, 0))
		local edge = Kit.createOutline(hub, radius, 0.32, red)
		local closing = Kit.createOutline(hub, radius * 1.9, 0.18, WHITE:Lerp(red, 0.4))
		Kit.widen(closing, radius, time)
		hub.Parent = Kit.Folder
		every(root, Kit.during(time), function(passed)
			hub.CFrame = Kit.getFeet(root) * C(0, 0.3, 0) * A(0, passed * 3, 0)
		end)
		Kit.thicken(edge, 0, 0.15)
		Kit.thicken(closing, 0, 0.15)
		remove(hub, 0.2)
	end)
end

-- A shield that stops a hit.
function PowerEffects.block(root: BasePart)
	if not Settings.get("LowGraphics") then
		local shell = piece("Ball", V(6, 6.6, 6), C(root.Position), RGB(150, 214, 255), M.ForceField)
		fade(shell, 0.4, { Size = V(9, 9.6, 9) })
		Kit.sparks(C(root.Position), RGB(150, 214, 255), 14, 14, Vector2.new(180, 180))
	end
end

return PowerEffects
