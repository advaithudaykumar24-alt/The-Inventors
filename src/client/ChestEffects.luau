--!strict
-- The light, smoke and sparks around a chest that opens. Everything is a real 3D piece in the same
-- ViewportFrame as the chest, so light comes out of the gap under the lid and the chest can hide it.
-- (Roblox doesn't draw particles or beams in a ViewportFrame.) Only the big wheel of light behind it is
-- a picture on the screen, because a ViewportFrame draws see-through pieces weakly when nothing solid is
-- behind them.
--
-- The pieces are in ReplicatedStorage.ChestEffectModels and TownEffectModels, only in the place and
-- not in the repo. Don't delete or rename them. Without them the chest still opens, without effects.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local RGB = Color3.fromRGB
local PI = math.pi
local FOLDERS = { "ChestEffectModels", "TownEffectModels" }
local SAMPLES = {
	"ChestWheel", "ChestHalo", "Fan", "Crack", "Glow", "Shaft", "Flare", "Ring", "PuffA", "PuffB", "Streak", "Star",
	"Burst", "Swirl", "Rune", "BoltA", "BoltB", "BoltGlowA", "BoltGlowB",
}

-- Every colour has a deep body, and a light that shines out of it.
export type Paint = { Body: Color3, Light: Color3 }
export type Piece = { Part: BasePart, Look: SurfaceAppearance?, Size: Vector3 }

export type Flight = {
	Model: string,
	Paint: Paint,
	Glow: number,
	At: Vector3,
	Velocity: Vector3,
	Life: number,
	Size: Vector2, -- when it starts, and when it is gone
	Long: number?, -- makes it a streak that points where it flies, this many times as long as wide
	Solid: boolean?, -- tumbles, instead of facing the camera
	Fall: number?,
	Drag: number?,
	Clear: number?, -- how see-through it is at its brightest
	Fade: number?, -- the share of its life after which it fades
	Wait: number?,
}
type Flyer = { Flight: Flight, Piece: Piece, Age: number, At: Vector3, Velocity: Vector3, Roll: number, Spin: Vector3 }

export type Scene = {
	View: ViewportFrame,
	Camera: Camera,
	Flyers: { Flyer },
	Shake: number, -- 0 is still
	Base: CFrame, -- where the camera is without shaking
}

local ChestEffects = {}

-- The colours of the relic rarities, in the order of Config.RelicRarities.
ChestEffects.Paints = {
	{ Body = RGB(120, 140, 190), Light = RGB(225, 235, 255) },
	{ Body = RGB(10, 176, 66), Light = RGB(140, 255, 150) },
	{ Body = RGB(10, 106, 255), Light = RGB(110, 205, 255) },
	{ Body = RGB(132, 34, 255), Light = RGB(214, 128, 255) },
	{ Body = RGB(255, 122, 6), Light = RGB(255, 206, 96) },
} :: { Paint }
ChestEffects.Smoke = { Body = RGB(206, 198, 232), Light = RGB(150, 140, 190) } :: Paint
ChestEffects.Steel = { Body = RGB(74, 78, 100), Light = RGB(190, 210, 255) } :: Paint

function ChestEffects.mix(from: Paint, to: Paint, share: number): Paint
	return { Body = from.Body:Lerp(to.Body, share), Light = from.Light:Lerp(to.Light, share) }
end

local function find(name: string): Instance?
	for _, folderName in FOLDERS do
		local folder = ReplicatedStorage:FindFirstChild(folderName)
		local found = folder and folder:FindFirstChild(name)
		if found then
			return found
		end
	end
	return nil
end

-- One of every kind of piece, to load their shapes and pictures ahead of time. Without this, the first
-- lightning came too late to be seen.
function ChestEffects.getSamples(): { Instance }
	local samples: { Instance } = {}
	for _, name in SAMPLES do
		local model = find(name)
		if model then
			table.insert(samples, model:Clone())
		end
	end
	return samples
end

function ChestEffects.create(view: ViewportFrame, camera: Camera): Scene
	return { View = view, Camera = camera, Flyers = {}, Shake = 0, Base = camera.CFrame }
end

-- A piece starts invisible.
function ChestEffects.add(scene: Scene, name: string): Piece
	local model = find(name)
	local part: BasePart
	if model then
		part = model:Clone() :: BasePart
	else
		part = Instance.new("Part")
		part.Size = Vector3.one * 0.05
		part.Anchored = true
	end
	part.Transparency = 1
	part.Parent = scene.View
	return { Part = part, Look = part:FindFirstChildOfClass("SurfaceAppearance"), Size = part.Size }
end

function ChestEffects.paint(piece: Piece, paint: Paint, glow: number)
	if piece.Look then
		piece.Look.Color = paint.Body
		piece.Look.EmissiveTint = paint.Light
		piece.Look.EmissiveStrength = glow
	else
		piece.Part.Color = paint.Body
	end
end

-- A round picture behind the chest: ChestWheel or ChestHalo.
function ChestEffects.addPicture(parent: Instance, name: string): ImageLabel
	local model = find(name)
	local picture = if model then model:Clone() :: ImageLabel else Instance.new("ImageLabel")
	picture.AnchorPoint = Vector2.new(0.5, 0.5)
	picture.BackgroundTransparency = 1
	picture.ImageTransparency = 1
	picture.ZIndex = 2
	picture.Parent = parent
	return picture
end

-- 0 is solid and 1 is gone.
function ChestEffects.place(piece: Piece, at: CFrame, scale: Vector3, clear: number)
	piece.Part.Transparency = math.clamp(clear, 0, 1)
	if clear < 1 then
		piece.Part.Size = piece.Size * scale
		piece.Part.CFrame = at
	end
end

-- A flat piece that faces the camera. back is how far it is behind (or in front of) its place.
function ChestEffects.card(scene: Scene, piece: Piece, at: Vector3, size: number, roll: number, clear: number, back: number?)
	local turn = scene.Camera.CFrame.Rotation
	ChestEffects.place(piece, C(at) * turn * C(0, 0, -(back or 0)) * A(0, 0, roll), V(size, size, 1), clear)
end

-- A flat piece that starts at a place and points somewhere, turned to the camera as far as it can.
function ChestEffects.shaft(scene: Scene, piece: Piece, from: Vector3, direction: Vector3, width: number, length: number, clear: number)
	local up = direction.Unit
	local middle = from + up * length / 2
	local side = up:Cross(scene.Camera.CFrame.Position - middle)
	if side.Magnitude < 0.01 then
		side = V(1, 0, 0)
	end
	ChestEffects.place(piece, CFrame.fromMatrix(middle, side.Unit, up), V(width, length, 1), clear)
end

function ChestEffects.fly(scene: Scene, flight: Flight)
	local piece = ChestEffects.add(scene, flight.Model)
	ChestEffects.paint(piece, flight.Paint, flight.Glow)
	table.insert(scene.Flyers, {
		Flight = flight,
		Piece = piece,
		Age = -(flight.Wait or 0),
		At = flight.At,
		Velocity = flight.Velocity,
		Roll = math.random() * 2 * PI,
		Spin = V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 24,
	})
end

-- Moves everything that flies, and shakes the camera.
function ChestEffects.step(scene: Scene, time: number)
	scene.Shake *= math.exp(-7 * time)
	local shake, now = scene.Shake, os.clock()
	scene.Camera.CFrame = scene.Base
		* C(math.noise(now * 19, 1) * shake, math.noise(now * 21, 5) * shake, 0)
		* A(0, 0, math.noise(now * 17, 9) * shake * 0.12)

	for index = #scene.Flyers, 1, -1 do
		local flyer = scene.Flyers[index]
		local flight = flyer.Flight
		flyer.Age += time
		if flyer.Age < 0 then
			continue
		elseif flyer.Age >= flight.Life then
			flyer.Piece.Part:Destroy()
			table.remove(scene.Flyers, index)
			continue
		end
		flyer.Velocity = flyer.Velocity * math.exp(-(flight.Drag or 0) * time) - V(0, (flight.Fall or 0) * time, 0)
		flyer.At += flyer.Velocity * time

		local age = flyer.Age / flight.Life
		local size = flight.Size.X + (flight.Size.Y - flight.Size.X) * TweenService:GetValue(age, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)
		local start = flight.Fade or 0.5
		local clear = flight.Clear or 0
		clear += (1 - clear) * math.clamp((age - start) / (1 - start), 0, 1)
		if flight.Long then
			local long = size * flight.Long * math.clamp(flyer.Velocity.Magnitude / 6, 0.35, 1.6)
			ChestEffects.shaft(scene, flyer.Piece, flyer.At - flyer.Velocity.Unit * long / 2, flyer.Velocity, size, long, clear)
		elseif flight.Solid then
			local spin = flyer.Spin * flyer.Age
			ChestEffects.place(flyer.Piece, C(flyer.At) * A(spin.X * 0.4, spin.Y * 0.4, spin.Z * 1.6), Vector3.one * size, clear)
		else
			ChestEffects.card(scene, flyer.Piece, flyer.At, size, flyer.Roll + flyer.Spin.Z * 0.03 * flyer.Age, clear)
		end
	end
end

-- Waits for the next frame and moves everything. Returns how long the frame took.
function ChestEffects.wait(scene: Scene): number
	local time = math.min(RunService.RenderStepped:Wait(), 0.05)
	ChestEffects.step(scene, time)
	return time
end

local function random(low: number, high: number): number
	return low + (high - low) * math.random()
end

-- Smoke that rolls away over the ground, such as when the chest lands. None goes to the front, because
-- it would hide the chest.
function ChestEffects.puff(scene: Scene, at: Vector3, count: number, speed: number, size: number, rise: number)
	for index = 1, count do
		local side = if index % 2 == 0 then 1 else -1
		local angle = (index + random(-0.3, 0.3)) / count * PI * 0.45
		local out = V(math.cos(angle) * side, 0, math.sin(angle) * 0.7)
		ChestEffects.fly(scene, {
			Model = if index % 2 == 0 then "PuffA" else "PuffB",
			Paint = ChestEffects.Smoke,
			Glow = 0.25,
			At = at + out * 1.2,
			Velocity = out * speed * random(0.7, 1.2) + V(0, rise * random(0.5, 1.2), 0),
			Life = random(0.45, 0.75),
			Size = Vector2.new(size * 0.35, size * random(0.8, 1.25)),
			Drag = 3.4,
			Clear = 0.1,
			Fade = 0.15,
		})
	end
end

-- Sparks that shoot out of a place. up is how much they go up instead of to the sides.
function ChestEffects.spark(scene: Scene, at: Vector3, count: number, paint: Paint, speed: number, up: number, size: number)
	for index = 1, count do
		local angle = (index + random(-0.4, 0.4)) / count * 2 * PI
		local way = V(math.cos(angle), up * random(0.3, 1.5), math.sin(angle) * 0.7).Unit
		ChestEffects.fly(scene, {
			Model = "Streak",
			Paint = paint,
			Glow = 2.4,
			At = at + way * 0.4,
			Velocity = way * speed * random(0.5, 1.25),
			Life = random(0.45, 0.95),
			Size = Vector2.new(size * random(0.7, 1.3), size * 0.25),
			Long = 5,
			Fall = 9,
			Drag = 1.6,
		})
	end
end

-- Little stars that twinkle around a place.
function ChestEffects.glint(scene: Scene, at: Vector3, spread: number, paint: Paint, size: number)
	local angle = random(0, 2 * PI)
	ChestEffects.fly(scene, {
		Model = "Flare",
		Paint = paint,
		Glow = 2.6,
		At = at + (scene.Base.RightVector * math.cos(angle) + scene.Base.UpVector * math.sin(angle)) * spread * random(0.55, 1),
		Velocity = V(0, random(0.15, 0.6), 0),
		Life = random(0.5, 0.9),
		Size = Vector2.new(size * 0.2, size * random(0.7, 1.2)),
		Fade = 0.35,
	})
end

-- A little light that drifts up, like from a fire.
function ChestEffects.ember(scene: Scene, at: Vector3, spread: number, paint: Paint)
	ChestEffects.fly(scene, {
		Model = "Glow",
		Paint = paint,
		Glow = 3,
		At = at + scene.Base.RightVector * random(-spread, spread) + scene.Base.LookVector * random(-1, 1),
		Velocity = V(random(-0.4, 0.4), random(1.2, 3), 0),
		Life = random(1, 1.9),
		Size = Vector2.new(random(0.12, 0.3), 0.05),
		Fade = 0.4,
	})
end

-- Throwing stars, for a ninja's chest.
function ChestEffects.throwStars(scene: Scene, at: Vector3, count: number)
	for index = 1, count do
		local angle = PI * (index - 0.5 + random(-0.25, 0.25)) / count
		ChestEffects.fly(scene, {
			Model = "Star",
			Paint = ChestEffects.Steel,
			Glow = 1.3,
			At = at,
			Velocity = V(math.cos(angle) * random(4.5, 7), random(4, 7.5), -random(0.5, 3.5)),
			Life = 1.5,
			Size = Vector2.new(0.15, random(0.2, 0.32)),
			Solid = true,
			Fall = 13,
			Fade = 0.85,
		})
	end
end

-- A ring that grows and fades. flat lays it on the ground.
function ChestEffects.ring(scene: Scene, at: Vector3, from: number, to: number, life: number, paint: Paint, wait: number?)
	ChestEffects.fly(scene, {
		Model = "Ring",
		Paint = paint,
		Glow = 2,
		At = at,
		Velocity = Vector3.zero,
		Life = life,
		Size = Vector2.new(from, to),
		Clear = 0.05,
		Fade = 0.15,
		Wait = wait,
	})
end

return ChestEffects
