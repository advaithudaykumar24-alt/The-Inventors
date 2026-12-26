--!strict
-- What an evolved hero wears: a crest of light that hangs behind its head and shoulders, like the halo of a
-- shrine statue. Its shape shows the hero's skill, and its colours are the hero's own with gold:
--   Thunder Dash: a throwing star. Speed Rush: a fan of blades. Glide: a moon with charms. Heavy Lifter: a gear.
-- HeroEffects turns the parts with Spin on each player's device.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fighters = require(ReplicatedStorage.Shared.Fighters)
local Kit = require(script.Parent.Kit)

local GOLD, PALE = Color3.fromRGB(255, 196, 84), Color3.fromRGB(255, 244, 214)
local MIDDLE = Vector3.new(0, 1.35, 1.15) -- studs from the middle of a hero, behind the neck. Heroes face -Z
local FOX_MIDDLE, FOX_SCALE = Vector3.new(0, 4.4, 1.2), 1.7 -- the only hero that isn't as big as the others
local RING, RING_PIECES = 1.72, 20 -- how far the ring is from its middle, and what it is made of
local SPEED = 0.5 -- radians per second

local Crest = {}

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local PI = math.pi

type Tools = { k: Kit.Kit, At: CFrame, Pivot: Vector3, Size: number, Main: Color3, Accent: Color3 }

local function add(tools: Tools, part: BasePart, speed: number)
	part.Name = "Crest" -- HeroCards leaves these out when it frames a hero
	part.CastShadow = false
	part:SetAttribute("Middle", tools.Pivot) -- for HeroCards
	if speed ~= 0 then
		tools.k.Spin(part, speed, tools.Pivot)
	end
end

-- A ring of short blocks. They overlap a little, so it looks round.
local function addRing(tools: Tools, radius: number, wide: number, deep: number, color: Color3, style: string, speed: number)
	local size = tools.Size
	for index = 1, RING_PIECES do
		local long = 2 * radius * math.tan(PI / RING_PIECES) * 1.06
		local place = tools.At * A(0, 0, index * 2 * PI / RING_PIECES) * C(0, radius * size, 0)
		add(tools, tools.k.Block(V(long, wide, deep) * size, place, color, style), speed)
	end
end

-- A blade with a sharp point, that grows out of its place along +Y.
local function addBlade(tools: Tools, at: CFrame, wide: number, long: number, color: Color3, style: string, speed: number)
	local size = tools.Size
	for _, side in { -1, 1 } do
		local place = at * C(side * wide / 4 * size, 0, 0)
		add(tools, tools.k.Spike(place, wide / 2 * size, long * size, 0.1 * size, color, side > 0, style), speed)
	end
end

local SHAPES: { [string]: (tools: Tools) -> () } = {
	Ninja = function(tools)
		addRing(tools, RING * 0.62, 0.12, 0.12, GOLD, "Metal", SPEED)
		for index = 0, 3 do
			local at = tools.At * A(0, 0, index * PI / 2)
			addBlade(tools, at * C(0, RING * 0.55 * tools.Size, 0), 0.86, 1.5, tools.Accent, "Neon", SPEED)
			addBlade(tools, at * A(0, 0, PI / 4) * C(0, RING * 0.62 * tools.Size, 0.05), 0.4, 0.62, GOLD, "Metal", SPEED)
		end
	end,
	Swordsman = function(tools)
		-- A fan that stands still, with the longest blade in the middle.
		for index = -3, 3 do
			local at = tools.At * A(0, 0, -index * PI / 7.4)
			local long = 1.75 - math.abs(index) * 0.13
			addBlade(tools, at * C(0, 0.95 * tools.Size, 0), 0.42, long, if index % 2 == 0 then tools.Accent else PALE, "Neon", 0)
			add(tools, tools.k.Block(V(0.5, 0.11, 0.18) * tools.Size, at * C(0, 0.95 * tools.Size, 0), GOLD, "Metal"), 0)
		end
	end,
	Sorcerer = function(tools)
		addRing(tools, RING, 0.09, 0.09, tools.Accent, "Neon", -SPEED * 0.7)
		addRing(tools, RING * 0.8, 0.05, 0.07, GOLD, "Metal", -SPEED * 0.7)
		for index = 1, 6 do
			local at = tools.At * A(0, 0, index * PI / 3) * C(0, RING * tools.Size, -0.02)
			if index % 2 == 0 then
				add(tools, tools.k.Ball(0.42 * tools.Size, at, tools.Accent:Lerp(PALE, 0.5), "Neon"), SPEED * 0.9)
			else
				add(tools, tools.k.Block(V(0.34, 0.34, 0.1) * tools.Size, at * A(0, 0, PI / 4), GOLD, "Metal"), SPEED * 0.9)
			end
		end
	end,
	Robot = function(tools)
		addRing(tools, RING * 0.86, 0.3, 0.16, tools.Main:Lerp(GOLD, 0.45), "Metal", SPEED * 0.8)
		addRing(tools, RING * 0.7, 0.08, 0.18, tools.Accent, "Neon", SPEED * 0.8)
		for index = 1, 10 do
			local at = tools.At * A(0, 0, index * PI / 5) * C(0, RING * 1.05 * tools.Size, 0)
			add(tools, tools.k.Block(V(0.42, 0.36, 0.2) * tools.Size, at, GOLD, "Metal"), SPEED * 0.8)
		end
	end,
}

-- Rising sparks in the hero's colour. Few of them, because a house can hold twenty heroes.
local function addSparks(body: BasePart, color: Color3)
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "EvolvedSparks"
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(PALE, color)
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.55), NumberSequenceKeypoint.new(1, 0) })
	sparks.LightEmission = 1
	sparks.Lifetime = NumberRange.new(1, 1.8)
	sparks.Speed = NumberRange.new(0.6, 1.6)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Acceleration = Vector3.new(0, 2.2, 0)
	sparks.Rate = 5
	sparks.Parent = body
end

-- Puts the crest on a hero that stands around 0.
function Crest.add(model: Model, body: BasePart, fighter: Fighters.Fighter)
	local isFox = model:GetAttribute("Beast") ~= nil
	local middle = if isFox then FOX_MIDDLE else MIDDLE
	-- Dark colours don't glow, so those get some light.
	local _, _, bright = fighter.AccentColor:ToHSV()
	local tools: Tools = {
		k = Kit.new(model, true),
		At = C(middle),
		Pivot = middle,
		Size = if isFox then FOX_SCALE else 1,
		Main = fighter.MainColor,
		Accent = if bright < 0.7 then fighter.AccentColor:Lerp(PALE, 0.4) else fighter.AccentColor,
	}
	local shape = SHAPES[fighter.Class]
	if shape then
		shape(tools)
	end
	addSparks(body, tools.Accent)
end

return Crest
