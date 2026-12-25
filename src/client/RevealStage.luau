--!strict
-- The film set for hero cutscenes: a closed room high above the map, only on this device, with
-- the hero in the middle. RevealScenes builds things in it and HeroReveal runs it.
-- Places are measured from the hero's feet. The hero faces -Z, where the camera is.

local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Surfaces = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Surfaces"))
local Settings = require(script.Parent:WaitForChild("Settings"))

local ORIGIN = CFrame.new(0, 3000, 0)
local ROOM = 160 -- studs from the middle to each wall
local BODY = 3 -- the middle of a hero, above its feet
local TEXTURES = "rbxasset://textures/particles/"

export type Look = { Material: Enum.Material, Color: Color3 }

local RevealStage = {}
RevealStage.__index = RevealStage

-- 0 before a, 1 after b, and smooth in between.
function RevealStage.ramp(t: number, a: number, b: number): number
	local x = math.clamp((t - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end

function RevealStage.new(id: string, modifier: string?, main: Color3, accent: Color3)
	local folder = Instance.new("Folder")
	folder.Name = "RevealStage"

	local self = setmetatable({
		Folder = folder,
		Main = main,
		Accent = accent,
		Random = Random.new(),
		Calm = GuiService.ReducedMotionEnabled,
		Hero = nil :: Model?,
		Looks = {} :: { [BasePart]: Look },
		Walls = {} :: { BasePart },
		Events = {} :: { { At: number, Run: () -> () } },
		Bursts = {} :: { [ParticleEmitter]: number },
		Camera = CFrame.lookAt(Vector3.new(0, 4, -20), Vector3.new(0, 3, 0)),
		View = 50, -- the camera's field of view
		Shake = 0, -- studs, dies away by itself
		Flash = 0, -- from 0 to 1, dies away by itself
		FlashColor = Color3.new(1, 1, 1),
		Text = "", -- the line at the bottom
		Voice = "", -- what the hero itself says: a bigger line, which HeroReveal types out
		VoiceColor = Color3.new(1, 1, 1),
		Cues = {} :: { string }, -- for sounds: HeroReveal passes them on, one in each frame
		NoGlow = Instance.new("BloomEffect"),
		Paused = {} :: { PostEffect }, -- what setInk turned off
		Lights = {} :: { [string]: { Before: any, Now: any } }, -- what setLight changed
	}, RevealStage)
	-- Neon parts glow by themselves. Only a bloom effect without any strength takes that away.
	self.NoGlow.Name = "NoGlow"
	self.NoGlow.Intensity, self.NoGlow.Size, self.NoGlow.Threshold = 0, 0, 4
	self.NoGlow.Enabled = false
	self.NoGlow.Parent = Lighting

	for _, side in Enum.NormalId:GetEnumItems() do
		local normal = Vector3.fromNormalId(side)
		local size = Vector3.one * (ROOM * 2 + 4) - Vector3.new(math.abs(normal.X), math.abs(normal.Y), math.abs(normal.Z)) * ROOM * 2
		table.insert(self.Walls, self:part(size, CFrame.new(normal * ROOM), Color3.new()))
	end

	local pictures = ReplicatedStorage:WaitForChild("FighterPictures")
	local picture = (if modifier then pictures:WaitForChild(`{id}/{modifier}`, 2) else nil) or pictures:WaitForChild(id, 2)
	if picture then
		local hero = picture:Clone() :: Model
		self.Hero = hero
		for _, item in hero:GetDescendants() do
			if item:IsA("BasePart") then
				self.Looks[item] = { Material = item.Material, Color = item.Color }
			end
		end
		self:hide(true)
		self:placeHero(CFrame.new())
		hero.Parent = folder
	end
	folder.Parent = Workspace
	return self
end

export type Stage = typeof(RevealStage.new("", nil, Color3.new(), Color3.new()))

-- Styles: Neon glows in one flat colour, Flat and Metal are smooth, and Studs, named after
-- the old building style, is a real material.
function RevealStage.part(self: any, size: Vector3, at: CFrame, color: Color3, style: string?, shape: Enum.PartType?): BasePart
	local part = Instance.new("Part")
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.CastShadow = false
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if style == "Studs" then
		Surfaces.apply(part)
	else
		part.Material = if style == "Flat" then Enum.Material.Plastic elseif style == "Metal" then Enum.Material.Metal else Enum.Material.Neon
	end
	part.Color = color
	part.CFrame = ORIGIN * at
	part.Parent = self.Folder
	return part
end

function RevealStage.ball(self: any, diameter: number, at: CFrame, color: Color3, style: string?): BasePart
	return self:part(Vector3.one * diameter, at, color, style, Enum.PartType.Ball)
end

-- A flat circle facing the camera.
function RevealStage.disc(self: any, diameter: number, at: CFrame, color: Color3, style: string?): BasePart
	return self:part(Vector3.new(0.4, diameter, diameter), at * CFrame.Angles(0, math.pi / 2, 0), color, style, Enum.PartType.Cylinder)
end

function RevealStage.move(_: any, part: BasePart, at: CFrame)
	part.CFrame = ORIGIN * at
end

-- Many parts at once, which is much faster. Changes places.
function RevealStage.moveAll(_: any, parts: { BasePart }, places: { CFrame })
	for index, place in places do
		places[index] = ORIGIN * place
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

-- For circles from disc.
function RevealStage.moveDisc(_: any, part: BasePart, at: CFrame)
	part.CFrame = ORIGIN * at * CFrame.Angles(0, math.pi / 2, 0)
end

-- A see-through screen that faces the camera, for big round things and colours that fade into each
-- other. Put Frames in the SurfaceGui. pixels is how many of them fit in a stud.
function RevealStage.picture(self: any, size: Vector2, at: CFrame, pixels: number?): (BasePart, SurfaceGui)
	local part = self:part(Vector3.new(size.X, size.Y, 0.2), at, Color3.new())
	part.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = size * (pixels or 10)
	gui.Parent = part
	return part, gui
end

-- A ring of blocks. Move it with set, which also changes its size.
function RevealStage.ring(self: any, count: number, width: number, thickness: number, color: Color3): (at: CFrame, radius: number, clear: number) -> ()
	local parts = {}
	for index = 1, count do
		parts[index] = self:part(Vector3.new(1, thickness, width), CFrame.new(0, -100, 0), color)
	end
	return function(at: CFrame, radius: number, clear: number)
		for index, part in parts do
			part.Size = Vector3.new(2 * math.pi * radius / count * 1.05, thickness, width)
			part.Transparency = clear
			part.CFrame = ORIGIN * at * CFrame.Angles(0, index / count * 2 * math.pi, 0) * CFrame.new(0, 0, radius)
		end
	end
end

function RevealStage.sky(self: any, color: Color3)
	for _, wall in self.Walls do
		wall.Color = color
	end
end

function RevealStage.stars(self: any, count: number, color: Color3)
	for _ = 1, count do
		local at = Vector3.new(self.Random:NextNumber(-110, 110), self.Random:NextNumber(-5, 80), self.Random:NextNumber(70, 130))
		local size = self.Random:NextNumber(0.3, 0.9)
		self:part(Vector3.one * size, CFrame.new(at) * CFrame.Angles(0, 0, math.pi / 4), color:Lerp(Color3.new(1, 1, 1), self.Random:NextNumber()))
	end
end

function RevealStage.placeHero(self: any, at: CFrame)
	if self.Hero then
		self.Hero:PivotTo(ORIGIN * at * CFrame.new(0, BODY, 0))
	end
end

-- Turns the hero into a black outline without effects, or back again.
function RevealStage.hide(self: any, hidden: boolean)
	if not self.Hero then
		return
	end
	for part, look in self.Looks do
		part.Material = if hidden then Enum.Material.Neon else look.Material
		part.Color = if hidden then Color3.fromRGB(5, 3, 10) else look.Color
	end
	for _, item in self.Hero:GetDescendants() do
		if item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Light") then
			item.Enabled = not hidden and not Settings.get("LowGraphics")
		end
	end
end

-- The moment everyone sees who it is.
function RevealStage.reveal(self: any)
	self:placeHero(CFrame.new())
	self:hide(false)
	-- A skipped scene has just run everything that was still to come.
	self.Text, self.Voice, self.Shake = "", "", 0
	table.clear(self.Cues)
	if not Settings.get("LowGraphics") then
		for emitter, count in self.Bursts do
			emitter:Emit(count)
		end
	end
end

-- A copy of the dark hero, for scenes with more than one.
function RevealStage.copyHero(self: any): (at: CFrame) -> ()
	local copy = if self.Hero then self.Hero:Clone() else Instance.new("Model")
	copy.Name = "Copy"
	copy.Parent = self.Folder
	return function(at: CFrame)
		copy:PivotTo(ORIGIN * at * CFrame.new(0, BODY, 0))
	end
end

-- Particles from one place. Rate makes a steady stream, and Burst goes off once at the reveal.
-- Emit on what it returns also works.
export type Sparks = { Texture: string?, A: Color3, B: Color3, Size: number, Life: number, Speed: number, Rate: number?, Pull: Vector3?, Spread: number?, Area: Vector3?, Light: number?, Burst: number? }
function RevealStage.sparks(self: any, at: Vector3, look: Sparks): ParticleEmitter
	local source = self:part(look.Area or Vector3.one * 0.2, CFrame.new(at), look.A)
	source.Transparency = 1
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = TEXTURES .. (look.Texture or "sparkles_main.dds")
	emitter.Color = ColorSequence.new(look.A, look.B)
	emitter.Size = NumberSequence.new(look.Size, 0)
	emitter.Transparency = NumberSequence.new(0, 0.6)
	emitter.Lifetime = NumberRange.new(look.Life * 0.6, look.Life)
	emitter.Speed = NumberRange.new(look.Speed * 0.4, look.Speed)
	local spread = look.Spread or 180
	emitter.SpreadAngle = Vector2.new(spread, spread)
	emitter.Acceleration = look.Pull or Vector3.zero
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-180, 180)
	emitter.LightEmission = look.Light or 0.8
	emitter.LightInfluence = 0
	emitter.Rate = look.Rate or 0
	emitter.Enabled = look.Rate ~= nil
	emitter.Parent = source
	if look.Burst then
		self.Bursts[emitter] = look.Burst
	end
	return emitter
end

-- Something that happens once, this many seconds into the scene.
function RevealStage.at(self: any, time: number, run: () -> ())
	table.insert(self.Events, { At = time, Run = run })
end

function RevealStage.runEvents(self: any, time: number)
	for index = #self.Events, 1, -1 do
		local event = self.Events[index]
		if time >= event.At then
			table.remove(self.Events, index)
			event.Run()
		end
	end
end

function RevealStage.say(self: any, time: number, text: string)
	self:at(time, function()
		self.Text = text
	end)
end

-- The same for a line that the hero says.
function RevealStage.speak(self: any, time: number, text: string, color: Color3?)
	self:at(time, function()
		self.Voice, self.VoiceColor = text, color or self.VoiceColor
	end)
end

-- Something to hear at this moment. HeroReveal puts the name in its Moment attribute.
function RevealStage.cue(self: any, time: number, name: string)
	self:at(time, function()
		table.insert(self.Cues, name)
	end)
end

-- Flat ink, as in the impact frames of anime: colours without any glow or tint.
function RevealStage.setInk(self: any, isInk: boolean)
	if isInk == self.NoGlow.Enabled then
		return
	end
	self.NoGlow.Enabled = isInk
	for _, effect in self.Paused do
		effect.Enabled = true
	end
	table.clear(self.Paused)
	for _, effect in if isInk then Lighting:GetChildren() else {} do
		if effect ~= self.NoGlow and (effect:IsA("BloomEffect") or effect:IsA("ColorCorrectionEffect")) and effect.Enabled then
			effect.Enabled = false
			table.insert(self.Paused, effect)
		end
	end
end

-- Changes the light of the whole world, on this device only, until the scene is over.
function RevealStage.setLight(self: any, goals: { [string]: any })
	for property, value in goals do
		local change = self.Lights[property]
		if not change then
			change = { Before = (Lighting :: any)[property] }
			self.Lights[property] = change
		end
		(Lighting :: any)[property] = value
		change.Now = (Lighting :: any)[property]
	end
end

function RevealStage.boom(self: any, shake: number, flash: number, color: Color3?)
	self.Shake = math.max(self.Shake, shake)
	self.Flash = math.max(self.Flash, flash)
	self.FlashColor = color or Color3.new(1, 1, 1)
end

function RevealStage.look(self: any, from: Vector3, at: Vector3, view: number?)
	self.Camera = CFrame.lookAt(from, at)
	self.View = view or 50
end

-- Where the real camera goes this frame, with the shaking.
function RevealStage.getCamera(self: any, step: number): CFrame
	self.Shake = math.max(self.Shake - step * (0.5 + self.Shake * 3), 0)
	self.Flash = math.max(self.Flash - step * 1.7, 0)
	local now = os.clock()
	local power = if self.Calm then 0 else self.Shake
	return ORIGIN * self.Camera * CFrame.new(math.sin(now * 71) * power, math.sin(now * 83) * power, 0)
end

function RevealStage.destroy(self: any)
	self:setInk(false)
	for property, change in self.Lights do
		-- Unless something else, such as Client/WorldSky, has changed it in the meantime.
		if (Lighting :: any)[property] == change.Now then
			(Lighting :: any)[property] = change.Before
		end
	end
	self.NoGlow:Destroy()
	self.Folder:Destroy()
end

return RevealStage
