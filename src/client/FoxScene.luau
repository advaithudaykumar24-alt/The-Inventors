--!strict
-- The cutscene of the Raging Fox. It is dark, and there is a cage. A giant red eye opens behind the
-- bars, darts around, finds the camera and speaks. Then it hits the cage three times, and the fox
-- stands at its shrine as if nothing happened. The camera is someone who is afraid of it: it trembles,
-- flinches whenever the eye darts, and jumps back when the eye finds it.
--
-- Each hit has two impact frames, as in anime: for a moment everything is flat ink, with lines
-- around the eye. Keep it at three hits, at least 0.4 seconds apart, because more than three flashes
-- in a second can give people seizures. With reduced motion there are no hits, and the camera is calm.
--
-- RevealScenes explains t and r, and Client/RevealSounds plays something at every cue. The eye is a
-- flat drawing, made of triangles, blocks and circles. Places in it are seen from the camera: X to the
-- right and Y up. A bigger depth covers a smaller one.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BeastIdles = require(Shared:WaitForChild("BeastIdles"))
local FoxCard = require(script.Parent:WaitForChild("FoxCard"))
local RevealStage = require(script.Parent:WaitForChild("RevealStage"))

type Stage = any -- a RevealStage

local V, V2, C, A = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local ramp = RevealStage.ramp
local PI = math.pi
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)
local WEDGE, CYLINDER = Enum.PartType.Wedge, Enum.PartType.Cylinder
local FACING = A(0, PI / 2, 0) -- turns the flat side of a cylinder to the camera
local LYING = A(0, 0, PI / 2) -- turns the flat side of a cylinder up
local FAR = C(0, -140, 0) -- out of sight

local TIME = 8.9
local OPENS, FINDS, SPEAKS, WIDENS = 1.7, 3.9, 4.35, 7.15 -- what the eye does, in seconds
local HITS = { 7.3, 7.75, 8.2 }
local FRAME = 0.08 -- seconds that one impact frame lasts
local VIEW = 50 -- the camera's field of view

-- Where the eye looks before it finds the camera, and from when.
local LOOKS = {
	{ At = 0, X = -9, Y = -2 },
	{ At = 2.35, X = 15, Y = 4 },
	{ At = 2.65, X = -15, Y = 2 },
	{ At = 2.87, X = -11, Y = -5 },
	{ At = 3.1, X = 14, Y = -4 },
	{ At = 3.32, X = 17, Y = 3 },
	{ At = 3.56, X = -6, Y = 6 },
	{ At = FINDS, X = 0, Y = 0.5 },
}
local DART = 0.07 -- seconds that it takes to look somewhere else
-- The heart of whoever is watching. It skips a beat when the eye finds them.
local BEATS = { 0.5, 1.35, 2.1, 2.7, 3.2, 3.65, 4.6, 5.05, 5.5, 5.95, 6.4, 6.8 }

local HEIGHT = 12 -- of the eye, above the ground
local EYE = C(0, HEIGHT, 80) * A(0, PI, 0) * A(0, 0, 0.13)
local HALF = 46 -- from the middle of the eye to its corners
local PIECES = 24 -- of each eyelid
local CAGE = 40 -- where the bars are
local GAP = 8.5 -- between bars
local BARS = 6.5 -- on each side. The middle is a gap, so nothing covers the pupil.
local BROKEN = 2 -- how many of those break

local GLOW = rgb(255, 34, 20) -- the light of the eye on the bars
local RINGS = { -- from the edge of the iris to its middle
	{ Size = 17.5, Color = rgb(38, 0, 5) },
	{ Size = 16.3, Color = rgb(140, 6, 12) },
	{ Size = 14.6, Color = rgb(188, 12, 14) },
	{ Size = 12.6, Color = rgb(222, 26, 16) },
	{ Size = 10.4, Color = rgb(244, 48, 20) },
	{ Size = 8.2, Color = rgb(255, 84, 28) },
	{ Size = 6.2, Color = rgb(255, 132, 52) },
}

-- What everything looks like in an impact frame. Paper is the background, and Ink is drawn on it.
type Palette = { Paper: Color3, Ink: Color3, Eye: Color3 }
local INK: Palette = { Paper = WHITE, Ink = BLACK, Eye = WHITE }
local CHALK: Palette = { Paper = BLACK, Ink = WHITE, Eye = BLACK }
local BLOOD: Palette = { Paper = rgb(150, 4, 10), Ink = BLACK, Eye = rgb(150, 4, 10) }

-- The two frames of each hit: how far in front of the eye the camera is, and how much it leans over.
type Frame = { Look: Palette, Away: number, Lean: number, HasEyes: boolean? }
local FRAMES: { { Frame } } = {
	{ { Look = INK, Away = 56, Lean = 0.12 }, { Look = CHALK, Away = 50, Lean = 0.05 } },
	{ { Look = BLOOD, Away = 27, Lean = -0.2 }, { Look = CHALK, Away = 33, Lean = -0.12 } },
	{ { Look = INK, Away = 128, Lean = 0.1, HasEyes = true }, { Look = CHALK, Away = 118, Lean = -0.06, HasEyes = true } },
}

