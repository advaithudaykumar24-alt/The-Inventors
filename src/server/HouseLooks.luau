--!strict
-- What the players' houses look like. MapBuilder builds the floor, the walls, the gate's beams and
-- the places for heroes, and this turns them into a home. Every size has its own theme: a cosy
-- cottage, a bamboo tea house, a blue manor by the sea, a moonlit blossom mansion and a golden
-- palace. The rooms stay as big as they were, and the middle stays open to the sky, so the camera
-- can always see the heroes. All of it is our own design, and a little worn.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Brush = require(script.Parent.Decorations.Brush)
local Build = require(script.Parent.Decorations.Build)
local WorldVfx = require(script.Parent.WorldVfx)

type Tool = Brush.Tool

local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local M = Enum.Material
local vary, bar = Brush.vary, Brush.bar

local WOOD, DARK_WOOD = rgb(150, 106, 72), rgb(88, 64, 52)
local STONE = rgb(136, 134, 142)
local MAT, MAT_EDGE = rgb(186, 184, 126), rgb(74, 92, 72)
local LEAF = rgb(92, 136, 66)
local PINK = rgb(244, 168, 190)
local PANE = rgb(255, 212, 140)
local MOONLIGHT = rgb(255, 228, 176) -- paper with the light behind it, not so bright that it glares
local GOLD = rgb(222, 170, 78)
local BESIDE = -3.2 -- the ground beside and behind the house is this much lower than the island
local CREAM = rgb(240, 228, 200)

-- A painting on the back wall. Everything is flat, and a higher layer lies in front. x goes from
-- -1 to 1 and y from 0 to 1. Sizes are in studs.
type Canvas = {
	Tool: Tool,
	Wide: number,
	Tall: number,
	Disc: (x: number, y: number, size: number, color: Color3, layer: number, squash: number?) -> (),
	Peak: (x: number, y: number, wide: number, tall: number, color: Color3, layer: number) -> (),
	Line: (x1: number, y1: number, x2: number, y2: number, thick: number, color: Color3, layer: number) -> (),
	Cloud: (x: number, y: number, size: number, color: Color3, layer: number) -> (),
	Bird: (x: number, y: number, size: number, color: Color3, layer: number) -> (),
}

type Theme = {
	Roof: Color3,
	Paint: Color3, -- trim, noren and cushions
	Paint2: Color3,
	Upper: Color3, -- walls of the upper floors
	Sky: Color3, -- behind the painting
	Paintwork: (c: Canvas) -> (),
	Floors: { { number } }, -- upper floors: share of the width, and height
	Extras: (t: Tool, s: Tool, wide: number, deep: number, height: number) -> (), -- s draws solid things
}

-- Things that several houses share ----------------------------------------------------------

-- The houses' own crest: a flower with five petals. at faces -Z.
local function crest(t: Tool, at: CFrame, size: number, petal: Color3, heart: Color3)
	for index = 0, 4 do
		t.Oval(V(0.42, 0.52, 0.1) * size, at * A(0, 0, index * PI * 0.4) * C(0, size * 0.27, 0), petal, "Flat", M.SmoothPlastic)
	end
	t.Oval(V(0.26, 0.26, 0.16) * size, at, heart, "Flat", M.SmoothPlastic)
end

local function pot(t: Tool, at: CFrame, size: number, color: Color3)
	t.Oval(V(1.7, 1.5, 1.7) * size, at * C(0, 0.75 * size, 0), color, nil, M.Concrete)
	t.Round(V(1.5, 0.35, 1.5) * size, at * C(0, 1.4 * size, 0), color:Lerp(BLACK, 0.15), nil, M.Concrete)
end

local function flowerPot(t: Tool, at: CFrame, size: number, color: Color3, flower: Color3)
	pot(t, at, size, color)
	t.Leaf(V(2, 1.5, 2) * size, at * C(0, 2 * size, 0), vary(t, LEAF))
	for index = 0, 4 do
		t.Oval(V(0.5, 0.45, 0.5) * size, at * A(0, index * 1.26, 0) * C(0.62 * size, (2.3 + index % 2 * 0.35) * size, 0), vary(t, flower), "Flat", M.Fabric)
	end
end

-- A tiny old tree on a stand.
local function bonsai(t: Tool, at: CFrame, leaf: Color3)
	t.Put(V(2.6, 0.3, 1.8), at * C(0, 1.9, 0), DARK_WOOD, nil, M.Wood)
	for _, x in { -1, 1 } do
		t.Put(V(0.3, 1.8, 1.5), at * C(x, 0.9, 0), DARK_WOOD, nil, M.Wood)
	end
	t.Put(V(2, 0.6, 1.3), at * C(0, 2.35, 0), rgb(70, 104, 128), nil, M.SmoothPlastic)
	bar(t, (at * C(0, 2.6, 0)).Position, (at * C(0.35, 3.6, 0)).Position, 0.36, DARK_WOOD, nil, M.Wood)
	bar(t, (at * C(0.35, 3.6, 0)).Position, (at * C(-0.3, 4.4, 0)).Position, 0.28, DARK_WOOD, nil, M.Wood)
	for _, tuft in { V(-0.6, 4.6, 0), V(0.9, 4, 0.1), V(0.1, 5.1, 0) } do
		t.Leaf(V(1.7, 0.9, 1.4), at * C(tuft), vary(t, leaf))
	end
end

