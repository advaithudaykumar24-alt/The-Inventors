--!strict
-- The eye of the Raging Fox, looking out of its card. It is the same eye as in FoxScene, but drawn with
-- plain frames. It darts around by itself, watches the pointer, and hit shows impact frames as in
-- anime: for a moment everything is flat ink, with lines around the eye.
--
-- Keep at most three hits in any second, because more flashes than that can give people seizures.
-- FoxCard decides when it is hit, and never does that with reduced motion or low graphics.
--
-- X goes to the right and Y up, in the studs of FoxScene, from the middle of the eye.

local Drawing = require(script.Parent:WaitForChild("Drawing"))

local V2 = Vector2.new
local rgb = Color3.fromRGB
local PI = math.pi
local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)

local UNIT = 0.0135 -- how much of the card a stud is
local HALF = 46 -- from the middle of the eye to its corners, just outside the card
local PIECES = 10 -- of each eyelid
local MIDDLE = V2(0.5, 0.45) -- a little higher than the card, because the name covers its bottom
local TILT = -7 -- degrees
local DARK = rgb(18, 3, 9) -- around the eye

local HITS = { 0, 0.42 } -- seconds, of one call of hit
local FRAME = 0.09 -- seconds that one impact frame lasts
local WAIT = 1 -- seconds until it can be hit again

local RINGS = { -- from the edge of the iris to its middle
	{ Size = 17.5, Color = rgb(38, 0, 5) },
	{ Size = 16.3, Color = rgb(140, 6, 12) },
	{ Size = 14.6, Color = rgb(188, 12, 14) },
	{ Size = 12.6, Color = rgb(222, 26, 16) },
	{ Size = 10.4, Color = rgb(244, 48, 20) },
	{ Size = 8.2, Color = rgb(255, 84, 28) },
	{ Size = 6.2, Color = rgb(255, 132, 52) },
}

-- What covers what.
local BALL, IRIS, BLADE, EDGE, SLIT, SHINE, SHADE, LID, LINE, FUR, SPEED, EYES = 2, 4, 11, 12, 13, 14, 15, 16, 17, 18, 20, 21

-- What everything looks like in an impact frame. Paper is the background, and Ink is drawn on it.
type Palette = { Paper: Color3, Ink: Color3, Eye: Color3 }
local INK: Palette = { Paper = WHITE, Ink = BLACK, Eye = WHITE }
local CHALK: Palette = { Paper = BLACK, Ink = WHITE, Eye = BLACK }
local BLOOD: Palette = { Paper = rgb(150, 4, 10), Ink = BLACK, Eye = rgb(150, 4, 10) }

-- The two frames of each hit. They take turns.
type Impact = { Look: Palette, Zoom: number, Lean: number, HasEyes: boolean? }
local IMPACTS: { { Impact } } = {
	{ { Look = INK, Zoom = 1.25, Lean = 9 }, { Look = CHALK, Zoom = 1.1, Lean = 4 } },
	{ { Look = BLOOD, Zoom = 2.1, Lean = -12 }, { Look = CHALK, Zoom = 1.75, Lean = -7 } },
	{ { Look = INK, Zoom = 0.55, Lean = 8, HasEyes = true }, { Look = CHALK, Zoom = 0.6, Lean = -4, HasEyes = true } },
}

export type Eye = {
	update: (step: number, isResting: boolean) -> (),
	hit: () -> boolean, -- false if the last one was just now
	watch: (place: Vector2?) -> (), -- from -1 to 1, or nil to look around again
}

-- The edges of the wide open eye. side goes from -1 in one corner to 1 in the other.
local function getTop(side: number): number
	return 20 * (1 - math.abs(side) ^ 2.3) * (1 + 0.12 * side)
end
local function getBottom(side: number): number
	return -15 * (1 - math.abs(side) ^ 1.9) * (1 - 0.15 * side)
end

local function at(x: number, y: number): Vector2
	return V2(0.5 + x * UNIT, 0.5 - y * UNIT)
end

local FoxEye = {}