-- The edges of the wide open eye. side goes from -1 in one corner to 1 in the other.
local function getTop(side: number): number
	return 20 * (1 - math.abs(side) ^ 2.3) * (1 + 0.12 * side)
end
local function getBottom(side: number): number
	return -15 * (1 - math.abs(side) ^ 1.9) * (1 - 0.15 * side)
end

-- 0, then 1 halfway, and 0 again.
local function bump(t: number, from: number, length: number): number
	return math.sin(math.clamp((t - from) / length, 0, 1) * PI) ^ 2
end

-- The eye is never quite still while it searches. Once it has found the camera, it is.
local function getLook(t: number): Vector2
	local from, to = LOOKS[1], LOOKS[1]
	for _, look in LOOKS do
		if t >= look.At then
			from, to = to, look
		end
	end
	local share = 1 - (1 - math.clamp((t - to.At) / DART, 0, 1)) ^ 3
	local nerves = if t < FINDS then V2(math.noise(t * 13, 0.5), math.noise(t * 13, 9.5)) else Vector2.zero
	return V2(from.X, from.Y):Lerp(V2(to.X, to.Y), share) + nerves
end

-- The fear of whoever is watching: trembling hands, short breaths, and a flinch at every dart. They
-- hold their breath when the eye finds them.
local function getShiver(t: number): CFrame
	local frozen = ramp(t, FINDS, FINDS + 0.04) * (1 - ramp(t, FINDS + 0.3, FINDS + 0.6))
	local fear = (0.3 + 0.5 * ramp(t, 1, 2.4) + 0.4 * ramp(t, FINDS, FINDS + 0.6)) * (1 - frozen)
	local up = math.noise(t * 10, 1.5) * 0.022 * fear + math.sin(t * 6) * 0.0035 * fear
	local left = math.noise(t * 10, 5.5) * 0.022 * fear
	local tilt = math.noise(t * 8, 8.5) * 0.035 * fear
	for index, look in LOOKS do
		local since = t - look.At
		if index > 1 and since > 0 and since < 0.5 then
			local kick = math.exp(since * -12) * math.sin(since * 32) * (if look.At == FINDS then 0.05 else 0.022)
			up += kick * 0.5
			left += if look.X > 0 then -kick else kick
		end
	end
	return A(up, left, tilt)
end

-- Each heartbeat pushes the camera a little.
local function getPulse(t: number): number
	local pulse = 0
	for _, beat in BEATS do
		if t > beat then
			pulse += math.exp((beat - t) * 9)
		end
	end
	return pulse
end

-- Flat shapes. These set the size of a part, and return where it goes in the drawing.
-- A triangle with a right angle: that corner, and where its two short sides go from there.
local function triangle(part: BasePart, corner: Vector2, up: Vector2, along: Vector2, depth: number): CFrame
	local tall, wide = up.Magnitude, along.Magnitude
	if tall < 0.02 or wide < 0.02 then
		return FAR
	end
	local y, z = V(up.X, up.Y, 0) / tall, V(-along.X, -along.Y, 0) / wide
	local middle = corner + (up + along) / 2
	part.Size = V(0.2, tall, wide)
	return CFrame.fromMatrix(V(middle.X, middle.Y, depth), y:Cross(z), y, z)
end
local function block(part: BasePart, middle: Vector2, size: Vector2, turn: number, depth: number): CFrame
	if size.X < 0.02 or size.Y < 0.02 then
		return FAR
	end
	part.Size = V(size.X, size.Y, 0.2)
	return C(middle.X, middle.Y, depth) * A(0, 0, turn)
end
local function line(part: BasePart, from: Vector2, to: Vector2, thick: number, depth: number): CFrame
	local way = to - from
	return block(part, (from + to) / 2, V2(way.Magnitude + thick * 0.4, thick), math.atan2(way.Y, way.X), depth)
end

-- Flat shapes on a screen. Places are from 0 to 1, and size can also be in pixels.
local function draw(parent: Instance, name: string, middle: Vector2, size: UDim2, color: Color3, round: UDim?, order: number?): Frame
	local item = Instance.new("Frame")
	item.Name = name
	item.AnchorPoint = V2(0.5, 0.5)
	item.Position = UDim2.fromScale(middle.X, middle.Y)
	item.Size = size
	item.BackgroundColor3 = color
	item.BorderSizePixel = 0
	item.ZIndex = order or 1
	if round then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = round
		corner.Parent = item
	end
	item.Parent = parent
	return item
