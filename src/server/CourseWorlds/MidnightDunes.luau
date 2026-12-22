--!strict
-- Bellfall Dunes at midnight: silent, lonely and huge, as if something giant died here long ago.
-- A mountain of a cracked bell, the glass bones of sand whales, and light trapped in dark sand.
-- Keep it mostly empty: a few big shapes. Client/WorldSky makes the night and the aurora.
-- An original design. The daytime version is in DaytimeDunes.

local Kit = require(script.Parent.Kit)
local WorldVfx = require(script.Parent.Parent.WorldVfx)

type Tool = Kit.Tool

local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI = math.pi
local BLACK, WHITE = Color3.new(0, 0, 0), Color3.new(1, 1, 1)
local drum, ball, wedge, topOf, isBeam, eachCorner = Kit.drum, Kit.ball, Kit.wedge, Kit.topOf, Kit.isBeam, Kit.eachCorner

local SAND, CREST = rgb(118, 56, 104), rgb(150, 82, 132) -- dark plum
local TEAL, RIPPLE = rgb(90, 245, 220), rgb(28, 140, 140)
local BRONZE, DARK_BRONZE = rgb(214, 142, 88), rgb(120, 76, 66)
local GLASS, BONE = rgb(165, 225, 240), rgb(222, 214, 232)
local STONE = rgb(92, 78, 122)
local EDGE = rgb(255, 226, 160) -- around every place to land, and on nothing else

local function glass(t: Tool, size: Vector3, at: CFrame, color: Color3?): Part
	local part = t.Put(size, at, color or GLASS, "Flat")
	part.Material = Enum.Material.Glass
	part.Transparency = 0.25
	return part
end

local function glassBar(t: Tool, from: Vector3, to: Vector3, thick: number, color: Color3?): Part
	return glass(t, V(thick, thick, (to - from).Magnitude + thick * 0.5), CFrame.lookAt((from + to) / 2, to), color)
end

local function chime(t: Tool, top: Vector3, length: number, phase: number)
	local cord = t.Put(V(0.15, 2, 0.15), top - V(0, 1, 0), DARK_BRONZE, "Flat")
	local tube = drum(t, 0.9, length, C(top - V(0, 2 + length / 2, 0)), BRONZE)
	WorldVfx.swing({ cord, tube }, topOf(cord), 0.08, phase)
end

-- Dunes -----------------------------------------------------------------------------------

-- A slope that rises away from the players, with ripples of light under the sand.
local function slope(t: Tool, size: Vector3, at: CFrame, color: Color3, ripples: number)
	wedge(t, size, at, color)
	local angle = math.atan2(size.Y, size.Z)
	local long = math.sqrt(size.Y ^ 2 + size.Z ^ 2)
	for index = 1, ripples do
		local along = (index / (ripples + 1) - 0.5) * long
		t.Put(V(size.X * (0.9 - index % 2 * 0.25), 0.2, 0.45), at * A(-angle, 0, 0) * C((index % 2 - 0.5) * size.X * 0.08, 0.02, along) * A(0, (index % 2 - 0.5) * 0.1, 0), RIPPLE, "Glow")
	end
end

local function dune(t: Tool, index: number)
	local height = 11 + index % 3 * 4
	slope(t, V(28, height, 26), C(0, -21 + height / 2, 1) * A(0, (index % 3 - 1) * 0.16, 0), SAND, 4)
	wedge(t, V(27, height * 0.8, 18), C(1, -21 + height * 0.4, 22) * A(0, PI, 0), SAND:Lerp(BLACK, 0.2))
	t.Put(V(29, 18, 42), V(0, -30, 10), SAND:Lerp(BLACK, 0.25))
	if index % 2 == 0 then
		slope(t, V(16, 6, 13), C(-6, -17, -7) * A(0, 0.35, 0), CREST, 2)
	end
end