-- A chubby stone cat that waves for good luck. It looks along -Z.
local function luckyCat(t: Tool, at: CFrame, paint: Color3, wave: number)
	local stone = rgb(214, 206, 192)
	t.Round(V(3.2, 0.9, 3.2), at * C(0, 0.45, 0), STONE, "Solid", M.Slate)
	t.Oval(V(2.6, 3, 2.4), at * C(0, 2.1, 0), stone, "Solid", M.Slate)
	t.Oval(V(2.5, 2.1, 2.1), at * C(0, 4.1, -0.1), stone, "Solid", M.Slate)
	for side = -1, 1, 2 do
		t.Model("Cone", V(0.9, 1, 0.7), at * C(side * 0.75, 5.1, 0) * A(0, 0, side * -0.25), stone, nil, M.Slate)
		t.Oval(V(0.32, 0.12, 0.2), at * C(side * 0.5, 4.3, -1.1), rgb(60, 52, 56), "Flat", M.SmoothPlastic)
		t.Oval(V(0.4, 0.26, 0.2), at * C(side * 0.78, 3.95, -1), rgb(224, 140, 126), "Flat", M.SmoothPlastic)
		t.Oval(V(0.9, 0.7, 1.1), at * C(side * 0.75, 1.1, -0.95), stone, nil, M.Slate)
	end
	t.Oval(V(0.3, 0.2, 0.2), at * C(0, 4.05, -1.18), rgb(206, 116, 110), "Flat", M.SmoothPlastic)
	t.Oval(V(0.8, 1.9, 0.8), at * C(wave * 1.3, 3.6, -0.5) * A(0.2, 0, wave * -0.25), stone, nil, M.Slate)
	t.Round(V(2, 0.32, 1.9), at * C(0, 3.15, -0.05), paint, "Flat", M.Fabric)
	t.Oval(V(0.6, 0.6, 0.6), at * C(0, 2.95, -1.05), GOLD, nil, M.Metal)
	Brush.moss(t, at * C(0.4, 0.8, -1.5), 1.6)
end

-- A painted scroll with a wooden rod at both ends. at is its middle, and it faces -Z.
local function scroll(t: Tool, at: CFrame, tall: number, paint: Color3, draw: (at: CFrame) -> ())
	t.Put(V(2.3, tall, 0.12), at, paint, "Flat", M.Fabric)
	t.Put(V(1.8, tall - 1.2, 0.16), at, CREAM, "Flat", M.Fabric)
	for _, y in { -tall / 2, tall / 2 } do
		t.Round(V(0.3, 2.8, 0.3), at * C(0, y, 0) * A(0, 0, PI / 2), DARK_WOOD, nil, M.Wood)
	end
	draw(at * C(0, 0, -0.12))
end

local function shelf(t: Tool, at: CFrame, paint: Color3)
	for board = 0, 1 do
		local y = board * 1.9
		t.Put(V(3.8, 0.24, 1), at * C(0, y, -0.4), DARK_WOOD, nil, M.Wood)
		for thing = -1, 1 do
			local place = at * C(thing * 1.15, y + 0.12, -0.45)
			if (thing + board) % 3 == 0 then -- rolled up scrolls
				for roll = 0, 2 do
					t.Round(V(0.36, 1, 0.36), place * C((roll % 2 - 0.5) * 0.4, 0.18 + math.floor(roll / 2) * 0.32, 0) * A(PI / 2, 0, 0), if roll == 1 then paint else CREAM, "Flat", M.Fabric)
				end
			elseif (thing + board) % 3 == 1 then
				t.Oval(V(0.8, 1, 0.8), place * C(0, 0.5, 0), vary(t, rgb(70, 120, 128)), nil, M.SmoothPlastic)
				t.Round(V(0.36, 0.4, 0.36), place * C(0, 1.05, 0), rgb(70, 120, 128), "Flat", M.SmoothPlastic)
			else
				for book = 0, 2 do
					t.Put(V(0.9, 0.22, 0.7), place * C(0, 0.12 + book * 0.23, 0) * A(0, book * 0.2, 0), vary(t, if book == 1 then CREAM else paint), "Flat", M.Fabric)
				end
			end
		end
	end
end

-- A round window with a lattice and warm light behind it.
local function moonWindow(t: Tool, at: CFrame, size: number)
	t.Round(V(size + 0.9, 0.7, size + 0.9), at * A(PI / 2, 0, 0), DARK_WOOD, nil, M.Wood)
	t.Round(V(size, 0.84, size), at * A(PI / 2, 0, 0), MOONLIGHT, "Flat", M.SmoothPlastic)
	for line = -1, 1 do
		local long = size * math.sqrt(1 - (line * 0.5) ^ 2)
		t.Put(V(0.14, long, 0.94), at * C(line * size * 0.25, 0, 0), DARK_WOOD, "Flat", M.Wood)
		t.Put(V(long, 0.14, 0.94), at * C(0, line * size * 0.25, 0), DARK_WOOD, "Flat", M.Wood)
	end
end

-- A sliding door of paper, from the middle of its foot.
local function paperDoor(t: Tool, at: CFrame, wide: number, tall: number)
	t.Put(V(wide, tall, 0.4), at * C(0, tall / 2, 0), CREAM, "Solid", M.Fabric)
	for _, x in { -wide / 2 + 0.15, wide / 2 - 0.15 } do
		t.Put(V(0.32, tall, 0.62), at * C(x, tall / 2, 0), DARK_WOOD, nil, M.Wood)
	end
	t.Put(V(wide, 2.4, 0.56), at * C(0, 1.2, 0), vary(t, WOOD), nil, M.WoodPlanks)
	for line = 1, 4 do
		t.Put(V(wide, 0.16, 0.54), at * C(0, 2.4 + line * (tall - 2.4) / 4 - 0.1, 0), DARK_WOOD, "Flat", M.Wood)
	end
	t.Put(V(0.16, tall - 2.4, 0.54), at * C(0, 1.2 + tall / 2, 0), DARK_WOOD, "Flat", M.Wood)
end

-- The parts of every house ------------------------------------------------------------------

