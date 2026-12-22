--!strict
-- The hooded figure that stands in for every hero until it is delivered. It must look exactly
-- the same for all of them, so nothing here may depend on the hero.

local Kit = require(script.Parent.Kit)
local Pieces = require(script.Parent.Pieces)

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local PI = math.pi

local CLOAK = rgb(74, 52, 128)
local DARK = rgb(44, 30, 82)
local VOID = rgb(14, 9, 28)
local GOLD = rgb(255, 205, 50)
local GLOW = rgb(205, 165, 255)

return function(k: Kit.Kit, body: () -> BasePart)
	-- A cloak that hides everything, wider towards the ground.
	k.Block(V(1.9, 1.8, 1.3), V(0, 0, 0), CLOAK)
	k.Block(V(2.2, 1.1, 1.55), V(0, -1.35, 0), CLOAK)
	k.Block(V(2.5, 1.1, 1.8), V(0, -2.4, 0), CLOAK)
	k.Block(V(2.56, 0.18, 1.86), V(0, -2.9, 0), GOLD, "Flat")
	k.Block(V(2.3, 0.35, 1.5), V(0, 0.85, 0), DARK, "Flat")
	for _, side in { -1, 1 } do
		k.Block(V(0.6, 1.9, 1), C(side * 1.12, -0.1, -0.05) * A(0, 0, side * 0.14), DARK, "Flat")
	end
	-- A deep hood with nothing inside but two eyes.
	k.Block(V(1.95, 1.9, 1.6), V(0, 1.8, 0.12), CLOAK)
	k.Block(V(1.5, 1.4, 0.1), V(0, 1.7, -0.72), VOID, "Flat")
	k.Block(V(2.1, 0.32, 0.5), V(0, 2.62, -0.62), DARK, "Flat")
	for _, side in { -1, 1 } do
		k.Block(V(0.3, 1.6, 0.5), V(side * 0.92, 1.75, -0.62), DARK, "Flat")
		k.Block(V(0.34, 0.2, 0.05), C(side * 0.34, 1.75, -0.79) * A(0, 0, side * 0.25), GLOW, "Neon")
	end
	k.Spike(C(0, 2.7, 0.35) * A(0.55, 0, 0), 1.1, 1.2, 0.9, CLOAK)
	-- A big question mark on the chest.
	Pieces.arc(k, C(0, 0.2, -0.74) * A(0, 0, 0.5), 0.36, 250, 9, 0.2, GOLD, "Neon")
	k.Block(V(0.2, 0.42, 0.12), V(0, -0.3, -0.74), GOLD, "Neon")
	k.Block(V(0.24, 0.24, 0.12), V(0, -0.72, -0.74), GOLD, "Neon")

	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "Secret"
	smoke.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	smoke.Color = ColorSequence.new(GLOW, GOLD)
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 0.5), NumberSequenceKeypoint.new(1, 0) })
	smoke.LightEmission = 0.8
	smoke.Lifetime = NumberRange.new(1, 1.6)
	smoke.Speed = NumberRange.new(1, 2)
	smoke.SpreadAngle = Vector2.new(180, 180)
	smoke.Rate = 6
	smoke.Parent = body()
end