-- A tower that sank on one side, with a silent bell in its top.
local function bellTower(t: Tool, index: number)
	local at = C(0, -16, 4) * A(0.05, 0, if index % 2 == 0 then 0.16 else -0.13)
	for floor = 0, 2 do
		local wide = 10 - floor * 1.3
		t.Put(V(wide, 13, wide), at * C(0, 6.5 + floor * 13, 0) * A(0, floor * 0.05, 0), STONE:Lerp(WHITE, floor * 0.06))
		t.Put(V(wide + 1, 1, wide + 1), at * C(0, 13 + floor * 13, 0), DARK_BRONZE)
	end
	local top = at * C(0, 39.5, 0)
	for corner = 0, 3 do
		t.Put(V(1.3, 9, 1.3), top * A(0, corner * PI / 2, 0) * C(3, 4.5, 3), STONE:Lerp(WHITE, 0.12))
	end
	t.Put(V(9.4, 1.4, 9.4), top * C(0, 9.6, 0), DARK_BRONZE)
	t.Put(V(6, 3, 6), top * C(0, 11.6, 0) * A(0, PI / 4, 0), BRONZE)
	drum(t, 2.6, 2, top * C(0, 7, 0), BRONZE)
	drum(t, 3.6, 2.4, top * C(0, 5, 0), BRONZE:Lerp(BLACK, 0.1))
	drum(t, 4.8, 1.2, top * C(0, 3.4, 0), BRONZE:Lerp(WHITE, 0.1))
	t.Put(V(1.4, 5, 0.4), at * C(0, 20, -4.4), RIPPLE, "Glow") -- one window, still lit
end

-- Lightning that struck the sand and stayed, as glass.
local function frozenLightning(t: Tool, index: number)
	local lean = if index % 2 == 0 then 1 else -1
	local points = { V(0, -16, 3), V(3 * lean, -7, 2), V(-1.5 * lean, 2, 3), V(3.5 * lean, 11, 1), V(0, 21, 3), V(4.5 * lean, 33, 2) }
	for piece = 1, #points - 1 do
		glassBar(t, points[piece], points[piece + 1], 2.4 - piece * 0.32)
	end
	glassBar(t, points[2], V(10 * lean, 1, 1), 1.1)
	glassBar(t, V(10 * lean, 1, 1), V(8.5 * lean, 9, 2), 0.7)
	glassBar(t, points[4], V(-7 * lean, 18, 4), 1)
	glassBar(t, V(-7 * lean, 18, 4), V(-6 * lean, 26, 4), 0.6)
	local heart = t.Put(V(2.4, 0.6, 2.4), C(0, -13, 2) * A(0, 0.6, 0), TEAL, "Glow")
	WorldVfx.light(heart, TEAL, 28, 0.8)
end

-- The skull of a sand whale, resting on its chin. It points along the course.
local function whaleSkull(t: Tool)
	local at = C(0, -6, 3) * A(0, PI / 2 + 0.25, 0.1)
	glass(t, V(13, 12, 14), at * C(0, 4, 8))
	glass(t, V(10, 8, 10), at * C(0, 3, -3))
	glass(t, V(6.5, 5, 13), at * C(0, 1.4, -13) * A(-0.08, 0, 0))
	for side = -1, 1, 2 do
		glass(t, V(1.6, 2.2, 28), at * C(side * 5, -4.5, -5) * A(0, side * 0.12, 0)) -- the jaw
		drum(t, 4, 0.8, at * C(side * 5.4, 4.6, -2) * A(0, 0, PI / 2), rgb(30, 22, 52)) -- an empty eye
		local spark = ball(t, 1.4, at * C(side * 5.8, 4.6, -2), TEAL, "Glow")
		if side == 1 then
			WorldVfx.light(spark, TEAL, 22, 0.6)
		end
	end
	for piece = 0, 3 do -- its neck, sinking into the dune
		glass(t, V(5 - piece * 0.4, 5 - piece * 0.4, 3), at * C(0, 3 - piece * 2.2, 18 + piece * 4) * A(0.3, 0, 0))
	end
end

local function scenery(t: Tool, index: number)
	dune(t, index)
	local kind = index % 7
	if kind == 0 then
		whaleSkull(t)
	elseif kind == 2 then
		bellTower(t, index)
	elseif kind == 4 then
		frozenLightning(t, index)
	end
	if kind % 2 == 1 then -- lights that drift up out of the sand
		local source = t.Put(V(5, 0.3, 0.6), C(3, -13, -3) * A(0, 0.4, 0), TEAL, "Glow")
		WorldVfx.emit(source, { Texture = WorldVfx.Glow, Color = TEAL, Color2 = rgb(190, 150, 255), Size = 1.8, Grow = 0.4, Rate = 0.8, Life = 9, Speed = 2.2, Spread = 12, Pull = V(0.1, 0.05, 0), Light = 1, Fade = 0.25 })
	end
end

-- Over the course: ribs of a sand whale ----------------------------------------------------

