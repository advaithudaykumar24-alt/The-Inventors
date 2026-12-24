--!strict
-- The race gate on the plaza: a lacquered gate over a start line, with black and white flags, a drum and a
-- board. Town/init adds the prompt, and Server/Race runs the races.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiStyle = require(ReplicatedStorage.Shared.UiStyle)
local Brush = require(script.Parent.Parent.Decorations.Brush)
local Build = require(script.Parent.Parent.Decorations.Build)
local addSign = require(script.Parent.addSign)

local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local M = Enum.Material
local INK, PAPER = RGB(34, 31, 38), RGB(240, 236, 226)
local WIDTH, HEIGHT = 17, 15
local SQUARE = 1.25 -- studs, of the start line
local GLOW = RGB(255, 176, 74)

-- A flag of black and white squares that bends in the wind.
local function flag(t: Brush.Tool, side: number)
	local pole = C(side * (WIDTH / 2 + 3.4), 0, -1.5)
	t.Round(V(1.6, 0.6, 1.6), pole * C(0, 0.3, 0), Build.Stone, "Solid", M.Slate)
	t.Round(V(0.4, 13, 0.4), pole * C(0, 6.5, 0), Build.DarkWood, "Solid", M.Wood)
	t.Oval(V(0.9, 0.9, 0.9), pole * C(0, 13.2, 0), Build.Brass, nil, M.Metal)
	local cloth = pole * C(side * 0.2, 11.9, 0)
	for column = 1, 6 do
		local bend = math.sin(column * 0.95) * 0.34
		cloth *= A(0, side * bend * 0.55, 0)
		for row = 0, 3 do
			local color = if (column + row) % 2 == 0 then INK else PAPER
			t.Put(V(0.96, 0.92, 0.1), cloth * C(side * 0.46, -row * 0.9 - column * 0.07, 0), color, "Flat", M.Fabric)
		end
		cloth *= C(side * 0.92, 0, 0)
	end
end

-- place is on the ground, and players walk through it along Z. Returns the start line, which the prompt
-- goes on.
return function(parent: Instance, place: CFrame): BasePart
	local gate = Instance.new("Model")
	gate.Name = "RaceGate"
	local t = Brush.tool(gate, place, 1, Random.new(5), true)

	t.Round(V(26, 0.5, 26), V(0, 0.15, 0), Build.Stone, "Solid", M.Slate)
	t.Round(V(23.6, 0.3, 23.6), V(0, 0.32, 0), RGB(150, 140, 132), "Solid", M.Cobblestone)
	for column = 1, 12 do
		for row = 0, 2 do
			local color = if (column + row) % 2 == 0 then INK else PAPER
			t.Put(V(SQUARE, 0.12, SQUARE), V((column - 6.5) * SQUARE, 0.5, (row - 1) * SQUARE), color, "Flat", M.Marble)
		end
	end
	local line = t.Put(V(12 * SQUARE, 0.1, 3 * SQUARE), V(0, 0.46, 0), INK, "Flat", M.Marble)
	line.Name = "RaceStart"

	Build.torii(Brush.inside(t, C(0, 0.4, 0), 1), WIDTH, HEIGHT)
	-- The board hangs from the beam on two chains, and is written on from both sides.
	for _, side in { -1, 1 } do
		Brush.bar(t, V(side * 4.4, HEIGHT * 0.78 + 0.4, 0), V(side * 4.4, 10.4, 0), 0.22, Build.Brass, nil, M.Metal)
	end
	t.Put(V(11.4, 3.3, 0.5), V(0, 9, 0), Build.DarkWood, nil, M.Wood)
	for _, turn in { 0, math.pi } do
		addSign(t.Put(V(10.8, 2.7, 0.3), C(0, 9, 0) * A(0, turn, 0) * C(0, 0, -0.32), UiStyle.Colors.Red:Lerp(Color3.new(), 0.18)), "RACE GATE")
	end
	for _, side in { -1, 1 } do
		flag(t, side)
		Build.paperLantern(t, C(side * (WIDTH / 2 - 1.9), 9.6, 0), 1.35, GLOW)
		Build.stoneLantern(Brush.inside(t, C(side * 9.6, 0.3, 7.4), 0.8))
	end

	-- The start drum on its stand.
	local drum = C(-11.2, 0, -4.6) * A(0, -0.6, 0)
	for _, side in { -1, 1 } do
		Brush.bar(t, (drum * C(side * 1.7, 0.3, 1)).Position, (drum * C(side * 1.2, 3.4, -0.3)).Position, 0.35, Build.DarkWood, "Solid", M.Wood)
		Brush.bar(t, (drum * C(side * 1.7, 0.3, -1.2)).Position, (drum * C(side * 1.2, 3.4, 0.3)).Position, 0.35, Build.DarkWood, "Solid", M.Wood)
	end
	local barrel = drum * C(0, 4.4, 0) * A(math.rad(78), 0, 0)
	t.Round(V(3.9, 3, 3.9), barrel, Build.Red, "Solid", M.Wood)
	for _, y in { -1.5, 1.5 } do
		t.Round(V(4.1, 0.35, 4.1), barrel * C(0, y, 0), INK, nil, M.Wood)
		t.Round(V(3.7, 0.42, 3.7), barrel * C(0, y * 1.05, 0), PAPER, nil, M.Fabric)
	end

	-- Sparks along the line, so it can be seen from the plaza.
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(RGB(255, 236, 190), GLOW)
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.2, 0.35), NumberSequenceKeypoint.new(1, 0) })
	sparks.Lifetime = NumberRange.new(1.4, 2.4)
	sparks.Rate = 12
	sparks.Speed = NumberRange.new(1.5, 3)
	sparks.SpreadAngle = Vector2.new(10, 10)
	sparks.LightEmission, sparks.LightInfluence = 0.9, 0.1
	sparks.Parent = line

	gate.Parent = parent
	return line
end