-- One wall, seen from inside and outside. at is the middle of its foot, facing inwards.
local function wall(t: Tool, at: CFrame, length: number, height: number, roof: Color3)
	local posts = math.max(2, math.round(length / 6.5))
	for index = 0, posts do
		t.Put(V(0.62, height, 1.5), at * C((index / posts - 0.5) * (length - 0.7), height / 2, 0), vary(t, DARK_WOOD), nil, M.Wood)
	end
	t.Put(V(length, 0.5, 1.36), at * C(0, height - 0.3, 0), vary(t, DARK_WOOD), nil, M.Wood)
	-- Planks along the foot, with a rail on top.
	t.Put(V(length, 3, 1.24), at * C(0, 1.5, 0), vary(t, WOOD), nil, M.WoodPlanks)
	t.Put(V(length, 0.4, 1.6), at * C(0, 3.1, 0), vary(t, DARK_WOOD), nil, M.Wood)
	for _, side in { 0, PI } do -- a small tiled roof on top
		t.Wedge(V(length + 0.8, 1, 1.5), at * C(0, height + 0.5, 0) * A(0, side, 0) * C(0, 0, -0.75), roof, nil, M.ClayRoofTiles)
	end
	t.Round(V(0.6, length + 1, 0.6), at * C(0, height + 1.05, 0) * A(0, 0, PI / 2), roof:Lerp(BLACK, 0.25), nil, M.Slate)
	Brush.crack(t, at * C(t.Random:NextNumber(-0.4, 0.4) * length, height * 0.7, -0.53), 2.2)
end

local function painting(t: Tool, s: Tool, wide: number, deep: number, height: number, theme: Theme)
	local across, low = wide * 0.86, 3.2
	local tall = height - 0.6 - low
	local base = C(0, low, deep - 1.42)
	local function at(x: number, y: number, layer: number): CFrame
		return base * C(-x * across / 2, y * tall, -layer * 0.032)
	end
	-- Solid, like its frame, or the camera would slip in behind it.
	s.Put(V(across, tall, 0.3), base * C(0, tall / 2, 0.12), theme.Sky, "Solid", M.Fabric)
	local canvas: Canvas = {
		Tool = t,
		Wide = across,
		Tall = tall,
		Disc = function(x: number, y: number, size: number, color: Color3, layer: number, squash: number?)
			t.Oval(V(size, size * (squash or 1), 0.1), at(x, y, layer), color, "Flat", M.SmoothPlastic)
		end,
		Peak = function(x: number, y: number, broad: number, high: number, color: Color3, layer: number)
			for _, side in { -1, 1 } do
				t.Wedge(V(0.1, high, broad / 2), at(x, y, layer) * C(side * broad / 4, high / 2, 0) * A(0, side * -PI / 2, 0), color, "Flat", M.SmoothPlastic)
			end
		end,
		Line = function(x1: number, y1: number, x2: number, y2: number, thick: number, color: Color3, layer: number)
			bar(t, at(x1, y1, layer).Position, at(x2, y2, layer).Position, thick, color, "Flat", M.SmoothPlastic)
		end,
		Cloud = function(x: number, y: number, size: number, color: Color3, layer: number)
			for index, puff in { V(-0.42, 0, 0.5), V(0.05, 0.12, 0.75), V(0.45, 0, 0.48) } do
				t.Oval(V(puff.Z * size, puff.Z * size * 0.5, 0.1), at(x, y, layer) * C(puff.X * size, puff.Y * size, index * -0.004), color, "Flat", M.SmoothPlastic)
			end
			t.Oval(V(size * 1.35, size * 0.2, 0.1), at(x, y, layer) * C(0, -size * 0.1, -0.02), color, "Flat", M.SmoothPlastic)
		end,
		Bird = function(x: number, y: number, size: number, color: Color3, layer: number)
			for _, side in { -1, 1 } do
				t.Oval(V(size, size * 0.2, 0.08), at(x, y, layer) * C(side * size * 0.4, size * 0.14, 0) * A(0, 0, side * 0.45), color, "Flat", M.SmoothPlastic)
			end
		end,
	}
	theme.Paintwork(canvas)
	-- Its frame. The lower beam covers the foot of the hills.
	s.Put(V(across + 1, 3.4, 0.7), C(0, 1.6, deep - 1.5), vary(t, WOOD), nil, M.WoodPlanks)
	for _, y in { low, height - 0.5 } do
		t.Put(V(across + 1.2, 0.5, 0.9), C(0, y, deep - 1.6), DARK_WOOD, nil, M.Wood)
	end
	for _, side in { -1, 1 } do
		s.Put(V(0.6, tall + 0.6, 0.9), C(side * (across / 2 + 0.3), low + tall / 2, deep - 1.6), DARK_WOOD, nil, M.Wood)
		for _, y in { low, height - 0.5 } do
			t.Oval(V(1, 1, 0.5), C(side * (across / 2 + 0.3), y, deep - 2.05), GOLD, "Flat", M.Metal)
		end
	end
end

local function gate(t: Tool, s: Tool, wide: number, size: number, theme: Theme)
	local isGrand = size >= 3 -- those have a second beam
	local roofY = if isGrand then 16.5 else 15
	for _, side in { -1, 1 } do
		local post = C(side * (wide / 2 - 0.5), 0, 0.5)
		t.Round(V(2, 0.8, 2), post * C(0, 0.4, 0), STONE, nil, M.Slate)
		t.Round(V(1.12, 1.3, 1.12), post * C(0, 1.4, 0), DARK_WOOD, nil, M.Wood)
		t.Round(V(1.03, 0.9, 1.03), post * C(0, 2.6, 0), WOOD, "Flat", M.Wood) -- worn to bare wood
		for _, y in { 9.6, 11.4 } do
			t.Round(V(1.34, 0.35, 1.34), post * C(0, y, 0), Build.Brass, nil, M.Metal)
		end
		-- A paper door beside each post. The way in between them stays wide.
		paperDoor(s, C(side * (wide / 2 - 2.6), 0, 0.6), 3.1, 11.7)
		-- A big lantern in front.
		local lamp = Build.paperLantern(t, C(side * (wide / 2 - 1.6), roofY - 0.7, -2.3), 1.35, theme.Paint:Lerp(Build.Paper, 0.85))
		Brush.light(lamp[2], 14)
		WorldVfx.swing(lamp, lamp[1].Position, 0.06, side)
	end
	-- Brackets that carry the roof.
	local count = math.round(wide / 3.4)
	for index = 0, count do
		local x = (index / count - 0.5) * (wide - 1)
		t.Put(V(0.7, 0.7, 3.6), V(x, roofY - 0.5, 0.3), vary(t, theme.Paint2), nil, M.Wood)
		t.Put(V(0.9, 0.4, 0.4), V(x, roofY - 0.5, -1.6), GOLD, "Flat", M.Metal)
	end
	Build.templeRoof(t, roofY, wide + 6, 7.4, vary(t, theme.Roof))

	-- A short split curtain with the crest, high enough to see every hero under it.
	local open = wide - 8.6
	local strips = math.max(4, math.round(open / 3.2))
	for strip = 1, strips do
		local x = ((strip - 0.5) / strips - 0.5) * open
		local at = C(x, 10.9, 0.2) * A(t.Random:NextNumber(-0.05, 0.05), 0, 0)
		t.Put(V(open / strips - 0.14, 2.1, 0.14), at, vary(t, if strip % 2 == 0 then theme.Paint else theme.Paint:Lerp(BLACK, 0.12)), "Flat", M.Fabric)
		if strip % 2 == 1 or strips < 6 then
			crest(t, at * C(0, 0, -0.1), 1.5, CREAM, CREAM)
		end
	end