local function rib(t: Tool, z: number, wide: number, high: number)
	for side = -1, 1, 2 do
		local before: Vector3? = nil
		for piece = 0, 4 do
			local turn = piece / 4 * PI / 2
			local at = V(side * math.cos(turn) * wide, -14 + math.sin(turn) * (high + 14), z)
			if before then
				glassBar(t, before, at, 1.1 + piece * 0.22)
			end
			before = at
		end
	end
end

local function whaleRibs(t: Tool, index: number)
	for piece = -1, 1 do
		local high = 33 - math.abs(piece) * 1.5 - index
		rib(t, piece * 7, 23 - math.abs(piece), high)
		glass(t, V(4.4, 3.4, 5.4), C(0, high + 1, piece * 7))
		glass(t, V(1, 4, 2.4), C(0, high + 4.2, piece * 7) * A(0.3, 0, 0))
	end
	for side = -1, 1, 2 do
		chime(t, V(side * 17.5, 15.5, 0), 4 + index, index + side)
		chime(t, V(side * 16.5, 17, 7), 2.6 + index, index - side)
	end
end

-- The platforms ---------------------------------------------------------------------------
-- Nothing here is wider than the platform at the top, and what lies on top is paper thin.

local function edges(t: Tool, size: Vector3)
	for side = -1, 1, 2 do
		t.Put(V(0.4, 0.1, size.Z), V(side * (size.X / 2 - 0.2), 0.04, 0), EDGE, "Glow")
		t.Put(V(size.X, 0.1, 0.4), V(0, 0.04, side * (size.Z / 2 - 0.2)), EDGE, "Glow")
	end
end

local function whaleBone(t: Tool, size: Vector3)
	t.Put(V(size.X * 0.98, 0.05, size.Z * 0.98), V(0, 0.01, 0), BONE, "Flat")
	for side = -1, 1, 2 do
		for half = -1, 1, 2 do
			ball(t, 2.6, C(half * 0.9, -2.2, side * (size.Z / 2 - 1.4)), BONE)
		end
	end
	drum(t, 2.2, size.Z - 3, C(0, -2.2, 0) * A(PI / 2, 0, 0), BONE:Lerp(BLACK, 0.1))
end

local function bellBeam(t: Tool, size: Vector3, index: number)
	t.Put(V(size.X * 0.98, 0.05, size.Z * 0.98), V(0, 0.01, 0), BRONZE, "Flat")
	for band = -1, 1 do
		t.Put(V(size.X - 0.1, 1.2, 1.2), V(0, -2.4, band * size.Z * 0.4), DARK_BRONZE)
	end
	for hang = -1, 1, 2 do
		chime(t, V(0, -2, hang * 3), 3.6 + hang, index + hang)
	end
end

local PADS: { (t: Tool, size: Vector3, index: number) -> () } = {
	-- The lip of an upturned bell.
	function(t, size)
		local wide = math.min(size.X, size.Z)
		t.Put(V(size.X * 0.98, 0.05, size.Z * 0.98), V(0, 0.01, 0), BRONZE, "Flat")
		for layer, shape in { { 0.98, 1.6 }, { 0.88, 3 }, { 0.78, 3.4 }, { 0.58, 2 }, { 0.3, 1.6 } } do
			local below = ({ 2.8, 5.1, 8.3, 11, 12.8 })[layer]
			drum(t, wide * shape[1], shape[2], C(0, -below, 0), BRONZE:Lerp(BLACK, layer * 0.08))
		end
	end,
	-- A thick slab of glass, on glass that lightning left.
	function(t, size)
		t.Put(V(size.X * 0.98, 0.05, size.Z * 0.98), V(0, 0.01, 0), rgb(140, 185, 220), "Flat")
		glass(t, V(size.X * 0.94, 2.4, size.Z * 0.94), C(0, -3.2, 0))
		t.Put(V(size.X * 0.6, 0.5, size.Z * 0.6), V(0, -4.6, 0), RIPPLE, "Glow")
		glassBar(t, V(0, -4.4, 0), V(1.4, -11, 0.5), 2.2)
		glassBar(t, V(1.4, -11, 0.5), V(-1, -19, -0.5), 1.6)
		glassBar(t, V(1.4, -11, 0.5), V(3, -16, 1), 0.9)
	end,
	-- The backbone of a whale.
	function(t, size, index)
		t.Put(V(size.X * 0.98, 0.05, size.Z * 0.98), V(0, 0.01, 0), BONE, "Flat")
		local wide = math.min(size.X, size.Z)
		for piece = 0, 3 do
			drum(t, wide * (0.72 - piece * 0.06), 2.6, C(0, -3.6 - piece * 3.6, 0) * A(0, 0, (piece + index) % 2 * 0.1 - 0.05), BONE:Lerp(SAND, piece * 0.12))
			t.Put(V(wide * (0.9 - piece * 0.08), 0.9, 1.4), C(0, -3.6 - piece * 3.6, 0) * A(0, piece * 0.25, 0), BONE:Lerp(SAND, piece * 0.12 + 0.1))
		end
	end,
}

