--!strict
-- The race portal beside the great portal: a round hole in a giant festival drum, with a throwing star of
-- blades around it. Players join a race by stepping into it, or with the prompt that Town/init adds.
-- Server/Race runs the races.
--
-- This is only what stands still. Client/RacePortal finds it by the tag RacePortal, fills the hole with a
-- storm and moves the rest by these names: Mouth, Blade, Lamp1 to Lamp8, Arrow1 to Arrow3 and Status.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UiStyle = require(ReplicatedStorage.Shared.UiStyle)
local Brush = require(script.Parent.Parent.Decorations.Brush)
local Build = require(script.Parent.Parent.Decorations.Build)
local addSign = require(script.Parent.addSign)

local V, C, A, RGB = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local M = Enum.Material

local INK, PAPER = RGB(34, 31, 38), RGB(240, 236, 226)
local LACQUER, DARK_LACQUER = RGB(150, 38, 34), RGB(84, 26, 30)
local STEEL, IRON = RGB(62, 58, 70), RGB(44, 40, 48)
local STONE, BRASS = RGB(74, 66, 74), RGB(158, 112, 46)
local HOLE = RGB(26, 6, 10)
local AMBER = RGB(255, 150, 46)

local FLOOR = 1.1 -- the top of the steps
local MIDDLE = FLOOR + 5.9 -- the middle of the hole
local INNER, OUTER = 6.6, 8.6 -- the ring round the hole. Its lowest part is under the floor, so players walk straight in.
local DEEP = 5.4 -- studs, of the drum behind the ring
local STONES, LAMPS, BLADES = 20, 8, 12
local SQUARE = 1.25 -- studs, of the start line

-- A flag of black and white squares that bends in the wind.
local function flag(t: Brush.Tool, side: number)
	local pole = C(side * 10.3, FLOOR, -3.2)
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

-- A hoop round the middle, this far back.
local function hoop(t: Brush.Tool, radius: number, z: number, thick: number, color: Color3, kind: string?)
	local pieces = 36
	local function at(index: number): Vector3
		local angle = index / pieces * 2 * PI
		return V(math.sin(angle) * radius, MIDDLE + math.cos(angle) * radius, z)
	end
	for index = 1, pieces do
		if at(index).Y > 0 then
			Brush.bar(t, at(index), at(index + 1.12), thick, color, kind or "Flat", if kind then nil else M.Metal)
		end
	end
end