end

-- A gable that bends like a wave, over the middle of a grand gate.
local function waveGable(t: Tool, y: number, wide: number, theme: Theme)
	local function heightAt(share: number): number
		return y + 4.2 * (math.cos(share * PI) + 1) / 2 + math.abs(share) ^ 4 * 0.9
	end
	local pieces = 14
	for index = 1, pieces do
		local from, to = (index - 1) / pieces * 2 - 1, index / pieces * 2 - 1
		local a, b = V(from * wide / 2, heightAt(from), 0), V(to * wide / 2, heightAt(to), 0)
		local tilt = math.atan2(b.Y - a.Y, b.X - a.X)
		local long = (b - a).Magnitude + 0.25
		local at = C((a + b) / 2 + V(0, 0, -2.4)) * A(0, 0, tilt)
		t.Put(V(long, 0.6, 5), at, vary(t, theme.Roof), nil, M.ClayRoofTiles)
		t.Put(V(long, 0.7, 0.4), at * C(0, -0.35, -2.5), GOLD, nil, M.Metal)
		local mid = (from + to) / 2
		t.Put(V(wide / pieces + 0.02, heightAt(mid) - y + 0.3, 0.5), V(mid * wide / 2, (heightAt(mid) + y) / 2 - 0.2, -3.9), theme.Paint, nil, M.Wood)
	end
	t.Round(V(3.7, 0.5, 3.7), C(0, y + 1.6, -4.2) * A(PI / 2, 0, 0), GOLD, nil, M.Metal)
	t.Round(V(3.2, 0.6, 3.2), C(0, y + 1.6, -4.2) * A(PI / 2, 0, 0), CREAM, "Flat", M.SmoothPlastic)
	crest(t, C(0, y + 1.6, -4.56), 2.7, theme.Paint, GOLD)
end