function FoxEye.create(parent: GuiObject, middle: Vector2, size: Vector2, order: number): Eye
	local random = Random.new()
	-- This cuts off everything outside the card, also when the card is tilted. It only works in a
	-- ScreenGui with the ZIndexBehavior Sibling.
	local canvas = Instance.new("CanvasGroup")
	canvas.Name = "Eye"
	canvas.AnchorPoint = V2(0.5, 0.5)
	canvas.Position, canvas.Size = UDim2.fromScale(middle.X, middle.Y), UDim2.fromScale(size.X, size.Y)
	canvas.BackgroundColor3 = DARK
	canvas.BorderSizePixel = 0
	canvas.ZIndex = order
	Drawing.round(canvas, UDim.new(0.05, 0))
	canvas.Parent = parent
	local screen = Drawing.createHolder(canvas, "Screen", V2(0.5, 0.5), 1)
	local head = Drawing.createHolder(screen, "Head", MIDDLE, 1)
	local ball = Drawing.createHolder(head, "Ball", V2(0.5, 0.5), 1, BALL + 1) -- everything that looks around

	-- What each shape is, so an impact frame can paint it.
	local paint: { [Frame]: { Kind: string, Color: Color3 } } = {}
	local function add(holder: Instance, kind: string, color: Color3, place: Vector2, extent: Vector2, depth: number): Frame
		local frame = Drawing.draw(holder, kind, place, extent, color, depth)
		paint[frame] = { Kind = kind, Color = color }
		return frame
	end
	local function addRound(holder: Instance, kind: string, color: Color3, place: Vector2, radius: number, depth: number): Frame
		local frame = add(holder, kind, color, place, V2(radius, radius) * 2, depth)
		Drawing.round(frame, Drawing.CIRCLE)
		return frame
	end
	local function addSpike(holder: Instance, kind: string, color: Color3, depth: number): Drawing.Spike
		local spike = Drawing.addSpike(holder, kind, color, depth)
		paint[spike.Frame] = { Kind = kind, Color = color }
		return spike
	end

	----------------------------------------------------------------------
	-- The eyeball
	----------------------------------------------------------------------
	add(head, "Eye", rgb(74, 4, 9), at(0, 2), V2(HALF * 2, 42) * UNIT, BALL)
	addRound(ball, "Eye", rgb(112, 7, 12), V2(0.5, 0.5), 22 * UNIT, BALL + 1)
	for index, ring in RINGS do
		-- In an impact frame, two of them are thick lines.
		addRound(ball, if index == 1 or index == 3 then "Ink" else "Eye", ring.Color, V2(0.5, 0.5), ring.Size * UNIT, IRIS + index - 1)
	end
	-- Blades that point at the pupil: long bright ones, and short dark ones in between.
	for index = 1, 24 do
		local turn = (index + random:NextNumber(-0.25, 0.25)) / 24 * 2 * PI
		local out = V2(math.cos(turn), math.sin(turn))
		local isLong = index % 2 == 0
		local blade = addSpike(ball, "Ink", if isLong then rgb(255, 120, 44) else rgb(120, 4, 12), BLADE)
		Drawing.setSpike(blade, V2(0.5, 0.5) + out * 13.6 * UNIT, -out, (if isLong then random:NextNumber(5, 8) else random:NextNumber(3, 4.5)) * UNIT, (if isLong then 0.75 else 1.3) * UNIT)
	end
	addRound(ball, "Eye", rgb(255, 226, 214), at(-6.5, 7), 2.6 * UNIT, SHINE)
	addRound(ball, "Eye", rgb(255, 150, 112), at(6, -6.5), 1.2 * UNIT, SHINE)

	-- The pupil is a slit with a bright edge: a point at both ends, and something round between them.
	type Slit = { Up: Drawing.Spike, Down: Drawing.Spike, Round: Frame }
	local function addSlit(kind: string, color: Color3, depth: number): Slit
		return { Up = addSpike(ball, kind, color, depth), Down = addSpike(ball, kind, color, depth), Round = addRound(ball, kind, color, V2(0.5, 0.5), 0.1, depth) }
	end
	local function setSlit(slit: Slit, half: number, tall: number)
		Drawing.setSpike(slit.Up, V2(0.5, 0.5), V2(0, -1), tall * UNIT, half * UNIT)
		Drawing.setSpike(slit.Down, V2(0.5, 0.5), V2(0, 1), tall * UNIT, half * UNIT)
		slit.Round.Size = UDim2.fromScale(half * 1.36 * UNIT, (half * 1.36 + tall * 0.64) * UNIT) -- ends where the points are as wide
	end
	local bright, pupil = addSlit("Eye", rgb(255, 176, 84), EDGE), addSlit("Ink", BLACK, SLIT)

	----------------------------------------------------------------------
	-- The eyelids. Each piece is a big block with one side along the edge of the eye. The eye bulges out
	-- everywhere, so the rest of a block never covers it.
	----------------------------------------------------------------------
	type Lid = { Get: (side: number) -> number, Out: number, Low: number, High: number, Block: Frame, Line: Frame, Shade: Frame? }
	local lids: { Lid } = {}
	local BIG = 0.7
	for piece = 1, PIECES do
		local low, high = (piece - 1) / PIECES * 2 - 1, piece / PIECES * 2 - 1
		for _, isTop in { true, false } do
			local function addPart(kind: string, color: Color3, depth: number): Frame
				return add(head, kind, color, V2(0.5, 0.5), V2(BIG, BIG), depth)
			end
			table.insert(lids, {
				Get = if isTop then getTop else getBottom,
				Out = if isTop then 1 else -1,
				Low = low,
				High = high,
				Block = addPart("Paper", DARK, LID),
				Line = addPart("Ink", if isTop then rgb(150, 8, 18) else rgb(214, 30, 24), LINE),
				Shade = if isTop then addPart("Ink", rgb(26, 0, 4), SHADE) else nil,
			})
		end
	end
	-- open is 1 for a wide open eye.
	local function setLids(open: number)
		for _, lid in lids do
			local from, to = at(lid.Low * HALF, lid.Get(lid.Low) * open), at(lid.High * HALF, lid.Get(lid.High) * open)
			local way = to - from
			local long = way.Magnitude
			local turn = math.deg(math.atan2(way.Y, way.X))
			local out = V2(way.Y, -way.X) / long * lid.Out
			local center = (from + to) / 2
			local function set(part: Frame, place: Vector2, wide: number, thick: number)
				part.Position, part.Size, part.Rotation = UDim2.fromScale(place.X, place.Y), UDim2.fromScale(wide, thick), turn
			end
			set(lid.Block, center + out * BIG / 2, BIG, BIG)
			local thick = (if lid.Out > 0 then 2.2 else 1.5) * UNIT
			set(lid.Line, center, long + thick * 0.5, thick)
			if lid.Shade then
				local deep = 3.6 * math.min(open, 1) * UNIT
				set(lid.Shade, center - out * deep / 2, long + deep * 0.4, deep)
			end
		end
	end

	-- Fur around it.
	for layer, look in { { Count = 8, Long = 27, Out = 5.5, Color = rgb(64, 6, 14) }, { Count = 11, Long = 14, Out = 4, Color = rgb(104, 11, 22) } } do
		for _, side in { { Get = getTop, Up = 1, Sweep = 0.6 }, { Get = getBottom, Up = -1, Sweep = 0.4 } } do
			for index = 0, look.Count do
				local x = index / look.Count * 2 - 1
				local way = V2(x * 0.9 + side.Sweep, -side.Up * (1.15 - math.abs(x) * 0.5)).Unit
				local spike = addSpike(head, "Ink", look.Color:Lerp(DARK, random:NextNumber(0, 0.45)), FUR + layer - 1)
				Drawing.setSpike(spike, at(x * HALF, side.Get(x) * 1.08 + side.Up * look.Out), way, look.Long * random:NextNumber(0.6, 1) * UNIT, random:NextNumber(4, 5.6) * UNIT)
			end
		end
	end

	----------------------------------------------------------------------
	-- Only in impact frames: lines that shoot at the eye, and more eyes around it
	----------------------------------------------------------------------
	local lines: { Drawing.Spike } = {}
	for index = 1, 30 do
		lines[index] = addSpike(screen, if index % 3 == 0 then "Paper" else "Ink", BLACK, SPEED)
	end
	local function setLines(isShown: boolean)
		for index, line in lines do
			line.Frame.Visible = isShown
			if isShown then
				local turn = (index + random:NextNumber(-0.4, 0.4)) / #lines * 2 * PI
				local out = V2(math.cos(turn), math.sin(turn))
				Drawing.setSpike(line, MIDDLE + out * (random:NextNumber(0.33, 0.5) + 0.6), -out, 0.6, random:NextNumber(0.015, 0.06))
			end
		end
	end
	local eyes: { Frame } = {}
	for index, place in { V2(-0.52, -0.52), V2(0, -0.66), V2(0.52, -0.52), V2(-0.52, 0.5), V2(0, 0.6), V2(0.52, 0.5) } do
		local holder = Drawing.createHolder(head, "SmallEye", V2(0.5, 0.5) + place, 0.4, EYES)
		holder.Rotation = place.X * place.Y * 70
		for _, side in { -1, 1 } do
			Drawing.setSpike(addSpike(holder, "Ink", BLACK, EYES), V2(0.5 - side * 0.02, 0.5), V2(side, 0), 0.5, 0.24)
		end
		addRound(holder, "Eye", BLACK, V2(0.5, 0.5), 0.15, EYES + 1)
		add(holder, "Ink", BLACK, V2(0.5, 0.5), V2(0.06, 0.26), EYES + 2)
		eyes[index] = holder
	end

	local shown: Impact? = nil
	local function show(impact: Impact?)
		shown = impact
		local look = impact and impact.Look
		canvas.BackgroundColor3 = if look then look.Paper else DARK
		for frame, item in paint do
			frame.BackgroundColor3 = if look then (look :: any)[item.Kind] else item.Color
		end
		setLines(impact ~= nil)
		for _, holder in eyes do
			holder.Visible = impact ~= nil and impact.HasEyes == true
		end
	end
	show(nil)

	----------------------------------------------------------------------
	-- Movement
	----------------------------------------------------------------------
	local now = 0
	local hitAt, count = -10, 0
	local gaze, target, watched = Vector2.zero, Vector2.zero, nil :: Vector2?
	local dartAt, blinkAt = 0.3, 2.5
	local wide = 6.5 -- half of the pupil
	local shownOpen = -1

	local function getImpact(since: number): Impact?
		for index, start in HITS do
			if since >= start and since < start + FRAME * 2 then
				return IMPACTS[(count + index) % #IMPACTS + 1][if since < start + FRAME then 1 else 2]
			end
		end
		return nil
	end

	local function look()
		if watched then
			target = watched
		elseif now >= dartAt then
			-- Mostly quick looks from one side to the other, and sometimes a longer one.
			local side = if random:NextNumber() < 0.8 then -math.sign(target.X + 0.01) else math.sign(target.X + 0.01)
			target = V2(side * random:NextNumber(5, 15), random:NextNumber(-5, 6))
			dartAt = now + (if random:NextNumber() < 0.7 then random:NextNumber(0.16, 0.38) else random:NextNumber(0.6, 1.2))
		end
	end

	return {
		update = function(step: number, isResting: boolean)
			now += step
			local since = now - hitAt
			local impact = if isResting then nil else getImpact(since)
			if impact ~= shown then
				show(impact)
			end
			-- It is startled after a hit: wide open, with a tiny pupil, and it trembles.
			local shock = if isResting then 0 else math.exp((since - (if since >= HITS[2] then HITS[2] else 0)) * -3.5)

			if isResting then
				target = watched or Vector2.zero
			else
				look()
			end
			gaze = gaze:Lerp(target, 1 - math.exp(step * (if isResting then -6 else -45)))
			local nerves = if isResting then Vector2.zero else V2(math.noise(now * 13, 0.5), math.noise(now * 13, 9.5)) * 0.9
			ball.Position = UDim2.fromScale(0.5 + (gaze.X + nerves.X) * UNIT, 0.5 - (gaze.Y + nerves.Y) * UNIT)

			local open = (if watched then 0.84 else 1) + 0.34 * shock
			if not isResting and shock < 0.2 then
				if now > blinkAt + 0.24 then
					blinkAt = now + random:NextNumber(2, 4)
				end
				open *= 1 - 0.94 * math.sin(math.clamp((now - blinkAt) / 0.24, 0, 1) * PI) ^ 2
			end
			if open ~= shownOpen then
				shownOpen = open
				setLids(open)
			end
			wide += ((if watched then 3 else 5.6) - wide) * (1 - math.exp(step * -14))
			local half = wide * (1 - 0.6 * shock)
			setSlit(bright, half + 0.8, 14.3)
			setSlit(pupil, half, 13.4)

			if impact then
				head.Size = UDim2.fromScale(impact.Zoom, impact.Zoom)
				head.Position = UDim2.fromScale(MIDDLE.X, MIDDLE.Y)
				head.Rotation = TILT + impact.Lean
			else
				local zoom = 1 + 0.12 * shock
				head.Size = UDim2.fromScale(zoom, zoom)
				head.Position = UDim2.fromScale(MIDDLE.X + math.sin(now * 71) * 0.025 * shock, MIDDLE.Y + math.sin(now * 83) * 0.025 * shock)
				head.Rotation = TILT + math.sin(now * 60) * 3 * shock
			end
		end,
		hit = function(): boolean
			if now - hitAt < WAIT then
				return false
			end
			hitAt = now
			-- It looks straight at the player for a moment.
			gaze, target = Vector2.zero, Vector2.zero
			dartAt = now + HITS[2] + 0.5
			count += #HITS
			return true
		end,
		watch = function(place: Vector2?)
			watched = if place then V2(math.clamp(place.X, -1, 1) * 15, math.clamp(place.Y, -1, 1) * 6) else nil
		end,
	}
end

return FoxEye