end
local function outline(item: GuiObject, color: Color3, thickness: number, clear: number?)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Color = color
	stroke.Thickness = thickness
	stroke.Transparency = clear or 0
	stroke.Parent = item
end
-- Makes a shape see-through: how clear it is at some places between its middle (0) and its edge (1).
local function soften(item: GuiObject, clear: { { number } })
	local points = {}
	for _, point in clear do
		table.insert(points, NumberSequenceKeypoint.new(point[1], point[2]))
	end
	local gradient = Instance.new("UIGradient")
	gradient.Type = Enum.GradientType.Radial
	gradient.Transparency = NumberSequence.new(points)
	gradient.Parent = item
end
local CIRCLE = UDim.new(0.5, 0)

local FoxScene = {}

FoxScene.Time = TIME
FoxScene.Title = "the Nine-Tailed Terror"
FoxScene.Shot = { Far = 1.5, From = 1.6, At = 2.9 } -- it is big, so from further away and from below

FoxScene.Dress = FoxCard.dress -- its card burns

function FoxScene.Build(s: Stage): (t: number, r: number?) -> ()
	local random: Random = s.Random

	-- What each part is, so an impact frame can paint it. Lit ones are only as bright as the eye.
	local paint: { [BasePart]: { Kind: string, Color: Color3, IsLit: boolean } } = {}
	local function add(kind: string, color: Color3, isLit: boolean?, shape: Enum.PartType?): BasePart
		local part = s:part(Vector3.one, FAR, color, nil, shape)
		paint[part] = { Kind = kind, Color = color, IsLit = isLit == true }
		return part
	end
	-- A long, pointed triangle that starts at root.
	local function addSpike(kind: string, color: Color3, isLit: boolean, root: Vector2, way: Vector2, long: number, half: number, depth: number)
		for _, side in { -half, half } do
			local part = add(kind, color, isLit, WEDGE)
			s:move(part, EYE * triangle(part, root, way * long, V2(-way.Y, way.X) * side, depth))
		end
	end

	----------------------------------------------------------------------
	-- The eye
	----------------------------------------------------------------------
	local white = add("Eye", rgb(74, 4, 9)) -- dark red, really
	s:move(white, EYE * block(white, V2(0, 1), V2(HALF * 2 - 2, 40), 0, 0))

	local ball: { { Part: BasePart, At: CFrame } } = {} -- everything that looks around
	-- Two cylinders for each circle, because one alone has corners.
	local function addRound(kind: string, color: Color3, radius: number, at: Vector2, depth: number)
		for index = 1, 2 do
			local part = add(kind, color, false, CYLINDER)
			part.Size = V(0.2, radius * 2, radius * 2)
			table.insert(ball, { Part = part, At = C(at.X, at.Y, depth) * FACING * A((index - 1) * PI / 24, 0, 0) })
		end
	end
	addRound("Eye", rgb(112, 7, 12), 23, Vector2.zero, 0.4)
	for index, ring in RINGS do
		-- In an impact frame, two of them are thick black lines.
		addRound(if index == 1 or index == 3 then "Ink" else "Eye", ring.Color, ring.Size, Vector2.zero, 0.5 + index * 0.3)
	end
	-- Blades that point at the pupil: long bright ones, and short dark ones in between.
	for index = 1, 40 do
		local turn = (index + random:NextNumber(-0.3, 0.3)) / 40 * 2 * PI
		local out = V2(math.cos(turn), math.sin(turn))
		local isLong = index % 2 == 0
		local long = if isLong then random:NextNumber(4.5, 8) else random:NextNumber(2.5, 4.5)
		local wide = if isLong then random:NextNumber(0.6, 1) else random:NextNumber(1.2, 1.9)
		local part = add("Ink", if isLong then rgb(255, 120, 44) else rgb(120, 4, 12), false, WEDGE)
		table.insert(ball, { Part = part, At = triangle(part, out * 13.4, out * -long, V2(-out.Y, out.X) * wide, 3) })
	end
	addRound("Eye", rgb(255, 226, 214), 2.2, V2(-6.5, 7), 4.4)
	addRound("Eye", rgb(255, 150, 112), 0.95, V2(6, -6.5), 4.4)

	-- The pupil is a slit with a bright edge. Both are cut in slices.
	local SLICES, TALL = 10, 13.4
	type Slice = { Middle: BasePart, Left: BasePart, Right: BasePart }
	local function addSlit(kind: string, color: Color3): { Slice }
		local slices = {}
		for index = 1, SLICES do
			slices[index] = { Middle = add(kind, color), Left = add(kind, color, false, WEDGE), Right = add(kind, color, false, WEDGE) }
		end
		return slices
	end
	local edge, slit = addSlit("Eye", rgb(255, 176, 84)), addSlit("Ink", BLACK)
	local function setSlit(slices: { Slice }, at: CFrame, half: number, tall: number, depth: number)
		for index, slice in slices do
			local low, high = (index - 1) / SLICES * 2 - 1, index / SLICES * 2 - 1
			local thin, thick = half * (1 - low * low), half * (1 - high * high)
			local flat, step = high * tall, (low - high) * tall -- from where it is widest
			if thin > thick then
				thin, thick, flat, step = thick, thin, low * tall, -step
			end
			s:move(slice.Middle, at * block(slice.Middle, V2(0, (low + high) / 2 * tall), V2(thin * 2, (high - low) * tall + 0.04), 0, depth))
			s:move(slice.Left, at * triangle(slice.Left, V2(-thin, flat), V2(0, step), V2(thin - thick, 0), depth))
			s:move(slice.Right, at * triangle(slice.Right, V2(thin, flat), V2(0, step), V2(thick - thin, 0), depth))
		end
	end

	----------------------------------------------------------------------
	-- The eyelids. They have the colour of the dark, and cover what is behind them.
	----------------------------------------------------------------------
	type Lid = { Get: (side: number) -> number, Out: number, Low: number, High: number, Block: BasePart, Corner: BasePart, Line: BasePart, Shade: BasePart? }
	local lids: { Lid } = {}
	for piece = 1, PIECES do
		local low, high = (piece - 1) / PIECES * 2 - 1, piece / PIECES * 2 - 1
		table.insert(lids, { Get = getTop, Out = 1, Low = low, High = high, Block = add("Paper", BLACK), Corner = add("Paper", BLACK, false, WEDGE), Line = add("Ink", rgb(96, 4, 10), true), Shade = add("Ink", rgb(26, 0, 4)) })
		table.insert(lids, { Get = getBottom, Out = -1, Low = low, High = high, Block = add("Paper", BLACK), Corner = add("Paper", BLACK, false, WEDGE), Line = add("Ink", rgb(168, 16, 16), true) })
	end
	-- open is 1 for a wide open eye. grow is how much of its width shows, from the middle.
	local function setLids(open: number, grow: number)
		for _, lid in lids do
			local a = lid.Get(lid.Low) * open * ramp(grow * 1.3 - math.abs(lid.Low), 0, 0.3)
			local b = lid.Get(lid.High) * open * ramp(grow * 1.3 - math.abs(lid.High), 0, 0.3)
			local from, to = V2(lid.Low * HALF, a), V2(lid.High * HALF, b)
			local wide = to.X - from.X
			local near, far = math.min(a * lid.Out, b * lid.Out), math.max(a * lid.Out, b * lid.Out)
			s:move(lid.Block, EYE * block(lid.Block, V2((from.X + to.X) / 2, lid.Out * (far + 34) / 2), V2(wide + 0.05, 34 - far), 0, 6))
			-- The slope below it. Its right angle is above the lower end.
			local isFirst = a * lid.Out < b * lid.Out
			s:move(lid.Corner, EYE * triangle(lid.Corner, V2(if isFirst then from.X else to.X, lid.Out * far), V2(0, lid.Out * (near - far)), V2(if isFirst then wide else -wide, 0), 6))
			s:move(lid.Line, EYE * line(lid.Line, from, to, if lid.Out > 0 then 1.5 else 0.9, 6.4))
			if lid.Shade then
				local size = math.min(open, 1)
				local down = V2(0, 1.9 * size)
				s:move(lid.Shade, EYE * line(lid.Shade, from - down, to - down, 3.4 * size, 5.2))
			end
		end
	end

	-- Fur around it, hard to see in the dark, and the black marks of the fox at both corners.
	for layer, look in { { Count = 15, Long = 27, Out = 5.5, Color = rgb(40, 4, 8) }, { Count = 19, Long = 14, Out = 4, Color = rgb(66, 7, 13) } } do
		for _, side in { { Get = getTop, Up = 1, Sweep = 0.6 }, { Get = getBottom, Up = -1, Sweep = 0.4 } } do
			for index = 0, look.Count do
				local x = (index / look.Count * 2 - 1) * 1.02
				local root = V2(x * HALF * 1.03, side.Get(math.clamp(x, -1, 1)) * 1.08 + side.Up * look.Out)
				local way = V2(x * 0.9 + side.Sweep, side.Up * (1.15 - math.abs(x) * 0.5)).Unit
				local color = look.Color:Lerp(BLACK, random:NextNumber(0, 0.45))
				addSpike("Ink", color, true, root, way, look.Long * random:NextNumber(0.6, 1), random:NextNumber(4.2, 6), 6.8 + layer * 0.3 + index * 0.012)
			end
		end
	end
	addSpike("Paper", BLACK, false, V2(HALF - 4, 0.5), V2(0.885, 0.465), 46, 5, 8.2)
	addSpike("Paper", BLACK, false, V2(4 - HALF, 0), V2(-0.9, -0.436), 27, 4.4, 8.2)

	----------------------------------------------------------------------
	-- The cage
	----------------------------------------------------------------------
	type Bar = { Parts: { { Part: BasePart, At: CFrame } }, Home: CFrame, Index: number, Way: Vector3?, Spin: Vector3 }
	local bars: { Bar } = {}
	-- way is where it flies when the cage breaks: to the sides, so nothing covers the eye.
	local function addBar(home: CFrame, index: number, long: number, thick: number, way: Vector3?)
		local pole = add("Bar", rgb(9, 5, 8), false, CYLINDER)
		pole.Size = V(long, thick, thick)
		local parts = { { Part = pole, At = CFrame.identity } }
		for _, side in { -1, 1 } do
			local light = add("Bar", GLOW, true)
			light.Size = V(long, thick * 0.11, thick * 0.11)
			table.insert(parts, { Part = light, At = C(0, side * thick * 0.44, 0) })
		end
		table.insert(bars, { Parts = parts, Home = home, Index = index, Way = way, Spin = V(random:NextNumber(-2, 2), random:NextNumber(-2, 2), random:NextNumber(-3, 3)) })
	end
	for index = -BARS, BARS do
		local way = V(math.sign(index) * random:NextNumber(95, 130), random:NextNumber(-20, 20), random:NextNumber(-70, -40))
		addBar(C(index * GAP, HEIGHT, CAGE) * A(0, 0, PI / 2), index, 110, 2.3, if math.abs(index) < BROKEN then way else nil)
	end
	for _, up in { -1, 1 } do
		addBar(C(0, HEIGHT + up * 15.5, CAGE - 0.6), up * 0.5, BARS * GAP * 2 + 20, 1.9, V(0, up * 90, -50))
	end
	-- Every hit bends the bars towards the camera. The last one breaks the ones in the middle.
	local function moveBars(t: number)
		local broken = if s.Calm then 0 else math.max(t - HITS[3], 0)
		for _, bar in bars do
			local kick = 0
			for index, hit in HITS do
				if t > hit and not s.Calm then
					kick += math.exp((hit - t) * 7) * math.cos((t - hit) * 60 + bar.Index) * (0.5 + index * 0.35)
				end
			end
			local place: CFrame
			if bar.Way and broken > 0 then
				place = C(bar.Way * broken) * bar.Home * A(bar.Spin.X * broken, bar.Spin.Y * broken, bar.Spin.Z * broken)
			else
				local lean = bar.Index * 0.018 * ramp(broken, 0, 0.12)
				place = C(0, 0, math.abs(kick) * -1.6) * bar.Home * A(0, lean * 0.6 + kick * 0.02, -lean)
			end
			for _, piece in bar.Parts do
				s:move(piece.Part, place * piece.At)
			end
		end
	end

	----------------------------------------------------------------------
	-- Only in impact frames: lines that shoot at the eye, and more eyes around it
	----------------------------------------------------------------------
	local LINES = 10 -- their depth
	local lines: { BasePart } = {}
	for index = 1, 56 do
		lines[index] = add(if index % 2 == 0 then "Ink" else "Paper", BLACK, false, WEDGE) -- to show on both
	end
	local eyes: { [BasePart]: CFrame } = {}
	for index = 1, 8 do
		local turn = (index + 0.5) / 8 * 2 * PI
		local at = EYE * C(math.cos(turn) * 88, math.sin(turn) * 43, 13) * A(0, 0, math.sin(turn * 2) * 0.35 + 0.1)
		local function put(kind: string, corner: Vector2, up: number, along: number, depth: number)
			local part = add(kind, BLACK, false, WEDGE)
			eyes[part] = at * triangle(part, corner, V2(0, up), V2(along, 0), depth)
		end
		local middle = add("Ink", BLACK)
		eyes[middle] = at * block(middle, V2(0, 0.6), V2(15, 13.4), 0, 0)
		for _, side in { -1, 1 } do
			put("Ink", V2(side * 7.5, 0), 7.3, side * 13, 0)
			put("Ink", V2(side * 7.5, 0), -6.1, side * 13, 0)
			put("Ink", V2(0, 0.6), 5.4, side * 1.5, 0.8)
			put("Ink", V2(0, 0.6), -5.4, side * 1.5, 0.8)
		end
		local iris = add("Eye", BLACK, false, CYLINDER)
		iris.Size = V(0.2, 11, 11)
		eyes[iris] = at * C(0, 0.6, 0.4) * FACING
	end
	local function setExtras(frame: Frame?)
		local high = if frame then (frame.Away - LINES) * math.tan(math.rad(VIEW / 2)) else 0 -- half the screen
		for index, part in lines do
			local turn = (index + random:NextNumber(-0.4, 0.4)) / #lines * 2 * PI
			local out = V2(math.cos(turn) * 1.6, math.sin(turn)) -- screens are wide
			local way = out.Unit
			local start = out * high * random:NextNumber(0.62, 1.02) + way * high * 2.5
			local wide = high * random:NextNumber(0.05, 0.2)
			s:move(part, if frame then EYE * triangle(part, start, V2(-way.Y, way.X) * wide, way * high * -2.5, LINES) else FAR)
		end
		for part, place in eyes do
			s:move(part, if frame and frame.HasEyes then place else FAR)
		end
	end

	----------------------------------------------------------------------
	-- Where the fox stands in the end: a stone circle with nine lanterns, in front of a red moon
	----------------------------------------------------------------------
	local shrine: { [BasePart]: CFrame } = {} -- out of sight until then
	local function build(size: Vector3, at: CFrame, color: Color3, shape: Enum.PartType?): BasePart
		local part = s:part(size, FAR, color, nil, shape)
		shrine[part] = at
		return part
	end
	build(V(318, 1, 318), C(0, -1.5, 0), rgb(10, 2, 5))
	for index = 0, 1 do
		local round = LYING * A(index * PI / 24, 0, 0)
		build(V(0.5, 28, 28), C(0, -0.75, 0) * round, rgb(28, 8, 14), CYLINDER)
		build(V(0.5, 24, 24), C(0, -0.25, 0) * round, rgb(46, 13, 20), CYLINDER)
	end
	-- A seal is drawn on the stone: rings, nine marks, and lines between them. It turns slowly.
	local seal, sealGui = s:picture(V2(24, 24), FAR, 40)
	shrine[seal] = C(0, -0.06, 0) * A(PI / 2, 0, 0)
	soften(draw(sealGui, "Glow", V2(0.5, 0.5), UDim2.fromScale(1, 1), rgb(255, 40, 16)), { { 0, 0.4 }, { 0.45, 1 }, { 0.78, 1 }, { 0.92, 0.35 }, { 1, 1 } })
	local wheel = draw(sealGui, "Wheel", V2(0.5, 0.5), UDim2.fromScale(1, 1), WHITE)
	wheel.BackgroundTransparency = 1
	for _, look in { { Size = 0.95, Thick = 7, Color = rgb(255, 96, 40) }, { Size = 0.83, Thick = 3, Color = rgb(255, 190, 90) }, { Size = 0.4, Thick = 3, Color = rgb(255, 96, 40) } } do
		local circle = draw(wheel, "Ring", V2(0.5, 0.5), UDim2.fromScale(look.Size, look.Size), WHITE, CIRCLE)
		circle.BackgroundTransparency = 1
		outline(circle, look.Color, look.Thick)
	end
	for index = 1, 9 do
		local turn = index / 9 * 2 * PI
		local out = V2(math.cos(turn), math.sin(turn))
		draw(wheel, "Mark", V2(0.5, 0.5) + out * 0.445, UDim2.fromScale(0.04, 0.04), rgb(255, 206, 110)).Rotation = math.deg(turn) + 45
		local way = draw(wheel, "Line", V2(0.5, 0.5) + out * 0.072, UDim2.new(0.82, 0, 0, 2), rgb(255, 96, 40))
		way.Rotation, way.BackgroundTransparency = math.deg(turn) + 90, 0.5
	end

	type Lantern = { Window: BasePart, Fire: BasePart, At: CFrame, Lights: number }
	local lanterns: { Lantern } = {}
	local ROOF, STONE = rgb(120, 26, 34), rgb(70, 22, 32)
	for index = 1, 9 do
		local at = A(0, math.rad((index - 5) * 30), 0) * C(0, -0.5, 13)
		build(V(1.5, 0.35, 1.5), at * C(0, 0.17, 0), STONE)
		build(V(0.6, 1.2, 0.6), at * C(0, 0.95, 0), STONE)
		build(V(1.4, 0.25, 1.4), at * C(0, 1.65, 0), ROOF)
		build(V(1.9, 0.22, 1.9), at * C(0, 2.7, 0), ROOF)
		build(V(1.2, 0.26, 1.2), at * C(0, 2.93, 0), ROOF)
		build(V(0.35, 0.4, 0.35), at * C(0, 3.2, 0), ROOF)
		for corner = 0, 3 do
			build(V(0.18, 0.85, 0.18), at * A(0, corner * PI / 2, 0) * C(0.46, 2.18, 0.46), STONE)
		end
		local fire = s:sparks(V(0, -140, 0), { Texture = "explosion01_core_main.dds", A = rgb(255, 170, 70), B = rgb(200, 20, 6), Size = 1.5, Life = 0.7, Speed = 2, Rate = 7, Spread = 12, Pull = V(0, 2, 0), Light = 0.6 })
		table.insert(lanterns, {
			Window = build(V(0.85, 0.8, 0.85), at * C(0, 2.18, 0), BLACK),
			Fire = fire.Parent :: BasePart,
			At = at * C(0, 2.3, 0),
			Lights = 0.5 + math.abs(index - 5) * 0.13, -- from the back to the front
		})
	end

	-- The sky with the moon is a flat picture that follows the camera, so the moon is always right
	-- behind the fox. Around the moon goes a gold ring with nine marks.
	local SKY = 96 -- how far away it is
	local sky, skyGui = s:picture(V2(300, 110), FAR)
	local haze = draw(skyGui, "Haze", V2(0.5, 0.5), UDim2.fromScale(1, 1), WHITE)
	local fades = Instance.new("UIGradient")
	fades.Rotation = 90
	fades.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, BLACK),
		ColorSequenceKeypoint.new(0.45, rgb(10, 1, 4)),
		ColorSequenceKeypoint.new(1, rgb(98, 12, 20)),
	})
	fades.Parent = haze
	local moon, moonGui = s:picture(V2(100, 100), FAR)
	soften(draw(moonGui, "Glow", V2(0.5, 0.5), UDim2.fromScale(1, 1), rgb(255, 34, 18)), { { 0, 0.3 }, { 0.62, 0.35 }, { 1, 1 } })
	local disc = draw(moonGui, "Disc", V2(0.5, 0.5), UDim2.fromScale(0.64, 0.64), WHITE, CIRCLE)
	local shades = Instance.new("UIGradient")
	shades.Rotation = 90
	shades.Color = ColorSequence.new(rgb(214, 28, 26), rgb(120, 6, 18))
	shades.Parent = disc
	local halo = draw(moonGui, "Halo", V2(0.5, 0.5), UDim2.fromScale(0.75, 0.75), WHITE, CIRCLE)
	halo.BackgroundTransparency = 1
	outline(halo, rgb(255, 190, 90), 3, 0.25)
	for index = 1, 9 do
		local turn = index / 9 * 2 * PI
		local mark = draw(halo, "Mark", V2(0.5 + math.cos(turn) / 2, 0.5 + math.sin(turn) / 2), UDim2.fromScale(0.032, 0.032), rgb(255, 206, 110))
		mark.Rotation = math.deg(turn) + 45
	end

	local function showShrine(r: number)
		-- HeroReveal moves the camera after this, so it is one frame behind.
		local from: Vector3 = s.Camera.Position
		local way = if from.Z < -5 then V(-from.X, 0, -from.Z).Unit else Vector3.zAxis
		s:move(sky, CFrame.lookAt(way * SKY + V(0, 54, 0), V(0, 54, 0)))
		s:move(moon, CFrame.lookAt(way * (SKY - 2) + V(0, 14, 0), V(0, 14, 0)))
		halo.Rotation = if s.Calm then 0 else r * 5
		wheel.Rotation = if s.Calm then 0 else r * -8
		for _, lantern in lanterns do
			local lit = ramp(r, lantern.Lights, lantern.Lights + 0.15)
			lantern.Window.Color = rgb(40, 8, 10):Lerp(rgb(255, 84, 24), lit)
			s:move(lantern.Fire, if lit > 0 then lantern.At else FAR)
		end
	end

	----------------------------------------------------------------------
	-- Embers, and what happens when
	----------------------------------------------------------------------
	local embers = s:sparks(V(0, -4, 22), { Texture = "explosion01_implosion_main.dds", A = rgb(255, 130, 46), B = rgb(255, 26, 12), Size = 0.55, Life = 4, Speed = 8, Rate = 24, Spread = 16, Area = V(70, 1, 46), Pull = V(0, 1.5, 0) })
	local emberFade = embers.Transparency
	s:sparks(V(0, 1, 2), { Texture = "explosion01_core_main.dds", A = rgb(255, 150, 60), B = rgb(150, 0, 8), Size = 4.5, Life = 1.3, Speed = 30, Burst = 36, Light = 0.5 })
	for _, beat in BEATS do
		s:cue(beat, "Heart")
	end
	s:cue(OPENS, "EyeOpens")
	for index = 2, #LOOKS do
		s:cue(LOOKS[index].At, if index == #LOOKS then "Found" else "Dart")
	end
	s:cue(SPEAKS, "Voice")
	s:speak(SPEAKS, "So... you've finally come...", rgb(255, 62, 48))
	s:speak(WIDENS - 0.1, "")
	if not s.Calm then
		s:cue(WIDENS, "Rage")
		for index, hit in HITS do
			s:cue(hit, if index == #HITS then "Break" else "Impact")
			s:at(hit, function()
				s:boom(1.1 + index * 0.35, 0)
			end)
		end
	end

	-- This scene moves the fox itself, so that it looks at the camera first. Client/HeroIdle lets go of
	-- it when its tag goes.
	local hero: Model? = s.Hero
	local beast = if hero then BeastIdles.read(hero) else nil
	if hero then
		for _, part in hero:GetChildren() do
			part:RemoveTag(BeastIdles.Tag)
		end
	end
	s:placeHero(FAR)

	-- In the ink of an impact frame, or how it really looks. glow is how bright the eye is.
	local function repaint(frame: Frame?, glow: number)
		local look = frame and frame.Look
		s:setInk(look ~= nil)
		s:sky(if look then look.Paper else BLACK)
		embers.Transparency = if look then NumberSequence.new(1) else emberFade
		for part, item in paint do
			if look then
				part.Color = if item.Kind == "Paper" then look.Paper elseif item.Kind == "Eye" then look.Eye else look.Ink
			else
				part.Color = if item.IsLit then BLACK:Lerp(item.Color, glow) else item.Color
			end
		end
	end

	local function getFrame(t: number): Frame?
		for index, hit in HITS do
			if not s.Calm and t >= hit and t < hit + FRAME * 2 then
				return FRAMES[index][if t < hit + FRAME then 1 else 2]
			end
		end
		return nil
	end

	local shown: Frame? = nil
	local shownGlow, shownOpen = -1, -1
	local isShrine = false

	return function(t, r)
		if r then
			if not isShrine then
				isShrine = true
				repaint(nil, 1)
				for part in paint do
					s:move(part, FAR)
				end
				for part, at in shrine do
					s:move(part, at)
				end
			end
			showShrine(r)
			if beast then
				BeastIdles.pose(beast, if s.Calm then 0 else r, 1)
			end
			return
		end

		-- First a line of light. Then it opens wide and searches. When it has found the camera it settles
		-- half closed, because it isn't impressed. One slow blink, and it is wide open just before the first hit.
		local grow = ramp(t, 1, 1.6)
		local open = 0.04 * grow + 0.98 * ramp(t, OPENS, OPENS + 0.55) - 0.22 * ramp(t, FINDS + 0.1, FINDS + 0.7)
		open *= 1 - 0.93 * bump(t, 6.2, 0.55)
		open += if s.Calm then -open * ramp(t, WIDENS, WIDENS + 0.8) else 0.36 * ramp(t, WIDENS, WIDENS + 0.1)
		local glow = 0.08 + 0.17 * grow + 0.75 * ramp(open, 0.05, 0.6)
		local frame = getFrame(t)
		if frame ~= shown or math.abs(glow - shownGlow) > 0.03 then
			if frame ~= shown then
				setExtras(frame)
			end
			shown, shownGlow = frame, glow
			repaint(frame, glow)
		end
		if open ~= shownOpen or t < OPENS then
			shownOpen = open
			setLids(open, grow)
		end

		-- The camera tries to get away to the side, and the eye follows it.
		local dive = if s.Calm then 0 else math.clamp((t - HITS[3] - FRAME * 2) / (TIME - 0.08 - HITS[3] - FRAME * 2), 0, 1)
		local aside = if s.Calm then 0 else (2.8 * ramp(t, FINDS + 0.4, 5.6) - 4 * ramp(t, 5.8, HITS[1])) * (1 - dive)
		local place = getLook(t) + V2(aside * 1.1, 0)
		local look = EYE * C(place.X, place.Y, 0)
		for _, piece in ball do
			s:move(piece.Part, look * piece.At)
		end
		local wide = 7.5 - 2.5 * ramp(t, 2.3, 3.4) - 2.9 * ramp(t, FINDS, FINDS + 0.12) - 1.2 * ramp(t, WIDENS, WIDENS + 0.1) + 11 * dive + math.sin(t * 7) * 0.06
		setSlit(edge, look, wide + 0.55, TALL + 0.55, 3.4)
		setSlit(slit, look, wide, TALL, 3.8)

		moveBars(t)
		if t > SPEAKS and t < SPEAKS + 2 then
			s.Shake = math.max(s.Shake, 0.06) -- its voice shakes the cage
		end

		-- The camera creeps closer, jumps back when it is found, and at the end it falls into the pupil.
		if frame then
			s.Camera = CFrame.lookAt(V(frame.Lean * 24, HEIGHT + frame.Lean * 10, EYE.Z - frame.Away), EYE.Position) * A(0, 0, frame.Lean)
			s.View = VIEW
		elseif s.Calm then
			s:look(V(0, HEIGHT - 1, -4), EYE.Position, VIEW)
		else
			local closer = 22 * ramp(t, 0, FINDS) - 9 * ramp(t, FINDS, FINDS + 0.16) + 13 * ramp(t, FINDS + 0.9, HITS[1])
			local wince = ramp(t, FINDS, FINDS + 0.1) - ramp(t, FINDS + 0.3, FINDS + 1.6)
			s:look(V(-aside, HEIGHT - 3 + 3 * ramp(t, 0, FINDS), -18 + closer + 66 * dive * dive), EYE.Position, VIEW + 9 * wince - 1.3 * getPulse(t))
			s.Camera *= getShiver(t)
		end
	end
end

return FoxScene