-- The roof over the heroes, and the floors above it.
local function upperFloors(t: Tool, s: Tool, wide: number, deep: number, height: number, theme: Theme)
	local z = deep - 5
	-- Solid, so the camera stays below it when a player stands with the heroes and looks out.
	s.Put(V(wide - 1, 0.5, 11), V(0, height + 1.2, z), WOOD, "Solid", M.WoodPlanks)
	bar(t, V(-wide / 2, height + 0.7, z - 5.4), V(wide / 2, height + 0.7, z - 5.4), 0.9, DARK_WOOD, nil, M.Wood)
	local y = height + 1.6
	Build.templeRoof(Brush.inside(t, C(0, 0, z), 1), y, wide + 5, 14, vary(t, theme.Roof), true)
	local depth = 8.6
	for index, floor in theme.Floors do
		local across, high = wide * floor[1], floor[2]
		local at = C(0, y + 1.4, z)
		Build.storey(t, at, across, high, depth, vary(t, theme.Upper), DARK_WOOD)
		local top = high - 2.7
		if index == #theme.Floors then
			moonWindow(t, at * C(0, top, -depth / 2 - 0.1), math.min(3.4, across * 0.4))
		end
		local windows = math.floor((across - (if index == #theme.Floors then 6 else 0)) / 4.6)
		for window = 1, windows do
			local x = ((window - 0.5) / windows - 0.5) * (across - 1)
			if index == #theme.Floors then
				x += (if x > 0 then 1 else -1) * 1.6
			end
			if math.abs(x) < across / 2 - 1.2 then
				Build.window(t, at * C(x, top, -depth / 2 - 0.05), 2.1, 2.7, PANE, (window + index) % 3 ~= 0)
			end
		end
		for _, side in { -1, 1 } do
			Build.window(t, at * C(side * across / 2, top, 0) * A(0, side * -PI / 2, 0), 2.4, 2.6, PANE)
		end
		for window = -1, 1, 2 do -- and at the back
			Build.window(t, at * C(window * across * 0.24, top, depth / 2) * A(0, PI, 0), 2.1, 2.6, PANE, window > 0)
		end
		-- A balcony with a painted rail.
		local deck = at * C(0, top - 2.3, -depth / 2 - 0.8)
		t.Put(V(across + 1, 0.35, 1.8), deck, vary(t, WOOD), nil, M.WoodPlanks)
		bar(t, (deck * C(-across / 2 - 0.4, 1.3, -0.7)).Position, (deck * C(across / 2 + 0.4, 1.3, -0.7)).Position, 0.3, theme.Paint, nil, M.Wood)
		for post = 0, math.round(across / 2.4) do
			local x = (post / math.round(across / 2.4) - 0.5) * (across + 0.6)
			t.Round(V(0.26, 1.4, 0.26), deck * C(x, 0.7, -0.7), vary(t, theme.Paint), nil, M.Wood)
		end
		y += 1.4 + high
		local ridge = Build.templeRoof(Brush.inside(t, C(0, 0, z), 1), y, across + 5.4, depth + 5, vary(t, theme.Roof))
		depth -= 1.4
		if index == #theme.Floors then
			-- A finial of brass.
			t.Round(V(0.4, 3, 0.4), V(0, ridge + 1.4, z), GOLD, nil, M.Metal)
			for ring, across2 in { 1.5, 1.1, 0.7 } do
				t.Oval(V(across2, 0.6, across2), V(0, ridge + 0.4 + ring * 0.7, z), GOLD, nil, M.Metal)
			end
		end
	end
end

local function insideRoom(t: Tool, s: Tool, wide: number, deep: number, height: number, theme: Theme, places: { CFrame }, rows: number)
	local free = deep - 8.6 - (rows - 1) * 7 -- where the heroes begin
	-- Straw mats, with a runner up the middle.
	local columns, lines = math.max(4, math.round((wide - 3) / 6)), math.max(2, math.round((free - 1.6) / 4))
	local matWide, matDeep = (wide - 3) / columns, (free - 1.6) / lines
	for column = 1, columns do
		for line = 1, lines do
			local at = V((column - 0.5) * matWide - (wide - 3) / 2, 0.03, 1.5 + (line - 0.5) * matDeep)
			t.Put(V(matWide - 0.12, 0.06, matDeep - 0.12), at, MAT_EDGE, "Flat", M.Fabric)
			t.Put(V(matWide - 0.12, 0.07, matDeep - 0.7), at + V(0, 0.01, 0), vary(t, MAT), "Flat", M.Fabric)
		end
	end
	t.Put(V(5.4, 0.08, free), V(0, 0.06, free / 2 + 0.6), GOLD, "Flat", M.Fabric)
	t.Put(V(4.8, 0.09, free), V(0, 0.07, free / 2 + 0.6), theme.Paint, "Flat", M.Fabric)
	for index = 1, math.floor(free / 4) do
		crest(t, C(0, 0.12, index * 4 - 0.6) * A(PI / 2, 0, 0), 2.2, theme.Paint:Lerp(WHITE, 0.4), GOLD)
	end
	-- A brass plate under every hero.
	for _, place in places do
		local at = V(place.X, place.Y - 0.5, place.Z)
		t.Round(V(4.1, 0.34, 4.1), at + V(0, 0.17, 0), theme.Paint2, nil, M.Wood)
		t.Round(V(3.8, 0.5, 3.8), at + V(0, 0.25, 0), GOLD, nil, M.Metal)
	end

	for _, side in { -1, 1 } do
		-- On the side walls. at(z) is a place on the wall, facing into the room.
		local function at(z: number, y: number): CFrame
			return C(side * (wide / 2 - 1.15), y, z) * A(0, side * PI / 2, 0)
		end
		moonWindow(t, at(free * 0.36 + 0.4, 6.9), 4)
		scroll(t, at(free * 0.36 + 4.6, 6.8), 5.6, theme.Paint, function(place)
			if side > 0 then
				crest(t, place * C(0, 1, 0), 1.5, theme.Paint, GOLD)
				for ripple = 0, 2 do
					t.Oval(V(1.6 - ripple * 0.3, 0.16, 0.08), place * C((ripple % 2 - 0.5) * 0.2, -0.7 - ripple * 0.42, 0), theme.Paint2, "Flat", M.SmoothPlastic)
				end
			else
				bar(t, (place * C(-0.4, -1.8, 0)).Position, (place * C(0.3, 1.4, 0)).Position, 0.14, DARK_WOOD, "Flat", M.Wood)
				for bloom = 0, 3 do
					t.Oval(V(0.55, 0.5, 0.1), place * C(math.sin(bloom * 2) * 0.45, bloom * 0.8 - 1.1, -0.02), PINK, "Flat", M.SmoothPlastic)
				end
			end
		end)
		if free > 14 then
			shelf(t, at(free * 0.36 + 8.6, 5.2), theme.Paint)
		end
		-- A little tree in the corner by the door.
		bonsai(s, C(side * (wide / 2 - 2.6), 0, 2.6), if side > 0 then LEAF else PINK)
		Brush.ivy(t, C(side * (wide / 2 + 0.1), height + 0.6, deep * 0.6) * A(0, side * -PI / 2, 0), 4, height * 0.8)
		Brush.moss(t, C(side * (wide / 2 + 0.1), 0.3, deep * 0.35) * A(0, side * -PI / 2, 0), deep * 0.4)
		-- Outside: round windows.
		for _, z in { deep * 0.3, deep * 0.72 } do
			moonWindow(t, C(side * (wide / 2 + 0.12), 6.9, z) * A(0, side * -PI / 2, 0), 3.2)
		end
	end
	-- Lanterns on a rope across the open middle.
	local lamps = math.max(3, math.round(wide / 8))
	local rope = Build.hang(V(-wide / 2 + 1, height + 0.6, free * 0.55), V(wide / 2 - 1, height + 0.6, free * 0.55), 1.1, lamps + 1)
	for index = 1, #rope - 1 do
		bar(t, rope[index], rope[index + 1], 0.12, DARK_WOOD, "Flat", M.Fabric)
		if index > 1 then
			local lamp = Build.paperLantern(t, C(rope[index]), 0.62, if index % 2 == 0 then Build.Paper else theme.Paint:Lerp(Build.Paper, 0.8))
			if index == math.ceil(#rope / 2) then
				Brush.light(lamp[2], 24, 0.8)
			end
		end
	end
end

-- The five themes ---------------------------------------------------------------------------

local function hills(c: Canvas, color: Color3, layer: number)
	for index = -3, 3 do
		c.Disc(index * 0.3, 0, c.Wide * 0.24, color:Lerp(BLACK, index % 2 * 0.08), layer + index % 2, 0.42)
	end
end

local THEMES: { Theme } = {
	{ -- A cosy cottage: a sunrise over green hills.
		Roof = rgb(190, 96, 64),
		Paint = rgb(178, 58, 44),
		Paint2 = rgb(150, 106, 72),
		Upper = rgb(232, 214, 176),
		Sky = rgb(252, 214, 150),
		Floors = { { 0.42, 10 } },
		Paintwork = function(c)
			c.Disc(0, 0.5, 4.6, rgb(255, 236, 190), 1)
			c.Disc(0, 0.5, 3.6, rgb(236, 104, 72), 2)
			c.Peak(-0.55, 0, 8, 3.6, rgb(226, 156, 122), 1)
			c.Peak(0.6, 0, 9, 3, rgb(226, 156, 122), 1)
			hills(c, rgb(122, 164, 92), 3)
			c.Cloud(-0.62, 0.78, 2.8, WHITE, 3)
			c.Cloud(0.62, 0.66, 3.2, WHITE, 3)
			c.Bird(0.3, 0.84, 0.8, DARK_WOOD, 4)
			c.Bird(0.42, 0.92, 0.6, DARK_WOOD, 4)
		end,
		Extras = function(t, s, wide, deep, height)
			-- Firewood, a barrel and flowers by the door, and smoke from the kitchen.
			for index = 0, 5 do
				local row = if index < 3 then 0 else (if index < 5 then 1 else 2)
				local x = wide / 2 + 1.6 + (index - ({ 0, 3, 5 })[row + 1]) * 0.9 + row * 0.45
				s.Round(V(0.88, 2.4, 0.88), C(x, 0.44 + row * 0.76, -0.6) * A(PI / 2, 0, 0), vary(t, WOOD), nil, M.Wood)
			end
			Build.barrel(s, C(-wide / 2 - 1.8, 0, -0.8), 1.1)
			flowerPot(s, C(-wide / 2 - 0.4, 0, -2.4), 0.9, rgb(190, 104, 74), rgb(250, 206, 90))
			flowerPot(s, C(wide / 2 + 0.2, 0, -2.6), 0.9, rgb(190, 104, 74), PINK)
			local chimney = t.Round(V(1.6, 6, 1.6), V(wide * 0.36, height + 5.4, deep - 4), rgb(158, 100, 82), nil, M.Brick)
			t.Round(V(2.1, 0.5, 2.1), V(wide * 0.36, height + 8.4, deep - 4), rgb(120, 82, 72), nil, M.Brick)
			WorldVfx.emit(chimney, { Texture = WorldVfx.Smoke, Color = WHITE, Size = 1, Grow = 3, Rate = 1.5, Life = 5, Speed = 2.4, Spread = 8, Pull = V(0.5, 0, 0), Fade = 0.55 })
		end,
	},
	{ -- A tea house: bamboo under a pale moon.
		Roof = rgb(78, 128, 98),
		Paint = rgb(74, 118, 84),
		Paint2 = rgb(196, 164, 104),
		Upper = rgb(222, 226, 196),
		Sky = rgb(206, 226, 190),
		Floors = { { 0.36, 11 } },
		Paintwork = function(c)
			c.Disc(0.1, 0.6, 4.6, rgb(250, 246, 220), 1)
			hills(c, rgb(140, 182, 128), 2)
			for index = -7, 7 do
				if index % 5 ~= 0 then
					local x = index * 0.13
					local green = if index % 2 == 0 then rgb(76, 134, 80) else rgb(112, 164, 92)
					c.Line(x, 0, x + 0.012, 0.98, 0.42, green, 4 + index % 2)
					for joint = 1, 4 do
						c.Line(x - 0.009, joint * 0.22, x + 0.014, joint * 0.22, 0.13, green:Lerp(WHITE, 0.35), 6)
					end
					c.Disc(x + 0.045, 0.55 + index % 3 * 0.14, 1.5, green:Lerp(BLACK, 0.1), 6, 0.3)
					c.Disc(x - 0.05, 0.7 + index % 2 * 0.12, 1.3, green, 6, 0.3)
				end
			end
			c.Bird(-0.05, 0.8, 0.9, WHITE, 5)
		end,
		Extras = function(t, s, wide, _, _)
			-- Clumps of bamboo at both sides, a water basin, and a tea table inside.
			for _, side in { -1, 1 } do
				for stem = 0, 4 do
					local at = C(side * (wide / 2 + 1.7 + stem % 2 * 1.1), BESIDE, 1.8 + stem * 1.3) * A(t.Random:NextNumber(-0.05, 0.05), 0, t.Random:NextNumber(-0.06, 0.06))
					local tall = 14 + stem % 3 * 2.4
					s.Round(V(0.6, tall, 0.6), at * C(0, tall / 2, 0), vary(t, rgb(120, 162, 82)), nil, M.SmoothPlastic)
					for joint = 1, 4 do
						t.Round(V(0.72, 0.16, 0.72), at * C(0, tall * joint / 5, 0), rgb(168, 194, 120), "Flat", M.SmoothPlastic)
					end
					t.Leaf(V(3, 1.6, 2.6), at * C(0, tall, 0), vary(t, LEAF))
					t.Leaf(V(2.4, 1.2, 2), at * C(0, tall * 0.72, 0.5), vary(t, LEAF))
				end
			end
			s.Round(V(2.4, 1.5, 2.4), V(-wide / 2 - 1.6, 0.75, -2.6), STONE, "Solid", M.Slate)
			t.Round(V(1.8, 0.1, 1.8), V(-wide / 2 - 1.6, 1.5, -2.6), Build.Water, "Flat", M.Glass)
			flowerPot(s, C(wide / 2 + 0.6, 0, -2.6), 1, rgb(92, 128, 124), WHITE)
			local tea = V(-wide * 0.27, 0, 6.2)
			s.Put(V(4, 0.3, 2.6), tea + V(0, 1.3, 0), DARK_WOOD, "Solid", M.Wood)
			s.Put(V(3.2, 1.2, 1.8), tea + V(0, 0.6, 0), DARK_WOOD:Lerp(BLACK, 0.2), nil, M.Wood)
			t.Oval(V(0.9, 0.8, 0.9), tea + V(0, 1.85, 0), rgb(96, 140, 120), nil, M.SmoothPlastic)
			for _, x in { -1.2, 1.2 } do
				t.Round(V(0.4, 0.36, 0.4), tea + V(x, 1.63, 0.2), CREAM, "Flat", M.SmoothPlastic)
				t.Oval(V(1.9, 0.5, 1.9), tea + V(x * 2.6, 0.25, 0), vary(t, rgb(74, 118, 84)), "Flat", M.Fabric)
			end
		end,
	},
	{ -- A manor by the sea: a snowy mountain and great waves.
		Roof = rgb(62, 102, 156),
		Paint = rgb(62, 94, 144),
		Paint2 = rgb(204, 214, 220),
		Upper = rgb(226, 230, 232),
		Sky = rgb(250, 224, 196),
		Floors = { { 0.5, 12.5 } },
		Paintwork = function(c)
			c.Disc(-0.6, 0.7, 2.8, rgb(232, 108, 84), 1)
			c.Peak(0.05, 0.05, 17, 6.4, rgb(104, 140, 186), 2)
			c.Peak(0.05, 0.05 + 6.4 * 0.62 / c.Tall, 17 * 0.38, 6.4 * 0.38, WHITE, 3)
			c.Cloud(0.62, 0.74, 4, WHITE, 3)
			c.Cloud(-0.26, 0.5, 3, WHITE, 4)
			for row = 0, 2 do -- waves with foam on their crests
				for index = -4, 4 do
					local x = index * 0.23 + row % 2 * 0.1
					if math.abs(x) < 0.92 then
						c.Disc(x, 0.2 - row * 0.09, c.Wide * 0.13, WHITE, 5 + row * 3, 0.72)
						c.Disc(x, 0.17 - row * 0.09, c.Wide * 0.12, ({ rgb(120, 176, 208), rgb(74, 132, 184), rgb(48, 96, 152) })[row + 1], 6 + row * 3, 0.72)
					end
				end
			end
			c.Bird(-0.36, 0.86, 0.9, rgb(70, 84, 110), 5)
			c.Bird(-0.28, 0.93, 0.7, rgb(70, 84, 110), 5)
		end,
		Extras = function(t, s, wide, _, _)
			-- Fish streamers on a tall pole, and lucky cats.
			for _, side in { -1, 1 } do
				luckyCat(s, C(side * (wide / 2 + 2), 0, -1.6), rgb(62, 94, 144), side)
				local pole = V(side * (wide / 2 + 2.4), 0, 5)
				s.Round(V(0.6, 27.2, 0.6), pole + V(0, 10.4, 0), WOOD, nil, M.Wood)
				t.Oval(V(1.1, 1.1, 1.1), pole + V(0, 24.2, 0), GOLD, nil, M.Metal)
				for fish, color in { rgb(62, 94, 144), rgb(206, 84, 72), rgb(230, 170, 80) } do
					local at = C(pole + V(0, 24.6 - fish * 3, 0)) * A(0, side * 0.2, side * -0.16)
					local parts: { BasePart } = {}
					for piece = 0, 3 do
						local girth = 1.9 - piece * 0.28
						table.insert(parts, t.Oval(V(1.9, girth, girth * 0.7), at * C(side * (1.2 + piece * 1.15), 0, 0), if piece % 2 == 0 then color else color:Lerp(WHITE, 0.55), "Flat", M.Fabric))
					end
					table.insert(parts, t.Oval(V(0.6, 0.6, 1.5), at * C(side * 0.9, 0.25, 0), WHITE, "Flat", M.SmoothPlastic))
					table.insert(parts, t.Oval(V(0.3, 0.3, 1.6), at * C(side * 0.86, 0.25, 0), BLACK, "Flat", M.SmoothPlastic))
					for _, flip in { -1, 1 } do
						table.insert(parts, t.Oval(V(1.6, 0.7, 0.3), at * C(side * 5.6, flip * 0.45, 0) * A(0, 0, side * flip * 0.6), color, "Flat", M.Fabric))
					end
					WorldVfx.swing(parts, parts[1].Position, 0.08, fish + side)
				end
			end
		end,
	},
	{ -- A mansion in blossom, under a full moon.
		Roof = rgb(112, 78, 150),
		Paint = rgb(108, 72, 142),
		Paint2 = rgb(222, 150, 184),
		Upper = rgb(232, 218, 232),
		Sky = rgb(66, 58, 112),
		Floors = { { 0.56, 10.5 }, { 0.32, 7.5 } },
		Paintwork = function(c)
			c.Disc(0, 0.6, 6.4, rgb(120, 104, 172), 1)
			c.Disc(0, 0.6, 5, rgb(255, 244, 206), 2)
			c.Peak(-0.6, 0, 13, 4.6, rgb(92, 80, 146), 2)
			c.Peak(0.62, 0, 14, 4, rgb(92, 80, 146), 2)
			hills(c, rgb(78, 66, 126), 3)
			for star = 1, 14 do
				c.Disc(math.sin(star * 2.4) * 0.92, 0.62 + star * 7 % 5 * 0.08, 0.24, WHITE, 2)
			end
			for _, side in { -1, 1 } do -- branches from both sides
				c.Line(side * 0.97, 0.36, side * 0.62, 0.7, 0.4, rgb(70, 48, 56), 6)
				c.Line(side * 0.72, 0.6, side * 0.3, 0.86, 0.26, rgb(70, 48, 56), 6)
				c.Line(side * 0.66, 0.66, side * 0.46, 0.5, 0.2, rgb(70, 48, 56), 6)
				for bloom = 0, 11 do
					local share = bloom / 11
					c.Disc(side * (0.94 - share * 0.64), 0.46 + share * 0.42 + math.sin(bloom * 2.3) * 0.09, 1.1 + bloom % 3 * 0.35, PINK:Lerp(WHITE, bloom % 3 * 0.22), 7 + bloom % 2, 0.85)
				end
			end
			for petal = 1, 9 do
				c.Disc(math.sin(petal * 1.9) * 0.5, 0.12 + petal * 5 % 7 * 0.07, 0.36, PINK, 5, 0.6)
			end
		end,
		Extras = function(t, s, wide, _, _)
			-- Wisteria that hangs from the gate, and lucky cats.
			for index = 0, 13 do
				local share = index / 13 * 2 - 1
				if math.abs(share) > 0.42 then
					local drop = 3 + index * 5 % 4 * 0.7
					for piece = 0, 3 do
						local girth = 1.3 - piece * 0.24
						t.Leaf(V(girth, drop / 3, girth), V(share * (wide / 2 + 1.6), 15.9 - piece * drop / 4, -3), vary(t, rgb(176, 130, 214):Lerp(PINK, piece * 0.16)))
					end
				end
			end
			for _, side in { -1, 1 } do
				luckyCat(s, C(side * (wide / 2 + 2), 0, -1.8), rgb(108, 72, 142), side)
				flowerPot(s, C(side * (wide / 2 + 0.2), 0, -4), 1, rgb(108, 88, 140), PINK)
			end
		end,
	},
	{ -- A golden palace: cranes over a sea of clouds.
		Roof = rgb(216, 160, 66),
		Paint = rgb(172, 48, 44),
		Paint2 = rgb(222, 170, 78),
		Upper = rgb(190, 66, 54),
		Sky = rgb(204, 146, 62),
		Floors = { { 0.58, 11 }, { 0.38, 8 }, { 0.2, 7 } },
		Paintwork = function(c)
			for ring, color in { rgb(240, 200, 116), rgb(248, 218, 146), rgb(255, 238, 186), rgb(246, 178, 74) } do
				c.Disc(0, 0.46, 10.4 - ring * 1.4, color, ring * 0.4)
			end
			for _, side in { -1, 1 } do
				c.Peak(side * 0.56, 0, 13, 6.2, rgb(72, 122, 118), 2)
				c.Peak(side * 0.56, 6.2 * 0.64 / c.Tall, 13 * 0.36, 6.2 * 0.36, WHITE, 3)
				c.Peak(side * 0.82, 0, 9, 4.4, rgb(94, 146, 134), 3)
				-- A crane on each side, flying towards the sun.
				local x, y = side * 0.34, 0.78
				c.Disc(x, y, 1.9, WHITE, 8, 0.32)
				c.Line(x - side * 0.03, y, x - side * 0.075, y + 0.08, 0.2, WHITE, 8)
				c.Disc(x - side * 0.078, y + 0.09, 0.42, rgb(212, 64, 48), 9)
				c.Line(x, y, x + side * 0.05, y + 0.18, 0.5, WHITE, 8)
				c.Line(x + side * 0.02, y, x + side * 0.1, y + 0.12, 0.4, rgb(60, 56, 64), 7)
				c.Line(x + side * 0.04, y, x + side * 0.1, y - 0.02, 0.12, rgb(60, 56, 64), 7)
			end
			for index = -4, 4 do
				c.Cloud(index * 0.215, 0.1 + index % 2 * 0.08, 5, if index % 2 == 0 then WHITE else rgb(255, 236, 196), 5 + index % 2)
			end
		end,
		Extras = function(t, s, wide, deep, height)
			for _, side in { -1, 1 } do
				luckyCat(s, C(side * (wide / 2 + 2.2), 0, -2), rgb(172, 48, 44), side)
				-- A small tower on each corner at the back.
				local x, z = side * (wide / 2 - 4), deep - 5
				local at = C(x, height + 3, z)
				t.Round(V(6, 8, 6), at * C(0, 4, 0), rgb(190, 66, 54), nil, M.Plaster)
				t.Round(V(6.6, 0.7, 6.6), at * C(0, 7.4, 0), GOLD, nil, M.Metal)
				moonWindow(t, at * C(0, 5, -3), 2.4)
				Build.cone(t, at * C(0, 8, 0), 9, 5, rgb(216, 160, 66))
				t.Oval(V(1.2, 1.6, 1.2), at * C(0, 13.2, 0), GOLD, nil, M.Metal)
				-- Long banners on the gate posts.
				local banner = C(side * (wide / 2 + 1.5), 8, -0.6)
				t.Put(V(2.2, 9, 0.14), banner, rgb(172, 48, 44), "Flat", M.Fabric)
				t.Put(V(2.5, 0.4, 0.4), banner * C(0, 4.5, 0), GOLD, nil, M.Metal)
				t.Put(V(2.2, 0.5, 0.18), banner * C(0, -4.2, 0), GOLD, "Flat", M.Fabric)
				crest(t, banner * C(0, 2, -0.12), 1.7, GOLD, CREAM)
			end
		end,
	},
}

-- Makes one house look lived in. base is the middle of its front edge, with the room along +Z.
-- places are where the heroes stand, in the world.
local HouseLooks = {}

function HouseLooks.dress(folder: Folder, base: CFrame, wide: number, deep: number, height: number, size: number, rows: number, moss: Color3, places: { CFrame })
	local theme = THEMES[math.clamp(size, 1, #THEMES)]
	local t = Brush.tool(folder, base, 1, Random.new(size * 10 + 1), false, moss)
	-- For what players can bump into.
	local s = Brush.tool(folder, base, 1, Random.new(size * 10 + 2), true, moss)
	-- The stones and rock below the floor.
	t.Put(V(wide - 0.4, 2.4, deep - 0.4), V(0, -3.1, deep / 2), STONE, nil, M.Cobblestone)
	wall(t, C(0, 0, deep - 0.5), wide, height, theme.Roof)
	for _, side in { -1, 1 } do
		wall(t, C(side * (wide / 2 - 0.5), 0, deep / 2) * A(0, side * PI / 2, 0), deep - 2, height, theme.Roof)
	end
	local spots: { CFrame } = {}
	for index, place in places do
		spots[index] = base:ToObjectSpace(place)
	end
	painting(t, s, wide, deep, height, theme)
	insideRoom(t, s, wide, deep, height, theme, spots, rows)
	upperFloors(t, s, wide, deep, height, theme)
	gate(t, s, wide, size, theme)
	if size >= 4 then
		waveGable(t, 16.9, 15, theme)
	end
	theme.Extras(t, s, wide, deep, height)
end

assert(#THEMES == #Config.Houses, "Every house in Config needs a theme")

return HouseLooks