local function platform(t: Tool, size: Vector3, index: number)
	edges(t, size)
	if isBeam(size) then
		if index % 2 == 0 then
			whaleBone(t, size)
		else
			bellBeam(t, size, index)
		end
	else
		PADS[index % #PADS + 1](t, size, index)
	end
	-- Small lights hang below the corners, so the platform can be found from the side too.
	eachCorner(size, 0.3, function(x, z)
		t.Put(V(0.35, 1.4, 0.35), V(x, -2.6, z), EDGE, "Glow")
	end)
end

-- The great bell --------------------------------------------------------------------------

-- From the crown down to the lip: how wide, how tall and how high its middle is.
local BELL = { { 26, 7, 72 }, { 46, 9, 65 }, { 60, 11, 55.5 }, { 68, 13, 43.5 }, { 73, 15, 29.5 }, { 78, 15, 14.5 }, { 84, 14, 0 }, { 92, 12, -13 }, { 102, 9, -23.5 } }

local function greatBell(t: Tool)
	-- Half buried, and leaning away as if it fell from the sky.
	local at = C(4, 14, -86) * A(-0.16, 0, -0.24)
	for index, layer in BELL do
		drum(t, layer[1], layer[2], at * C(0, layer[3], 0), BRONZE:Lerp(if index % 2 == 0 then DARK_BRONZE else BLACK, 0.16))
	end
	for _, band in { { 70.5, 37 }, { 74.8, 34 }, { 86, 7.5 }, { 94, -7 } } do
		drum(t, band[1], 1.6, at * C(0, band[2], 0), BRONZE:Lerp(WHITE, 0.18))
	end
	for side = -1, 1, 2 do -- the loop it once hung from
		t.Put(V(5, 14, 6), at * C(side * 7, 81, 0) * A(0, 0, side * 0.25), DARK_BRONZE)
	end
	t.Put(V(17, 5, 6), at * C(0, 89, 0), DARK_BRONZE)

	-- The crack, from the lip up to the shoulder. Each piece lies on the bell's side.
	local function on(y: number): number
		for _, layer in BELL do
			if y > layer[3] - layer[2] / 2 then
				return layer[1] / 2
			end
		end
		return BELL[#BELL][1] / 2
	end
	local crack = { { -27, 0.02 }, { -15, -0.09 }, { -4, 0.05 }, { 8, -0.07 }, { 20, 0.06 }, { 32, -0.05 }, { 44, 0.09 }, { 56, 0 } }
	local pieces: { Part } = {}
	for index = 1, #crack - 1 do
		local low, high = crack[index], crack[index + 1]
		local radius = math.max(on(low[1]), on(high[1]))
		local function spot(point: { number }, out: number): Vector3
			return (at * A(0, point[2], 0) * C(0, point[1], radius + out)).Position
		end
		local wide = 9 - index
		for layer = 0, 1 do
			local from, to = spot(low, layer * 0.5), spot(high, layer * 0.5)
			local place = CFrame.lookAt((from + to) / 2, to, at.LookVector)
			local width = if layer == 0 then wide + 3 else wide
			local part = t.Put(V(width, 1, (to - from).Magnitude + 1.5), place, if layer == 0 then rgb(38, 24, 42) else TEAL, if layer == 0 then "Flat" else "Glow")
			if layer == 1 then
				table.insert(pieces, part)
			end
		end
	end
	-- Smaller cracks that branch off.
	for _, branch in { { 8, -0.07, 18, -0.3 }, { 20, 0.06, 33, 0.27 }, { -4, 0.05, 2, 0.28 } } do
		local radius = math.max(on(branch[1]), on(branch[3])) + 0.6
		local from = (at * A(0, branch[2], 0) * C(0, branch[1], radius)).Position
		local to = (at * A(0, branch[4], 0) * C(0, branch[3], radius)).Position
		t.Put(V(1.6, 1, (to - from).Magnitude), CFrame.lookAt((from + to) / 2, to, at.LookVector), TEAL, "Glow")
	end
	-- Ghostly light pours out of it.
	for _, index in { 2, 4, 6 } do
		local part = pieces[index]
		local out = part.CFrame:VectorToObjectSpace(V(0, -14, 62))
		WorldVfx.shaft(part, Vector3.zero, out, TEAL, 8, 34)
	end
	WorldVfx.light(pieces[3], rgb(150, 215, 255), 45, 0.5) -- bluer, because teal turns bronze green
	WorldVfx.emit(pieces[2], { Texture = WorldVfx.Smoke, Color = TEAL, Color2 = rgb(130, 110, 230), Size = 9, Grow = 2, Rate = 2, Life = 6, Speed = 4, Spread = 30, Pull = V(0, -0.8, 0.6), Light = 0.6, Fade = 0.75 })
	WorldVfx.emit(pieces[4], { Texture = WorldVfx.Glow, Color = TEAL, Color2 = WHITE, Size = 2.2, Grow = 0.3, Rate = 2, Life = 8, Speed = 3, Spread = 50, Light = 1, Fade = 0.2 })

	-- Sand piled against it, and shards that broke off.
	slope(t, V(96, 30, 44), C(0, -21, -38) * A(0, PI, 0), SAND, 5)
	slope(t, V(56, 40, 46), C(-50, -16, -54) * A(0, PI - 0.4, 0), CREST, 4)
	slope(t, V(56, 34, 46), C(52, -19, -52) * A(0, PI + 0.4, 0), SAND:Lerp(CREST, 0.5), 4)
	t.Put(V(17, 2.4, 13), C(-29, 0, -32) * A(0.7, 0.4, 0.3), BRONZE)
	t.Put(V(11, 2, 15), C(33, -5, -30) * A(0.5, -0.5, -0.3), BRONZE:Lerp(BLACK, 0.15))
	t.Put(V(7, 1.8, 9), C(24, -9, -19) * A(0.2, 0.9, 0.5), DARK_BRONZE)
end

-- Its front looks along +Z, at the players.
local function wasteland(t: Tool)
	-- The sand far below the course, where falling already counts as a fall.
	t.Put(V(130, 2, 250), V(0, -36, 70), SAND:Lerp(BLACK, 0.3))
	for index = 0, 11 do
		t.Put(V(15 + index % 3 * 6, 0.2, 0.5), C((index * 7) % 21 - 10, -34.9, -4 + index * 16) * A(0, (index % 3 - 1) * 0.2, 0), RIPPLE, "Glow")
	end
	greatBell(t)
	-- Shapes in the distance, fading into the mist.
	local far = rgb(70, 48, 104)
	for side = -1, 1, 2 do
		for index = 0, 2 do
			wedge(t, V(54, 20 + index * 5, 40), C(side * (68 + index * 9), -26 + index * 2, 110 - index * 66) * A(0, side * -PI / 2, 0), far:Lerp(SAND, 0.4))
		end
		for index = 0, 2 do -- pointed dunes, each made of two slopes
			local high = 58 - index * 14
			for half = -1, 1, 2 do
				wedge(t, V(40, high, 46), C(side * (62 + index * 42) + half * 23, -38 + high / 2, -150 + index * 22) * A(0, half * -PI / 2, 0), far:Lerp(SAND, index * 0.15))
			end
		end
		-- Bells that no one will ever reach.
		local at = C(side * 118, 2 + side * 5, -128) * A(0, 0, side * 0.3)
		for layer, shape in { { 20, 14, 28 }, { 30, 26, 10 }, { 40, 12, -8 } } do
			drum(t, shape[1], shape[2], at * C(0, shape[3], 0), far:Lerp(DARK_BRONZE, 0.25 + layer * 0.04))
		end
	end
end

local world: Kit.World = {
	Name = "BELLFALL DUNES",
	Step = rgb(150, 128, 178),
	Platform = platform,
	Arch = whaleRibs,
	Side = scenery,
	Finale = wasteland,
	OwnOnly = true,
	Glow = TEAL,
	Air = {
		{ Texture = WorldVfx.Glow, Color = TEAL, Color2 = rgb(180, 140, 255), Size = 1.1, Grow = 0.4, Rate = 1.2, Life = 8, Speed = 1.2, Spread = 180, Light = 1, Fade = 0.3 },
	},
}

return world