-- place is on the ground, and players come from its front. Returns the middle of the hole, which faces them.
return function(parent: Instance, place: CFrame): BasePart
	local gate = Instance.new("Model")
	gate.Name = "RaceGate"
	gate.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- Client/RacePortal needs all of it at once
	local t = Brush.tool(gate, place, 1, Random.new(5), true)
	-- A place on the ring. angle 0 is the top, and it goes round like a clock for whoever stands in front.
	local function around(angle: number, radius: number, z: number): CFrame
		return C(0, MIDDLE, z) * A(0, 0, angle) * C(0, radius, 0)
	end

	-- The steps, with arrows and a start line that lead in.
	t.Round(V(26, 1.2, 26), V(0, -0.05, -1.5), Build.Stone, "Solid", M.Slate)
	t.Round(V(23, 0.6, 23), V(0, FLOOR - 0.3, -1.5), RGB(150, 140, 132), "Solid", M.Cobblestone)
	for column = 1, 10 do
		for row = 0, 1 do
			local color = if (column + row) % 2 == 0 then INK else PAPER
			t.Put(V(SQUARE, 0.12, SQUARE), V((column - 5.5) * SQUARE, FLOOR + 0.03, -2.2 - row * SQUARE), color, "Flat", M.Marble)
		end
	end
	for index = 1, 3 do
		for _, side in { -1, 1 } do
			local arrow = t.Put(V(2.5, 0.14, 0.75), C(side * 0.86, FLOOR + 0.04, -12.4 + index * 2.1) * A(0, side * 0.72, 0), AMBER, "Glow")
			arrow.Name = `Arrow{index}`
		end
	end

	-- The ring: two rows of stones, with light in the seams between them. Lamps run up one side of it and
	-- down the other, in the order in which they light up.
	hoop(t, 7.55, -0.5, 1.1, AMBER, "Glow")
	for index = 1, STONES do
		local angle = index / STONES * 2 * PI
		local rough = t.Random:NextNumber(-0.12, 0.12)
		t.Put(V(1.98, 1.05, 2.3 + rough), around(angle, INNER + 0.5, 0), Brush.vary(t, LACQUER), "Solid", M.Wood)
		t.Put(V(2.36, 1.15, 2.7 + rough), around(angle + PI / STONES, OUTER - 0.5, 0), Brush.vary(t, STONE), "Solid", M.Slate)
	end
	for index = 1, LAMPS do
		local angle = (index - (LAMPS + 1) / 2) * 2 * PI / STONES * 2
		local bezel = around(angle, 7.55, -1.4) * A(0, 0, PI / 4)
		t.Put(V(1.5, 1.5, 0.5), bezel, IRON, "Flat", M.Metal)
		t.Put(V(1.16, 1.16, 0.3), bezel * C(0, 0, -0.18), BRASS, "Flat", M.Metal)
		t.Put(V(0.84, 0.84, 0.3), bezel * C(0, 0, -0.26), AMBER, "Glow").Name = `Lamp{index}`
	end
	hoop(t, INNER - 0.02, -1.1, 0.42, BRASS)
	hoop(t, OUTER + 0.12, -1.05, 0.55, BRASS)

	-- The drum behind it, with a dark inside.
	for index = 1, STONES do
		local angle = (index + 0.5) / STONES * 2 * PI
		if MIDDLE + math.cos(angle) * OUTER > 0 then
			t.Put(V(2.55, 0.8, DEEP), around(angle, INNER + 0.75, 1.2 + DEEP / 2), Brush.vary(t, if index % 2 == 0 then LACQUER else DARK_LACQUER), "Solid", M.Wood)
		end
		t.Put(V(2.2, 0.1, DEEP), around(angle, INNER + 0.3, 1.2 + DEEP / 2), HOLE, "Flat", M.SmoothPlastic)
	end
	local back = C(0, MIDDLE, 1.2 + DEEP) * A(PI / 2, 0, 0)
	t.Round(V(INNER * 2 + 0.6, 0.2, INNER * 2 + 0.6), back * C(0, -0.4, 0), HOLE, "Flat", M.SmoothPlastic)
	t.Round(V(INNER * 2 + 1, 0.5, INNER * 2 + 1), back, PAPER, "Solid", M.Fabric)
	hoop(t, INNER + 1.1, 1.2 + DEEP, 0.7, BRASS)
	hoop(t, INNER + 1.2, 1.2 + DEEP / 2, 0.45, BRASS)
	for index = 1, 8 do -- the star on its skin: four long points and four short ones
		local long = if index % 2 == 0 then 4.8 else 2.6
		for _, side in { -1, 1 } do
			t.Wedge(V(0.12, 0.95, long), back * A(0, index * PI / 4, 0) * C(side * 0.475, 0.26, -long / 2) * A(0, 0, -side * PI / 2), INK, "Flat", M.Fabric)
		end
	end
	for _, side in { -1, 1 } do -- what keeps it from rolling away
		t.Put(V(1.6, 3.4, 4), C(side * 6.9, 1.5, 4.2) * A(0, 0, side * 0.5), Build.DarkWood, "Solid", M.Wood)
	end

	-- The blades stick out from behind the ring.
	for index = 1, BLADES do
		local blade = around(index / BLADES * 2 * PI, OUTER + 1.2, 1.5)
		local steel = t.Wedge(V(0.36, 3.6, 3.2), blade * A(0, PI / 2, 0), STEEL, "Flat", M.Metal)
		local edge = t.Wedge(V(0.2, 4, 3.6), blade * C(0, 0.1, 0) * A(0, PI / 2, 0), BRASS, "Flat", M.Metal)
		steel.Name, edge.Name = "Blade", "Blade"
	end

	-- The board, with a line below it that says who waits.
	local board = C(0, MIDDLE + OUTER + 2.35, -1.2)
	t.Put(V(11.4, 4.7, 0.6), board, Build.DarkWood, nil, M.Wood)
	for _, side in { -1, 1 } do
		Brush.bar(t, (board * V(-6, side * 2.4, 0)), (board * V(6, side * 2.4, 0)), 0.55, BRASS, nil, M.Metal)
		Brush.bar(t, (board * V(side * 5.6, -2.8, 0)), (board * V(side * 5.6, 2.9, 0)), 0.5, BRASS, nil, M.Metal)
		Brush.bar(t, (board * V(side * 4.2, -2.4, 0.4)), (around(side * 0.42, OUTER - 0.4, -0.6)).Position, 0.6, IRON, nil, M.Metal)
	end
	addSign(t.Put(V(10.6, 2.9, 0.3), board * C(0, 0.75, -0.25), UiStyle.Colors.Red:Lerp(Color3.new(), 0.18)), "RACE")
	local status = t.Put(V(10.6, 1.35, 0.3), board * C(0, -1.45, -0.25), INK)
	status.Name = "Status"
	addSign(status, "STEP IN TO RACE")

	for _, side in { -1, 1 } do
		flag(t, side)
		Build.stoneLantern(Brush.inside(t, C(side * 7.4, FLOOR, -9), 0.8))
	end

	-- Nobody can walk further in than the ring. The camera sees through it.
	local stop = t.Put(V(INNER * 2, INNER * 2, 0.4), V(0, MIDDLE, 1.5), HOLE, "Solid", M.SmoothPlastic)
	stop.Transparency = 1
	stop.CastShadow = false
	local mouth = t.Put(V(1, 1, 1), V(0, MIDDLE, 0), HOLE, "Flat", M.SmoothPlastic)
	mouth.Name = "Mouth"
	mouth.Transparency = 1
	gate.PrimaryPart = mouth

	gate:AddTag("RacePortal")
	gate.Parent = parent
	return mouth
end
